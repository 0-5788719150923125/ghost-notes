// The land under a place, read from the pictures its [Landform] is drawn from: how high it lies and leans, how far off the nearest
// lane's edge is, how thickly what stands covers it. Places in cm, the land's middle 0. Include it after show_state.gdshaderinc.
//
// On a ribbon ([Ribbon]) places are the level ground's it was bent from: `eye_cm` is where the camera is over that, and `laid`
// where a point over it lies in the world. With `slab` the ground is one height, `slab_top`. `ends` is where it stops.
uniform sampler2D heights : filter_nearest, repeat_disable;   // cm
uniform float reach = 60.0;           // meters from the middle to the grid's edge
uniform float wind = 3.4;             // how much closer its lines are toward the middle, 0 evenly
uniform bool wet = false;
uniform sampler2D lanes : filter_linear, repeat_disable;
uniform vec4 lanes_rect = vec4(0.0);
uniform sampler2D lanes_far : filter_linear, repeat_disable;
uniform vec4 lanes_far_rect = vec4(0.0);
uniform sampler2D cover : filter_linear, repeat_disable;
uniform vec4 cover_rect = vec4(0.0);
uniform sampler2D cover_near : filter_linear, repeat_disable;   // what is too small for `cover`, finer
uniform vec4 cover_near_rect = vec4(0.0);
uniform vec4 ends = vec4(0.0);        // cm: the lowest and the highest place across and along, no end where both are 0
uniform bool slab = false;
uniform float slab_top = 0.0;         // cm
uniform bool bent = false;
uniform vec4 strip = vec4(0.0);       // cm: the level ground's corner and size
uniform vec3 open = vec3(1.0, 1.0, 0.0);      // how its lines along open out ([Landform])
// Each of the grid's lines along ([method Undergrowth.lines_of]): where its middle lies (m; w: how far along it is, cm), its
// across and its up
uniform sampler2D lines : filter_nearest, repeat_disable;
// The cameras looking (m), and where each is over the level ground (cm: across, up, along)
uniform vec3 eye_at[4];
uniform vec3 eye_over[4];
uniform vec4 window[4];               // the cells each can see ([GroundEyes]): the first across and along, how many each way

float line_at(float i, float half_n) {
	float u = (i - half_n) / half_n;
	if (wind <= 0.0) {
		return u * reach * 100.0;
	}
	return sign(u) * reach * 100.0 * (exp(wind * abs(u)) - 1.0) / (exp(wind) - 1.0);
}

float line_under(float at, float half_n) {
	float u = clamp(at / (reach * 100.0), -1.0, 1.0);
	if (wind > 0.0) {
		u = sign(u) * log(1.0 + abs(u) * (exp(wind) - 1.0)) / wind;
	}
	float i = clamp(floor(half_n + u * half_n), 0.0, half_n * 2.0 - 1.0);
	float a = line_at(i, half_n);
	return i + clamp((at - a) / (line_at(i + 1.0, half_n) - a), 0.0, 1.0);
}

// Where the camera at `cam` (m) is over the level ground (cm), and the cells it can see
vec3 eye_cm(vec3 cam, out ivec4 win) {
	int near = 0;
	for (int k = 1; k < 4; k++) {
		near = distance(eye_at[k], cam) < distance(eye_at[near], cam) ? k : near;
	}
	win = ivec4(window[near]);
	return bent ? eye_over[near] : cam * 100.0;
}

// The bent land's triangle under `p`: the column and line it is in, and how far into that cell
vec4 bent_cell(vec2 p) {
	ivec2 n = textureSize(heights, 0);
	float u = clamp((p.x - strip.x) / strip.z * float(n.x - 1), 0.0, float(n.x - 1));
	float i = min(floor(u), float(n.x - 2));
	float j = clamp(floor(open.z + sign(p.y) * log(1.0 + abs(p.y) / open.x) / open.y + 1e-4), 0.0, float(n.y - 2));
	float a = texelFetch(lines, ivec2(0, int(j)), 0).w;
	float b = texelFetch(lines, ivec2(0, int(j) + 1), 0).w;
	return vec4(i, j, u - i, clamp((p.y - a) / max(b - a, 1e-4), 0.0, 1.0));
}

