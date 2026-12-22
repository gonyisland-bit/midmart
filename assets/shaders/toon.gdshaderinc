// Shared look of every 3D thing: vertex colours, one tone per triangle, a coloured rim when the party is on.
global uniform float party;
global uniform float beat;
uniform vec3 tint = vec3(1.0);
uniform float tint_amount = 0.0;
uniform float silhouette = 0.0;
uniform vec3 wash = vec3(1.0);

vec3 toon(vec3 srgb, vec3 wn, float facing) {
	vec3 c = mix(srgb, tint * (0.35 + 0.65 * dot(srgb, vec3(0.3, 0.6, 0.1))), tint_amount);
	float lit = smoothstep(-0.5, 0.72, dot(wn, normalize(vec3(-0.5, 0.72, 0.48))));
	c = mix(c * vec3(0.72, 0.6, 0.7), c, lit);
	c = min(c * wash, vec3(1.0));
	vec3 a = vec3(1.0, 0.25, 0.75);
	vec3 b = vec3(0.2, 0.9, 0.95);
	float swap = step(0.5, fract(beat * 0.5));
	vec3 side = mix(a, b, smoothstep(-0.3, 0.3, wn.x * (1.0 - 2.0 * swap)));
	float rim = smoothstep(0.5, 0.95, 1.0 - facing);
	c = mix(c, vec3(0.085, 0.045, 0.2), silhouette);
	return c + side * rim * (party * mix(0.35, 0.8, silhouette) + 0.2 * silhouette);
}

// The triangle's own normal, from how the surface moves between pixels.
vec3 facet(vec3 pos, vec3 eye) {
	vec3 n = normalize(cross(dFdx(pos), dFdy(pos)));
	return n * sign(dot(n, eye));
}
