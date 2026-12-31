// One of many copies of a prop seen from far off ([TieredProps]): its faces in the colors they were joined with (CUSTOM0, a face's
// own light in the alpha, of LIT_MOST, below 0 where it is a window's), each tinted as the part it is of (UV.x: 0 the copy's tint, 1 to 4 those in its instance color), each copy's tint and light as prop_common.gdshaderinc reads them, with none of the near
// shader's patterns but the color that wanders over a thing (rich.gdshaderinc). Its lit windows are their average over a face: too small to tell apart.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/grown.gdshaderinc"
#include "res://shaders/rooms_lit.gdshaderinc"
#include "res://shaders/handed_over.gdshaderinc"
#include "res://shaders/cloth_wind.gdshaderinc"
#include "res://shaders/wanders.gdshaderinc"
#include "res://shaders/foliage.gdshaderinc"
#include "res://shaders/rich.gdshaderinc"
#include "res://shaders/noise_common.gdshaderinc"
#include "res://shaders/struck.gdshaderinc"

const float LIT_MOST = 8.0;
// How much of a wall its window panes cover (prop_common's copy_window_light), and their middling brightness
const float PANES = 0.185;

uniform float copy_glow = 1.0;
uniform vec4 copy_flicker = vec4(0.0);
uniform vec4 copy_windows = vec4(0.0);
uniform float copy_window_glow = 2.0;
// A coin ([Props] texture `struck`): how wide it is (cm; 0: this is none), the number its make adds to a copy's own, whether it has a
// hole, and the color in its hollows. Its faces are struck as they are near by, as fine as is seen
uniform float struck_wide = 0.0;
uniform float struck_adds = 0.0;
uniform bool struck_hole = false;
uniform vec3 struck_second : source_color = vec3(0.05);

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
// A spray of leaves ([TieredProps]): where this is on its sheet, as foliage.gdshaderinc has it, and its own number
varying vec2 spray;
varying flat float spray_own;
// ...and where a point of its middle is, and faces, in the thing itself
varying vec3 own_at;
varying vec3 own_nrm;
varying flat vec4 own;
varying flat float own_n;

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
	VERTEX = grown(surged(VERTEX, MODEL_MATRIX, INSTANCE_CUSTOM.z), MODEL_MATRIX, INSTANCE_CUSTOM.z);
	shown_of = handed_over(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, INSTANCE_CUSTOM.z);
	VERTEX *= shown_at_all(shown_of) ? 1.0 : 0.0;
	float packed = INSTANCE_CUSTOM.x;
	if (UV.x > 0.5) {
		packed = UV.x < 1.5 ? COLOR.r : (UV.x < 2.5 ? COLOR.g : (UV.x < 3.5 ? COLOR.b : COLOR.a));
	}
	own = CUSTOM0;
	own_n = INSTANCE_CUSTOM.z;
	leaves = UV.y;
	own_at = VERTEX;
	own_nrm = NORMAL;
	spray = CUSTOM1.xy;
	// (another of its kind's numbers on each copy)
	float kinds = CUSTOM1.w >= NEEDLES ? NEEDLES : 8.0;
	spray_own = kinds + mod(CUSTOM1.w - kinds + floor(INSTANCE_CUSTOM.z * 997.0), 24.0);
	if (leaves > 1.5) {
		// turned about its own twig to face the eye (the light, where it is a shade), as a strand of fur is, and never seen so end on
		// that it is nothing
		mat3 turn = mat3(MODEL_MATRIX);
		vec3 twig = turn * CUSTOM2.xyz;
		float long = length(twig);
		vec3 look = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz
			: normalize(INV_VIEW_MATRIX[3].xyz - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
		vec3 up = twig - look * dot(twig, look);
		float seen = length(up);
		up = seen > long * 0.02 ? up / seen : INV_VIEW_MATRIX[1].xyz;
		vec3 off = up * (spray.y - 0.5) * max(seen, long * 0.6)
			+ cross(up, look) * spray.x / SHEET_ACROSS * CUSTOM1.z * long / max(length(CUSTOM2.xyz), 1e-6);
		vec3 by = vec3(dot(turn[0], turn[0]), dot(turn[1], turn[1]), dot(turn[2], turn[2]));
		VERTEX += off * turn / max(by, vec3(1e-12)) * (shown_at_all(shown_of) ? 1.0 : 0.0);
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
	if (leaves < 0.5) {
		c = toned(c, own_at, normalize(own_nrm + vec3(0.0, 1e-6, 0.0)).y, own_n);
	}
	c *= 0.84 * tint;
	if (leaves > 1.5) {
		Leaf leaf = leaf_at(spray, spray_own, max(length(dFdx(spray)), length(dFdy(spray))));
		if (leaf.there < 0.5) {
			discard;
		}
		c *= leaf_shade(leaf, spray.y) * leaf_hue(leaf, spray.y);
		NORMAL = normalize(NORMAL + vec3(leaf.tilt, 0.0) * 0.4);
	} else if (leaves > 0.5) {
		// the middle of a mass of them, seen between its sprays
		vec3 at = own_at / max(handed_spans.x * 0.12, 1e-5);
		Leaf leaf = leaf_behind(at, own_nrm, max(length(dFdx(at)), length(dFdy(at))));
		c *= 0.3 + 0.85 * leaf.tone;
		NORMAL = normalize(NORMAL + vec3(leaf.tilt, 0.0) * 0.5);
	}
	float metal = 0.0;
	float rough = 0.85;
	if (struck_wide > 0.0) {
		vec3 way = normalize(own_nrm + vec3(0.0, 1e-6, 0.0));
		vec2 face = vec2(own_at.x * (way.y < 0.0 ? -1.0 : 1.0), own_at.z) * 200.0 / struck_wide;
		float px = max(length(dFdx(face)), length(dFdy(face)));
		vec3 die = struck(face, fract(own_n + struck_adds + (way.y < 0.0 ? 0.37 : 0.0)), px, struck_hole);
		float on = step(0.6, abs(way.y)) * (1.0 - smoothstep(0.3, 0.7, px));
		c = mix(c, struck_second, die.z * on * 0.8) * mix(1.0, 0.42 + 0.95 * die.x, on);
		// (its relief, as deep as a coin's is, tips the light)
		vec3 a = dFdx(VERTEX);
		vec3 b = dFdy(VERTEX);
		float up = die.x * on * struck_wide * 0.00022;
		vec3 r1 = cross(b, NORMAL);
		vec3 r2 = cross(NORMAL, a);
		float det = dot(a, r1);
		vec3 grad = sign(det) * (dFdx(up) * r1 + dFdy(up) * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad);
		metal = 0.75;
		rough = clamp(0.36 + die.y * on, 0.2, 0.9);
	}
	ALBEDO = climed_built(clouded(c, wp), wp, lies);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = leaves > 0.5 ? 0.06 : 0.3;
	vec3 windows = mix(vec3(0.4, 0.66, 1.0), vec3(1.0, 0.6, 0.28), copy_windows.w) * copy_windows.x * PANES * 0.95
		* copy_window_glow * copy_glow * wall;
	EMISSION = c * tint * (abs(own.a) * LIT_MOST * lit * rooms + shine) * 1.6 * on_now + windows * on_now;
	if (own.a < 0.0 && copy_rooms.x > 0.0) {
		ALBEDO *= 1.0 - 0.85 * smoothstep(0.03, 0.1, -own.a);
	}
}
