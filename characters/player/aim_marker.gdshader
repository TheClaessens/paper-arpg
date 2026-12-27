// The Range guide, target and airmail chevrons. The paper spot draws over them.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

instance uniform bool route = false;
instance uniform bool golden = false;
uniform bool cancelling = false;
uniform vec3 ink : source_color = vec3(0.10, 0.18, 0.26);
uniform vec3 blue : source_color = vec3(0.15, 0.30, 0.50);
uniform vec3 ivory : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 seal : source_color = vec3(0.94, 0.23, 0.12);
uniform vec3 gold : source_color = vec3(1.0, 0.76, 0.11);
uniform vec3 grey : source_color = vec3(0.44, 0.46, 0.5);
varying float distance_along;

void vertex() {
	// The line is a metre long before stretching. Keep the chevrons the same size at every Range.
	distance_along = UV.y * length(MODEL_MATRIX[2].xyz);
}

void fragment() {
	vec3 colour = golden ? gold : blue;
	if (route) {
		float across = abs(UV.x * 2.0 - 1.0);
		float stripe = fract((distance_along - 0.09 * across) / 0.72);
		colour = stripe < 0.5 ? ink : seal;
		if (fract(stripe * 2.0) > 0.54 || across > 0.68) colour = ivory;
		if (across > 0.86) colour = ink;
	}
	ALBEDO = cancelling ? grey : colour;
	ALPHA = cancelling ? 0.45 : (route || golden ? 0.92 : 0.5);
}
