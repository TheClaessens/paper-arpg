// A Standee's card: the current frame plus its white Cut edge, drawn on a quad
// padded by `pad_px` on every side so the Cut edge has room. Unshaded: paper ignores scene lighting (revisit when lighting matters).
shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D tex : source_color, filter_nearest_mipmap;
uniform float pad_px = 8.0; // set by standee.gd, which also sizes the quad
uniform float cut_edge_px = 5.0;
uniform vec4 cut_edge_color : source_color = vec4(1.0);
uniform bool flip = false;
uniform bool flash = false; // a hit: the whole cut-out turns white
// Paints the picture (not its Cut edge) one flat colour, as much as fill's alpha: a Kenney sprite in
// cream, or Teleport's grey empty cut-out. The default leaves the picture as it is.
uniform vec4 fill : source_color = vec4(0.0);
// How much of the cut-out shows, 1 all of it, 0 none: a fade that keeps hard edges by leaving out
// a scattered share of its pixels (a dither), since alpha scissor can't draw it see-through. Set
// per mesh with set_instance_shader_parameter(): Teleport's ring fades with it.
instance uniform float opacity = 1.0;

float alpha_at(vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return 0.0;
	return texture(tex, uv).a;
}

void fragment() {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 uv = (UV * (size + 2.0 * pad_px) - pad_px) / size;
	if (flip) uv.x = 1.0 - uv.x;
	vec4 c = alpha_at(uv) > 0.0 ? texture(tex, uv) : vec4(0.0);

	// Dilate the silhouette: 16 directions at two radii covers thin parts.
	float border = 0.0;
	for (int i = 0; i < 16; i++) {
		vec2 dir = vec2(cos(TAU * float(i) / 16.0), sin(TAU * float(i) / 16.0)) / size;
		border = max(border, max(alpha_at(uv + dir * cut_edge_px), alpha_at(uv + dir * cut_edge_px * 0.5)));
	}

	ALBEDO = flash ? vec3(1.0) : mix(cut_edge_color.rgb, mix(c.rgb, fill.rgb, fill.a), c.a);
	ALPHA = max(c.a, border);
	// Interleaved gradient noise: a threshold from 0 to 1 that changes from pixel to pixel.
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) >= opacity) ALPHA = 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
