// Small creatures that are drops of jelly, as under a microscope (ground_life.gdshaderinc): what is behind them shows through. They
// leave no depth, so a world drawn in ink puts no line round them, and are drawn over its ink (InkSheet.PRIORITY). Only their
// front skin is drawn, depth-tested as a solid one is: a rock or the ground in front of one hides it.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

#define CLEAR
#include "res://shaders/ground_life.gdshaderinc"
