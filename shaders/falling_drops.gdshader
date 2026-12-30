// Rain or snow about the eye ([Falling]): each drop has a place of its own in a box that goes on forever by repeating, the eye in the
// middle of the one it is in, so what falls passes the eye as the world does. A drop of rain is drawn out along the way it goes; a
// flake is a soft dot that wanders. `frame` is how the place lies under the eye (its y up), `eye` where the eye is in it and `carried`
// how far the wind has taken the air there. One smaller than a pixel is a pixel, as much fainter. On the show's clock.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/whole_hash.gdshaderinc"

uniform float clock = 0.0;
uniform float wide = 0.16;
uniform float inner = 0.0;
uniform float size = 0.0001;
uniform float long = 0.003;
uniform float falls = 0.08;
uniform bool snow = false;
// each a bubble: a ring, brighter at its rim and a point of light near its top
uniform bool ring = false;
uniform float strays = 0.5;
uniform int salt = 0;
uniform float share = 1.0;
uniform float shows = 1.0;
uniform mat3 frame = mat3(1.0);
uniform vec3 eye = vec3(0.0);
uniform vec2 carried = vec2(0.0);
uniform vec2 wind = vec2(0.0);
uniform vec3 lit = vec3(0.6);

varying vec2 q;
varying float a;

void vertex() {
	uint h = lhash(uint(INSTANCE_ID) * 3u + uint(salt) * 40503u + 11u);
	uint m = lhash(h);
	uint n = lhash(m);
	vec3 own = vec3(float(h & 65535u), float((h >> 16u) & 65535u), float(m & 65535u)) / 65535.0;
	float big = float((m >> 16u) & 255u) / 255.0;
	float turn = float(n & 1023u) / 162.97;
	float pace = falls * mix(0.8, 1.2, big);
	vec3 at = own * wide + vec3(carried.x, -clock * pace, carried.y);
	if (snow) {
		float sway = mix(0.5, 1.4, own.x);
		at.xz += vec2(sin(clock * sway + turn), cos(clock * sway * 0.83 + turn * 1.7)) * falls * 0.7 * strays;
	} else {
		at.xz += vec2(sin(turn * 3.0), cos(turn * 5.0)) * clock * wind.x * 0.1 * strays;
	}
	vec3 p = (fract((at - eye) / wide + 0.5) - 0.5) * wide;
	vec3 w = CAMERA_POSITION_WORLD + frame * p;
	float off = length(p) / wide;
	a = shows * smoothstep(0.5, 0.36, off) * smoothstep(inner * 0.35, inner * 0.8 + 0.02, off);
	// (as the share changes one comes and goes slowly)
	a *= clamp((share * 1.05 - float((n >> 10u) & 1023u) / 1023.0) * 20.0, 0.0, 1.0);
	float far = length(p);
	float px = far * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float r = size * mix(0.6, 1.4, big) * 0.5;
	float seen = max(r, px * (snow ? 0.8 : 0.55));
	a *= clamp(r / seen * (snow ? 1.6 : 2.2), 0.0, 1.0);
	q = UV * 2.0 - 1.0;
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	if (!snow) {
		up = normalize(frame * vec3(wind.x, -pace, wind.y));
		vec3 cut = cross(up, w - CAMERA_POSITION_WORLD);
		side = length(cut) > 1e-9 ? normalize(cut) : side;
	}
	w += (side * q.x * seen + up * q.y * (snow ? seen : max(long * 0.5, seen))) * step(0.004, a);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float d = snow ? 1.0 - smoothstep(0.25, 1.0, length(q)) : (1.0 - q.x * q.x) * (1.0 - q.y * q.y);
	if (ring) {
		float l = length(q);
		d = smoothstep(0.55, 0.85, l) * (1.0 - smoothstep(0.85, 1.0, l)) + 0.6 * (1.0 - smoothstep(0.0, 0.25, length(q - vec2(-0.3, 0.35))));
	}
	float o = d * a * (snow ? 0.95 : 0.7);
	if (o < 0.004) {
		discard;
	}
	ALBEDO = lit;
	ALPHA = o;
}
