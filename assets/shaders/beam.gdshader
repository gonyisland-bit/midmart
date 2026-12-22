shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Spotlight cone: bright at the lamp, gone at the floor.
global uniform float party;
uniform vec3 color : source_color = vec3(1.0);

void fragment() {
	ALBEDO = color * party;
	ALPHA = 0.5 * party * UV.y * (1.0 - abs(UV.x * 2.0 - 1.0));
}
