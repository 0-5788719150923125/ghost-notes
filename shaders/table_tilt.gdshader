// The table seen as a tilt-shift photograph of a model ([WorkGame], `miniature`): a band across the frame in focus where the
// camera looks, softer and softer above and below it, and the colors a little richer, as a miniature photographed close is.
// A sheet in front of the lens reading what is drawn behind it; the pages of the night's book draw over it.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// (clamped: a coarse mip's tap at one edge never blends in the far edge's colors)
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// Where the band in focus is, up the frame from its bottom (0-1), how far either side of it is sharp, and how strong (0 none).
uniform float focus = 0.5;
uniform float band = 0.15;
uniform float strength = 0.0;

// Sixteen taps spread evenly over a disc (a golden-angle spiral), as wide as how far out of the band it is: a lens's blur, a
// small bright light a soft round spot, never a ring - nor the steps of a coarse mip. Each tap reads as wide as its share of the
// disc (about 0.44 of its radius): narrower, a small bright light shows as sixteen dots.
const int TAPS = 16;
const vec2 DISC[16] = vec2[](vec2(0.177, 0.000), vec2(-0.226, 0.207), vec2(0.035, -0.394), vec2(0.285, 0.371),
	vec2(-0.522, -0.092), vec2(0.495, -0.315), vec2(-0.165, 0.616), vec2(-0.316, -0.608), vec2(0.685, 0.250),
	vec2(-0.712, 0.294), vec2(0.343, -0.734), vec2(0.254, 0.809), vec2(-0.765, -0.443), vec2(0.897, -0.197),
	vec2(-0.548, 0.779), vec2(-0.126, -0.976));

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 size = vec2(textureSize(screen, 0));
	float d = max(abs((1.0 - uv.y) - focus) - band, 0.0);
	// ...how wide the disc is (pixels), growing smoothly out of the band, never wider than a fortieth of the frame
	float radius = min(smoothstep(0.0, 0.45, d) * 0.025 * size.y * strength * 2.0, size.y * 0.025);
	float lod = log2(max(radius * 0.44, 1.0));
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	if (radius > 0.5) {
		c = vec3(0.0);
		for (int i = 0; i < TAPS; i++) {
			vec2 at = clamp(uv + DISC[i] * radius / size, vec2(0.5) / size, vec2(1.0) - vec2(0.5) / size);
			c += textureLod(screen, at, lod).rgb;
		}
		c /= float(TAPS);
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(l), c, 1.0 + 0.3 * strength);
	ALPHA = 1.0;
}
