shader_type canvas_item;
// Blackout: the whole store goes dark except the scanner's light over the scan zone
// and a short-lived glow where the player last tapped.

uniform float amount = 0.0;
uniform vec2 light0 = vec2(165.0, 400.0);
uniform vec2 radius0 = vec2(92.0, 78.0);
uniform vec2 light1 = vec2(-999.0, -999.0);
uniform float radius1 = 0.0;
uniform float flash = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float d0 = length((world - light0) / radius0);
	float lit0 = 1.0 - smoothstep(0.62, 1.0, d0);
	float lit1 = radius1 > 0.0 ? 1.0 - smoothstep(0.35, 1.0, distance(world, light1) / radius1) : 0.0;
	float lit = max(lit0, lit1);
	float a = amount * (1.0 - lit) * (1.0 - flash);
	// warm rim on the scanner light
	vec3 col = mix(vec3(0.02, 0.03, 0.08), vec3(0.20, 0.12, 0.02), lit0 * (1.0 - lit0) * 2.0);
	COLOR = vec4(col, a * 0.95);
}
