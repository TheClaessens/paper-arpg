shader_type spatial;
render_mode specular_disabled, cull_disabled;

// The cards behind the painted models, for what is painted past their outline, and what lies flat on the ground.
#include "painted.gdshaderinc"

void fragment() {
	vec4 print = texture(sheet, UV);
	ALBEDO = painted(print, SCREEN_UV);
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 1.0;
	NORMAL = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0); // every face takes the sun as the ground does
	ALPHA = print.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
