shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "painted.gdshaderinc"

void fragment() {
	ALBEDO = painted(texture(sheet, UV), SCREEN_UV);
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 1.0;
	NORMAL = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0); // every face takes the sun as the ground does
}
