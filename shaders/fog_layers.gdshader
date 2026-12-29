// Fog in layers (src/world/fog_layers.gd): drawn over the whole picture after what is solid, each pixel's line of sight followed
// from the eye to what it meets (the depth buffer; the sky as far as `far_reach`) through every layer it crosses, nearest first,
// its thickness summed in steps along it. A layer lies on its floor (riding the land's heights as far as `follows` says, filling
// a hollow sunk below its region's floor), thins toward its top as `settle` says (Effects.fog_layer's profile), sinks into a deep hole and pools there (FogLayers.sunk), is cut into patches and swirls by
// noise carried on its wind (Effects.FOG_SHAPES' curves), drawn into falling streaks by `fall`, and fades out past its reach -
// round, or square as `edge.x` says - or, where it spills (`edge.y`), pours over that edge and falls, thinning as it goes. IT LIES
// ON THE WORLD (`world_in`): the line of sight is followed in the world as it was built, so the layers go wherever it is moved. It
// is its color in the light it is in, plus its own glow and the light below it (`glow_map`, strongest near its floor), and the
// world's own fog lies between it and the eye. AN EYE INSIDE A LAYER sees it clear near by, thickening over CLEAR of the layer's
// depths: its thickness is what it hides looked straight down through, which looked along a street would close a few
// centimeters off. ITS SWIRLS ROLL (`more.w`): warped by a field drifting its own way and lifted by a swell running along the
// wind. WHAT THE LAYERS HIDE TOGETHER IS NEVER MORE THAN `hide_most`, so a camera near them is never washed white. Its noise is a
// lattice of random numbers read through the filter (one fetch a noise). Every number is the show's clock, never TIME.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

#define MOST 4
// How many of a layer's own depths an eye inside it sees it thicken over.
const float CLEAR = 4.0;

#include "res://shaders/sky_reaches.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler3D lattice : filter_linear, repeat_enable;
uniform float lattice_size = 32.0;
uniform float show_time = 0.0;
uniform int count = 0;
uniform int steps = 20;
uniform float still = 1.0;  // how much keeps to a world that is moving (FogLayers.still_at): 0 all blown off
uniform vec4 band[MOST];    // its floor (m), how high it reaches above it (m), how thick at its thickest (per meter), settle
uniform vec4 cover[MOST];   // patches, a patch's size (m), its swirls' size (m), its shape (Effects.FOG_SHAPES' order)
uniform vec4 way[MOST];     // the wind's way (x, z: a unit), stretch, chaos
uniform vec4 carry[MOST];   // how far its wind has carried it (x, z m), follows, reach (m)
uniform vec4 lean[MOST];    // how far it leans downwind (x, z m across a meter of fall from its top): a shower in a wind
uniform vec3 light_now = vec3(1.0);   // the light falling on them now, where it changes over the show (FogLayers.lit)
uniform vec4 tint[MOST];    // its color in its light (linear), its own glow
uniform vec4 span[MOST];    // the lowest and highest it can be (m), its middle (x, z m)
uniform vec4 more[MOST];    // how much the light below lights it, fall, its region's floor (m), how much its swirls roll
uniform float past[MOST];            // how far from the eye each begins (m): thin at two thirds of it, whole at four
uniform float hide_most = 1.0;       // the most the layers together may hide along a line of sight
uniform vec4 edge[MOST];    // how square its reach is (0 round, 1 a square as wide as twice its reach), how far it spills over it,
                            // how fast it flows outward, and how far from its middle it may be at all (m; 0 anywhere)
