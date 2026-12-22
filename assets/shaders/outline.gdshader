shader_type spatial;
render_mode unshaded, cull_front;
uniform float width = 0.032;

void vertex() {
	VERTEX += NORMAL * width / length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	ALBEDO = vec3(0.10, 0.055, 0.19);
}
