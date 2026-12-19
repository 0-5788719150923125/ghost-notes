#[compute]
#version 450

// What a frame keeps of the one before it (src/render/frame_blend.gd), over the 3D as light, before it is graded.
//
// Pass 0 writes `next`: the new frame with a share of the last, each pixel of the last held within the colors round it in the
// new one, so what has gone (a cut, a thing that moved on) leaves no ghost. The two are mixed weighted by their brightness, so a
// glint does not outweigh what it crosses. Pass 1 writes `next` back over the frame, and keeps it as the last;
// pass 2 does so too but keeps the frame as it was drawn, so each is the mean of two frames and no more.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba16f, set = 0, binding = 0) uniform image2D frame;
layout(rgba16f, set = 0, binding = 1) uniform image2D last;
layout(rgba16f, set = 0, binding = 2) uniform image2D next;

layout(push_constant, std430) uniform Told {
	ivec2 size;
	float share;      // how much of the last is kept, 0 none
	int pass_at;
} told;

vec3 held(vec3 c) { return c / (1.0 + max(c.r, max(c.g, c.b))); }
vec3 freed(vec3 c) { return c / max(1.0 - max(c.r, max(c.g, c.b)), 1e-4); }
vec3 seen(ivec2 p) { return held(max(imageLoad(frame, clamp(p, ivec2(0), told.size - 1)).rgb, vec3(0.0))); }

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (p.x >= told.size.x || p.y >= told.size.y) {
		return;
	}
	if (told.pass_at > 0) {
		vec4 done = imageLoad(next, p);
		imageStore(last, p, told.pass_at == 2 ? imageLoad(frame, p) : done);
		imageStore(frame, p, done);
		return;
	}
	vec4 now = imageLoad(frame, p);
	if (told.share <= 0.0) {
		imageStore(next, p, now);
		return;
	}
	vec3 c = seen(p);
	vec3 lo = c;
	vec3 hi = c;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec3 n = seen(p + ivec2(x, y));
			lo = min(lo, n);
			hi = max(hi, n);
		}
	}
	vec3 was = clamp(held(max(imageLoad(last, p).rgb, vec3(0.0))), lo, hi);
	imageStore(next, p, vec4(freed(mix(c, was, told.share)), now.a));
}
