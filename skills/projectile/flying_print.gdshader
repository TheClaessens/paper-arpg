// The letter stays flat to the screen. Its tail points back along the flight, including after a Chain.
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;

uniform sampler2D print_texture : source_color, filter_linear_mipmap, repeat_disable;
varying float travel;

void vertex() {
	// The ball's -Z points where it flies. Project that direction onto the camera's right and up.
	vec2 along = normalize(-MODELVIEW_MATRIX[2].xy);
	vec2 up = vec2(-along.y, along.x);
	if (up.y < 0.0) up = -up; // keep the flap on top when flying left
	float size = length(MODEL_MATRIX[0].xyz); // its Projectile size
	VERTEX = MODELVIEW_MATRIX[3].xyz + vec3(along * VERTEX.x + up * VERTEX.y, 0.0) * size;

	travel = dot(MODEL_MATRIX[3].xyz, -normalize(MODEL_MATRIX[2].xyz));
}

void fragment() {
	// Flutter only the scraps. Distance sets the phase so pausing holds them still.
	vec2 uv = UV;
	uv.y += (1.0 - smoothstep(0.0, 0.42, uv.x)) * sin(28.0 * uv.x + travel * 6.0) * 0.04;
	vec4 paint = texture(print_texture, uv);
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
}
