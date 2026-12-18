shader_type canvas_item;
// The close shadow under a piece of Join paper: its shape blurred, in one colour, as the reference
// compositor's canvas shadow. Gaussian, sigma half the blur, sampled at whole sigmas.

// Half the blur, in UV per axis: one sigma.
uniform vec2 sigma;
uniform vec4 shade : source_color;
uniform float opacity = 1.0;

void fragment() {
	float alpha = 0.0;
	float total = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			float weight = exp(-0.5 * float(x * x + y * y));
			alpha += texture(TEXTURE, UV + vec2(float(x), float(y)) * sigma).a * weight;
			total += weight;
		}
	}
	COLOR = vec4(shade.rgb, shade.a * opacity * alpha / total);
}
