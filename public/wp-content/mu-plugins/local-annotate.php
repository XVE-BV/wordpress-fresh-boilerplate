<?php
/**
 * Plugin Name: Local annotate source hints
 * Description: For the annotate tool (Claude Code plugin): tags blocks with where they come from (block, template part, pattern, post) and adds the page's template, so an annotation points at the right file or database record. Local only, and only in the annotate browser window.
 */

defined( 'ABSPATH' ) || exit;

// The annotate window sets this cookie; normal browsing gets untouched HTML.
if ( 'local' !== wp_get_environment_type() || empty( $_COOKIE['annotate'] ) ) {
	return;
}

/**
 * Path relative to the project root, e.g. public/wp-content/themes/acme/parts/header.html.
 */
function local_annotate_relative( string $path ): string {
	return 'public/' . ltrim( substr( wp_normalize_path( $path ), strlen( wp_normalize_path( ABSPATH ) ) ), '/' );
}

/**
 * Where a block template or template part lives: the theme file, or the
 * database when the Site Editor saved a copy (which then wins over the file).
 */
function local_annotate_template_source( string $id, string $type ): string {
	$template = get_block_template( $id, $type );
	if ( $template && 'custom' === $template->source && $template->wp_id ) {
		return "database: {$type} post {$template->wp_id} (Site Editor copy, overrides the theme file)";
	}
	$folders = get_block_theme_folders();
	$slug    = substr( $id, strpos( $id, '//' ) + 2 );
	$file    = get_theme_file_path( $folders[ $type ] . '/' . $slug . '.html' );
	return file_exists( $file ) ? local_annotate_relative( $file ) : $id;
}

add_filter(
	'render_block',
	function ( $content, $block, $instance ) {
		if ( empty( $block['blockName'] ) || '' === trim( $content ) ) {
			return $content;
		}
		$tags = new WP_HTML_Tag_Processor( $content );
		if ( ! $tags->next_tag() ) {
			return $content;
		}
		// Inner blocks render first, so the innermost block name wins.
		if ( null === $tags->get_attribute( 'data-annotate-block' ) ) {
			$tags->set_attribute( 'data-annotate-block', $block['blockName'] );
		}
		$attrs = $block['attrs'] ?? array();
		switch ( $block['blockName'] ) {
			case 'core/template-part':
				$theme = $attrs['theme'] ?? get_stylesheet();
				$tags->set_attribute( 'data-annotate-part', $attrs['slug'] ?? '' );
				$tags->set_attribute( 'data-annotate-source', local_annotate_template_source( $theme . '//' . ( $attrs['slug'] ?? '' ), 'wp_template_part' ) );
				break;
			case 'core/pattern':
				$slug    = $attrs['slug'] ?? '';
				$pattern = WP_Block_Patterns_Registry::get_instance()->get_registered( $slug );
				$tags->set_attribute( 'data-annotate-pattern', $slug );
				// The registry doesn't always carry filePath at render time; theme
				// patterns live in patterns/<name>.php of the (child or parent) theme.
				$file = $pattern['filePath'] ?? get_theme_file_path( 'patterns/' . substr( $slug, strpos( $slug, '/' ) + 1 ) . '.php' );
				if ( $file && file_exists( $file ) ) {
					$tags->set_attribute( 'data-annotate-source', local_annotate_relative( $file ) );
				}
				break;
			case 'core/post-content':
				$tags->set_attribute( 'data-annotate-source', 'database: post ' . get_the_ID() . ' content (edit the post, not a theme file)' );
				break;
		}
		if ( isset( $instance->context['postId'] ) ) {
			$tags->set_attribute( 'data-annotate-post', (string) $instance->context['postId'] );
		}
		return $tags->get_updated_html();
	},
	10,
	3
);

add_action(
	'wp_footer',
	function () {
		global $_wp_current_template_id, $template;
		$context = array( 'theme' => get_stylesheet() );
		if ( $_wp_current_template_id ) {
			$context['template']        = $_wp_current_template_id;
			$context['template_source'] = local_annotate_template_source( $_wp_current_template_id, 'wp_template' );
		} elseif ( $template ) {
			$context['template_source'] = local_annotate_relative( $template );
		}
		if ( is_singular() ) {
			$context['post'] = get_queried_object_id();
		}
		printf(
			'<script type="application/json" id="annotate-context">%s</script>',
			wp_json_encode( $context, JSON_HEX_TAG | JSON_UNESCAPED_SLASHES )
		);
	},
	999
);
