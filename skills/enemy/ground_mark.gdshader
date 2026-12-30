// What a Skill of an Enemy will reach, flat on the ground: an edge, and paint that fills it by the moment it lands.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform bool lane = false; // a lane fills along -Z, a circle from its middle
uniform vec2 size = vec2(1.0); // of the plane, in world units
uniform float filled = 0.0;
uniform float recovery = 0.0;
uniform vec3 paint : source_color = vec3(0.84, 0.16, 0.12);

void fragment() {
	if (recovery > 0.0) {
		vec2 p = (UV - 0.5) * 2.6;
		if (abs(length(p) - 1.25) > 0.05 || mod(atan(p.y, p.x), TAU) > TAU * recovery) discard;
		ALBEDO = vec3(1.0, 0.745, 0.318);
		ALPHA = 1.0;
	} else {
		vec2 p = (UV * 2.0 - 1.0) * size / 2.0;
		float edge = lane ? min(size.x / 2.0 - abs(p.x), size.y / 2.0 - abs(p.y)) : size.x / 2.0 - length(p);
		if (edge < 0.0) discard;
		float along = lane ? 1.0 - UV.y : length(p) / (size.x / 2.0);
		ALBEDO = paint;
		ALPHA = max(0.78 * (1.0 - step(0.05, edge)), along < filled ? 0.42 : 0.16);
	}
}
