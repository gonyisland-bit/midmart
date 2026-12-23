shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
void vertex() { lp = VERTEX; }
void fragment() {
	if (lp.z < clip.x || lp.z > clip.y) discard;
	vec3 a = mirror > 0.5 ? texture(tex, UV, 3.0).rgb : texture(tex, UV).rgb;
	a = mix(vec3(dot(a, vec3(0.3, 0.6, 0.1))), a, 0.88);
	vec3 l = COLOR.rgb * COLOR.rgb * 4.0;
	ALBEDO = a * lit(l, SCREEN_UV, VIEWPORT_SIZE) * mix(1.0, 0.75 * exp(-lp.y * 0.55), mirror);
}
