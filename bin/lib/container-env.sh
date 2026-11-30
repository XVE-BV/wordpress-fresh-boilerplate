# Sourced by the bin/lib scripts that run inside the phpfpm container. Loads
# .env and env/*.env (tolerating CRLF from Windows editors) and sets SITE_URL.
for f in .env env/db.env env/wordpress.env; do
  if [ -f "$f" ]; then
    set -a; source <(tr -d '\r' < "$f"); set +a
  fi
done
DOMAIN=${DOMAIN:-wordpress-site.test}
HTTPS_PORT=${HTTPS_PORT:-443}
if [ "$HTTPS_PORT" = 443 ]; then SITE_URL="https://$DOMAIN"; else SITE_URL="https://$DOMAIN:$HTTPS_PORT"; fi
