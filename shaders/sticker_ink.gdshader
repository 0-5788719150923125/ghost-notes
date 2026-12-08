shader_type canvas_item;
// A sticker book's page held to ink (src/legacy/bespoke/sticker_book.gd, a game whose look says `ink`): whatever is drawn under it shown in
// pure black, pure white and flat color - a gray goes black or white by how light it is, a color keeps its hue at full strength,
// a color too dark to read goes black - so an edge softened by scaling comes back sharp, softened only across a pixel. A faint
// tint is a gray (an edge's pixel half one color, half another, never a vivid third), and a gray goes white only once it is
// well past the middle, so a thin ink line made gray by scaling stays a line.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
// below this saturation a pixel is a gray; below this value a color is black; the lightness a gray turns white at
uniform float gray = 0.34;
uniform float dark = 0.22;
uniform float cut = 0.6;
// the least saturation and value a color is shown at
uniform float strong = 0.72;
uniform float bright = 0.82;

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-6)), d / (q.x + 1e-6), q.x);
}

vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec3 h = to_hsv(c);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float w = max(fwidth(l), 0.002) * 0.75;
	vec3 ink = vec3(smoothstep(cut - w, cut + w, l));
	if (h.y >= gray && h.z >= dark) {
		ink = to_rgb(vec3(h.x, max(h.y, strong), max(h.z, bright)));
	}
	COLOR = vec4(ink, 1.0);
}
