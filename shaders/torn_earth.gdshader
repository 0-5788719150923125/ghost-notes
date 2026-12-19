// What hangs under a piece of land lifted out of the ground ([TornLand]): a lip of turf, the soil under it, then stone in layers, wet and
// dark toward its broken point; the roots that trail from it. A point's color says how far down it is (red) and whether it is a
// root (green). All of it is read through the whole depth of the rock, so nothing is drawn out down its sheer sides.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"

uniform vec3 turf : source_color = vec3(0.3, 0.32, 0.17);
uniform vec3 earth : source_color = vec3(0.18, 0.13, 0.1);
uniform vec3 stone : source_color = vec3(0.36, 0.34, 0.3);
uniform vec3 root : source_color = vec3(0.23, 0.17, 0.12);
uniform float thick = 150.0;     // cm

varying vec3 wp;     // cm
varying vec3 at_w;

void vertex() {
	at_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = at_w * 100.0;
}

float deep_noise(vec3 p, uint salt) {
	float z = floor(p.y);
	float f = p.y - z;
	f = f * f * (3.0 - 2.0 * f);
	return mix(lnoise(p.xz, salt ^ lhash(uint(int(z)))), lnoise(p.xz, salt ^ lhash(uint(int(z) + 1))), f);
}

float rough_at(vec3 p, float px) {
	float s = 0.0;
	float wide = 19.0;
	float k = 0.5;
	for (int i = 0; i < 5; i++) {
		s += (deep_noise(p / wide, 211u + uint(i) * 3u) - 0.5) * k * (1.0 - smoothstep(0.3, 1.0, px / wide));
		wide *= 0.42;
		k *= 0.62;
	}
	return s;
}

void fragment() {
	float px = max(length(dFdx(wp)), length(dFdy(wp)));
	float rough = rough_at(wp, px);
	float down = COLOR.r * thick + rough * 9.0;
	// its layers: each its own thickness and shade, a little tilted and never quite level
	float y = (wp.y + wp.x * 0.07 - wp.z * 0.04 + rough * 7.0) / 6.5;
	float band = lcell(int(floor(y)), 3, 223u);
	float next = lcell(int(floor(y)) + 1, 3, 223u);
	float shade = mix(band, next, smoothstep(0.78, 1.0, fract(y)));
	vec3 c = stone * (0.5 + 0.85 * shade);
	c = mix(c, mix(stone, earth, 0.6) * (0.6 + 0.6 * shade), step(0.62, band) * 0.7);
	// the seams between them
	c *= 1.0 - 0.45 * smoothstep(0.16, 0.0, abs(fract(y) - 0.9)) * (1.0 - smoothstep(0.5, 2.0, px));
	float soil = 1.0 - smoothstep(thick * 0.1, thick * 0.2, down + (shade - 0.5) * 8.0);
	c = mix(c, earth * (0.7 + 1.1 * (rough + 0.3)), soil);
	c = mix(c, turf * 0.8, 1.0 - smoothstep(0.6, 2.6, down - rough * 5.0));
	c *= 0.72 + 1.1 * clamp(rough + 0.25, 0.0, 1.0);
	// (damp toward its lowest, where no light comes)
	c *= mix(1.0, 0.62, COLOR.r);
	c = mix(c, root * (0.75 + 0.8 * (rough + 0.3)), step(0.5, COLOR.g));
	if (px < 4.0 && COLOR.g < 0.5) {
		vec3 a = dFdx(VERTEX) * 100.0;
		vec3 b = dFdy(VERTEX) * 100.0;
		vec3 s = cross(b, NORMAL);
		vec3 t = cross(NORMAL, a);
		float det = dot(a, s);
		float stands = rough * 11.0;
		vec3 g = sign(det) * (dFdx(stands) * s + dFdy(stands) * t);
		NORMAL = normalize(max(abs(det), 1e-6) * NORMAL - clamp(g, vec3(-2.0 * abs(det)), vec3(2.0 * abs(det))));
	}
	ALBEDO = climed(clouded(c, at_w), at_w, 0.0);
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
}
