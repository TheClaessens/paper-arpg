shader_type canvas_item;
// The pencil on a Sticker (see GLOSSARY.md, and .scratch/ui-overhaul/spec.md, "The pencil technique",
// option A). `ui/sticker.gd` draws one quad over the Sticker and its edges, with UV set to each
// corner's position in the Sticker's own units (0,0 at its rect's top left, before the tilt). This
// shader paints every pixel of it from distances to the Sticker's rounded outlines: the face with
// its light and dark bands, the Ink base below it, then the Ink line and the white Cut edge around
// both. Before any of that the pixel's position is moved by noise, which wobbles every edge.

// Set by ui/sticker.gd from the Theme and the Sticker's exports.
uniform vec2 face_size;
uniform float corner_radius;
uniform float base;
uniform float ink_line;
uniform float cut_edge;
uniform float light_band;
uniform float dark_band;
uniform vec4 face_colour : source_color;
uniform vec4 light_colour : source_color;
uniform vec4 dark_colour : source_color;
uniform vec4 ink : source_color;
uniform vec4 cut_edge_colour : source_color;
uniform bool hatched;

// The wobble: how far, in units, the noise moves a pixel, from -wobble/2 to +wobble/2 on each axis,
// as an SVG feDisplacementMap with scale `wobble` does in the reference frames (3 soft, 7 rough).
// The noise's frequency and octaves are its FastNoiseLite's, in ui/sticker.tscn.
uniform float wobble = 3.0;
uniform sampler2D noise : filter_linear, repeat_enable;

// Hatching on the face: Ink stripes at `hatch_alpha`, below a line from `hatch_left` of the face's
// height on its left to `hatch_right` on its right. Angles are CSS's: 0 points up, clockwise.
uniform float hatch_width = 2.0;
uniform float hatch_step = 6.0;
uniform float hatch_angle = -58.0;
uniform float hatch_alpha = 0.32;
uniform float hatch_left = 0.68;
uniform float hatch_right = 0.52;
// Hatching on the base: solid Ink stripes `base_hatch_width` wide, Ink at `base_gap_alpha` between.
uniform float base_hatch_width = 3.0;
uniform float base_hatch_step = 5.5;
uniform float base_gap_alpha = 0.25;

// Signed distance from `p` to a box from 0,0 to `box_size` with corners rounded by `radius`:
// negative inside, 0 on the outline, positive outside. The standard rounded-box formula.
float rounded_box(vec2 p, vec2 box_size, float radius) {
	vec2 half_size = box_size / 2.0;
	vec2 q = abs(p - half_size) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// How much of the pixel lies inside a shape at distance `d`, `pixel` units being one pixel:
// 1 well inside, 0 well outside, and a one-pixel ramp across the outline that smooths it.
float inside(float d, float pixel) {
	return clamp(0.5 - d / pixel, 0.0, 1.0);
}

// How much of the pixel a stripe covers: stripes `width` wide, `step` apart, at CSS `angle`.
float stripes(vec2 p, float angle, float width, float step, float pixel) {
	vec2 across = vec2(sin(radians(angle)), -cos(radians(angle))); // from one stripe to the next
	float from_centre = abs(mod(dot(p, across) - width / 2.0 + step / 2.0, step) - step / 2.0);
	return inside(from_centre - width / 2.0, pixel);
}

void fragment() {
	float pixel = length(fwidth(UV)) * 0.7071; // units per screen pixel, so edges stay one pixel soft
	// Two lookups half the texture apart give two unrelated noises, one per axis. The texture has one
	// texel per unit, so the noise's frequency is per unit and the wobble looks the same at any size;
	// it is read at the Sticker's own position, not the screen's, so it never swims or flickers.
	vec2 noise_size = vec2(textureSize(noise, 0));
	vec2 n = vec2(texture(noise, UV / noise_size).r, texture(noise, (UV + noise_size / 2.0) / noise_size).r);
	vec2 p = UV + (n - 0.5) * wobble;

	float face = rounded_box(p, face_size, corner_radius);
	float plate = rounded_box(p, face_size + vec2(0.0, base), corner_radius); // the face and its base

	vec4 colour = face_colour;
	colour = mix(colour, light_colour, inside(p.y - light_band, pixel));
	colour = mix(colour, dark_colour, inside(face_size.y - dark_band - p.y, pixel));
	if (hatched) {
		float line = face_size.y * mix(hatch_left, hatch_right, p.x / face_size.x);
		float hatch = stripes(p, hatch_angle, hatch_width, hatch_step, pixel) * inside(line - p.y, pixel);
		colour.rgb = mix(colour.rgb, ink.rgb, hatch * hatch_alpha);
	}
	vec4 under = vec4(ink.rgb, mix(base_gap_alpha, 1.0, stripes(p, hatch_angle, base_hatch_width, base_hatch_step, pixel)));
	colour = mix(under, colour, inside(face, pixel));
	colour = mix(ink, colour, inside(plate, pixel));
	colour = mix(cut_edge_colour, colour, inside(plate - ink_line, pixel));
	colour.a *= inside(plate - ink_line - cut_edge, pixel);
	COLOR = colour;
}
