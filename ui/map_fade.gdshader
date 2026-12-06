shader_type canvas_item;
// The Fog of war fade (see GLOSSARY.md) of a map, the one gradient. On the Minimap (`radial`) alpha
// falls from 1 to 0 as the ground distance from the Character goes from `fade.x` to `fade.y` of
// Map reach; ground distance is an ellipse on the map, its radii being reach in viewport units:
// across, and down shortened by the camera's tilt. On the overlay it is the `fog` texture's value
// at the pixel's ground point instead: one texel per cell from `fog_cells.position`, 0 at an exit.
// `strength` scales the whole group, which is why it is not a colour's alpha: lines that overlap
// in one colour's alpha would add up.
// Nothing is drawn inside the box `clear`, fading in over 8 units.

uniform vec2 centre;
uniform vec2 radii;
uniform vec2 fade = vec2(0.85, 1.0);
uniform bool radial = true;
uniform sampler2D fog : filter_linear, repeat_disable;
uniform vec4 fog_cells;
uniform vec2 right;
uniform vec2 back;
uniform vec2 per_unit;
uniform vec2 origin;
uniform vec4 clear; // centre and half-size, in the map's units
uniform float strength = 1.0;

uniform sampler2D group : hint_screen_texture, filter_linear; // what the CanvasGroup drew

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR = textureLod(group, SCREEN_UV, 0.0);
	if (radial) {
		float distance_fraction = length((at - centre) / radii);
		COLOR.a *= 1.0 - smoothstep(fade.x, fade.y, distance_fraction);
	} else {
		vec2 offset = at - centre;
		vec2 ground = origin + right * (offset.x * per_unit.x) + back * (offset.y * per_unit.y);
		COLOR.a *= texture(fog, (ground - fog_cells.xy) / fog_cells.zw).r;
	}
	COLOR.a *= strength;
	if (clear.z > 0.0) {
		COLOR.a *= smoothstep(0.0, 8.0, length(max(abs(at - clear.xy) - clear.zw, vec2(0.0))));
	}
}
