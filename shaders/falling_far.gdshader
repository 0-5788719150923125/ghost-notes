// Curtains of rain or snow far off ([Falling]): one quad that is the whole frame, each pixel's line of sight crossing one ring of
// curtain after another, each farther and thicker, as far as what is solid before it. Where a curtain hangs is a slow field over the
// ground; within one, streaks come down. On the show's clock, never TIME. Lengths true meters (`per` to a meter of the model).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;

const int RINGS = 7;

uniform sampler3D lattice : filter_linear, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float clock = 0.0;
uniform float per = 100.0;
uniform float reach = 2500.0;
uniform float patch_wide = 500.0;
uniform float patches = 0.4;
uniform float falls = 8.0;
uniform float grain = 1.0;
uniform bool snow = false;
uniform float salt = 0.0;
uniform float shows = 0.5;
uniform mat3 frame = mat3(1.0);
uniform vec3 eye = vec3(0.0);
uniform vec2 carried = vec2(0.0);
uniform vec2 lean = vec2(0.0);
uniform vec3 lit = vec3(0.6);

varying vec3 looks;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
	vec4 far = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	looks = mat3(INV_VIEW_MATRIX) * (far.xyz / far.w);
}

float smooth_at(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	return texture(lattice, (i + f * f * (3.0 - 2.0 * f) + 0.5) / vec3(textureSize(lattice, 0))).r;
}

void fragment() {
	vec3 rd = normalize(transpose(frame) * looks);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 1e-9), 1.0);
	float behind = depth < 1e-6 ? 1e9 : length(view.xyz / view.w) * per;
	float flat_way = max(length(rd.xz), 0.12);
	float T = 1.0;
	float near = 120.0;
	float ring = pow(reach / near, 1.0 / float(RINGS - 1));
	for (int i = 0; i < RINGS; i++) {
		float r = near * pow(ring, float(i));
		float t = r / flat_way;
		float there = smoothstep(r * 0.75, r * 1.05, behind * flat_way);
		if (there <= 0.0) {
			break;
		}
		vec3 p = (eye * per) + rd * t;
		// (leaning down the wind as it comes)
		p.xz -= carried * per + lean * p.y;
		float hangs = smooth_at(vec3(p.x / patch_wide, p.z / patch_wide, salt)) * 0.65
			+ smooth_at(vec3(p.x / patch_wide * 2.7, p.z / patch_wide * 2.7, salt + 5.0)) * 0.35;
		hangs = smoothstep(patches * 0.8 - 0.12, patches * 0.8 + 0.2, hangs);
		// streaks within it: long and fine, each ring's as wide to the eye as the last's
		float fine = r * 0.004 / grain;
		float along = atan(rd.x, rd.z) * r;
		float y = p.y + clock * falls * (1.0 + 0.4 * smooth_at(vec3(along / (fine * 9.0), float(i), salt)));
		float s = smooth_at(vec3(along / fine, y / (fine * (snow ? 2.5 : 22.0)), float(i) * 3.0 + salt));
		s = s * 0.65 + 0.35 * smooth_at(vec3(along / (fine * 5.0), y / (fine * (snow ? 9.0 : 60.0)), float(i) * 3.0 + salt + 9.0));
		float a = shows * hangs * there * mix(0.35, 1.0, smoothstep(0.3, 0.75, s)) * mix(0.1, 0.42, float(i) / float(RINGS - 1));
		// (nothing hangs in an eye's own sky: it thins up toward straight overhead)
		a *= 1.0 - smoothstep(0.55, 0.98, abs(rd.y)) * 0.8;
		T *= 1.0 - clamp(a, 0.0, 0.95);
	}
	float alpha = 1.0 - T;
	if (alpha < 0.003) {
		discard;
	}
	ALBEDO = lit;
	ALPHA = alpha;
}
