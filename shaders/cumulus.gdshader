// Billowing clouds ([CumulusPart], [Cumulus]): each cloud drawn on the inside faces of the box that holds it, its pixel's line
// of sight followed through the box as far as what is solid behind it (the depth texture), through a field that is the sum of
// its puffs' bumps. Where the field passes a threshold, roughened by billowing noise, it is cloud: a flat base, rounded heaps.
// Each step is lit by the moon (`light`) as much as the cloud between it and the moon lets through (two looks toward it),
// scattered forward round the moon and dark at the edges facing it (powder), by the sky from above, and from beneath by what
// glows in the city under it (`glow_map`, seen from above). Near the eye it thins to a veil, so an eye among the clouds is never
// in a wall. The world's fog lies between it and the eye. Drawn after the fog
// layers, a miniature's sheet among them, on the show's clock (`clock`), never TIME.
//
// Over a ribbon (`band`, [CumulusBand]) a cloud's box stands as the ground under it lies and is as large as its model says: its field
// is read in the box's own places, its base is the box's foot, and it drifts by itself.
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;

#include "res://shaders/band_drift.gdshaderinc"
#include "res://shaders/climes.gdshaderinc"

// (Cumulus.MOST * Cumulus.PUFFS)
const int PER = 12;
const int STEPS = 40;
// Where the field becomes cloud, and how sharply.

uniform vec4 puffs[192];
uniform sampler3D lattice : filter_linear, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D glow_map : filter_linear, repeat_disable;
uniform vec4 glow_rect = vec4(0.0, 0.0, 0.0, 0.0);
uniform float clock = 0.0;
uniform vec3 light_dir = vec3(0.3, 0.8, 0.4);
uniform vec3 light_color = vec3(0.4, 0.45, 0.6);
uniform vec3 sky = vec3(0.05, 0.06, 0.09);
uniform vec3 color : source_color = vec3(0.83, 0.86, 0.92);
uniform float underlight = 0.6;
uniform float density = 0.85;
// How finely it billows (per meter) and how much.
uniform float grain = 13.0;
// the kind of cloud's look (data/billows/, its `look`)
uniform float edge = 0.3;
uniform float sharp = 3.2;
uniform vec3 octaves = vec3(0.72, 0.22, 0.06);
uniform float forward = 0.55;
uniform float moonlit = 2.4;
uniform float skylit = 0.6;
uniform float glow = 1.6;
uniform vec3 veil = vec3(0.15, 0.12, 0.7);
uniform float billow = 0.35;
// How much softer it is away from the middle of the frame, where a miniature's sheet blurs what is under it.
uniform float soft_far = 0.7;
uniform vec4 fog = vec4(0.0, 0.0, 0.0, 0.0);

instance uniform int cloud = 0;
instance uniform vec3 half_size = vec3(0.5);
instance uniform float fade = 1.0;
instance uniform float base_y = 0.0;
instance uniform float top_y = 1.0;
instance uniform float own = 0.0;
// How much of the light over a band comes from straight over its ground (the suns its loops go round)
uniform float overhead = 0.0;

varying vec3 wpos;
varying flat vec3 mid;
varying flat float shows;
varying flat vec3 dims;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;
	shows = fade;
	dims = night_of(clime_at(mid - (band ? normalize(MODEL_MATRIX[1].xyz) * 0.5 * half_size.y : vec3(0.0))).x);
	if (band) {
		float whole;
		vec3 off = normalize(MODEL_MATRIX[2].xyz) * strayed(own, whole);
		mid += off;
		wpos += off;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
		shows *= whole * clear_of(inverse(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - mid) / half_size);
	}
}

// The sum of the cloud's puffs' bumps at [p] (about the box's middle): each a round swell gone at its radius, so where two meet
// there is a crease - each breathing a little on the show's clock.
float field(vec3 p) {
	float f = 0.0;
	int first = cloud * PER;
	for (int i = 0; i < PER; i++) {
		vec4 q = puffs[first + i];
		if (q.w <= 0.0) {
			continue;
		}
		vec3 d = p - q.xyz;
		float r = q.w * (1.0 + 0.05 * sin(clock * 0.12 + float(i) * 1.7));
		float b = max(1.0 - dot(d, d) / (r * r), 0.0);
		f += b * b;
	}
	return f;
}

