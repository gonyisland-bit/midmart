shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = smoothstep(0.35, 0.5, fract((wp.z + wp.x) * 0.55 + wp.y * 0.35)) * smoothstep(0.72, 0.5, fract((wp.z + wp.x) * 0.55 + wp.y * 0.35));
	ALBEDO = vec3(0.55, 0.75, 1.0) * (0.02 + 0.055 * s);
}
