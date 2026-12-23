uniform vec3 power = vec3(1.0);      // how bright the store lights are
uniform vec3 siren = vec3(0.0);      // police light coming in through the door
uniform vec3 torch = vec3(0.5, 0.5, 0.0); // x, y on screen, strength: the scanner lights the dark
uniform vec2 clip = vec2(-100.0, 100.0);
uniform float mirror = 0.0;
varying vec3 lp;
vec3 lit(vec3 l, vec2 suv, vec2 px) {
	l = mix(vec3(dot(l, vec3(0.3, 0.55, 0.15))), l, 0.62) * vec3(1.06, 0.98, 1.0);   // calmer, warmer than the neon it was baked with
	float d = length((suv - torch.xy) * vec2(px.x / px.y, 1.0));
	float spot = smoothstep(0.24, 0.02, d) * torch.z;
	return l * power + (l * 0.6 + 0.12) * spot * vec3(1.0, 0.86, 0.72) + siren * (0.05 + 0.42 * smoothstep(-2.0, -9.0, lp.z)) * (0.25 + l);
}
