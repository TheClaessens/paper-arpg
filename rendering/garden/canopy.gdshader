shader_type spatial;
render_mode unshaded;

uniform sampler2D leaves : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 folded = abs(fract(world / 10.0) * 2.0 - 1.0);
	ALBEDO = texture(leaves, folded).rgb * 0.75 * tint;
}
