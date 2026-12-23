shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
#include "toy.gdshaderinc"
void fragment() { ALBEDO = shade(UV, true, CAMERA_POSITION_WORLD); ALPHA = clamp(alpha + 0.5 * pow(1.0 - abs(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp))), 3.0), 0.0, 1.0); }
