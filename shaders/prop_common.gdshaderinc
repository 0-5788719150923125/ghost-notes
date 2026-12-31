// What every modeled thing's surface shares (see src/world/props.gd): noise in the thing's own
// space, relief without tangents, the ORNAMENT - a motif laid out round a part, worked in as
// relief, paint or inlay - and what the PLAY OF LIGHT needs. Included by prop.gdshader,
// prop_glass.gdshader and prop_lens.gdshader.

// Props.ORNAMENTS: 0 none, 1 bands, 2 flutes, 3 dots, 4 stars, 5 moons, 6 zigzag, 7 scales,
// 8 spiral, 9 lattice, 10 hammered, 11 an ornament of its own (own_ornament, written by an agent)
// A thing worn by a figure (FigureWear.riding): its surface read where each point is at rest (CUSTOM0's xyz), not where the
// skeleton moved it, so its grain stays on it
uniform bool rest_space = false;
// ...and one that hangs from it (a skirt) is pushed out over the limbs moving into it, as the figure's own shader does it
#include "res://shaders/figure_drape.gdshaderinc"
#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/handed_over.gdshaderinc"
#include "res://shaders/rich.gdshaderinc"
uniform int orn = 0;
uniform float orn_count = 8.0;
uniform float orn_depth = 0.5;
uniform vec3 orn_color : source_color = vec3(0.8, 0.62, 0.25);
uniform float orn_paint = 0.0;
uniform vec2 orn_zone = vec2(0.0, 1.0);
uniform vec2 dims = vec2(20.0, 10.0);      // the part's girth and height, centimeters
uniform float grain = 1.0;                 // the material's pattern size, centimeters
uniform float seed = 0.0;
// Several parts of one material drawn as one mesh (TieredProps.merged): each point's own `seed` and `dims` are its CUSTOM1.
// Read everywhere as `part_own` (the seed, the girth, the height), never by the uniforms' names.
uniform bool merged = false;
varying flat vec3 part_own;
// Props.PLAYS: 0 none, 1 silk, 2 flash, 3 fire, 4 glitter, 5 rainbow, 6 glow, 7 coated
uniform int play = 0;
// a crystal's banding or a stone's veins curve round in rings (agate, malachite)
uniform float rings = 0.0;
// THE SURFACE (Props.TEXTURES): 0 none, 1 grit, 2 pitted, 3 cracked, 4 chipped, 5 fibers, 6 brushed, 7 lumpy, 8 granular,
// 9 pebbled, 10 bricks, 11 tiles, 12 planks, 13 rough, 14 crumbled, 15 a texture of its own (own_texture, written by an agent), 24 coins, 25 meander - how strong it is (0..1),
// its features' size (centimeters) and its relief at the full (meters); and how unevenly the material is polished (0..1)
uniform int tex = 0;
uniform float tex_depth = 0.0;
uniform float tex_size = 0.2;
uniform float tex_relief = 0.0;
uniform float mottle = 0.0;
// How weathered it is: bleached and stained in broad patches, streaked, damp at its foot (0 new)
uniform float weather = 0.0;
// How far it has decayed and is crumbling away: grain finer the nearer it is seen, browned rot, holes and ragged bites (0 whole)
uniform float crumble = 0.0;
// Odd stones in a wall laid of them (bricks, rubble, ashlar): how many of them are another's color, and which two
uniform float odd_share = 0.0;
uniform vec3 odd_a : source_color = vec3(0.4);
uniform vec3 odd_b : source_color = vec3(0.1);

// Drawn as one of many copies in a MultiMesh (InstancedProps): each copy's own numbers are its INSTANCE_CUSTOM - its tint, a
// whole number 0xRRGGBB in sRGB multiplied into its colors; its light of its own, over all of it; its own number (0..1), which its
// patterns and copies vary by; and how brightly the parts built to shine of their own shine (1 as built)
uniform bool instanced = false;
// ...ALL ITS COPIES, AS THE SCENE HAS THEM NOW (DistributedPart, CityLights): how strongly their own light shines (a share, the
// Environment card's light); how many of them flicker (x, a share drawn by each copy's own number), how deep (y), how fast (z,
// Hz) at show time (w, s); and lit windows on their upright faces - how many lit (x), a floor's height and a window's width (y,
// z, meters), how many warm (w) - and how brightly they shine.
uniform float copy_glow = 1.0;
uniform vec4 copy_flicker = vec4(0.0);
uniform vec4 copy_windows = vec4(0.0);
uniform float copy_window_glow = 2.0;
// ...and how near the eye comes before they are gone (meters, all there at twice that): the building's own are seen by then
uniform float copy_windows_from = 0.0;

// Cloth ([HungCloth]), in a shader that is told of the show's moment (`CLOTH`, show_state.gdshaderinc before this): its numbers, the
// way it faces, and whether its ground is bent through space (cloth_wind.gdshaderinc). It is held at its copy's CUSTOM0
#ifdef CLOTH
#include "res://shaders/cloth_wind.gdshaderinc"
#include "res://shaders/wanders.gdshaderinc"
// Whether it is a wing of a thing that wanders
uniform bool wing = false;
// A bell ([method InstancedProps.hang]): where it hangs from, and whether it is one.
uniform vec4 hung = vec4(0.0);
uniform vec4 cloth = vec4(0.0);
uniform vec4 cloth_face = vec4(0.0, 0.0, 1.0, 0.0);
uniform bool cloth_turned = false;
// A creature's part that beats as it goes ([PropBody]): 0 none, 1 it flaps (a wing, a fin, a flipper), 2 it sweeps (a tail, an
// arm); how many times a second and how far either way (radians); where this mesh stands in its prop, and the prop's middle it
// swings about.
uniform int beat_part = 0;
uniform vec2 beats = vec2(0.0);
uniform mat4 beat_inner = mat4(1.0);
uniform vec3 beat_hinge = vec3(0.0);
// A creature that swims with the whole of its body ([PropBody.sways], [PropBody.bent]): the wave's phase, how deep it is, how far the body
// bends into its turn (radians) and how long it is (in its prop's own meters; 0: it does not); its nose's z and its middle's x. What
// hangs from it ([PropBody.dangled]): from where (w 1: this part does), its end, how far that is left behind, and how far its limber
// end is beside that (w: how far its arch is turned about itself, radians).
uniform vec4 swims = vec4(0.0);
uniform vec2 swims_from = vec2(0.0);
uniform vec4 dangles_from = vec4(0.0);
uniform vec3 dangles_to = vec3(0.0);
uniform vec3 dangles_by = vec3(0.0);
uniform vec4 dangles_end = vec4(0.0);
// A frill of it ([PropBody]'s RIPPLES: a fin made as a loft that begins and ends at its root, its free edge at half round its
// outline): waves run down it, deepest at that edge - their phase, how deep (m), how many radians of them there are along it, 1 for
// on - to which side they go (x, y; z the height of its root), and how one at its side sculls about that root: how far out it is from
// the middle (m), how far it swings (radians), and the phase.
uniform vec4 ripples = vec4(0.0);
uniform vec3 ripples_to = vec3(1.0, 0.0, 0.0);
uniform vec3 sculls = vec3(0.0);

void rippled(inout vec3 p, inout vec3 n, vec2 at, float mid) {
	float outward = 1.0 - abs(clamp(at.x, 0.0, 1.0) * 2.0 - 1.0);
	float ph = ripples.x - at.y * ripples.z - outward * 1.3;
	float deep = ripples.y * pow(outward, 1.5);
	p.xy += ripples_to.xy * deep * (sin(ph) + 0.35 * sin(ph * 1.63 + 1.7));
	if (sculls.y != 0.0) {
		float side = sign(p.x - mid);
		float off = abs(p.x - mid) - sculls.x;
		float ba = sculls.y * sin(sculls.z + side * 0.8) * side;
		mat2 bm = mat2(vec2(cos(ba), sin(ba)), vec2(-sin(ba), cos(ba)));
		vec2 q = bm * vec2(max(off, 0.0) * side, p.y - ripples_to.z);
		p.xy = vec2(mid + side * (sculls.x + min(off, 0.0)) + q.x, q.y + ripples_to.z);
		n.xy = bm * n.xy;
	}
}

vec3 turned_about(vec3 v, vec3 axis, float by) {
	return v * cos(by) + cross(axis, v) * sin(by) + axis * dot(axis, v) * (1.0 - cos(by));
}

// `share` of the turn that leaves what is `along` from `from` behind by `by`.
void left_behind(inout vec3 p, inout vec3 n, vec3 from, vec3 along, vec3 by, float share) {
	vec3 axis = cross(along, by);
	float far = length(axis) / max(dot(along, along), 1e-12);
	if (far < 1e-6) {
		return;
	}
	axis = normalize(axis);
	float turn = 0.8 * tanh(far / 0.8) * share;
	p = from + turned_about(p - from, axis, turn);
	n = turned_about(n, axis, turn);
}

void dangled(inout vec3 p, inout vec3 n) {
	if (dangles_from.w < 0.5) {
		return;
	}
	vec3 from = dangles_from.xyz;
	vec3 along = dangles_to - from;
	float long2 = max(dot(along, along), 1e-12);
	float q = clamp(dot(p - from, along) / long2, 0.0, 1.0);
	float turn = dangles_end.w * q;
	p = from + turned_about(p - from, along / sqrt(long2), turn);
	n = turned_about(n, along / sqrt(long2), turn);
	float end = clamp(q * 2.0 - 1.0, 0.0, 1.0);
	left_behind(p, n, from + along * 0.5, along * 0.5, dangles_end.xyz, end * end);
	left_behind(p, n, from, along, dangles_by, q * (3.0 - q) * 0.5);
}

// The bars its fins lay themselves back from ([PropBody.laid_back]), in its prop's own space: from (w half as thick as it is) and to
// (w 1: there is one); and the middle of its body, across and up (z 1: this mesh is a fin).
uniform vec4 bars_from[2];
uniform vec4 bars_to[2];
uniform vec3 bars_mid = vec3(0.0);

