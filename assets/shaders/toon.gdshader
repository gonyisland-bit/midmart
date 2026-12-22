shader_type spatial;
render_mode unshaded;
#include "res://assets/shaders/toon.gdshaderinc"

void fragment() {
	vec3 n = facet(VERTEX, VIEW);
	ALBEDO = toon(COLOR.rgb, (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, clamp(dot(n, VIEW), 0.0, 1.0));
}
