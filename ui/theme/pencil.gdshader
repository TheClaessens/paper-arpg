shader_type canvas_item;
// The pencil on a Sticker (see GLOSSARY.md, and .scratch/ui-overhaul/spec.md, "The pencil technique",
// option A). `ui/sticker.gd` draws one quad over the Sticker and its edges, with UV set to each
// corner's position in the Sticker's own units (0,0 at its rect's top left, before the tilt). This
// shader paints every pixel of it from distances to the Sticker's rounded outlines: the face with
// its light and dark bands, the Ink base below it, then the Ink line and the white Cut edge around
// both. Before any of that the pixel's position is moved by noise, which wobbles every edge.

// Each Sticker's own values, set by ui/sticker.gd from the Theme and its exports. They are instance
// uniforms: every Sticker shares the one material in ui/sticker.tscn, and these are kept per Sticker
// by the renderer, never written into the material or a scene file.
instance uniform vec2 face_size;
instance uniform float corner_radius;
instance uniform float base;
instance uniform float ink_line;
instance uniform float cut_edge;
instance uniform float light_band;
instance uniform float dark_band;
instance uniform vec4 face_colour;
instance uniform vec4 light_colour;
instance uniform vec4 dark_colour;
instance uniform vec4 ink;
instance uniform vec4 cut_edge_colour;
instance uniform bool hatched;
// The wobble: how far, in units, the noise moves a pixel, from -wobble/2 to +wobble/2 on each axis,
// as an SVG feDisplacementMap with scale `wobble` does in the reference frames (3 soft, 7 rough).
instance uniform float wobble;
// Where this Sticker reads the noise from, so two Stickers of one size don't wobble alike.
instance uniform vec2 noise_start;

// The noise, one texel per unit. Its frequency and octaves are its FastNoiseLite's, in sticker.tscn.
uniform sampler2D noise : filter_linear, repeat_enable;

// Hatching on the face: Ink stripes at HATCH_ALPHA, below a line from HATCH_LEFT of the face's
// height on its left to HATCH_RIGHT on its right. Angles are CSS's: 0 points up, clockwise.
const float HATCH_WIDTH = 2.0;
const float HATCH_STEP = 6.0;
const float HATCH_ANGLE = -58.0;
const float HATCH_ALPHA = 0.32;
const float HATCH_LEFT = 0.68;
const float HATCH_RIGHT = 0.52;
// Hatching on the base: solid Ink stripes BASE_HATCH_WIDTH wide, Ink at BASE_GAP_ALPHA between.
const float BASE_HATCH_WIDTH = 3.0;
const float BASE_HATCH_STEP = 5.5;
const float BASE_GAP_ALPHA = 0.25;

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
	// Units per screen pixel, the same at any tilt, so every edge stays one pixel soft.
	float pixel = length(dFdx(UV));
	// Two lookups half the texture apart give two unrelated noises, one per axis. With one texel per
	// unit the noise's frequency is per unit, so the wobble looks the same at any size; it is read at
	// the Sticker's own position, not the screen's, so it never swims or flickers.
	vec2 noise_size = vec2(textureSize(noise, 0));
	vec2 read_at = (UV + noise_start) / noise_size;
	vec2 shift = vec2(texture(noise, read_at).r, texture(noise, read_at + 0.5).r) - 0.5;
	vec2 at = UV + shift * wobble;

	float face = rounded_box(at, face_size, corner_radius);
	float plate = rounded_box(at, face_size + vec2(0.0, base), corner_radius); // the face and its base

	vec4 colour = face_colour;
	colour = mix(colour, light_colour, inside(at.y - light_band, pixel));
	colour = mix(colour, dark_colour, inside(face_size.y - dark_band - at.y, pixel));
	if (hatched) {
		float hatch_top = face_size.y * mix(HATCH_LEFT, HATCH_RIGHT, at.x / face_size.x);
		float hatch = stripes(at, HATCH_ANGLE, HATCH_WIDTH, HATCH_STEP, pixel) * inside(hatch_top - at.y, pixel);
		colour.rgb = mix(colour.rgb, ink.rgb, hatch * HATCH_ALPHA);
	}
	float base_stripe = stripes(at, HATCH_ANGLE, BASE_HATCH_WIDTH, BASE_HATCH_STEP, pixel);
	vec4 base_colour = vec4(ink.rgb, mix(BASE_GAP_ALPHA, 1.0, base_stripe));
	colour = mix(base_colour, colour, inside(face, pixel));
	colour = mix(ink, colour, inside(plate, pixel));
	colour = mix(cut_edge_colour, colour, inside(plate - ink_line, pixel));
	colour.a *= inside(plate - ink_line - cut_edge, pixel);
	COLOR = colour;
}
