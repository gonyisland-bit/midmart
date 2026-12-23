// One look for every person, product and prop. One program for all of them: the web build then has
// a handful of shaders to prepare instead of 150, and starts in seconds.
global uniform vec3 key_col;
global uniform vec3 back_col;
global uniform vec4 amb;         // rgb: light from the room, a: 1 = the lit shop, 0 = flat (lights out)
global uniform vec3 torch_dir;
global uniform float torch_e;
uniform vec3 base = vec3(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, hint_default_white;
uniform sampler2D knit : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D pano : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float vc = 0.0;          // colour comes from the vertices
uniform float wool = 0.0;
uniform float wool_n = 24.0;
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float rim = 0.0;
uniform vec3 emis = vec3(0.0);
uniform float alpha = 1.0;
varying vec3 wp; varying vec3 wn; varying vec3 op; varying vec3 on; varying vec3 tint;
const vec3 KEY = vec3(0.3261, 0.7193, 0.6133);    // towards the lamps above the counter
const vec3 BACK = vec3(-0.4841, 0.4067, -0.7747); // towards the shop window
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; op = VERTEX; on = NORMAL;
	tint = base * mix(vec3(1.0), pow(COLOR.rgb, vec3(1.7)), vc);
}
vec3 room(vec3 d, float lod) { return textureLod(pano, vec2(atan(d.x, -d.z) / 6.28318 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.14159), lod).rgb; }
vec3 shade(vec2 uv, bool front, vec3 cam_p) {
	vec3 a = texture(tex, uv).rgb * tint;
	vec3 n = normalize(wn) * (front ? 1.0 : -1.0); vec3 v = normalize(cam_p - wp);
	if (wool > 0.0) {
		vec3 w = abs(normalize(on)); vec2 q = (w.z > max(w.x, w.y) ? op.xy : (w.x > w.y ? op.zy : op.xz)) * wool_n;
		vec3 k = texture(knit, q).xyz * 2.0 - 1.0; vec3 t = normalize(cross(vec3(0.0, 1.0, 0.001), n)); n = normalize(n + (t * k.x + cross(n, t) * k.y) * wool);
	}
	float nv = clamp(dot(n, v), 0.0, 1.0); float kd = clamp((dot(n, KEY) + 0.35) / 1.35, 0.0, 1.0); float bd = clamp((dot(n, BACK) + 0.2) / 1.2, 0.0, 1.0);
	vec3 sky = mix(vec3(1.0), mix(room(n, 6.0), room(vec3(0.0, 1.0, 0.0), 8.0), 0.35), amb.a) * amb.rgb * mix(vec3(1.0), vec3(1.42, 1.34, 1.50), amb.a);
	vec3 light = sky + key_col * kd * mix(kd, 1.0, 0.35) + back_col * bd * bd;
	vec3 td = normalize(wp - cam_p); light += vec3(1.0, 0.86, 0.74) * torch_e * smoothstep(0.978, 0.996, dot(td, torch_dir)) * (0.35 + 0.65 * nv);
	float gl = 1.0 - rough; float fr = mix(0.06, 1.0, metal) + (1.0 - metal) * 0.45 * gl * pow(1.0 - nv, 4.0);
	vec3 refl = mix(vec3(0.6), room(reflect(-v, n), 1.0 + rough * 6.0), amb.a) * amb.rgb;
	float hp = exp2(2.0 + gl * 8.0); vec3 spec = key_col * pow(clamp(dot(n, normalize(v + KEY)), 0.0, 1.0), hp) * gl * 0.55 + back_col * pow(clamp(dot(n, normalize(v + BACK)), 0.0, 1.0), hp) * gl * 0.4;
	vec3 edge = rim * pow(1.0 - nv, 3.0) * (sky + back_col * 0.8) * mix(vec3(1.0), a, 0.5);
	return a * (1.0 - metal) * light + (refl * fr + spec) * mix(vec3(1.0), a, metal) + edge + emis;
}
