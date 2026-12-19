// Many small fliers as one ([FlockBody]): each copy is one of them, and where it is comes of its number and the clock alone. The
// flock fills a long ball round the track its first flies ([SmallAgentsPart]'s spine): each keeps a place of its own in it, apart
// from the rest, and comes to a bend when that place does, so a turn runs back through them. The ball swells, flattens and turns
// slowly over, and now and then parts in two and closes. Each heads where it is going, worked out from where it is a moment on.
// VERTEX is in lengths of one; COLOR.r its slot over 8, COLOR.g its shade, COLOR.b 1 on a wing.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

#include "res://shaders/agent_spine.gdshaderinc"
#include "res://shaders/agent_wings.gdshaderinc"
#include "res://shaders/whole_hash.gdshaderinc"

uniform float each_long = 0.018;    // how long one is (m)
uniform float gap = 0.05;           // how far apart they keep (m)
uniform float pace = 0.5;           // how fast the flock goes (m/s)
uniform float beats = 8.0;          // how often a wing beats (a second)
uniform float restless = 0.2;
uniform float splits = 0.3;
uniform int salt = 1;
uniform vec3 back_color : source_color = vec3(0.05, 0.05, 0.07);
uniform vec3 breast_color : source_color = vec3(0.2, 0.18, 0.16);
uniform float glow = 0.0;

const float EVENT = 11.0;           // how long a parting and a closing take (s)
const vec3 HALF = vec3(0.3, 0.16, 0.42);   // the ball's halves: aside, up, along (shares of the flock's length)

varying flat float own;

float pick(int i, int k) {
	return lcell(i, k, uint(salt));
}

// Its place in a ball one across each way, rolled over by `a` about the way they go and circling by a third of that
vec3 rolled(vec3 s, float a) {
	float c = cos(a * 0.35);
	float d = sin(a * 0.35);
	s.xz = vec2(c * s.x + d * s.z, c * s.z - d * s.x);
	c = cos(a);
	d = sin(a);
	s.xy = vec2(c * s.x - d * s.y, d * s.x + c * s.y);
	return s;
}

// Where one is `on` seconds from now, and the flock's own up there
vec3 place(int i, float on, out vec3 up) {
	float n = float(i) + 0.5;
	// (evenly through the ball, however many: no two on one place)
	float r = pow(fract(0.5 + n * 0.8191725134), 1.0 / 3.0);
	float b = 1.0 - 2.0 * fract(0.5 + n * 0.6710436067);
	float a = 6.2831853 * fract(0.5 + n * 0.5497004779);
	float l = sqrt(max(1.0 - b * b, 0.0));
	vec3 still = vec3(l * cos(a), l * sin(a), b) * r;
	float t = clock + on;
	float first = float(salt % 97);
	vec3 s = rolled(still, t * 0.13 + first);
	float u = 0.5 - s.z * HALF.z;
	vec3 at;
	vec3 side;
	vec3 lift;
	vec3 fw;
	spine_at(clamp(u - on * pace / size, 0.0, 1.0), at, side, lift, fw);
	float late = t - u * size / max(pace, 0.01);
	float swell = 0.28 * sin(late * 0.37 + first) + 0.14 * sin(late * 0.83 + first * 1.7);
	vec2 off = s.xy * HALF.xy * vec2(1.0 + swell, 1.0 - swell * 0.8);
	// parting: which way each goes is settled for the whole of it by where it lies half way through
	float e = late / EVENT + first;
	int k = int(floor(e));
	if (pick(k, 901) < splits) {
		float f = fract(e);
		float open = smoothstep(0.08, 0.42, f) * (1.0 - smoothstep(0.55, 0.95, f));
		float way = (pick(k, 902) - 0.5) * 2.0;
		vec2 toward_it = vec2(cos(way), sin(way));
		vec3 then = rolled(still, (float(k) + 0.5 - first) * EVENT * 0.13 + first);
		float part = dot(then.xy, toward_it) > (pick(k, 903) - 0.5) * 0.8 ? 1.0 : -1.0;
		off += toward_it * vec2(1.0, 0.55) * part * open * 0.26;
	}
	vec3 stir = vec3(0.0);
	for (int j = 0; j < 3; j++) {
		float w = mix(0.7, 1.6, pick(i, 10 + j));
		stir[j] = sin(t * w + pick(i, 20 + j) * 6.2831853) * 0.16
			+ restless * (sin(t * w * 2.7 + pick(i, 30 + j) * 6.2831853) + 0.5 * sin(t * w * 6.1 + pick(i, 40 + j) * 6.2831853));
	}
	up = lift;
	return at + (side * off.x + lift * off.y) * size + (side * stir.x + lift * stir.y + fw * stir.z) * gap;
}

void vertex() {
	int i = INSTANCE_ID;
	own = pick(i, 1);
	vec3 up;
	vec3 up_then;
	vec3 at = place(i, 0.0, up);
	vec3 fw = toward(place(i, 0.04, up_then) - at);
	vec3 rt = cross(fw, up);
	rt = length(rt) > 1e-4 ? normalize(rt) : vec3(1.0, 0.0, 0.0);
	up = cross(rt, fw);
	vec3 p = VERTEX;
	if (COLOR.b > 0.5) {
		// it beats in bursts, and holds its wings a moment between
		float beat = mix(0.12, 1.0, smoothstep(0.22, 0.5, lnoise(vec2(clock * 0.9 + own * 91.0, 0.5), uint(salt + i))));
		p = wing_bent(p, (clock * beats * mix(0.9, 1.1, pick(i, 2)) + own) * 6.2831853, beat, 0.95, 0.1, -0.05);
	}
	float big = each_long * mix(0.86, 1.14, pick(i, 3));
	VERTEX = at + (rt * p.x + up * p.y + fw * p.z) * big;
	NORMAL = normalize(rt * NORMAL.x + up * NORMAL.y + fw * NORMAL.z);
}

void fragment() {
	int slot = int(COLOR.r * 8.0 + 0.5);
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
	}
	vec3 c = slot == 1 ? breast_color : slot == 2 ? back_color * 0.8 : slot == 3 ? vec3(0.3, 0.22, 0.08) : back_color;
	ALBEDO = c * COLOR.g * mix(0.8, 1.2, own);
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	BACKLIGHT = COLOR.b > 0.5 ? c * 0.3 : vec3(0.0);
	EMISSION = (slot == 1 ? breast_color : back_color) * glow;
}
