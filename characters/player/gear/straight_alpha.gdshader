shader_type texture_blit;
// Copies a print drawn in a transparent SubViewport, whose colours come out premultiplied by their
// alpha, into its DrawableTexture2D as plain colours with alpha, as an imported PNG holds them and
// the Standee reads them.
render_mode blend_disabled;

uniform sampler2D drawn_print : hint_blit_source0;

void blit() {
	vec4 drawn = texture(drawn_print, UV);
	COLOR0 = drawn.a > 0.0 ? vec4(drawn.rgb / drawn.a, drawn.a) : vec4(0.0);
}
