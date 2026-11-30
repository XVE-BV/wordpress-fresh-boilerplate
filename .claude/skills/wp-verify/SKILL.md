---
name: wp-verify
description: Checks that a change to a WordPress theme, plugin or mu-plugin works on the local site - debug.log, HTTP status of the affected pages, rewrite rules, caches. Use after editing any PHP, block, template, theme.json or plugin code, before saying a change is done.
---

# Verify a WordPress change

Run these in order and report what each showed. A change is not done until all pass.

## 1. Note where debug.log stands, before testing

```bash
wc -l < public/wp-content/debug.log 2>/dev/null || echo 0
```

Remember the number, so you can show only new lines afterwards.

## 2. Load what you changed

```bash
url=$(bin/wp option get home)
curl -sk -o /dev/null -w "%{http_code}\n" "$url/"            # front page
curl -sk -o /dev/null -w "%{http_code}\n" "$url/<changed-page>/"
curl -sk "$url/<changed-page>/" | grep -c "critical error"   # must be 0
```

- 200 is the goal. 500, or the text "There has been a critical error", means a PHP fatal: read debug.log.
- For admin screens, log in with the user from `env/wordpress.env`, or check the code path with `bin/wp eval`.
- For a block, render it without a browser: `bin/wp eval 'echo do_blocks( "<!-- wp:prefix/name /-->" );'`.

## 3. Read the new debug.log lines

```bash
tail -n +$((N + 1)) public/wp-content/debug.log   # N from step 1
```

Fix every notice, warning, deprecation or fatal your code caused. Ignore lines that only come from WP-CLI itself (e.g. `Undefined array key "HTTP_HOST"`).

## 4. Refresh what WordPress caches

| You changed | Run |
|---|---|
| post types, taxonomies, rewrite rules, permalinks | `bin/wp rewrite flush` |
| code that sets transients or uses the object cache | `bin/wp transient delete --all` and `bin/wp cache flush` |
| a template or template part file in a block theme | check it isn't overridden in the database, see below |

A template edited in the Site Editor is stored in the database and wins over the file. If a file change does not show:

```bash
bin/wp post list --post_type=wp_template,wp_template_part --fields=ID,post_name,post_type
bin/wp post delete <ID> --force   # only after confirming with the user
```

## 5. Mail, if the change sends any

```bash
curl -sk "https://mail.$(bin/wp option get home | sed 's#https://##')/messages"
```

Mailcatcher keeps every mail WordPress sent.

## 6. Report

Show: HTTP codes, new debug.log lines (or "none"), and what you flushed. Do not claim success without these.
