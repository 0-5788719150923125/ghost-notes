// A 3D world's lines in ink and its shade hatched (ink.gdshaderinc). The sheet is lit as if it were what stands behind it
// (LIGHT_VERTEX, its normal from the depth), so the hatching lies where the sun does not reach: what faces away from it and
// what another thing's shadow falls on, crossed where it is darkest; what glows is left bare.
//
// THE STROKES ARE THE WORLD'S: where sheets of parallel planes standing in it cut what is there, so they lie on it and never
// slide over the picture. Nearer, strokes come in between those there, each growing from nothing, so they stay as close on the
// screen at any distance.
shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, ambient_light_disabled,
	specular_disabled;

// (a picture of another world, shown on a thing in this one, is inked as it is made)
stencil_mode read, compare_not_equal, 1;

#include "res://shaders/ink.gdshaderinc"

uniform float hatching = 0.5;

varying vec4 strokes_at;    // each way's strokes: how far from the nearest, and from the nearest between two (pixels)
varying vec3 stroke;        // how much is line already, how much may be hatched, how dark it is drawn (0 to 1)
varying float between;      // how far grown the strokes between two are
varying float bears;        // how hard the hand bears down

// How close strokes stand at no hatching and at all of it, and how wide a whole one is (pixels of 1080).
const vec2 APART = vec2(11.0, 6.5);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// The strokes where the planes facing `across` cut the surface at p, dx and dy its steps a pixel and `lean` the hand's drift
// (pixels): x how far from the nearest, y from the nearest of those between two, z how far grown those are.
vec3 strokes(vec3 p, vec3 dx, vec3 dy, vec3 across, float apart, float lean) {
	float rate = max(length(vec2(dot(dx, across), dot(dy, across))), 1e-9);
	float w = exp2(-ceil(log2(rate * apart)));
	float px = 1.0 / (rate * w);
	float at = dot(p, across) * w + lean / px;
	float whole = 0.5 - abs(fract(at) - 0.5);
	float half_at = 0.5 - abs(fract(at * 2.0) - 0.5);
	return vec3(whole * px, half_at * px * 0.5, clamp(px / apart - 1.0, 0.0, 1.0));
}

// The lesser of two steps away from here: a step over an edge is not the surface's.
float step_of(float ahead, float behind, float c) {
	return abs(ahead - c) < abs(c - behind) ? ahead - c : c - behind;
}

