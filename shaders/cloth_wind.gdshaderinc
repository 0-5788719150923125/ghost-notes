// Cloth in the world's one wind ([HungCloth]): a flag streams downwind from its pole whichever way the pole is turned, a thing hung
// by its top swings, a sheet held all round billows - each copy by its own number, from the show's clock and nothing else, so a
// render, a scrub and the live show agree. Include it after show_state.gdshaderinc.
//
// Where it is held is the point `hold`; everything is worked in the thing's own axes, as large as the copy stands (`by`, how much
// larger than it was made along each), so a copy stretched its own way keeps its cloth's length as it turns.
//   cloth: how it is held (1 by its side, 2 by its top, 3 by its corners, 4 all round; 0 no cloth), how far it is from there to
//     its far end and how wide it is (m, as it was made), how stiff (0 cloth, 1 a board)
//   face: the way it faces at rest, and whether a wall stands behind it
const float CLOTH_TURN = 6.2831853;

// The wind as the copy at `model` has it, in its own x and z: its way, as long as it blows hard (0 to 1). On ground bent through
// space (`turned`) the copy's number holds how far it is turned over the level ground, and the wind is that ground's.
vec2 cloth_blow(mat4 model, float own, bool turned) {
	vec4 wind = texelFetch(show_state, ivec2(3, 0), 0);
	if (turned) {
		float a = fract(own * 4096.0) * CLOTH_TURN;
		return vec2(dot(vec2(cos(a), -sin(a)), wind.xy), dot(vec2(sin(a), cos(a)), wind.xy));
	}
	return vec2(dot(normalize(model[0].xyz), vec3(wind.x, 0.0, wind.y)), dot(normalize(model[2].xyz), vec3(wind.x, 0.0, wind.y)));
}

// Whether the scene is told of a wind at all: elsewhere cloth stays as it was made.
bool cloth_told() {
	return texelFetch(show_state, ivec2(3, 0), 0).z > 0.5;
}

// Where the point `r` from the hold (m, as made) is now, as large as it stands.
vec3 cloth_at(vec3 r, vec4 cloth, vec4 face, vec2 blow, vec3 by, float own, float t) {
	vec3 q = r * by;
	float k = length(blow);
	float mine = fract(own * 61.7);
	float beat = CLOTH_TURN * (t * mix(0.42, 0.62, mine) + own * 37.0);
	if (cloth.x < 1.5) {
		// BY ITS SIDE: out along the wind, hanging lower the less it blows, waves running down it
		float f = length(r.xz) / cloth.y;
		float s = length(q.xz);
		float whole = s / max(f, 1e-4);
		float up = smoothstep(0.02, 0.32, k);
		float low = mix(1.25, 0.1, up) + 0.07 * up * sin(beat * 0.31 + mine * 9.0);
		float yaw = 0.16 * sin(beat * 0.37 + mine * 17.0) + 0.05 * sin(beat * 0.9);
		vec2 d = k > 1e-4 ? blow / k : vec2(1.0, 0.0);
		vec2 e = vec2(d.x * cos(yaw) - d.y * sin(yaw), d.x * sin(yaw) + d.y * cos(yaw));
		float along = CLOTH_TURN * (f * 1.15 + q.y / max(whole, 1e-5) * 0.35);
		float wave = sin(along - beat) * mix(0.35, 1.0, up) + 0.4 * up * sin(along * 1.9 - beat * 2.2 + mine * 5.0);
		wave += (1.0 - up) * 1.1 * sin(f * 11.0 + mine * 6.0);
		vec2 on = e * s * cos(low) + vec2(-e.y, e.x) * wave * whole * 0.075 * f * (1.0 - cloth.w);
		return vec3(on.x, q.y - s * sin(low), on.y);
	}
	vec3 n = normalize(face.xyz);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-5, 0.0, 0.0));
	if (cloth.x < 2.5) {
		// BY ITS TOP: it swings about where it hangs, off the wall if one is behind it
		float s = -q.y;
		float f = -r.y / cloth.y;
		float push = dot(vec3(blow.x, 0.0, blow.y), n);
		float sway = (0.02 + 0.13 * k) * sin(beat * 1.3);
		float a = face.w > 0.5 ? 0.28 * max(push, 0.0) + abs(sway) * 0.5 : 0.85 * push + sway;
		a *= mix(1.0, 0.5, cloth.w);
		float out_by = dot(q, n);
		float across = dot(r, right) / max(cloth.z, 1e-5);
		float wave = sin(CLOTH_TURN * (across * 1.1 + f * 0.7) - beat * 1.7) * (0.12 + 0.88 * smoothstep(0.0, 0.5, k));
		wave = (face.w > 0.5 ? wave * 0.5 + 0.5 : wave) * cloth.y * by.y * 0.07 * f * (1.0 - cloth.w);
		return q - n * out_by + vec3(0.0, s, 0.0) + n * (out_by * cos(a) + s * sin(a) + wave) + vec3(0.0, out_by * sin(a) - s * cos(a), 0.0);
	}
	// HELD ALL ROUND, OR BY ITS CORNERS: it fills and falls between
	vec3 down = cross(right, n);
	float u = clamp(dot(r, right) / max(cloth.z, 1e-5) + 0.5, 0.0, 1.0);
	float v = clamp(dot(r, down) / max(cloth.y, 1e-5), 0.0, 1.0);
	float free = cloth.x < 3.5 ? 1.0 - pow(abs(2.0 * u - 1.0) * abs(2.0 * v - 1.0), 2.0) : 16.0 * u * (1.0 - u) * v * (1.0 - v);
	float fill = 0.5 * k + (0.1 + 0.6 * k) * sin(CLOTH_TURN * (u * 1.3 + v * 0.8) - beat * 1.5);
	return q + n * min(cloth.y, cloth.z) * by.y * 0.05 * free * fill * (1.0 - cloth.w);
}

// The point `v` of a mesh held at `hold` and its facing `nrm`, moved: both in the mesh's own space.
void cloth_moved(inout vec3 v, inout vec3 nrm, vec3 hold, vec4 cloth, vec4 face, vec2 blow, vec3 by, float own) {
	float t = show_clock();
	vec3 r = v - hold;
	// (a step along it each way, for the way it faces now)
	vec3 a = normalize(cross(nrm, abs(nrm.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(nrm, a);
	float e = cloth.y * 0.02;
	vec3 at = cloth_at(r, cloth, face, blow, by, own, t);
	vec3 to = cross(cloth_at(r + a * e, cloth, face, blow, by, own, t) - at, cloth_at(r + b * e, cloth, face, blow, by, own, t) - at);
	v = hold + at / by;
	if (dot(to, to) > 1e-30) {
		nrm = normalize(normalize(to) / by);
	}
}
