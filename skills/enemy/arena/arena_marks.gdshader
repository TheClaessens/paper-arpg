shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	// Leave the part of a wave beyond the walls off the scenery.
	if (ground.x < 1.0 || ground.x > 14.0 || ground.y < 1.0 || ground.y > 17.0) discard;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
