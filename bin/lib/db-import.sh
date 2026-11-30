#!/usr/bin/env bash
# Runs inside the phpfpm container as www-data. bin/db-import and
# bin/windows/db-import.ps1 copy the dump to $1 first. Replaces the local
# database with the dump, then points it at this site: table prefix, URLs,
# admin login.
set -o errexit -o nounset -o pipefail
cd /var/www/html
source bin/lib/container-env.sh

dump=$1
sql() { mariadb -h db -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE" "$@"; }
# The dump's plugins and theme may not exist here; keep WP-CLI from loading them.
skip=(--skip-plugins --skip-themes)

echo "Emptying the local database..."
wp db reset --yes "${skip[@]}"

echo "Importing $(basename "$dump")..."
# Hosting dumps often switch to their own database name; stay in ours.
case "$dump" in
  *.gz) gzip -dc "$dump" ;;
  *) cat "$dump" ;;
esac | sed -E '/^(CREATE DATABASE|USE) /Id' | sql

prefix=$(sql -N -e "SHOW TABLES LIKE '%\_options'" | head -n 1)
prefix=${prefix%options}
if [ -z "$prefix" ]; then
  echo "No *_options table in the dump. Is it a WordPress database?"
  exit 1
fi
if [ "$prefix" != "$(wp config get table_prefix)" ]; then
  echo "The dump uses table prefix $prefix; updating wp-config.php."
  wp config set table_prefix "$prefix"
fi

old_home=$(sql -N -e "SELECT option_value FROM ${prefix}options WHERE option_name = 'home'")
host=${old_home#*://}
for old in "https://$host" "http://$host"; do
  if [ "$old" != "$SITE_URL" ]; then
    wp search-replace "$old" "$SITE_URL" --skip-columns=guid --report-changed-only "${skip[@]}"
  fi
done

if wp user get "$WP_ADMIN_USER" --field=ID "${skip[@]}" >/dev/null 2>&1; then
  wp user update "$WP_ADMIN_USER" --user_pass="$WP_ADMIN_PASSWORD" --skip-email "${skip[@]}"
else
  wp user create "$WP_ADMIN_USER" "$WP_ADMIN_EMAIL" --role=administrator \
    --user_pass="$WP_ADMIN_PASSWORD" "${skip[@]}" \
    || echo "Could not create $WP_ADMIN_USER (email in use?). Log in with an administrator from the dump."
fi

# WordPress rebuilds the rules on the next page view, with the site's own plugins.
wp option delete rewrite_rules "${skip[@]}" >/dev/null || true

echo "Imported. Log in at $SITE_URL/wp-admin/ ($WP_ADMIN_USER / $WP_ADMIN_PASSWORD)."
echo "Media is not in a database dump: copy wp-content/uploads from the live site into public/wp-content/uploads."
