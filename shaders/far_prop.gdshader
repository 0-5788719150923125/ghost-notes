// One of many copies of a prop seen from far off ([TieredProps]): its faces in the colors they were joined with (CUSTOM0, a face's
// own light in the alpha, of LIT_MOST), each tinted as the part it is of (UV.x: 0 the copy's tint, 1 to 4 those in its instance color), each copy's tint and light as prop_common.gdshaderinc reads them, with none of the near
// shader's patterns. Its lit windows are their average over a face: too small to tell apart.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"

const float LIT_MOST = 8.0;
// How much of a wall its window panes cover (prop_common's copy_window_light), and their middling brightness
const float PANES = 0.185;

uniform float copy_glow = 1.0;
uniform vec4 copy_flicker = vec4(0.0);
uniform vec4 copy_windows = vec4(0.0);
uniform float copy_window_glow = 2.0;

varying flat vec3 tint;
varying flat float shine;
varying flat float lit;
varying float wall;
varying flat vec4 own;

void vertex() {
	float packed = INSTANCE_CUSTOM.x;
	if (UV.x > 0.5) {
		packed = UV.x < 1.5 ? COLOR.r : (UV.x < 2.5 ? COLOR.g : (UV.x < 3.5 ? COLOR.b : COLOR.a));
	}
	own = CUSTOM0;
	vec3 srgb = vec3(floor(packed / 65536.0), mod(floor(packed / 256.0), 256.0), mod(packed, 256.0)) / 255.0;
	tint = pow(srgb, vec3(2.2));
	shine = INSTANCE_CUSTOM.y * copy_glow;
	lit = INSTANCE_CUSTOM.w * copy_glow;
	wall = 1.0 - smoothstep(0.3, 0.4, abs(normalize(mat3(MODEL_MATRIX) * NORMAL).y));
}

void fragment() {
	vec3 c = pow(own.rgb, vec3(2.2));
	ALBEDO = c * 0.84 * tint;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	vec3 windows = mix(vec3(0.4, 0.66, 1.0), vec3(1.0, 0.6, 0.28), copy_windows.w) * copy_windows.x * PANES * 0.95
		* copy_window_glow * copy_glow * wall;
	EMISSION = c * tint * (own.a * LIT_MOST * lit + shine) * 1.6 + windows;
}
