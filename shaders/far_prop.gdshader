// One of many copies of a prop seen from far off ([TieredProps]): its faces in the colors they were joined with (CUSTOM0, a face's
// own light in the alpha, of LIT_MOST, below 0 where it is a window's), each tinted as the part it is of (UV.x: 0 the copy's tint, 1 to 4 those in its instance color), each copy's tint and light as prop_common.gdshaderinc reads them, with none of the near
// shader's patterns. Its lit windows are their average over a face: too small to tell apart.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/rooms_lit.gdshaderinc"
#include "res://shaders/handed_over.gdshaderinc"
#include "res://shaders/cloth_wind.gdshaderinc"
#include "res://shaders/wanders.gdshaderinc"

const float LIT_MOST = 8.0;
// How much of a wall its window panes cover (prop_common's copy_window_light), and their middling brightness
const float PANES = 0.185;

uniform float copy_glow = 1.0;
uniform vec4 copy_flicker = vec4(0.0);
uniform vec4 copy_windows = vec4(0.0);
uniform float copy_window_glow = 2.0;

// The thing's cloth, as far off as it is ([HungCloth]): up to three pieces, each the box it fills at rest, where it is held, its
// numbers and its facing, as cloth_wind.gdshaderinc reads them (m, the thing's own space)
const int CLOTHS = 3;
uniform int cloths = 0;
uniform vec3 cloth_lo[CLOTHS];
uniform vec3 cloth_hi[CLOTHS];
uniform vec3 cloth_hold[CLOTHS];
uniform vec4 cloth_of[CLOTHS];
uniform vec4 cloth_faces[CLOTHS];
uniform bool cloth_turned = false;

varying flat vec3 tint;
uniform vec2 copy_wakes = vec2(0.0);
varying flat float shine;
varying flat float on_now;
varying flat vec3 rooms;
varying flat float lit;
varying float wall;
varying vec3 wp;
varying float lies;
varying float leaves;
// A spray of leaves ([TieredProps]): where this is across and up it, -1 to 1, and its own number
varying vec2 spray;
varying flat uint spray_own;
varying flat vec4 own;

void vertex() {
	if (cloths > 0 && cloth_told()) {
		for (int i = 0; i < cloths; i++) {
			if (all(greaterThanEqual(VERTEX, cloth_lo[i])) && all(lessThanEqual(VERTEX, cloth_hi[i]))) {
				vec3 by = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
				cloth_moved(VERTEX, NORMAL, cloth_hold[i], cloth_of[i], cloth_faces[i],
					cloth_blow(MODEL_MATRIX, INSTANCE_CUSTOM.z, cloth_turned), by, INSTANCE_CUSTOM.z);
				break;
			}
		}
	}
	if (wander_by.x > 0.0) {
		vec3 at_v = VERTEX;
		vec3 at_n = NORMAL;
		wandered(MODEL_MATRIX, INSTANCE_CUSTOM.z, false, at_v, at_n);
		VERTEX = at_v;
		NORMAL = at_n;
	}
	shown_of = handed_over(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, INSTANCE_CUSTOM.z);
	VERTEX *= shown_at_all(shown_of) ? 1.0 : 0.0;
	float packed = INSTANCE_CUSTOM.x;
	if (UV.x > 0.5) {
		packed = UV.x < 1.5 ? COLOR.r : (UV.x < 2.5 ? COLOR.g : (UV.x < 3.5 ? COLOR.b : COLOR.a));
	}
	own = CUSTOM0;
	leaves = UV.y;
	spray = CUSTOM1.xy;
	spray_own = lhash(uint(CUSTOM1.w) ^ floatBitsToUint(INSTANCE_CUSTOM.z));
	if (leaves > 1.5) {
		// spread toward the eye (the light, where it is a shade), turned its own way, and lit as the round of the crown it is of
		float turn = float(spray_own & 1023u) * 0.00614;
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * CUSTOM1.xy;
		vec3 across = INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
		vec3 mine = vec3(dot(across, MODEL_MATRIX[0].xyz), dot(across, MODEL_MATRIX[1].xyz), dot(across, MODEL_MATRIX[2].xyz));
		vec3 by = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz),
			dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
		float size = CUSTOM1.z * (0.85 + 0.35 * float((spray_own >> 10u) & 255u) / 255.0) * (shown_at_all(shown_of) ? 1.0 : 0.0);
		VERTEX += mine / by * sqrt(by.y) * size;
		NORMAL = normalize(NORMAL + mine / sqrt(by) * 0.55);
	}
	vec3 srgb = vec3(floor(packed / 65536.0), mod(floor(packed / 256.0), 256.0), mod(packed, 256.0)) / 255.0;
	tint = pow(srgb, vec3(2.2));
	float flash = wander_lit(INSTANCE_CUSTOM.z);
	shine = INSTANCE_CUSTOM.y * copy_glow * flash;
	lit = INSTANCE_CUSTOM.w * copy_glow * flash;
	on_now = woken(copy_wakes, INSTANCE_CUSTOM.z);
	rooms = own.a < 0.0 && copy_rooms.x > 0.0 ? rooms_light(INSTANCE_CUSTOM.z) : vec3(1.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lies = dot(normalize(mat3(MODEL_MATRIX) * NORMAL), normalize(MODEL_MATRIX[1].xyz));
	wall = 1.0 - smoothstep(0.3, 0.4, abs(dot(normalize(mat3(MODEL_MATRIX) * NORMAL), normalize(MODEL_MATRIX[1].xyz))));
}

