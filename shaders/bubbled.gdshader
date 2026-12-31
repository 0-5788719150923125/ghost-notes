// Bubbles let go of now and then by things that stand ([Bubbled]): each copy a bubble of one string, at the place it leaves from.
// Its string's own numbers (custom x and z) say how long its rounds are and where it is in one, by the show's clock, and with the
// round's own whether it lets go in it at all, when, and how; its place in the string (y) how long after the first it does. It rises, wobbling out from under the others, and is gone at its height. One smaller than a pixel is a pixel, as
// much fainter.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D show_state : filter_nearest, repeat_disable;
#include "res://shaders/whole_hash.gdshaderinc"

uniform float size = 0.04;
uniform float rise = 9.0;
uniform float speed = 0.4;
uniform float every = 14.0;
uniform float leaves = 2.2;
uniform float takes = 14.0;         // how long the slowest string is seen (s)
uniform vec3 lit : source_color = vec3(0.7);

varying vec2 q;
varying float a;

float part(uint h, uint k) {
	return float((h >> k) & 1023u) / 1023.0;
}

void vertex() {
	float own = INSTANCE_CUSTOM.x;
	float k = INSTANCE_CUSTOM.y;
	uint o = lhash(uint(own * 2048.0 + 0.5) + 4099u * uint(INSTANCE_CUSTOM.z * 2048.0 + 0.5));
	float round_long = every * exp2(mix(-0.678, 1.2, part(o, 0u)));
	float t = texelFetch(show_state, ivec2(0, 0), 0).x / round_long + part(o, 10u) + float(o >> 22u);
	uint h = lhash(o ^ uint(floor(t)));
	uint g = lhash(h ^ 71u);
	uint m = lhash(h ^ uint(k * 4096.0));
	float big = part(m, 0u);
	// (a string is one or two or many, all in a rush or slower and slower, and as often as not there is none)
	float there = step(part(g, 0u), 0.5) * step(k, mix(0.06, 1.0, part(h, 0u) * part(h, 0u)));
	float since = fract(t) * round_long - part(h, 10u) * max(round_long - takes, 0.0)
		- leaves * pow(k, mix(0.6, 2.6, part(g, 10u))) * mix(0.35, 2.4, part(h, 20u) * part(h, 20u));
	float pace = speed * mix(0.75, 1.25, sqrt(big));
	float up = since * pace;
	float gone = up / rise;
	float wide = size * mix(0.35, 1.0, big) * mix(0.8, 1.25, clamp(gone, 0.0, 1.0)) * smoothstep(0.0, 0.12, since);
	float turn = part(m, 10u) * 6.2832;
	float out_by = size * 1.2 + 0.05 * sqrt(max(up, 0.0) * rise);
	vec3 w = MODEL_MATRIX[3].xyz + vec3(0.0, up, 0.0);
	w.xz += vec2(cos(turn), sin(turn)) * out_by * part(m, 20u) + vec2(sin(since * 2.3 + turn), cos(since * 1.9 + turn)) * size * 0.8;
	float far = length(w - CAMERA_POSITION_WORLD);
	float px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = wide * 0.5;
	float seen = max(r, px * 0.8);
	a = there * step(0.0, since) * step(gone, 1.0) * (1.0 - smoothstep(0.9, 1.0, gone)) * clamp(r / seen * 1.8, 0.0, 1.0);
	// (one at the lens is no blot over the picture)
	a *= smoothstep(size * 4.0, size * 12.0, far);
	q = UV * 2.0 - 1.0;
	w += (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * seen * step(0.004, a);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float l = length(q);
	float o = smoothstep(0.5, 0.85, l) * (1.0 - smoothstep(0.85, 1.0, l)) + 0.12 * (1.0 - smoothstep(0.8, 0.9, l))
		+ 0.7 * (1.0 - smoothstep(0.0, 0.25, length(q - vec2(-0.3, 0.35))));
	o *= a;
	if (o < 0.004) {
		discard;
	}
	ALBEDO = lit;
	ALPHA = o;
}
