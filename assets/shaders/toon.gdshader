shader_type spatial;
render_mode unshaded;
#include "res://assets/shaders/toon.gdshaderinc"
varying vec3 wn;

void vertex() {
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	ALBEDO = toon(COLOR.rgb, normalize(wn), clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 0.0);
}
