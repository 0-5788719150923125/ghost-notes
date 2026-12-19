// What a lens throws across the frame from the bright suns in view (src/render/lens_flare.gd): a glare and fine rays round each,
// a streak across it, and along the line from it through the frame's middle the ghosts of the lens's own iris and a halo, each
// splitting into colors at its rim, the more of them and the wider the further up `amount` is.
//
// Worked out for the eye that draws it, so two views of one world each have their own: the strongest KEPT of the suns told are
// found for each corner of the sheet, and how much of each is seen is read off the depth at points spread over its disc.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

#define MOST 12
#define KEPT 4
#define TAPS 16

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float amount = 0.0;
uniform int count = 0;
uniform vec4 place[MOST];     // its middle (m) and its radius (m); one in a sky: the way to it, and its radius less than none (radians)
uniform vec4 tint[MOST];      // its color (linear), and how bright it is

varying flat vec4 sun[KEPT];   // where it is (half the frame's short side, from its middle), its radius there, how much is seen
varying flat vec3 hue[KEPT];

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// How much of sun k the lens takes (0 none), where it stands in the frame and how wide it is there (half the frame's short side).
float seen_of(int k, vec2 size, mat4 view, mat4 proj, mat4 inv_proj, out vec3 stands) {
	stands = vec3(0.0);
	bool sky = place[k].w < 0.0;
	vec3 v = sky ? mat3(view) * normalize(place[k].xyz) : (view * vec4(place[k].xyz, 1.0)).xyz;
	if (v.z > -1e-5) {
		return 0.0;
	}
	float away = length(v);
	vec2 open = vec2(proj[0][0], abs(proj[1][1]));
	// (the projection's way up is the renderer's: a point of the frame is worked out from its inverse's signs)
	vec2 uv = vec2(v.x / -v.z * open.x, v.y / -v.z * open.y * sign(inv_proj[1][1])) * 0.5 + 0.5;
	vec2 half_frame = size / min(size.x, size.y);
	float r = (sky ? -place[k].w : place[k].w / away) * open.y * half_frame.y;
	stands = vec3((uv - 0.5) * 2.0 * half_frame, r);
	// (read over a disc no smaller than a few pixels, so a small sun goes behind a wall as smoothly as a large one)
	float over = max(r * 0.9, 0.02);
	float sum = 0.0;
	for (int i = 0; i < TAPS; i++) {
		float a = float(i) * 2.39996;
		vec2 d = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / float(TAPS));
		vec2 at = uv + d * over * 0.5 / half_frame;
		vec2 room = min(at, 1.0 - at) * half_frame;
		float in_frame = smoothstep(0.0, 0.09, min(room.x, room.y));
		if (in_frame <= 0.0) {
			continue;
		}
		float depth = textureLod(depth_tex, at, 0.0).r;
		float clear = 0.0;
		if (sky) {
			// a cloud drawn on the sky dims the disc itself
			vec2 on = uv + d * min(r * 0.7, over) * 0.5 / half_frame;
			float shines = lum(textureLod(screen_tex, on, 0.0).rgb) / max(lum(tint[k].rgb), 0.01);
			clear = depth < 3e-7 ? smoothstep(0.7, 1.15, shines) : 0.0;
		} else {
			float ahead = 1.0 / max(inv_proj[2][3] * depth + inv_proj[3][3], 1e-9);
			clear = ahead > -v.z - place[k].w * 1.1 ? 1.0 : 0.0;
		}
		sum += clear * in_frame;
	}
	return sum / float(TAPS) * tint[k].w * clamp(sqrt(r / 0.02), 0.3, 1.4);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
	float score[MOST];
	vec3 at[MOST];
	for (int k = 0; k < MOST; k++) {
		score[k] = 0.0;
		at[k] = vec3(0.0);
		if (k < count) {
			score[k] = seen_of(k, VIEWPORT_SIZE, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, at[k]);
		}
	}
	float next = 0.0;
	for (int n = 0; n <= KEPT; n++) {
		int best = -1;
		for (int k = 0; k < count; k++) {
			if (score[k] > 0.0 && (best < 0 || score[k] > score[best])) {
				best = k;
			}
		}
		if (n == KEPT) {
			next = best < 0 ? 0.0 : score[best];
			break;
		}
		sun[n] = vec4(0.0);
		hue[n] = vec3(0.0);
		if (best >= 0) {
			sun[n] = vec4(at[best], score[best]);
			hue[n] = tint[best].rgb / max(max(tint[best].r, max(tint[best].g, tint[best].b)), 0.01);
			score[best] = 0.0;
		}
	}
	// the weakest kept goes out as the next comes level with it, so one taking another's place is never a jump
	for (int n = 0; n < KEPT; n++) {
		sun[n].w *= clamp((sun[n].w - next) / max(sun[n].w * 0.25, 1e-5), 0.0, 1.0);
	}
}