// Where `q` (cm: across, up, along) over the ground lies in the world (m), and what is across, up and along there
vec3 laid(vec3 q, out mat3 way) {
	way = mat3(1.0);
	if (!bent) {
		return q * 0.01;
	}
	vec4 c = bent_cell(q.xz);
	int j = int(c.y);
	vec3 up = normalize(mix(texelFetch(lines, ivec2(2, j), 0).xyz, texelFetch(lines, ivec2(2, j + 1), 0).xyz, c.w));
	vec3 x0 = texelFetch(lines, ivec2(1, j), 0).xyz;
	vec3 x1 = texelFetch(lines, ivec2(1, j + 1), 0).xyz;
	vec3 right = mix(x0, x1, c.w);
	right = normalize(right - up * dot(right, up));
	way = mat3(right, up, cross(right, up));
	vec3 mid = mix(texelFetch(lines, ivec2(0, j), 0).xyz, texelFetch(lines, ivec2(0, j + 1), 0).xyz, c.w);
	return mid + (mix(x0, x1, c.w) * q.x + up * q.y) * 0.01;
}

// How high the land is at `p` (cm), on the very triangle drawn there, and how it leans
vec3 land_at(vec2 p) {
	if (slab) {
		return vec3(slab_top, 0.0, 0.0);
	}
	if (bent) {
		vec4 c = bent_cell(p);
		ivec2 i = ivec2(c.xy);
		vec2 size = vec2(strip.z / float(textureSize(heights, 0).x - 1),
			max(texelFetch(lines, ivec2(0, i.y + 1), 0).w - texelFetch(lines, ivec2(0, i.y), 0).w, 1e-4));
		float right = texelFetch(heights, i + ivec2(1, 0), 0).r;
		float next = texelFetch(heights, i + ivec2(0, 1), 0).r;
		if (c.z + c.w <= 1.0) {
			float a = texelFetch(heights, i, 0).r;
			return vec3(a + (right - a) * c.z + (next - a) * c.w, vec2(right - a, next - a) / size);
		}
		float b = texelFetch(heights, i + ivec2(1), 0).r;
		return vec3(b + (next - b) * (1.0 - c.z) + (right - b) * (1.0 - c.w), vec2(b - next, b - right) / size);
	}
	float half_n = float(textureSize(heights, 0).x - 1) * 0.5;
	vec2 f = vec2(line_under(p.x, half_n), line_under(p.y, half_n));
	ivec2 i = min(ivec2(f), ivec2(int(half_n * 2.0) - 1));
	vec2 w = f - vec2(i);
	float right = texelFetch(heights, i + ivec2(1, 0), 0).r;
	float below = texelFetch(heights, i + ivec2(0, 1), 0).r;
	vec2 cell = vec2(line_at(float(i.x + 1), half_n) - line_at(float(i.x), half_n),
		line_at(float(i.y + 1), half_n) - line_at(float(i.y), half_n));
	if (w.x + w.y <= 1.0) {
		float a = texelFetch(heights, i, 0).r;
		return vec3(a + (right - a) * w.x + (below - a) * w.y, vec2(right - a, below - a) / cell);
	}
	float b = texelFetch(heights, i + ivec2(1), 0).r;
	return vec3(b + (below - b) * (1.0 - w.x) + (right - b) * (1.0 - w.y), vec2(b - below, b - right) / cell);
}

bool within(vec2 uv) {
	return uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0;
}

// Whether `p` is on the ground at all
bool on_ground(vec2 p) {
	return ends.x >= ends.z || (p.x > ends.x && p.y > ends.y && p.x < ends.z && p.y < ends.w);
}

// How far `p` is from the nearest lane's edge (cm, below 0 on it), as far as the pictures tell it: 3, and 1.6 in the far one
float off_lane(vec2 p) {
	vec2 uv = (p * 0.01 - lanes_rect.xy) / max(lanes_rect.zw, vec2(1e-4));
	if (lanes_rect.z > 0.0 && within(uv)) {
		return textureLod(lanes, uv, 0.0).r;
	}
	uv = (p * 0.01 - lanes_far_rect.xy) / max(lanes_far_rect.zw, vec2(1e-4));
	return lanes_far_rect.z > 0.0 && within(uv) ? min(textureLod(lanes_far, uv, 0.0).r, 1.6) : 3.0;
}

// How thickly what stands covers `p`, 0 to 1: all of it past the picture's edge, where nothing tells; none where there is no picture.
// What is too small for `cover` is left out: on a world made small its grains are everywhere, and a crowd keeps clear of what
// stands by its room (`clear_room`, GroundLife.Room)
float cover_at(vec2 p) {
	float small = 0.0;
	if (cover_rect.z <= 0.0) {
		return small;
	}
	vec2 uv = (p * 0.01 - cover_rect.xy) / cover_rect.zw;
	return max(small, within(uv) ? textureLod(cover, uv, 0.0).r : 1.0);
}

// How far over the land's water a height of `y` cm is (cm), 9 where it has none
float over_water(float y) {
	return wet ? y - texelFetch(show_state, ivec2(2, 0), 0).z * 100.0 : 9.0;
}
