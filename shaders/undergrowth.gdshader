// What grows close to the ground, seen from near by: tufts, weeds in flower, stones and bushes on a lattice laid over
// what the camera sees ([GroundEyes]), each standing where its own cell of the land says ([Undergrowth]). Nothing is placed by the processor: a cell's plant
// is the same one whenever it is come back to, and one too far off is drawn as nothing. The land's heights, lanes and cover are the
// pictures land.gdshader and land_water.gdshader read. Instance n stands at column n % `window.z` of the camera's window.
//
// On a ribbon ([Ribbon]) the lattice lies over the level ground it was bent from, where the camera is over it, and
// each plant stands on the very triangle the bent land is drawn with, along the ribbon's up there.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/gathered.gdshaderinc"

uniform int across = 100;
uniform float step_cm = 0.4;
uniform uint salt = 1u;
uniform int kind = 0;                 // 0 grass, 1 a weed in flower, 2 a stone, 3 a bush
uniform float share = 1.0;            // how many of its cells have one, where it is wildest
uniform float lush = 0.5;
uniform vec3 ground : source_color = vec3(0.3, 0.4, 0.2);
uniform vec3 ground2 : source_color = vec3(0.35, 0.4, 0.22);
uniform vec3 growth : source_color = vec3(0.12, 0.17, 0.06);
uniform vec3 rock : source_color = vec3(0.4, 0.39, 0.37);
uniform vec3 blooms[4] : source_color;
uniform float flowers = 1.0;
uniform float broad_size = 160.0;     // cm
uniform float gather = 90.0;          // cm, as the ground is painted
uniform float steep = 0.75;
uniform float verge = 0.3;            // how far from a lane's edge anything stands (cm)
uniform sampler2D heights : filter_nearest, repeat_disable;   // cm
uniform float reach = 60.0;           // meters from the middle to the grid's edge
uniform float wind = 3.4;             // how much closer its lines are toward the middle, 0 evenly
uniform bool wet = false;
uniform sampler2D lanes : filter_linear, repeat_disable;
uniform vec4 lanes_rect = vec4(0.0);
uniform sampler2D lanes_far : filter_linear, repeat_disable;
uniform vec4 lanes_far_rect = vec4(0.0);
uniform sampler2D cover : filter_linear, repeat_disable;
uniform sampler2D grounds : filter_linear, repeat_disable;   // the ground people made ([Aprons])
uniform vec4 grounds_rect = vec4(0.0);
uniform vec4 cover_rect = vec4(0.0);

uniform bool bent = false;
uniform vec4 strip = vec4(0.0);       // cm: the level ground's corner and size
uniform vec3 open = vec3(1.0, 1.0, 0.0);      // how its lines along open out ([Landform])
uniform float foot = 0.0;             // how far across anything stands (cm)
// Each of the grid's lines along: where its middle lies (m; w: how far along it is, cm), its across and its up
uniform sampler2D lines : filter_nearest, repeat_disable;
// The cameras looking (m), and where each is over the level ground (cm: across, up, along)
uniform vec3 eye_at[4];
uniform vec3 eye_over[4];
uniform vec4 window[4];               // the cells each can see: the first across and along, how many each way

varying vec3 tint;
varying vec3 at_w;

float line_at(float i, float half_n) {
	float u = (i - half_n) / half_n;
	if (wind <= 0.0) {
		return u * reach * 100.0;
	}
	return sign(u) * reach * 100.0 * (exp(wind * abs(u)) - 1.0) / (exp(wind) - 1.0);
}

float between(float at, float half_n) {
	float u = clamp(at / (reach * 100.0), -1.0, 1.0);
	if (wind > 0.0) {
		u = sign(u) * log(1.0 + abs(u) * (exp(wind) - 1.0)) / wind;
	}
	float i = clamp(floor(half_n + u * half_n), 0.0, half_n * 2.0 - 1.0);
	float a = line_at(i, half_n);
	return i + clamp((at - a) / (line_at(i + 1.0, half_n) - a), 0.0, 1.0);
}

