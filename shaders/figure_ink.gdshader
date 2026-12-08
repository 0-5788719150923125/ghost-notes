// A 3D figure's ink line (src/world/figure_build.gd), the next pass of each piece's color: its back faces pushed out along
// their normals by `px` pixels of a viewport 1080 tall, whatever its distance, so every piece is outlined against what is
// behind it - the room, or the body behind a crossed arm. Pushed in the figure's own space, so a figure is never scaled;
// wider and thinner along its way as a cut line is (figure_cut.gdshaderinc).
shader_type spatial;
render_mode unshaded, cull_front;

#include "res://shaders/figure_drape.gdshaderinc"
#include "res://shaders/figure_cut.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.17, 0.15, 0.12);
// Its width in pixels at a viewport 1080 tall (a smaller viewport draws it as much thinner).
uniform float px = 3.0;

// The projection's y scale is negative under Vulkan: its size is taken. An orthographic camera's lines are as wide at any
// distance, so its depth is not counted.
void vertex() {
	drape(VERTEX, NORMAL);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float cut_w = 0.55 + 0.9 * cut_noise(CUSTOM0.xyz * 22.0);
	float depth = PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : max(-v.z, 0.01);
	VERTEX += normalize(NORMAL) * cut_w * px * 2.0 * depth / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
}

void fragment() {
	ALBEDO = ink;
}
