// Ghosts that go about ([Movers], [LivingFigures]): shaders/mover.gdshaderinc seen through (shaders/ghostly.gdshaderinc).
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded, shadows_disabled, skip_vertex_transform;

#define GHOST
#include "res://shaders/mover.gdshaderinc"
