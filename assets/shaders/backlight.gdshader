shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Coloured haze on the back wall during the party: it makes the back dancers read as silhouettes.
global uniform float party;
global uniform float beat;

void fragment() {
	vec2 u = UV - vec2(0.5, 0.75);
	vec3 a = vec3(1.0, 0.25, 0.75);
	vec3 b = vec3(0.2, 0.8, 0.95);
	float swap = mod(floor(beat * 0.5), 2.0);
	vec3 c = mix(a, b, smoothstep(-0.25, 0.25, u.x * (1.0 - 2.0 * swap)));
	float rays = 0.75 + 0.25 * step(0.0, sin(atan(u.x, -u.y) * 14.0 + beat * 1.5708));
	ALBEDO = c * rays * (0.75 + 0.25 * (1.0 - fract(beat)));
	ALPHA = party * 0.9 * (1.0 - smoothstep(0.15, 0.62, length(u * vec2(1.0, 1.1))));
}