// From the world where it stands now to the world as it was built: the layers lie on it and go with it (FogLayers.carried)
uniform mat4 world_in = mat4(1.0);
uniform vec3 down_in = vec3(0.0, -1.0, 0.0);   // the true way down in the world as built: where what pours falls
uniform sampler2D land_map : filter_linear, repeat_disable;
uniform vec4 land_rect = vec4(-1.0, -1.0, 2.0, 2.0);   // where the land's heights lie: x, z, width, depth (m)
uniform float has_land = 0.0;
uniform sampler2D glow_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 glow_rect = vec4(-1.0, -1.0, 2.0, 2.0);
uniform float has_glow = 0.0;
uniform float glow_share = 0.25;     // how much of the light beneath lights a layer at its `lit` 1
uniform vec4 air_fog = vec4(0.0);    // the world's own fog: its color (linear), how thick (per meter)
uniform float far_reach = 60.0;
uniform float pool = 2.5;            // how deep it pools in a deep hole, in its own depths (FogLayers.POOL)
uniform float closed = 0.7;          // how much of its patches' gaps close where it has pooled (FogLayers.CLOSED)
uniform float thinned = 0.07;        // how thick a pool is beside the layer it fell from (FogLayers.THINNED)
uniform float haze = 0.05;           // how much hangs over the pool, up to the rim (FogLayers.HAZE)

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Value noise read from a lattice of random numbers (FogLayers.lattice, LATTICE to a side, repeating): its corners' four
// numbers blended smoothly by the filter, one fetch where hashing would take eight
vec4 fl_noise4(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return texture(lattice, (i + f + 0.5) / lattice_size);
}

float fl_noise(vec3 x) {
	return fl_noise4(x).r;
}

float fl_fbm(vec3 p) {
	return 0.55 * fl_noise(p) + 0.3 * fl_noise4(p * 2.03 + vec3(1.7, 9.2, 3.1)).g + 0.15 * fl_noise4(p * 4.1 + vec3(5.3, 2.8, 7.7)).b;
}

// Effects.fog_activation: how thick the fog is where its lifted noise is v (bare noise n0, for the wisps' ridge)
float fl_activation(float v, float n0, int shape) {
	if (shape == 1) {
		return mix(0.35, 1.0, smoothstep(0.25, 0.8, v));
	} else if (shape == 2) {
		return smoothstep(0.72, 0.96, 1.0 - abs(2.0 * n0 - 1.0) + (v - n0) * 0.5);
	} else if (shape == 3) {
		return smoothstep(0.5, 0.53, v);
	} else if (shape == 4) {
		return smoothstep(0.3, 0.55, v) * (0.5 + 0.5 * cos(v * 30.0));
	}
	return smoothstep(0.44, 0.72, v);
}

float fl_ground(vec2 xz) {
	if (has_land < 0.5) {
		return -1e6;
	}
	return texture(land_map, clamp((xz - land_rect.xy) / land_rect.zw, vec2(0.0), vec2(1.0))).r;
}

// How much of layer i shows at p by its patches and swirls (0..1), `rel` where p is under its wind, `up` how far up it p is,
// `pooled` how much has gathered in a hole there
float fl_look(int i, vec3 p, vec2 rel, float up, float pooled) {
	vec4 c = cover[i];
	vec4 w = way[i];
	float mask = 1.0;
	if (c.x > 0.0) {
		vec3 pp = vec3(rel.x, show_time * 0.01, rel.y) / max(c.y, 0.05);
		pp.xz += w.w * 0.8 * (fl_noise4(pp * 1.7 + vec3(2.0)).ga - 0.5);
		float pn = fl_noise4(pp).b * 0.65 + fl_noise4(pp * 2.3 + vec3(4.2)).a * 0.35;
		// (what has gathered in a hole has closed up)
		float cut = mix(0.22, 0.68, c.x) * (1.0 - closed * pooled);
		mask = smoothstep(cut - 0.1, cut + 0.1, pn);
		if (mask <= 0.001) {
			return 0.0;
		}
	}
	// its swirls: along the wind and across it, drawn out along it by stretch and downward into falling streaks by fall
	float fall = more[i].y;
	float y = (p.y + show_time * fall * 0.35) / (1.0 + 7.0 * fall);
	vec3 q = vec3(dot(rel, w.xy) / (1.0 + 3.0 * w.z), y, dot(rel, vec2(-w.y, w.x))) / max(c.z, 0.01);
	q += vec3(0.0, -show_time * 0.02, 0.0) / max(c.z, 0.01);
	if (w.w > 0.0) {
		q += w.w * 1.6 * (fl_noise4(q * 0.37 + vec3(3.3, 5.7, 9.1)).rgb - 0.5);
	}
	// rolling: the swirls warped by a field that drifts its own way, and lifted and dropped by a swell running along the wind, so a
	// bank churns and rolls over as it goes
	float roll = more[i].w;
	if (roll > 0.0) {
		float ph = show_time * (0.05 + 0.1 * roll);
		q += roll * 1.3 * (fl_noise4(q * 0.42 + vec3(ph, -ph * 0.6, ph * 0.3)).rgb - 0.5);
		q.y += roll * 0.6 * sin(q.x * 0.7 + q.z * 0.23 - show_time * (0.15 + 0.35 * roll));
	}
	float n = fl_fbm(q);
	float act = fl_activation(n + 0.15 * (1.0 - clamp(up, 0.0, 1.0)), n, int(c.w));
	return mask * act;
}


