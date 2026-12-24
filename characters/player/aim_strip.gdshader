shader_type spatial;
// How far a Skill reaches beside its way to the spot it is aimed at: a strip with round ends, see-through
// inside an orange edge.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec2 size = vec2(2.0, 4.0); // in world units, across and along
uniform bool cancelling = false;
uniform vec3 orange : source_color = vec3(0.88, 0.42, 0.06);
uniform vec3 grey : source_color = vec3(0.44, 0.46, 0.5);
uniform float edge = 0.07; // how wide the edge is, in world units

void fragment() {
	vec2 at = abs((UV - 0.5) * size);
	float radius = size.x / 2.0;
	float inside = radius - length(vec2(at.x, max(0.0, at.y - (size.y / 2.0 - radius))));
	ALBEDO = cancelling ? grey : orange;
	ALPHA = inside < 0.0 ? 0.0 : (inside < edge ? 0.9 : 0.2);
}