// How high the land is at `p` (cm), on the very triangle drawn there, and how it leans
vec3 land_at(vec2 p) {
	float half_n = float(textureSize(heights, 0).x - 1) * 0.5;
	vec2 f = vec2(between(p.x, half_n), between(p.y, half_n));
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

// The same of a bent land, and where it lies there: `at` (m), and what is across, up and along
vec3 bent_at(vec2 p, out vec3 at, out vec3 right, out vec3 up, out vec3 along) {
	ivec2 n = textureSize(heights, 0);
	float cell = strip.z / float(n.x - 1);
	float u = clamp((p.x - strip.x) / cell, 0.0, float(n.x - 1));
	int i = min(int(u), n.x - 2);
	int j = clamp(int(floor(open.z + sign(p.y) * log(1.0 + abs(p.y) / open.x) / open.y + 1e-4)), 0, n.y - 2);
	vec4 o0 = texelFetch(lines, ivec2(0, j), 0);
	vec4 o1 = texelFetch(lines, ivec2(0, j + 1), 0);
	vec3 x0 = texelFetch(lines, ivec2(1, j), 0).xyz;
	vec3 x1 = texelFetch(lines, ivec2(1, j + 1), 0).xyz;
	vec3 y0 = texelFetch(lines, ivec2(2, j), 0).xyz;
	vec3 y1 = texelFetch(lines, ivec2(2, j + 1), 0).xyz;
	vec2 w = vec2(u - float(i), clamp((p.y - o0.w) / max(o1.w - o0.w, 1e-4), 0.0, 1.0));
	float left_x = strip.x + float(i) * cell;
	vec2 size = vec2(cell, max(o1.w - o0.w, 1e-4));
	float h_right = texelFetch(heights, ivec2(i + 1, j), 0).r;
	float h_next = texelFetch(heights, ivec2(i, j + 1), 0).r;
	vec3 p_right = o0.xyz + (x0 * (left_x + cell) + y0 * h_right) * 0.01;
	vec3 p_next = o1.xyz + (x1 * left_x + y1 * h_next) * 0.01;
	up = normalize(mix(y0, y1, w.y));
	right = mix(x0, x1, w.y);
	right = normalize(right - up * dot(right, up));
	along = cross(right, up);
	if (w.x + w.y <= 1.0) {
		float h = texelFetch(heights, ivec2(i, j), 0).r;
		vec3 q = o0.xyz + (x0 * left_x + y0 * h) * 0.01;
		at = q + (p_right - q) * w.x + (p_next - q) * w.y;
		return vec3(h + (h_right - h) * w.x + (h_next - h) * w.y, vec2(h_right - h, h_next - h) / size);
	}
	float h = texelFetch(heights, ivec2(i + 1, j + 1), 0).r;
	vec3 q = o1.xyz + (x1 * (left_x + cell) + y1 * h) * 0.01;
	at = q + (p_next - q) * (1.0 - w.x) + (p_right - q) * (1.0 - w.y);
	return vec3(h + (h_next - h) * (1.0 - w.x) + (h_right - h) * (1.0 - w.y), vec2(h - h_next, h - h_right) / size);
}

bool within(vec2 uv) {
	return uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0;
}

float off_lane(vec2 p) {
	vec2 uv = (p * 0.01 - lanes_rect.xy) / max(lanes_rect.zw, vec2(1e-4));
	if (lanes_rect.z > 0.0 && within(uv)) {
		return textureLod(lanes, uv, 0.0).r;
	}
	uv = (p * 0.01 - lanes_far_rect.xy) / max(lanes_far_rect.zw, vec2(1e-4));
	return lanes_far_rect.z > 0.0 && within(uv) ? textureLod(lanes_far, uv, 0.0).r : 3.0;
}

void vertex() {
	vec3 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xyz * 100.0;
	float half_w = float(across) * 0.5 * step_cm;
	int near = 0;
	for (int k = 1; k < 4; k++) {
		near = distance(eye_at[k] * 100.0, cam) < distance(eye_at[near] * 100.0, cam) ? k : near;
	}
	if (bent) {
		cam = eye_over[near];
	}
	ivec4 win = ivec4(window[near]);
	vec3 v = VERTEX;
	VERTEX = vec3(0.0);
	at_w = VERTEX;
	ivec2 cell = ivec2(INSTANCE_ID % max(win.z, 1), INSTANCE_ID / max(win.z, 1));
	bool seen = cell.y < win.w;
	cell += win.xy;
	vec2 p = (vec2(cell) + 0.5 + (vec2(lcell(cell.x, cell.y, salt), lcell(cell.x, cell.y, salt + 1u)) - 0.5) * 0.95) * step_cm;
	float r1 = lcell(cell.x, cell.y, salt + 2u);
	float r2 = lcell(cell.x, cell.y, salt + 3u);
	float r3 = lcell(cell.x, cell.y, salt + 4u);
	// (and none where the least likely would not have come up)
	if (seen && r1 < share * mix(0.35, 1.0, lush) && distance(p, cam.xz) < half_w) {
		vec3 lies;
		vec3 at;
		vec3 right;
		vec3 over;
		vec3 along;
		if (bent) {
			lies = bent_at(p, at, right, over, along);
		} else {
			lies = land_at(p);
		}
		float far = distance(vec3(p.x, lies.x, p.y), cam) / half_w;
		float off = off_lane(p);
		float broad = lnoise(p / broad_size, 41u) * 0.55 + lnoise(p / (broad_size * 0.294) + vec2(3.1), 43u) * 0.45;
		// where it grows thick: in the stands all that grows is gathered in, in drifts within them, and along the foot of what
		// people leave alone - a lane's edge, a wall
		float stand = gathered_at(p, gather).x;
		float drift = smoothstep(0.3, 0.72, lnoise(p / 7.0, salt + 5u) * 0.6 + lnoise(p / 2.3, salt + 6u) * 0.4 + (stand - 0.45) * 0.55);
		float edge = smoothstep(verge, verge + 0.3, off) * (1.0 - smoothstep(verge + 0.6, verge + 1.8, off));
		float under = 0.0;
		vec2 uv = (p * 0.01 - cover_rect.xy) / max(cover_rect.zw, vec2(1e-4));
		if (cover_rect.z > 0.0 && within(uv)) {
			under = textureLod(cover, uv, 0.0).r;
		}
		uv = (p * 0.01 - grounds_rect.xy) / max(grounds_rect.zw, vec2(1e-4));
		float made = grounds_rect.z > 0.0 && within(uv) ? smoothstep(0.25, 0.6, textureLod(grounds, uv, 0.0).g) : 0.0;
		float by_wall = smoothstep(0.08, 0.35, under) * (1.0 - smoothstep(0.5, 0.75, under));
		float thick = kind == 0 ? mix(0.45, 1.0, drift) : clamp(drift * drift * mix(0.12, 1.0, stand) + (edge + by_wall) * 0.45, 0.0, 1.0);
		thick *= share * mix(0.35, 1.0, lush) * (1.0 - made) * (1.0 - smoothstep(0.45, 0.85, under));
		float slope = length(lies.yz);
		float dry = wet ? lies.x - texelFetch(show_state, ivec2(2, 0), 0).z * 100.0 : 9.0;
		bool stands = r1 < thick && off > verge && dry > 0.9 && slope < steep * (kind == 2 ? 1.3 : 0.85);
		if (bent) {
			stands = stands && abs(p.x) < foot && p.y > strip.y && p.y < strip.y + strip.w;
		}
		// (it goes by dwindling, each at a distance of its own)
		float gone = 1.0 - smoothstep(0.62 + r3 * 0.2, 0.78 + r3 * 0.2, far);
		if (stands && gone > 0.0) {
			float turn = r2 * 6.2832;
			float size = mix(0.6, 1.35, r3 * r3) * gone;
			if (kind == 0) {
				size *= mix(0.5, 1.2, drift) * mix(0.6, 1.15, lush) * mix(0.55, 1.0, smoothstep(verge, verge + 1.0, off));
			}
			mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
			v.xz = spin * v.xz;
			vec3 n = NORMAL;
			n.xz = spin * n.xz;
			v *= size * 100.0;
			if (kind == 2) {
				v.y = v.y * mix(0.6, 1.1, r2) - 0.04 * size;
			} else {
				// the air goes over it in waves, and each has a tremble of its own
				float t = show_clock();
				float blow = lnoise(p / 14.0 - vec2(t * 0.55, t * 0.2), 201u) - 0.35 + 0.16 * sin(t * (2.1 + r2) + r1 * 40.0);
				v.xz += vec2(0.9, 0.35) * blow * v.y * v.y * (kind == 3 ? 0.06 : 0.45);
			}
			v.y += lies.x + dot(lies.yz, v.xz);
			VERTEX = vec3(p.x + v.x, v.y, p.y + v.z) * 0.01;
			vec3 up = normalize(vec3(-lies.y, 1.0, -lies.z));
			NORMAL = normalize(mix(up, n, kind == 2 ? 1.0 : 0.4));
			at_w = VERTEX;
			if (bent) {
				VERTEX = at + (right * v.x + over * (v.y - lies.x) + along * v.z) * 0.01;
				NORMAL = normalize(right * NORMAL.x + over * NORMAL.y + along * NORMAL.z);
			}
			// its color is the ground's where it leaves it, and its own above; UV.y how far up, UV2.x 1 on a bloom, COLOR its shade
			vec3 earth = mix(ground, ground2, smoothstep(0.3, 0.7, broad));
			vec3 leaf = mix(earth, growth, kind == 0 ? drift * 0.5 : 0.65) * mix(0.8, 1.35, r2);
			leaf = mix(leaf, earth * vec3(1.6, 1.35, 0.85), step(0.82, r3) * (kind == 0 ? 0.6 : 0.2));
			tint = mix(leaf * 0.5, leaf * 1.3, UV.y) * COLOR.rgb;
			if (kind == 2) {
				tint = rock * mix(0.55, 1.15, r2) * mix(vec3(1.0), vec3(0.7, 0.8, 0.5), step(0.6, r1 / max(thick, 0.001)) * UV.y) * COLOR.rgb;
			}
			// (one kind of flower to a drift, as they seed)
			int bloom = int(lnoise(p / 5.0, salt + 9u) * 3.999);
			tint = mix(tint, blooms[bloom] * COLOR.rgb, UV2.x * step(fract(r2 * 7.13), flowers));
		}
	}
}

void fragment() {
	if (!FRONT_FACING && kind != 2) {
		NORMAL = -NORMAL;
	}
	vec3 stands = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ALBEDO = climed(clouded(tint, at_w), stands, 0.75);
	BACKLIGHT = kind == 2 ? vec3(0.0) : tint * 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
