<?php
/**
 * Plugin Name: Local MCP abilities
 * Description: In the local environment, lets the MCP Adapter (see .mcp.json) use WordPress core abilities such as core/get-site-info.
 */

if (wp_get_environment_type() !== 'local') {
    return;
}

add_filter('wp_register_ability_args', static function (array $args, string $name): array {
    if (str_starts_with($name, 'core/')) {
        $args['meta']['mcp']['public'] = true;
    }
    return $args;
}, 10, 2);
