shader_type canvas_item;
// A film's frame laid over the whole frame ([FilmOver]), black round it. The frame comes as the video has it (NV12, [ScreenFilm]
// `planar`): its light in the top two thirds of one gray texture, its color at half the size under it, two bytes a dot.

uniform sampler2D film : filter_linear, repeat_disable;
// The picture's size in pixels, and where it lies over the frame: its corner and its size, as shares of it.
uniform vec2 px = vec2(2.0);
uniform vec4 laid = vec4(0.0, 0.0, 1.0, 1.0);
uniform float lit = 1.0;

vec2 chroma(ivec2 at) {
	ivec2 half_px = ivec2(px) / 2;
	at = clamp(at, ivec2(0), half_px - 1);
	int row = int(px.y) + at.y;
	return vec2(texelFetch(film, ivec2(at.x * 2, row), 0).r, texelFetch(film, ivec2(at.x * 2 + 1, row), 0).r);
}

void fragment() {
	vec2 p = (UV - laid.xy) / laid.zw;
	vec3 c = vec3(0.0);
	if (p.x >= 0.0 && p.y >= 0.0 && p.x <= 1.0 && p.y <= 1.0) {
		// (never read past the light's last row, into the color)
		float y = textureLod(film, vec2(p.x, clamp(p.y * px.y, 0.5, px.y - 0.5) / (px.y * 1.5)), 0.0).r;
		vec2 at = p * px * 0.5 - 0.5;
		vec2 f = fract(at);
		ivec2 i = ivec2(floor(at));
		vec2 uv = mix(mix(chroma(i), chroma(i + ivec2(1, 0)), f.x), mix(chroma(i + ivec2(0, 1)), chroma(i + ivec2(1, 1)), f.x), f.y)
			- 128.0 / 255.0;
		c = clamp(vec3(y + 1.5748 * uv.y, y - 0.1873 * uv.x - 0.4681 * uv.y, y + 1.8556 * uv.x), 0.0, 1.0);
	}
	COLOR = vec4(c * lit, COLOR.a);
}
