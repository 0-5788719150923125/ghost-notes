// A 3D world's lines in ink (ink.gdshaderinc): its contours and its creases, with no hatching.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

// (a picture of another world, shown on a thing in this one, is inked as it is made)
stencil_mode read, compare_not_equal, 1;

#include "res://shaders/ink.gdshaderinc"

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float c = ink_near(SCREEN_UV, INV_PROJECTION_MATRIX);
	float px_angle = 2.0 * abs(INV_PROJECTION_MATRIX[1][1]) / VIEWPORT_SIZE.y;
	// (never lighter than what it is drawn on: a line round something in the dark would shine)
	ALBEDO = min(ink, textureLod(screen_tex, SCREEN_UV, 0.0).rgb);
	ALPHA = ink_lines(SCREEN_UV, VIEWPORT_SIZE, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, c, px_angle);
}
