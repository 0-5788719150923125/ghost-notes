shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// A small agent's low-poly body bent along its spine ([SerpentBody], [SmallAgentsPart]). Each vertex carries its place along the
// body (UV.x, 0 the head and 1 the tail's end) and where it sits off the spine there (VERTEX: x to the right, y up, z forward, in
// lengths of the agent); the spine is handed each frame as points from the head back, each with the bank its turn asks for. Faces are flat:
// their normal is worked out from the screen, so the mesh carries none. COLOR.r picks the face's color (a slot over 8), COLOR.g
// shades it, UV.y is how much it sways (the whiskers').

#include "res://shaders/agent_spine.gdshaderinc"

uniform float clock = 0.0;         // show time (s), what the whiskers sway by
uniform vec3 body_color : source_color = vec3(0.95, 0.71, 0.19);
uniform vec3 belly_color : source_color = vec3(0.97, 0.9, 0.72);
uniform vec3 mane_color : source_color = vec3(0.85, 0.2, 0.17);
uniform vec3 horn_color : source_color = vec3(0.96, 0.9, 0.68);
uniform float glow = 1.0;

void vertex() {
	float u = clamp(UV.x, 0.0, 1.0);
	vec3 at;
	vec3 side;
	vec3 lift;
	vec3 fw;
	spine_at(u, at, side, lift, fw);
	vec3 off = VERTEX * size;
	float sway = UV.y;
	off.x += sway * sign(VERTEX.x) * 0.02 * size * sin(clock * 2.6 + u * 18.0);
	off.y += sway * 0.025 * size * sin(clock * 2.1 + u * 23.0 + 1.0);
	VERTEX = at + side * off.x + lift * off.y + fw * off.z;
	NORMAL = lift;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	NORMAL = n;
	int slot = int(COLOR.r * 8.0 + 0.5);
	vec3 c = body_color;
	float lit = 0.32;
	if (slot == 1) {
		c = belly_color;
		lit = 0.4;
	} else if (slot == 2) {
		c = mane_color;
		lit = 0.9;
	} else if (slot == 3) {
		c = horn_color;
		lit = 0.55;
	} else if (slot == 4) {
		c = vec3(1.0, 0.95, 0.75);
		lit = 4.0;
	}
	c *= COLOR.g;
	ALBEDO = c;
	ROUGHNESS = 0.4;
	METALLIC = 0.4;
	SPECULAR = 0.7;
	EMISSION = c * glow * lit;
}
