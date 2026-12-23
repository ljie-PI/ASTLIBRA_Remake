shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// Subtle inverted-hull ink silhouette outline for 45-degree character & equipment readability.
uniform vec4 outline_color : source_color = vec4(0.06, 0.05, 0.08, 1.0);
uniform float outline_width : hint_range(0.0, 0.05) = 0.014;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
