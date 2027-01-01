// A round polished face showing what an eye behind it sees (MirrorGlass): that eye's picture is the face's own square, bent a little by
// the face's dome, in the metal's color.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D seen : hint_default_black, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float swell = 0.35;   // how far the dome bends what is seen
uniform bool broken = false;   // whether it is cracked
uniform vec2 struck = vec2(0.12, 0.2);   // where from, -1 to 1 across and up

// Its crack, from rim to rim through where it was struck, and a branch of it: which way each line runs (radians off the way in to
// the middle), how far, and how far along the first it leaves from.
const int LINES = 3;
const vec3 WAYS[LINES] = { vec3(-0.44, 2.2, 0.0), vec3(2.4, 2.2, 0.0), vec3(-0.95, 0.7, 0.5) };

float drawn(float k) {
	uint h = uint(int(k) + 4096) * 747796405u + 2891336453u;
	h = ((h >> ((h >> 28u) + 4u)) ^ h) * 277803737u;
	return float(((h >> 22u) ^ h) & 0xffffu) / 65536.0;
}

// A crack's own wander off its line `s` along it: straight from bend to bend, no two the same way.
float bent(float s, float n) {
	float k = s * 7.0 + n * 17.0;
	float i = floor(k);
	return (mix(drawn(i), drawn(i + 1.0), k - i) - 0.5) * 0.075 * smoothstep(0.0, 0.12, s);
}

// The line of it nearest p (from where it was struck): how far off it is and to which side, how far along it p is, and which it
// is; -1 where there is none.
vec3 cracked(vec2 p) {
	float inward = atan(-struck.y, -struck.x);
	vec2 first = vec2(cos(inward + WAYS[0].x), sin(inward + WAYS[0].x));
	vec3 out_ = vec3(9.0, 0.0, -1.0);
	for (int n = 0; n < LINES; n++) {
		float began = WAYS[n].z;
		vec2 from = began > 0.0 ? first * began + vec2(-first.y, first.x) * bent(began, 0.0) : vec2(0.0);
		vec2 way = vec2(cos(inward + WAYS[n].x), sin(inward + WAYS[n].x));
		float s = dot(p - from, way);
		if (s < 0.0 || s > WAYS[n].y) {
			continue;
		}
		float off = dot(p - from, vec2(-way.y, way.x)) - bent(s, float(n));
		if (abs(off) < abs(out_.x)) {
			out_ = vec3(off, s / WAYS[n].y, float(n));
		}
	}
	return out_;
}

void fragment() {
	vec2 off = UV - 0.5;
	// (the rim shows the edge of the picture and the middle draws in: a dome makes what is near it smaller)
	vec2 at = 0.5 + off * mix(1.0 - swell * 0.25, 1.0, clamp(dot(off, off) * 4.0, 0.0, 1.0));
	float line = 0.0;
	if (broken) {
		vec2 p = vec2(off.x, -off.y) * 2.0 - struck;
		vec3 c = cracked(p);
		if (c.z >= 0.0) {
			float px = length(fwidth(p)) * 0.5 + 0.0001;
			// (a hair wide and finer as it goes, never under a pixel's share of light)
			float thin = 0.0034 * (1.0 - 0.75 * c.y);
			line = clamp(thin * 2.0 / px, 0.2, 1.0) * (1.0 - smoothstep(thin, thin + px, abs(c.x)));
			// (its edge catches the light along some of its length and is fainter along the rest)
			line *= 0.35 + 0.65 * smoothstep(-0.02, 0.02, bent(c.y * 2.3 + 0.2, c.z + 5.0));
			// (the glass beside it no longer lies quite as it did: what is seen there is a little aside)
			at.x += sign(c.x) * 0.006 * exp(-abs(c.x) * 26.0) * (1.0 - c.y);
		}
	}
	vec3 what = texture(seen, clamp(at, 0.001, 0.999)).rgb;
	// (an edge of glass takes the light from all it faces, its own picture gone from it)
	what = mix(what, textureLod(seen, vec2(0.5), 6.0).rgb * 2.5 + vec3(0.34, 0.37, 0.44), clamp(line, 0.0, 1.0));
	// (metal takes less of its color at a slant)
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = what * mix(tint, vec3(1.0), slant * 0.6) * 0.92 + tint * 0.0004;
}
