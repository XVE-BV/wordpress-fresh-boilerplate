---
name: wp-ability
description: Registers a WordPress ability (Abilities API, WordPress 6.9+) in a plugin so Claude and other AI tools can call site functionality through the MCP server named wordpress. Use when the user wants Claude to be able to read or do something on the site through MCP, or asks for an ability, an MCP tool or an AI integration.
---

# Register an ability

An ability is a named, typed action with a permission check. The `wordpress` MCP server (MCP Adapter, see `.mcp.json`) lists public abilities with `mcp-adapter-discover-abilities` and runs them with `mcp-adapter-execute-ability`. Check the current API in Context7 (`/websites/developer_wordpress_reference_functions`, "wp_register_ability") when unsure.

Put it in a plugin (skill `wp-plugin`):

```php
add_action( 'wp_abilities_api_categories_init', function () {
	wp_register_ability_category( 'acme-events', array(
		'label'       => __( 'Acme events', 'acme-events' ),
		'description' => __( 'Event listings on the Acme site.', 'acme-events' ),
	) );
} );

add_action( 'wp_abilities_api_init', function () {
	wp_register_ability( 'acme-events/count-events', array(
		'label'               => __( 'Count events', 'acme-events' ),
		'description'         => __( 'Returns how many events have the given status.', 'acme-events' ),
		'category'            => 'acme-events',
		'input_schema'        => array(
			'type'       => 'object',
			'properties' => array(
				'status' => array( 'type' => 'string', 'enum' => array( 'publish', 'draft' ), 'default' => 'publish' ),
			),
		),
		'output_schema'       => array(
			'type'       => 'object',
			'properties' => array( 'count' => array( 'type' => 'integer' ) ),
		),
		'execute_callback'    => function ( $input ) {
			$status = in_array( $input['status'] ?? 'publish', array( 'publish', 'draft' ), true ) ? $input['status'] : 'publish';
			return array( 'count' => (int) wp_count_posts( 'acme_event' )->$status );
		},
		'permission_callback' => function () {
			return current_user_can( 'edit_posts' );
		},
		'meta'                => array(
			'annotations'  => array( 'readonly' => true, 'destructive' => false, 'idempotent' => true ),
			'show_in_rest' => true,
			'public'       => true,
			'mcp'          => array( 'public' => true ),
		),
	) );
} );
```

Rules:
- Name: `namespace/ability-name`, lowercase with dashes; the namespace is the plugin slug.
- `permission_callback` must check a real capability. `public` only makes the ability discoverable; it grants nothing.
- Set both `meta.public` and `meta.mcp.public`: WordPress 7.1 uses the first, MCP Adapter versions differ in which they read.
- The API does not run `sanitize_callback` or `validate_callback` from the schema. Validate input inside `execute_callback`.
- Mark write actions with `'readonly' => false` and, if they delete or overwrite, `'destructive' => true`.
- Return arrays that match `output_schema`; return a `WP_Error` on failure.

## Check

```bash
bin/wp eval 'var_dump( wp_has_ability( "acme-events/count-events" ) );'
```

Then call it through MCP: `mcp-adapter-discover-abilities` should list it, and `mcp-adapter-execute-ability` with `ability_name` and `parameters` should return the output. The MCP server runs as the admin user from `.mcp.json`.

The MCP server loads WordPress once, when Claude Code starts it. A newly added or changed ability only shows up after the user reconnects the server (`/mcp`, pick `wordpress`, Reconnect) or restarts Claude Code. Until then, test it through a fresh process:

```bash
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"check","version":"0"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"mcp-adapter-execute-ability","arguments":{"ability_name":"acme-events/count-events","parameters":{}}}}' \
  | docker compose exec -i -T -u www-data phpfpm wp mcp-adapter serve --server=mcp-adapter-default-server --user=admin
```

Finish with skill `wp-verify`.
