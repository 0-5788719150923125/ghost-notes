shader_type canvas_item;
// A page's ink in its own viewport, over its paper (InkPicture.PageLayer: the desk's pad, a bound book's leaves): its picture drawn
// at its own size and shown as far as the pen has got, so the page draws nothing as the pen moves. `inks` are the surface's
// inks by slot, as the page is drawn (no color space conversion: a 2D page's colors are its own).

#include "res://shaders/ink_shown.gdshaderinc"

uniform float written = 0.0;
uniform float sharp = 1000.0;
uniform vec3 inks[8];

void fragment() {
	vec4 p = texture(TEXTURE, UV);
	COLOR = vec4(inks[ink_slot(p)], ink_shown(p, written, sharp));
}
