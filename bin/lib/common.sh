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
# NO_TTY=1 forces it, for scripts that must not depend on the terminal type.
tty_flag() {
  if [ -z "${NO_TTY:-}" ] && [ -t 0 ] && [ -t 1 ]; then :; else echo -T; fi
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
