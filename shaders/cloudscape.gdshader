// A sky of cloud ([Cloudscape]): one quad that is the whole frame, each pixel's line of sight followed through the layer of air the
// clouds stand in - from where it enters at their bases to where it leaves at their tops, the earth's own curve under it, so a layer
// comes down to the horizon - as far as what is solid before it. Where cloud is, how high it piles and how it billows is noise at
// three scales. Each step is lit by the sun as much as the cloud toward it lets through, forward round the sun, and by the sky it
// hangs in; far off it is lost in the air. Places are in true kilometers from the place's middle; on the show's clock, never TIME.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;

const float EARTH = 6371.0;
const int STEPS = 170;
// How many of a kind's clouds there are across the map of where they gather.
const float ACROSS = 24.0;

uniform sampler3D billows : filter_linear, repeat_enable;
uniform sampler2D gather : filter_linear, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float clock = 0.0;
uniform float km = 0.1;
uniform float size = 7.0;
uniform float height = 1.3;
uniform float tall = 8.0;
uniform float sees = 90.0;
uniform float cover = 0.42;
uniform float solid = 1.0;
uniform float billow = 1.0;
uniform float bright = 1.0;
uniform float tower = 0.8;
uniform float taper = 2.0;
uniform float edge = 0.35;
uniform float sharp = 3.4;
uniform float grain = 2.5;
uniform float stretch = 1.0;
uniform float thin = 1.0;
uniform vec3 octaves = vec3(0.55, 0.3, 0.15);
uniform vec2 way = vec2(1.0, 0.0);
uniform vec2 from = vec2(0.0);
uniform vec2 gone = vec2(0.0);          // how far the wind has carried it (km)

uniform vec3 to_sun = vec3(0.0, 0.5, 0.5);
uniform vec3 sun : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(1.0);
uniform vec3 cloud : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.5);
uniform vec3 top : source_color = vec3(0.2, 0.4, 0.7);
uniform vec3 horizon : source_color = vec3(0.8);
uniform float light = 1.0;

varying vec3 looks;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
	vec4 far = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	looks = mat3(INV_VIEW_MATRIX) * (far.xyz / far.w);
}

// How much cloud stands over a place, how high it piles there (0 to 1 of `tall`), and how far over the layer's foot its belly
// hangs: each cloud at a height of its own, rising to its sides, so none is cut off level.
vec3 stands_at(vec2 p) {
	vec2 q = (vec2(dot(p, way) / stretch, dot(p, vec2(-way.y, way.x))) / size + from) / ACROSS;
	// (drawn in from the map's whole range, so a cloud's side is a slope and not a wall)
	float a = mix(0.5, textureLod(gather, q, 0.0).r, 0.62);
	float b = mix(0.5, textureLod(gather, q.yx * 0.83 + vec2(0.37, 0.61), 0.0).r, 0.75);
	float need = mix(0.8, 0.22, cover);
	float here = smoothstep(need - 0.1, need + 0.16, a);
	float piles = mix(1.0, mix(0.14, 1.0, smoothstep(0.34, 0.74, b)), tower) * mix(0.45, 1.0, here);
	float c = textureLod(gather, q * 2.3 + vec2(0.13, 0.47), 0.0).r;
	float side = 1.0 - here;
	float foot = min(min(size / tall, 1.6) * (0.10 * smoothstep(0.25, 0.75, c) + 0.16 * side * side), 0.45 * piles);
	return vec3(here, piles, foot);
}

// How thick the cloud is at `p` (km), `up` of the layer over its base, where `s` stands; `fine` with its last billows.
float thick(vec3 p, float up, vec3 s, bool fine, float plain, float hard) {
	float over = up - s.z;
	float h = over / max(s.y - s.z, 0.02);
	float belly = min(0.16 * min(size / tall, 1.6), 0.5 * (s.y - s.z));
	if (h >= 1.0 || s.x <= 0.0 || over < -belly) {
		return 0.0;
	}
	vec2 q = vec2(dot(p.xz, way) / stretch, dot(p.xz, vec2(-way.y, way.x)));
	vec3 w = vec3(q.x, p.y - clock * 0.004 * min(size, 4.0) * 0.25, q.y) * grain / (size * 5.0);
	float n = texture(billows, w).r * octaves.x + texture(billows, w * 2.9 + vec3(0.3, 0.1, 0.7)).r * octaves.y;
	// (what is too far off to be told apart is its own middle)
	n = mix(n, 0.5 * (octaves.x + octaves.y), plain * 0.75);
	// (its belly rounded, and hung with billows: what is thick there hangs lower)
	float hangs = (n / (octaves.x + octaves.y) - 0.5) * belly * 2.4 * min(billow, 1.5);
	float body = s.x * (1.0 - pow(max(h, 0.0), taper)) * smoothstep(-0.25 * belly, belly, over + hangs);
	n += fine ? (texture(billows, w * 8.3 + vec3(0.1, 0.6, 0.2)).r * 0.65 + texture(billows, w * 21.0 + vec3(0.5, 0.2, 0.9)).r * 0.35) * octaves.z : 0.5 * octaves.z;
	// (wispy at its foot, heaped at its head)
	float heaps = mix(0.75, 1.0, smoothstep(0.0, 0.25, h));
	return clamp((body - edge + (n - 0.5) * 1.5 * billow * heaps) * sharp * hard, 0.0, 1.0) * smoothstep(0.0, 0.12, body);
}

