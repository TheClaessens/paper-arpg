// A painting laid on a model by tools/paint_scenery.py. Its light and shade are painted, so every face takes
// the sun as the ground does, and shows only the shadows that fall on it.
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// What is painted at `uv`, a little greyer and cooler than Codex paints, like the walls, and darker in the
// corners of the screen, like everything else.
vec3 painted(vec4 print, vec2 screen_uv) {
	vec3 ink = mix(vec3(dot(print.rgb, vec3(0.3, 0.59, 0.11))), print.rgb, 0.84) * vec3(0.97, 0.98, 1.06);
	float corners = smoothstep(0.32, 0.73, distance(screen_uv, vec2(0.5)));
	return ink * (1.0 - corners * vec3(0.45, 0.32, 0.17));
}
