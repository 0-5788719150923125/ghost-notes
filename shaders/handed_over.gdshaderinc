// Many copies of a thing drawn one way while each is seen large and another way past that (TieredProps): each copy hands over at
// a distance of its own, within a band, so no line runs across a field of them, AND SLOWLY: how much of one drawing shows is how
// much of the last few seconds the eye spent near enough for it (`eye_trail`, EyeTrail), so a hand-over takes those seconds however
// fast the camera goes, and a frame is the same live, sought or rendered. The drawings of a copy share out the frame's points
// between them, each point in one of them: nothing is seen through, and the last fades into what is behind it.
//
// In vertex(): `shown_of = handed_over(...)`, and VERTEX *= 0.0 where `!shown_at_all(shown_of)`. In fragment(): discard where
// `handed_off(shown_of, FRAGCOORD.xy)`.

// Where this drawing begins and ends, in meters off for each meter of a copy's size (an end of 0: none of this); how much of the
// way there the band is; and the least size a copy counts as.
uniform vec4 handed = vec4(0.0);
// How large the thing is (m), and past how far off it is not drawn at all (m; 0 none).
uniform vec2 handed_spans = vec2(1.0, 0.0);
// From where this mesh stands in the thing to the thing itself.
uniform mat4 handed_in;
// Where the eye was over the last seconds, the latest first, evenly (world, m): a row for the shot and one for the shot a dissolve
// fades away. The first's alpha is the farthest it was from there (m), the second's 1 where the row is told. Black: no trail, and
// a copy hands over at once.
uniform sampler2D eye_trail : filter_nearest, repeat_disable, hint_default_black;
const int TRAIL = 9;
// How many of those steps back a copy takes to hand over: all of them, or fewer where it is one small thing in a heap of them.
uniform int handed_steps = 8;
// How near the camera is to the eye of its trail (m).
const float ITS_TRAIL = 0.1;

// The share of this drawing's points a copy is drawn at: from, to (0 to 1).
varying flat vec2 shown_of;

// How much of the way from `a` off to `b` off is nearer than `by`.
float nearer(float by, float a, float b) {
	return abs(b - a) < 1e-5 ? step(a, by) : clamp((by - min(a, b)) / abs(b - a), 0.0, 1.0);
}

// The share of its points (from, to) a copy at [model] is drawn at, seen from [eye], its own number [own].
vec2 handed_over(mat4 model, vec3 eye, float own) {
	if (handed.y <= 0.0) {
		return vec2(0.0, 1.0);
	}
	mat4 m = model * handed_in;
	vec3 at = m[3].xyz;
	float big = max(handed_spans.x * max(length(m[0].xyz), max(length(m[1].xyz), length(m[2].xyz))), handed.w);
	float k = 1.0 - handed.z * fract(own * 7.31 + dot(at, vec3(12.9, 7.2, 15.7)));
	vec2 ends = handed.xy * k * big;
	if (handed_spans.y > 0.0) {
		ends = min(ends, vec2(handed_spans.y * k));
	}
	float now = distance(eye, at);
	int row = -1;
	vec4 last = vec4(0.0);
	for (int r = 0; r < 2 && row < 0; r++) {
		last = texelFetch(eye_trail, ivec2(0, r), 0);
		if (texelFetch(eye_trail, ivec2(1, r), 0).w > 0.5 && distance(last.xyz, eye) < ITS_TRAIL) {
			row = r;
		}
	}
	if (row < 0 || (abs(now - ends.x) > last.w + ITS_TRAIL && abs(now - ends.y) > last.w + ITS_TRAIL)) {
		return now >= ends.x && now < ends.y ? vec2(0.0, 1.0) : vec2(0.0);
	}
	vec2 share = vec2(0.0);
	float a = distance(last.xyz, at);
	int steps = clamp(handed_steps, 1, TRAIL - 1);
	for (int i = 1; i <= steps; i++) {
		float b = distance(texelFetch(eye_trail, ivec2(i, row), 0).xyz, at);
		share += vec2(nearer(ends.x, a, b), nearer(ends.y, a, b));
		a = b;
	}
	return smoothstep(vec2(0.0), vec2(1.0), share / float(steps));
}

bool shown_at_all(vec2 share) {
	return share.y - share.x > 0.004;
}

// Whether the frame's point [point] is another drawing's of this copy.
bool handed_off(vec2 share, vec2 point) {
	if (share.x <= 0.0 && share.y >= 1.0) {
		return false;
	}
	float n = fract(52.9829189 * fract(dot(floor(point), vec2(0.06711056, 0.00583715))));
	return n < share.x || n >= share.y;
}
