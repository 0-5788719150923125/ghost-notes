// How what lives on the ground is placed and goes ([GroundLife]): the land is cut in cells round the camera, and a cell has a home of
// its own or none, the same one whenever it is come back to; one too far off is drawn as nothing. One keeps to a ring round its
// home, on the ground it `keeps` to: off the lanes, in which case no lane, water, wall or steep ground is in its ring, so no way it
// goes crosses one; along a lane, every place it goes drawn to the lane's edge; or any. It moves in bursts: it turns, darts to
// another place by a way that bows, stops, and darts again. A home may have two, who now and then come to one place together (`meets`). All of it
// comes of the cell's number and the clock. Include it after land_here.gdshaderinc. Places in cm, times in seconds.
uniform float clock = 0.0;
uniform float step_cm = 6.0;
uniform float out_to = 48.0;          // how far off one is seen (cm)
uniform float shy = 0.0;              // how near a camera may be before it goes to ground (cm)
uniform uint salt = 1u;
uniform float share = 0.06;           // how many cells have one
uniform float long_cm = 1.2;          // how long it is
uniform float pace = 12.0;            // how fast it darts (cm a second)
uniform float rest = 2.5;             // how long it stops, about (s)
uniform float out_share = 0.7;        // how much of the time it is out
uniform int keeps = 0;                // 0 off the lanes, 1 along them, 2 anywhere
uniform float meets = 0.0;            // how many of their stops two make together
uniform float verge = 0.95;           // how far from a lane's edge it keeps (cm)
uniform float steep = 0.75;

const float TAKES = 0.6;              // how long it is going to ground (s)
const float LEAST_RING = 0.5;         // cm, and never more than a share of its cell
const float IN_LANE = 0.15;           // how far inside its edge one on a lane goes (cm)
const float LANE_RING = 5.0;          // how far along a lane one goes from its home, at most (cm)

// How much of one is left `far` off (1 where its kind is seen no more), `own` its number: it dwindles over most of the way there,
// so none is ever seen to go.
float gone_far(float far, float own) {
	return 1.0 - smoothstep(0.34 + own * 0.12, 0.84 + own * 0.12, far);
}

struct Home {
	vec2 at;
	vec2 along;       // a lane's way there
	float ring;       // how far from it one goes
	float own;        // its number, 0 to 1
	float near_by;    // 1 near the camera, dwindling to 0 where it is drawn no more
	float shown;      // 1 out, 0 gone to ground
};

struct Going {
	vec2 at;
	float yaw;
	float run;        // 1 in the middle of a dart
	float stopped;    // 1 at rest
	float met;        // 1 at rest beside the other
	float gone;       // how far it has darted (cm)
	int k;            // which dart this is
};

float pick(ivec2 c, int k, int which) {
	return float(lhash(lhash(lhash(uint(c.x) ^ salt) ^ uint(c.y)) ^ uint(k * 16 + which)) & 65535u) / 65535.0;
}

// Whether one may stand at `p`: dry, off what stands, not steep
bool stands_at(vec2 p) {
	vec3 lies = land_at(p);
	return on_ground(p) && over_water(lies.x) > 0.6 && length(lies.yz) < steep * 0.8 && cover_at(p) < 0.5;
}

bool ring_clear(vec2 home, float r) {
	if (!stands_at(home)) {
		return false;
	}
	for (int i = 0; i < 12; i++) {
		float a = 6.2831853 * float(i) / 12.0;
		vec2 d = vec2(cos(a), sin(a)) * r;
		if (!stands_at(home + d) || !stands_at(home + d * 0.5)) {
			return false;
		}
	}
	return true;
}

vec2 from_lane(vec2 p) {
	const float BY = 0.4;
	vec2 g = vec2(off_lane(p + vec2(BY, 0.0)) - off_lane(p - vec2(BY, 0.0)), off_lane(p + vec2(0.0, BY)) - off_lane(p - vec2(0.0, BY)));
	float l = length(g);
	return l > 1e-4 ? g / l : vec2(0.0);
}

// `p` drawn to the nearest lane's edge, a little inside it
vec2 to_lane(vec2 p) {
	for (int i = 0; i < 3; i++) {
		p -= from_lane(p) * (off_lane(p) + IN_LANE);
	}
	return p;
}

// The cell instance `id` stands for among those of `win` ([GroundEyes]), and whether it is one of them
bool cell_of(int id, ivec4 win, out ivec2 cell) {
	int wide = max(win.z, 1);
	cell = win.xy + ivec2(id % wide, id / wide);
	return id / wide < win.w;
}

