---
name: wp-block-theme
description: Creates or changes a WordPress block theme in public/wp-content/themes - theme.json (version 3), templates, template parts, patterns and style variations. Use when the user wants to change how the site looks - colours, fonts, spacing, header, footer, page layouts, a new page template - or start the site's theme.
---

# Work on a block theme

Client sites use a block theme, so the client can edit in the Site Editor. Look up theme.json keys in Context7 (`/wordpress/gutenberg`, "theme.json reference") rather than guessing.

## Start a theme

Either a child of the default theme (fast, inherits every template):

```bash
bin/wp scaffold child-theme acme --parent_theme=twentytwentyfive --activate
```

Or a standalone theme (no dependency on a default theme being installed on the live server):

```
public/wp-content/themes/acme/
  style.css            header only
  theme.json
  functions.php        optional, enqueues and theme supports
  templates/index.html (required), single.html, page.html, archive.html, 404.html
  parts/header.html, parts/footer.html
  patterns/*.php
  styles/*.json        style variations (optional)
```

`style.css`:

```css
/*
Theme Name: Acme
Version: 0.1.0
Requires at least: 7.0
Requires PHP: 8.2
Text Domain: acme
*/
```

`theme.json`:

```json
{
	"$schema": "https://schemas.wp.org/trunk/theme.json",
	"version": 3,
	"settings": {
		"appearanceTools": true,
		"layout": { "contentSize": "720px", "wideSize": "1200px" },
		"color": {
			"palette": [
				{ "slug": "base", "color": "#ffffff", "name": "Base" },
				{ "slug": "contrast", "color": "#111111", "name": "Contrast" },
				{ "slug": "accent", "color": "#2271b1", "name": "Accent" }
			]
		}
	},
	"styles": {
		"color": { "background": "var(--wp--preset--color--base)", "text": "var(--wp--preset--color--contrast)" }
	},
	"templateParts": [
		{ "name": "header", "area": "header", "title": "Header" },
		{ "name": "footer", "area": "footer", "title": "Footer" }
	]
}
```

`templates/index.html`:

```html
<!-- wp:template-part {"slug":"header","area":"header"} /-->

<!-- wp:group {"tagName":"main","layout":{"type":"constrained"}} -->
<main class="wp-block-group">
	<!-- wp:post-title {"level":1} /-->
	<!-- wp:post-content {"layout":{"type":"constrained"}} /-->
</main>
<!-- /wp:group -->

<!-- wp:template-part {"slug":"footer","area":"footer"} /-->
```

Activate: `bin/wp theme activate acme`.

## Rules

- Design through `theme.json` (palette, font sizes, spacing scale, element and block styles) before writing CSS. Extra CSS goes in `style.css` or an enqueued file, using the `--wp--preset--*` variables.
- Block markup in templates, parts and patterns must be exactly what the editor would save. Keep it simple: groups, columns, core blocks, self-closing comments. Invalid markup shows "This block contains unexpected or invalid content".
- Patterns: `patterns/<name>.php` with a header (`Title:`, `Slug: acme/<name>`, `Categories:`), translatable text through `esc_html_e()`. Prefer a pattern over a custom block for static layouts.
- Fonts: bundle the font files in the theme and register them in `theme.json` under `settings.typography.fontFamilies` with `fontFace`. Don't load Google Fonts from their CDN (privacy).
- Never edit `twenty*` themes; a child theme or your own theme only.

## The database overrides your files

Anything changed in the Site Editor (templates, parts, global styles) is saved in the database and wins over the theme files. When a file edit doesn't show up:

```bash
bin/wp post list --post_type=wp_template,wp_template_part,wp_global_styles --fields=ID,post_name,post_type
```

Ask the user before deleting those customizations (`bin/wp post delete <ID> --force`). To pull Site Editor work back into files, the official Create Block Theme plugin can save it to the theme: `bin/wp plugin install create-block-theme --activate`.

Check with skill `wp-verify`.
