# Sourced by bin/setup. write_setup_complete <file>: writes a local overview
# page with URLs, credentials and commands. Reads the variables bin/setup set.

html_escape() {
  sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g' <<<"$1"
}

write_setup_complete() {
  local title db_port
  title=$(html_escape "$WP_TITLE")
  db_port=${DB_PORT:-3309}
  cat > "$1" <<HTML
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title} · ${DOMAIN}</title>
<style>
  :root { --bg: #f0f0f1; --card: #fff; --text: #1d2327; --muted: #646970; --line: #dcdcde;
          --accent: #2271b1; --accent-soft: #f0f6fc; --bar: #1d2327; --code: #f6f7f7; }
  @media (prefers-color-scheme: dark) {
    :root { --bg: #101517; --card: #1d2327; --text: #f0f0f1; --muted: #a7aaad; --line: #3c434a;
            --accent: #72aee6; --accent-soft: #1a2a38; --bar: #000; --code: #2c3338; }
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--text);
         font: 14px/1.5 -apple-system, "Segoe UI", Roboto, sans-serif; }
  header { background: var(--bar); color: #fff; padding: 14px 24px; display: flex; gap: 12px; align-items: center; }
  header .domain { margin-left: auto; font-family: ui-monospace, Consolas, monospace; color: #a7aaad; }
  header .ready { color: #68de7c; font-size: 13px; }
  main { max-width: 860px; margin: 0 auto; padding: 24px 16px 48px; display: grid; gap: 16px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 12px; }
  .card { background: var(--card); border: 1px solid var(--line); border-radius: 4px; padding: 16px 18px; }
  a.card { text-decoration: none; color: inherit; display: block; }
  a.card:hover { border-color: var(--accent); background: var(--accent-soft); }
  h2 { font-size: 12px; text-transform: uppercase; letter-spacing: .08em; color: var(--muted);
       margin: 0 0 12px; padding-bottom: 8px; border-bottom: 1px solid var(--line); }
  .label { font-size: 12px; color: var(--muted); text-transform: uppercase; letter-spacing: .06em; }
  .url { font-family: ui-monospace, Consolas, monospace; color: var(--accent); word-break: break-all; }
  code { font-family: ui-monospace, Consolas, monospace; background: var(--code); border: 1px solid var(--line);
         border-radius: 3px; padding: 1px 6px; font-size: 13px; }
  table { width: 100%; border-collapse: collapse; }
  td { padding: 7px 0; border-bottom: 1px solid var(--line); vertical-align: top; }
  tr:last-child td { border-bottom: 0; }
  td:first-child { width: 45%; padding-right: 12px; }
  dl { display: grid; grid-template-columns: max-content 1fr; gap: 6px 16px; margin: 0; }
  dt { color: var(--muted); } dd { margin: 0; font-family: ui-monospace, Consolas, monospace; }
  p.note { color: var(--muted); margin: 10px 0 0; font-size: 13px; }
</style>
</head>
<body>
<header>
  <strong>${title}</strong>
  <span class="ready">● environment ready</span>
  <span class="domain">${DOMAIN}</span>
</header>
<main>
  <div class="grid">
    <a class="card" href="${SITE_URL}/" target="_blank"><div class="label">Site</div><div class="url">${SITE_URL}/</div></a>
    <a class="card" href="${SITE_URL}/wp-admin/" target="_blank"><div class="label">Admin</div><div class="url">${SITE_URL}/wp-admin/</div></a>
    <a class="card" href="https://mail.${DOMAIN}/" target="_blank"><div class="label">Mail (every mail WordPress sends)</div><div class="url">https://mail.${DOMAIN}/</div></a>
    <a class="card" href="https://db.${DOMAIN}/" target="_blank"><div class="label">Database browser (Adminer)</div><div class="url">https://db.${DOMAIN}/</div></a>
  </div>

  <section class="card">
    <h2>Admin login</h2>
    <dl>
      <dt>Username</dt><dd>${WP_ADMIN_USER}</dd>
      <dt>Password</dt><dd>${WP_ADMIN_PASSWORD}</dd>
      <dt>Email</dt><dd>${WP_ADMIN_EMAIL}</dd>
    </dl>
  </section>

  <section class="card">
    <h2>Database (MariaDB)</h2>
    <dl>
      <dt>Host</dt><dd>127.0.0.1</dd>
      <dt>Port</dt><dd>${db_port}</dd>
      <dt>Database</dt><dd>${MYSQL_DATABASE}</dd>
      <dt>User / password</dt><dd>${MYSQL_USER} / ${MYSQL_PASSWORD}</dd>
    </dl>
    <p class="note">In the browser: <a class="url" href="https://db.${DOMAIN}/" target="_blank">https://db.${DOMAIN}/</a> (Adminer: server <code>db</code>, user and password above). Desktop tools such as HeidiSQL or TablePlus use the host and port. Terminal: <code>bin/mysql</code>.</p>
  </section>

  <section class="card">
    <h2>Commands (PowerShell, Git Bash, macOS, Linux)</h2>
    <table>
      <tr><td><code>bin/start</code> / <code>bin/stop</code></td><td>Start or stop the containers</td></tr>
      <tr><td><code>bin/status</code></td><td>Container status</td></tr>
      <tr><td><code>bin/log wp</code></td><td>Follow WordPress's debug.log (PHP errors and warnings)</td></tr>
      <tr><td><code>bin/log phpfpm</code></td><td>Follow a container's log (nginx, phpfpm, db, mailcatcher)</td></tr>
      <tr><td><code>bin/wp plugin list</code></td><td>Any WP-CLI command</td></tr>
      <tr><td><code>bin/wp plugin install query-monitor --activate</code></td><td>Install and activate a plugin</td></tr>
      <tr><td><code>bin/wp db export backup.sql</code></td><td>Export the database to a file in this folder</td></tr>
      <tr><td><code>bin/db-import backup.sql.gz</code></td><td>Load a dump (e.g. from the live site): fixes URLs, table prefix and the admin login</td></tr>
      <tr><td><code>bin/bash</code></td><td>Shell in the PHP container</td></tr>
      <tr><td><code>bin/mysql</code></td><td>MariaDB client</td></tr>
      <tr><td><code>bin/setup</code></td><td>Safe to run again: repairs what is missing, keeps your data</td></tr>
      <tr><td><code>bin/removeall</code></td><td>Delete containers and database (asks first)</td></tr>
    </table>
  </section>

  <section class="card">
    <h2>Debugging with Xdebug</h2>
    <table>
      <tr><td>1. Browser</td><td>Install the "Xdebug helper" extension and switch it to <em>Debug</em> on this site. Only those requests go to the PHP container with Xdebug, so the site stays fast otherwise.</td></tr>
      <tr><td>2. VS Code</td><td>Install the "PHP Debug" extension, then Run and Debug &gt; <em>Listen for Xdebug (Docker)</em> (already in <code>.vscode/launch.json</code>).</td></tr>
      <tr><td>PhpStorm</td><td>Listen on port 9003 and map the project folder to <code>/var/www/html</code>.</td></tr>
    </table>
  </section>

  <section class="card">
    <h2>Where code goes</h2>
    <table>
      <tr><td><code>public/wp-content/themes/</code></td><td>Your theme, in git</td></tr>
      <tr><td><code>public/wp-content/plugins/</code></td><td>Your plugins, in git</td></tr>
      <tr><td><code>public/wp-content/debug.log</code></td><td>PHP errors and warnings</td></tr>
      <tr><td><code>public/</code> (everything else)</td><td>WordPress core, downloaded by setup, not in git</td></tr>
    </table>
  </section>
</main>
</body>
</html>
HTML
}
