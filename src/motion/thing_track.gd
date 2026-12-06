extends RefCounted
class_name ThingTrack

## ThingTrack - a thing's pose over a stretch of show time, sampled once off the app's thread and read with a lookup: where a
## scene's hands, acts or rules put the thing each moment, worked out on a worker ([method sample]) and kept clear of what it must
## not pass into ([method kept_out], [KeepOut]) - so a frame only looks it up ([method at]), and what keeps it clear is worked out
## where its motion is, never as it is drawn.
##
## Any scene hands it its own things: a pose function (show time -> where the thing is in the world, or null where nothing holds
## it), the stretch to sample, how often, and the thing's box in its own frame; then what to keep it clear of, as volumes over the
## same stretch - a point it keeps a clearance from, pushed one way (an eye: never pushed round behind it), a ball it keeps out
## of, pushed straight out (a thing it must not pass into), or the ground it is kept above (the floor, a table's top) - each with
## how far either side it looks ahead and how fast its push may rise and fall. Things a hand holds together (one held on the
## other) are kept clear as one group, by one push, so what they do to each other stays as it is. Pure data in, data out; it names
## no scene.
##
## Test: tests/motion/keep_out_unit.gd.

## How often it is sampled (a second), where its stretch begins (show time, s), and its box (in the thing's own frame).
var rate := 30.0
var t0 := 0.0
var box := AABB()
## Each sample's place and turn (a quaternion's x, y, z, w four floats a sample), and whether anything held it then (1) or not
## (0).
var pos := PackedVector3Array()
var rot := PackedFloat32Array()
var held := PackedByteArray()
## How far [method kept_out] moved it, a sample each (empty where nothing has): a smooth push a scene may lay on a pose it works
## out more finely itself ([method push_at]).
var push := PackedVector3Array()
## How far [method swung_from] turned it about its own point [member swing_about] (a tool's tip, in its own space), a quaternion's
## four floats a sample, in the world (empty where it never turned): what keeps a tool working a surface clear of an eye, its tip
## left where it works ([method swung]).
var swing := PackedFloat32Array()
var swing_about := Vector3.ZERO


## The thing [param pose] (`func(t: float) -> Variant`: a Transform3D in the world, or null where nothing holds it) says, sampled
## [param every] times a second from [param from] to [param to] (show time, s); its box [param thing_box], and where it lies while
## nothing holds it ([param lying]: what a thing held is kept off, `set_down`). A worker's.
static func sample(pose: Callable, from: float, to: float, every := 30.0, thing_box := AABB(),
	lying := Transform3D.IDENTITY) -> ThingTrack:
	var out := ThingTrack.new()
	out.rate = every
	out.t0 = from
	out.box = thing_box
	var n := maxi(int(ceil((to - from) * every)) + 1, 1)
	out.pos.resize(n)
	out.rot.resize(n * 4)
	out.held.resize(n)
	for i in n:
		var xf: Variant = pose.call(from + float(i) / every)
		if xf is Transform3D:
			var q := (xf as Transform3D).basis.get_rotation_quaternion()
			out.pos[i] = (xf as Transform3D).origin
			out.rot[i * 4] = q.x
			out.rot[i * 4 + 1] = q.y
			out.rot[i * 4 + 2] = q.z
			out.rot[i * 4 + 3] = q.w
			out.held[i] = 1
		else:
			var q := lying.basis.get_rotation_quaternion()
			out.pos[i] = lying.origin
			out.rot[i * 4] = q.x
			out.rot[i * 4 + 1] = q.y
			out.rot[i * 4 + 2] = q.z
			out.rot[i * 4 + 3] = q.w
	return out


## How many samples it has.
func size() -> int:
	return pos.size()


## Where its stretch ends (show time, s).
func t1() -> float:
	return t0 + float(maxi(pos.size() - 1, 0)) / rate


## Whether show time [param t] is in its stretch.
func covers(t: float) -> bool:
	return not pos.is_empty() and t >= t0 - 1e-6 and t <= t1() + 1e-6


## Sample [param i]'s pose.
func pose(i: int) -> Transform3D:
	var j := clampi(i, 0, pos.size() - 1)
	return Transform3D(Basis(Quaternion(rot[j * 4], rot[j * 4 + 1], rot[j * 4 + 2], rot[j * 4 + 3])), pos[j])


## Where the thing is at show time [param t]: between the samples either side (turned the short way), null outside its stretch or
## where nothing holds it. A lookup.
func at(t: float) -> Variant:
	if not covers(t):
		return null
	var x := clampf((t - t0) * rate, 0.0, float(pos.size() - 1))
	var i := int(x)
	var j := mini(i + 1, pos.size() - 1)
	if held[i] == 0 or held[j] == 0:
		return pose(i) if held[i] == 1 and x - float(i) < 0.5 else (pose(j) if held[j] == 1 and x - float(i) >= 0.5 else null)
	var f := x - float(i)
	var q0 := Quaternion(rot[i * 4], rot[i * 4 + 1], rot[i * 4 + 2], rot[i * 4 + 3])
	var q1 := Quaternion(rot[j * 4], rot[j * 4 + 1], rot[j * 4 + 2], rot[j * 4 + 3])
	return Transform3D(Basis(q0.slerp(q1, f)), pos[i].lerp(pos[j], f))


