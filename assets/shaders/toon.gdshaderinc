// Shared look of every 3D thing: vertex colours, one tone per triangle, a coloured rim when the party is on.
global uniform float party;
global uniform float beat;
uniform vec3 tint = vec3(1.0);
uniform float tint_amount = 0.0;
uniform float silhouette = 0.0;
uniform vec3 wash = vec3(1.0);
uniform vec4 haze : source_color = vec4(0.0);   // the shop behind sinks into the night air, so people and goods stand out

vec3 toon(vec3 srgb, vec3 wn, float facing) {
	vec3 c = mix(srgb, tint * (0.35 + 0.65 * dot(srgb, vec3(0.3, 0.6, 0.1))), tint_amount);
	float lit = smoothstep(-0.5, 0.72, dot(wn, normalize(vec3(-0.5, 0.72, 0.48))));
	c = mix(c * vec3(0.66, 0.56, 0.78), c * vec3(1.05, 1.01, 0.95), lit);   // cool shade, warm light
	c = min(mix(c, haze.rgb, haze.a) * wash, vec3(1.0));
	vec3 a = vec3(1.0, 0.25, 0.75);
	vec3 b = vec3(0.2, 0.9, 0.95);
	float swap = step(0.5, fract(beat * 0.5));
	vec3 side = mix(a, b, smoothstep(-0.3, 0.3, wn.x * (1.0 - 2.0 * swap)));
	float rim = smoothstep(0.5, 0.95, 1.0 - facing);
	c = mix(c, vec3(0.085, 0.045, 0.2), silhouette);
	c += vec3(0.4, 0.62, 1.0) * rim * clamp(0.45 + 0.55 * wn.y, 0.0, 1.0) * 0.2 * (1.0 - party) * (1.0 - silhouette) * step(haze.a, 0.001);   // fridge light from behind
	return c + side * rim * (party * mix(0.35, 0.3, silhouette) + 0.1 * silhouette);
}

// The triangle's own normal, from how the surface moves between pixels.
vec3 facet(vec3 pos, vec3 eye) {
	vec3 n = normalize(cross(dFdx(pos), dFdy(pos)));
	return n * sign(dot(n, eye));
}
