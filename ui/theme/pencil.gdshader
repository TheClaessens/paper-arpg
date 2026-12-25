shader_type canvas_item;
// The pencil on a Sticker (see GLOSSARY.md, and .scratch/ui-overhaul/spec.md, "The pencil technique",
// option A). `ui/sticker.gd` draws one quad over the Sticker and its edges, with UV set to each
// corner's position in the Sticker's own units (0,0 at its rect's top left, before the tilt). This
// shader paints every pixel of it from distances to the Sticker's rounded outlines: the face with
// its light and dark bands, the Ink base below it, then the Ink line and the ivory Cut edge around
// both. Before any of that the pixel's position is moved by noise, which wobbles every edge.
// A Skill slot adds the rest: the diamond, a face striped all over, the face shrunk on its base, and
// the Cooldown wedge (see .scratch/ui-overhaul/spec.md, shared rule 11).

// Each Sticker's own values, set by ui/sticker.gd from the Theme and its exports. They are instance
// uniforms: every Sticker shares the one material in ui/sticker.tscn, and these are kept per Sticker
// by the renderer, never written into the material or a scene file. Godot allows 16 per shader, so
// some come in pairs, each half named by a #define below it.
instance uniform vec2 face_size;
instance uniform vec3 plate_sizes;
#define corner_radius plate_sizes.x
#define base plate_sizes.y // how far the Ink base shows below the face
#define point plate_sizes.z // how far in the left end comes to a point, as on a Postal tag
instance uniform vec3 line_widths;
#define ink_line line_widths.x
#define cut_edge line_widths.y
#define rim line_widths.z // an Ink line outside the Cut edge
instance uniform vec2 band_heights;
#define light_band band_heights.x
#define dark_band band_heights.y
instance uniform vec4 face_colour;
instance uniform vec4 light_colour;
instance uniform vec4 dark_colour;
instance uniform vec4 ink;
instance uniform vec4 cut_edge_colour;
instance uniform bool hatched;
instance uniform bool perforated;
// The face is the rect's rounded box turned 45° about its centre. The base still shows straight
// down, and the bands and the Hatching turn with the face: light on its two upper edges, dark on its
// two lower ones, Hatching in its lower corner.
instance uniform bool diamond;
// When its alpha is above 0, the face is striped all over in this colour on `stripe_ground`, with no
// bands or Hatching, and `face_colour` shows only in the wedge.
instance uniform vec4 stripe_colour;
instance uniform vec4 stripe_ground;
instance uniform vec2 slot;
// The face is drawn at this share of its size about its centre, while the base keeps its full size.
#define face_scale slot.x
// The share of the face, from 12 o'clock clockwise, drawn in `face_colour` with an ivory line at
// each end: the share of the Cooldown done.
#define wedge slot.y
instance uniform vec3 wobbling;
// Where this Sticker reads the noise from, so two Stickers of one size don't wobble alike.
#define noise_start wobbling.xy
// The wobble: how far, in units, the noise moves a pixel, from -wobble/2 to +wobble/2 on each axis,
// as an SVG feDisplacementMap with scale `wobble` does in the reference frames (3 soft, 7 rough).
#define wobble wobbling.z

// The noise, one texel per unit. Its frequency and octaves are in ui/theme/pencil_noise.tres, shared with the maps.
uniform sampler2D noise : filter_linear, repeat_enable;

// Hatching on the face: Ink stripes at HATCH_ALPHA, below a line from HATCH_LEFT of the face's
// height on its left to HATCH_RIGHT on its right. Angles are CSS's: 0 points up, clockwise.
const float HATCH_WIDTH = 2.0;
const float HATCH_STEP = 6.0;
const float HATCH_ANGLE = -58.0;
const float HATCH_ALPHA = 0.13;
const float HATCH_LEFT = 0.68;
const float HATCH_RIGHT = 0.52;
// Hatching on the base: solid Ink stripes BASE_HATCH_WIDTH wide, Ink at BASE_GAP_ALPHA between.
const float BASE_HATCH_WIDTH = 3.0;
const float BASE_HATCH_STEP = 5.5;
const float BASE_GAP_ALPHA = 0.74;
// The diamond's Hatching: the same stripes at DIAMOND_HATCH_ANGLE, below the line from the right edge
// at DIAMOND_HATCH of the height to the bottom edge at DIAMOND_HATCH of the width.
const float DIAMOND_HATCH_ANGLE = -103.0;
const float DIAMOND_HATCH = 0.34;
// The stripes of a face striped all over.
const float STRIPE_WIDTH = 3.0;
const float STRIPE_STEP = 7.0;
// The ivory line at each end of the wedge.
const float WEDGE_EDGE = 3.0;

