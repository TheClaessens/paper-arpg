// Printed front and a layer of brown cardboard just behind it. The two
// meshes share one material so their silhouette always changes together.
shader_type spatial;
render_mode cull_disabled, unshaded, alpha_to_coverage;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
// Which parts of the print come off as it wears, laid out as `tex`: hidden where it is above 0 and up
// to `wear`. Its steps must not blend into each other.
uniform sampler2D wear_map : filter_nearest, repeat_disable, hint_default_black;
uniform float wear = 0.0;
uniform vec2 frame_px;
uniform vec2 print_scale = vec2(1.0);
uniform vec2 margin_px;
uniform vec4 region_px;
uniform float pad_px;
uniform float cut_edge_px = 14.0;
uniform vec4 paper : source_color = vec4(1.0, 0.94, 0.76, 1.0);
uniform vec4 fibre : source_color = vec4(0.52, 0.28, 0.15, 1.0);
instance uniform bool backing = false;
uniform bool flip = false;
uniform bool flash = false;

// A sample past the current print must never pick up the neighbouring pose.
vec4 ink_at(vec2 p) {
	// Keep the eyes, paws and tiny envelope emblem legible at play size.
	vec4 ink = texture(tex, (p + region_px.xy) / vec2(textureSize(tex, 0)), -0.85);
	if (any(lessThan(p, vec2(0.0))) || any(greaterThan(p, region_px.zw))) {
		return vec4(0.0);
	}
	float part = texture(wear_map, (p + region_px.xy) / vec2(textureSize(tex, 0))).r;
	if (part > 0.05 && part < wear + 0.05) {
		return vec4(0.0);
	}
	return ink;
}

void fragment() {
	vec2 p = UV * (frame_px + 2.0 * pad_px) - pad_px;
	if (flip) p.x = frame_px.x - p.x;
	p = p * print_scale - margin_px;
	vec4 ink = ink_at(p);
	float cut = ink.a;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * TAU / 8.0;
		cut = max(cut, ink_at(p + vec2(cos(angle), sin(angle)) * cut_edge_px * print_scale).a);
	}
	vec3 print = mix(paper.rgb, ink.rgb, ink.a);
	ALBEDO = flash ? vec3(1.0) : (backing ? fibre.rgb : print);
	ALPHA = cut;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.55;
	ALPHA_TEXTURE_COORDINATE = p;
}
