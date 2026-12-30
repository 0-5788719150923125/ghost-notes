// A modeled thing's surface (see src/world/props.gd): one shader for every opaque material, its
// look procedural - noise in the thing's own space, so nothing tiles and nothing needs a texture.
// Glass is its own shader (prop_glass); what both share is prop_common.gdshaderinc.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Props.MATERIALS: 0 painted, 1 metal, 2 wax, 4 crystal, 5 ceramic, 6 stone, 7 wood, 8 paper,
// 9 leather, 10 fabric, 11 bone, 12 plant, 13 liquid, 14 powder, 15 cream, 16 sponge, 17 plastic. Over each, its surface's texture
// and mottle (prop_common's `surface`).
uniform int kind = 0;
uniform vec3 color : source_color = vec3(0.7);
uniform vec3 color2 : source_color = vec3(0.3);
uniform float polish : hint_range(0.0, 1.0) = 0.5;
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float pattern : hint_range(0.0, 1.0) = 0.5;
uniform float clarity : hint_range(0.0, 1.0) = 0.5;
// a lit candle's wax: its flame's brightness now (0 unlit), which glows in the top of it
uniform float flame = 0.0;
// Work at the table (CardsWork): light of a part's own, 0-1 (a brew lit from within), and the show's time and how hard a
// liquid boils, for a liquid's surface - the time is handed in, never TIME, so a render and a scrub agree
uniform float glow = 0.0;
uniform float show_time = 0.0;
// Each copy glows its own way (Props.build sets it for a part with copies - a heap of coals): 0 the part as one
uniform float apart = 0.0;
uniform float boil = 0.0;
// The paint on a brush's tip (WorkPaint): its color, and how much of it there is (0 clean)
uniform vec4 tip_paint : source_color = vec4(0.0);
// A surface painted (WorkPaint): its paint composed in 2D from its front - its color, and its finish (rough, metallic,
// glittering) - each premultiplied by how much paint there is
uniform sampler2D skin_color : filter_linear, repeat_disable;
uniform sampler2D skin_finish : filter_linear, repeat_disable;
// ...each read over the pixel's footprint at these four places (a rotated grid, shares of the pixel's step along screen x and y)
const vec2 SKIN_TAPS[4] = vec2[4](vec2(0.375, 0.125), vec2(-0.375, -0.125), vec2(-0.125, 0.375), vec2(0.125, -0.375));
#include "res://shaders/whole_hash.gdshaderinc"
#include "res://shaders/show_state.gdshaderinc"
#include "res://shaders/grown.gdshaderinc"
// Whether it is a copy in a scene told of the moment (ShowState): its sun comes and goes with the clouds
uniform bool told = false;
#define CLOTH
// (what is seen through a building's windows, read in the vertex the include below has)
#define ROOMS
#include "res://shaders/rooms_inside.gdshaderinc"
#include "res://shaders/prop_common.gdshaderinc"
#include "res://shaders/rooms_lit.gdshaderinc"
#include "res://shaders/foliage.gdshaderinc"
// This part is a building's windows (rooms_lit.gdshaderinc)
uniform bool window = false;
uniform vec2 copy_wakes = vec2(0.0);
// This part is a mass of leaves ([Crown]), of whatever material: its sheets are cut into them (foliage.gdshaderinc)
uniform bool leafy = false;
// A cutaway, while `cut_on` (a room looked into from outside): what stands between the eye and the box from `cut_lo` to `cut_hi`
// (world, m) is left out, so the box's inside is seen through it. An eye inside the box (and a light inside it) cuts nothing.
uniform float cut_on = 0.0;
uniform vec3 cut_lo = vec3(0.0);
uniform vec3 cut_hi = vec3(0.0);