// Whether cell `c` has a home with somebody out in it near enough to `cam` to be seen
bool lived_in(ivec2 c, vec3 cam, out Home h) {
	h.at = (vec2(c) + 0.5 + (vec2(pick(c, 0, 4), pick(c, 0, 5)) - 0.5) * 0.9) * step_cm;
	h.along = vec2(1.0, 0.0);
	h.ring = 0.0;
	h.own = pick(c, 0, 6);
	h.near_by = 0.0;
	h.shown = 0.0;
	float has = pick(c, 0, 3);
	if (has >= share * 1.3 || !on_ground(h.at)) {
		return false;
	}
	float far = distance(h.at, cam.xz) / out_to;
	if (far >= 0.96) {
		return false;
	}
	far = distance(vec3(h.at.x, land_at(h.at).x, h.at.y), cam) / out_to;
	h.near_by = 1.0 - smoothstep(0.72 + h.own * 0.1, 0.86 + h.own * 0.1, far);
	// each a while out, a while gone to ground
	float spell = mix(35.0, 80.0, h.own);
	float e = clock / spell + pick(c, 0, 7) * 50.0;
	int m = int(floor(e));
	h.shown = mix(step(pick(c, m - 1, 8), out_share), step(pick(c, m, 8), out_share), smoothstep(0.0, TAKES, fract(e) * spell));
	if (shy > 0.0) {
		h.shown *= smoothstep(shy * (1.0 + h.own * 0.5), shy * (1.25 + h.own * 0.6), far * out_to);
	}
	if (h.near_by <= 0.0 || h.shown <= 0.0) {
		return false;
	}
	float least = min(LEAST_RING, step_cm * 0.08);
	if (keeps == 1) {
		if (off_lane(h.at) > 1.5) {
			return false;
		}
		h.at = to_lane(h.at);
		vec2 g = from_lane(h.at);
		h.along = vec2(-g.y, g.x);
		h.ring = min(step_cm * 0.7, LANE_RING);
		vec3 lies = land_at(h.at);
		return has < share && abs(off_lane(h.at) + IN_LANE) < 0.2 && on_ground(h.at - h.along * h.ring)
			&& on_ground(h.at + h.along * h.ring) && over_water(lies.x) > 0.6;
	}
	// (more of them live by what stands than out in the open)
	if (has >= share * mix(0.7, 1.3, smoothstep(0.04, 0.3, cover_at(h.at)))) {
		return false;
	}
	// (...and none goes farther about than a few of its own lengths: what is seen from far off has wide cells)
	h.ring = min(keeps == 0 ? off_lane(h.at) - verge - long_cm * 0.6 : step_cm * 0.5, min(step_cm * 0.5, long_cm * 5.0));
	if (h.ring > least && !ring_clear(h.at, h.ring + long_cm * 0.5)) {
		h.ring = ring_clear(h.at, h.ring * 0.5 + long_cm * 0.5) ? h.ring * 0.5 : 0.0;
	}
	return h.ring > least;
}

bool meeting(ivec2 c, int k) {
	return pick(c, k, 15) < meets;
}

// The `k`th place number `who` of cell `c` goes, in a ring one wide
vec2 spot(ivec2 c, int k, int who, float gap) {
	if (meeting(c, k)) {
		return vec2((pick(c, k, 1) - 0.5) + (float(who) - 0.5) * gap, 0.0);
	}
	float a = pick(c, k + who * 5003, 1) * 6.2831853;
	return vec2(cos(a), sin(a)) * sqrt(pick(c, k + who * 5003, 2));
}

// A place in the ring of `h` on the land
vec2 about(Home h, vec2 s) {
	return keeps == 1 ? to_lane(h.at + h.along * s.x * h.ring) : h.at + s * h.ring;
}

// Where number `who` (0, or 1 where a home has two) of cell `c` is now, and how it goes
Going going(ivec2 c, Home h, int who) {
	Going g;
	float gap = long_cm * 1.5 / h.ring;
	float every = rest * mix(0.7, 1.4, pick(c, 0, 9)) + 2.0 * h.ring / pace;
	float beat = clock / every + pick(c, 0, 10) * 64.0;
	g.k = int(floor(beat));
	float f = fract(beat) * every;
	vec2 was = spot(c, g.k - 1, who, gap);
	vec2 a = spot(c, g.k, who, gap);
	vec2 b = spot(c, g.k + 1, who, gap);
	float far_off = max(length(b - a) * h.ring, 1e-6);
	float turning = min(clamp(long_cm / pace, 0.12, 0.8), rest * 0.3);
	float takes = far_off / pace;
	float t = clamp((f - turning) / takes, 0.0, 1.0);
	float eased = mix(t, smoothstep(0.0, 1.0, t), 0.6);
	// (its way bows to one side or the other, and it faces along it)
	float bow = keeps == 1 || meeting(c, g.k + 1) || meeting(c, g.k) ? 0.0 : (pick(c, g.k, 0) - 0.5) * 0.9;
	float bow_was = keeps == 1 || meeting(c, g.k) || meeting(c, g.k - 1) ? 0.0 : (pick(c, g.k - 1, 0) - 0.5) * 0.9;
	g.at = about(h, mix(a, b, eased) + vec2(b.y - a.y, a.x - b.x) * bow * eased * (1.0 - eased));
	g.gone = eased * far_off;
	g.run = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.88, 1.0, t));
	g.stopped = smoothstep(0.0, 0.25, f - turning - takes) * smoothstep(0.0, 0.2, every - f);
	g.met = meeting(c, g.k + 1) ? g.stopped : 0.0;
	vec2 d0 = a - was;
	vec2 d1 = b - a;
	float from = atan(d0.x, d0.y) - atan(bow_was);
	float turn = mod(atan(d1.x, d1.y) + atan(bow * (1.0 - 2.0 * eased)) - from + 9.424778, 6.2831853) - 3.14159265;
	g.yaw = from + turn * smoothstep(0.0, turning, f);
	return g;
}
