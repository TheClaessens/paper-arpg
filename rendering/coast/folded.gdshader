shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Each face already has UVs on the original sheet. The roof, walls and trim
// have their own normals, so the sun can pick out individual folds.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	vec4 ink = texture(sheet, UV);
	float corners = smoothstep(0.32, 0.73, distance(SCREEN_UV, vec2(0.5)));
	// Cool piles under the pier, warm reflected light on the painted card.
	float above = smoothstep(-0.15, 0.11, height);
	vec3 paper = ink.rgb * (1.0 - corners * vec3(0.45, 0.32, 0.17));
	ALBEDO = paper * mix(vec3(0.24, 0.48, 0.57), vec3(1.0), above);
	EMISSION = paper * above * vec3(0.33, 0.25, 0.16);
	ROUGHNESS = 1.0;
	ALPHA = ink.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
