// The sea thrown up where it strikes rock ([SurfSpray]): a copy stands at each place struck, its z out from the rock, and its
// INSTANCE_CUSTOM is the swell's turn there ([Swell.Hit]). As each crest comes to it, and as high as that crest is, its drops go up
// and out and fall back by their weight, and some of it hangs as mist and goes with the wind. All of it by the show's clock.
shader_type spatial;
render_mode skip_vertex_transform, diffuse_lambert_wrap, specular_disabled, depth_draw_never, shadows_disabled, cull_disabled;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform vec2 swell_rates = vec2(0.7, 0.8);
uniform vec2 wind = vec2(0.8, 0.3);     // the way mist goes (m a second of the place's own)

varying vec4 own;
varying float much;
varying vec3 at_w;

vec2 turn_at(vec4 waves, float t) {
	vec2 by = -swell_rates * t;
	return vec2(waves.x * cos(by.x) - waves.y * sin(by.x), waves.x * sin(by.x) + waves.y * cos(by.x))
		+ vec2(waves.z * cos(by.y) - waves.w * sin(by.y), waves.z * sin(by.y) + waves.w * cos(by.y));
}

void vertex() {
	own = CUSTOM0;
	float t = show_clock();
	vec2 now = turn_at(INSTANCE_CUSTOM, t);
	float beat = 6.2832 / (0.5 * (swell_rates.x + swell_rates.y));
	// how long since the last crest, and how high that was
	float since = fract(-atan(now.y, now.x) / 6.2832) * beat;
	float crest = length(turn_at(INSTANCE_CUSTOM, t - since));
	float hard = smoothstep(0.3, 2.2, crest);
	bool mist = own.w > 0.7;
	float age = since - own.w * 0.35 - own.z * 0.25;
	float up = (6.0 + 15.0 * hard) * (0.4 + 0.6 * own.x * own.x);
	float falls = mist ? 3.2 : 9.81;
	float life = 2.0 * up / falls;
	if (mist) {
		up *= 0.62;
		life = min(life, beat * 0.8);
	}
	float u = age / life;
	vec3 along = normalize(MODEL_MATRIX[0].xyz);
	vec3 out_by = normalize(MODEL_MATRIX[2].xyz);
	float spread = (own.z - 0.5) * 2.0;
	vec3 p = along * (spread * (3.0 + 2.2 * age)) + out_by * (0.3 + own.y * 2.6 * age) + vec3(0.0, max(now.x, -1.0) - 0.4 + up * age
		- 0.5 * falls * age * age, 0.0);
	if (mist) {
		p.xz += wind * age * 1.6;
	}
	float size = mix(1.6, mist ? 11.0 : 4.6, sqrt(clamp(u, 0.0, 1.0))) * (0.6 + 0.8 * own.y) * (0.5 + 0.6 * hard);
	much = age > 0.0 && u < 1.0 ? smoothstep(0.0, 0.05, u) * pow(1.0 - u, mist ? 1.6 : 0.8) * smoothstep(0.02, 0.4, hard) * (mist ? 0.42 : 1.0) : 0.0;
	at_w = MODEL_MATRIX[3].xyz + p * 0.01;
	vec3 seen = (VIEW_MATRIX * vec4(at_w, 1.0)).xyz;
	float a = own.x * 6.2832 + age * (own.y - 0.5);
	vec2 corner = (UV - 0.5) * (much > 0.0 ? size * 0.01 : 0.0);
	// (drawn out the way it goes as it goes up fast)
	seen.xy += vec2(corner.x * cos(a) - corner.y * sin(a), (corner.x * sin(a) + corner.y * cos(a)) * (mist ? 1.0 : 1.0 + 0.9 * (1.0 - clamp(u * 2.0, 0.0, 1.0))));
	VERTEX = seen;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float n = lnoise(UV * 4.0 + own.xy * 37.0, 201u) * 0.6 + lnoise(UV * 11.0 + own.zw * 53.0, 203u) * 0.4;
	float a = smoothstep(1.0, 0.1, length(q) + (n - 0.5) * 1.1) * much;
	if (a < 0.004) {
		discard;
	}
	ALBEDO = clouded(vec3(0.86, 0.89, 0.91), at_w);
	ALPHA = clamp(a, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
