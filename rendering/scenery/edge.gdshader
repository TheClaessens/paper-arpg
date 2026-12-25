shader_type spatial;
render_mode unshaded;

// The Cut edge of the card models: a dark line of ink and, around it, the cream of the paper. It is a shell a
// little larger than the model and turned inside out, so only its far side shows, past the model's outline.
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
}
