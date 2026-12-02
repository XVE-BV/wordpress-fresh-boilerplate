#!/usr/bin/env bash
# Runs inside the phpfpm container as www-data. bin/setup and
# bin/windows/setup.ps1 both call it, so the WordPress steps exist once.
# Installs or repairs WordPress in public/ and writes setup-complete.html.
# Existing files and database are kept.
set -o errexit -o nounset -o pipefail
cd /var/www/html
source bin/lib/container-env.sh

if [ ! -f public/wp-load.php ]; then
  wp core download --locale="$WP_LOCALE"
fi

if [ ! -f public/wp-config.php ]; then
  wp config create --dbname="$MYSQL_DATABASE" --dbuser="$MYSQL_USER" --dbpass="$MYSQL_PASSWORD" \
    --dbhost=db --locale="$WP_LOCALE" --extra-php <<'PHP'
define( 'WP_ENVIRONMENT_TYPE', 'local' );
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'SCRIPT_DEBUG', true );
PHP
fi

if wp core is-installed 2>/dev/null; then
  old_home=$(wp option get home)
  if [ "$old_home" = "$SITE_URL" ]; then
    echo "Already installed, keeping the database."
  else
    # `bin/setup other-domain.test`: move links in content too, not just home/siteurl.
    echo "Domain changed: replacing $old_home with $SITE_URL in the database."
    wp search-replace "$old_home" "$SITE_URL" --skip-columns=guid --report-changed-only
  fi
else
  wp core install --url="$SITE_URL" --title="$WP_TITLE" --admin_user="$WP_ADMIN_USER" \
    --admin_password="$WP_ADMIN_PASSWORD" --admin_email="$WP_ADMIN_EMAIL" --skip-email
  wp plugin delete akismet hello
  wp rewrite structure '/%postname%/'
  wp option update timezone_string "$WP_TIMEZONE"
fi

# MCP Adapter: lets Claude Code talk to this site (.mcp.json, "wordpress" server).
if ! wp plugin is-installed mcp-adapter; then
  wp plugin install https://github.com/WordPress/mcp-adapter/releases/download/v0.7.2/mcp-adapter.zip
fi
wp plugin is-active mcp-adapter || wp plugin activate mcp-adapter
# Annotate Source Hints: tells annotate (visual feedback for Claude Code) which
# file or database record each block comes from. Local only, annotate window only.
if ! wp plugin is-installed annotate-source-hints; then
  wp plugin install https://github.com/XVE-BV/wordpress-plugin-annotate-source-hints/releases/download/v0.1.0/annotate-source-hints.zip
fi
wp plugin is-active annotate-source-hints || wp plugin activate annotate-source-hints
if [ ! -f .mcp.json ]; then
  sed "s/--user=admin/--user=$WP_ADMIN_USER/" .mcp.json.example > .mcp.json
fi
# Project instructions for Claude Code, with this site's domain filled in.
# Like .env: generated from the example when missing, gitignored.
if [ ! -f CLAUDE.md ]; then
  sed "s/wordpress-site\.test/$DOMAIN/g" CLAUDE.md.example > CLAUDE.md
fi

source bin/lib/setup-complete.sh
write_setup_complete setup-complete.html

cat <<EOF

Done.
  Site:     $SITE_URL/
  Admin:    $SITE_URL/wp-admin/   ($WP_ADMIN_USER / $WP_ADMIN_PASSWORD)
  Mail:     https://mail.$DOMAIN/
  DB GUI:   https://db.$DOMAIN/   (Adminer, server db)
  DB:       127.0.0.1:${DB_PORT:-3309}   ($MYSQL_USER / $MYSQL_PASSWORD, database $MYSQL_DATABASE)
  Overview: setup-complete.html (opens in your browser)
EOF
