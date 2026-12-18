// What rises and thins out ([Movers]): smoke, steam, spray - shaders/mover.gdshaderinc with no edge to it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled, skip_vertex_transform, shadows_disabled;

#define SOFT
#include "res://shaders/mover.gdshaderinc"
