shader_type spatial;
render_mode cull_disabled, specular_disabled;

// The GridMap pieces still determine depth, collision and the stair profile.
// Project the paper in world space so the grain and shadows cross cell boundaries.
uniform sampler2D paper : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shade : repeat_disable, filter_linear_mipmap;
uniform bool masonry = false;
uniform float height = 1.0;
varying vec3 world;
varying vec3 facing;

void vertex() {
	VERTEX.y *= height;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 plane = world.xz;
	if (masonry && facing.y < 0.6) {
		plane = vec2(facing.x > facing.z ? world.z : world.x, world.y * 1.8);
	}
	vec3 stone = texture(paper, plane / (masonry ? 4.0 : 6.0)).rgb * vec3(1.0, 1.13, 1.23);
	if (masonry) {
		stone *= vec3(1.14, 1.19, 1.29) * mix(0.46, 1.02, smoothstep(0.0, 0.52, world.y));
	}
	// Mirror the dapple at its edges, keeping it still as the camera moves.
	vec2 leaves = abs(fract((world.xz + vec2(3.0, 5.0)) / 19.0) * 2.0 - 1.0);
	float shadow = 1.0 - texture(shade, leaves).r;
	float corners = smoothstep(0.29, 0.72, distance(SCREEN_UV, vec2(0.5)));
	ALBEDO = stone * (1.0 - shadow * vec3(0.79, 0.68, 0.39)) * (1.0 - corners * vec3(0.44, 0.34, 0.19));
	ROUGHNESS = 1.0;
}