vec3 laid_back(vec3 p, vec3 a, vec3 b, float thick) {
	vec2 rel = p.xy - bars_mid.xy;
	float far = length(rel);
	vec3 goes = normalize(b - a);
	vec3 from = vec3(bars_mid.xy, p.z);
	vec3 way = vec3(rel, 0.0) / max(far, 1e-6);
	float alike = dot(way, goes);
	if (far < 1e-5 || alike * alike > 0.999) {
		return p;
	}
	float s = clamp((dot(from - a, goes) - alike * dot(from - a, way)) / (1.0 - alike * alike), 0.0, distance(a, b));
	vec3 on = a + goes * s;
	float t = dot(on - from, way);
	if (t <= 0.0) {
		return p;
	}
	float near = 1.0 - smoothstep(thick, thick + swims.w * 0.16, distance(from + way * t, on));
	float soft = swims.w * 0.02;
	float past = min(soft * log(1.0 + exp(min((far - t + thick + swims.w * 0.06) / soft, 40.0))), far) * near;
	return from + way * (far - past) - vec3(0.0, 0.0, past * 0.92);
}

void swum(inout vec3 p, inout vec3 n) {
	float u = (swims_from.x - p.z) / swims.w;
	float ph = swims.x - 0.95 * 6.2831853 * u;
	float deep = 0.02 - 0.06 * u + 0.135 * u * u;
	float off = deep * sin(ph) * swims.y + swims.z * (u - 0.35) * (u - 0.35) * 0.5;
	float leans = ((-0.06 + 0.27 * u) * sin(ph) - deep * 0.95 * 6.2831853 * cos(ph)) * swims.y + swims.z * (u - 0.35);
	float yaw = atan(-leans);
	float x = p.x - swims_from.y;
	p = vec3(swims_from.y + off * swims.w + x * cos(yaw), p.y, p.z - x * sin(yaw));
	n = vec3(n.x * cos(yaw) + n.z * sin(yaw), n.y, n.z * cos(yaw) - n.x * sin(yaw));
}
// A soft body ([PropBody], `soft`): how soft it is (0: it swims as `swum` has it), the phase its slow swelling and the drift of its arms go
// by, and the height of its middle. Its fore part goes straight and barely sways, swelling and drawing in as it breathes; the wave
// grows down its length and goes up and down as well as across, and past its middle its arms trail apart and together, each in its own time.
uniform vec3 softness = vec3(0.0);

void softened(inout vec3 p, inout vec3 n) {
	float u = (swims_from.x - p.z) / swims.w;
	vec2 mid = vec2(swims_from.y, softness.z);
	vec2 r = p.xy - mid;
	float slow = softness.y;
	float fore = 1.0 - smoothstep(0.24, 0.42, u);
	float arms = smoothstep(0.3, 1.0, u);
	// (which arm it is, by the side of the body it is on: with no seam, so none is cut in two)
	vec2 side = r / (length(r) + 0.012 * swims.w);
	float own = side.x * 2.3 + side.y * 3.9;
	float breath = 0.5 + 0.5 * sin(slow * 1.9 - u * 3.0);
	r *= 1.0 + softness.x * (0.13 * fore * (breath * breath - 0.4) + 0.55 * arms * sin(slow * 0.83 - u * 2.4 + own * 0.6));
	vec2 trail = vec2(sin(slow * 1.07 + own * 1.9 - u * 7.0), sin(slow * 0.91 - own * 2.3 - u * 6.1)) * arms * arms * 0.030 * softness.x * swims.w;
	float ph = swims.x - 1.05 * 6.2831853 * u;
	float grows = max(u - 0.12, 0.0);
	float deep = (0.006 + 0.085 * grows * sqrt(grows)) * swims.y;
	vec2 off = vec2(sin(ph), 0.7 * sin(ph * 0.61 + 1.3)) * deep;
	vec2 leans = vec2(cos(ph), 0.43 * cos(ph * 0.61 + 1.3)) * deep * -6.6;
	float bend = swims.z * (u - 0.35);
	off.x += bend * (u - 0.35) * 0.5;
	leans.x += bend;
	p = vec3(mid + r + trail + off * swims.w, p.z);
	n = normalize(n + vec3(0.0, 0.0, dot(n.xy, leans)));
}
// Whether a copy gives way where the show says what stands gives way (show_state.gdshaderinc pixel 7: a vignette's place): a
// vignette's own things never do.
uniform bool gives_way = true;
#endif

varying vec3 opos;          // the thing's own space, in pattern units
varying vec3 cpos;          // ...in centimeters
varying vec3 lpos;          // ...in centimeters from the middle of its own copy (Props.Tris.placed)
varying flat float tag;     // the copy's own number, 0..1
varying vec3 onrm;          // the surface's facing in the thing's own space
varying flat vec3 inst_tint;    // an instanced copy's tint (linear), white for one drawn alone
// (two in one: a shader has 32 varyings at most, and prop.gdshader has them all)
varying flat vec2 inst_shines;
#define inst_glow inst_shines.x // ...its light of its own, 0 for one drawn alone
#define inst_lit inst_shines.y  // ...how brightly its shining parts shine, 1 for one drawn alone
varying flat float inst_own;    // ...its own number, 0 for one drawn alone
varying vec3 inst_wpos;         // ...where it is in the world (meters), for its windows
varying vec3 inst_wnrm;         // ...the way it faces there
// What a surface's texture is laid in: the thing's own centimeters - and on a copy stretched its own way, those as it stands, so
// its stones keep their shape on a long wall and a narrow one and are as many up it as it was made with
varying vec3 spos;
varying vec3 snrm;              // ...the way it faces there
varying flat float stall;       // ...and how many times as tall as it was made the copy is

// A BRUSH'S HAIRS (Bristles, a `tuft`): their root and the way they run (the mesh's own space), how long they are (meters,
// 0: not hairs), and how they bend now - where their tips are pulled to (meters) and how far they splay - each vertex as far
// as it is up its hair (UV2's x). WorkPaint sets the bend from show time.
uniform vec3 bristle_root = vec3(0.0);
uniform vec3 bristle_axis = vec3(0.0, 1.0, 0.0);
uniform float bristle_len = 0.0;
uniform vec3 bristle_bend = vec3(0.0);
uniform float bristle_splay = 0.0;
// ...LAID ON A LEVEL SURFACE they are pressed down onto (Bristles.laid): the share of each lying along it and the angle its arc turns
// through to meet it - bowed the way bristle_bend points; none (y 0), bent as bristle_bend says. (Bristles.LAID_MOST)
uniform vec2 bristle_lay = vec2(0.0);
// ...NOT ALL AT ONCE (SweptTool.Drawn.bend): each hair as far toward the bend the slowest of them has (the _late ones) as its share of
// bristle_stagger, by the hair's own number - so some move before others as a stroke turns back. 0: all as one.
uniform float bristle_stagger = 0.0;
uniform vec3 bristle_bend_late = vec3(0.0);
uniform float bristle_splay_late = 0.0;
uniform vec2 bristle_lay_late = vec2(0.0);
const float BRISTLE_LAID_MOST = 0.6;
// (Bristles.CORE_IN, CORE_DOWN, CORE_WET)
const float BRISTLE_CORE_IN = 1.0;
const float BRISTLE_CORE_DOWN = 1.0;
const float BRISTLE_CORE_WET = 0.45;
// how much wider a sponge squeezed in the hand bulges for how much thinner it is (mostly air, it gives little back), and how much
// thicker its ends swell as the foam is pushed out from under the fingers
const float SQUEEZE_BULGE = 0.15;
const float SQUEEZE_EDGE_SWELL = 0.12;
// A SPONGE GIVES where it is pressed: the way it is pressed (the mesh's space) and how far, a share of its depth; its middle
uniform vec4 squash = vec4(0.0);
uniform vec3 squash_at = vec3(0.0);
// ...SQUEEZED IN THE HAND, its broad faces pressed together about its middle (squash_at): the way across them (the mesh's space) and
// how much thinner it is, 0-1 - both sides in, then back out to its own shape, never longer than it is (WorkPaint._squeeze_of)
uniform vec4 squeeze = vec4(0.0);
// ...PINCHED by a finger and thumb, not pressed between two palms: how far from its middle the press reaches (the mesh's space; 0, all
// of it alike)
uniform float squeeze_reach = 0.0;
// a surface it is pressed onto (its own space): its normal toward it and how far along that the surface is; how far the deepest
// of it went past it, the band over it that gives and how far it spreads; the deepest of it (WorkPaint._flat_on)
uniform vec4 flat_on = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec3 flat_by = vec3(0.0);
uniform vec3 flat_at = vec3(0.0);
// (spread out from the deepest point as from a disc this wide, never from a point)
const float FLAT_CORE = 0.004;
// LAID OVER A POT'S MOUTH TOO NARROW FOR IT AND PUSHED DOWN IN ITS MIDDLE (WorkPaint._drape_on; the user, 2026-11-08: "You would expected
// it dabbed flat: resting on both sides of the container, and compressed/pushed from the middle, into the container. It would bend in the
// middle"): the way up (its own space) and how high its face is along it; the mouth's middle (its own space) and how wide it is inside its
// wall (0: not laid over one); how far its face's middle is pushed down, how much further its back is pressed in under the finger, how
// thick it is along the way up, and how wide the finger presses (a share of the mouth). What rests on the rim, outside the mouth, stays.
uniform vec4 drape_on = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 drape_at = vec4(0.0);
uniform vec4 drape_by = vec4(0.0);
// PRESSED ONTO A SKIN, A PAD OR A SPONGE TAKES ITS SHAPE (WorkPaint._press_on and press_lands - the same arithmetic): what stands
// over the skin, its heights along the skin's front every cell (meters; far under where nothing is); where its first cell is, how wide a
// cell is (0: not on a skin) and how far its face sags into a hollow; this mesh's space into the front's and back; where its face is
// and the way up from it toward the hand (the front's space); and that way up in this mesh's own space
uniform sampler2D press_z : filter_nearest, repeat_disable;
uniform vec4 press_cells = vec4(0.0);
uniform mat4 press_in = mat4(1.0);
uniform mat4 press_out = mat4(1.0);
uniform vec3 press_tip = vec3(0.0);
uniform vec3 press_up = vec3(0.0, 0.0, 1.0);
uniform vec3 press_up_own = vec3(0.0, 1.0, 0.0);
// (WorkPaint.PRESS_SOFT, PRESS_LIFT, PRESS_THIN, PRESS_REACH)
const float PRESS_SOFT = 0.0003;
const float PRESS_LIFT = 0.0002;
const float PRESS_THIN = 0.3;
const float PRESS_REACH = 0.008;
// A SURFACE PAINTED (WorkPaint): where each point is on its skin, seen from its front - across and down, 0-1 - and how far
// it faces that front
uniform bool skinned = false;
uniform vec4 skin_u = vec4(0.0);
uniform vec4 skin_v = vec4(0.0);
uniform vec3 skin_side = vec3(0.0, 0.0, 1.0);
// How much of the whole thing is seen (0 to 1): one fading in or out goes a pixel at a time, in a fixed scatter; one that rises
// is whole and grows up out of its foot instead, each copy at a moment of its own ([VignettesDrawn])
uniform float faded_in = 1.0;
uniform bool rises = false;
varying vec3 skin_at;

