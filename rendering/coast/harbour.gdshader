shader_type spatial;
render_mode specular_disabled;

uniform sampler2D water : source_color, repeat_disable, filter_linear_mipmap;
instance uniform vec3 tower;
instance uniform vec3 boat;
instance uniform vec3 skiff;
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
	waves *= 1.27 + glint * smoothstep(0.08, 0.35, waves.g);
	// A broken line of foam and a contact shadow where each piece meets the sea.
	vec2 width = vec2(1.0, 3.2);
	float shore = min(length(across(world - tower.xz) * width), length(across(world - boat.xz) * width));
	shore = min(shore, length(across(world - skiff.xz) * width));
	shore += 0.54 * waves.b + 0.08 * glint;
	float foam = 1.0 - smoothstep(0.0, 0.082, abs(shore - 0.94));
	vec3 shade = waves * mix(0.32, 1.0, smoothstep(0.66, 1.22, shore));
	ALBEDO = shade + vec3(0.34, 0.68, 0.72) * foam * smoothstep(0.06, 0.15, waves.g);
}
