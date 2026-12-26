// The way each of a kind goes, walked ahead of time ([Foraging.Ways]): two rows of `tracks` to one, a column to a step. The first is
// where it is (across and along, cm), how far over the ground, and which way it faces; the second how far it has stepped (its
// lengths), how much it is on its way (2 as it flies), what its head and forelegs do (1 feeding, -1 cleaning) and its bank. Include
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
	h.shown = 1.0;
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
	vec4 p = mix(a, b, u);
	vec4 q = mix(c, d, u);
	h.at = p.xy;
	float far = distance(vec3(p.x, land_at(p.xy).x + p.z, p.y), cam) / out_to;
	h.near_by = gone_far(far, h.own);
	if (shy > 0.0) {
		h.shown = smoothstep(shy * (1.0 + h.own * 0.5), shy * (1.25 + h.own * 0.6), far * out_to);
	}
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
	return h.near_by > 0.0 && h.shown > 0.0;
}
