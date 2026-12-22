// What the sun does in the air over a place ([SunAir]): one quad that is the whole frame, its light added to the picture.
// RAYS: each pixel's line of sight is followed through the haze, lit where the sun comes through a gap in the clouds. The gaps are
// a pattern across the sun's light, so every shaft runs the sun's way and they open from it as they would; what stands before the
// sun cuts shafts of its own. A RAINBOW is a circle round the point opposite the sun, 42 degrees out, where asked for a second 51 degrees out
// with its colors the other way about, seen before whatever is farther off than its rain: with the sun higher than that there is none
// over the land. On the show's clock, never TIME.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;

const int STEPS = 40;
const int LOOKS = 18;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler3D lattice : filter_linear, repeat_enable;
uniform float lattice_size = 32.0;
uniform float clock = 0.0;
uniform float km = 0.1;                 // kilometers of the place to a meter of its model
uniform vec2 gone = vec2(0.0);          // how far the wind has carried the clouds (km)
uniform vec3 to_sun = vec3(0.0, 0.5, 0.5);
uniform vec3 sun : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(1.0);
uniform float light = 1.0;

uniform float rays = 0.0;               // how bright they are; 0 none
uniform float wide = 0.4;               // how far apart the gaps are (km)
uniform float gaps = 0.4;               // how much of the sun comes through
uniform float solids = 0.6;             // how much what stands before the sun cuts them
uniform float around = 0.0;             // how much they show looking any other way than toward the sun
uniform float haze_tall = 1.2;          // how high the haze they show in reaches (km)
uniform float reach = 14.0;             // how far off they are followed (km)

uniform float bow = 0.0;                // how bright the rainbow is; 0 none
uniform float second = 0.0;             // ...and its second, beside it
uniform float bow_wide = 1.0;           // its bands, times life's
uniform float patchy = 0.4;             // how much of it is missing here and there
uniform float rain = 2.0;               // how far off its rain is (km)

varying vec3 looks;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
	vec4 far = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	looks = mat3(INV_VIEW_MATRIX) * (far.xyz / far.w);
}

float soft_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return texture(lattice, (i + f + 0.5) / lattice_size).r;
}

// How much of the sun comes through at a place across its light, `a` (in gaps' widths)
float through_at(vec2 a) {
	float n = 0.62 * soft_noise(vec3(a, clock * 0.012)) + 0.38 * soft_noise(vec3(a * 2.7 + 11.3, clock * 0.02 + 5.0));
	float need = mix(0.8, 0.3, gaps);
	return smoothstep(need - 0.07, need + 0.1, n);
}

// The colors across a bow, red at 0 to violet at 1, nothing past either
vec3 band_of(float w) {
	vec3 at = (vec3(w) - vec3(0.2, 0.47, 0.74)) / vec3(0.17, 0.16, 0.16);
	vec3 c = exp(-at * at);
	c.r += 0.28 * exp(-pow((w - 0.95) / 0.12, 2.0));
	return c;
}

void fragment() {
	vec3 rd = normalize(looks);
	vec3 s = normalize(to_sun);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 1e-9), 1.0);
	float behind = depth < 1e-6 ? 1e6 : length(view.xyz / view.w) * km;
	float mu = dot(rd, s);
	vec3 col = vec3(0.0);

	if (rays > 0.0 && (mu > -0.3 || around > 0.0)) {
		vec3 right = normalize(cross(abs(s.y) < 0.98 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), s));
		vec3 up = cross(s, right);
		vec3 ro = CAMERA_POSITION_WORLD * km;
		vec3 from = ro - vec3(gone.x, 0.0, gone.y);
		vec2 a0 = vec2(dot(from, right), dot(from, up)) / wide;
		vec2 a1 = vec2(dot(rd, right), dot(rd, up)) / wide;
		float far = min(behind, reach);
		// (seen across, shafts are near and thin: followed only as far as a step is shorter than one is wide)
		float span = around > 0.0 ? min(far, float(STEPS) * wide * 0.5) : reach;
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float sum = 0.0;
		// (its steps lengthen with how far off they are)
		for (int i = 0; i < STEPS; i++) {
			float u0 = float(i) / float(STEPS);
			float u1 = float(i + 1) / float(STEPS);
			float t0 = span * u0 * u0;
			float t1 = min(span * u1 * u1, far);
			if (t0 >= far) {
				break;
			}
			float t = mix(t0, t1, jitter);
			float y = ro.y + rd.y * t;
			sum += (t1 - t0) * exp(-max(y, 0.0) / haze_tall) * exp(-t / (reach * 0.6)) * through_at(a0 + a1 * t);
		}
		float seen = 1.0;
		vec4 sun_at = PROJECTION_MATRIX * VIEW_MATRIX * vec4(s, 0.0);
		if (solids > 0.0 && sun_at.w > 0.0) {
			vec2 to = sun_at.xy / sun_at.w * 0.5 + 0.5 - SCREEN_UV;
			to *= min(1.0, 0.5 / max(length(to), 0.0001));
			float open = 0.0;
			for (int i = 0; i < LOOKS; i++) {
				vec2 uv = SCREEN_UV + to * (float(i) + jitter) / float(LOOKS);
				bool out_of_it = any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)));
				open += out_of_it || textureLod(depth_tex, uv, 0.0).r < 1e-6 ? 1.0 : 0.0;
			}
			seen = mix(1.0, open / float(LOOKS), solids * smoothstep(0.2, 0.8, mu));
		}
		// (the haze throws most of the light on the way it was going)
		float ahead = 0.06 * smoothstep(-0.3, 0.3, mu) + 0.94 * pow(max(mu, 0.0), 4.0);
		ahead = mix(ahead, 1.0, around);
		col += mix(sun, glow, 0.35) * light * rays * seen * ahead * (1.0 - exp(-sum * 0.55));
	}

	if (bow > 0.0) {
		float off = degrees(acos(clamp(-mu, -1.0, 1.0)));
		float here = smoothstep(rain * 0.8, rain * 1.2, behind);
		if (here > 0.0 && off < 62.0) {
			float one = 2.0 * bow_wide;
			float two = 3.4 * bow_wide;
			vec3 c = band_of((42.4 - off) / one + 0.1);
			c += second * 0.45 * band_of((off - 50.4) / two + 0.1);
			// the sky within the first is brighter than between the two
			c += vec3(0.10) * (1.0 - smoothstep(41.0 - one, 42.0, off)) * smoothstep(8.0, 40.0, off);
			vec3 side = normalize(rd + s * -mu + vec3(0.0001));
			float there = soft_noise(side * 2.2 + vec3(0.0, clock * 0.03, 7.0));
			here *= mix(1.0, smoothstep(0.25, 0.62, there), patchy);
			col += c * here * bow * mix(vec3(1.0), sun, 0.45) * (0.35 + 0.65 * min(light, 1.5)) * 0.42;
		}
	}
	ALBEDO = col;
}
