// The way each of a kind goes, walked ahead of time ([Foraging.Ways]): two rows of `tracks` to one, a column to a step. The first is
// where it is (across and along, cm), how far over the ground, and which way it faces; the second how far it has stepped (its
// lengths), how much it is on its way (2 as it flies; 4 less where it is not there to be seen, LookedAt), what its head and forelegs do (1 feeding, -1 cleaning) and its bank. Include
// it after ground_ways.gdshaderinc.
uniform bool tracked = false;
uniform sampler2D tracks : filter_nearest, repeat_disable;
uniform vec2 track_time = vec2(0.0, 10.0);     // when it begins, and its steps a second

struct Track {
	Going going;
	float over;
	float busy;
	float flying;
	float bank;
	float climbs;
};

// Creature `who` now, and whether there is one
bool track_of(int who, vec3 cam, out Home h, out Track k) {
	ivec2 size = textureSize(tracks, 0);
	h.along = vec2(1.0, 0.0);
	h.ring = 1.0;
	h.own = float(lhash(uint(who) ^ salt) & 65535u) / 65535.0;
	float f = (clock - track_time.x) * track_time.y;
	if (who * 2 + 1 >= size.y || f < 0.0 || f > float(size.x - 1)) {
		h.near_by = 0.0;
		return false;
	}
	int i = min(int(f), size.x - 2);
	float u = f - float(i);
	vec4 a = texelFetch(tracks, ivec2(i, who * 2), 0);
	vec4 b = texelFetch(tracks, ivec2(i + 1, who * 2), 0);
	vec4 c = texelFetch(tracks, ivec2(i, who * 2 + 1), 0);
	vec4 d = texelFetch(tracks, ivec2(i + 1, who * 2 + 1), 0);
	h.near_by = 0.0;
	if (c.y < -1.0) {
		return false;
	}
	d.y = d.y < -1.0 ? c.y : d.y;
	vec4 p = mix(a, b, u);
	vec4 q = mix(c, d, u);
	if (max(c.y, d.y) > 1.01) {
		// (one in the air goes straight, whatever the ground under it does from one step to the next)
		p.z = mix(land_at(a.xy).x + a.z, land_at(b.xy).x + b.z, u) - land_at(p.xy).x;
	}
	h.at = p.xy;
	float far = distance(vec3(p.x, land_at(p.xy).x + p.z, p.y), cam) / out_to;
	h.near_by = gone_far(far, h.own);
	k.going.at = p.xy;
	k.going.yaw = p.w;
	k.going.run = clamp(q.y, 0.0, 1.0);
	k.going.stopped = 1.0 - clamp(q.y * 3.0, 0.0, 1.0);
	k.going.met = 0.0;
	k.going.gone = q.x * long_cm;
	k.going.k = int(clock / 3.0);
	k.over = p.z;
	k.busy = q.z;
	k.flying = clamp(q.y - 1.0, 0.0, 1.0);
	k.bank = q.w;
	k.climbs = clamp((b.z - a.z) / max(distance(a.xy, b.xy), 1e-6), -1.0, 1.5);
	return h.near_by > 0.0;
}

// How the jelly body of creature `who` lies now, as `jelly_way` says it: its front faces as it will, its back as it did.
vec4 jelly_track(int who) {
	int last = textureSize(tracks, 0).x - 1;
	vec3 f = (clock - track_time.x + clamp(long_cm / pace * 0.5, 0.35, 1.0) * vec3(0.0, 1.0, -1.0)) * track_time.y;
	f = clamp(f, vec3(0.0), vec3(float(last)));
	vec3 yaw;
	for (int n = 0; n < 3; n++) {
		int i = int(f[n]);
		yaw[n] = mix(texelFetch(tracks, ivec2(i, who * 2), 0).w, texelFetch(tracks, ivec2(min(i + 1, last), who * 2), 0).w, fract(f[n]));
	}
	vec2 round_by = clamp(yaw.yz - yaw.x, vec2(-0.95), vec2(0.95));
	return vec4(yaw.x, round_by, min(abs(round_by.x - round_by.y) / 1.9, 1.0));
}

// Where the slice of a jelly body `along` its length (its lengths, before its middle) lies from its middle, and how much farther
// round than its middle it faces: one even curve from front to back, so that however sharp its way turns it never folds.
vec3 bowed(vec4 lies, float along) {
	float most = along < 0.0 ? lies.z : lies.y;
	vec2 at = vec2(0.0);
	for (int n = 0; n < 6; n++) {
		float yaw = lies.x + most * min(abs(along) * (float(n) + 0.5) / 3.0, 1.0);
		at += vec2(sin(yaw), cos(yaw)) * along / 6.0;
	}
	return vec3(at, most * min(abs(along) * 2.0, 1.0));
}
