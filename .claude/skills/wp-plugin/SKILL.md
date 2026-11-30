---
name: wp-plugin
description: Creates or extends a custom WordPress plugin in public/wp-content/plugins - file layout, header, prefixing, hooks, custom post types, settings, AJAX and REST endpoints done securely. Use when the user wants new site functionality (a post type, a form, a shortcode, an integration, an admin page) rather than a visual change.
---

# Build a WordPress plugin

Functionality belongs in a plugin so it survives a theme switch. Look up any API you are unsure of in Context7 (`/websites/developer_wordpress_reference_functions`).

## Layout

```
public/wp-content/plugins/<slug>/
  <slug>.php              header, constants, requires, hook registration
  includes/               class-<name>.php or functions-<area>.php
  assets/css/, assets/js/
  blocks/<block>/         see skill wp-block
```

Slug: lowercase with dashes (`acme-events`). Prefix for functions, options and hooks: underscores (`acme_events_`). Or a namespace (`Acme\Events`).

## Main file

```php
<?php
/**
 * Plugin Name:       Acme Events
 * Description:       Event listings for the Acme site.
 * Version:           0.1.0
 * Requires at least: 7.0
 * Requires PHP:      8.2
 * Text Domain:       acme-events
 */

defined( 'ABSPATH' ) || exit;

define( 'ACME_EVENTS_VERSION', '0.1.0' );
define( 'ACME_EVENTS_PATH', plugin_dir_path( __FILE__ ) );
define( 'ACME_EVENTS_URL', plugin_dir_url( __FILE__ ) );

require_once ACME_EVENTS_PATH . 'includes/post-types.php';

register_activation_hook( __FILE__, function () {
	acme_events_register_post_types();
	flush_rewrite_rules();
} );
```

## Patterns

- Post types and taxonomies: register on `init` with `register_post_type()` / `register_taxonomy()`, `'show_in_rest' => true` so the block editor works.
- Settings: Settings API (`register_setting()` with a `sanitize_callback`, `add_settings_section()`, `add_settings_field()`) on `admin_init`, page via `add_options_page()` on `admin_menu`. Large or rarely read options: `update_option( $key, $value, false )` (not autoloaded).
- Assets: `wp_enqueue_style( 'acme-events', ACME_EVENTS_URL . 'assets/css/front.css', array(), ACME_EVENTS_VERSION )`; scripts with `array( 'strategy' => 'defer', 'in_footer' => true )`. Only on pages that need them.
- Forms in admin: `wp_nonce_field( 'acme_events_save' )`, then on submit `check_admin_referer( 'acme_events_save' )` and `current_user_can( 'manage_options' )` before touching data.
- AJAX: `add_action( 'wp_ajax_acme_events_x', ... )`; first line `check_ajax_referer( 'acme_events_x' )`, then a capability check, then `wp_send_json_success()`.
- REST: `register_rest_route( 'acme-events/v1', '/items', array( 'methods' => 'GET', 'callback' => ..., 'permission_callback' => fn() => current_user_can( 'read' ), 'args' => array( 'id' => array( 'sanitize_callback' => 'absint' ) ) ) )` on `rest_api_init`. `__return_true` only for data that is public anyway.
- Shortcodes return a string, never echo; escape everything in it.
- Queries: `WP_Query` with `'no_found_rows' => true` when not paginating, bounded `posts_per_page`, `wp_reset_postdata()` after a custom loop. Raw SQL only with `$wpdb->prepare()`.

## Activate and check

```bash
bin/wp plugin activate <slug>
bin/wp plugin list --status=active
```

Then run skill `wp-verify`. Before handing over, run skill `wp-security-review` on the plugin.
