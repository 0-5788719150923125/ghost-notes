shader_type canvas_item;
// A held drawing's hair and cloth in the wind (src/stage/cel_puppet.gd): each pixel is sampled from upwind of itself by its
// sway mask (cels/<pose>.sway.png, rig.py `sway_mask`: 0 on the body, the head and what it carries, 1 well off it) times a small
// wave travelling down and along it. The quad is grown past the drawing by the reach, so a tip can pass the drawing's edge; a
// sample outside the drawing is clear. The mask is 0 where the drawing is clear, so a pixel also takes the mask of where the
// strongest push would sample it from. With no wind, or reach 0, it is exactly the drawing. Show time is handed in: never TIME.

uniform sampler2D sway : filter_linear, hint_default_black;
// The wind along the picture as it is drawn (signed, 0-1: + toward its right), and how far a pixel of mask 1 is pushed by the
// strongest, a share of the drawing's height.
uniform float wind = 0.0;
uniform float reach = 0.0;
// Show time (s), the wave's length (a share of the drawing's height) and how fast it travels (cycles a second).
uniform float now = 0.0;
uniform float wave = 0.3;
uniform float rate = 0.6;
// The drawing's size in pixels.
uniform vec2 size = vec2(1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec2 push(vec2 p, float m) {
	float h = max(size.y, 1.0);
	float side = wind < 0.0 ? -1.0 : 1.0;
	float phase = 6.2831853 * ((p.y + p.x * side) / (h * wave) - now * rate);
	float far = reach * h * m;
	return vec2(wind * far * (0.7 + 0.3 * sin(phase)), abs(wind) * far * 0.2 * cos(phase));
}

void fragment() {
	vec2 p = UV * size;
	vec2 src = p;
	if (reach > 0.0 && wind != 0.0) {
		float m = texture(sway, UV).r;
		// ...where the strongest push would take it from, for a pixel past what is painted
		m = max(m, texture(sway, (p - push(p, 1.0)) / size).r);
		src = p - push(p, m);
	}
	vec2 uv = src / size;
	bool inside = uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0;
	COLOR = inside ? texture(TEXTURE, uv) * tint : vec4(0.0);
}
