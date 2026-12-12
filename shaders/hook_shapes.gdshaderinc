// THE DRAWING A HOOK OF ITS OWN MAY USE (Ornaments.HELPERS' shapes): an ornament's in prop_common, a face's in face.gdshader.
// Distances in the caller's units, negative inside, and what turns them into a line or a fill. Pure functions: no uniform, no
// texture, no clock.

// a five-pointed star's distance (negative inside)
float star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float sd_circle(vec2 p, float r) {
	return length(p) - r;
}
float sd_box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}
float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-8), 0.0, 1.0);
	return length(pa - ba * h);
}
// the distance to a spiral winding out from the middle, its arms `gap` apart, `turns` round at most (beyond, none)
float sd_spiral(vec2 p, float gap, float turns) {
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	float k = floor(r / gap - a);
	float d = 1e3;
	for (int i = 0; i < 2; i++) {
		float arm = (k + float(i) + a) * gap;
		if (arm >= 0.0 && arm <= turns * gap) {
			d = min(d, abs(r - arm));
		}
	}
	return d;
}
vec2 rot(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
// a line of width w along a distance d, soft at its edge; and a shape's inside
float stroke(float d, float w) {
	return 1.0 - smoothstep(w * 0.55, w, abs(d));
}
float fill(float d) {
	return 1.0 - smoothstep(-0.015, 0.015, d);
}
