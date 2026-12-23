shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
uniform sampler2D lm : filter_linear;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	if (lp.z < clip.x || lp.z > clip.y || ln.y > 0.5) discard;
	vec3 l = texture(lm, UV2).rgb; l = l * l * 4.0;
	vec3 a = vec3(0.46, 0.47, 0.52);
	if (ln.y < -0.5) {               // ceiling panels
		vec2 g = abs(fract(lp.xz / 0.575 + 0.5) - 0.5) * 0.575; float e = min(g.x, g.y);
		a = vec3(0.62, 0.63, 0.70) * mix(0.62, 1.0, smoothstep(0.004, 0.012, e));
	} else {                         // wall: two colour bands
		a = mix(a, vec3(0.10, 0.12, 0.26), smoothstep(0.02, 0.0, abs(lp.y - 2.12) - 0.10));
		a = mix(a, vec3(0.62, 0.10, 0.28), smoothstep(0.02, 0.0, abs(lp.y - 1.93) - 0.04));
	}
	ALBEDO = a * lit(l, SCREEN_UV, VIEWPORT_SIZE) * mix(1.0, 0.7 * exp(-lp.y * 0.55), mirror);
}
