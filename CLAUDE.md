# WordPress site

Local WordPress in Docker. `bin/setup` builds everything; README.md has the details.

- Site: https://wordpress-site.test/ (or the `DOMAIN` in `.env`), admin `admin` / `password`.
- WordPress lives in `public/`. Core files are downloaded, never edited and not in git.
- Write code only in `public/wp-content/themes/<theme>/` and `public/wp-content/plugins/<plugin>/`.
- Run WP-CLI through `bin/wp` (e.g. `bin/wp plugin list`, `bin/wp option get home`), never a host `wp`.
- PHP errors go to `public/wp-content/debug.log` (`WP_DEBUG_LOG` is on).
- Sent mail shows up at https://mail.wordpress-site.test/.
- Containers: `bin/start`, `bin/stop`, `bin/status`, `bin/log phpfpm`; `bin/log wp` follows debug.log.
- Every `bin/<command>` exists twice: a bash script (macOS, Linux, Git Bash) and `bin/windows/<command>.ps1` for PowerShell, reached through `bin/<command>.cmd`. Change both, or put shared logic in `bin/lib/*.sh`, which runs inside the PHP container.
- MCP servers (`.mcp.json`): `wordpress` runs this site's abilities through the MCP Adapter; `context7` has current WordPress docs. Look up WordPress APIs there instead of relying on memory.
- Context7 library IDs that answer well (skip resolve-library-id): `/websites/developer_wordpress_reference_functions` (functions and hooks), `/websites/developer_wordpress_reference_classes` (classes), `/wordpress/gutenberg` (blocks, block editor), `/kasparsd/wp-docs-md` (theme, plugin and block handbooks).
