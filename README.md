# WordPress boilerplate

Local WordPress on Docker, set up by one command. Get a copy (**Use this template**, `git clone`, or **Code > Download ZIP** and unzip), open a terminal in that folder and run `bin/setup`.

| Component | Version |
|---|---|
| WordPress | latest, downloaded by WP-CLI |
| PHP | 8.4 FPM, with WP-CLI 2.12 |
| Web server | nginx 1.28, HTTPS via mkcert |
| Database | MariaDB 11.4 |
| Mail | Mailcatcher, catches everything WordPress sends |

## Requirements

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed. Nothing else, on any OS. If it isn't running, `bin/setup` and `bin/start` start it and wait.
- Ports 80, 443 and 3309 free. `bin/start` checks first and names whatever holds them (another project's container, IIS, XAMPP, a local MySQL). To use other ports, change them in `.env`; the site URL then gets the port.

## Terminal or PowerShell

Every command exists in both forms, with the same name and arguments:

| | macOS, Linux, Git Bash, WSL2 | Windows PowerShell (or cmd) |
|---|---|---|
| You type | `bin/setup` | `bin/setup` (or `bin\setup`) |
| What runs | `bin/setup`, a bash script | `bin/setup.cmd`, which runs the native PowerShell script `bin/windows/setup.ps1` |
| Extra software | none | none, and no execution-policy change |

The WordPress steps (install, database import, the overview page) exist once, in `bin/lib/*.sh`, and run inside the PHP container, so both versions do exactly the same thing.

One PowerShell quirk: a double quote inside an argument gets lost on the way to the script. Write `\"` instead: `bin/wp option update blogdescription 'A \"quoted\" word'`.

## Setup

macOS, Linux, Git Bash or WSL2, in the project folder:

```bash
bin/setup                    # https://wordpress-site.test
bin/setup my-client.test     # or pick another local domain
```

Windows PowerShell:

```powershell
cd C:\Users\you\Sites\my-site
bin/setup                    # https://wordpress-site.test
bin/setup my-client.test     # or pick another local domain
```

What it does, in order:

1. Copies `.env.example` to `.env` and records the domain and your user id.
2. Creates a TLS certificate for the domain, `mail.<domain>` and `db.<domain>` with mkcert, run in a container.
3. Adds the domain to the hosts file and makes your OS trust the local certificate authority. Windows shows one UAC prompt, macOS and Linux ask for your sudo password. Skipped when already done.
4. Builds and starts the containers.
5. Downloads WordPress into `public/`, writes `wp-config.php` and installs the site.
6. Writes `setup-complete.html` (URLs, admin login, database details, commands) and opens it in your browser.

Running it again is safe. It keeps your files and database and only fixes what is missing.

| | |
|---|---|
| Site | https://wordpress-site.test/ |
| Admin | https://wordpress-site.test/wp-admin/ (`admin` / `password`) |
| Mail | https://mail.wordpress-site.test/ |
| Database | https://db.wordpress-site.test/ (Adminer, server `db`), or `127.0.0.1:3309` from a desktop tool; user/password/database `wordpress` |

Admin user, site title, locale and timezone for a fresh install live in `env/wordpress.env`.

## Debugging with Xdebug

A second PHP container, `phpfpm-xdebug`, has Xdebug loaded. nginx sends a request there only when it carries the `XDEBUG_SESSION` cookie, so normal browsing stays fast and there is nothing to switch on or off.

1. Browser: install an "Xdebug helper" extension (Chrome Web Store or Firefox Add-ons) and set it to Debug on the site.
2. VS Code: install the PHP Debug extension and start *Listen for Xdebug (Docker)* from Run and Debug (`.vscode/launch.json` is included). PhpStorm: listen on port 9003 and map the project folder to `/var/www/html`.
3. Set a breakpoint in your theme or plugin and reload the page.

## Daily use

The same commands in a terminal and in PowerShell:

```bash
bin/start            # start containers
bin/stop             # stop containers
bin/restart
bin/status           # container status
bin/log wp           # follow WordPress's debug.log (PHP errors and warnings)
bin/log [service]    # follow container logs: nginx, phpfpm, db, mailcatcher
bin/wp <command>     # WP-CLI, e.g. bin/wp plugin install query-monitor --activate
bin/bash             # shell in the PHP container
bin/cli <command>    # any command in the PHP container
bin/root <command>   # same, as root
bin/mysql            # MariaDB client
bin/db-import <file> # replace the database with a dump (.sql or .sql.gz)
bin/removeall        # delete containers and database (asks first)
```

`bin/db-import` is for a copy of the live site: it empties the local database, loads the dump, adopts its table prefix, replaces the live URL with the local one and resets the admin login from `env/wordpress.env`. Media is not in a dump; copy the live `wp-content/uploads` into `public/wp-content/uploads`. Export with `bin/wp db export backup.sql`. Dumps (`*.sql`, `*.sql.gz`) are gitignored.

`bin/setup other-domain.test` moves an existing site to a new domain, including the links inside posts.

## Where code goes

```
public/                        WordPress core, downloaded, not in git
public/wp-content/themes/      your theme(s): tracked
public/wp-content/plugins/     your plugins: tracked
public/wp-content/mu-plugins/  local-mail.php routes mail to Mailcatcher
public/wp-content/uploads/     media, not in git
```

Default themes (`twenty*`), Akismet, Hello Dolly and the dev tools setup or the skills install (`mcp-adapter`, `annotate-source-hints`, `plugin-check`, `create-block-theme`) are ignored. Any other plugin you install from wordpress.org is tracked unless you add it to `.gitignore`.

## Claude Code

`bin/setup` writes two files for Claude Code from their committed examples, and only when they're missing. Like `.env`, both are gitignored.

- `CLAUDE.md` from `CLAUDE.md.example`, with your domain filled in: the commands, where code goes, and the WordPress rules Claude should follow (escaping, nonces, prefixes, no build step). Edit it per project.
- `.mcp.json` from `.mcp.json.example`: the two MCP servers below. Start `claude` in this folder and approve them once.

Skills in `.claude/skills/`, which Claude uses on its own when a task matches, or you call as `/name`:

| Skill | For |
|---|---|
| `wp-plugin` | New site functionality: post types, settings pages, forms, AJAX and REST endpoints |
| `wp-block` | Custom blocks without Node: PHP-only blocks, or block.json + render.php + plain JavaScript |
| `wp-block-theme` | The look: theme.json, templates, parts, patterns; the Site Editor vs files gotcha |
| `wp-ability` | Site actions Claude can call through the `wordpress` MCP server |
| `wp-security-review` | Checking custom code for unescaped output, missing nonces, open REST routes, raw SQL |
| `wp-verify` | After every change: debug.log, HTTP status, rewrite rules, caches |

They are written for this template (no npm), based on the official [WordPress agent skills](https://github.com/WordPress/agent-skills) and developer handbooks.

### MCP servers

| Server | Gives Claude | How |
|---|---|---|
| `wordpress` | This site's [abilities](https://developer.wordpress.org/news/2026/02/from-abilities-to-ai-agents-introducing-the-wordpress-mcp-adapter/): discover them, read their schema, run them. Core ships `core/get-site-info`, `core/get-user-info` and `core/get-environment-info`; plugins can add more. | The official [MCP Adapter](https://github.com/WordPress/mcp-adapter) plugin (installed by setup, gitignored), served over WP-CLI: `docker compose exec -i -T ... wp mcp-adapter serve`, as the admin user. Needs the containers running. |
| `context7` | Current WordPress documentation and code reference, plus docs for any other library. | [Context7](https://context7.com) remote server, no account or key needed. |

`public/wp-content/mu-plugins/local-mcp-abilities.php` makes the core abilities available to MCP, and only when `WP_ENVIRONMENT_TYPE` is `local`. For everything else Claude uses WP-CLI through `bin/wp`, as `CLAUDE.md` tells it.

### Visual feedback

With the [`frontend`](https://github.com/XVE-BV/rust-binary-annotate-visual-feedback-mcp) plugin for Claude Code (`claude plugin install frontend@xve-claude-marketplace`), `/frontend:annotate https://<your domain>` opens the site in a window where you point at things and say what should change. Setup installs [Annotate Source Hints](https://github.com/XVE-BV/wordpress-plugin-annotate-source-hints) (gitignored), so each annotation names the theme file, template part, pattern or post it comes from. It only adds those hints on this local site and only in the annotate window.

## How the certificate works

mkcert runs in a container and keeps its certificate authority in the Docker volume `xve-mkcert-ca`. Every project made from this template shares that volume, so your machine trusts one CA, once. Delete the volume and run `bin/setup` again to start over with a new CA.

Firefox on Linux, and Firefox elsewhere with enterprise roots disabled, keeps its own certificate store. Import `docker/certs/rootCA.pem` there if it warns.

## Overrides

Put machine-specific changes in `compose.override.yaml` (gitignored). Docker Compose merges it automatically.
