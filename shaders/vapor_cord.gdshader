// A slender whirl of vapor ([VaporStream]'s `turn`): tails going round one line, each a little out of step with the others, and the
// thin sheet each leaves behind it, which settles inward as it fades. Those sheets are all there is of its tube: it is seen through,
// and has no edge drawn, narrow in places and in others spread wide, its tails
// thrown out like arms, most of all where a light is passing. ALL OF IT GOES ONE WAY: its turns, its swells, its wisps and its lights. With two tails, what it is cut across is a 6 and another turned about, sharing one loop. It is one band down
// its line turned to the camera, looked through here in steps, for the tails go round far too often to be laid. It is dim, colored
// in long slow drifts with quick wisps running through it, and now and then a faint light goes down it and dies away, leaving a
// trail: some slow, some quick, and some the whole length of it in a second or two. FAR OFF IT IS DRAWN WIDER THAN IT IS, its turns
// lengthened with it (and where it is looked along), so it is a whirl and one picture at any size. IT LIES IN A GUTTER: from far to
// one side it is not seen, and looked down on along its length it goes on into the haze. VERTEX is a point of the line and NORMAL
// its way there; UV.x how far along (in its widths), UV.y across; COLOR.r how far along of all of it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float wide = 0.001;            // from its middle to the ends of its tails
uniform float turns = 0.2;             // how many times a tail goes round in a width of its length
uniform int strands = 2;                // its tails
uniform float speed = 40.0;            // widths a second
uniform float meter = 3.0;             // widths to a true meter
uniform float clock = 0.0;
uniform float bright = 1.0;
uniform float pulses = 1.0;
uniform vec3 tint : source_color = vec3(0.5, 0.2, 1.0);
uniform vec3 heart : source_color = vec3(0.9, 0.7, 1.0);

const float SHEET = 0.13;              // how thick a sheet is
const int DEEP = 20;                   // the steps it is looked through in
const float HALO = 2.0;                // how far out its glow goes (its widths)
const float LEAST = 0.0026;            // the least it is ever drawn at, from its middle out (of the frame's height)
const vec2 LOST = vec2(38.0, 58.0);    // drawn so many times its own width, it begins to go where it is seen from the side, and is gone
const float HAZE = 130.0;              // and looked along, how many times until the haze has most of it
const float FLOWS = 0.2;               // how fast its turns go by, for how fast its vapor runs
// The lights: how fast each kind goes (m a second), how long from one to the next past any place (s), how soon its trail dies
// (a second), how bright it is.
const int KINDS = 4;
const vec4 LIGHTS[KINDS] = { vec4(38.0, 17.0, 0.9, 0.30), vec4(150.0, 13.0, 1.1, 0.34), vec4(900.0, 9.0, 1.9, 0.30),
	vec4(9000.0, 11.0, 2.6, 0.26) };

varying float grown;                   // how many times its own width it is drawn at
varying float longer;                  // how many times its own length a turn of it is drawn at
varying float thin;

