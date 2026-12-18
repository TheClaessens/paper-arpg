shader_type canvas_item;
// Copies a print drawn in a transparent SubViewport, whose colours come out premultiplied by their
// alpha, as plain colours with alpha, as an imported PNG holds them and the Standee reads them.
render_mode blend_disabled;

void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	COLOR = drawn.a > 0.0 ? vec4(drawn.rgb / drawn.a, drawn.a) : vec4(0.0);
}
