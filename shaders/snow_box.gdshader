// Snow falling in a box of its own ([VignettesDrawn]): each flake a soft dot with a place of its own in the box, falling and
// wandering, and coming in at the top again when it leaves at the bottom, thinning toward the box's sides, top and floor so the
// fall has no edges, and thinning as one comes so near the eye that it would cover more than a few hundredths of the picture's
// height, so the eye passing through the fall never has a flake across the frame. The box is the node's, `box` across (its foot's middle the node's origin). On the show's clock; `shows`
// how much of it is seen.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/whole_hash.gdshaderinc"

uniform float clock = 0.0;
uniform vec3 box = vec3(1.0);
uniform float size = 0.01;
uniform float falls = 0.05;
uniform float shows = 1.0;
uniform float share = 1.0;
uniform int salt = 0;
uniform vec3 lit : source_color = vec3(0.9, 0.93, 1.0);

varying vec2 q;
varying float a;

void vertex() {
	uint h = lhash(uint(INSTANCE_ID) * 3u + uint(salt) * 40503u + 7u);
	uint m = lhash(h);
	uint n = lhash(m);
	vec3 own = vec3(float(h & 65535u), float((h >> 16u) & 65535u), float(m & 65535u)) / 65535.0;
	float big = float((m >> 16u) & 255u) / 255.0;
	float turn = float(n & 1023u) / 162.97;
	float pace = falls * mix(0.8, 1.2, big);
	float sway = mix(0.5, 1.4, own.x);
	vec3 at = own * box + vec3(0.0, -clock * pace, 0.0);
	at.xz += vec2(sin(clock * sway + turn), cos(clock * sway * 0.83 + turn * 1.7)) * falls * 0.9;
	vec3 p = fract(at / box) * box - vec3(box.x * 0.5, 0.0, box.z * 0.5);
	// (thinning to nothing at its sides, its top and its floor)
	vec3 off = abs(p / box - vec3(0.0, 0.5, 0.0)) * 2.0;
	a = shows * smoothstep(1.0, 0.75, length(off.xz)) * smoothstep(1.0, 0.85, off.y);
	a *= step(float((n >> 10u) & 1023u) / 1023.0, share);
	vec3 w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float r = size * mix(0.6, 1.4, big) * 0.5 * length(MODEL_MATRIX[0].xyz);
	float far = distance(w, CAMERA_POSITION_WORLD);
	float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float seen = max(r, px * 0.8);
	a *= clamp(r / seen * 1.6, 0.0, 1.0);
	a *= 1.0 - smoothstep(0.015, 0.04, seen / max(px * VIEWPORT_SIZE.y, 1e-6));
	q = UV * 2.0 - 1.0;
	w += (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * seen * step(0.004, a);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float o = (1.0 - smoothstep(0.25, 1.0, length(q))) * a * 0.95;
	if (o < 0.004) {
		discard;
	}
	ALBEDO = lit;
	ALPHA = o;
}