// The skin's height under (x, y) of its front (WorkPaint._front_z): between its cells, and where a cell meets its rim as high as it
// stands; far under it off the skin
float press_height(vec2 xy) {
	ivec2 n = textureSize(press_z, 0);
	vec2 f = (xy - press_cells.xy) / press_cells.z;
	if (f.x < 0.0 || f.y < 0.0 || f.x > float(n.x - 1) || f.y > float(n.y - 1)) {
		return -1.0;
	}
	ivec2 ij = min(ivec2(f), n - ivec2(2));
	float z00 = texelFetch(press_z, ij, 0).r;
	float z10 = texelFetch(press_z, ij + ivec2(1, 0), 0).r;
	float z01 = texelFetch(press_z, ij + ivec2(0, 1), 0).r;
	float z11 = texelFetch(press_z, ij + ivec2(1, 1), 0).r;
	float hi = max(max(z00, z10), max(z01, z11));
	if (min(min(z00, z10), min(z01, z11)) < -0.5) {
		return hi;
	}
	vec2 a = f - vec2(ij);
	return mix(mix(z00, z10, a.x), mix(z01, z11, a.x), a.y);
}

// How high a bit of it [fs] over the skin is drawn (WorkPaint.press_lands): its face, sagged into what hollow is near it, laid on
// whatever it would go into; its back kept its own share of its depth over it
float press_lands(float fs, float zf, float back, float sag) {
	float g = fs - sag * (1.0 - back) * (1.0 - smoothstep(0.0, PRESS_REACH, fs));
	float h = g - PRESS_LIFT < PRESS_SOFT * 20.0 ? PRESS_LIFT + PRESS_SOFT * log(1.0 + exp((g - PRESS_LIFT) / PRESS_SOFT)) : g;
	return max(h, PRESS_THIN * zf * back);
}

// A copy's light as it flickers now ([member copy_flicker]): 1 for one that does not. Mostly on, now and then dipping or cutting
// out, each on a clock of its own.
float copy_flickered(float own_n) {
	if (copy_flicker.x <= 0.0 || fract(own_n * 113.17 + 0.31) >= copy_flicker.x)
		return 1.0;
	float ph = copy_flicker.w * copy_flicker.z * (0.6 + 0.8 * fract(own_n * 41.3)) + own_n * 97.0;
	int k = int(floor(ph));
	uint salt = floatBitsToUint(own_n);
	float a = lcell(k, 0, salt);
	float b = lcell(k + 1, 0, salt);
	float s = mix(a, b, smoothstep(0.0, 1.0, fract(ph)));
	return 1.0 - copy_flicker.y * smoothstep(0.5, 0.95, s);
}

// The light of a copy's lit windows here ([member copy_windows]): a grid of floors and windows on its upright faces, a few lit by
// each window's own number, whole floors dark now and then, warm or cool. None on a copy drawn alone, a roof or a floor; `off` is how far from the eye it is (meters).
// A window under a few pixels is not told apart: it gives way to the wall's even glow (as many lit, as warm, a pane's share of the
// wall), so a far face is washed with its windows' light, never pricked with single pixels.
vec3 copy_window_light(float own, float off) {
	if (!instanced || copy_windows.x <= 0.0 || abs(inst_wnrm.y) > 0.35 || off < copy_windows_from)
		return vec3(0.0);
	vec2 along = normalize(vec2(-inst_wnrm.z, inst_wnrm.x) + vec2(1e-5));
	vec2 at = vec2(dot(inst_wpos.xz, along) / max(copy_windows.z, 0.001), inst_wpos.y / max(copy_windows.y, 0.001));
	vec2 per_px = fwidth(at);
	float told_apart = 1.0 - smoothstep(0.18, 0.45, max(per_px.x, per_px.y));
	vec2 cell = floor(at);
	vec2 in_cell = fract(at);
	float pane = step(0.28, in_cell.x) * step(in_cell.x, 0.72) * step(0.32, in_cell.y) * step(in_cell.y, 0.74);
	float side = floor(atan(inst_wnrm.z, inst_wnrm.x) * 0.6366 + 0.5);
	uint salt = lhash(floatBitsToUint(own) ^ uint(int(side) + 8));
	float h = lcell(int(cell.x), int(cell.y), salt);
	float dark_floor = step(lcell(int(cell.y), 0, salt ^ 0x9e3779b9u), 0.3);
	float lit = step(h, copy_windows.x * mix(1.3, 0.15, dark_floor));
	vec3 warm = vec3(1.0, 0.6, 0.28);
	vec3 cool = vec3(0.4, 0.66, 1.0);
	vec3 c = mix(cool, warm, step(fract(h * 7.7), copy_windows.w));
	vec3 one = c * pane * lit * (0.5 + 0.9 * fract(h * 3.1));
	// (a pane is 0.44 by 0.42 of its cell; a lit one is 0.95 as bright on the whole; a floor in three lights fewer)
	vec3 even = mix(cool, warm, copy_windows.w) * 0.185 * min(copy_windows.x * 0.9, 1.0) * 0.95;
	return mix(even, one, told_apart) * copy_window_glow * copy_glow
		* (copy_windows_from > 0.0 ? smoothstep(1.0, 2.0, off / copy_windows_from) : 1.0);
}

