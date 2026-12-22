// Shared look of every 3D thing: two flat tones from vertex colours, a coloured rim when the party is on.
global uniform float party;
global uniform float beat;
uniform vec3 tint = vec3(1.0);
uniform float tint_amount = 0.0;
uniform float silhouette = 0.0;

vec3 toon(vec3 srgb, vec3 wn, float facing, float sx) {
	vec3 c = srgb;
	c = mix(c, tint * (0.35 + 0.65 * dot(c, vec3(0.3, 0.6, 0.1))), tint_amount);
	float lit = smoothstep(-0.02, 0.05, dot(wn, normalize(vec3(-0.45, 0.75, 0.5))));
	c = mix(c * vec3(0.74, 0.66, 0.86), c, lit);
	vec3 a = vec3(1.0, 0.25, 0.75);
	vec3 b = vec3(0.2, 0.9, 0.95);
	float swap = step(0.5, fract(beat * 0.5));
	vec3 side = mix(a, b, smoothstep(-0.3, 0.3, wn.x * (1.0 - 2.0 * swap)));
	float rim = smoothstep(0.55, 0.95, 1.0 - facing);
	c = mix(c, vec3(0.075, 0.04, 0.16), silhouette);
	c += side * rim * (party * mix(0.4, 0.9, silhouette) + 0.25 * silhouette);
	return c;
}
