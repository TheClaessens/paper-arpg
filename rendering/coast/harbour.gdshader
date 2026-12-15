shader_type spatial;
render_mode specular_disabled;

uniform sampler2D water : source_color, repeat_disable, filter_linear_mipmap;
varying vec2 world;

// Lay the bands of painted water parallel to the bottom of the view.
vec2 across(vec2 ground) {
	return vec2(ground.x - ground.y, ground.x + ground.y) * 0.707107;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 sea = across(world);
	vec2 folded = abs(fract(sea / vec2(13.0, 10.0)) * 2.0 - 1.0);
	vec3 waves = texture(water, folded).rgb;
	float glint = sin(sea.x * 4.0 + TIME * 1.6) * sin(sea.y * 8.0 - TIME);
	ALBEDO = waves * (1.27 + glint * smoothstep(0.08, 0.35, waves.g));
}
