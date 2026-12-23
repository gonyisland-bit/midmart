shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
// The dance floor: squares of light that change on every beat.
uniform float beat = 0.0;
uniform vec3 ca = vec3(1.0);
uniform vec3 cb = vec3(1.0);
uniform float amount = 1.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 9371.7); }
void fragment() {
	vec2 g = UV * vec2(5.0, 14.0);
	vec2 cell = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	float inside = 1.0 - smoothstep(0.44, 0.47, max(f.x, f.y));
	float r = rnd(cell + floor(beat) * 7.0);
	float lit = step(0.55, r);
	float fade = exp(-fract(beat) * 1.8);
	float soft = 0.5 + 0.5 * (1.0 - smoothstep(0.1, 0.65, length(f)));
	ALBEDO = mix(ca, cb, step(0.78, r)) * inside * soft * (0.05 + lit * (0.12 + 0.55 * fade)) * amount;
}
