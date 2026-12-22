shader_type spatial;
render_mode unshaded;
// Shop floor; every tile lights up on the beat when the party is on.
global uniform float party;
global uniform float beat;
uniform vec3 wash = vec3(1.0);
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 cell = floor(p / 0.9);
	vec2 f = abs(fract(p / 0.9) - 0.5);
	float h = fract(sin(dot(cell, vec2(12.9, 78.2)) + floor(beat) * 3.7) * 43758.5);
	vec3 base = mix(vec3(0.085, 0.08, 0.2), vec3(0.11, 0.1, 0.245), mod(cell.x + cell.y, 2.0));
	base += vec3(0.08, 0.2, 0.32) * smoothstep(-3.2, -7.0, p.y);   // the fridges shine on the tiles
	base *= wash;
	vec3 neon = h < 0.33 ? vec3(1.0, 0.25, 0.7) : (h < 0.66 ? vec3(0.2, 0.85, 0.95) : vec3(1.0, 0.78, 0.25));
	float pulse = 0.35 + 0.65 * (1.0 - fract(beat));
	ALBEDO = mix(base, neon * pulse, party * 0.8) * (1.0 - 0.3 * step(0.475, max(f.x, f.y)));
}
