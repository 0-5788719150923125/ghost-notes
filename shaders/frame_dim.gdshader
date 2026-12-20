shader_type canvas_item;
// Darkness that leaves the middle clear (FeedbackConsole): deep at the edges of what it covers and round one window standing
// over it, each fading out into the picture, which is seen between them as it is.

uniform vec2 size = vec2(1920.0, 1080.0);   // what it covers
uniform vec4 about = vec4(0.0);             // the window's corner and size, its title bar with it
uniform float deep = 0.86;
uniform vec2 edge = vec2(10.0, 64.0);       // how far in from the edges it is full, and how far on it fades
uniform vec2 halo = vec2(8.0, 56.0);        // ...and out from the window

// How far outside a box of half-size `b`, its corners round by `r`, `p` from its middle is
float round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 at = UV * size;
	float inside = -round_box(at - size * 0.5, size * 0.5, 90.0);
	float dark = 1.0 - smoothstep(edge.x, edge.x + edge.y, inside);
	float away = round_box(at - about.xy - about.zw * 0.5, about.zw * 0.5, 10.0);
	float round_it = 1.0 - smoothstep(halo.x, halo.x + halo.y, away);
	COLOR = vec4(0.0, 0.0, 0.0, deep * (1.0 - (1.0 - dark) * (1.0 - round_it)));
}
