shader_type spatial;
render_mode unshaded;
// Counter top: plain violet, with moving disco dots and beat flashes during the party.
global uniform float party;
global uniform float beat;
uniform vec3 top = vec3(0.4, 0.35, 0.8);
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 base = top;
	base *= 0.86 + 0.22 * (1.0 - smoothstep(0.2, 3.4, length((p - vec2(0.0, 1.0)) * vec2(1.0, 0.8))));
	float a = beat * 0.32;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (p - vec2(0.0, 1.0));
	vec2 cell = floor(q / 0.7);
	float d = length(fract(q / 0.7) - 0.5);
	float h = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	vec3 neon = h < 0.33 ? vec3(1.0, 0.35, 0.75) : (h < 0.66 ? vec3(0.3, 0.9, 1.0) : vec3(1.0, 0.82, 0.35));
	float dots = (1.0 - smoothstep(0.2, 0.34, d)) * step(0.35, fract(h * 7.0 + floor(beat) * 0.37));
	vec3 wash = mix(vec3(0.62, 0.2, 0.62), vec3(0.2, 0.42, 0.72), mod(floor(beat), 2.0));
	ALBEDO = mix(base, mix(base, wash, 0.55 * (1.0 - fract(beat))) + neon * dots * 0.32, party);
}