void vertex() {
	part_own = merged ? CUSTOM1.xyz : vec3(seed, dims);
	drape(VERTEX, NORMAL);
	float own_n = 0.0;
	inst_tint = vec3(1.0);
	inst_glow = 0.0;
	inst_own = 0.0;
	inst_lit = 1.0;
	inst_wpos = vec3(0.0);
	inst_wnrm = vec3(0.0, 1.0, 0.0);
	if (instanced) {
		float packed = INSTANCE_CUSTOM.x;
		vec3 srgb = vec3(floor(packed / 65536.0), mod(floor(packed / 256.0), 256.0), mod(packed, 256.0)) / 255.0;
		inst_tint = pow(srgb, vec3(2.2));
		inst_glow = INSTANCE_CUSTOM.y;
		own_n = INSTANCE_CUSTOM.z;
		inst_own = own_n;
		inst_lit = INSTANCE_CUSTOM.w;
		float shine = copy_glow * copy_flickered(own_n);
		inst_glow *= shine;
		inst_lit *= shine;
#ifdef CLOTH
		if (swims.w > 0.0 || (beat_part > 0 && beats.x > 0.0)) {
			vec3 bp = (beat_inner * vec4(VERTEX, 1.0)).xyz - beat_hinge;
			vec3 bn = mat3(beat_inner) * NORMAL;
			float ba = sin(swims.w > 0.0 ? swims.x * 0.5 + own_n * 7.0 : (show_clock() * beats.x + own_n * 7.0) * 6.28318) * beats.y;
			if (beat_part == 1) {
				// (each side up and down together, about the middle of its body; a soft one's as a wave running down it)
				ba = softness.x > 0.0 ? beats.y * sin(swims.x * 1.7 + bp.z / swims.w * 34.0) * smoothstep(0.0, 0.05, abs(bp.x) / swims.w) : ba;
				ba *= sign(bp.x);
				mat2 bm = mat2(vec2(cos(ba), sin(ba)), vec2(-sin(ba), cos(ba)));
				bp.xy = bm * bp.xy;
				bn.xy = bm * bn.xy;
			} else if (beat_part == 2 && swims.w <= 0.0) {
				mat2 bm = mat2(vec2(cos(ba), sin(ba)), vec2(-sin(ba), cos(ba)));
				bp.xz = bm * bp.xz;
				bn.xz = bm * bn.xz;
			}
			bp += beat_hinge;
			if (swims.w > 0.0) {
				for (int i = 0; i < 2; i++) {
					if (bars_mid.z > 0.5 && bars_to[i].w > 0.5) {
						bp = laid_back(bp, bars_from[i].xyz, bars_to[i].xyz, bars_from[i].w);
					}
				}
				if (ripples.w > 0.5) {
					rippled(bp, bn, UV, swims_from.y);
				}
				dangled(bp, bn);
				if (softness.x > 0.0) {
					softened(bp, bn);
				} else {
					swum(bp, bn);
				}
			}
			VERTEX = (inverse(beat_inner) * vec4(bp, 1.0)).xyz;
			NORMAL = normalize(inverse(mat3(beat_inner)) * bn);
		}
		vec3 hung_v = VERTEX;
		vec3 hung_n = NORMAL;
		swing_by(hung, own_n, hung_v, hung_n);
		wandered(MODEL_MATRIX, own_n, wing, hung_v, hung_n);
		float flash = wander_lit(own_n);
		inst_glow *= flash;
		inst_lit *= flash;
		VERTEX = hung_v;
		NORMAL = hung_n;
#endif
		inst_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		inst_wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
		// (its floors run level as it stands, wherever its up is)
		vec3 its_up = normalize(MODEL_MATRIX[1].xyz);
		if (its_up.y > -0.9999) {
			vec3 over = cross(its_up, vec3(0.0, 1.0, 0.0));
			float tip = 1.0 / (1.0 + its_up.y);
			inst_wpos += cross(over, inst_wpos) + cross(over, cross(over, inst_wpos)) * tip;
			inst_wnrm += cross(over, inst_wnrm) + cross(over, cross(over, inst_wnrm)) * tip;
		} else {
			// (right upside down: turned over about x)
			inst_wpos.yz = -inst_wpos.yz;
			inst_wnrm.yz = -inst_wnrm.yz;
		}
	}
	cpos = (rest_space ? CUSTOM0.xyz : VERTEX) * 100.0;
	onrm = NORMAL;
	spos = cpos;
	snrm = NORMAL;
	stall = 1.0;
	if (instanced) {
		vec3 by = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		stall = max(by.y, 1e-6);
		spos = cpos * by / stall + vec3(own_n * 91.7, 0.0, own_n * 53.1);
		snrm = NORMAL / max(by, vec3(1e-6));
	}
	opos = cpos / max(grain, 0.05) + vec3(part_own.x * 17.31, part_own.x * 3.7, part_own.x * 9.13) + vec3(own_n * 31.7, own_n * 11.3, own_n * 23.9);
	lpos = rest_space ? cpos : (VERTEX - CUSTOM0.xyz) * 100.0;
	tag = rest_space ? 0.0 : fract(CUSTOM0.w + own_n);
	if (skinned) {
		vec4 q = vec4(VERTEX, 1.0);
		skin_at = vec3(dot(skin_u, q), dot(skin_v, q), dot(NORMAL, skin_side));
	} else {
		skin_at = vec3(0.0);
	}
	if (bristle_len > 0.0) {
		float s = clamp(UV2.x, 0.0, 1.0);
		vec3 off = VERTEX - bristle_root;
		vec3 radial = off - bristle_axis * dot(off, bristle_axis);
		// (how late this hair is: its own number (UV's x), the same all the way up it; the core inside, between them)
		float late = bristle_stagger * (UV.x > 1.5 ? 0.5 : 0.15 + 0.7 * UV.x);
		vec3 b_bend = mix(bristle_bend, bristle_bend_late, late);
		float b_splay = mix(bristle_splay, bristle_splay_late, late);
		vec2 b_lay = mix(bristle_lay, bristle_lay_late, late);
		// ...THE CORE (Bristles.core_at, UV's x past 1) stands for the hairs inside: pressed, they are pushed back into the bundle as
		// the outer ones splay, so it draws in and down under them - never a lump of their paint left over the splayed tips
		float out_by = b_splay * s * 1.2;
		if (UV.x > 1.5) {
			float down = BRISTLE_CORE_DOWN * b_splay;
			VERTEX -= bristle_axis * dot(off, bristle_axis) * down;
			s *= 1.0 - down;
			out_by = -BRISTLE_CORE_IN * b_splay * s;
		}
		// BENT ASIDE AS AN ARC OF A CIRCLE, AS LONG AS IT WAS (Bristles.bent_at, the same arithmetic): never along itself, its tip
		// at most ASIDE_MOST of its length aside - and splayed out from the middle
		vec3 aside = b_bend - bristle_axis * dot(b_bend, bristle_axis);
		float side = length(aside);
		float hl = max(bristle_len, 1e-4);
		if (b_lay.y > 1e-4 && side > 1e-7) {
			// ...OR LAID ON A SURFACE (Bristles.laid_at, the same arithmetic): an arc over what does not lie on it, then straight on
			float th = b_lay.y;
			float arc = 1.0 - clamp(b_lay.x, 0.0, BRISTLE_LAID_MOST);
			float rr = hl * arc / th;
			float u = min(s, arc) / arc;
			float past = max(s - arc, 0.0) * hl;
			VERTEX += bristle_axis * (rr * sin(th * u) + past * cos(th) - hl * s) + (aside / side) * (rr * (1.0 - cos(th * u)) + past * sin(th));
		} else {
			float q = min(side / hl, 0.7);
			float th = 2.0 * q;
			for (int i = 0; i < 4; i++) {
				float f = (1.0 - cos(th)) / max(th, 1e-4) - q;
				float df = (th * sin(th) - (1.0 - cos(th))) / max(th * th, 1e-8);
				th -= f / max(df, 1e-4);
			}
			th = max(th, 0.0);
			if (th > 1e-4) {
				float rr = hl / th;
				VERTEX += bristle_axis * (rr * sin(th * s) - hl * s) + (aside / side) * rr * (1.0 - cos(th * s));
			}
		}
		VERTEX += radial * out_by;
	}
	if (squash.w > 0.0) {
		vec3 d = normalize(squash.xyz);
		float into = max(dot(VERTEX - squash_at, d), 0.0);
		vec3 across = (VERTEX - squash_at) - d * dot(VERTEX - squash_at, d);
		VERTEX += -d * into * squash.w + across * squash.w * 0.3 * into / max(length(VERTEX - squash_at), 1e-4);
	}
	if (squeeze.w > 0.0) {
		vec3 d = normalize(squeeze.xyz);
		vec3 rel = VERTEX - squash_at;
		float along = dot(rel, d);
		vec3 lateral = rel - d * along;
		// PINCHED IN ITS MIDDLE (the user, 2026-11-08: "the entire sponge is compressed uniformly ... like praying. Instead, the sponge
		// should compress from the middle - while the edges still try to expand, because we're only pressing in the center with our
		// fingers and thumb"): thinnest under the fingers, falling off away from them, the ends their own thickness and a little more
		float pinch = squeeze_reach > 0.0 ? exp(-dot(lateral, lateral) / (2.0 * squeeze_reach * squeeze_reach)) : 1.0;
		float thick = 1.0 - squeeze.w * pinch + squeeze.w * SQUEEZE_EDGE_SWELL * (1.0 - pinch);
		VERTEX = squash_at + d * along * thick + lateral * (1.0 + squeeze.w * SQUEEZE_BULGE * pinch);
	}
	// PRESSED ONTO A SKIN (WorkPaint._press_on): each bit drawn as high over the skin as press_lands says, along the skin's depth so
	// it lands where it says
	if (press_cells.z > 0.0) {
		vec3 pq = (press_in * vec4(VERTEX, 1.0)).xyz;
		float zs = press_height(pq.xy);
		if (zs > -0.5) {
			float fs = pq.z - zs;
			float zf = max(dot(pq - press_tip, press_up), 0.0);
			float back = smoothstep(-0.2, 0.2, dot(normalize(NORMAL), normalize(press_up_own)));
			float h = press_lands(fs, zf, back, press_cells.w);
			if (abs(h - fs) > 1e-6) {
				VERTEX = (press_out * vec4(pq.xy, zs + h, 1.0)).xyz;
			}
		}
	}
	// LAID OVER A POT'S MOUTH, BENT DOWN INTO IT: most in the middle, nothing at the wall - its back pressed in further under the finger -
	// and its faces turned as it bends
	if (drape_at.w > 0.0) {
		vec3 dn = normalize(drape_on.xyz);
		vec3 rel = VERTEX - drape_at.xyz;
		vec3 lat = rel - dn * dot(rel, dn);
		float dl = length(lat);
		float d = dl / drape_at.w;
		if (d < 1.0) {
			float sag = (1.0 - d * d) * (1.0 - d * d);
			float up = clamp((dot(VERTEX, dn) - drape_on.w) / max(drape_by.z, 1e-5), 0.0, 1.0);
			float fw = max(drape_by.w, 0.05);
			float finger = exp(-d * d / (2.0 * fw * fw));
			VERTEX -= dn * (drape_by.x * sag + drape_by.y * finger * up);
			float slope = (drape_by.x * -4.0 * d * (1.0 - d * d) + drape_by.y * up * finger * -d / (fw * fw)) / drape_at.w;
			if (dl > 1e-6) {
				NORMAL = normalize(NORMAL + dot(NORMAL, dn) * slope * lat / dl);
			}
		}
	}
	// PRESSED ONTO A SURFACE (a sponge into its paint, WorkPaint._flat_lift - the same numbers): what would go under it is drawn ON
	// it, the band over it squeezed hardest nearest it, and spread out from the deepest of it as far as it gave
	if (flat_by.x > 0.0) {
		vec3 fn = normalize(flat_on.xyz);
		float fs = dot(VERTEX, fn) - flat_on.w;
		float band = max(flat_by.y, 1e-5);
		if (fs < band) {
			float fu = clamp((fs + flat_by.x) / (band + flat_by.x), 0.0, 1.0);
			float lifted = band * pow(fu, (band + flat_by.x) / band) - fs;
			vec3 rel = VERTEX - flat_at;
			vec3 out_way = rel - fn * dot(rel, fn);
			VERTEX += fn * lifted + out_way * lifted * flat_by.z / max(length(out_way), FLAT_CORE);
		}
	}
#ifdef CLOTH
	if (cloth.x > 0.5 && cloth_told()) {
		vec3 by = instanced ? vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) : vec3(1.0);
		cloth_moved(VERTEX, NORMAL, CUSTOM0.xyz, cloth, cloth_face, cloth_blow(MODEL_MATRIX, own_n, cloth_turned), by, own_n);
	}
#endif
#ifdef CLOTH
	if (instanced && told) {
		VERTEX = grown(surged(VERTEX, MODEL_MATRIX, own_n), MODEL_MATRIX, own_n);
	}
	// (where what stands gives way, each copy whose foot is in its reach goes down into its foot, each at a moment of its own: only a
	// copy the show's state is handed to, which has the pixel)
	if (instanced && told && gives_way && textureSize(show_state, 0).x > 7) {
		vec4 way = texelFetch(show_state, ivec2(7, 0), 0);
		vec3 foot = (MODEL_MATRIX * vec4(grows_from, 1.0)).xyz;
		if (way.w > 0.0 && distance(foot.xz, way.xy) < way.z) {
			float k = clamp(way.w * 1.6 - fract(own_n * 7.31) * 0.6, 0.0, 1.0);
			VERTEX = grows_from + (VERTEX - grows_from) * (1.0 - k * k * (3.0 - 2.0 * k));
		}
	}
#endif
	float drawn_in = faded_in;
	if (rises) {
		float k = clamp(faded_in * 1.6 - fract(own_n * 5.17) * 0.6, 0.0, 1.0);
		float s = k * k * (3.0 - 2.0 * k);
#ifdef CLOTH
		VERTEX = grows_from + (VERTEX - grows_from) * s;
#else
		VERTEX *= s;
#endif
		VERTEX *= k > 0.0 ? 1.0 : 0.0;
		drawn_in = 1.0;
	}
	// ...and how much of this copy is drawn another way (TieredProps)
	shown_of = vec2(0.0, 1.0);
	if (instanced) {
		shown_of = handed_over(MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX[3].xyz, INSTANCE_CUSTOM.z);
	}
	shown_of.y = min(shown_of.y, shown_of.x + (shown_of.y - shown_of.x) * drawn_in);
	if (instanced || drawn_in < 1.0) {
		VERTEX *= shown_at_all(shown_of) ? 1.0 : 0.0;
	}
