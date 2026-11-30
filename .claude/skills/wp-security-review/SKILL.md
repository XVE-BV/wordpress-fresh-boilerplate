---
name: wp-security-review
description: Reviews custom WordPress theme and plugin code for the security mistakes that matter most - unsanitized input, unescaped output, missing nonces and capability checks, unprepared SQL, open REST routes, direct file access. Use before handing over or deploying code, when the user asks whether code is safe, or after writing forms, AJAX handlers, REST endpoints or database queries.
---

# Security review of custom WordPress code

Scope: only our own code in `public/wp-content/themes/<theme>/`, `public/wp-content/plugins/<plugin>/` and `public/wp-content/mu-plugins/`. Not core, not `twenty*`, not third-party plugins.

## 1. Find the risky spots

```bash
cd public/wp-content
grep -rnE '\$_(GET|POST|REQUEST|COOKIE|SERVER|FILES)\[' --include=*.php <dirs>
grep -rnE '\$wpdb->(query|get_results|get_row|get_var|get_col)\(' --include=*.php <dirs>
grep -rnE 'register_rest_route|wp_ajax_|admin_post_' --include=*.php <dirs>
grep -rnE '\becho\b|print\b|printf\(' --include=*.php <dirs>
grep -rnLE "defined\( *'ABSPATH' *\)" --include=*.php <dirs>     # files without the guard
```

For a review of recent work only: `git diff --name-only` and read those files.

## 2. Check each spot

| Area | Must have |
|---|---|
| Input (`$_POST`, `$_GET`...) | `wp_unslash()` then a sanitizer that fits the type: `sanitize_text_field()`, `sanitize_email()`, `absint()`, `sanitize_key()`, `esc_url_raw()`, `wp_kses_post()` |
| Output | escaped at the point of output: `esc_html()`, `esc_attr()`, `esc_url()`, `wp_kses_post()`, `esc_html__()`; `get_block_wrapper_attributes()` is already escaped |
| State-changing forms, links, AJAX | a nonce check (`check_admin_referer()`, `check_ajax_referer()`, `wp_verify_nonce()`) **and** `current_user_can()` |
| REST routes | `permission_callback` with a capability check (`__return_true` only for data that is public anyway), `sanitize_callback` / `validate_callback` per argument |
| SQL | `$wpdb->prepare()` with placeholders for every variable, table names from `$wpdb->prefix` |
| PHP files | `defined( 'ABSPATH' ) || exit;` at the top |
| File uploads | `wp_handle_upload()` with an allowed `mimes` list, never `move_uploaded_file()` to a web path |
| Redirects | `wp_safe_redirect()` followed by `exit;` |
| Options and meta from users | sanitized on save (`register_setting()` `sanitize_callback`, `sanitize_meta`) |

## 3. Optional: Plugin Check

The official checker catches more (escaping, i18n, deprecated calls):

```bash
bin/wp plugin install plugin-check --activate
bin/wp plugin check <plugin-slug>
```

It is a dev tool: deactivate it afterwards and don't commit it (`public/wp-content/plugins/plugin-check/` is gitignored).

## 4. Report

List each finding as `file:line`, the problem, and the fix, worst first (data access or code execution, then XSS, then hardening). Fix only after the user agrees, unless they asked for fixes. Then run skill `wp-verify`.