void fragment() {
	if (handed_off(shown_of, FRAGCOORD.xy)) {
		discard;
	}
	vec3 c = pow(own.rgb, vec3(2.2));
	c *= 0.84 * tint;
	if (leaves > 1.5) {
		// strokes of leaves laid over each other: each a leaf's long drop, turned its own way, the nearest on top
		vec2 q = spray * 3.2;
		float px = max(length(dFdx(q)), length(dFdy(q)));
		ivec2 cell = ivec2(floor(q));
		float top = -1.0;
		float tone = 0.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec2 i = cell + ivec2(x, y);
				uint own_leaf = lhash(lhash(uint(i.x + 64) ^ spray_own) ^ uint(i.y + 64));
				vec2 mid = vec2(i) + 0.5 + (vec2(float(own_leaf & 255u), float((own_leaf >> 8u) & 255u)) / 255.0 - 0.5) * 0.8;
				// none past the spray's own round
				if (dot(mid, mid) > 6.6) {
					continue;
				}
				float a = float((own_leaf >> 16u) & 255u) * 0.02464;
				vec2 d = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * (q - mid);
				float over = float(own_leaf >> 24u) / 255.0;
				if (length(d * vec2(1.0, 1.9)) < 0.82 + px * 0.5 && over > top) {
					top = over;
					tone = over * 0.6 + 0.4 * smoothstep(-0.8, 0.8, d.x);
				}
			}
		}
		if (top < 0.0) {
			discard;
		}
		// (the strokes' lights and darks gone where a pixel is wider than they are)
		c *= mix(0.95, 0.5 + 0.95 * tone, 1.0 - smoothstep(0.4, 1.2, px)) * (0.82 + 0.36 * float((spray_own >> 18u) & 255u) / 255.0);
	} else if (leaves > 0.5) {
		// a mass of leaves: lit clumps and the dark between them, gone where a pixel is wider than they are
		vec2 q = vec2(wp.x + wp.z * 0.7, wp.y * 1.3 + wp.z * 0.4) * 100.0;
		float px = max(length(dFdx(q)), length(dFdy(q)));
		float n = lnoise(q / 0.75, 5u) * 0.6 + lnoise(q / 0.3, 9u) * 0.4;
		c *= 0.72 * mix(0.8, 0.42 + 0.95 * smoothstep(0.25, 0.8, n), 1.0 - smoothstep(0.25, 0.9, px / 0.75));
	}
	ALBEDO = climed_built(clouded(c, wp), wp, lies);
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	vec3 windows = mix(vec3(0.4, 0.66, 1.0), vec3(1.0, 0.6, 0.28), copy_windows.w) * copy_windows.x * PANES * 0.95
		* copy_window_glow * copy_glow * wall;
	EMISSION = c * tint * (abs(own.a) * LIT_MOST * lit * rooms + shine) * 1.6 * on_now + windows * on_now;
	if (own.a < 0.0 && copy_rooms.x > 0.0) {
		ALBEDO *= 1.0 - 0.85 * smoothstep(0.03, 0.1, -own.a);
	}
}