// fl_look as the layer flows: where it flows outward (`edge` z, patch widths a second) its swirls run out from its middle every way, two looks
// each going out a patch's width and blended so neither is seen to start again; else as its wind carries it
float fl_flow(int i, vec3 p, vec2 rel, float up, float pooled) {
	float speed = edge[i].z;
	if (speed <= 0.0) {
		return fl_look(i, p, rel, up, pooled);
	}
	vec2 off = p.xz - span[i].zw;
	vec2 out_way = off / max(length(off), 1e-3);
	// (it curls as it goes: the way out turned by a slow field of its own, so it whorls)
	float curl = (fl_noise4(vec3(p.xz / max(cover[i].y * 4.0, 0.05), show_time * 0.01)).g - 0.5) * 2.4;
	out_way = vec2(out_way.x * cos(curl) - out_way.y * sin(curl), out_way.x * sin(curl) + out_way.y * cos(curl));
	float run = max(cover[i].y, 0.05) * 2.0;
	float ph = fract(show_time * speed * 0.5);
	float ph2 = fract(ph + 0.5);
	float w1 = 1.0 - abs(2.0 * ph - 1.0);
	return w1 * fl_look(i, p, rel - out_way * ph * run, up, pooled)
		+ (1.0 - w1) * fl_look(i, p, rel - out_way * ph2 * run, up, pooled);
}