## How far [method kept_out] moved the thing at show time [param t] (between samples): zero outside its stretch or where it was
## never moved. A lookup.
func push_at(t: float) -> Vector3:
	if push.is_empty() or not covers(t):
		return Vector3.ZERO
	return KeepOut.at(push, rate, t - t0)


## How far it is turned at show time [param t] ([member swing], between samples): none outside its stretch or where it never
## turned. A lookup.
func swing_at(t: float) -> Quaternion:
	if swing.is_empty() or not covers(t):
		return Quaternion.IDENTITY
	var x := clampf((t - t0) * rate, 0.0, float(pos.size() - 1))
	var i := int(x)
	var j := mini(i + 1, pos.size() - 1)
	var q0 := Quaternion(swing[i * 4], swing[i * 4 + 1], swing[i * 4 + 2], swing[i * 4 + 3])
	var q1 := Quaternion(swing[j * 4], swing[j * 4 + 1], swing[j * 4 + 2], swing[j * 4 + 3])
	return q0.slerp(q1, x - float(i))


## Pose [param xf] (where the thing is at show time [param t]) turned as [member swing] has it then, about its own point
## [member swing_about].
func swung(xf: Transform3D, t: float) -> Transform3D:
	var q := swing_at(t)
	if q.is_equal_approx(Quaternion.IDENTITY):
		return xf
	var r := Basis(q)
	var p := xf * swing_about
	return Transform3D(r * xf.basis, p + r * (xf.origin - p))


## How far a tool must turn at each sample to keep its length clear of an eye, its tip where it works ([member swing]): turned
## about its own point [param about] (its tip, in its own space; its length runs from there to its own origin), its pose pushed
## as [member push] has it, so that length keeps [param clear] (m) from [param eyes] (a point a sample) - turned straight away
## from the eye, never further than [param most] (radians), and never so its length points into [param ball] (`{at, r}`, what its
## tip works: its length kept at least [constant SWING_OFF_BALL] off the ball's surface, a cosine). What comes is looked for
## [param window] seconds ahead and eased back as far behind.
func swung_from(eyes: PackedVector3Array, about: Vector3, clear: float, most: float, window: float, ball := {}) -> void:
	var n := size()
	swing_about = about
	var length := about.length()
	if n == 0 or length < 1e-4 or eyes.size() != n:
		swing = PackedFloat32Array()
		return
	var turns := PackedVector3Array()
	turns.resize(n)
	var any := false
	for i in n:
		if held[i] == 0:
			continue
		var xf := pose(i)
		if not push.is_empty():
			xf = xf.translated(push[i])
		var tip := xf * about
		var h := (xf.basis * -about).normalized()
		var v := eyes[i] - tip
		var dv := v.length()
		var s := clampf(v.dot(h), 0.0, length)
		if (v - h * s).length() >= clear or dv < 1e-4:
			continue
		var alpha := acos(clampf(h.dot(v / dv), -1.0, 1.0))
		var want := PI if dv <= clear else asin(clampf(clear / dv, 0.0, 1.0))
		var theta := minf(maxf(want - alpha, 0.0), most)
		var axis := h.cross(v)
		if axis.length() < 1e-5:
			axis = h.cross(Vector3.UP if absf(h.y) < 0.9 else Vector3.RIGHT)
		axis = axis.normalized()
		# (never into what it works: turned back until its length stands off the ball)
		if ball.get("at") is Vector3:
			var out := (tip - (ball["at"] as Vector3)).normalized()
			while theta > 0.01 and (Basis(axis, -theta) * h).dot(out) < SWING_OFF_BALL:
				theta *= 0.8
		if theta > 0.01:
			turns[i] = axis * -theta
			any = true
	if not any:
		swing = PackedFloat32Array()
		return
	# eased: each sample turned as far as the most any turn near it asks, falling off over the window either side
	var w := maxi(int(window * rate), 1)
	swing.resize(n * 4)
	for i in n:
		var best := 0.0
		var way := Vector3.ZERO
		for j in range(maxi(i - w, 0), mini(i + w + 1, n)):
			var m := turns[j].length()
			if m <= 0.0:
				continue
			var k := m * smoothstep(0.0, 1.0, 1.0 - float(absi(j - i)) / float(w + 1))
			best = maxf(best, k)
			way += turns[j] * k
		var q := Quaternion.IDENTITY if best <= 0.0 or way.length() < 1e-6 else Quaternion(way.normalized(), best)
		swing[i * 4] = q.x
		swing[i * 4 + 1] = q.y
		swing[i * 4 + 2] = q.z
		swing[i * 4 + 3] = q.w


