shader_type spatial;
render_mode unshaded, cull_front;
#include "res://assets/shaders/noodle.gdshaderinc"

void vertex() {
	bend(VERTEX, NORMAL, UV.x, 0.032);
}

void fragment() {
	ALBEDO = vec3(0.10, 0.055, 0.19);
}
