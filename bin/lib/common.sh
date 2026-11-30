# Sourced by every bin/ script: strict mode, repo root as cwd, .env loaded.
set -o errexit -o nounset -o pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# Git Bash rewrites args like /var/www/html into C:/Program Files/Git/...
export MSYS_NO_PATHCONV=1

if [ -f .env ]; then
  set -a; . ./.env; set +a
fi
DOMAIN=${DOMAIN:-wordpress-site.test}
HTTPS_PORT=${HTTPS_PORT:-443}

platform() {
  case "$(uname -s)" in
    Darwin) echo mac ;;
    MINGW* | MSYS* | CYGWIN*) echo gitbash ;;
    *) if grep -qi microsoft /proc/version 2>/dev/null; then echo wsl; else echo linux; fi ;;
  esac
}

# docker exec needs -T when stdin or stdout is not a terminal (pipes, heredocs).
tty_flag() {
  if [ -t 0 ] && [ -t 1 ]; then :; else echo -T; fi
}

# Opens a file or URL with the desktop's default app. Never fails the caller.
open_in_browser() {
  case "$(platform)" in
    mac) open "$1" ;;
    gitbash) explorer.exe "$(cygpath -w "$1")" ;;
    wsl) explorer.exe "$(wslpath -w "$1")" ;;
    linux) xdg-open "$1" >/dev/null 2>&1 ;;
  esac || true
}

# set_env KEY VALUE: write KEY=VALUE into .env, replacing an existing line.
set_env() {
  if grep -q "^$1=" .env; then
    awk -v k="$1" -v v="$2" 'index($0, k "=") == 1 { print k "=" v; next } { print }' .env > .env.tmp
    mv .env.tmp .env
  else
    echo "$1=$2" >> .env
  fi
  export "$1=$2"
}

site_url() {
  if [ "$HTTPS_PORT" = 443 ]; then echo "https://$DOMAIN"; else echo "https://$DOMAIN:$HTTPS_PORT"; fi
}

# Starts Docker Desktop when the engine isn't running and waits for it.
ensure_docker() {
  if docker info >/dev/null 2>&1; then return 0; fi
  if ! command -v docker >/dev/null; then
    echo "Docker is not installed. Get Docker Desktop: https://www.docker.com/products/docker-desktop/"
    exit 1
  fi
  echo "Starting Docker Desktop..."
  case "$(platform)" in
    mac) open -a Docker ;;
    gitbash | wsl) env -u PSModulePath powershell.exe -NoProfile -Command \
      "Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'" ;;
    linux) systemctl --user start docker-desktop 2>/dev/null || true ;;
  esac
  local _
  for _ in $(seq 60); do
    sleep 3
    if docker info >/dev/null 2>&1; then return 0; fi
  done
  echo "Docker did not come up within 3 minutes. Start it by hand and try again."
  exit 1
}

# Name of the host process listening on TCP port $1, if any.
port_process() {
  case "$(platform)" in
    mac | linux) lsof -nP -iTCP:"$1" -sTCP:LISTEN -Fc 2>/dev/null | sed -n 's/^c//p' | head -n 1 ;;
    gitbash | wsl) env -u PSModulePath powershell.exe -NoProfile -Command \
      "\$c = Get-NetTCPConnection -State Listen -LocalPort $1 -ErrorAction SilentlyContinue | Select-Object -First 1; if (\$c) { (Get-Process -Id \$c.OwningProcess).ProcessName }" | tr -d '\r' ;;
  esac || true
}

# Stops with a readable message when a port this stack publishes is taken by
# something else: another project's container, IIS, XAMPP, a local MySQL...
check_ports() {
  local ours port container owner busy=0
  ours=$(docker compose ps -q 2>/dev/null || true)
  for port in "${HTTP_PORT:-80}" "$HTTPS_PORT" "${DB_PORT:-3309}"; do
    container=$(docker ps --no-trunc --filter "publish=$port" --format '{{.ID}} {{.Names}}' | head -n 1)
    if [ -n "$container" ]; then
      if [[ "$ours" != *"${container%% *}"* ]]; then
        echo "Port $port is taken by Docker container ${container#* }. Stop it with: docker stop ${container#* }"
        busy=1
      fi
      continue
    fi
    # Right after a stop, Docker Desktop holds the port a few more seconds.
    local tries=0
    owner=$(port_process "$port")
    while [ -n "$owner" ] && [ "$tries" -lt 10 ]; do
      sleep 1; tries=$((tries + 1)); owner=$(port_process "$port")
    done
    if [ -n "$owner" ]; then
      echo "Port $port is taken by $owner. Stop it, or pick another port in .env."
      busy=1
    fi
  done
  if [ "$busy" = 1 ]; then exit 1; fi
}
