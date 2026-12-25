// The water of a Pond: flat blue paper with paler strips drifting over it and a light edge at the bank.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 deep : source_color = vec3(0.16, 0.42, 0.55);
uniform vec3 pale : source_color = vec3(0.45, 0.70, 0.76);
uniform vec3 foam : source_color = vec3(0.94, 0.95, 0.86);
varying vec2 at; // in the world, on the ground
varying float bank; // 1 at a corner on the bank, 0 in the middle of the water

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	bank = COLOR.r;
}

void fragment() {
	float wave = sin(at.x * 1.7 + sin(at.y * 1.3 + TIME * 0.5) * 1.4) + sin(at.y * 4.2 - TIME * 0.7 + at.x);
	ALBEDO = mix(deep, pale, step(1.35, wave) * 0.7 + 0.12 * bank);
	ALBEDO = mix(ALBEDO, foam, step(0.86 + 0.05 * sin(at.x * 5.0 + at.y * 4.0 + TIME), bank));
}
