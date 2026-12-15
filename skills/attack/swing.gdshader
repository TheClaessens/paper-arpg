// The Attack's swing: a wedge of a disc, flat on the ground, pointing along -Z.
// Drawn on a 2×2 plane scaled to the Range, so the disc's rim is the Range.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float half_sweep = 1.0472; // radians, either side of -Z
uniform float inner = 0.15; // hole in the middle, as a share of the Range
uniform float alpha = 0.0;
uniform vec3 paper : source_color = vec3(1.0, 0.98, 0.84);
uniform vec3 ink : source_color = vec3(0.1, 0.28, 0.53);
uniform vec3 seal : source_color = vec3(0.96, 0.24, 0.12);

void fragment() {
	vec2 p = UV * 2.0 - 1.0; // x right, y toward +Z
	float r = length(p);
	if (r > 1.0 || r < inner || alpha <= 0.0) discard;
	float angle = atan(p.x, -p.y);
	if (abs(angle) > half_sweep) discard;

	// A folded strip tapers to a point at each end. A Burst has no ends.
	float taper = half_sweep >= PI ? 1.0 : 1.0 - pow(abs(angle) / half_sweep, 2.0);
	float fold = 0.97 - 0.18 * taper;
	float rim = 0.97 - 0.11 * taper;
	float strip = smoothstep(fold - 0.008, fold, r);
	vec3 colour = mix(paper, ink, strip * (1.0 - smoothstep(rim, rim + 0.008, r)));
	// A second, broken line sweeps out as the paper fades.
	float arc = 0.86 - alpha * 0.72;
	float dash = step(0.1, cos(32.0 * angle - 25.0 * r)) * (1.0 - smoothstep(0.016, 0.03, abs(r - arc)));
	ALBEDO = mix(colour, seal, dash);
	ALPHA = alpha * (0.33 + 1.48 * max(strip, dash));
}
