shader_type spatial;
render_mode specular_disabled;

// The packs' models as printed card. tools/fold_scenery.gd puts each model's colours, turned into the
// garden's, on the corners of the mesh, so everything in a room draws at once and needs no picture of a pack.
uniform sampler2D paper : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shade : repeat_disable, filter_linear_mipmap;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 side = abs(facing);
	vec2 plane = side.y > 0.6 ? world.xz : (side.x > side.z ? world.zy : world.xy);
	float grain = dot(texture(paper, plane / 2.6).rgb, vec3(0.333)) / 0.62;
	// Darker at the foot, where a card meets the ground, but not on what lies flat on it.
	float foot = mix(0.66, 1.0, smoothstep(0.0, 0.3, world.y + step(0.9, facing.y)));
	// The same leaves throw their shadow here as on the paving (rendering/garden/stone.gdshader).
	vec2 leaves = abs(fract((world.xz + vec2(3.0, 5.0)) / 19.0) * 2.0 - 1.0);
	float shadow = (1.0 - texture(shade, leaves).r) * step(0.6, facing.y);
	float corners = smoothstep(0.32, 0.73, distance(SCREEN_UV, vec2(0.5)));
	vec3 ink = pow(COLOR.rgb, vec3(2.2)); // the corners hold sRGB, which 8 bits hold best
	ALBEDO = ink * mix(1.0, grain, 0.8) * foot * (1.0 - shadow * vec3(0.55, 0.48, 0.3))
			* (1.0 - corners * vec3(0.45, 0.32, 0.17));
	EMISSION = ALBEDO * vec3(0.10, 0.07, 0.04);
	ROUGHNESS = 1.0;
}
