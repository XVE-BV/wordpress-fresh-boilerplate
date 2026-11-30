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

- [Docker Desktop](https://www.docker.com/products/docker-desktop/), installed and running. Nothing else, on any OS.
- Ports 80 and 443 free (change them in `.env` if not; the site URL then gets the port).

The same commands work everywhere:

- **Windows, PowerShell or cmd:** `bin/setup` runs `bin/setup.cmd`, which runs the native PowerShell version in `bin/windows/`. No execution-policy changes needed.
- **macOS, Linux, Git Bash, WSL2:** `bin/setup` is a bash script.

The WordPress steps themselves (install, database import) run inside the PHP container, in `bin/lib/*.sh`, so both versions do exactly the same thing.

## Setup

```bash
bin/setup                    # https://wordpress-site.test
bin/setup my-client.test     # or pick another local domain
```

In PowerShell, first `cd` into the folder, e.g. `cd C:\Users\you\Sites\my-site`.

What it does, in order:

1. Copies `.env.example` to `.env` and records the domain and your user id.
2. Creates a TLS certificate for the domain and `mail.<domain>` with mkcert, run in a container.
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
| Database | `127.0.0.1:3309`, user/password/database `wordpress` |

Admin user, site title, locale and timezone for a fresh install live in `env/wordpress.env`.

## Daily use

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

Default themes (`twenty*`), Akismet and Hello Dolly are ignored. A plugin you install from wordpress.org is tracked unless you add it to `.gitignore`.

## Claude Code (MCP servers)

`bin/setup` writes `.mcp.json` (gitignored) from `.mcp.json.example`. Start `claude` in this folder and approve the two servers once.

| Server | Gives Claude | How |
|---|---|---|
| `wordpress` | This site's [abilities](https://developer.wordpress.org/news/2026/02/from-abilities-to-ai-agents-introducing-the-wordpress-mcp-adapter/): discover them, read their schema, run them. Core ships `core/get-site-info`, `core/get-user-info` and `core/get-environment-info`; plugins can add more. | The official [MCP Adapter](https://github.com/WordPress/mcp-adapter) plugin (installed by setup, gitignored), served over WP-CLI: `docker compose exec -i -T ... wp mcp-adapter serve`, as the admin user. Needs the containers running. |
| `context7` | Current WordPress documentation and code reference, plus docs for any other library. | [Context7](https://context7.com) remote server, no account or key needed. |

`public/wp-content/mu-plugins/local-mcp-abilities.php` makes the core abilities available to MCP, and only when `WP_ENVIRONMENT_TYPE` is `local`. For everything else Claude uses WP-CLI through `bin/wp`, as `CLAUDE.md` tells it.

## How the certificate works

mkcert runs in a container and keeps its certificate authority in the Docker volume `xve-mkcert-ca`. Every project made from this template shares that volume, so your machine trusts one CA, once. Delete the volume and run `bin/setup` again to start over with a new CA.

Firefox on Linux, and Firefox elsewhere with enterprise roots disabled, keeps its own certificate store. Import `docker/certs/rootCA.pem` there if it warns.

## Overrides

Put machine-specific changes in `compose.override.yaml` (gitignored). Docker Compose merges it automatically.
