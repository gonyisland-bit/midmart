shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform vec3 siren = vec3(0.0);
float h(float p) { return fract(sin(p * 127.1) * 43758.5); }
varying float up;
void vertex() { up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y * sign(MODEL_MATRIX[1][1]); }
void fragment() {
	if (up < 0.0) discard;   // the street and its reflection share one plane: each keeps its own side of the floor
	vec3 a = texture(tex, UV).rgb * 0.82;
	float rain = 0.0;
	for (int i = 0; i < 2; i++) { float s = 70.0 + 60.0 * float(i); float c = floor((UV.x + UV.y * 0.03) * s); float y = fract(UV.y * (1.6 + h(c)) + TIME * (2.2 + h(c + 3.0)) + h(c + 9.0)); rain += smoothstep(0.86, 1.0, y) * step(0.45, h(c + 5.0)) * 0.07; }
	ALBEDO = a + vec3(0.55, 0.65, 0.9) * rain + siren * (0.12 + a) * 0.55;
}
