shader_type spatial;
// Only the paper covers the world. The open centre leaves the floor and the target visible.
render_mode unshaded, cull_disabled, shadows_disabled;

instance uniform bool golden = false;
instance uniform bool notch = false;
instance uniform bool crossed = false;
uniform vec3 ink : source_color = vec3(0.10, 0.18, 0.26);
uniform vec3 paper : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 gold : source_color = vec3(1.0, 0.76, 0.11);
uniform vec3 seal : source_color = vec3(0.74, 0.22, 0.15);
varying float radius;
varying vec2 at;

void vertex() {
	// Metres, so a larger area of effect doesn't thicken the line.
	radius = length(MODEL_MATRIX[0].xyz);
	at = VERTEX.xz * radius;
	if (crossed) {
		// Place it beside the fox, clear of both the Map arrow and the Loot card.
		POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX[3] + vec4(at.x - 1.25, -at.y + 0.16, 0.0, 0.0));
		// Only the cancellation cue belongs in front of props. The spot stays on the floor.
		POSITION.z = POSITION.w;
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	// Distance inside a paper ring with an ink line on both edges.
	float width = crossed ? 0.09 : 0.13;
	float inside = width * 0.5 - abs(length(at) - radius + width * 0.5);
	vec3 face = golden ? gold : paper;
	if (crossed) {
		// Both diagonals stop at the inside of the ring.
		float cross = min(0.065 - abs(abs(at.x) - abs(at.y)) * 0.707, radius - length(at));
		if (cross > inside) face = seal;
		inside = max(inside, cross);
	} else if (notch) {
		// The point touches the outer edge, so the notch never adds reach.
		float back = at.y + radius;
		float point = min((back - abs(at.x)) * 0.707, 0.22 - back - 0.32 * abs(at.x));
		if (point > 0.0) {
			inside = point;
			face = seal;
		}
	}
	float half_pixel = max(0.001, fwidth(inside) * 0.5);
	ALBEDO = mix(ink, face, smoothstep(0.028 - half_pixel, 0.028 + half_pixel, inside));
	ALPHA = smoothstep(-half_pixel, half_pixel, inside);
}
