// What the polished things of a 3D world reflect where nothing stands (MirroredRoom): never seen itself, only in them. A room -
// walls, a paler ceiling, a dark floor and its lights - or the open sky over dark ground. `light` is the world's ambient light, and
// each shape gives back about as much as that all told, so a mirror is as bright as the room it is in.
shader_type sky;

// the world's ambient light, linear
uniform vec3 light = vec3(0.0);
// 0 a room, 1 the open sky
uniform float open = 0.0;

// Each source of light in the room: the way to its middle, half its width and height (tangents), and how many times the walls'
// light it gives - a small bright window, since a glaze or a varnish gives back a twenty-fifth of what it faces, and across the
// room a thin strip that draws the far edge of a round thing.
const vec3 WINDOW = vec3(-0.62, 0.60, 0.506);
const vec2 WINDOW_HALF = vec2(0.2, 0.3);
const float WINDOW_BRIGHT = 35.0;
const vec3 STRIP = vec3(0.80, 0.42, -0.43);
const vec2 STRIP_HALF = vec2(0.05, 0.45);
const float STRIP_BRIGHT = 22.0;
// ...and a band of it round the whole room under the ceiling: a round thing lying any way reflects one arc of the room, and the
// band crosses them all. Its lower and upper edge (the way's y).
const vec2 BAND = vec2(0.66, 0.78);
const float BAND_BRIGHT = 9.0;

float lit(vec3 d, vec3 way, vec2 half_size) {
	vec3 to = normalize(way);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to));
	float ahead = dot(d, to);
	vec2 at = abs(vec2(dot(d, side), dot(d, cross(to, side))) / max(ahead, 0.1)) - half_size;
	return step(0.1, ahead) * (1.0 - smoothstep(-0.04, 0.04, max(at.x, at.y)));
}

void sky() {
	vec3 d = EYEDIR;
	float room = mix(0.2, 0.6, smoothstep(-0.35, 0.15, d.y));
	room = mix(room, 0.8, smoothstep(0.45, 0.8, d.y));
	room += WINDOW_BRIGHT * lit(d, WINDOW, WINDOW_HALF) + STRIP_BRIGHT * lit(d, STRIP, STRIP_HALF);
	room += BAND_BRIGHT * smoothstep(BAND.x - 0.03, BAND.x + 0.03, d.y) * (1.0 - smoothstep(BAND.y - 0.03, BAND.y + 0.03, d.y));
	float sky = mix(0.2, 2.2, smoothstep(-0.08, 0.06, d.y));
	sky = mix(sky, 1.35, smoothstep(0.06, 0.8, d.y));
	COLOR = light * mix(room, sky, open);
}
