# WordPress site

Local WordPress in Docker. `bin/setup` builds everything; README.md has the details.

- Site: https://wordpress-site.test/ (or the `DOMAIN` in `.env`), admin `admin` / `password`.
- WordPress lives in `public/`. Core files are downloaded, never edited and not in git.
- Write code only in `public/wp-content/themes/<theme>/` and `public/wp-content/plugins/<plugin>/`.
- Run WP-CLI through `bin/wp` (e.g. `bin/wp plugin list`, `bin/wp option get home`), never a host `wp`.
- PHP errors go to `public/wp-content/debug.log` (`WP_DEBUG_LOG` is on).
- Sent mail shows up at https://mail.wordpress-site.test/.
- Containers: `bin/start`, `bin/stop`, `bin/status`, `bin/log phpfpm`.
