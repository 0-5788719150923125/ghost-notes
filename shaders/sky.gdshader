// The sky behind a world ([SkyPart]): a quad that is always the whole frame at the farthest depth, colored by which way each pixel
// looks - from overhead to the horizon, the sun or the moon with its glow, stars, and clouds on a sheet high over the land, drawn
// larger overhead and closing up toward the horizon as clouds do. Its noise is in whole numbers (whole_hash), so a render and the
// live show draw one sky.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

#include "res://shaders/whole_hash.gdshaderinc"

uniform vec3 top : source_color = vec3(0.18, 0.43, 0.72);
uniform vec3 horizon : source_color = vec3(0.79, 0.86, 0.92);
uniform vec3 sun : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 glow : source_color = vec3(1.0, 0.89, 0.69);
uniform vec3 cloud : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.6, 0.69);
uniform vec3 to_sun = vec3(0.0, 0.5, 0.5);
uniform float light = 1.6;
uniform float sun_size = 1.2;
uniform float glow_reach = 0.4;
uniform float haze = 0.35;
uniform float clouds = 0.35;
uniform float cloud_size = 1.0;
uniform float cloud_soft = 0.5;
uniform float cloud_drift = 0.15;
uniform float stars = 0.0;
uniform float clock = 0.0;
uniform int salt = 1;

varying vec3 looks;

void vertex() {
	// (all but the farthest depth there is, the engine's depth running backward. It writes it: what writes none is drawn with what
	// is see-through, after the lens's soft sheet has read the frame, and never shows)
	POSITION = vec4(VERTEX.xy, 1e-7, 1.0);
	vec4 far = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 1.0, 1.0);
	looks = mat3(INV_VIEW_MATRIX) * (far.xyz / far.w);
}

float heaps(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		s += a * lnoise(p, uint(salt) + uint(k) * 1013u);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(5.3, 1.7);
		a *= 0.5;
	}
	return s / 0.97;
}

// How much cloud there is at a place on the sheet.
float cover(vec2 p) {
	float n = heaps(p);
	float edge = mix(0.04, 0.34, cloud_soft);
	float from = mix(0.82, 0.22, clouds);
	return smoothstep(from, from + edge, n);
}

void fragment() {
	vec3 d = normalize(looks);
	float up = max(d.y, 0.0);
	// a low band of the horizon's color, then the sky deepening overhead
	float climb = 1.0 - exp(-up * mix(9.0, 2.2, haze));
	vec3 c = mix(horizon, top, climb);
	vec3 s = normalize(to_sun);
	float near = max(dot(d, s), 0.0);
	// the glow round the sun, and along the horizon under it
	float level = max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(1e-5)), normalize(vec3(s.x, 0.0, s.z) + vec3(1e-5))), 0.0);
	float halo = pow(near, mix(90.0, 5.0, glow_reach)) * 0.75;
	float band = pow(level, 3.0) * exp(-up * 7.0) * glow_reach * (1.0 - smoothstep(0.25, 0.9, s.y));
	c = mix(c, glow * max(light * 0.7, 0.35), clamp(halo + band * 0.8, 0.0, 0.92) * smoothstep(-0.06, 0.02, d.y));
	// stars, each in a cell of its own on the faces of a cube round the eye
	if (stars > 0.0 && d.y > 0.0) {
		vec3 a = abs(d);
		vec3 q = a.x > a.y && a.x > a.z ? vec3(d.yz / a.x, 1.0 + step(0.0, d.x))
			: (a.y > a.z ? vec3(d.xz / a.y, 3.0) : vec3(d.xy / a.z, 4.0 + step(0.0, d.z)));
		vec2 at = q.xy * 70.0;
		vec2 cell = floor(at);
		uint own = uint(salt) ^ (uint(q.z) * 7919u);
		float h = lcell(int(cell.x), int(cell.y), own);
		vec2 off = vec2(lcell(int(cell.x), int(cell.y), own ^ 11u), lcell(int(cell.x), int(cell.y), own ^ 23u)) * 0.6 + 0.2;
		float one = step(1.0 - stars * 0.5, h);
		float size = mix(0.05, 0.13, fract(h * 91.7));
		c += vec3(0.9, 0.94, 1.0) * one * smoothstep(size, size * 0.3, length(fract(at) - off)) * mix(0.25, 1.4, fract(h * 37.3))
			* smoothstep(0.02, 0.25, d.y);
	}
	// the disc
	if (sun_size > 0.0) {
		float r = radians(sun_size) * 0.5;
		float away = acos(clamp(dot(d, s), -1.0, 1.0));
		c = mix(c, sun * mix(1.2, 3.0, clamp(light, 0.0, 1.0)), smoothstep(r, r * 0.88, away) * smoothstep(-0.01, 0.01, d.y));
	}
	// the clouds: a sheet over the land, its far edge lost in the haze
	if (clouds > 0.0 && d.y > 0.005) {
		vec2 at = d.xz / (d.y + 0.09) * 1.25 / cloud_size + vec2(clock * 0.004 * cloud_drift, clock * 0.0015 * cloud_drift);
		float much = cover(at);
		// lit from the sun's side: less cloud toward it is more light on it
		float shade = cover(at + normalize(s.xz + vec2(1e-5)) * 0.14);
		vec3 lit = mix(cloud, cloud_shade, clamp(much * 0.35 + shade * 0.6, 0.0, 1.0));
		lit = lit * mix(vec3(1.0), sun, 0.55) * clamp(0.16 + light * 0.62, 0.0, 1.35) + glow * pow(near, 14.0) * 0.35 * light;
		c = mix(c, lit, much * smoothstep(0.02, 0.22, d.y) * mix(0.95, 0.7, cloud_soft));
	}
	ALBEDO = c;
}
