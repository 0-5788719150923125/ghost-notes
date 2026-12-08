shader_type canvas_item;
// A sticker book's backdrop that runs on without end (src/legacy/bespoke/sticker_book.gd, a page seen from a `travel` angle), seen moved
// along as those in front of it walk. It repeats mirrored, each copy the last turned left to right, so it joins itself wherever
// it was painted. It moves as a side view does: what stands behind the ground (above `ground`, a share of its height down) at
// `far`, the ground under the walkers' feet (at `feet`) at `step`, and the ground between faster the nearer it is - each a share
// of its width moved so far.

uniform float far = 0.0;
uniform float step = 0.0;
uniform float ground = 0.74;
uniform float feet = 0.9;

void fragment() {
	float near = clamp((UV.y - ground) / max(feet - ground, 0.001), 0.0, 4.0);
	float off = UV.y <= ground ? far : mix(far, step, near);
	float m = mod(UV.x + off, 2.0);
	float u = m < 1.0 ? m : 2.0 - m;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	COLOR = textureGrad(TEXTURE, vec2(clamp(u, 0.0005, 0.9995), UV.y), dx, dy);
}
