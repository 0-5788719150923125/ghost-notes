shader_type canvas_item;
// A sticker book's backdrop that runs on without end (src/world/sticker_book.gd, a page seen from a `travel` angle): its picture,
// painted to join end to end, has its last `blend` of its width laid over its first so it joins itself whatever was painted,
// and is seen moved along by `offset` (a share of its width) as those in front of it walk.

uniform float offset = 0.0;
uniform float blend = 0.18;

void fragment() {
	float period = 1.0 - blend;
	float u = mod(UV.x + offset, period);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 c = textureGrad(TEXTURE, vec2(u, UV.y), dx, dy);
	if (u < blend) {
		vec4 tail = textureGrad(TEXTURE, vec2(u + period, UV.y), dx, dy);
		c = mix(tail, c, smoothstep(0.0, 1.0, u / blend));
	}
	COLOR = c;
}
