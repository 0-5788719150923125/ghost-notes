shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// A winged dragon bent along its spine, its wings beating ([WyvernBody], [SmallAgentsPart]). Each vertex carries its place down the
// body (UV.x) and where it sits off the spine there (VERTEX, in lengths of the agent); COLOR.r picks its color (a slot over 8),
// COLOR.g shades it, COLOR.b is 1 on a wing: those are bent in two lengths, the hand following the arm, and drawn in and swept back
// as they rise. `wave.x` is the beat's phase as well as the body's: the tail answers the wings.

#include "res://shaders/agent_spine.gdshaderinc"
#include "res://shaders/agent_wings.gdshaderinc"
#include "res://shaders/whole_hash.gdshaderinc"

uniform vec3 body_color : source_color = vec3(0.16, 0.15, 0.14);
uniform vec3 belly_color : source_color = vec3(0.35, 0.3, 0.25);
uniform vec3 skin_color : source_color = vec3(0.35, 0.12, 0.09);
uniform vec3 horn_color : source_color = vec3(0.3, 0.27, 0.23);
uniform float glow = 0.0;

varying vec2 hide;
varying float on_wing;

void vertex() {
	vec3 at;
	vec3 side;
	vec3 lift;
	vec3 fw;
	spine_at(clamp(UV.x, 0.0, 1.0), at, side, lift, fw);
	vec3 p = VERTEX;
	on_wing = COLOR.b;
	hide = UV2;
	float beat = mix(0.1, 1.0, effort);
	float phase = wave.x;
	if (COLOR.b > 0.5) {
		float x = abs(p.x);
		p = wing_bent(p, phase, beat, 1.0, 0.1, 0.25);
		p.y += 0.003 * sin(clock * 17.0 + x * 40.0 + p.z * 30.0) * smoothstep(0.12, 0.4, -p.z);
	}
	// the body heaves against its wings, more at the chest than the head
	at += vec3(0.0, 1.0, 0.0) * size * 0.035 * beat * -sin(phase - 0.5) * (1.0 - 0.6 * smoothstep(0.3, 1.0, UV.x));
	VERTEX = at + (side * p.x + lift * p.y + fw * p.z) * size;
	NORMAL = normalize(side * NORMAL.x + lift * NORMAL.y + fw * NORMAL.z);
}

void fragment() {
	int slot = int(COLOR.r * 8.0 + 0.5);
	vec3 n = normalize(NORMAL);
	if (slot == 2) {
		n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	}
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	vec3 c = body_color;
	float rough = 0.62;
	vec3 through = vec3(0.0);
	if (slot <= 1) {
		// scales in staggered rows, dark between, left out where they are finer than a pixel
		vec2 q = vec2(hide.x * 30.0, hide.y * 110.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = fract(q) - 0.5;
		float px = max(length(dFdx(q)), length(dFdy(q)));
		float scale = mix(1.0 - smoothstep(0.1, 0.62, length(f * vec2(1.0, 0.85))), 0.5, smoothstep(0.3, 1.0, px));
		float blotch = lnoise(hide * vec2(7.0, 26.0), 31u);
		c = (slot == 1 ? belly_color : body_color) * (0.62 + 0.6 * scale) * (0.7 + 0.6 * blotch);
		rough = mix(0.75, 0.42, scale);
		n = normalize(n + vec3(f.x, f.y, 0.0) * 0.35 * (1.0 - smoothstep(0.3, 1.0, px)));
	} else if (slot == 2) {
		// skin: veins branching out from the bones, thinner and lit through toward its edge
		float vein = abs(lnoise(vec2(hide.x * 9.0, hide.y * 3.5), 37u) - 0.5) * 2.0;
		vein = smoothstep(0.0, 0.16, vein);
		c = mix(body_color, skin_color, 0.45 + 0.45 * hide.y) * mix(0.6, 1.0, vein) * (0.8 + 0.4 * lnoise(hide * 14.0, 41u));
		rough = 0.7;
		through = skin_color * 0.75 * mix(0.35, 1.0, vein) * (0.45 + 0.55 * hide.y);
	} else if (slot == 3) {
		c = horn_color;
		rough = 0.45;
	} else if (slot == 4) {
		c = vec3(1.0, 0.45, 0.08);
		EMISSION = c * 1.5;
	}
	NORMAL = n;
	ALBEDO = c * COLOR.g;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	BACKLIGHT = through;
	if (slot != 4) {
		EMISSION = c * glow * 0.3;
	}
}
