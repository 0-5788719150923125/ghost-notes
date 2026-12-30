// A fountain's pool ([Fountain]): deep clear water lit from under, never still, a ring going out from everywhere a jet comes down
// (`lands`: where, x and z, how long its water is in the air, a number of its own).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform float clock = 0.0;
uniform float pool = 2.0;
uniform float meter = 1.0;
uniform float glows = 0.6;
uniform vec3 deep : source_color = vec3(0.05, 0.5, 0.55);
uniform vec3 lit : source_color = vec3(0.9, 0.98, 1.0);
uniform vec4 lands[24];
uniform int many = 0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

// How high the water stands at `p` (true m)
float water(vec2 p) {
	float h = 0.0;
	for (int i = 0; i < many; i++) {
		vec4 l = lands[i];
		float r = length(p - l.xy / meter);
		h += sin(r * 26.0 - clock * 9.5 + l.w * 6.2832) * exp(-r * 2.6) * 0.8;
	}
	h /= max(sqrt(float(many)), 1.0);
	h += 0.22 * sin(p.x * 7.3 + clock * 1.7 + sin(p.y * 4.1 - clock)) + 0.18 * sin(p.y * 9.1 - clock * 2.1 + sin(p.x * 5.3));
	return h * 0.012;
}

// The light thrown on its floor through that
float caustic(vec2 p) {
	float c = 0.0;
	vec2 w = p * 3.1;
	for (int i = 0; i < 3; i++) {
		w += vec2(sin(w.y * 1.3 + clock * 0.9 + float(i)), cos(w.x * 1.2 - clock * 0.8 + float(i) * 2.0)) * 0.7;
		c += 1.0 / (0.12 + abs(sin(w.x) * cos(w.y)) * 3.2);
	}
	return pow(c / 14.0, 1.6);
}

void fragment() {
	vec2 p = at.xz / meter;
	float r = length(at.xz) / pool;
	if (r > 1.0) {
		discard;
	}
	float e = 0.012;
	float h = water(p);
	vec2 slope = vec2(water(p + vec2(e, 0.0)) - h, water(p + vec2(0.0, e)) - h) / e;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float c = caustic(p + slope * 0.6);
	float foam = smoothstep(0.004, 0.012, h) * exp(-r * 0.8);
	ALBEDO = mix(deep * 0.5, lit, foam * 0.35);
	EMISSION = (deep * (0.35 + 1.5 * c) + lit * c * c * 0.35) * glows * mix(1.0, 0.45, r) + lit * fr * 0.25 * glows + lit * foam * 0.25;
	ROUGHNESS = 0.04;
	SPECULAR = 0.75;
	ALPHA = mix(0.9, 1.0, fr);
}