#ifdef ROOMS
	if (instanced && copy_insides.x > 0.0) {
		room_from = rooms_from(MODEL_MATRIX);
	}
#endif
}

#include "res://shaders/noise_common.gdshaderinc"

vec3 rgb2hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

// a direction of each copy's own, in the thing's space
vec3 own_dir(float salt) {
	return normalize(vec3(hash3(vec3(tag * 31.7 + salt)), hash3(vec3(tag * 57.3 + salt)), hash3(vec3(tag * 83.9 + salt))) - 0.5 + vec3(1e-4));
}

// a silky stone's fibers, lying mostly flat
vec3 fibers() {
	vec3 f = own_dir(0.0);
	return normalize(vec3(f.x, f.y * 0.3, f.z) + vec3(1e-4));
}

// THE BANDING's phase: up the part in straight bands, or round in rings about the middle of its own
// copy (a little off it), warped by [param warp] - or, in a silky stone, along its fibers, so its
// bands lie across them
float banding(float warp) {
	if (play == 1) {
		return dot(lpos, fibers()) / max(grain, 0.05) * 2.6 + warp * 0.8;
	}
	if (rings > 0.5) {
		// the rings wander as the hollow they grew in did: the space they lie in is bent by a few
		// centimeters, and they ripple a little - a bend as fine as the bands blotched them
		vec3 off = own_dir(5.0) * grain * 1.5;
		vec3 w = vec3(fbm(lpos * 0.22 + vec3(tag * 7.0)), fbm(lpos * 0.22 + vec3(5.2, tag * 7.0, 1.3)),
			fbm(lpos * 0.22 + vec3(9.1, 2.8, tag * 7.0))) - 0.5;
		return length((lpos + w * 4.0 - off) * vec3(1.0, 1.35, 1.0)) / max(grain, 0.05) * 2.6 + fbm(lpos * 1.1 + vec3(3.3)) * 1.2;
	}
	return opos.y * 2.6 + warp * 5.0;
}

// A THIN FILM's color - an oily rainbow, its hue set by how thick the film is there and the angle it
// is seen at. Over a colored body the hues keep near its own (paua's blues and greens, not a
// tie-dye of every color); over black, white or gray they run the whole rainbow; paler over a pale
// body
vec3 film(vec3 n, vec3 v, vec3 body) {
	vec3 own = rgb2hsv(body);
	float thick = fbm(opos * 0.8 + vec3(5.0)) * 1.7 + (1.0 - clamp(dot(n, v), 0.0, 1.0)) * 0.75;
	float spread = mix(1.0, 0.4, smoothstep(0.15, 0.4, own.y));
	float h = fract(own.x + (fract(thick) - 0.5) * spread);
	float sat = mix(0.85, 0.35, clamp(dot(body, vec3(0.299, 0.587, 0.114)), 0.0, 1.0));
	return hsv2rgb(vec3(h, sat, 1.0));
}

// AN ANTI-REFLECTION COATING's tint - an even film, as on a lens: its hue set by the angle alone, never
// patches; [param own]'s hue straight on where it is a color, else green, turning toward violet at the rim
vec3 coating(vec3 n, vec3 v, vec3 own) {
	vec3 c = rgb2hsv(own);
	float head = c.y > 0.2 ? c.x : 0.36;
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	return hsv2rgb(vec3(fract(head + edge * 0.42), 0.75, 1.0));
}

// a small mirror's facing, its own for each [param id]: a nudge to the surface's normal, in the
// thing's space, up to [param most] long
vec3 tipped(float id, float most) {
	return (vec3(hash3(vec3(id * 31.0)), hash3(vec3(id * 57.0)), hash3(vec3(id * 91.0))) - 0.5) * 2.0 * most;
}

// RELIEF FROM A HEIGHT, in meters, without tangents: the surface's own screen derivatives. Called
// on every pixel, never inside a branch some pixels skip - a derivative there is undefined - and
// the surface kept as it is where it is seen edge-on: a pore there normalized a zero vector, and
// the NaN it made reached the reflection probe and blacked out every thing that reflects it
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 dpdx = dFdx(pos);
	vec3 dpdy = dFdy(pos);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 g = sign(det) * (dhx * r1 + dhy * r2);
	vec3 b = abs(det) * n - g;
	return dot(b, b) > 1e-30 ? normalize(b) : n;
}

// The nearest of the texture's cells to p: its distance, the next nearest's, and its own number; `to` the way from p to its middle
vec3 near_cell(vec3 p, out vec3 to) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	to = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 r = g + vec3(hash3(i + g), hash3(i + g + 17.1), hash3(i + g + 33.7)) - f;
				float d = length(r);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = hash3(i + g + 51.3);
					to = r;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return vec3(d1, d2, id);
}

#include "res://shaders/hook_shapes.gdshaderinc"

// AN ORNAMENT OF ITS OWN (orn 11): its relief 0..1 and where paint or inlay goes 0..1, at `p` in its cell (x and y from -0.5 to 0.5,
// a cell as wide round the part as it is tall), `cell` which cell it is (its column round the part and its row up it, whole numbers),
// `uv` where it is round the part and up its band (0..1 each), and `s` the part's own number (0..1). This one draws nothing: a
// material wearing one is a variant of its shader with the agent's body written here (Ornaments.shader_for).
vec2 own_ornament(vec2 p, vec2 cell, vec2 uv, float s) {
	return vec2(0.0); // OWN ORNAMENT
}

// A TEXTURE OF ITS OWN (tex 13): its relief 0..1, how much rougher (above 0) or glossier (below) than its material it is there, -1..1,
// and how much of the material's second color shows there, 0..1 - at `p`, where it is in the thing's own space in units of its
// texture's size, `n` the way the surface faces there (the thing's space, unit length) and `s` the part's own number (0..1). This one
// is plain: a material wearing one is a variant of its shader with the agent's body written here (Ornaments.shader_for).
vec3 own_texture(vec3 p, vec3 n, float s) {
	return vec3(0.5, 0.0, 0.0); // OWN TEXTURE
}

// A bumped normal kept facing the eye: tipped past edge-on (a steep pit's wall), it faces away, and the light it is shaded by comes back
// as a white glint however rough the surface - so it is pulled back toward the eye just enough, as a game's bump mapping does
vec3 toward_eye(vec3 n, vec3 v) {
	float nv = dot(n, v);
	return nv < 0.08 ? normalize(n + v * (0.08 - nv)) : n;
}

// How much of a clear coat a polish carries: none on what is dull (below 0.15), all of it from 0.45 on
float glazed(float p) {
	return p * smoothstep(0.15, 0.45, p);
}

// MASONRY AND BOARDS laid on a plane, at q in the texture's size: x 1 on a brick's, a tile's or a board's face and 0 in a joint, y
// that one's own number. Bricks are 1 long and 0.45 tall, each course shifted half a brick; tiles are squares; boards are 1 wide and
// run along x, each ended at a joint of its own 4 to 7 long
vec2 laid(vec2 q, int which) {
	if (which == 10) {
		float row = floor(q.y / 0.45);
		float x = q.x + 0.5 * mod(row, 2.0);
		vec2 f = vec2(fract(x), fract(q.y / 0.45));
		vec2 e = min(f, 1.0 - f) * vec2(1.0, 0.45);
		return vec2(smoothstep(0.022, 0.045, min(e.x, e.y)), hash3(vec3(floor(x), row, 3.0)));
	}
	if (which == 11) {
		vec2 f = fract(q);
		vec2 e = min(f, 1.0 - f);
		return vec2(smoothstep(0.018, 0.036, min(e.x, e.y)), hash3(vec3(floor(q), 5.0)));
	}
	float row = floor(q.y);
	float len = 4.0 + 3.0 * hash3(vec3(row, 7.0, 1.0));
	float x = q.x + hash3(vec3(row, 9.0, 2.0)) * len;
	float fx = fract(x / len) * len;
	float fy = fract(q.y);
	float d = min(min(fy, 1.0 - fy), min(fx, len - fx));
	return vec2(smoothstep(0.012, 0.03, d), hash3(vec3(row, floor(x / len), 11.0)));
}

// WALLS AND ROOFS laid in courses, at q across the surface and up it (the texture's size 1), at [param px] a pixel: x the relief
// 0..1, y that stone's, shingle's or board's own number, z how much of color2 is there.
//
// Squared blocks in level rows, each its own length
vec3 stones(vec2 q, float px, float tall, float gap) {
	float row = floor(q.y / tall);
	float fy = fract(q.y / tall) * tall;
	float x = q.x + hash3(vec3(row, 2.0, 7.0)) * 5.0;
	float i = floor(x);
	float f = x - i;
	// (each joint stands where its own number says, so a stone is as wide as the two beside it leave)
	float a = (hash3(vec3(i, row, 13.0)) - 0.5) * 0.7;
	float b = (hash3(vec3(i + 1.0, row, 13.0)) - 0.5) * 0.7;
	if (f < a) { i -= 1.0; b = a; a = (hash3(vec3(i, row, 13.0)) - 0.5) * 0.7 - 1.0; }
	else if (f > 1.0 + b) { i += 1.0; a = 1.0 + b; b = (hash3(vec3(i + 1.0, row, 13.0)) - 0.5) * 0.7 + 1.0; }
	float d = min(min(f - a, 1.0 + b - f), min(fy, tall - fy));
	float face = smoothstep(gap * 0.5, gap * 0.5 + max(gap, px), d);
	float id = hash3(vec3(i, row, 29.0));
	return vec3(face * (0.85 + 0.15 * id), id, 1.0 - face);
}

// Uneven stones fitted together, wider than they are tall, mortar where they part
vec3 fieldstones(vec2 q, float px) {
	q.y *= 1.65;
	vec2 i = floor(q);
	vec2 f = q - i;
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 g = vec2(float(x), float(y));
			vec3 c = vec3(i + g, 13.0);
			vec2 r = g + 0.5 + (vec2(hash3(c), hash3(c + 17.1)) - 0.5) * 0.85 - f;
			// (a little square: stones are laid, not scattered)
			float d = mix(length(r), max(abs(r.x), abs(r.y)), 0.45);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash3(c + 33.7);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float gap = d2 - d1;
	float face = smoothstep(0.05, 0.12 + px * 1.5, gap);
	return vec3(face * (0.5 + 0.35 * smoothstep(0.1, 0.5, gap) + 0.15 * id), id, 1.0 - face);
}

