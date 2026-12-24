// A Health bar, Sticker look: a small rounded strip with an Ink line and no Cut edge, a Well
// track, a fill (Red for an Enemy) covering `fraction` of it from the left with an Ink line at its end, and the
// lost chunk in ivory up to `lost`. Under a quarter, the fill blinks twice a second. The quad
// always faces the camera, so the bar reads flat and upright on screen. Unshaded, like the Standees.
// A Theme doesn't reach a shader, so the colours of ui/theme/sticker.tres are copied here by hand.
shader_type spatial;
render_mode unshaded, cull_disabled;

instance uniform vec4 fill_color : source_color = vec4(0.875, 0.282, 0.220, 1.0); // Sticker red
uniform vec4 track_color : source_color = vec4(0.129, 0.247, 0.408, 1.0); // Sticker well
uniform vec4 lost_color : source_color = vec4(1.0, 0.957, 0.835, 1.0); // Sticker cut_edge
uniform vec4 ink_color : source_color = vec4(0.086, 0.184, 0.341, 1.0); // Sticker ink
// The bar's size, its Ink line and its corners' radius, in viewport units: the quad's size in
// health_bar.tscn is `size` in world units.
uniform vec2 size = vec2(44.0, 10.0);
uniform float line_width = 2.0;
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
	// The Ink line, at least one rendered pixel wide: the pixelated view renders a unit smaller
	// than a pixel, and a thinner line would fall between the pixels.
	vec2 line = max(vec2(line_width), fwidth(UV) * size);
	float x = (p.x - line.x) / (size.x - 2.0 * line.x); // 0 to 1 across the inside of the Ink line
	bool on_line = corner > max(radius - max(line.x, line.y), 0.0) // never below 0: all would be line
			|| any(lessThan(p, line)) || any(greaterThan(p, size - line));
	bool fill_end = x >= fraction && x < fraction + line.x / (size.x - 2.0 * line.x);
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
