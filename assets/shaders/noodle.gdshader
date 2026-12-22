shader_type spatial;
render_mode unshaded;
#include "res://assets/shaders/toon.gdshaderinc"
#include "res://assets/shaders/noodle.gdshaderinc"

void vertex() {
	bend(VERTEX, NORMAL, UV.x, 0.0);
}

void fragment() {
	vec3 n = facet(VERTEX, VIEW);
	ALBEDO = toon(COLOR.rgb, (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, clamp(dot(n, VIEW), 0.0, 1.0));
}