// Shingles, slates or tiles: courses up the slope each lapping the one under it, every second one shifted, each thicker at its foot
// and some a little long
vec3 lapped(vec2 q, float px, float tall, float ragged) {
	float row = floor(q.y / tall);
	float x = q.x + 0.5 * mod(row, 2.0) + (hash3(vec3(row, 5.0, 1.0)) - 0.5) * ragged;
	float i = floor(x);
	float id = hash3(vec3(i, row, 17.0));
	float fy = fract(q.y / tall) + (id - 0.5) * ragged * 0.35;
	float e = min(fract(x), 1.0 - fract(x));
	float w = max(0.04, px);
	float side = smoothstep(0.0, w, e);
	float foot = smoothstep(0.0, max(0.08, px / tall), fy);
	return vec3(side * mix(0.15, 1.0 - 0.45 * clamp(fy, 0.0, 1.0), foot), id, (1.0 - side * foot) * 0.75);
}

// How far [param p] is from the stretch from [param a] to [param b]
float off_line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// Timber framing: posts and rails a panel apart, a brace or a cross in some panels; z 1 on a timber
vec3 framed(vec2 q, float px) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	float d = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float id = hash3(vec3(i, 23.0));
	if (id > 0.45) {
		d = min(d, id > 0.72 ? off_line(f, vec2(0.0), vec2(1.0)) : off_line(f, vec2(1.0, 0.0), vec2(0.0, 1.0)));
	}
	if (id > 0.9) {
		d = min(d, off_line(f, vec2(1.0, 0.0), vec2(0.0, 1.0)));
	}
	float beam = 1.0 - smoothstep(0.075 - px * 0.5, 0.075 + max(px, 0.02), d);
	return vec3(mix(0.35 + 0.2 * vnoise(vec3(q * 4.0, 1.0)), 0.75 + 0.25 * vnoise(vec3(q * 14.0, 2.0)), beam), id, beam);
}

// Where q is across and up a surface facing n: across it level, and up it along its slope - a roof's courses run level and climb
// it - the plane chosen by the way it faces; a level face is laid across and back
vec2 upright(vec3 q, vec3 n) {
	float lean = length(n.xz);
	if (lean < 0.25) {
		return q.xz;
	}
	return vec2(abs(n.x) > abs(n.z) ? q.z : q.x, q.y / lean);
}

// Coins lying loose, each tipped its own way over those under it, with a raised rim, a worn head on its face and its own tone: the
// highest of those that reach over q shows. Dark in what is left between them
vec3 loose_coins(vec2 q, float px) {
	vec2 i = floor(q);
	float top = -1.0;
	vec3 out_ = vec3(0.1, 0.0, 0.85);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec3 c = vec3(i + vec2(float(x), float(y)), 51.0);
			for (int two = 0; two < 2; two++) {
				vec3 s = c + vec3(0.0, 0.0, float(two) * 9.0);
				float rank = hash3(s + 3.3);
				vec2 r = q - c.xy - vec2(hash3(s), hash3(s + 17.1));
				vec2 tip = (vec2(hash3(s + 5.7), hash3(s + 29.3)) - 0.5) * 1.5;
				// (one tipped far is seen narrow)
				r += tip * dot(tip, r) * 0.35;
				float d = length(r) / 0.52;
				if (d < 1.0 && rank > top) {
					top = rank;
					float edge = smoothstep(1.0, 1.0 - max(0.09, px * 2.0), d);
					float rim = smoothstep(0.74, 0.82, d);
					float head = smoothstep(0.35, 0.6, vnoise(vec3(r * 7.0, rank * 40.0))) * (1.0 - smoothstep(0.4, 0.6, d));
					float h = 0.35 + rank * 0.25 + dot(r, tip) * 0.55 + rim * 0.12 + head * 0.09;
					out_ = vec3(clamp(h, 0.0, 1.0) * mix(0.35, 1.0, edge), (rank - 0.5) * 0.25, (1.0 - edge) * 0.6 + rank * rank * 0.22);
				}
			}
		}
	}
	return out_;
}

// THE SURFACE at q (the thing's space in its texture's size) facing n, a pixel `px` of those units across: its relief 0..1, how much
// rougher it is there (-1..1) and how much of `color2` shows there (0..1). Every texture but masonry is noise in three dimensions, so
// nothing on it tiles or seams; masonry is laid on the plane each face is nearest to, blended where a face turns. A line is never
// drawn thinner than a pixel, and detail finer than a few pixels is left out (it would only alias)
vec3 texture_at(vec3 q, vec3 n, float px) {
	if (tex == 1) {
		// GRIT
		return vec3(vnoise(q * 1.7) * 0.55 + vnoise(q * 4.1 + vec3(5.0)) * 0.45, 0.0, 0.0);
	}
	if (tex == 2) {
		// PITTED: some cells sunk into pits, duller, a little of color2 in them
		vec3 c = cellsid(q);
		float pit = (1.0 - smoothstep(0.08, 0.38, c.x)) * step(0.45, c.z);
		return vec3(1.0 - pit + (vnoise(q * 3.0) - 0.5) * 0.15, pit * 0.15, pit * 0.25);
	}
	if (tex == 3) {
		// CRACKED: plates, each domed a little, color2 in the cracks between
		vec3 c = cellsid(q);
		float crack = (1.0 - smoothstep(0.0, max(0.07, px * 1.5), c.y - c.x)) * min(1.0, 0.07 / max(px * 1.5, 0.07) * 1.6);
		return vec3((1.0 - c.x * 0.35) * (1.0 - crack), crack * 0.2, crack * 0.6);
	}
	if (tex == 4) {
		// CHIPPED: each cell a shell-shaped hollow struck from the stone, rising to a sharp ridge where it meets the next, faintly
		// rippled in arcs round the point at its edge where it was struck
		vec3 to;
		vec3 c = near_cell(q, to);
		vec3 struck = normalize(vec3(hash3(vec3(c.z * 13.0)), hash3(vec3(c.z * 29.0)), hash3(vec3(c.z * 47.0))) - 0.5 + vec3(1e-4));
		float arc = length(to + struck * 0.7);
		float ripple = sin(arc * 17.0 + c.z * 6.0) * 0.03 * (1.0 - smoothstep(0.3, 0.9, c.x)) * (1.0 - smoothstep(0.05, 0.12, px));
		return vec3(clamp(c.x * c.x * 1.3 + ripple, 0.0, 1.0), 0.0, 0.0);
	}
	if (tex == 5) {
		// FIBERS, running up the part
		return vec3(fbm(q * vec3(2.2, 0.1, 2.2)) * 0.7 + vnoise(q * vec3(6.0, 0.3, 6.0)) * 0.3, 0.0, 0.0);
	}
	if (tex == 6) {
		// BRUSHED: fine scratches running up the part
		return vec3(vnoise(q * vec3(9.0, 0.08, 9.0)) * 0.7 + vnoise(q * vec3(23.0, 0.2, 23.0)) * 0.3, 0.0, 0.0);
	}
	if (tex == 7) {
		// LUMPY
		return vec3(fbm(q * 0.6), 0.0, 0.0);
	}
	if (tex == 8) {
		// GRANULAR: packed grains, each a flat facet tipped its own way and polished its own, a share of them color2
		vec3 to;
		vec3 c = near_cell(q, to);
		vec3 tip = vec3(hash3(vec3(c.z * 31.0)), hash3(vec3(c.z * 57.0)), hash3(vec3(c.z * 91.0))) - 0.5;
		float h = 0.55 + dot(-to, tip) * 1.1 - (1.0 - smoothstep(0.0, max(0.08, px * 1.5), c.y - c.x)) * 0.35;
		return vec3(clamp(h, 0.0, 1.0), (c.z - 0.5) * 0.2, step(0.84, fract(c.z * 13.7)) * 0.85);
	}
	if (tex == 9) {
		// PEBBLED
		vec3 c = cellsid(q);
		return vec3(clamp(1.0 - c.x * c.x * 1.4, 0.0, 1.0), 0.0, 0.0);
	}
	if (tex >= 10 && tex <= 12) {
		// BRICKS, TILES, PLANKS: a little grit on each face, each its own a little; the joints sunk, rougher, and color2 in a
		// brick's or a tile's
		vec3 w = pow(abs(n), vec3(4.0));
		w /= max(w.x + w.y + w.z, 1e-5);
		vec2 a = laid(q.zy, tex);
		vec2 b = laid(q.xz, tex);
		vec2 c = laid(q.xy, tex);
		float face = a.x * w.x + b.x * w.y + c.x * w.z;
		float id = a.y * w.x + b.y * w.y + c.y * w.z;
		float h = face * (0.82 + 0.12 * id + vnoise(q * 9.0) * 0.12);
		return vec3(h, (1.0 - face) * 0.12 + (id - 0.5) * 0.1, tex == 12 ? 0.0 : 1.0 - face);
	}
	if (tex == 13 || tex == 14) {
		// ROUGH: noise at its size and at every smaller size down to grit, each half as far apart and a little fainter, as a rough
		// surface is rough at every scale; CRUMBLED: the same of sharp creases and ridges, as broken coal, shale or crumpled paper. An
		// octave finer than a few pixels is left out, so it never sparkles
		float h = 0.0;
		float total = 0.0;
		float amp = 1.0;
		vec3 at = q;
		float step_px = px;
		for (int i = 0; i < 6; i++) {
			float w = amp * (1.0 - smoothstep(0.25, 0.6, step_px));
			float nz = vnoise(at);
			if (tex == 14) {
				nz = 1.0 - abs(nz * 2.0 - 1.0);
				nz *= nz;
			}
			h += nz * w;
			total += w;
			at = at * 2.07 + vec3(1.7, 4.3, 2.9);
			amp *= 0.58;
			step_px *= 2.07;
		}
		h = total > 1e-4 ? h / total : 0.5;
		return vec3(smoothstep(0.12, 0.88, h), 0.0, 0.0);
	}
	if (tex == 25) {
		// MEANDER: ridges as wide as each other that wind and fork, a narrow groove between them
		vec3 w = q * 2.7 + (vec3(vnoise(q * 0.45), vnoise(q * 0.45 + 17.3), vnoise(q * 0.45 + 41.9)) - 0.5) * 5.0;
		float g = abs(dot(sin(w), cos(w.yzx)));
		float ridge = smoothstep(0.0, 0.75 + px, g);
		return vec3(ridge * (0.93 + 0.07 * vnoise(q * 7.0)), (1.0 - ridge) * 0.1, 1.0 - smoothstep(0.1, 0.42 + px, g));
	}
	if (tex == 24) {
		// COINS: they lie, so they are laid across all but a steep face
		return loose_coins(abs(n.y) > 0.45 ? q.xz : upright(q, n), px);
	}
	if (tex >= 16) {
		vec2 at = upright(q, n);
		if (tex == 16) {
			// RUBBLE: uneven stones in mortar, each its own tone
			vec3 s = fieldstones(at, px);
			return vec3(s.x * (0.85 + 0.15 * vnoise(q * 5.0)), (1.0 - s.x) * 0.1, max(s.z * 0.9, s.y * s.y * 0.45));
		}
		if (tex == 17) {
			// ASHLAR: squared blocks in level courses, tight joints
			vec3 s = stones(at, px, 0.5, 0.03);
			return vec3(s.x * (0.92 + 0.08 * vnoise(q * 6.0)), (1.0 - s.x) * 0.1, max(s.z * 0.8, s.y * s.y * 0.28));
		}
		if (tex == 18) {
			// SHINGLES: lapped courses, some split, each its own tone
			vec3 s = lapped(at, px, 0.8, 0.5);
			return vec3(s.x, (s.y - 0.5) * 0.2, max(s.z, s.y * s.y * 0.5));
		}
		if (tex == 19) {
			// THATCH: straw combed down the slope, laid in thick coats whose ends show ragged
			float row = at.y / 2.4 + (vnoise(vec3(at.x * 2.2, floor(at.y / 2.4), 3.0)) - 0.5) * 0.16;
			float f = fract(row);
			float straw = vnoise(vec3(at.x * 9.0, at.y * 0.9, 1.0)) * 0.6 + vnoise(vec3(at.x * 23.0, at.y * 1.7, 6.0)) * 0.4;
			float end = 1.0 - smoothstep(0.0, max(0.12, px * 0.5), f);
			return vec3((0.35 + 0.65 * straw) * (1.0 - end * 0.75), 0.1, clamp(end * 0.8 + (1.0 - straw) * 0.45, 0.0, 1.0));
		}
		if (tex == 20) {
			// TIMBERED: oak posts, rails and braces, plaster between
			vec3 s = framed(at, px);
			return vec3(s.x, s.z * 0.05, s.z);
		}
		if (tex == 21) {
			// PANTILES: round ribs running down the slope, in short lapped courses
			float rib = abs(sin(at.x * 3.14159));
			float f = fract(at.y / 1.5);
			float id = hash3(vec3(floor(at.x), floor(at.y / 1.5), 37.0));
			float lap = smoothstep(0.0, max(0.1, px), f);
			return vec3(rib * (0.55 + 0.45 * lap), 0.0, max((1.0 - smoothstep(0.0, 0.5, rib)) * 0.7, id * id * 0.5));
		}
		if (tex == 22) {
			// LOGS: round timbers laid one on another, the chinks between in color2
			float f = fract(at.y) * 2.0 - 1.0;
			float id = hash3(vec3(floor(at.y), 41.0, 3.0));
			float round_ = sqrt(max(1.0 - f * f, 0.0));
			return vec3(round_ * (0.85 + 0.15 * vnoise(vec3(at.x * 0.7, at.y * 9.0, id * 9.0))), 0.0,
				max(1.0 - smoothstep(0.1, 0.4 + px, round_), id * 0.35));
		}
		// BOARDS: upright boards side by side, a batten or a gap between
		float fx = fract(at.x);
		float id = hash3(vec3(floor(at.x), 43.0, 5.0));
		float seam = smoothstep(0.02, 0.05 + px, min(fx, 1.0 - fx));
		return vec3(seam * (0.7 + 0.3 * vnoise(vec3(at.x * 11.0, at.y * 0.8, id * 7.0))), 0.0, max((1.0 - seam) * 0.8, id * id * 0.4));
	}
	if (tex == 15) {
		vec3 own = own_texture(q, n, fract(part_own.x * 0.6180339));
		return vec3(clamp(own.x, 0.0, 1.0), clamp(own.y, -1.0, 1.0), clamp(own.z, 0.0, 1.0));
	}
	return vec3(0.5, 0.0, 0.0);
}