float h1(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The lights going down it at `m` (true meters along). Each is as strong as it is drawn, and all but the fastest come up and die
// away as they go.
float lights(float m) {
	float sum = 0.0;
	for (int k = 0; k < KINDS; k++) {
		vec4 l = LIGHTS[k];
		float own = float(k);
		float beat = (clock - m / l.x) / l.y + 0.515 + own * 0.37;
		float n = floor(beat);
		float behind = (beat - n) * l.y;
		float comes = smoothstep(0.0, mix(0.6, 0.12, own / 3.0), behind) * exp(-behind * l.z);
		float drawn = h1(vec2(n * 7.3 + 2.0, own * 31.0 + 5.0));
		float lives = k == KINDS - 1 ? 0.55 + 0.45 * drawn
			: smoothstep(0.3, 0.9, drawn) * smoothstep(0.4, 0.75, noise(vec2(m / (l.x * 4.0), n * 3.7 + own * 11.0)));
		sum += comes * lives * l.w;
	}
	return sum;
}

// The sheets the tails leave, looked through at `q` across, `runs` along with the vapor (widths), as lit as `lit`.
float whirl(float q, float runs, float lit) {
	float sum = 0.0;
	float girth = mix(0.3, 0.85, smoothstep(0.2, 0.8, noise(vec2(runs * 0.05, 21.0 + clock * 0.06))));
	float there = mix(0.05, 1.0, smoothstep(0.45, 0.85, noise(vec2(runs * 0.028, 33.0 + clock * 0.05))));
	there = mix(there, 1.0, min(lit * 2.5, 1.0));
	for (int k = 0; k < strands; k++) {
		float own = float(k);
		float head = runs * turns + own / float(strands) + 0.5 * (noise(vec2(runs * 0.05, own * 7.0 + 2.0 + clock * 0.17)) - 0.5);
		float arm = noise(vec2(runs * 0.085, own * 11.0 + 3.0 + clock * 0.1));
		float reach = min(girth + 0.1 + 1.5 * arm * arm + 0.8 * lit, 1.75);
		for (int i = 0; i < DEEP; i++) {
			float z = ((float(i) + 0.5) / float(DEEP) * 2.0 - 1.0) * reach * 1.1;
			float behind = fract(head - atan(z, q) / 6.2831853);     // turns behind the tail
			float d = (length(vec2(q, z)) - mix(girth, reach, exp(-behind * 4.0))) / SHEET;
			float left = exp(-behind * 2.4) * (1.0 - behind) * smoothstep(0.0, 0.05, behind);
			// (long streaks in it, lying the way the tail went)
			float torn = smoothstep(0.25, 0.85, noise(vec2(runs * 0.2 + own * 17.0, behind * 8.0 + own * 5.0))) * 1.5 + 0.12;
			sum += exp(-d * d) * left * torn * reach;
		}
	}
	return sum * there * 2.6 / float(DEEP);
}

void vertex() {
	vec3 way = normalize(NORMAL);
	vec3 a = normalize(cross(way, abs(way.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(way, a);
	float m = UV.x / meter;
	// (it sways a little, slowly, as a long line does)
	vec3 w = VERTEX + (a * (noise(vec2(m * 0.012 - clock * 0.05, 3.0)) - 0.5) + b * (noise(vec2(m * 0.015 - clock * 0.04, 9.0)) - 0.5))
		* wide * meter * 2.4;
	vec3 to = CAMERA_POSITION_WORLD - w;
	float far = length(to);
	vec3 side = cross(way, to / max(far, 1e-6));
	float aslant = length(side);
	side = aslant > 0.02 ? normalize(side) : a;
	float least = far * 2.0 / abs(PROJECTION_MATRIX[1][1]) * LEAST / wide;
	// (it narrows into the distance, though less than it would)
	grown = max(least * pow(max(least / 25.0, 1.0), -0.35), 1.0);
	// (looked along, its turns would close up into rungs)
	longer = grown / clamp(aslant, 0.04, 1.0);
	// (how far to one side of it it is seen from, for how high)
	vec3 level = vec3(way.x, 0.0, way.z) / max(length(way.xz), 1e-4);
	float aside = length(cross(level, vec3(to.x, 0.0, to.z))) / max(abs(to.y), 1e-6);
	thin = pow(grown, -0.12) * exp(-least / HAZE) * (1.0 - smoothstep(LOST.x, LOST.y, least) * smoothstep(0.7, 1.8, aside));
	VERTEX = w + side * (UV.y * 2.0 - 1.0) * wide * grown * HALO;
}

void fragment() {
	float across = UV.y * 2.0 - 1.0;
	float q = across * HALO;
	float m = UV.x / meter;
	float lit = lights(m) * pulses;
	// (its turns lengthen by doublings, one fading into the next, and the longer ones go by faster)
	float doubled = log2(max(longer, 1.0));
	float low = exp2(floor(doubled));
	float goes = clock * speed * FLOWS;
	float one = UV.x / low - goes / pow(low, 0.7);
	float two = UV.x / (low * 2.0) - goes / pow(low * 2.0, 0.7);
	float body = exp(-q * q * 2.2) * 0.25;
	float fine = smoothstep(0.4, 0.15, fwidth(UV.x) / low * turns) * smoothstep(1.0, 0.5, fwidth(q));
	float shape = body;
	if (fine > 0.0) {
		float w = mix(whirl(q, one, lit), whirl(q, two, lit), smoothstep(0.0, 1.0, fract(doubled)));
		shape = mix(body, w + body * 0.15, fine);
	}
	shape *= smoothstep(1.0, 0.8, abs(across));
	// slow, quicker, quick: how its color drifts, the wisps that run through it, and the flicker in those
	float slow = noise(vec2(m * 0.006 - clock * 0.06, 1.0));
	float wisps = noise(vec2(m * 0.045 - clock * speed / meter * 0.045, 4.0));
	float quick = noise(vec2(m * 0.21 - clock * speed / meter * 0.4, 7.0));
	// (what is finer than a picture can show is even)
	wisps = mix(0.5, wisps, smoothstep(0.5, 0.15, fwidth(m * 0.045)));
	quick = mix(0.5, quick, smoothstep(0.5, 0.15, fwidth(m * 0.21)));
	float dim = 0.03 + 0.13 * smoothstep(0.45, 0.9, wisps) * (0.5 + quick) + 0.03 * slow;
	vec3 c = mix(tint * mix(vec3(0.75, 0.85, 1.25), vec3(1.25, 0.85, 1.0), smoothstep(0.3, 0.7, slow)), heart,
		clamp(lit * 1.4 + quick * wisps * 0.35, 0.0, 1.0));
	float ends = smoothstep(0.0, 0.03, COLOR.r) * smoothstep(1.0, 0.97, COLOR.r);
	ALBEDO = c * shape * (dim + lit * 3.0) * ends * bright * thin;
}
