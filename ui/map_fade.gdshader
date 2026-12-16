shader_type canvas_item;
// What a map's floor or walls drew, as a whole (a CanvasGroup), in pencil and, on the Minimap,
// faded into the Fog of war (see GLOSSARY.md).
// The pencil is the Sticker's (ui/theme/pencil.gdshader), made to fit a drawing that is not a
// rect: each pixel shows what the group drew at a place moved by the same noise, which wobbles every
// edge; and with `hatched`, Ink stripes run over all of it, the maps' rooms' Hatching. Both are read
// at the pixel's place on the Dungeon, `scroll` being where the Character stands on the map, so they
// stay on the Dungeon as the map moves, and the floor and walls, moved alike, stay together.
// The fade, the one gradient, only on the Minimap (`radial`): alpha falls from 1 to 0 as the ground
// distance from the Character goes from `fade.x` to `fade.y` of Map reach; ground distance is an
// ellipse on the map, its radii being reach in viewport units: across, and down shortened by the
// camera's tilt. The room the Character is in, `room`, is spared: within it alpha stays 1, falling to
// 0 from `room_fade.x` to `room_fade.y` metres outside it, so a big room never fades under the
// Character's feet. The Map overlay draws every Explored cell at `strength`, see-through so play
// shows under it, and nothing inside the box `clear` around the Character, fading in over CLEAR_FADE.

uniform vec2 centre;
uniform vec2 radii;
uniform vec2 fade = vec2(0.85, 1.0);
uniform bool radial = true;
// The room or corridor the Character is in, on the ground: position, then size, in metres.
uniform vec4 room;
uniform vec2 room_fade = vec2(1.0, 2.0);
// From the map to the ground: the camera's flattened axes, metres a unit along each, and the
// Character's ground position.
uniform vec2 right;
uniform vec2 back;
uniform vec2 per_unit;
uniform vec2 origin;
uniform vec2 scroll;
// How far, in units, the noise moves a pixel, from -wobble/2 to +wobble/2 on each axis.
uniform float wobble = 4.0;
uniform bool hatched = false;
uniform vec4 ink : source_color;
// How strongly the whole group is drawn: a uniform, not a colour's alpha, since lines that overlap
// in one colour's alpha would add up.
uniform float strength = 1.0;
uniform vec4 clear; // the clear zone's centre and half-size, in units; none while its half-size is 0

// The noise, one texel per unit: the Sticker's, ui/theme/pencil_noise.tres.
uniform sampler2D noise : filter_linear, repeat_enable;
uniform sampler2D group : hint_screen_texture, filter_linear; // what the CanvasGroup drew

// The maps' rooms' Hatching: Ink stripes HATCH_WIDTH wide, HATCH_STEP apart, Ink at HATCH_ALPHA.
// HATCH_ANGLE is the direction across the stripes, CSS's way (0 up, clockwise): 122 is the frame's
// upright stripes turned 32° clockwise, the same slant as the Sticker's Hatching at -58.
const float HATCH_WIDTH = 2.5;
const float HATCH_STEP = 8.0;
const float HATCH_ANGLE = 122.0;
const float HATCH_ALPHA = 0.15;
// How far the clear zone's edge fades in, in units: MapView.CLEAR_FADE.
const float CLEAR_FADE = 8.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 on_dungeon = at - centre + scroll;
	vec2 noise_size = vec2(textureSize(noise, 0));
	vec2 read_at = on_dungeon / noise_size;
	vec2 shift = vec2(texture(noise, read_at).r, texture(noise, read_at + 0.5).r) - 0.5;
	// Screen UV a unit, from how both change from one pixel to the next: the map is never turned.
	vec2 uv_per_unit = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
	COLOR = textureLod(group, SCREEN_UV + shift * wobble * uv_per_unit, 0.0);
	if (hatched) {
		vec2 across = vec2(sin(radians(HATCH_ANGLE)), -cos(radians(HATCH_ANGLE)));
		float from_middle = abs(mod(dot(on_dungeon, across), HATCH_STEP) - HATCH_STEP / 2.0);
		float stripe = clamp(HATCH_WIDTH / 2.0 + 0.5 - from_middle, 0.0, 1.0); // one pixel soft
		COLOR.rgb = mix(COLOR.rgb, ink.rgb, stripe * HATCH_ALPHA);
	}
	if (radial) { // copied by hand in MapView.floor_strength(), which hides Enemy dots: keep in step
		float distance_fraction = length((at - centre) / radii);
		vec2 offset = at - centre;
		vec2 ground = origin + right * (offset.x * per_unit.x) + back * (offset.y * per_unit.y);
		vec2 outside = max(abs(ground - room.xy - room.zw / 2.0) - room.zw / 2.0, 0.0);
		COLOR.a *= max(1.0 - smoothstep(fade.x, fade.y, distance_fraction),
				1.0 - smoothstep(room_fade.x, room_fade.y, length(outside)));
	}
	COLOR.a *= strength;
	if (clear.z > 0.0) { // copied by hand in MapView.floor_strength(): keep in step
		COLOR.a *= smoothstep(0.0, CLEAR_FADE, length(max(abs(at - clear.xy) - clear.zw, vec2(0.0))));
	}
}
