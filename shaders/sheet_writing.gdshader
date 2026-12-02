shader_type spatial;
// Words written on a sheet (src/world/sheet_writing.gd): `words` is the sheet's ink picture (src/world/ink_picture.gd), shown as
// far as the unseen pen has got - `written`, 0 to 1 over the sheet's `count` writes, each its own share. Lit as the sheet is,
// laid just over it.
render_mode blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/ink_shown.gdshaderinc"

// anisotropic: a sheet lies flat on the table, seen at a slant (Graphics' Texture filtering)
uniform sampler2D words : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ink : source_color = vec3(0.14, 0.11, 0.086);
uniform float written = 1.0;
uniform float count = 1.0;
// how sharp the pen's front is, in writes (SheetWriting.SHARP)
uniform float sharp = 100.0;

void fragment() {
	vec4 p = texture(words, UV);
	// none past the picture: a bent sheet's skin is its whole top (SheetWriting.conform), and the picture's edge, clamped and
	// mipmapped, would stretch across the margins
	vec2 inside = step(vec2(0.0), UV) * step(UV, vec2(1.0));
	ALBEDO = ink;
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	ALPHA = ink_shown(p, written * count, sharp) * inside.x * inside.y;
}
