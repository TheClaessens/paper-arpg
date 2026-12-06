shader_type canvas_item;
// The Fog of war fade (see GLOSSARY.md) of a map: alpha falls from 1 to 0 as the ground distance
// from the Character goes from `fade.x` to `fade.y` of Map reach. Ground distance is an ellipse
// on the map, its radii being reach in viewport units: across, and down shortened by the camera's tilt.

uniform vec2 centre;
uniform vec2 radii;
uniform vec2 fade = vec2(0.85, 1.0);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float distance_fraction = length((at - centre) / radii);
	COLOR.a *= 1.0 - smoothstep(fade.x, fade.y, distance_fraction);
}
