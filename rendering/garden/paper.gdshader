shader_type spatial;
render_mode cull_disabled, unshaded;

// A single batch of cutouts shares a sheet. Each one carries its own rectangle.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;

void vertex() {
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}

void fragment() {
	vec4 print = texture(sheet, UV);
	float corners = smoothstep(0.32, 0.73, distance(SCREEN_UV, vec2(0.5)));
	ALBEDO = print.rgb * (1.0 - corners * vec3(0.45, 0.32, 0.17));
	ALPHA = print.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
