shader_type canvas_item;
// Cuts a Skill's or a Node's picture to its button's shape and colours it for the button's state
// (see ui/skill_picture.gd). A pixel's place is its UV, from the picture's own corner to corner.

// One material serves every picture; these are each picture's own.
instance uniform bool diamond = false; // cut to a square on its corner, else to a circle
instance uniform float fade = 0.0; // how far its colours are drained
instance uniform float printed = 0.0; // 1 is a dark print in one colour
// The share, clockwise from 12 o'clock, that is in full colour all the same: the Cooldown done.
instance uniform float wedge = 0.0;

uniform vec3 ink = vec3(0.063, 0.129, 0.239); // the print's darkest tone
uniform vec3 pale = vec3(0.42, 0.52, 0.63); // and its lightest
uniform vec3 paper = vec3(1.0, 0.957, 0.835); // a faded picture's lightest tone, and the wedge's edges

// The diamond's corner radius, as a share of the picture's width.
const float DIAMOND_CORNER = 0.157;
// Half the width of the ivory line at each end of the wedge, as a share of the picture's width.
const float WEDGE_EDGE = 0.012;

varying vec4 tint; // the picture's modulate: in fragment() COLOR already holds the texture too

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	vec2 from_centre = UV - 0.5;
	float pixel = length(dFdx(UV));

	float light = dot(colour.rgb, vec3(0.3, 0.59, 0.11));
	vec3 shown = mix(colour.rgb, mix(ink, paper, light), fade);
	shown = mix(shown, mix(ink, pale, smoothstep(0.1, 1.0, light)), printed);
	if (wedge > 0.0) {
		float turned = fract(atan(from_centre.x, -from_centre.y) / TAU); // 0 at 12 o'clock, clockwise
		shown = mix(shown, colour.rgb, step(turned, wedge));
		vec2 end = vec2(sin(wedge * TAU), -cos(wedge * TAU));
		float to_start = from_centre.y < 0.0 ? abs(from_centre.x) : 1.0;
		float to_end = dot(from_centre, end) > 0.0 ? abs(from_centre.x * end.y - from_centre.y * end.x) : 1.0;
		shown = mix(shown, paper, clamp(0.5 - (min(to_start, to_end) - WEDGE_EDGE) / pixel, 0.0, 1.0));
	}

	float edge = length(from_centre) - 0.5; // how far outside the shape: negative inside
	if (diamond) {
		// Turned back 45° it is an upright square with rounded corners, half as wide as this from its centre.
		vec2 upright = abs(vec2(from_centre.x + from_centre.y, from_centre.y - from_centre.x)) * sqrt(0.5);
		vec2 past = upright - (0.5 * sqrt(0.5) - DIAMOND_CORNER);
		edge = length(max(past, 0.0)) + min(max(past.x, past.y), 0.0) - DIAMOND_CORNER;
	}
	COLOR = vec4(shown, colour.a * clamp(-edge / pixel, 0.0, 1.0)) * tint;
}
