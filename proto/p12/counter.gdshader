shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
uniform sampler2D lm : filter_linear;
uniform sampler2D pano : filter_linear_mipmap;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 l = texture(lm, UV2).rgb; l = l * l * 4.0;
	vec2 c = wp.xz * 46.0; vec2 id = floor(c); vec2 o = vec2(h(id), h(id + 7.0)) * 0.6 + 0.2;
	float s = step(length(fract(c) - o), 0.10 + 0.20 * h(id + 2.0)) * step(0.45, h(id + 5.0));
	vec3 chip = mix(vec3(0.62, 0.60, 0.66), vec3(0.75, 0.42, 0.40), step(0.8, h(id + 9.0)));
	vec3 a = mix(vec3(0.30, 0.285, 0.33), chip * 0.72, s);
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 r = reflect(v, vec3(0.0, 1.0, 0.0));
	vec2 uv = vec2(atan(r.x, -r.z) / 6.28318 + 0.5, acos(r.y) / 3.14159);
	float f = 0.10 + 0.55 * pow(1.0 - clamp(-v.y, 0.0, 1.0), 3.0);
	ALBEDO = a * lit(l, SCREEN_UV, VIEWPORT_SIZE) + min(textureLod(pano, uv, 4.2).rgb, vec3(2.5)) * f * power;
}