// Signed distance from `p` to a box from 0,0 to `box_size` with corners rounded by `radius`:
// negative inside, 0 on the outline, positive outside. The standard rounded-box formula.
float rounded_box(vec2 p, vec2 box_size, float radius) {
	vec2 half_size = box_size / 2.0;
	vec2 q = abs(p - half_size) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// `p` in the face's own units: on a diamond, turned back by 45° about the centre, so the face is
// an upright rounded box again.
vec2 to_face(vec2 p) {
	vec2 from_centre = p - face_size / 2.0;
	if (diamond) {
		from_centre = vec2(from_centre.x + from_centre.y, from_centre.y - from_centre.x) * sqrt(0.5);
	}
	return from_centre + face_size / 2.0;
}

// Signed distance from `p` to the face's outline, the face drawn at `scale` of its size. With a
// `point`, two straight cuts from the middle of the left side take off its left corners.
float face_shape(vec2 p, float scale) {
	vec2 centre = face_size / 2.0;
	vec2 q = (to_face(p) - centre) / scale + centre;
	float d = rounded_box(q, face_size, corner_radius);
	if (point > 0.0) {
		// The lower half folded onto the upper, so one cut serves both corners.
		vec2 folded = vec2(q.x, centre.y - abs(q.y - centre.y));
		d = max(d, dot(folded - vec2(0.0, centre.y), normalize(vec2(-centre.y, -point))));
	}
	return d * scale;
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

	vec2 local = to_face(at); // the pixel in the upright face, where the bands and stripes are drawn
	float stripe_angle = diamond ? DIAMOND_HATCH_ANGLE : HATCH_ANGLE;
	float face = face_shape(at, face_scale);
	// The face and its base: the full-size face, and the same shape `base` lower.
	float plate = min(face_shape(at, 1.0), face_shape(at - vec2(0.0, base), 1.0));

	vec4 colour = face_colour;
	float top = diamond ? min(local.x, local.y) : local.y; // how far in from the light edge
	float bottom = diamond ? max(local.x, local.y) : local.y;
	colour = mix(colour, light_colour, inside(top - light_band, pixel));
	colour = mix(colour, dark_colour, inside(face_size.y - dark_band - bottom, pixel));
	if (hatched) {
		float below = diamond ? local.x + local.y - face_size.x * (1.0 + DIAMOND_HATCH)
				: local.y - face_size.y * mix(HATCH_LEFT, HATCH_RIGHT, local.x / face_size.x);
		float hatch = stripes(local, stripe_angle, HATCH_WIDTH, HATCH_STEP, pixel) * inside(-below, pixel);
		colour.rgb = mix(colour.rgb, ink.rgb, hatch * HATCH_ALPHA);
	}
	if (stripe_colour.a > 0.0) {
		colour = mix(stripe_ground, stripe_colour, stripes(local, stripe_angle, STRIPE_WIDTH, STRIPE_STEP, pixel));
	}
	if (wedge > 0.0) {
		// Measured on the screen, so 12 o'clock is straight up on the diamond too.
		vec2 from_centre = at - face_size / 2.0;
		float turned = fract(atan(from_centre.x, -from_centre.y) / TAU); // 0 at 12 o'clock, clockwise
		colour = mix(colour, face_colour, step(turned, wedge));
		vec2 end = vec2(sin(wedge * TAU), -cos(wedge * TAU));
		float to_start = from_centre.y < 0.0 ? abs(from_centre.x) : 1e3;
		float to_end = dot(from_centre, end) > 0.0 ? abs(from_centre.x * end.y - from_centre.y * end.x) : 1e3;
		colour = mix(colour, cut_edge_colour, inside(min(to_start, to_end) - WEDGE_EDGE / 2.0, pixel));
	}
	// Fine printed rule inside the stamp. On an empty slot it stays visible over play.
	if (hatched || perforated || stripe_colour.a > 0.0) {
		float rule = inside(abs(face + 4.5) - 0.75, pixel);
		if (corner_radius >= face_size.x * 0.5 && face_size.x >= 40.0) {
			vec2 delta = local - face_size * 0.5;
			float count = round(face_size.x * PI / 7.0);
			float phase = atan(delta.y, delta.x) * count / TAU;
			rule *= 1.0 - smoothstep(0.10, 0.26, abs(fract(phase) - 0.5));
		}
		vec4 print_colour = stripe_colour.a > 0.0 ? ink : cut_edge_colour;
		colour = mix(colour, print_colour, rule * 0.68);
	}
	float base_stripe = stripes(local, stripe_angle, BASE_HATCH_WIDTH, BASE_HATCH_STEP, pixel);
	vec4 base_colour = vec4(ink.rgb, mix(BASE_GAP_ALPHA, 1.0, base_stripe));
	colour = mix(base_colour, colour, inside(face, pixel));
	colour = mix(ink, colour, inside(plate, pixel));
	if (cut_edge > 0.0) {
		colour = mix(cut_edge_colour, colour, inside(plate - ink_line, pixel));
	}
	if (rim > 0.0) {
		colour = mix(ink, colour, inside(plate - ink_line - cut_edge, pixel));
	}
	float edge = plate - ink_line - cut_edge - rim;
	if (perforated && cut_edge > 0.0) {
		// Half-round punches every 12 units, centred on each straight edge of the stamp.
		vec2 p = abs(local - face_size * 0.5);
		vec2 side = p - face_size * 0.5;
		float along = side.x > side.y ? p.y : p.x;
		float punch = length(vec2(mod(along + 6.0, 12.0) - 6.0, edge));
		edge = max(edge, 3.2 - punch);
	}
	colour.a *= inside(edge, pixel);
	COLOR = colour * COLOR; // the vertex colour carries the Sticker's modulate: a fade or a tint
}
