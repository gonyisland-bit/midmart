shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear;
uniform float neon = 1.0;
void vertex() { lp = VERTEX; }
void fragment() {
	if (lp.z < clip.x || lp.z > clip.y) discard;
	vec3 a = texture(tex, UV).rgb;
	float white = step(0.6, min(a.r, min(a.g, a.b)));
	ALBEDO = a * mix(vec3(1.5, 1.15, 1.35) * neon, power * 1.25, white) * mix(1.0, 0.7 * exp(-lp.y * 0.35), mirror);
}