## The least a turned tool's length points off the ball its tip works ([method swung_from]): a cosine.
const SWING_OFF_BALL := 0.2


## The tracks [param group] (sampled alike: one stretch, one rate) kept clear of [param volumes], in order, each on top of the
## push the ones before it gave - by one push for all of them where something holds them, so what they do to each other stays as
## it is. A volume:
## - `{kind: "point", at, clear, way, least, most}`: each thing's nearest surface kept `clear` (m) from the point `at` (a Vector3,
##   or a PackedVector3Array a sample each), pushed along `way` (a direction, never another way; zero: straight away from the
##   point) as far as clears it - `least` the least share of `way` that counts as away from the point (a cosine), `most` the
##   furthest it pushes (m);
## - `{kind: "ball", at, r}`: each thing's box kept out of the ball of radius `r` round `at`, pushed straight out of it;
## - `{kind: "set_down", way, clear}`: each thing held kept `clear` (m) off each thing of the group nothing holds then (set down
##   where it lies), pushed along `way` - what is lifted off another never pressed back into it;
## - `{kind: "ground", surfaces, clear}`: each thing's box kept `clear` (m) over the highest of `surfaces` under it ([method
##   KeepOut.box_ground]), pushed straight up - never through the floor or a table's top;
## and each one's `window` (s either side: what is coming is looked for that far ahead and eases off as far behind) and `speed`
## (m/s, how fast the push rises and falls; eased over the window, it gains speed no faster than that over half of it). The push
## laid on, a sample each (zero where nothing came near), kept on each track as its [member push].
static func kept_out(group: Array, volumes: Array) -> PackedVector3Array:
	if group.is_empty():
		return PackedVector3Array()
	var first: ThingTrack = group[0]
	var n := first.size()
	var poses: Array = []
	for g: Variant in group:
		var at: Array = []
		for i in n:
			at.append((g as ThingTrack).pose(i))
		poses.append(at)
	var push := PackedVector3Array()
	push.resize(n)
	for v: Variant in volumes:
		var vol: Dictionary = v
		var so_far := push.duplicate()
		var need := func(i: int, p: Vector3) -> Vector3:
			var most := Vector3.ZERO
			for gi in group.size():
				var g: ThingTrack = group[gi]
				if g.held[i] == 0:
					continue
				var xf: Transform3D = (poses[gi][i] as Transform3D).translated(so_far[i] + p)
				var got := Vector3.ZERO
				if String(vol.get("kind", "")) == "set_down":
					for oi in group.size():
						var o: ThingTrack = group[oi]
						if o.held[i] == 0:
							var off := KeepOut.box_box(xf, g.box, poses[oi][i], o.box,
								(vol.get("way", Vector3.UP) as Vector3).normalized(),
								float(vol.get("clear", 0.0)))
							if off.length() > got.length():
								got = off
				else:
					got = _need_of(vol, xf, g.box, i)
				if got.length() > most.length():
					most = got
			return most
		var add := KeepOut.track(n, first.rate, need, float(vol.get("window", 0.5)), float(vol.get("speed", 0.5)))
		for i in n:
			push[i] += add[i]
	if not KeepOut.moves(push):
		return push
	for g: Variant in group:
		var gt: ThingTrack = g
		gt.push = push
		for i in n:
			if gt.held[i] == 1:
				gt.pos[i] += push[i]
	return push


## How a thing at [param xf] (box [param thing_box]) must move at sample [param i] to stand clear of volume [param vol]: zero
## where it does.
static func _need_of(vol: Dictionary, xf: Transform3D, thing_box: AABB, i: int) -> Vector3:
	var where: Variant = vol.get("at")
	var c: Vector3 = (where as PackedVector3Array)[clampi(i, 0, (where as PackedVector3Array).size() - 1)] \
		if where is PackedVector3Array else (where as Vector3 if where is Vector3 else Vector3.ZERO)
	match String(vol.get("kind", "")):
		"ball":
			return KeepOut.box_ball(xf, thing_box, c, float(vol.get("r", 0.0)))
		"ground":
			return KeepOut.box_ground(xf, thing_box, vol.get("surfaces", []), float(vol.get("clear", 0.0)))
		"point":
			var clear := float(vol.get("clear", 0.0))
			var d := KeepOut.box_point(xf, thing_box, c) - c
			if d.length() >= clear:
				return Vector3.ZERO
			var way: Vector3 = vol.get("way", Vector3.ZERO)
			var most := float(vol.get("most", INF))
			if way.is_zero_approx():
				return (d.normalized() if d.length() > 1e-5 else Vector3.UP) * minf(clear - d.length(), most)
			way = way.normalized()
			if d.length() <= 1e-5:
				return way * minf(most, clear)
			return way * minf((clear - d.length()) / maxf(d.normalized().dot(way), float(vol.get("least", 0.35))), most)
	return Vector3.ZERO
