// Billowing clouds ([CumulusPart], [Cumulus]): each cloud drawn on the inside faces of the box that holds it, its pixel's line
// of sight followed through the box as far as what is solid behind it (the depth texture), through a field that is the sum of
// its puffs' bumps. Where the field passes a threshold, roughened by billowing noise, it is cloud: a flat base, rounded heaps.
// Each step is lit by the moon (`light`) as much as the cloud between it and the moon lets through (two looks toward it),
// scattered forward round the moon and dark at the edges facing it (powder), by the sky from above, and from beneath by what
// glows in the city under it (`glow_map`, seen from above). Near the eye it thins to a veil, so an eye among the clouds is never
// in a wall. The world's fog lies between it and the eye. Drawn after the fog
// layers, a miniature's sheet among them, on the show's clock (`clock`), never TIME.
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_premul_alpha, fog_disabled, shadows_disabled;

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

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

// Billowing noise at world point [w]: rounded heaps, finer ones on them, slowly turning over.
float billows(vec3 w) {
	vec3 q = w * grain / 32.0 + vec3(0.0, clock * 0.004, 0.0);
	float a = texture(lattice, q).r;
	float b = texture(lattice, q * 2.03 + vec3(0.37, 0.11, 0.71)).g;
	float c = texture(lattice, q * 4.1 + vec3(0.13, 0.59, 0.29)).b;
	return (1.0 - abs(a * 2.0 - 1.0)) * octaves.x + (1.0 - abs(b * 2.0 - 1.0)) * octaves.y + c * octaves.z;
}

void fragment() {
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rd = normalize(wpos - ro);
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 o = ro - mid;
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
	if (t1 <= t0) {
		discard;
	}
	float ds = (t1 - t0) / float(STEPS);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float t = t0 + ds * jitter;
	float blur = soft_far * smoothstep(0.12, 0.45, abs(SCREEN_UV.y - 0.5));
	float k = 60.0 * density;
	vec3 L = normalize(light_dir);
	float mu = dot(rd, L);
	float g = forward;
	float hg = (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) / 12.566;
	float phase = mix(1.0 / 12.566, hg, 0.7) * 12.566;
	vec3 col = vec3(0.0);
	float T = 1.0;
	float first = -1.0;
	for (int s = 0; s < STEPS; s++) {
		vec3 p = o + rd * t;
		vec3 w = ro + rd * t;
		float f = field(p);
		if (f > 0.02) {
			float n = billows(w);
			float base = smoothstep(base_y - 0.01, base_y + 0.05, w.y);
			float d = clamp((f - edge + (n - 0.5) * billow * (1.0 - 0.5 * blur)) * sharp * (1.0 - 0.65 * blur), 0.0, 1.0)
				* base;
			if (d > 0.002) {
				if (first < 0.0) {
					first = t;
				}
				vec3 l1 = w + L * 0.03;
				vec3 l2 = w + L * 0.09;
				float toward = max(field(p + L * 0.03) + (billows(l1) - 0.5) * billow * 0.6, 0.0)
					+ max(field(p + L * 0.09) + (billows(l2) - 0.5) * billow * 0.6, 0.0);
				float lit = exp(-toward * 3.0);
				float powder = 1.0 - exp(-d * 4.0);
				float h = clamp((w.y - base_y) / max(top_y - base_y, 0.01), 0.0, 1.0);
				vec2 guv = glow_rect.z > 0.0 ? (w.xz - glow_rect.xy) / glow_rect.zw : vec2(-1.0);
				vec3 under = (guv.x >= 0.0 && guv.y >= 0.0 && guv.x <= 1.0 && guv.y <= 1.0)
					? texture(glow_map, guv).rgb : vec3(0.0);
				vec3 c = color * (light_color * moonlit * lit * phase * mix(0.4, 1.0, powder) + sky * skylit * mix(0.2, 1.0, h)
					+ under * underlight * (1.0 - h) * (1.0 - h) * glow);
				float a = 1.0 - exp(-d * k * ds);
				col += T * a * c;
				T *= 1.0 - a;
				if (T < 0.02) {
					break;
				}
			}
		}
		t += ds;
	}
	float alpha = (1.0 - T) * fade * mix(veil.x, 1.0, smoothstep(veil.y, veil.z, max(first, t0)));
	if (alpha <= 0.001) {
		discard;
	}
	float seen = exp(-fog.a * max(first, t0));
	col = col * seen + fog.rgb * (1.0 - T) * (1.0 - seen);
	ALBEDO = col * alpha / max(1.0 - T, 0.0001);
	ALPHA = alpha;
}
