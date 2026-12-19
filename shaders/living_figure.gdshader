// The skin and clothes of an acting figure ([LivingFigures]): the color its points carry, a copy's tint over what takes one, and the fine
// lie of hair worked where it was as the figure stood, so it goes with the skin as it bends.
shader_type spatial;
render_mode cull_disabled;

instance uniform vec4 tint : source_color = vec4(1.0);
uniform float hair = 0.0;
uniform float gloss = 0.0;
uniform float tinted = 0.0;
uniform float glow = 0.0;
varying vec3 rest;

float h31(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) & 0xffffffu) / 16777215.0;
}

float soft(vec3 p) {
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 e = vec2(0.0, 1.0);
	return mix(mix(mix(h31(p), h31(p + e.yxx), f.x), mix(h31(p + e.xyx), h31(p + e.yyx), f.x), f.y),
		mix(mix(h31(p + e.xxy), h31(p + e.yxy), f.x), mix(h31(p + e.xyy), h31(p + e.yyy), f.x), f.y), f.z);
}

void vertex() {
	rest = CUSTOM0.xyz * 100.0;
}

void fragment() {
	vec3 c = COLOR.rgb * mix(vec3(1.0), pow(tint.rgb, vec3(1.0)), tinted);
	float broad = soft(rest * 0.16 + 40.0);
	float strands = soft(vec3(rest.x * 2.6, rest.y * 2.6, rest.z * 0.5) + 90.0);
	c *= mix(1.0, 0.8 + 0.28 * broad + 0.22 * (strands - 0.5), max(hair, 0.25));
	ALBEDO = c * 0.74;
	EMISSION = c * glow * 8.0;
	ROUGHNESS = mix(0.92, 0.18, gloss);
	SPECULAR = mix(0.2, 0.5, gloss);
	RIM = hair * 0.14;
	RIM_TINT = 0.7;
}
