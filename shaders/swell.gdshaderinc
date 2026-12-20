// The sea's swell over the land it runs in on ([Swell]): what its pictures say, put together for a moment. Lengths in the land's
// centimeters.
uniform bool swells = false;
uniform sampler2D swell_a : filter_linear, repeat_disable;       // a train: what comes in (xy), what is thrown back (zw)
uniform sampler2D swell_b : filter_linear, repeat_disable;
uniform sampler2D swell_marks : filter_linear, repeat_disable;   // how much of it spills, how near struck rock it is, how deep it is
uniform vec2 swell_from = vec2(0.0);
uniform vec2 swell_way = vec2(1.0, 0.0);
uniform float swell_cell = 5.0;
uniform vec2 swell_turns = vec2(0.05, 0.06);                     // a centimeter
uniform vec2 swell_rates = vec2(0.7, 0.8);                       // a second

vec2 swell_turned(vec2 z, float by) {
	return vec2(z.x * cos(by) - z.y * sin(by), z.x * sin(by) + z.y * cos(by));
}

vec2 swell_uv(vec2 p) {
	vec2 q = p - swell_from;
	return (vec2(dot(q, swell_way), dot(q, vec2(-swell_way.y, swell_way.x))) / swell_cell + 0.5) / vec2(textureSize(swell_a, 0));
}

// The water's turn at `p` at `t`: its height (cm), and what that comes from - ahead of a crest the second is over 0, behind it below
vec2 swell_turn(vec2 p, float t) {
	vec2 uv = swell_uv(p);
	float u = dot(p - swell_from, swell_way);
	vec4 a = textureLod(swell_a, uv, 0.0);
	vec4 b = textureLod(swell_b, uv, 0.0);
	vec2 by = swell_turns * u;
	vec2 z = swell_turned(swell_turned(a.xy, by.x) + swell_turned(a.zw, -by.x), -swell_rates.x * t)
		+ swell_turned(swell_turned(b.xy, by.y) + swell_turned(b.zw, -by.y), -swell_rates.y * t);
	// (nothing at its edges: the sea round it lies level)
	vec2 in_by = min(uv, 1.0 - uv);
	return z * smoothstep(0.0, 0.05, min(in_by.x, in_by.y));
}

// ...as it stands: its crests sharper than its troughs
float swell_high(vec2 z) {
	return z.x + clamp((z.x * z.x - z.y * z.y) * 0.11, -0.4, 0.9);
}

float swell_at(vec2 p, float t) {
	return swell_high(swell_turn(p, t));
}