// Layer i's thickness at p (per meter), and how far up it p is (0 its floor, 1 its top)
float fl_thick(int i, vec3 p, out float up) {
	up = 0.0;
	float g = fl_ground(p.xz);
	if (p.y < g) {
		return 0.0;
	}
	vec4 b = band[i];
	vec4 k = carry[i];
	float floor_y = b.x + k.z * max(g, 0.0);
	// past its reach: gone, or, where it spills, poured over the edge and falling, spreading and thinning as it goes
	vec2 off = p.xz - span[i].zw;
	float out_by = mix(length(off), max(abs(off.x), abs(off.y)), edge[i].x) - k.w;
	float spill = edge[i].y;
	float reach = 1.0;
	bool poured = spill > 0.0 && out_by > 0.0;
	if (spill > 0.0 && !poured) {
		// (on what it lies on, as much as that faces up: turned over, it falls away)
		reach = smoothstep(0.1, 0.7, -down_in.y);
	} else if (!(spill > 0.0)) {
		reach = 1.0 - smoothstep(k.w * 0.7, k.w, out_by + k.w);
	}
	if (poured) {
		// (past its edge it is the same fog carried over: what rolls off the rim falls the true way down (`down_in`), its own
		// swirls sliding over the edge and down, curling aside in tendrils, and gone within a lid's height or two)
		vec2 to_rim = edge[i].x > 0.5 ? clamp(off, vec2(-k.w), vec2(k.w)) : off * min(1.0, k.w / max(length(off), 1e-4));
		vec3 from_rim = vec3(span[i].z + to_rim.x, b.x + b.y * 0.5, span[i].w + to_rim.y);
		float tall_by = max(b.y, 1e-3);
		float patch_by = max(cover[i].y, tall_by);
		float fell = max(dot(p - from_rim, down_in), 0.0);
		vec3 across1 = normalize(cross(down_in, abs(down_in.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
		vec3 across2 = cross(down_in, across1);
		vec2 sway = (fl_noise4(vec3(p.xz / patch_by, fell / patch_by - show_time * 0.05)).rg - 0.5) * 2.0;
		vec3 pw = p + (across1 * sway.x + across2 * sway.y) * fell * 0.6;
		vec3 rel3 = pw - from_rim;
		float fallen = dot(rel3, down_in);
		float lat = length(rel3 - down_in * fallen);
		float wide = tall_by * 1.5 + max(fallen, 0.0) * 0.7;
		// (it spills only where a stretch of the rim is spilling, the stretches wandering along it: clear air between)
		vec2 rim_at = span[i].zw + to_rim;
		float spilling = smoothstep(0.42, 0.66, fl_noise4(vec3(rim_at / patch_by * 0.8, show_time * 0.03) * 2.0).b);
		float lay_p = spilling * smoothstep(-tall_by * 0.1, 0.0, fallen) * exp(-max(fallen, 0.0) / (tall_by * 0.6))
			* (1.0 - smoothstep(wide * 0.4, wide, lat));
		if (lay_p <= 0.001) {
			return 0.0;
		}
		up = 0.5;
		// (read off the lid: the fallen point taken back up onto it and out past the rim, so the swirls run on over the edge)
		vec2 out_dir = length(off - to_rim) > 1e-4 ? normalize(off - to_rim) : vec2(0.0);
		vec3 q = pw - down_in * fallen;
		q.xz += out_dir * (max(fallen, 0.0) - show_time * tall_by * 0.3);
		// (each depth it has fallen to is torn a different way, so it breaks into curls and never hangs in streaks)
		q.xz += (fl_noise4(vec3(p.xz / patch_by, max(fallen, 0.0) / tall_by * 0.6 - show_time * 0.08)).ba - 0.5) * patch_by * 1.5;
		float seen = fl_flow(i, q, q.xz - k.xy, 0.5, 0.0);
		// (gone before the edge of what it is marched over, never cut off there)
		float half_ = edge[i].w;
		float boxed = half_ > 0.0 ? 1.0 - smoothstep(half_ * 0.75, half_, max(abs(p.x - span[i].z), abs(p.z - span[i].w))) : 1.0;
		return b.z * lay_p * seen * boxed;
	}
	// a hole: how far the layer sinks into it (FogLayers.sunk), as much as it lies on the land and is not falling
	float tall = max(b.y, 0.005);
	float hollow = has_land > 0.5 && !poured ? max(more[i].z - g, 0.0) : 0.0;
	float lies = 1.0 - smoothstep(0.0, tall, b.x - more[i].z);
	float sunk = (hollow - pool * tall * (1.0 - exp(-hollow / (pool * tall)))) * lies * (1.0 - more[i].y);
	float rim = floor_y + tall;
	float pooled = smoothstep(0.0, tall, sunk);
	floor_y -= sunk;
	up = (p.y - floor_y) / tall;
	if (up > 1.0 && (sunk <= 0.0 || p.y > rim)) {
		return 0.0;
	}
	// below its floor it fills a hollow sunk under its region's floor down to the ground (land falling away), and nothing else:
	// with no land, nothing
	// (a layer hung over the land fills nothing under it but with what falls from it)
	float lay = up < 0.0 ? (p.y < more[i].z && !poured && has_land > 0.5 ? max(lies, more[i].y) : 0.0)
		: (1.0 - smoothstep((1.0 - b.w) / 1.2, 1.0, up)) * exp(-5.0 * max(b.w - 0.7, 0.0) / 0.3 * up);
	lay *= mix(1.0, thinned, pooled);
	// what hangs in a hole over its pool, gone at the rim
	lay += haze * tall * pooled / (hollow + tall) * smoothstep(0.0, 1.0, up)
		* (1.0 - smoothstep(rim - sunk * 0.5, rim, p.y));
	if (lay * reach <= 0.001) {
		return 0.0;
	}
	vec2 rel = p.xz - k.xy - lean[i].xy * (floor_y + b.y - p.y);
	return b.z * lay * reach * fl_flow(i, p, rel, up, pooled);
}

// Where a line of sight from ro along rd crosses layer i's heights, between the eye and dist: (enter, leave)
vec2 fl_span(int i, vec3 ro, vec3 rd, float dist) {
	float lo = span[i].x;
	float hi = span[i].y;
	if (abs(rd.y) < 1e-5) {
		return (ro.y >= lo && ro.y <= hi) ? vec2(0.0, dist) : vec2(1.0, 0.0);
	}
	float ta = (lo - ro.y) / rd.y;
	float tb = (hi - ro.y) / rd.y;
	vec2 out_ = vec2(max(min(ta, tb), 0.0), min(max(ta, tb), dist));
	// (one that keeps to its reach and what pours off it is marched only across that, its steps the shorter)
	float half_ = edge[i].w;
	if (half_ > 0.0) {
		vec2 inv = 1.0 / max(abs(rd.xz), vec2(1e-6)) * sign(rd.xz + vec2(1e-9));
		vec2 t0 = (span[i].zw - half_ - ro.xz) * inv;
		vec2 t1 = (span[i].zw + half_ - ro.xz) * inv;
		vec2 near_ = min(t0, t1);
		vec2 far_ = max(t0, t1);
		out_.x = max(out_.x, max(near_.x, near_.y));
		out_.y = min(out_.y, min(far_.x, far_.y));
	}
	return out_;
}

void fragment() {
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	v.xyz /= v.w;
	vec3 ro = (world_in * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	vec3 hit = (world_in * (INV_VIEW_MATRIX * vec4(v.xyz, 1.0))).xyz;
	vec3 rd = normalize(hit - ro);
	float dist = depth <= 0.0 ? far_reach : min(length(hit - ro), far_reach);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec2 spans[MOST];
	for (int i = 0; i < MOST; i++) {
		spans[i] = i < count ? fl_span(i, ro, rd, dist) : vec2(1.0, 0.0);
		spans[i].x = max(spans[i].x, past[i] * 0.66);
	}
	float trans = 1.0;
	vec3 col = vec3(0.0);
	int done = 0;
	for (int n = 0; n < MOST; n++) {
		// the nearest layer not yet crossed
		int at = -1;
		for (int i = 0; i < MOST; i++) {
			if ((done & (1 << i)) == 0 && spans[i].y > spans[i].x && (at < 0 || spans[i].x < spans[at].x)) {
				at = i;
			}
		}
		if (at < 0 || trans < 0.01) {
			break;
		}
		done |= 1 << at;
		float t0 = spans[at].x;
		// as many steps as its depth is crossed, at least a few: a thin layer looked down through takes few
		float seg = spans[at].y - t0;
		int n_steps = clamp(int(ceil(seg / max(band[at].y * 0.35, 0.005))), 4, steps);
		// (over land that rises and falls a layer lying on it is a thin skin at the end of a long line: the steps close up toward it)
		float close = mix(1.0, 4.0, smoothstep(4.0, 14.0, seg / max(band[at].y, 0.001)));
		// (one that pours is no skin but a curtain meters deep: steps spread evenly over it, more of them, so none falls between)
		if (edge[at].y > 0.0) {
			n_steps = clamp(int(ceil(seg / max(band[at].y * 0.5, 0.005))), 8, steps * 6);
			close = 1.0;
		}
		// an eye inside it: clear near by
		float clear = (ro.y >= span[at].x && ro.y <= span[at].y) ? CLEAR * band[at].y : 0.0;
		for (int s = 0; s < n_steps; s++) {
			float from = 1.0 - pow(1.0 - float(s) / float(n_steps), close);
			float dt = (1.0 - pow(1.0 - float(s + 1) / float(n_steps), close) - from) * seg;
			float t = t0 + from * seg + jitter * dt;
			vec3 p = ro + rd * t;
			float up;
			float d = fl_thick(at, p, up) * still;
			if (clear > 0.0) {
				d *= smoothstep(0.0, clear, t);
			}
			if (past[at] > 0.0) {
				d *= smoothstep(past[at] * 0.66, past[at] * 1.34, t);
			}
			if (d <= 0.0) {
				continue;
			}
			float a = 1.0 - exp(-d * dt);
			// (what the sky lights fails in a deep the sky does not reach)
			float sky = sky_reaches(p.y);
			vec3 c = tint[at].rgb * light_now * (sky + tint[at].a);
			if (has_glow > 0.5) {
				vec3 g = texture(glow_map, clamp((p.xz - glow_rect.xy) / glow_rect.zw, vec2(0.0), vec2(1.0))).rgb;
				c += g * more[at].x * glow_share * exp(-1.6 * max(up, 0.0));
			}
			c = mix(air_fog.rgb * sky, c, exp(-air_fog.a * t));
			col += trans * a * c;
			trans *= 1.0 - a;
			if (trans < 0.01) {
				break;
			}
		}
	}
	// what it hid, no more than the most it may: its color the same, what is behind it showing through
	float hidden = 1.0 - trans;
	ALPHA = min(hidden, hide_most);
	ALBEDO = col / max(hidden, 0.0001);
}
