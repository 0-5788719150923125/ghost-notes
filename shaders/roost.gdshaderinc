// The flight of one of a flock at rest ([Movers], `roost`): all of one patch go up at an alarm, wheel round together and come
// down, EACH IN ITS OWN TIME: it takes off as the alarm reaches it, climbs at its own rate, turns for home at a moment of its own
// and touches down there, those near one another at about one time, the rest of the flock still wheeling. A flock whose birds
// share one clock comes down as a sheet, the more so the closer together they sit. Read by tests/world/small_life_check.gd too.
#include "res://shaders/whole_hash.gdshaderinc"

// How wide the ground is whose birds go up together, how far they wheel and keep apart and how high they go (meters), how often
// and how long (seconds)
uniform float patch_wide = 0.6;
uniform float every = 45.0;
uniform float aloft = 15.0;
uniform float wheel = 0.2;
uniform float spread = 0.07;
uniform float height = 0.06;

// The alarm's way across a whole patch, and the most one bird dawdles past it (seconds)
const float ALARM = 1.1;
const float DAWDLES = 1.2;
// How long before the last of them the first may be down, of the time they are up
const float STRAGGLE = 0.45;
// How wide the ground is whose birds come down at about one time, of how far apart they keep in the air
const float KNOT = 0.3;

float dice(float a, float b) {
	return lcell(int(floor(a)), int(floor(b)), 77u);
}

// Where one that sits at `home` is at `t`, its own number `mine`; `up` is how much it is in the air by then (0 it sits)
vec3 roosting(vec3 home, float mine, float t, out float up) {
	vec2 cell = floor(home.xz / patch_wide);
	float its = dice(cell.x, cell.y);
	float round_now = t / every + its;
	float turn = floor(round_now);
	float which = dice(cell.x + turn * 131.0, cell.y - turn * 57.0);
	// (its own choices, others each time they go up)
	int draw = int(turn) * 4;
	// (the alarm runs through them from one side)
	vec2 middle = (cell + 0.5) * patch_wide;
	float behind = (dot(home.xz - middle, vec2(cos(which * 6.283), sin(which * 6.283))) / patch_wide + 0.7) * ALARM
		+ lpick(draw, mine) * DAWDLES;
	// (the last is down before the next alarm)
	float lasts = min(aloft, min(every * 0.8, every - ALARM * 1.42 - DAWDLES));
	float s = clamp((fract(round_now) * every - behind) / lasts, 0.0, 1.0);
	vec2 knot = home.xz / (spread * KNOT);
	float early = mix(dice(knot.x + turn * 17.0, knot.y - turn * 29.0), lpick(draw + 1, mine), 0.6);
	float down = 1.0 - STRAGGLE * early;
	float sinks = mix(0.24, 0.34, lpick(draw + 2, mine));
	float climbs = mix(0.22, 0.36, lpick(draw + 3, mine));
	// up first and then away, home and then down
	float high = smoothstep(0.0, climbs, s) * (1.0 - smoothstep(down - sinks, down, s));
	float away = smoothstep(0.04, climbs + 0.04, s) * (1.0 - smoothstep(down - sinks - 0.04, down - 0.05, s));
	up = smoothstep(0.0, 0.03, s) * (1.0 - smoothstep(down - 0.035, down, s));
	float first = which * 6.28318;
	float hand = which > 0.5 ? 1.0 : -1.0;
	float gone = first + hand * 6.28318 * (lasts > 18.0 ? 2.0 : 1.0) * s;
	vec3 at = vec3(middle.x, 0.0, middle.y) + wheel * (vec3(cos(gone), 0.0, sin(gone)) - vec3(cos(first), 0.0, sin(first)));
	// its own place in the flock, which rolls through it
	float a = mine * 47.0 + s * 4.0;
	float b = fract(mine * 13.7) * 2.0 - 1.0;
	at += spread * pow(fract(mine * 29.3), 0.4) * vec3(cos(a) * sqrt(1.0 - b * b), b * 0.5, sin(a) * sqrt(1.0 - b * b));
	vec3 p = home;
	p.xz = mix(home.xz, at.xz, away);
	p.y += height * high * (0.85 + 0.15 * sin(s * 19.0)) + at.y * away;
	return p;
}