float scatter(float mu, float g) {
	return (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5);
}

void fragment() {
	vec3 rd = normalize(looks);
	float eye = CAMERA_POSITION_WORLD.y * km;
	float bend = max(1.0 - rd.y * rd.y, 0.0001) / (2.0 * EARTH);
	// where it comes up through a height: eye + y t + bend t^2 = that
	float a0 = rd.y * rd.y + 4.0 * bend * (height - eye);
	float a1 = rd.y * rd.y + 4.0 * bend * (height + tall - eye);
	if (a1 < 0.0) {
		discard;
	}
	float t0 = a0 > 0.0 && eye < height ? (-rd.y + sqrt(a0)) / (2.0 * bend) : 0.0;
	float t1 = (-rd.y + sqrt(a1)) / (2.0 * bend);
	if (eye > height + tall) {
		if (rd.y >= 0.0) {
			discard;
		}
		t0 = (-rd.y - sqrt(a1)) / (2.0 * bend);
	}
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 1e-9), 1.0);
	float behind = length(view.xyz / view.w) * km;
	t1 = min(min(t1, sees * 2.2), depth < 1e-6 ? 1e6 : behind);
	if (!(t1 > t0)) {
		discard;
	}
	vec3 ro = vec3(CAMERA_POSITION_WORLD.x * km, eye, CAMERA_POSITION_WORLD.z * km);
	ro.xz -= gone;
	vec3 s = normalize(to_sun);
	float mu = dot(rd, s);
	float coarse = min(size, tall * 1.6) * 0.05;
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float t = t0 + max(coarse, t0 * 0.010) * jitter;
	float k = 5.5 * solid * thin / min(1.0, tall * 0.5);
	vec3 col = vec3(0.0);
	float T = 1.0;
	vec3 lit_by = mix(vec3(1.0), sun, 0.6) * cloud * (0.25 + light * 0.75) * bright;
	// (its edge is looked for again finely from just before where it is first met, and again past each gap)
	float fine = 0.0;
	for (int i = 0; i < STEPS && t < t1; i++) {
		float ds = max(coarse, t * 0.010) * (fine > 0.0 ? 0.3 : 1.0);
		vec3 p = ro + rd * t;
		p.y = eye + rd.y * t + bend * t * t;
		float up = (p.y - height) / tall;
		// (an edge finer than its steps is a fringe of hits and misses: softer, the longer they are beside the cloud)
		float hard = clamp(size * 0.09 / max(t * 0.010, 0.0001), 0.3, 1.0);
		vec3 at = stands_at(p.xz);
		if (at.x <= 0.0 || up > at.y) {
			t += ds * 1.7;
			fine = 0.0;
			continue;
		}
		float d = thick(p, up, at, t < size * 9.0, smoothstep(size * 7.0, size * 20.0, t), hard);
		if (d > 0.004 && fine <= 0.0 && T > 0.9) {
			fine = 14.0;
			t -= ds * 0.95;
			continue;
		}
		fine -= 1.0;
		if (d > 0.004) {
			ds *= fine > 0.0 ? 1.0 : 0.62;
			// what stands between it and the sun, looked for in steps each longer than the last
			float over = 0.0;
			float l = coarse * 0.9;
			float far = l * 0.5;
			for (int j = 0; j < 4; j++) {
				vec3 q = p + s * far;
				float u = (q.y - height) / tall;
				if (u < 1.0 && u > 0.0) {
					over += thick(q, u, stands_at(q.xz), false, 0.0, 1.0) * l;
				}
				far += l * 1.6;
				l *= 2.1;
			}
			float tau = over * k;
			// (light goes on from drop to drop: what is let through falls off far slower than one scattering says)
			float through = exp(-tau) * 0.62 + exp(-tau * 0.22) * 0.38;
			float h = clamp((up - at.z) / max(at.y - at.z, 0.05), 0.0, 1.0);
			float rim = exp(-tau * 0.7) * min(scatter(mu, 0.72), 9.0) * 0.16;
			vec3 shade = mix(cloud_shade, mix(top, cloud_shade, 0.45) * 1.25, h * 0.7) * mix(0.42, 1.0, h) * (0.3 + 0.55 * clamp(light, 0.0, 1.3));
			// (its belly sees the bright rim of the sky and the land under it, more where it hangs out of the rest of it)
			shade += horizon * cloud * (0.1 + 0.3 * exp(-d * 2.5)) * pow(1.0 - h, 3.0) * clamp(light, 0.15, 1.0);
			vec3 c = mix(shade, lit_by, through * mix(0.6, 1.0, 1.0 - exp(-d * 5.0))) + glow * rim * light;
			float a = 1.0 - exp(-d * k * ds);
			// (lost in the air far off)
			a *= exp(-pow(t / sees, 1.6));
			col += T * a * c;
			T *= 1.0 - a;
			if (T < 0.015) {
				break;
			}
		}
		t += ds;
	}
	float alpha = 1.0 - T;
	if (!(alpha > 0.002 && dot(col, vec3(1.0)) < 90.0)) {
		discard;
	}
	// (solid to the last: a star is far brighter than what it would show through)
	alpha = min(alpha * 1.02, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
