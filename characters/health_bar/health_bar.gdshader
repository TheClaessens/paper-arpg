// A Health bar, Sticker look: a small rounded strip with an Ink line and no Cut edge, a Well
// track, a Red fill covering `fraction` of it from the left with an Ink line at its end, and the
// lost chunk in white up to `lost`. Under a quarter, the fill blinks twice a second. The quad
// always faces the camera, so the bar reads flat and upright on screen. Unshaded, like the Standees.
// A Theme doesn't reach a shader, so the colours of ui/theme/sticker.tres are copied here by hand.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 fill_color : source_color = vec4(1.0, 0.231, 0.306, 1.0); // Sticker red
uniform vec4 track_color : source_color = vec4(0.133, 0.114, 0.231, 1.0); // Sticker well
uniform vec4 lost_color : source_color = vec4(1.0); // Sticker cut_edge, white
uniform vec4 ink_color : source_color = vec4(0.078, 0.063, 0.122, 1.0); // Sticker ink
// The bar's size, its Ink line and its corners' radius, in viewport units: the quad's size in
// health_bar.tscn is `size` in world units.
uniform vec2 size = vec2(44.0, 10.0);
uniform float line = 2.0;
uniform float radius = 3.0;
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
	vec2 p = UV * size; // where this pixel is, in units from the top left
	// How far outside the rounded rectangle's straight part it is: past `radius`, off a corner.
	float corner = distance(p, clamp(p, vec2(radius), size - radius));
	if (corner > radius) {
		discard;
	}
	float x = (p.x - line) / (size.x - 2.0 * line); // 0 to 1 across the inside of the Ink line
	bool on_line = corner > radius - line || p.x < line || p.x > size.x - line || p.y < line || p.y > size.y - line;
	bool fill_end = x >= fraction && x < fraction + line / (size.x - 2.0 * line);
	bool blinked_off = low && fract(TIME * 2.0) >= 0.5;
	vec3 colour = track_color.rgb;
	if (on_line || fill_end) {
		colour = ink_color.rgb;
	} else if (x < fraction) {
		colour = blinked_off ? track_color.rgb : fill_color.rgb;
	} else if (x < lost) {
		colour = lost_color.rgb;
	}
	ALBEDO = colour;
}
