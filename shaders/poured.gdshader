// Ground made of loose things, from as far off as one is no more told from the next ([Poured]): squares of them as they settled,
// looked down on (`tones`, `faces`: the way each faces, and in the alpha how high it lies), each square of the ground wearing one
// of them turned its own way, as the things themselves are laid near by. Past where even that is a blur, single ones still catch
// a light now and then: each patch as wide as a few points of the frame has a facing of its own.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/sky_reaches.gdshaderinc"

uniform sampler2D tones : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D faces : filter_linear_mipmap_anisotropic, repeat_disable;
uniform int many = 1;
uniform float side = 1.0;
uniform float own = 352.0;
uniform float metal : hint_range(0.0, 1.0) = 0.75;
uniform float rough : hint_range(0.0, 1.0) = 0.34;
// how much of its light comes back in single glints
uniform float glints = 1.0;
// a piece's own length (m)
uniform float piece = 0.05;

varying vec3 wp;
varying vec3 wn;
varying flat int never;
varying vec3 facet;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// The facing of the glint at `p`, patches `wide` across
vec3 glint_at(vec2 p, float wide) {
	vec2 c = floor(p / wide);
	float a = lcell(int(c.x), int(c.y), 71u) * 6.2832;
	float t = sqrt(lcell(int(c.x), int(c.y), 913u)) * 0.95;
	vec2 in_cell = fract(p / wide) - 0.5;
	float there = 1.0 - smoothstep(0.2, 0.5, length(in_cell));
	return vec3(cos(a) * t, 1.0, sin(a) * t) * there;
}

void fragment() {
	vec2 at = wp.xz / side;
	ivec2 c = ivec2(floor(at));
	uint h = lhash(lhash(uint(c.x)) ^ uint(c.y));
	float which = float(h % uint(many));
	float turn = float((h >> 9u) & 3u) * PI * 0.5;
	float co = round(cos(turn));
	float si = round(sin(turn));
	mat2 back = mat2(vec2(co, si), vec2(-si, co));
	vec2 in_sq = back * (fract(at) - 0.5) + 0.5;
	vec2 dx = back * dFdx(at);
	vec2 dy = back * dFdy(at);
	float inset = 1.0 / own;
	vec2 uv = clamp(in_sq, inset, 1.0 - inset);
	uv.y = (uv.y + which) / float(many);
	vec2 sc = vec2(1.0, 1.0 / float(many));
	vec4 tone = textureGrad(tones, uv, dx * sc, dy * sc);
	vec4 way = textureGrad(faces, uv, dx * sc, dy * sc);
	vec3 n = way.xyz * 2.0 - 1.0;
	// (turned as the square is, and tipped as the ground is)
	n.xz = vec2(co * n.x + si * n.z, -si * n.x + co * n.z);
	float plain = clamp(1.0 - length(n), 0.0, 1.0);
	n = normalize(n + vec3(0.0, 1e-4, 0.0));
	vec3 up = normalize(wn);
	vec3 axis = cross(vec3(0.0, 1.0, 0.0), up);
	float s2 = length(axis);
	if (s2 > 1e-5) {
		axis /= s2;
		float cs = up.y;
		n = n * cs + cross(axis, n) * s2 + axis * dot(axis, n) * (1.0 - cs);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float hollow = smoothstep(0.1, 0.62, way.a);
	ALBEDO = tone.rgb * mix(0.35, 1.0, hollow) * sky_reaches(wp.y);
	METALLIC = metal;
	// (what is a blur of facings shines as widely as they face)
	ROUGHNESS = clamp(rough + plain * 0.55, 0.05, 0.95);
	SPECULAR = 0.5;
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	float level = exp2(ceil(log2(max(px * 2.2 / piece, 1.0)))) * piece;
	facet = (VIEW_MATRIX * vec4(glint_at(wp.xz, level), 0.0)).xyz * smoothstep(0.12, 0.6, px / piece * 2.0);
}

void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 hv = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, hv), 0.0);
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float ggx = a2 / (PI * d * d);
	float k = a * 0.5;
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	float vis = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 f = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, hv), 0.0), 5.0);
	vec3 came = LIGHT_COLOR * ATTENUATION;
	DIFFUSE_LIGHT += came * nl / PI * (1.0 - METALLIC);
	SPECULAR_LIGHT += came * nl * ggx * vis * f * SPECULAR_AMOUNT;
	float g = length(facet);
	if (g > 0.01) {
		float on = pow(max(dot(facet / g, hv), 0.0), 900.0) * min(g, 1.0);
		SPECULAR_LIGHT += came * on * glints * 26.0 * f0 * step(0.0, dot(NORMAL, LIGHT));
	}
}
