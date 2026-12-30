shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Each face already has UVs on the original sheet. The roof, walls and trim
// have their own normals, so the sun can pick out individual folds.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool cool_base = false;
uniform bool lit_windows = false;
varying float height;
varying float upward;

void vertex() {
	height = VERTEX.y;
	upward = smoothstep(0.0, 0.6, NORMAL.y);
}

void fragment() {
	vec4 ink = texture(sheet, UV);
	float corners = smoothstep(0.32, 0.73, distance(SCREEN_UV, vec2(0.5)));
	// Cool piles under the pier, warm reflected light on the painted card.
	float above = cool_base ? smoothstep(-0.15, 0.11, height) : 1.0;
	vec3 paper = ink.rgb * (1.0 - corners * vec3(0.45, 0.32, 0.17));
	// The paint already has highlights. Leave room for sunlight on the roof.
	paper *= 1.0 - 0.32 * upward;
	ALBEDO = paper * mix(vec3(0.24, 0.48, 0.57), vec3(1.0), above);
	EMISSION = paper * above * vec3(0.33, 0.25, 0.16);
	if (lit_windows) {
		// Amber panes shine through the blue paper frame even on the shaded side.
		EMISSION += ink.rgb * vec3(0.64, 0.44, 0.19) * smoothstep(0.42, 0.9, ink.r);
	}
	ALPHA = ink.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
