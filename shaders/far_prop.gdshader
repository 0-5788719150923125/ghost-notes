// One of many copies of a prop seen from far off ([TieredProps]): its faces in the colors they were joined with (CUSTOM0, a face's
// own light in the alpha, of LIT_MOST), each tinted as the part it is of (UV.x: 0 the copy's tint, 1 to 4 those in its instance color), each copy's tint and light as prop_common.gdshaderinc reads them, with none of the near
// shader's patterns. Its lit windows are their average over a face: too small to tell apart.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

const float LIT_MOST = 8.0;
// How much of a wall its window panes cover (prop_common's copy_window_light), and their middling brightness
const float PANES = 0.185;

uniform float copy_glow = 1.0;
uniform vec4 copy_flicker = vec4(0.0);
uniform vec4 copy_windows = vec4(0.0);
uniform float copy_window_glow = 2.0;

varying flat vec3 tint;
uniform vec2 copy_wakes = vec2(0.0);
varying flat float shine;
varying flat float on_now;
varying flat float lit;
varying float wall;
varying vec3 wp;
varying float leaves;
varying flat vec4 own;

void vertex() {
	float packed = INSTANCE_CUSTOM.x;
	if (UV.x > 0.5) {
		packed = UV.x < 1.5 ? COLOR.r : (UV.x < 2.5 ? COLOR.g : (UV.x < 3.5 ? COLOR.b : COLOR.a));
	}
	own = CUSTOM0;
	leaves = UV.y;
	vec3 srgb = vec3(floor(packed / 65536.0), mod(floor(packed / 256.0), 256.0), mod(packed, 256.0)) / 255.0;
	tint = pow(srgb, vec3(2.2));
	shine = INSTANCE_CUSTOM.y * copy_glow;
	lit = INSTANCE_CUSTOM.w * copy_glow;
	on_now = woken(copy_wakes, INSTANCE_CUSTOM.z);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wall = 1.0 - smoothstep(0.3, 0.4, abs(dot(normalize(mat3(MODEL_MATRIX) * NORMAL), normalize(MODEL_MATRIX[1].xyz))));
}

void fragment() {
	vec3 c = pow(own.rgb, vec3(2.2));
	c *= 0.84 * tint;
	if (leaves > 0.5) {
		// a mass of leaves: lit clumps and the dark between them, gone where a pixel is wider than they are
		vec2 q = vec2(wp.x + wp.z * 0.7, wp.y * 1.3 + wp.z * 0.4) * 100.0;
		float px = max(length(dFdx(q)), length(dFdy(q)));
		float n = lnoise(q / 0.75, 5u) * 0.6 + lnoise(q / 0.3, 9u) * 0.4;
		c *= mix(0.8, 0.42 + 0.95 * smoothstep(0.25, 0.8, n), 1.0 - smoothstep(0.25, 0.9, px / 0.75));
	}
	ALBEDO = clouded(c, wp);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	vec3 windows = mix(vec3(0.4, 0.66, 1.0), vec3(1.0, 0.6, 0.28), copy_windows.w) * copy_windows.x * PANES * 0.95
		* copy_window_glow * copy_glow * wall;
	EMISSION = c * tint * (own.a * LIT_MOST * lit + shine) * 1.6 * on_now + windows * on_now;
}