void fragment() {
	if (handed_off(shown_of, FRAGCOORD.xy)) {
		discard;
	}
	if (cut_on > 0.5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 d = wp - eye;
		float len = length(d);
		vec3 dir = d / max(len, 1e-6);
		vec3 inv = 1.0 / mix(dir, vec3(1e-6), vec3(lessThan(abs(dir), vec3(1e-6))));
		vec3 ta = (cut_lo - eye) * inv;
		vec3 tb = (cut_hi - eye) * inv;
		vec3 tn3 = min(ta, tb);
		vec3 tf3 = max(ta, tb);
		float tn = max(max(tn3.x, tn3.y), tn3.z);
		float tf = min(min(tf3.x, tf3.y), tf3.z);
		// (the box is ahead of this point along the eye's line to it: the point stands in the way)
		if (tn > 0.0 && tf > tn && len < tn) {
			discard;
		}
	}
	float gone = crumble > 0.0 ? crumbled(UV) : 1.0;
	if (gone < 0.0) {
		discard;
	}
	float n1 = fbm(opos * 0.6);
	float n2 = fbm(opos * 3.1 + vec3(7.0));
	vec2 o = ornament(UV, UV2);
	vec3 albedo = color;
	float rough = 1.0 - polish * 0.92;
	float metal = 0.0;
	float spec = 0.5;
	float relief = o.x * orn_depth * (orn == 10 ? 0.0005 : 0.0008);
	float sss = 0.0;
	vec3 back = vec3(0.0);
	float coat = 0.0;
	float coat_rough = 0.2;
	float rim = 0.0;
	vec3 emit = vec3(0.0);
	float inner = 1.0;          // how much of its own light shows here, where that light is in it (GROWN)
	float lit_pale = 0.0;         // ...and how far toward `color2` it is
	vec3 nrm_by = vec3(0.0);    // how far a chip of its face is off the face's way (the thing's space)
	if (kind == 1) {
		// METAL: tarnish and patina gather where the surface is worked and where noise says
		metal = 1.0;
		// its grain fades as it is polished past 0.7: a polished face has none (on a small one the grain's few broad
		// patches would cloud it)
		float worked = 1.0 - smoothstep(0.7, 0.95, polish);
		albedo = color * (1.0 + 0.2 * (n1 - 0.5) * worked);
		rough = clamp(rough + (n2 - 0.5) * 0.14 * worked, 0.04, 1.0);
		float groove = o.x * (1.0 - orn_paint);
		float pm = smoothstep(0.5, 0.85, n1 * 0.55 + n2 * 0.45 + wear * 0.45 - 0.2 + groove * 0.5) * wear;
		albedo = mix(albedo, color2, pm);
		metal = mix(1.0, 0.15, pm);
		rough = mix(rough, 0.8, pm);
		if (pattern > 0.0) {
			vec2 c = cells(opos * 1.3);
			relief += (1.0 - c.x * c.x) * pattern * 0.00035;
		}
	} else if (kind == 2) {
		// WAX: light goes into it and comes back out warm
		albedo = color * (0.93 + 0.1 * n1);
		rough = 0.62 - polish * 0.35;
		sss = 0.25 + 0.3 * clarity;
		back = color * (0.04 + 0.1 * clarity);
		spec = 0.35;
		// The top of a burning candle glows: its flame's light caught in the wax under it (the flame's own light leaves
		// its candle alone)
		emit = color * flame * (0.08 + 0.3 * clarity) * smoothstep(0.55, 1.0, UV2.x);
	} else if (kind == 4) {
		// CRYSTAL: a milky inside, banding, and a glassy skin that catches the flames
		float cloud = fbm(opos * 0.8 + vec3(3.0));
		albedo = mix(color, mix(color, vec3(1.0), 0.5), cloud * (1.0 - clarity));
		float band = smoothstep(0.35, 0.65, sin(banding(n1)) * 0.5 + 0.5) * pattern;
		albedo = mix(albedo, color2, band * 0.75);
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		albedo *= mix(0.55 + 0.25 * clarity, 1.15, fr);
		rough = 0.03 + (1.0 - polish) * 0.3;
		sss = 0.5 + 0.3 * clarity;
		back = albedo * (0.4 + 0.5 * clarity);
		spec = 0.9;
		coat = 0.7;
		coat_rough = 0.03;
	} else if (kind == 5) {
		// CERAMIC: glaze (polish), speckle (pattern), crazing (wear)
		albedo = color * (0.94 + 0.1 * n1);
		albedo = mix(albedo, color2, smoothstep(0.55, 0.85, n1) * 0.35 * (1.0 - pattern * 0.5));
		float speck = step(0.8, vnoise(opos * 9.0)) * pattern;
		albedo *= 1.0 - speck * 0.55;
		vec2 c = cells(opos * 1.6);
		float craze = (1.0 - smoothstep(0.0, 0.05, c.y - c.x)) * wear;
		albedo *= 1.0 - craze * 0.45;
		relief -= craze * 0.0001;
		rough = mix(0.8, 0.07, polish);
		coat = glazed(polish) * 0.8;
		coat_rough = 0.08;
	} else if (kind == 6) {
		// STONE: veins (pattern) - running through it, or round in rings - and flecks (wear)
		float t = (rings > 0.5 || play == 1) ? banding(fbm(opos * 0.7)) * 0.5 : opos.x * 0.8 + opos.y * 0.3 + fbm(opos * 0.7) * 4.0;
		float vein = 1.0 - smoothstep(0.0, 0.06 + 0.12 * (1.0 - pattern), abs(sin(t)));
		albedo = mix(color * (0.88 + 0.24 * n2), color2, vein * pattern);
		float fleck = step(0.86, vnoise(opos * 6.0)) * wear;
		albedo = mix(albedo, color2 * 0.6, fleck);
		rough = mix(0.95, 0.12, polish);
		spec = mix(0.12, 0.5, polish);
		coat = glazed(polish) * 0.4;
	} else if (kind == 7) {
		// WOOD: rings about the part's axis, and the fibers along it
		float d = length(opos.xz) * 0.9 + fbm(opos * vec3(0.35, 0.08, 0.35)) * 2.2 + opos.y * 0.04;
		float ring = smoothstep(0.15, 0.85, abs(fract(d) * 2.0 - 1.0));
		float fiber = fbm(opos * vec3(2.5, 0.25, 2.5));
		albedo = mix(color, color2, ring * pattern * 0.8) * (0.93 + 0.14 * fiber);
		rough = mix(0.82, 0.22, polish);
		coat = glazed(polish) * 0.5;
	} else if (kind == 8) {
		// PAPER: stained where it has been handled
		albedo = color * (0.93 + 0.1 * n2);
		albedo = mix(albedo, color2, smoothstep(0.55, 0.8, fbm(opos * 0.5 + vec3(3.0))) * wear);
		rough = 0.9;
		spec = 0.3;
	} else if (kind == 9) {
		// LEATHER: a pebbled grain, worn paler
		vec2 c = cells(opos * 3.0);
		relief += c.x * 0.00025;
		albedo = color * (0.85 + 0.25 * n2);
		albedo = mix(albedo, color2, smoothstep(0.6, 0.9, n1) * wear);
		rough = mix(0.78, 0.35, polish);
	} else if (kind == 10) {
		// FABRIC: a weave, and velvet's sheen at the edges only. Godot's rim light ignores where the light is (no
		// facing, distance or shadow) and at a fabric's roughness spreads over the whole face, so the sheen is built here.
		// The weave fades out as its repeat (1.1 mm across the diagonal) comes under six pixels and is gone at three:
		// finer, it only aliases into a coarse checker. The branch is the material's, so every pixel of a part takes it
		// and its derivatives are sound
		albedo = color * (0.88 + 0.18 * n1);
		float cm_px = max(length(dFdx(cpos)), length(dFdy(cpos)));
		relief += sin(cpos.x * 40.0) * sin(cpos.z * 40.0 + cpos.y * 40.0) * 0.00004 * (1.0 - smoothstep(0.019, 0.037, cm_px));
		rough = 0.96;
		rim = polish * 0.8 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		spec = 0.25;
	} else if (kind == 11) {
		// BONE: pores, and the yellow of age
		albedo = mix(color, color2, fbm(opos * 0.4) * wear);
		relief -= step(0.85, vnoise(opos * 12.0)) * 0.00008;
		rough = mix(0.7, 0.35, polish);
		sss = 0.2;
		back = albedo * 0.1;
	} else if (kind == 12) {
		// PLANT: fresh or dried (wear), a paler midrib
		albedo = mix(color, color2, wear) * (0.88 + 0.2 * n1);
		float rib = leafy ? 0.0 : 1.0 - smoothstep(0.0, 0.035, abs(UV.x - 0.5));
		albedo = mix(albedo, albedo * 1.35, rib * pattern);
		rough = 0.68;
		sss = 0.3 * (1.0 - wear);
		back = albedo * 0.35 * (1.0 - wear);
	} else if (kind == 13) {
		// LIQUID: a wet surface that is never quite still - slow ripples, and bubbles that rise and break
		// as hard as it `boil`s - with a little light in its depth (clarity) and foam in `color2` (pattern)
		float st = show_time;
		float ripple = vnoise(cpos * 0.35 + vec3(st * 0.31, 0.0, st * 0.23)) * 0.6
			+ vnoise(cpos * 0.9 - vec3(st * 0.52, 0.0, -st * 0.17)) * 0.4;
		relief += (ripple - 0.5) * 0.00045 * (0.35 + boil * 1.4);
		float b = 0.0;
		if (boil > 0.0) {
			// each cell a bubble on its own clock: it swells, then breaks
			vec3 c = cellsid(cpos * vec3(0.7, 0.0, 0.7) + vec3(0.0, 0.0, 0.0));
			float life = fract(st * (0.35 + boil * 0.9) + c.z * 7.0);
			float r = (1.0 - smoothstep(0.08, 0.3, c.x)) * smoothstep(0.0, 0.7, life) * (1.0 - smoothstep(0.85, 1.0, life));
			b = r * step(1.0 - min(boil, 1.0) * 0.6, c.z);
			relief += b * 0.0006;
		}
		albedo = color * (0.82 + 0.2 * ripple);
		albedo = mix(albedo, color2, clamp(smoothstep(0.62, 0.9, fbm(cpos * 0.25 + vec3(st * 0.05)) + b * 0.4) * pattern, 0.0, 1.0));
		rough = 0.03 + (1.0 - polish) * 0.35;
		spec = 0.6;
		coat = 0.8;
		coat_rough = 0.02;
		sss = 0.15 + 0.35 * clarity;
		back = color * 0.25 * clarity;
	} else if (kind == 14) {
		// POWDER: loose fine stuff, matte and soft - snow, flour, ash, salt - a few grains catching the light (pattern)
		albedo = color * (0.9 + 0.16 * n2);
		vec3 c = cellsid(cpos * 7.0 + vec3(part_own.x * 5.0));
		float spark = (1.0 - smoothstep(0.12, 0.28, c.x)) * step(1.0 - pattern * 0.6, c.z);
		albedo = mix(albedo, color2 * 1.3, spark * 0.6);
		rough = mix(0.93, 0.22, spark);
		spec = mix(0.3, 0.9, spark);
		sss = 0.15 + 0.3 * clarity;
		back = color * 0.12 * clarity;
	} else if (kind == 15) {
		// CREAM: a soft waxy paste, swirled where a finger or a brush has been through its top (pattern)
		float swirl = sin(length(cpos.xz - vec2(part_own.x * 3.1, part_own.x * 1.7)) * 9.0 + fbm(cpos * 0.9) * 6.0);
		relief += swirl * pattern * 0.00004;
		albedo = color * (0.95 + 0.06 * n1);
		rough = mix(0.7, 0.18, polish);
		spec = 0.45;
		sss = 0.2 + 0.25 * clarity;
		back = color * 0.12 * clarity;
		coat = glazed(polish) * 0.3;
	} else if (kind == 16) {
		// SPONGE: foam full of fine pores (pattern), soaked with paint where it has been used (wear, in color2)
		vec3 c = cellsid(cpos * (8.0 / max(grain, 0.1)));
		float pore = (1.0 - smoothstep(0.12, 0.32, c.x)) * pattern;
		relief -= pore * 0.0003;
		albedo = mix(color * (0.9 + 0.12 * n2), color2, smoothstep(0.45, 0.8, fbm(cpos * 0.6 + vec3(5.0))) * wear);
		albedo *= 1.0 - pore * 0.45;
		rough = 0.95;
		spec = 0.2;
		sss = 0.3 * clarity;
		back = albedo * 0.15;
	} else if (kind == 17) {
		// PLASTIC: molded, its color all through - satin to glossy as its polish says, no clear coat over it, scuffed and yellowed
		// toward color2 where it is worn
		float scuff = smoothstep(0.55, 0.9, n1 * 0.6 + n2 * 0.4) * wear;
		albedo = mix(color * (0.97 + 0.04 * n2), color2, scuff * 0.6);
		rough = clamp(mix(0.8, 0.16, polish) + scuff * 0.15, 0.05, 1.0);
		spec = 0.45;
	} else if (kind == 18 && play == 9) {
		// GROWN: clear stone with nothing cut about it. What is in it is read along the way the eye goes in: sheets of old
		// breaks, each bright where it faces a light's way, and milk where it is rooted; its faces are stepped and chipped
		vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 into = refract(-v_w, n_w, 0.64);
		float slant = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float fr = pow(slant, 4.0);
		float size = max(grain, 0.05);
		float px = max(length(dFdx(cpos)), length(dFdy(cpos))) / size;
		vec3 base = cpos / size + vec3(part_own.x * 17.0, 3.0, inst_own * 31.0);
		float sheets = 0.0;
		float milk = 0.0;
		for (int i = 0; i < 3; i++) {
			vec3 q = base + into * (0.35 + float(i) * 1.15);
			vec3 bent = q * vec3(0.5, 0.31, 0.44) + vec3(float(i) * 5.7);
			// (a sheet is where a slow field crosses its middle, broken off by another)
			float sheet = 1.0 - smoothstep(0.0, 0.014 + px * 0.2, abs(vnoise(bent) - 0.5));
			sheets += sheet * smoothstep(0.42, 0.7, vnoise(bent * 2.3 + vec3(9.0))) * (1.0 - 0.25 * float(i));
			milk += fbm(q * 0.6) * 0.34;
		}
		milk = smoothstep(0.52, 0.8, milk) * (1.0 - clarity);
		// a face's own steps and chips, each a little off the face's way
		vec3 chip = cellsid(base * vec3(1.1, 0.45, 1.1) + vec3(vnoise(base * 1.7)) * 0.8);
		float chipped = smoothstep(0.62, 0.7, vnoise(base * 0.55 + vec3(21.0)));
		// (level again where two meet: a seam is a pixel wide, and glints as a dotted line)
		float seen = (1.0 - smoothstep(0.2, 0.9, px)) * smoothstep(0.0, 0.1 + px * 2.0, chip.y - chip.x);
		nrm_by = tipped(chip.z, 0.10 + 0.5 * chipped) * seen;
		// what it throws back of the stones round it, a face at a time
		vec3 back_to = reflect(-v_w, n_w) + nrm_by;
		float thrown = smoothstep(0.58, 0.68, vnoise(back_to * 3.4 + vec3(part_own.x * 9.0, inst_own * 13.0, 0.0)));
		float deep = vnoise(base * 0.4 + into * 1.6);
		albedo = mix(color * color * 0.3, color2, clamp(milk * 0.8 + sheets * pattern * 0.35 + chipped * 0.05, 0.0, 1.0));
		metal = 0.25 * (1.0 - milk);
		rough = mix(0.04, 0.34, clamp(chipped * chip.y + milk * 0.5, 0.0, 1.0)) + (1.0 - polish) * 0.3;
		spec = 0.95;
		// (its light is in it, never on it: dark across its middle, gathered in its breaks and where it is thin)
		inner = 0.04 + 0.7 * smoothstep(0.45, 0.85, deep) + 1.3 * sheets * pattern + 0.4 * milk + thrown * (0.55 + 1.6 * fr) + 0.7 * fr;
		lit_pale = clamp(inner - 0.9, 0.0, 0.7);
	} else if (kind == 18) {
		// GEM: a tinted mirror over a depth of broken planes, each lit or dark by the way it is looked into
		vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 into = refract(-v_w, n_w, 0.62);
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		float near = 1.0 - smoothstep(0.1, 0.7, max(length(dFdx(cpos)), length(dFdy(cpos))) / max(grain, 0.1));
		float flash = 0.0;
		float plane = 0.0;
		for (int i = 0; i < 3; i++) {
			float deep = float(i) * 1.7 + 0.9;
			vec3 q = cpos / max(grain, 0.1) + into * deep + vec3(part_own.x * 7.0 + float(i) * 3.3);
			vec3 c = cellsid(q * vec3(0.8, 0.28, 0.8));
			plane += (c.z - 0.5) * 0.5;
			// (one shines while the eye is the way its own face looks)
			float way = fract(c.z * 17.0 + dot(into, vec3(1.9, 1.1, 1.6)) * 1.4);
			flash += smoothstep(1.0 - pattern * 0.3, 1.0, 1.0 - abs(way * 2.0 - 1.0)) * (1.0 - smoothstep(0.45, 0.8, c.x));
		}
		vec3 pure = color * color * (1.0 + 0.5 * clarity);
		albedo = mix(color, pure, clarity) * (0.75 + plane * 0.7 * near);
		albedo = mix(albedo, color * 1.3 + 0.12, fr * 0.7);
		metal = 0.72;
		rough = 0.02 + (1.0 - polish) * 0.3;
		spec = 0.95;
		emit = (color * 0.06 * clarity * (1.0 + plane) + mix(color, vec3(1.0), 0.35) * flash * 0.55 * near) * (1.0 - fr);
	} else {
		// PAINTED or lacquered: a color, as glossy as its polish
		albedo = color * (0.95 + 0.08 * n1);
		rough = mix(0.85, 0.12, polish);
		coat = glazed(polish) * 0.6;
	}
	// THE SURFACE (Props.TEXTURES): relief worked all over it, its hollows rougher, darker and dull; and how unevenly it is polished
	float occl = 1.0;
	albedo = surface(albedo, color2, rough, coat, relief, spec, occl);
	if (crumble > 0.0) {
		albedo = crumble_detail(albedo, color2, gone, rough, relief, occl);
	}
	// ...and what a copy in a wide place has besides, as fine as it is seen (rich.gdshaderinc): matte stuff the most, a mirror none
	vec2 fine = vec2(0.0);
	if (rich > 0.0) {
		float px = max(length(dFdx(cpos)), length(dFdy(cpos)));
		float dull = rich * (kind == 13 || kind == 18 ? 0.0 : (kind == 4 || kind == 1 || kind == 17 ? 0.3 : 1.0)) * mix(1.0, 0.3, polish);
		fine = grained(cpos + vec3(part_own.x * 13.0), px) * dull;
		albedo = toned(albedo, (rich_in * vec4(cpos * 0.01, 1.0)).xyz, normalize(onrm + vec3(0.0, 1e-6, 0.0)).y, inst_own);
		// (its hollows deeper in color, its crests dry and pale)
		albedo *= 1.0 + fine.y * mix(vec3(0.42), vec3(0.3, 0.38, 0.55), step(fine.y, 0.0));
		rough = clamp(rough - fine.y * 0.22, 0.03, 1.0);
		relief += fine.x * 0.16 * length(dFdx(VERTEX)) / max(length(dFdx(cpos)), 1e-9);
	}
	// Light of its own (CardsWork's `glow`): the color itself, lit from inside; a part's copies each get their own share,
	// wandering on a slow clock of their own, never in step
	float own = 1.0;
	if (apart > 0.0) {
		float wander = vnoise(vec3(show_time * 0.21 + tag * 37.0, tag * 53.0, 1.0)) * 0.65
			+ vnoise(vec3(show_time * 0.57 + tag * 11.0, 2.0, tag * 71.0)) * 0.35;
		own = mix(1.0, (0.6 + 0.8 * fract(tag * 7.31)) * (0.55 + 0.9 * wander), apart);
	}
	float on_now = told ? woken(copy_wakes, inst_own) : 1.0;
	if (window && instanced && glow > 0.0 && copy_insides.x > 0.0) {
		// who lives behind it, seen into (divided by the copy's tint, which EMISSION is multiplied by)
		emit += inside_light(inst_own, inst_wpos, INV_VIEW_MATRIX[3].xyz, inst_wnrm, show_clock()) * copy_glow * on_now / max(inst_tint, vec3(0.05));
		albedo = vec3(0.012, 0.016, 0.02);
		rough = 0.12;
		spec = 0.35;
		metal = 0.0;
	} else if (window && instanced && glow > 0.0 && copy_rooms.x > 0.0) {
		// a room behind its glass: what is lit in it falls off toward its edges, and one with nobody in it is dark glass
		vec3 room = room_light(inst_own, tag + part_own.x) * on_now;
		emit += color * room * (0.7 + 0.6 * n2) * glow * inst_lit * 1.6;
		albedo = mix(vec3(0.035, 0.04, 0.05), albedo, min(room.r, 1.0) * 0.5);
	} else {
		emit += mix(color, color2, lit_pale) * inner * (glow * own * inst_lit + inst_glow) * 1.6 * on_now;
	}
	// ...and a copy's lit windows, in their own color (divided by the copy's tint, which EMISSION is multiplied by)
	emit += copy_window_light(tag, length(VERTEX)) * on_now / max(inst_tint, vec3(0.05));
	// The play of light (Props.PLAYS). Where the flames are is the renderer's business, so what catches them is made of
	// surface: a patch of layers or a flake is a small mirror facing its own way, colored as a metal is
	vec3 nrm = NORMAL;
	if (dot(nrm_by, nrm_by) > 0.0) {
		vec3 by = mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * nrm_by);
		nrm = normalize(nrm + normalize(by) * length(nrm_by));
	}
	if (leafy) {
		if (UV.x >= 8.0) {
			vec2 p = vec2((fract(UV.x) - 0.5) / 0.48 * SHEET_ACROSS, UV.y);
			vec2 at = vec2(UV.x / 0.96 * 2.0 * SHEET_ACROSS, UV.y);
			Leaf leaf = leaf_at(p, floor(UV.x), max(length(dFdx(at)), length(dFdy(at))));
			if (leaf.there < 0.5) {
				discard;
			}
			albedo *= leaf_shade(leaf, UV.y) * leaf_hue(leaf, UV.y);
			nrm = normalize(nrm + vec3(leaf.tilt, 0.0) * 0.4);
		} else {
			// what is behind them: darker leaves as large as theirs, with nothing between them where it turns away from the eye
			vec3 at = cpos / max(part_own.y * 0.08, 0.01);
			Leaf leaf = leaf_behind(at, onrm, max(length(dFdx(at)), length(dFdy(at))));
			if (leaf.there < 0.5 && abs(dot(normalize(nrm), VIEW)) < 0.55) {
				discard;
			}
			albedo *= 0.16 + 0.85 * leaf.tone;
			nrm = normalize(nrm + vec3(leaf.tilt, 0.0) * 0.5);
			spec = 0.0;
		}
		relief = 0.0;
		rough = max(rough, 0.6);
		spec = min(spec, 0.12);
		sss = 0.0;
		back = albedo * 0.5;
	}
	vec3 tilt = vec3(0.0);      // the mirrors' facing, a nudge to the normal (the thing's space)
	float mirror = 0.0;         // how much of the surface here is one
	float aniso = 0.0;
	if (play == 1) {
		// SILK: fibers spread the light into a band across them, which slides as it turns; its
		// stripes are the banding above, laid across the fibers
		if (kind != 4 && kind != 6) {
			albedo = mix(albedo, color2, smoothstep(0.35, 0.65, sin(banding(n1)) * 0.5 + 0.5) * pattern);
		}
		// the fibers' light is spread broad across them whatever the polish (the coat keeps the
		// polish), and takes the stone's color
		aniso = 0.9;
		rough = 0.42;
		metal = max(metal, 0.5);
		spec = 0.8;
	} else if (play == 2) {
		// FLASH: layers inside lying in broad, streaky patches, tipped as they lie - a facing that
		// wanders slowly across the stone, so a whole patch catches a light at once - and throwing
		// back a color near `color2`, dark until it faces one
		vec3 q = lpos / max(grain, 0.1) + vec3(tag * 19.0);
		mirror = smoothstep(0.44, 0.62, fbm(q * vec3(0.35, 0.9, 0.35)));
		tilt = (vec3(fbm(q * 0.3 + vec3(3.1)), fbm(q * 0.3 + vec3(7.7)), fbm(q * 0.3 + vec3(13.3))) - 0.5) * 1.4;
		vec3 hsv = rgb2hsv(color2);
		float h = fract(hsv.x + (fbm(q * 0.5 + vec3(21.0)) - 0.5) * 0.18 - (1.0 - dot(NORMAL, VIEW)) * 0.06);
		albedo = mix(albedo, hsv2rgb(vec3(h, max(hsv.y, 0.75), max(hsv.z, 0.85))), mirror);
		rough = mix(rough, 0.32, mirror);
	} else if (play == 3) {
		// FIRE: small patches of every color side by side, the color shifting as it turns - seen in
		// any light, and brightest where a patch catches a flame
		vec3 c = cellsid(lpos / max(grain * 0.35, 0.05) + vec3(tag * 23.0));
		float colored = step(0.25, c.z);
		tilt = tipped(c.z, 0.25);
		float h = fract(c.z * 7.13 + (1.0 - dot(NORMAL, VIEW)) * 0.6);
		albedo = mix(albedo, hsv2rgb(vec3(h, 0.8, 1.0)), colored * 0.75);
		rough = mix(rough, 0.18, colored);
		mirror = colored * 0.6;
	} else if (play == 4) {
		// GLITTER: tiny flat flakes of `color2` all through it, each facing its own way, so a few at a time catch a
		// flame; a flake is mostly its color and a little mirror (all mirror, it would show only the dim room it faces,
		// a dark disc)
		vec3 c = cellsid(cpos * 7.5 + vec3(part_own.x * 3.0));
		float flake = (1.0 - smoothstep(0.26, 0.36, c.x)) * step(0.45, c.z);
		tilt = tipped(c.z, 0.65);
		albedo = mix(albedo, color2 * 1.25, flake);
		rough = mix(rough, 0.07, flake);
		mirror = flake * 0.3;
	} else if (play == 5) {
		// RAINBOW: a thin film over it, colored by its thickness and the angle it is seen at, in what it reflects, so
		// a black stone stays black but for its sheen; a pale body keeps its own light under it
		float pale = smoothstep(0.25, 0.8, dot(color, vec3(0.299, 0.587, 0.114)));
		albedo = mix(albedo, film(NORMAL, VIEW, color) * mix(0.6, 1.0, dot(color, vec3(0.333))), mix(0.8, 0.45, pale));
		metal = max(metal, mix(0.85, 0.3, pale));
		rough = clamp(rough, 0.12, 0.3);
	} else if (play == 7) {
		// COATED: an even coating that takes the glare off, what it reflects faint and tinted by the angle
		albedo = mix(albedo, coating(NORMAL, VIEW, color2) * 0.15, 0.7);
		metal = max(metal, 0.9);
		rough = min(rough, 0.1);
	} else if (play == 8) {
		// SLICK: dark and wet, a film of `color2`'s hues over it that shows at its edges and in thin contours where it lies
		// thickest, each layer a little further along the hues than the last
		float slant = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 hue = rgb2hsv(color2);
		float layers = fbm(opos * 0.55 + vec3(3.0)) * 3.0 + slant * 1.6;
		float band = smoothstep(0.55, 1.0, 1.0 - abs(fract(layers) * 2.0 - 1.0));
		float shows = clamp(pow(slant, 2.6) * 0.9 + band * mix(0.05, 0.4, slant * slant), 0.0, 1.0);
		vec3 sheen = hsv2rgb(vec3(fract(hue.x + (abs(fract(layers * 0.5) * 2.0 - 1.0) - 0.6) * 0.16), clamp(hue.y, 0.0, 0.9), max(hue.z, 0.5)));
		albedo = mix(albedo, sheen, shows);
		metal = max(metal, shows * 0.75);
		rough = mix(rough, 0.2, 0.7);
	} else if (play == 6) {
		// GLOW: a soft light of `color2` under the surface, strongest where it is seen straight on -
		// so it floats as it turns
		float billow = smoothstep(0.3, 0.8, fbm(lpos / max(grain, 0.05) * 0.5 + vec3(11.0)));
		float g = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (0.35 + 0.65 * billow);
		albedo = mix(albedo, color2 * 1.15, g * 0.75);
		sss = max(sss, 0.55);
	}
	// The paint on a brush's tip, the end half of its hairs (from 0.55 of the way up), wet and glossy (rough 0.3): read
	// over hair of any color as a sheen where its own color is near the hair's
	if (bristle_len > 0.0 && tip_paint.a > 0.0) {
		// (thinner on the core, the hairs inside: they carry less of it than the hairs outside - Bristles.CORE_WET)
		float wet = tip_paint.a * smoothstep(0.4, 0.85, UV2.x) * (UV.x > 1.5 ? BRISTLE_CORE_WET : 1.0);
		albedo = mix(albedo, tip_paint.rgb, wet);
		rough = mix(rough, 0.15, wet);
		spec = max(spec, mix(spec, 0.7, wet));
	}
	// A SURFACE PAINTED from its front: the paint composed for it, laid over what it is - its color where there is paint,
	// its finish as rough, metallic or glittering as that paint is - and only where the surface faces that front
	float painted = 0.0;
	float glit = 0.0;
	if (skinned) {
		vec2 suv = skin_at.xy;
		// (...as much of it as the pixel covers: four taps across the pixel's own footprint on the paint, colors kept
		// pre-multiplied; sampled once, a line under a pixel wide on a surface lying back from the camera comes and goes)
		vec2 fx = dFdx(suv);
		vec2 fy = dFdy(suv);
		vec4 sc = vec4(0.0);
		vec4 sf = vec4(0.0);
		for (int k = 0; k < 4; k++) {
			vec2 o = SKIN_TAPS[k];
			vec2 at = suv + fx * o.x + fy * o.y;
			sc += texture(skin_color, at) * 0.25;
			sf += texture(skin_finish, at) * 0.25;
		}
		float on = sc.a * smoothstep(0.02, 0.25, skin_at.z) * step(0.0, suv.x) * step(suv.x, 1.0) * step(0.0, suv.y) * step(suv.y, 1.0);
		vec3 pc = sc.a > 1e-4 ? sc.rgb / sc.a : vec3(0.0);
		pc = pow(clamp(pc, 0.0, 1.0), vec3(2.2));
		vec3 pf = sf.a > 1e-4 ? sf.rgb / sf.a : vec3(0.6, 0.0, 0.0);
		albedo = mix(albedo, pc, on);
		rough = mix(rough, pf.r, on);
		metal = mix(metal, pf.g, on);
		coat = mix(coat, smoothstep(0.25, 0.05, pf.r) * 0.9, on);
		coat_rough = mix(coat_rough, 0.03, on * smoothstep(0.25, 0.05, pf.r));
		sss = mix(sss, 0.0, on);
		spec = mix(spec, 0.5, on);
		painted = on;
		glit = pf.b * on;
		// a little body where it is laid on thick
		relief += on * 0.00003;
	}
	if (glit > 0.0) {
		// Glitter in the paint: flakes of it, each its own little mirror
		vec3 gc = cellsid(cpos * 14.0 + vec3(part_own.x * 3.0));
		float flake = (1.0 - smoothstep(0.22, 0.32, gc.x)) * step(0.4, gc.z) * glit;
		tilt = tipped(gc.z, 0.7) * flake;
		albedo = mix(albedo, min(albedo * 1.6 + vec3(0.08), vec3(1.0)), flake);
		rough = mix(rough, 0.06, flake);
		mirror = max(mirror, flake * 0.45);
	}
	if (mirror > 0.0) {
		vec3 tv = mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * tilt);
		tv = length(tv) > 1e-6 ? normalize(tv) * length(tilt) : vec3(0.0);
		nrm = normalize(mix(nrm, normalize(nrm + tv), mirror));
		metal = mix(metal, 1.0, mirror);
	}
	// paint or inlay where the ornament is
	if (orn_paint > 0.0) {
		float m = o.y * orn_paint;
		albedo = mix(albedo, orn_color, m);
		metal = mix(metal, kind == 1 ? 0.3 : 0.0, m);
		rough = mix(rough, 0.45, m);
	}
	// How shut in the surface is (a sculpt's UV2.y, Props._cavity; 0 on every other shape): a socket's depths, a groove,
	// the hollow under an arch see less of the room
	float cave = smoothstep(0.05, 0.75, UV2.y);
	albedo *= 1.0 - 0.7 * cave;
	AO = (1.0 - 0.9 * cave) * occl;
	AO_LIGHT_AFFECT = 0.8;
	// few real surfaces reflect more than this much of the light (a white wax at its full value blows out beside a flame)
	ALBEDO = albedo * 0.84 * inst_tint;
	if (told) {
		ALBEDO = climed_built(clouded(ALBEDO, inst_wpos), (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, inst_wnrm.y);
	}
	// (under an open sky, black at night, there is little for metal to reflect: it keeps some of its own color, but where it is
	// polished to be looked into)
	METALLIC = told ? metal * mix(0.5, 1.0, smoothstep(0.72, 0.97, polish)) : metal;
	SPECULAR = spec;
	nrm = toward_eye(bump(nrm, VERTEX, relief), VIEW);
	NORMAL = nrm;
	// Specular anti-aliasing (Tokuyoshi and Kaplanyan's): where the normal turns within a pixel - a thin ring, a rim, a leg
	// seen edge on - the highlight is widened by how much it turns, so polished metal stays bright without crawling. A face
	// that turns slowly keeps the roughness it was given
	vec3 dnx = dFdx(nrm);
	vec3 dny = dFdy(nrm);
	float turn_px = min(0.5 * (dot(dnx, dnx) + dot(dny, dny)), 0.18);
	float a2 = rough * rough * rough * rough;
	ROUGHNESS = sqrt(sqrt(clamp(a2 + turn_px, 0.0, 1.0)));
	// The frame the light reads fibers in: a silky stone's fibers spread its light across them - the flow turns the
	// frame a quarter round, so the broad axis lies across the fibers (the meshes carry no tangents, so it is built here)
	vec3 fv = mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * fibers());
	vec3 tg = fv - nrm * dot(nrm, fv);
	if (length(tg) < 1e-4) {
		tg = cross(nrm, abs(nrm.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0));
	}
	TANGENT = normalize(tg);
	BINORMAL = normalize(cross(nrm, TANGENT));
	ANISOTROPY = aniso;
	ANISOTROPY_FLOW = vec2(0.0, 1.0);
	EMISSION = emit * inst_tint;
	SSS_STRENGTH = sss;
	BACKLIGHT = back;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = coat_rough;
	RIM = rim;
	RIM_TINT = 0.6;
}