// The odd stones of a wall, at q as [method texture_at] takes it: which of the two colors a stone is (x, 0 or 1) and how much of it
// (y, 0 for the rest of the wall). More of them in some places than in others, as a wall mended now and then has them.
vec2 odd_stone(vec3 q, vec3 n, float px) {
	vec3 s = vec3(0.0);
	if (tex == 17) {
		s = stones(upright(q, n), px, 0.5, 0.03);
	} else if (tex == 16) {
		s = fieldstones(upright(q, n), px);
	} else if (tex == 10) {
		vec3 a = abs(n);
		vec2 f = laid(a.y > max(a.x, a.z) ? q.xz : (a.x > a.z ? q.zy : q.xy), 10);
		s = vec3(f.x, f.y, 1.0 - f.x);
	} else {
		return vec2(0.0);
	}
	float own = fract(s.y * 57.31);
	float here = odd_share * 2.0 * smoothstep(0.25, 0.75, vnoise(q * 0.13 + vec3(5.0)));
	return vec2(step(0.6, fract(s.y * 211.7)), step(own, here) * (1.0 - clamp(s.z, 0.0, 1.0)));
}

#include "res://shaders/struck.gdshaderinc"
// STRUCK: a coin's face about the middle of its copy, or its edge, every copy its own (struck.gdshaderinc): `tex_size` is its
// width, `px` as texture_at takes it
vec3 struck_at(float px) {
	float face = normalize(snrm + vec3(1e-6)).y;
	float own = fract(tag + part_own.x * 0.6180339 + (face < 0.0 ? 0.37 : 0.0));
	return abs(face) < 0.6 ? struck_edge(atan(lpos.z, lpos.x), own, px * 2.0)
		: struck(vec2(lpos.x * sign(face), lpos.z) / max(tex_size * 0.5, 0.01), own, px * 2.0, tex == 27);
}

// THE SURFACE laid on a material: its color [param albedo] as the texture changes it (a share of [param second], its second color,
// where the texture says), and [param rough], [param coat], [param relief] (meters), [param spec] and [param occl] (what of the room's
// light reaches it, 1 all) changed with it. The relief fades into roughness where its features come under a few pixels, as a normal
// map's mipmaps do; its hollows are rougher and darker, and reflect nothing - a cavity occludes its own specular as a game's cavity map
// does, or a pit's steep wall, seen at a glancing angle, would catch the light white however rough it is. The mottle is soft patches
// `grain` across, some duller and some glossier. Called on every pixel, never in a branch (its derivatives)
vec3 surface(vec3 albedo, vec3 second, inout float rough, inout float coat, inout float relief, inout float spec, inout float occl) {
	float px = max(length(dFdx(spos)), length(dFdy(spos))) / max(tex_size, 0.01);
	vec3 tx = tex >= 26 ? struck_at(px)
		: texture_at(spos / max(tex_size, 0.01) + vec3(part_own.x * 7.1, part_own.x * 3.3, part_own.x * 5.9), normalize(snrm + vec3(1e-6)), px);
	float sharp = 1.0 - smoothstep(0.3, 0.8, px);
	float on = tex > 0 ? tex_depth : 0.0;
	float seen = on * sharp;
	float lost = on - seen;
	relief += tex > 0 ? tx.x * tex_relief * stall * sharp : 0.0;
	rough = clamp(rough + (tx.y + (0.5 - tx.x) * 0.2) * on + lost * 0.25, 0.03, 1.0);
	vec3 a = mix(albedo, second, tex > 0 ? tx.z : 0.0);
	if (odd_share > 0.0) {
		// (gone into the wall's own color before a stone is as small as a pixel)
		vec2 odd = odd_stone(spos / max(tex_size, 0.01) + vec3(part_own.x * 7.1, part_own.x * 3.3, part_own.x * 5.9), normalize(snrm + vec3(1e-6)), px);
		a = mix(a, odd.x > 0.5 ? odd_b : odd_a, odd.y * 0.8 * sharp);
	}
	a *= 1.0 - (seen * (1.0 - tx.x) + lost * 0.5) * 0.3;
	// (what is laid in courses is as light over all of it as its own color: its joints are dark, its faces lighter)
	a *= tex >= 16 ? 1.0 + 0.28 * on : 1.0;
	float hollow = seen * (1.0 - smoothstep(0.0, 0.6, tx.x)) + lost * 0.35;
	spec *= 1.0 - hollow;
	coat *= 1.0 - hollow;
	occl *= 1.0 - hollow * 0.6;
	float mt = fbm(opos * 0.45 + vec3(41.0));
	rough = clamp(rough + (mt - 0.5) * 2.0 * mottle * 0.4, 0.03, 1.0);
	coat *= 1.0 - mottle * mt;
	if (weather > 0.0) {
		// WEATHER: broad patches bleached and stained, streaks run down from above, its foot darker with damp
		float tall = max(part_own.z, 0.5);
		vec3 at = spos / tall;
		float patches = fbm(at * 2.3 + vec3(part_own.x * 3.1, 7.0, part_own.x * 1.7));
		float streaks = vnoise(vec3(at.x * 13.0 + at.z * 11.0, at.y * 1.1, part_own.x)) * (1.0 - smoothstep(0.35, 0.8, abs(snrm.y) / max(length(snrm), 1e-6)));
		float foot = 1.0 - smoothstep(0.0, 0.3, at.y + (patches - 0.5) * 0.3);
		float stain = clamp((patches - 0.42) * 2.2, 0.0, 1.0) * 0.6 + smoothstep(0.55, 0.9, streaks) * 0.3 + foot * 0.35;
		a = mix(a, a * mix(vec3(0.66), second / max(max(second.r, max(second.g, second.b)), 0.05), 0.35), clamp(stain, 0.0, 1.0) * weather);
		a *= 1.0 + (0.5 - patches) * 0.35 * weather;
		rough = clamp(rough + stain * 0.15 * weather, 0.03, 1.0);
	}
	return a;
}

