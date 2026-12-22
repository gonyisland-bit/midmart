shader_type canvas_item;
// Power cut: darkness with soft holes of light (world-space positions, radius, strength).
uniform vec4 lights[16];
uniform int count = 0;
uniform vec2 origin;
uniform vec2 size;
uniform float dark = 0.0;

void fragment() {
	vec2 p = origin + UV * size;
	float see = 0.0;
	for (int i = 0; i < count; i++) {
		float d = distance(p, lights[i].xy) / max(lights[i].z, 1.0);
		see = max(see, lights[i].w * (1.0 - smoothstep(0.25, 1.0, d)));
	}
	COLOR = vec4(0.016, 0.012, 0.055, dark * (1.0 - see));
}
