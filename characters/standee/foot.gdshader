// A coloured paper top and bottom on a thin disc of laminated board.
shader_type spatial;
render_mode unshaded;

instance uniform vec4 dye : source_color = vec4(0.13, 0.25, 0.47, 1.0);
uniform vec4 board : source_color = vec4(0.66, 0.38, 0.21, 1.0);
uniform vec4 trim : source_color = vec4(1.0, 0.79, 0.37, 1.0);
varying vec3 point;
varying float top;

void vertex() {
	point = VERTEX;
	top = NORMAL.y;
}

void fragment() {
	float across = smoothstep(-0.3, 0.3, point.x);
	vec3 side = mix(board.rgb, dye.rgb, 0.78) * mix(1.05, 0.4, across);
	if (abs(point.y) > 0.029) side = board.rgb * 0.65;
	if (top > 0.5) {
		side = dye.rgb * mix(1.75, 0.8, across);
		// The upright card shades the lip around the slot.
		side *= mix(0.48, 1.0, smoothstep(0.0, 0.23, abs(point.z)));
		if (length(point.xz) > 0.323) side = trim.rgb * 0.85;
		if (abs(point.x) < 0.21 && abs(point.z) < 0.048) side *= 0.25;
	}
	// A strip of foil across the front rim, lined up with the tab.
	if (point.z > 0.21 && abs(point.x) < 0.016) {
		side = (abs(point.x) < 0.006 && top < 0.5) ? board.rgb * 0.55 : trim.rgb;
	}
	// Fine flecks of lighter stock in the ink, fixed to the foot as it moves.
	float fleck = fract(dot(floor(point * 94.0), vec3(0.424, 0.755, 0.671)));
	ALBEDO = mix(side, board.rgb, 0.1 * fleck * fleck);
}