// How much of the field is there at [c] (its own place, m, as it is drawn out): whole in some parts and torn away in others, broadly,
// so its outline is never that of its puffs.
float torn(vec3 c) {
	vec3 q = c * grain / 32.0;
	float a = texture(lattice, q * 0.16 + vec3(float(cloud) * 0.31, 0.2, 0.0)).r;
	float b = texture(lattice, q * 0.42 + vec3(0.6, float(cloud) * 0.17, 0.4)).g;
	return mix(1.0, smoothstep(0.22, 0.72, a * 0.62 + b * 0.38) * 1.7, 0.75);
}

// Billowing noise at world point [w]: rounded heaps, finer ones on them, slowly turning over.
float billows(vec3 w) {
	vec3 q = w * grain / 32.0 + vec3(0.0, clock * 0.004, 0.0);
	float a = texture(lattice, q).r;
	float b = texture(lattice, q * 2.03 + vec3(0.37, 0.11, 0.71)).g;
	float c = texture(lattice, q * 4.1 + vec3(0.13, 0.59, 0.29)).b;
	return (1.0 - abs(a * 2.0 - 1.0)) * octaves.x + (1.0 - abs(b * 2.0 - 1.0)) * octaves.y + c * octaves.z;
}

void fragment() {
	if (shows <= 0.001) {
		discard;
	}
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rw = normalize(wpos - ro);
	mat3 into = inverse(mat3(MODEL_MATRIX));
	// (it is drawn out along its own ways: its billows are not)
	vec3 drawn = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	drawn /= drawn.x;
	vec3 rd = into * rw;
	vec3 o = into * (ro - mid);
	// where its noise is read and its height told from: the world, or its own foot
	vec3 from = vec3(own * 9.0, half_size.y * drawn.y, own * 5.0);
	float low = band ? 0.0 : base_y;
	// how far the wind has streamed through it (m), by fits and starts of its own, and how far its top leans before its foot
	vec2 streams = vec2(0.35, 1.0) * (clock * 0.006 + 0.04 * sin(clock * 0.11 + own * 40.0));
	vec2 leans = vec2(0.6, 1.0) * (0.05 * sin(clock * 0.09 + own * 71.0) + 0.02 * sin(clock * 0.23 + own * 23.0));
	float high = band ? half_size.y * 2.0 * drawn.y : top_y;
	vec3 inv = 1.0 / rd;
	vec3 ta = (-half_size - o) * inv;
	vec3 tb = (half_size - o) * inv;
	vec3 tmin = min(ta, tb);
	vec3 tmax = max(ta, tb);
	float t0 = max(max(max(tmin.x, tmin.y), tmin.z), 0.0);
	float t1 = min(min(tmax.x, tmax.y), tmax.z);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	t1 = min(t1, length(view.xyz / view.w));
	if (!(t1 > t0)) {
		discard;
	}
	float through = t1 - t0;
	{
		// (only from its first puff on the line to its last: most of its box is air)
		float a = t1;
		float b = t0;
		float k2 = dot(rd, rd);
		for (int i = 0; i < PER; i++) {
			vec4 q = puffs[cloud * PER + i];
			vec3 c = q.xyz - o;
			float at = dot(c, rd) / k2;
			float r = q.w * 1.05;
			float h = r * r - dot(c - rd * at, c - rd * at);
			if (h > 0.0) {
				h = sqrt(h / k2);
				a = min(a, at - h);
				b = max(b, at + h);
			}
		}
		t0 = max(t0, a);
		t1 = min(t1, b);
		if (!(t1 > t0)) {
			discard;
		}
	}
	// (over a band most are far off: no more looks than it is large on the screen)
	int looks = band ? int(clamp(90.0 * max(half_size.x, half_size.z * drawn.z) * length(MODEL_MATRIX[0].xyz) / max(t0, 0.01), 10.0, 18.0 * clamp(half_size.z * drawn.z / half_size.x, 1.0, 1.5)) * clamp(1.3 * (t1 - t0) / through, 0.35, 1.0)) : STEPS;
	float ds = (t1 - t0) / float(looks);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float t = t0 + ds * jitter;
	float blur = soft_far * smoothstep(0.12, 0.45, abs(SCREEN_UV.y - 0.5));
	float k = 60.0 * density;
	vec3 L = normalize(light_dir);
	if (band) {
		L = normalize(mix(L, normalize(MODEL_MATRIX[1].xyz), overhead));
	}
	float mu = dot(rw, L);
	vec3 Lw = band ? normalize(into * L * drawn) : L;
	L = band ? Lw / drawn : into * L;
	float g = forward;
	float hg = (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) / 12.566;
	float phase = mix(1.0 / 12.566, hg, 0.7) * 12.566;
	vec3 col = vec3(0.0);
	float T = 1.0;
	float first = -1.0;
	float lit = 1.0;
	int told = 0;
	// (over a band, looked through finely from where it begins to where it ends, so a far cloud's edge is no scatter of dots)
	float wide = ds;
	bool close = false;
	int fine = 0;
	int most = band ? looks * 3 / 2 + 12 : STEPS;
	for (int s = 0; s < most; s++) {
		if (band && t > t1) {
			break;
		}
		vec3 p = o + rd * t;
		vec3 w = band ? p * drawn + from : ro + rd * t;
		float f = field(p);
		if (band) {
			// (the wind streams through it, and leans its top over and back: what is torn out of it and its billows move on, and its shape with them)
			w.xz -= streams + leans * clamp(w.y / max(high, 0.01), 0.0, 1.0);
		}
		f *= f > 0.02 ? torn(band ? w : p * drawn + from) : 1.0;
		if (band) {
			if (!close && f > edge * 0.4 && fine == 0) {
				// (back to just past the look before, once a line: a line that grazes it would go nowhere else)
				close = true;
				t = max(t - wide * 0.85, t0);
				ds = wide * 0.3;
				continue;
			}
			if (close && ++fine > 9) {
				close = false;
				ds = wide * 0.75;
			}
		}
		if (f > 0.02) {
			float n = billows(w);
			float base = smoothstep(low - 0.01, low + 0.05, w.y);
			float d = clamp((f - edge + (n - 0.5) * billow * (1.0 - 0.5 * blur)) * sharp * (1.0 - 0.65 * blur), 0.0, 1.0)
				* base;
			if (d > 0.002) {
				if (first < 0.0) {
					first = t;
				}
				if (!band) {
					vec3 l1 = w + Lw * 0.03;
					vec3 l2 = w + Lw * 0.09;
					float toward = max(field(p + L * 0.03) + (billows(l1) - 0.5) * billow * 0.6, 0.0)
						+ max(field(p + L * 0.09) + (billows(l2) - 0.5) * billow * 0.6, 0.0);
					lit = exp(-toward * 3.0);
				} else if (told++ % 3 == 0) {
					// (one look for both, and one for three steps of it: many of them fill the frame)
					lit = exp(-max(field(p + L * 0.06) + (billows(w + Lw * 0.06) - 0.5) * billow * 0.6, 0.0) * 6.0);
				}
				float powder = 1.0 - exp(-d * 4.0);
				float h = clamp((w.y - low) / max(high - low, 0.01), 0.0, 1.0);
				vec2 guv = glow_rect.z > 0.0 && !band ? (w.xz - glow_rect.xy) / glow_rect.zw : vec2(-1.0);
				vec3 under = (guv.x >= 0.0 && guv.y >= 0.0 && guv.x <= 1.0 && guv.y <= 1.0)
					? texture(glow_map, guv).rgb : vec3(0.0);
				vec3 c = color * (dims * light_color * moonlit * lit * phase * mix(0.4, 1.0, powder) + dims * sky * skylit * mix(0.2, 1.0, h)
					+ under * underlight * (1.0 - h) * (1.0 - h) * glow);
				float a = 1.0 - exp(-d * k * ds);
				col += T * a * c;
				T *= 1.0 - a;
				if (T < (band ? 0.06 : 0.02)) {
					break;
				}
			}
		}
		t += ds;
	}
	float alpha = (1.0 - T) * shows * mix(veil.x, 1.0, smoothstep(veil.y, veil.z, max(first, t0)));
	// (no number at all is no cloud: one such pixel would glow over the whole frame)
	if (!(alpha > 0.001 && dot(col, vec3(1.0)) < 60.0)) {
		discard;
	}
	float seen = exp(-fog.a * max(first, t0));
	col = col * seen + fog.rgb * (1.0 - T) * (1.0 - seen);
	col *= alpha / max(1.0 - T, 0.0001);
	if (!(dot(col, vec3(1.0)) < 60.0)) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
