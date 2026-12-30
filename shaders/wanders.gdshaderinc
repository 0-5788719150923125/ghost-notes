// A copy that wanders through the air about the place it stands ([Wanders]): a firefly, a moth, a spore, a speck. Its place is three
// slow waves of its own along each axis, so it never jolts and never goes round the same way twice. One with wings beats them and
// looks where it is going. Include it after show_state.gdshaderinc.

uniform vec4 wander_by = vec4(0.0);      // how far from its place (m), how fast (m a second), how much of it up and down, wing beats a second
uniform vec2 wander_light = vec2(0.0);      // how far its light goes down between one flash and the next (0 steady), how long one is (s)
uniform float wander_opens = 0.0;     // how far its wings swing (rad)

vec3 wander_off(float t, float own) {
	vec3 a = vec3(fract(own * 7.31), fract(own * 13.7), fract(own * 23.9)) * TAU;
	float w = wander_by.y / max(wander_by.x, 1e-4);
	t = t * w * (0.75 + 0.5 * fract(own * 5.3)) + own * 91.0;
	vec3 p = sin(vec3(1.0, 1.23, 0.87) * t + a) * 0.5 + sin(vec3(2.17, 1.71, 2.43) * t + a.zxy) * 0.3 + sin(vec3(4.1, 3.6, 3.9) * t + a.yzx) * 0.12;
	return p * wander_by.x * vec3(1.0, wander_by.z, 1.0);
}

// Vertex `v` and normal `n` of a copy whose own number is `own`, standing as `model`; `wing` whether it is of a wing, hung along the
// middle of the thing from front (+z) to back.
void wandered(mat4 model, float own, bool wing, inout vec3 v, inout vec3 n) {
	if (wander_by.x <= 0.0) {
		return;
	}
	float t = show_clock();
	vec3 off = wander_off(t, own);
	if (wander_by.w > 0.0) {
		if (wing) {
			// (it beats in bursts and glides between them)
			float gust = smoothstep(-0.3, 0.5, sin(t * 0.9 + own * 40.0));
			float a = wander_opens * (0.28 + sin((t + own * 9.0) * wander_by.w * TAU) * mix(0.25, 0.85, gust)) * sign(v.x);
			mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
			v.xy = m * v.xy;
			n.xy = m * n.xy;
		}
		vec3 go = wander_off(t + 0.12, own) - off;
		vec3 ahead = normalize(vec3(go.x, go.y * 0.4, go.z) + vec3(1e-5, 0.0, 1e-5));
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
		vec3 by = vec3(length(model[0].xyz), length(model[1].xyz), length(model[2].xyz));
		mat3 faces = mat3(side, cross(ahead, side), ahead);
		vec3 at = model[3].xyz + off + faces * (v * by);
		v = (inverse(model) * vec4(at, 1.0)).xyz;
		n = transpose(mat3(model)) * (faces * n);
		n = normalize(n / max(by * by, vec3(1e-9)));
	} else {
		// (one of those that are not there in a thin spell is drawn down to nothing)
		if (textureSize(show_state, 0).x > 8) {
			v *= smoothstep(0.0, 0.12, 1.0 - texelFetch(show_state, ivec2(8, 0), 0).w - own * 0.88);
		}
		v += (inverse(mat3(model)) * off);
	}
}

// How bright a wanderer is now, of its own light.
float wander_lit(float own) {
	if (wander_light.x <= 0.0) {
		return 1.0;
	}
	float t = show_clock() / max(wander_light.y, 0.05) * (0.7 + 0.6 * fract(own * 3.7)) + own * 17.0;
	return mix(1.0, pow(0.5 + 0.5 * sin(t * TAU), 3.0), wander_light.x);
}