// CRUMBLE: decay as fine as the screen shows it. [method crumbled] is how far a point is from being eaten through (below 0 gone,
// discarded by the caller): bites eaten in from a part's rims (a loft's or a sheet's edges, where [param uv].x is 0, 0.5 or 1, and
// its ends) and cracks running inward from them, so whole sides fall away and a part of another material (a leaf's veins) is left
// standing as a skeleton. [method crumble_detail] adds octaves of grain down to the pixel, browns the rot round what is gone and
// roughens it. Both read `spos` in centimeters, salted per copy, so every copy crumbles its own way
float crumbled(vec2 uv) {
	vec3 q = spos * 0.35 + vec3(part_own.x * 13.7, part_own.x * 5.1, part_own.x * 9.3);
	vec3 w = vec3(vnoise(q * 0.6), vnoise(q * 0.6 + vec3(17.0)), vnoise(q * 0.6 + vec3(31.0)));
	float n = fbm(q + w * 2.5) * 0.7 + vnoise(q * 5.0 + w) * 0.3;
	float rim = min(min(abs(uv.x), abs(uv.x - 0.5)), abs(uv.x - 1.0)) * 4.0;
	rim = clamp(min(rim, min(uv.y, 1.0 - uv.y) * 6.0), 0.0, 1.0);
	// cracks: thin ridges of a warped noise, deepest near the rim
	float ridge = 1.0 - abs(vnoise(q * 0.9 + w * 1.5) * 2.0 - 1.0);
	float crack = smoothstep(0.9, 0.98, ridge) * (1.0 - rim * 0.6);
	return rim * 1.1 + (n - 0.5) * 1.2 - crack * crumble * 1.2 - crumble * 0.75;
}

vec3 crumble_detail(vec3 a, vec3 second, float gone, inout float rough, inout float relief, inout float occl) {
	float px = max(length(dFdx(spos)), length(dFdy(spos)));
	vec3 q = spos + vec3(part_own.x * 3.3, part_own.x * 8.9, part_own.x * 1.9);
	float fine = 0.0;
	float total = 0.0;
	float s = 0.8;
	for (int i = 0; i < 6; i++) {
		// an octave fades in only while its cells are a few pixels across
		float seen = 1.0 - smoothstep(0.35, 0.9, px * s);
		fine += (vnoise(q * s + vec3(float(i) * 7.3)) - 0.5) * seen / (1.0 + float(i) * 0.35);
		total += seen / (1.0 + float(i) * 0.35);
		s *= 2.3;
	}
	fine = total > 0.0 ? fine / max(total, 1.0) : 0.0;
	float rot = 1.0 - smoothstep(0.0, 0.25, gone);
	vec3 brown = second * vec3(0.62, 0.5, 0.36);
	a = mix(a, brown, rot * crumble);
	a *= 1.0 + fine * 0.9 * crumble;
	relief += fine * 0.0004 * crumble - rot * 0.0003 * crumble;
	rough = clamp(rough + rot * 0.3 * crumble + abs(fine) * 0.2 * crumble, 0.03, 1.0);
	occl *= 1.0 - rot * 0.35 * crumble;
	return a;
}

// How much of ornament [param o] glass etches (frosts): a motif's place (stars, dots, a lattice); never an ornament that is only the
// glass's shape - flutes and hammering stay clear glass that bends and catches the light, as real fluted glass does
float etched(vec2 o) {
	return (orn == 2 || orn == 10) ? 0.0 : o.y;
}

// THE ORNAMENT: x its relief 0..1, y where it is (paint and inlay go there). A motif is laid out
// in cells as wide around the part as they are tall, so a star is a star on a tall vase and on a
// squat bowl alike.
vec2 ornament(vec2 uv, vec2 uv2) {
	if (orn == 0) {
		return vec2(0.0);
	}
	if (orn == 10) {
		vec2 c = cells(cpos * (0.9 + orn_count * 0.08) + vec3(part_own.x));
		float dimple = 1.0 - c.x * c.x;
		return vec2(dimple, 0.0);
	}
	float z0 = min(orn_zone.x, orn_zone.y);
	float z1 = max(orn_zone.x, orn_zone.y);
	float y = uv2.x;
	float u = uv.x;
	float n = max(orn_count, 1.0);
	float zh = max(part_own.z * (z1 - z0), 0.1);
	float cw = max(part_own.y / n, 0.05);
	float rows = max(1.0, floor(zh / cw + 0.5));
	float v = (y - z0) / max(z1 - z0, 0.001);
	vec2 cell = vec2(u * n, v * rows);
	// Each edge widened to the pixel it falls in (taken before any return, where every pixel of a quad still runs): the relief
	// is bumped by its derivatives, which the GPU takes per 2x2 pixels, so an edge sharper than a pixel shades as stair-steps
	// that no multisampling smooths
	float fy = fwidth(y);
	float fc = min(length(fwidth(cell)), 0.5);
	float fv = fwidth(v);
	float inzone = smoothstep(z0 - 0.004 - fy, z0 + 0.004 + fy, y) * (1.0 - smoothstep(z1 - 0.004 - fy, z1 + 0.004 + fy, y));
	if (inzone <= 0.0) {
		return vec2(0.0);
	}
	vec2 p = vec2(fract(cell.x) - 0.5, (fract(cell.y) - 0.5) * (zh / rows) / cw);
	if (orn == 11) {
		return clamp(own_ornament(p, floor(cell), vec2(u, v), fract(part_own.x * 0.6180339)), 0.0, 1.0) * inzone;
	}
	float h = 0.0;
	if (orn == 1) {
		float t = fract(v * n);
		float ft = min(fv * n, 0.3);
		h = 1.0 - smoothstep(0.06 - ft, 0.14 + ft, abs(t - 0.5));
	} else if (orn == 2) {
		h = 0.5 + 0.5 * cos(6.2831853 * u * n);
	} else if (orn == 3) {
		h = 1.0 - smoothstep(0.16 - fc, 0.21 + fc, length(p));
	} else if (orn == 4) {
		h = 1.0 - smoothstep(-0.01, 0.02, star5(vec2(p.x, -p.y), 0.32, 0.42));
	} else if (orn == 5) {
		float d = max(length(p) - 0.28, -(length(p - vec2(0.11, 0.07)) - 0.24));
		h = 1.0 - smoothstep(-0.01, 0.02, d);
	} else if (orn == 6) {
		float line = 0.5 + 0.36 * (abs(fract(u * n) - 0.5) * 4.0 - 1.0);
		float w = clamp(0.35 / zh, 0.03, 0.2);
		h = 1.0 - smoothstep(w - fv, w * 1.8 + fv, abs(v - line));
	} else if (orn == 7) {
		vec2 q = vec2(fract(cell.x + 0.5 * mod(floor(cell.y), 2.0)) - 0.5, p.y);
		float d = length(q - vec2(0.0, 0.42 * (zh / rows) / cw));
		h = smoothstep(0.38, 0.47, d) * (1.0 - smoothstep(0.5, 0.56, d)) + (1.0 - smoothstep(0.0, 0.5, d)) * 0.25;
	} else if (orn == 8) {
		h = 1.0 - smoothstep(0.08 - fc, 0.16 + fc, abs(fract(cell.x + cell.y) - 0.5));
	} else if (orn == 9) {
		float a = abs(fract(cell.x + cell.y) - 0.5);
		float b = abs(fract(cell.x - cell.y) - 0.5);
		h = 1.0 - smoothstep(0.05 - fc, 0.11 + fc, min(a, b));
	}
	return vec2(h, h) * inzone;
}

// GLASS'S OWN SHAPE: the relief of ornament [param o] that is the glass itself and not etched into it (flutes, hammering, what an
// ornament of its own raises past where it marks), in meters. It is as deep as it is wide, so eight broad flutes are cut as steeply
// as forty narrow ones; a band runs out over half a flute at its ends; and it fades where a flute comes under a few pixels, where it
// would only alias. [param px]: a pixel across, in meters. Called on every pixel: its relief is bumped by its derivatives
const float SHAPE_DEEP = 0.2;
float glass_shape(vec2 o, vec2 uv, vec2 uv2, float px) {
	float wide = orn == 10 ? 1.0 / (0.9 + orn_count * 0.08) : max(part_own.y / max(orn_count, 1.0), 0.05);
	float ends = min(uv2.x - min(orn_zone.x, orn_zone.y), max(orn_zone.x, orn_zone.y) - uv2.x) * part_own.z;
	float run = orn == 10 ? 1.0 : smoothstep(0.0, wide * 0.5, ends);
	// (flutes run together toward a floor's middle: how many a pixel covers there, not only how wide they are at the girth)
	float crowd = max(px * 100.0 / wide, orn == 10 ? 0.0 : fwidth(uv.x) * orn_count);
	float sharp = 1.0 - smoothstep(0.12, 0.4, crowd);
	return max(o.x - etched(o), 0.0) * orn_depth * SHAPE_DEEP * wide * 0.01 * run * sharp;
}

// The way a wall facing [param n] at [param pos] faces once it has that shape, kept facing the eye ([param v]); a plain wall as it was
vec3 shaped_wall(vec3 n, vec3 pos, vec3 v, float shape) {
	vec3 b = bump(n, pos, shape);
	return shape > 0.0 ? toward_eye(b, v) : n;
}

// What glass facing [param n] where its wall as a whole faces [param wall] does to the view: x how much it turns it aside, 0..1 - a
// flute's flank shows as the glass's edge does, its crest and its groove stay clear - and y how light what it turns it to is: one
// flank of a flute gathers the room's light and the other its dark, so it is seen over a pale ground and a dark one alike
vec2 flank(vec3 n, vec3 wall) {
	vec3 tip = n - wall;
	float on = smoothstep(0.0, 0.35, length(tip));
	return vec2(on, mix(1.0, mix(0.12, 1.15, smoothstep(-0.12, 0.12, dot(tip.xy, vec2(0.7, 0.7)))), on));
}
