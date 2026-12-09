// A Health bar, Paper cut-out: a white Cut edge around a dark track, with a red fill covering
// `fraction` of it from the left and the lost chunk in surface up to `lost`. Under a quarter, the
// fill blinks twice a second. The quad always faces the camera, so the bar reads flat on screen.
// Unshaded, like the Standees.
// A Theme doesn't reach a shader, so its colours are copied here by hand: still the old Paper
// look's, until the Health bar takes the colours of ui/theme/sticker.tres (UI overhaul step 05).
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 fill_color : source_color = vec4(0.898, 0.282, 0.302, 1.0); // red #E5484D
uniform vec4 track_color : source_color = vec4(0.165, 0.161, 0.251, 1.0); // surface dark #2A2940
uniform vec4 lost_color : source_color = vec4(0.949, 0.902, 0.788, 1.0); // surface #F2E6C9
uniform vec4 edge_color : source_color = vec4(1.0); // the Cut edge, white
// How full the bar is, 0 to 1, where the lost chunk ends, and whether the fill blinks. Per bar,
// set by health_bar.gd.
instance uniform float fraction = 1.0;
instance uniform float lost = 1.0;
instance uniform bool low = false;

void vertex() {
	// Face the camera: the model's position with the camera's axes.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	// One rendered pixel, in UV: the world's own pixels, however many rows it renders.
	vec2 edge = fwidth(UV);
	vec2 inside = (UV - edge) / (1.0 - 2.0 * edge); // 0 to 1 across the inside of the Cut edge
	bool on_edge = any(lessThan(inside, vec2(0.0))) || any(greaterThan(inside, vec2(1.0)));
	bool blinked_off = low && fract(TIME * 2.0) >= 0.5;
	vec3 colour = track_color.rgb;
	if (on_edge) {
		colour = edge_color.rgb;
	} else if (inside.x < fraction) {
		colour = blinked_off ? track_color.rgb : fill_color.rgb;
	} else if (inside.x < lost) {
		colour = lost_color.rgb;
	}
	ALBEDO = colour;
}
