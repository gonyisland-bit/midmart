shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
#include "common.gdshaderinc"
uniform sampler2D lm : filter_linear;
varying vec3 ln;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	if (lp.z < clip.x || lp.z > clip.y || ln.y < 0.5) discard;
	vec3 l = texture(lm, UV2).rgb; l = l * l * 4.0;
	vec2 q = lp.xz / 0.46; vec2 id = floor(q); vec2 g = abs(fract(q) - 0.5);
	float grout = smoothstep(0.482, 0.492, max(g.x, g.y));
	id.y = mod(id.y + 100.0, 10.0);
	vec3 a = mix(vec3(0.40, 0.41, 0.45), vec3(0.27, 0.29, 0.35), step(0.5, fract((id.x + id.y) * 0.5)));
	a *= 0.93 + 0.12 * h(id); a = mix(a, vec3(0.12), grout);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float r = mix(0.20, 0.80, f) * (1.0 - grout * 0.8) * (0.9 + 0.1 * h(id + 3.0));
	ALBEDO = a * lit(l, SCREEN_UV, VIEWPORT_SIZE); ALPHA = 1.0 - r;
}
