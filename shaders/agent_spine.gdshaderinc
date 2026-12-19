// The spine a small agent's body is bent along ([SmallAgentsPart]): points from the head back, each with the bank its turn asks
// for, and the frame at a place down it. `wave` is its undulation: phase (radians), height (m), waves along the body, how much of it
// is sideways.
const int POINTS = 20;

uniform vec4 spine[20];            // each point from the head back: where (m, the node's space), w its bank (radians, left up)
uniform float size = 0.3;          // the agent's length (m)
uniform vec4 wave = vec4(0.0);

vec3 catmull(vec3 a, vec3 b, vec3 c, vec3 d, float k) {
	float k2 = k * k;
	float k3 = k2 * k;
	return 0.5 * (2.0 * b + (c - a) * k + (2.0 * a - 5.0 * b + 4.0 * c - d) * k2 + (3.0 * b - a - 3.0 * c + d) * k3);
}

vec3 toward(vec3 d) {
	float l = length(d);
	return l > 1e-6 ? d / l : vec3(0.0, 0.0, -1.0);
}

// Where the spine is `u` of the way down it, rippling, and the way to its side, its up and its front there.
void spine_at(float u, out vec3 at, out vec3 side, out vec3 lift, out vec3 fw) {
	float f = u * float(POINTS - 1);
	int i = min(int(floor(f)), POINTS - 2);
	float k = f - float(i);
	vec3 p0 = spine[max(i - 1, 0)].xyz;
	vec3 p1 = spine[i].xyz;
	vec3 p2 = spine[i + 1].xyz;
	vec3 p3 = spine[min(i + 2, POINTS - 1)].xyz;
	at = catmull(p0, p1, p2, p3, k);
	fw = toward(mix(toward(p0 - p2), toward(p1 - p3), k));
	float bank = mix(spine[i].w, spine[i + 1].w, k);
	vec3 rt = cross(fw, vec3(0.0, 1.0, 0.0));
	rt = length(rt) > 1e-4 ? normalize(rt) : vec3(1.0, 0.0, 0.0);
	vec3 up = cross(rt, fw);
	side = cos(bank) * rt + sin(bank) * up;
	lift = cos(bank) * up - sin(bank) * rt;
	// the wave travelling down the body, the head held steadier
	float ramp = smoothstep(0.0, 0.3, u) * (0.6 + 0.4 * u);
	float phase = wave.z * 6.2831853 * u - wave.x;
	at += lift * (sin(phase) * wave.y * ramp) + side * (sin(phase + 1.3) * wave.y * wave.w * ramp);
}
