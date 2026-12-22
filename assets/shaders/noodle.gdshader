shader_type spatial;
render_mode unshaded;
#include "res://assets/shaders/toon.gdshaderinc"
#include "res://assets/shaders/noodle.gdshaderinc"
varying vec3 wn;

void vertex() {
	bend(VERTEX, NORMAL, UV.x, 0.0);
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	ALBEDO = toon(COLOR.rgb, normalize(wn), clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 0.0);
}
