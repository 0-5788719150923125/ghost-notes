shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// A great bird bent along its spine, its wings beating slowly and held wide between ([RaptorBody], [SmallAgentsPart]). Each vertex
// carries its place down the body (UV.x) and where it sits off the spine there; COLOR.r picks its color (a slot over 8), COLOR.g
// shades it, COLOR.b is 1 on a wing; UV2 is where it is on its feather.

#include "res://shaders/agent_spine.gdshaderinc"
#include "res://shaders/agent_wings.gdshaderinc"
#include "res://shaders/whole_hash.gdshaderinc"

uniform vec3 body_color : source_color = vec3(0.29, 0.2, 0.13);
uniform vec3 belly_color : source_color = vec3(0.4, 0.3, 0.2);
uniform vec3 flight_color : source_color = vec3(0.14, 0.1, 0.07);
uniform vec3 crown_color : source_color = vec3(0.69, 0.48, 0.23);
uniform vec3 horn_color : source_color = vec3(0.85, 0.65, 0.2);
uniform float glow = 0.0;

varying vec2 on;

void vertex() {
	vec3 at;
	vec3 side;
	vec3 lift;
	vec3 fw;
	spine_at(clamp(UV.x, 0.0, 1.0), at, side, lift, fw);
	vec3 p = VERTEX;
	on = UV2;
	float beat = mix(0.05, 0.85, effort * effort);
	if (COLOR.b > 0.5) {
		p = wing_bent(p, wave.x, beat, 0.85, 0.11, -0.04);
		p.y += 0.0025 * sin(clock * 13.0 + abs(p.x) * 30.0) * smoothstep(0.5, 1.0, on.y) * smoothstep(wrist, wrist * 2.0, abs(p.x));
	}
	at += vec3(0.0, 1.0, 0.0) * size * 0.03 * beat * -sin(wave.x - 0.5);
	VERTEX = at + (side * p.x + lift * p.y + fw * p.z) * size;
	NORMAL = normalize(side * NORMAL.x + lift * NORMAL.y + fw * NORMAL.z);
}

void fragment() {
	int slot = int(COLOR.r * 8.0 + 0.5);
	vec3 n = normalize(NORMAL);
	if (COLOR.b > 0.5) {
		n = normalize(n * 0.5 + normalize(cross(dFdx(VERTEX), dFdy(VERTEX))) * sign(dot(cross(dFdx(VERTEX), dFdy(VERTEX)), n) + 1e-6) * 0.5);
	}
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	vec3 c = slot == 0 ? body_color : slot == 1 ? belly_color : slot == 2 ? flight_color : slot == 5 ? crown_color : horn_color;
	float rough = 0.78;
	if (slot == 2 || (COLOR.b > 0.5 && slot < 2)) {
		// a vane: its shaft pale, barred across, paler at its root and its edge, its barbs a faint comb
		float shaft = 1.0 - smoothstep(0.03, 0.09, abs(on.x));
		float bars = smoothstep(0.35, 0.65, lnoise(vec2(on.y * 9.0, abs(on.x) * 1.5), 51u));
		c *= 0.8 + 0.35 * bars * (1.0 - on.y) + 0.12 * abs(on.x);
		c = mix(c, c * 1.9 + 0.03, shaft * 0.6);
		float comb = sin((on.y * 2.0 + abs(on.x) * 0.35) * 90.0);
		c *= 1.0 + 0.08 * comb * (1.0 - smoothstep(0.2, 0.8, fwidth(on.y) * 60.0));
		c *= mix(1.0, 0.62, smoothstep(0.75, 1.0, abs(on.x)));
	} else if (slot == 0 || slot == 1 || slot == 5) {
		// small feathers lying over one another down the body
		vec2 q = vec2(on.x * 22.0, on.y * 42.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = fract(q) - vec2(0.5, 0.0);
		float px = max(length(dFdx(q)), length(dFdy(q)));
		float edge = smoothstep(0.55, 1.0, length(f * vec2(1.1, 0.95)));
		c *= mix(1.12 - 0.5 * edge, 0.95, smoothstep(0.4, 1.2, px)) * (0.8 + 0.4 * lnoise(q * 0.4, 53u));
	} else if (slot == 4) {
		c = vec3(0.95, 0.6, 0.1);
		rough = 0.1;
	} else {
		rough = 0.35;
	}
	NORMAL = n;
	ALBEDO = c * COLOR.g;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	BACKLIGHT = COLOR.b > 0.5 ? c * 0.35 : vec3(0.0);
	EMISSION = c * glow * 0.3;
}
