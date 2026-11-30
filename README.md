# WordPress boilerplate

Local WordPress on Docker, set up by one command. Template repo: click **Use this template** on GitHub, clone your copy, run `bin/setup`.

| Component | Version |
|---|---|
| WordPress | latest, downloaded by WP-CLI |
| PHP | 8.4 FPM, with WP-CLI 2.12 |
| Web server | nginx 1.28, HTTPS via mkcert |
| Database | MariaDB 11.4 |
| Mail | Mailcatcher, catches everything WordPress sends |

## Requirements

- Docker Desktop, running.
- Windows: [Git for Windows](https://git-scm.com/download/win). The commands below work as typed in PowerShell, cmd, Git Bash or WSL2. In PowerShell and cmd, each `bin/<command>` runs through a small `bin/<command>.cmd` shim that hands it to Git Bash.
- macOS and Linux: any terminal.
- Ports 80 and 443 free (change them in `.env` if not; the site URL then gets the port).

## Setup

```bash
bin/setup                    # https://wordpress-site.test
bin/setup my-client.test     # or pick another local domain
```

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
bin/log [service]    # follow logs: nginx, phpfpm, db, mailcatcher
bin/wp <command>     # WP-CLI, e.g. bin/wp plugin install query-monitor --activate
bin/bash             # shell in the PHP container
bin/cli <command>    # any command in the PHP container
bin/root <command>   # same, as root
bin/mysql            # MariaDB client; bin/mysql < dump.sql imports
bin/removeall        # delete containers and database (asks first)
```

Database export and import go through WP-CLI: `bin/wp db export backup.sql`, `bin/wp db import backup.sql`. Paths are relative to the repo root.

## Where code goes

```
public/                        WordPress core, downloaded, not in git
public/wp-content/themes/      your theme(s): tracked
public/wp-content/plugins/     your plugins: tracked
public/wp-content/mu-plugins/  local-mail.php routes mail to Mailcatcher
public/wp-content/uploads/     media, not in git
```

Default themes (`twenty*`), Akismet and Hello Dolly are ignored. A plugin you install from wordpress.org is tracked unless you add it to `.gitignore`.

## How the certificate works

mkcert runs in a container and keeps its certificate authority in the Docker volume `xve-mkcert-ca`. Every project made from this template shares that volume, so your machine trusts one CA, once. Delete the volume and run `bin/setup` again to start over with a new CA.

Firefox on Linux, and Firefox elsewhere with enterprise roots disabled, keeps its own certificate store. Import `docker/certs/rootCA.pem` there if it warns.

## Overrides

Put machine-specific changes in `compose.override.yaml` (gitignored). Docker Compose merges it automatically.
