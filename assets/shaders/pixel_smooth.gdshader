// Sharp-but-smooth sampling for pixel art drawn at non-integer scale.
// Keeps art pixels crisp while anti-aliasing their edges, so sprites that
// move, scale or rotate no longer "crawl" or shimmer.
// Use with the node's texture_filter set to Linear.
shader_type canvas_item;

varying vec4 vertex_modulate;

void vertex() {
	vertex_modulate = COLOR;
}

void fragment() {
	vec2 tex_size = vec2(textureSize(TEXTURE, 0));
	vec2 pix = UV * tex_size;
	vec2 seam = floor(pix + 0.5);
	vec2 dudv = max(fwidth(pix), vec2(1e-4));
	pix = seam + clamp((pix - seam) / dudv, -0.5, 0.5);
	COLOR = texture(TEXTURE, pix / tex_size) * vertex_modulate;
}
