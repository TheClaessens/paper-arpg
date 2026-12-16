shader_type spatial;
render_mode cull_disabled, specular_disabled;

// The same GridMap meshes and visible wall heights as the garden.
uniform sampler2D boards : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float height = 1.0;
uniform bool rail = false;
varying vec3 world;
varying vec3 facing;

void vertex() {
	VERTEX.y *= height;
	// Continue the posts down to the waterline.
	if (rail && VERTEX.y < 0.001) {
		VERTEX.y = -0.46;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 plane = world.xz;
	bool side = facing.y < 0.6;
	if (side) {
		plane = vec2(facing.x > facing.z ? world.z : world.x, -world.y);
	}
	vec3 grain = texture(boards, plane / vec2(5.5, 4.2)).rgb;
	if (rail) {
		// Dark painted sides and a sun-bleached timber cap.
		grain *= side ? vec3(0.13, 0.41, 0.48) * mix(0.5, 1.1, clamp(world.y / height, 0.0, 1.0)) : vec3(0.72, 0.64, 0.53);
	} else {
		grain *= side ? vec3(0.34, 0.21, 0.12) : vec3(0.86, 0.89, 0.92);
	}
	float corners = smoothstep(0.29, 0.72, distance(SCREEN_UV, vec2(0.5)));
	ALBEDO = grain * (1.0 - corners * vec3(0.56, 0.44, 0.26));
	ROUGHNESS = 1.0;
}
