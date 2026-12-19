// The ghost of an acting figure ([LivingFigures]): shaders/ghostly.gdshaderinc over its skin as it bends.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded, shadows_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/ghostly.gdshaderinc"

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float its_own = 0.0;
uniform float how_ghostly = 1.0;
uniform float tall = 1.8;
varying float up;

void vertex() {
	up = CUSTOM0.y / tall;
}

void fragment() {
	float facing = dot(normalize(cross(dFdy(VERTEX), dFdx(VERTEX))), VIEW);
	ALBEDO = ghost_light(COLOR.rgb, tint.rgb, abs(facing), 1.0);
	ALPHA = ghost_there(abs(facing), up, its_own, show_clock(), how_ghostly);
}
