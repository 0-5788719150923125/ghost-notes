// Lines hung through the air, every span a copy of one strip ([HungLines]): power lines, a washing line's cord, a string over a street.
//
// A copy's x runs from its one end to its other and its y is how its middle hangs below the line between them (up where it arches),
// so the curve is a parabola worked here; its z is the level ground's z where it stands, so the wind ([ShowState]) blows it aside the
// right way on ground bent through space. Its number holds (as INSTANCE_CUSTOM) how thick it is (m), its own number, what it is for
// (LineNet's sorts) and 1 where it arches up.
//
// NEVER THINNER THAN A PIXEL, SO IT NEVER BREAKS UP: past where it would be, it stays a pixel wide and is as faint as it is thin, and
// fades to nothing by `fades`, each sort its own: a house's drop first, a street's run last.
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

// How far off each sort is gone by, m for each m a line is long (a run, a drop, over a street, needless; loose ends and lines on
// walls go as drops).
uniform vec4 fades = vec4(90.0, 35.0, 90.0, 35.0);
uniform float sway = 1.0;

varying flat vec3 tint;
varying float strength;

void vertex() {
	float t = UV.x;
	float bow = 4.0 * t * (1.0 - t);
	float sort = floor(INSTANCE_CUSTOM.z + 0.5);
	vec3 a = MODEL_MATRIX[3].xyz - MODEL_MATRIX[0].xyz * 0.5;
	vec3 along = MODEL_MATRIX[0].xyz;
	vec3 hang = MODEL_MATRIX[1].xyz;
	vec3 up = normalize(hang) * (INSTANCE_CUSTOM.w > 0.5 ? 1.0 : -1.0);
	vec3 south = normalize(MODEL_MATRIX[2].xyz);
	vec3 east = cross(up, south);
	vec4 wind = texelFetch(show_state, ivec2(3, 0), 0);
	float own = INSTANCE_CUSTOM.y;
	float k = length(wind.xy);
	float beat = 6.2831853 * (show_clock() * mix(0.16, 0.3, fract(own * 17.3)) + own * 31.0);
	// (an end left hanging swings from where it is held; a span between its two ends)
	bool loose = sort > 3.5 && sort < 4.5;
	float give = loose ? t * t * length(along) * 0.35 : bow * (length(hang) * 0.45 + length(along) * 0.002);
	if (sort > 4.5) {
		give = 0.0;
	}
	vec3 blown = (east * wind.x + south * wind.y) * (0.55 + 0.45 * sin(beat) + 0.12 * sin(beat * 2.7 + t * 5.0)) * give * sway;
	vec3 p = a + along * t + hang * bow + blown;
	vec3 ways = along + hang * 4.0 * (1.0 - 2.0 * t);
	// as wide as it is thick, or a pixel where that is more
	float far = -(VIEW_MATRIX * vec4(p, 1.0)).z;
	float px = 2.0 * max(far, 1e-4) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		px = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	}
	px = abs(px);
	float thick = INSTANCE_CUSTOM.x;
	float wide = max(thick, px * 1.15);
	float until = (sort < 0.5 ? fades.x : sort < 1.5 ? fades.y : sort < 2.5 ? fades.z : fades.w) * max(length(along), 0.01);
	strength = clamp(thick / wide, 0.0, 1.0) * (1.0 - smoothstep(until * 0.55, until, far));
	strength *= smoothstep(0.03, 0.08, strength);
	// (one right at the eye is a bar across the picture: it goes as it nears)
	strength *= smoothstep(50.0, 160.0, far / max(thick, 1e-6));
	vec3 side = cross(normalize(ways), normalize(CAMERA_POSITION_WORLD - p));
	side = dot(side, side) > 1e-8 ? normalize(side) : east;
	p += side * (UV.y - 0.5) * wide;
	if (strength < 0.004) {
		p = a;
	}
	VERTEX = p;
	NORMAL = up;
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = strength;
}
