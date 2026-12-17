shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// A small agent's low-poly body bent along its spine ([SerpentBody], [SmallAgentsPart]). Each vertex carries its place along the
// body (UV.x, 0 the head and 1 the tail's end) and where it sits off the spine there (VERTEX: x to the right, y up, z forward, in
// lengths of the agent); the spine is handed each frame as points from the head back, each with the bank its turn asks for. Faces are flat:
// their normal is worked out from the screen, so the mesh carries none. COLOR.r picks the face's color (a slot over 8), COLOR.g
// shades it, UV.y is how much it sways (the whiskers').

const int POINTS = 20;

uniform vec4 spine[20];            // each point from the head back: where (m, the node's space), w its bank (radians, left up)
uniform float size = 0.3;          // the agent's length (m)
uniform vec4 wave = vec4(0.0);     // its undulation: phase (radians), height (m), waves along the body, how much of it is sideways
uniform float clock = 0.0;         // show time (s), what the whiskers sway by
uniform vec3 body_color : source_color = vec3(0.95, 0.71, 0.19);
uniform vec3 belly_color : source_color = vec3(0.97, 0.9, 0.72);
uniform vec3 mane_color : source_color = vec3(0.85, 0.2, 0.17);
uniform vec3 horn_color : source_color = vec3(0.96, 0.9, 0.68);
uniform float glow = 1.0;

vec3 catmull(vec3 a, vec3 b, vec3 c, vec3 d, float k) {
	float k2 = k * k;
	float k3 = k2 * k;
	return 0.5 * (2.0 * b + (c - a) * k + (2.0 * a - 5.0 * b + 4.0 * c - d) * k2 + (3.0 * b - a - 3.0 * c + d) * k3);
}

vec3 toward(vec3 d) {
	float l = length(d);
	return l > 1e-6 ? d / l : vec3(0.0, 0.0, -1.0);
}

void vertex() {
	float u = clamp(UV.x, 0.0, 1.0);
	float f = u * float(POINTS - 1);
	int i = min(int(floor(f)), POINTS - 2);
	float k = f - float(i);
	vec3 p0 = spine[max(i - 1, 0)].xyz;
	vec3 p1 = spine[i].xyz;
	vec3 p2 = spine[i + 1].xyz;
	vec3 p3 = spine[min(i + 2, POINTS - 1)].xyz;
	vec3 at = catmull(p0, p1, p2, p3, k);
	vec3 fw = toward(mix(toward(p0 - p2), toward(p1 - p3), k));
	float bank = mix(spine[i].w, spine[i + 1].w, k);
	vec3 rt = cross(fw, vec3(0.0, 1.0, 0.0));
	rt = length(rt) > 1e-4 ? normalize(rt) : vec3(1.0, 0.0, 0.0);
	vec3 up = cross(rt, fw);
	vec3 side = cos(bank) * rt + sin(bank) * up;
	vec3 lift = cos(bank) * up - sin(bank) * rt;
	// the wave travelling down the body, the head held steadier
	float ramp = smoothstep(0.0, 0.3, u) * (0.6 + 0.4 * u);
	float phase = wave.z * 6.2831853 * u - wave.x;
	at += lift * (sin(phase) * wave.y * ramp) + side * (sin(phase + 1.3) * wave.y * wave.w * ramp);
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