void fragment() {
	vec2 size = VIEWPORT_SIZE;
	float unit = min(size.x, size.y) / 1080.0;
	float c = ink_near(SCREEN_UV, INV_PROJECTION_MATRIX);
	float px_angle = 2.0 * abs(INV_PROJECTION_MATRIX[1][1]) / size.y;
	ALBEDO = vec3(0.0);
	EMISSION = ink;
	float line = contours > 0.0 ? ink_lines(SCREEN_UV, size, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, c, px_angle) : 0.0;
	ALPHA = line;
	stroke = vec3(line, 0.0, 0.0);
	strokes_at = vec4(1e3);
	between = 0.0;
	bears = 1.0;
	if (c > 0.0) {
		// where the surface is and how it goes a pixel across and down
		vec2 one = 1.0 / size;
		vec2 slope = vec2(step_of(ink_near(SCREEN_UV + vec2(one.x, 0.0), INV_PROJECTION_MATRIX),
				ink_near(SCREEN_UV - vec2(one.x, 0.0), INV_PROJECTION_MATRIX), c),
			step_of(ink_near(SCREEN_UV + vec2(0.0, one.y), INV_PROJECTION_MATRIX),
				ink_near(SCREEN_UV - vec2(0.0, one.y), INV_PROJECTION_MATRIX), c));
		vec2 ndc = SCREEN_UV * 2.0 - 1.0;
		vec2 open = vec2(INV_PROJECTION_MATRIX[0][0], INV_PROJECTION_MATRIX[1][1]);
		vec3 ray = vec3(ndc * open + INV_PROJECTION_MATRIX[3].xy, -1.0);
		vec3 at = ray / c;
		vec3 dx = vec3(2.0 * one.x * open.x, 0.0, 0.0) / c - ray * slope.x / (c * c);
		vec3 dy = vec3(0.0, 2.0 * one.y * open.y, 0.0) / c - ray * slope.y / (c * c);
		vec3 n = normalize(cross(dx, dy));
		n *= dot(n, at) > 0.0 ? -1.0 : 1.0;
		NORMAL = n;
		LIGHT_VERTEX = at;
		mat3 to_world = mat3(INV_VIEW_MATRIX);
		vec3 p = (INV_VIEW_MATRIX * vec4(at, 1.0)).xyz;
		vec3 wx = to_world * dx;
		vec3 wy = to_world * dy;
		float apart = mix(APART.x, APART.y, hatching) * unit;
		float lean = ink_swell(p, 130.0 * unit * px_angle / c) * apart * 0.25;
		vec3 a = strokes(p, wx, wy, vec3(0.55, 0.62, 0.56), apart, lean);
		vec3 over = abs((to_world * n).y) > 0.75 ? vec3(-0.7, 0.1, 0.7) : vec3(-0.55, 0.62, -0.56);
		vec3 b = strokes(p, wx, wy, over, apart, -lean);
		strokes_at = vec4(a.xy, b.xy);
		between = a.z;
		stroke.z = b.z;
		// what shines by itself, or is far in the haze, is left bare
		vec3 seen = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
		float bright = dot(seen, vec3(0.299, 0.587, 0.114));
		stroke.y = (1.0 - smoothstep(0.6, 1.2, bright)) * (1.0 - ink_haze(length(at)));
		// and so is what is too small or broken to lay strokes on
		float whole = 0.0;
		for (int i = 0; i < 4; i++) {
			float a = float(i) * PI * 0.25 + 0.2;
			vec2 by = vec2(cos(a), sin(a)) * apart * 1.6 / size;
			float bend = ink_near(SCREEN_UV + by, INV_PROJECTION_MATRIX) + ink_near(SCREEN_UV - by, INV_PROJECTION_MATRIX) - 2.0 * c;
			whole += 0.25 * (1.0 - smoothstep(apart * 1.0, apart * 4.0, abs(bend) / c / px_angle));
		}
		stroke.y *= smoothstep(0.2, 0.7, whole) * (1.0 - ink_burns(p));
		// the hand bears down here and lets up there, so a wide shade is drawn in patches and never screened
		bears = 0.62 + 0.38 * ink_swell(p, 420.0 * unit * px_angle / c);
		// (lighter on what lies level: the ground and the water)
		bears *= mix(1.0, 0.7, smoothstep(0.8, 0.98, (to_world * n).y));
	}
}

// How much of a pixel strokes `wide` pixels across cover, those between two as far grown as `grown`.
float covered(vec2 at, float wide, float grown) {
	float whole = clamp(wide * 0.5 - at.x + 0.5, 0.0, 1.0) * min(wide, 1.0);
	float less = wide * grown;
	return max(whole, clamp(less * 0.5 - at.y + 0.5, 0.0, 1.0) * min(less, 1.0));
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		// summed over the suns there are; the last says how dark it is
		float facing = dot(NORMAL, LIGHT);
		DIFFUSE_LIGHT.r += ATTENUATION * smoothstep(-0.03, 0.06, facing);
		float shade = 1.0 - clamp(DIFFUSE_LIGHT.r, 0.0, 1.0);
		float unit = min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y) / 1080.0;
		float apart = mix(APART.x, APART.y, hatching) * unit;
		float most = mix(0.22, 0.5, hatching) * min(hatching * 6.0, 1.0) * bears;
		float hatch = covered(strokes_at.xy, apart * most * shade, between);
		// turned well away as well, it is crossed
		float deep = shade * smoothstep(-0.35, -0.8, facing);
		hatch = max(hatch, covered(strokes_at.zw, apart * most * 0.8 * deep, stroke.z));
		ALPHA = max(stroke.x, hatch * stroke.y * 0.92);
	}
}