// One ghost at p: the iris seen out of focus, rounded and cut by the barrel's edge on the side away from the middle, its rim a
// little brighter than its inside. Red, green and blue each come out a little larger than the last.
vec3 ghost(vec2 p, vec2 at, float r, float soft, float rim) {
	vec3 out_of = vec3(0.0);
	vec2 to = p - at;
	if (dot(to, to) > r * r * 1.5) {
		return out_of;
	}
	float a = atan(to.y, to.x) + 0.35;
	float blades = cos(mod(a, PI / 3.5) - PI / 7.0);
	float d = length(to) * mix(1.0, blades / cos(PI / 7.0), 0.45);
	float cut = length(to + at * r * 0.55);
	for (int c = 0; c < 3; c++) {
		float own = r * (0.93 + 0.07 * float(c));
		float in_it = 1.0 - smoothstep(own * (1.0 - soft), own, d);
		float held = 1.0 - smoothstep(own * (1.12 - soft), own * 1.12, cut);
		out_of[c] = in_it * held * (mix(0.35, 1.0, pow(min(d / own, 1.0), 3.0) * rim + 1.0 - rim));
	}
	return out_of;
}

// A ring's colors, from inside it to out.
vec3 spread_of(float x) {
	return clamp(vec3(1.0 - abs(x - 0.55) * 2.2, 1.0 - abs(x) * 2.2, 1.0 - abs(x + 0.55) * 2.2), 0.0, 1.0);
}

// The ghosts: how far along the line from the sun through the middle (1 the sun, 0 the middle), how wide, how bright, how soft.
const int GHOSTS = 9;
const vec4 GHOST[9] = vec4[](vec4(-0.42, 0.075, 1.0, 0.16), vec4(0.46, 0.035, 1.2, 0.22), vec4(-0.78, 0.17, 0.5, 0.10),
	vec4(-0.2, 0.028, 1.5, 0.3), vec4(-1.25, 0.30, 0.30, 0.08), vec4(0.24, 0.10, 0.45, 0.35), vec4(-0.6, 0.045, 1.1, 0.2),
	vec4(-1.6, 0.12, 0.6, 0.14), vec4(0.7, 0.2, 0.22, 0.12));
const vec3 COAT[9] = vec3[](vec3(0.55, 1.0, 0.72), vec3(1.0, 0.72, 0.45), vec3(0.62, 0.72, 1.0), vec3(1.0, 0.9, 0.7),
	vec3(0.85, 0.6, 1.0), vec3(1.0, 0.62, 0.5), vec3(0.5, 0.9, 1.0), vec3(1.0, 0.75, 0.5), vec3(0.6, 1.0, 0.8));

void fragment() {
	vec2 half_frame = VIEWPORT_SIZE / min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y);
	vec2 p = (SCREEN_UV - 0.5) * 2.0 * half_frame;
	vec3 c = vec3(0.0);
	float wide = mix(0.75, 1.5, amount);
	for (int n = 0; n < KEPT; n++) {
		float much = sun[n].w * amount;
		if (much < 0.002) {
			continue;
		}
		vec2 s = sun[n].xy;
		vec2 to = p - s;
		float d = length(to);
		float r = max(sun[n].z, 0.012);
		// the glare: light scattered in the glass, and fine rays of the iris's blades, no two as long
		float glare = 0.55 / (1.0 + pow(d / (r + 0.05 * wide), 2.0)) + 0.10 * exp(-d * 2.2 / wide);
		float a = atan(to.y, to.x);
		float rays = pow(abs(cos(a * 3.5 + 0.4)), 36.0) * (0.55 + 0.45 * sin(a * 3.0 + 1.0));
		glare += rays * 0.22 * exp(-d * 6.0 / wide) * smoothstep(r * 0.8, r * 2.5, d);
		c += hue[n] * glare * much;
		// the streak, thin and long, going to the blue of its coating
		float along = abs(to.x) / (0.9 * wide);
		float thin = exp(-abs(to.y) / (0.0045 + 0.006 * amount)) + 0.22 * exp(-abs(to.y) / (0.03 * wide));
		c += mix(hue[n], vec3(0.45, 0.62, 1.0), smoothstep(0.0, 0.7, along) * 0.6) * thin * exp(-along * along * 1.6) * 0.5 * much;
		// the ghosts, more of them up the dial
		for (int i = 0; i < GHOSTS; i++) {
			float there = clamp(amount * float(GHOSTS) * 1.15 - float(i) + 1.0, 0.0, 1.0);
			if (there <= 0.0) {
				break;
			}
			c += ghost(p, s * GHOST[i].x, GHOST[i].y * wide, GHOST[i].w, 0.7) * mix(hue[n], hue[n] * COAT[i], 0.75)
				* GHOST[i].z * there * 0.11 * much;
		}
		// the halo: a ring round the middle's far side, strongest across from the sun
		vec2 mid = -s * 0.35;
		float ring = length(p - mid) - 0.62 * wide;
		float side = 0.25 + 0.75 * smoothstep(-0.4, 1.0, dot(normalize(p - mid + vec2(1e-5)), normalize(-s + vec2(1e-5))));
		c += mix(vec3(0.5), spread_of(ring / (0.05 * wide)), 0.55) * exp(-pow(ring / (0.05 * wide), 2.0)) * hue[n] * side * 0.10 * smoothstep(0.1, 0.6, amount) * much;
	}
	ALBEDO = c;
}
