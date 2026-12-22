shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
// Expressions live in one texture, 2 x 4; cell picks one, look slides the face over the head.
uniform sampler2D faces : filter_linear_mipmap, repeat_disable;
uniform float cell = 0.0;
uniform vec2 look = vec2(0.0);

void fragment() {
	vec2 u = clamp(UV - look, vec2(0.006), vec2(0.994));
	vec4 t = textureLod(faces, (u + vec2(mod(cell, 2.0), floor(cell / 2.0))) / vec2(2.0, 4.0), 0.0);
	ALBEDO = t.rgb;
	ALPHA = t.a;
}
