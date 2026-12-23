shader_type spatial;
render_mode unshaded, cull_disabled;
#include "toy.gdshaderinc"
void fragment() { ALBEDO = shade(UV, FRONT_FACING, CAMERA_POSITION_WORLD); }
