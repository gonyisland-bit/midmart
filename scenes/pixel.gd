extends RefCounted
## One shared "sharp but smooth" pixel-art material for every sprite. Sharing it (instead of a
## new ShaderMaterial per sprite) lets the renderer batch draws and saves allocations.

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://assets/shaders/pixel_smooth.gdshader")
	return _mat


## Apply the material + linear filter the shader expects.
static func setup(ci: CanvasItem) -> void:
	ci.material = material()
	ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
