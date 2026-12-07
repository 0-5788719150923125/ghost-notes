extends "res://tests/unit_ok_case.gd"

## keep_out_unit - what keeps a moving thing clear ([KeepOut]) and a thing's pose over show time ([ThingTrack]). It holds:
##
## - a push that keeps one way is never less than any sample asks, nothing is left needed once it is laid on, it rises and falls
##   no faster than its speed, and it is nothing far from what it keeps clear of (control: the need itself jumps faster than
##   that);
## - the measures: a box pushed off another along a way stands as clear as asked, a box and a capsule pushed out of a ball stand
##   out of it, a box's nearest point to a point;
## - a thing's track is sampled where something holds it and lies where it is set down otherwise, read between its samples,
##   nothing outside its stretch;
## - two things held together kept clear of a passing point by one push: both moved alike, always the one way, neither nearer than
##   the clearance where they are held (control: unpushed, the point comes inside it);
## - a thing lifted off another kept off it where the other is set down (control: without it, pressed into it);
## - a thing carried low across a table kept over its top and, past its edge, over the floor, by a push that only lifts (control:
##   unkept, its way dips through the top); one carried under the table is never lifted onto it;
## - a tool working a ball, an eye passing over its handle: turned about its tip, its length kept as clear of the eye as asked
##   wherever it can turn that far, its tip never moved, never turned to point into the ball, and eased (control: unturned, the
##   eye comes inside the clearance).
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=keep_out_unit`)


func _init() -> void:
	_check_push()
	_check_measures()
	_check_track()
	_check_group()
	_check_set_down()
	_check_ground()
	_check_swing()
	print("keep_out_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## A point sweeping along x past a ball needs pushing up where it would pass into it.
func _check_push() -> void:
	var rate := 30.0
	var n := 181
	var ball := Vector3(0.0, 0.0, 0.0)
	var r := 0.1
	var at := func(i: int) -> Vector3: return Vector3(-0.6 + 1.2 * float(i) / float(n - 1), 0.02, 0.0)
	var need := func(i: int, p: Vector3) -> Vector3:
		var q: Vector3 = at.call(i) + p
		var d := q - ball
		if d.length() >= r:
			return Vector3.ZERO
		# (the one way: up, as far as clears it)
		var up := sqrt(maxf(r * r - d.x * d.x - d.z * d.z, 0.0)) - d.y
		return Vector3(0.0, maxf(up, 0.0), 0.0)
	var speed := 0.3
	var push := KeepOut.track(n, rate, need, 0.4, speed)
	var raw := PackedFloat32Array()
	var short := 0.0
	var left := 0.0
	var step := 0.0
	var raw_step := 0.0
	for i in n:
		var asked: Vector3 = need.call(i, Vector3.ZERO)
		raw.append(asked.y)
		short = maxf(short, asked.y - push[i].y)
		left = maxf(left, (need.call(i, push[i]) as Vector3).length())
		if i > 0:
			step = maxf(step, absf(push[i].y - push[i - 1].y))
			raw_step = maxf(raw_step, absf(raw[i] - raw[i - 1]))
	_ok(short <= 1e-5 and left <= 1e-4, "a push one way is never less than asked (%.6f short) and leaves nothing needed (%.6f)"
		% [short, left])
	_ok(step <= speed / rate * 1.05, "it rises and falls no faster than its speed (%.4f m a sample, at most %.4f)"
		% [step, speed / rate])
	_ok(raw_step > speed / rate * 1.5, "control: what is asked jumps faster (%.4f m a sample)" % raw_step)
	_ok(push[0].is_zero_approx() and push[n - 1].is_zero_approx() and KeepOut.moves(push), "nothing is pushed far from it")
	var none := KeepOut.track(n, rate, func(_i: int, _p: Vector3) -> Vector3: return Vector3.ZERO, 0.4, speed)
	_ok(not KeepOut.moves(none), "control: where nothing is asked nothing moves")


func _check_measures() -> void:
	var box := AABB(Vector3(-0.05, 0.0, -0.02), Vector3(0.1, 0.03, 0.04))
	var under := Transform3D.IDENTITY
	var over := Transform3D(Basis.IDENTITY, Vector3(0.01, 0.02, 0.0))
	var off := KeepOut.box_box(over, box, under, box, Vector3.UP, 0.002)
	_ok(absf(off.y - 0.012) < 1e-4 and absf(off.x) < 1e-6, "a box 1 cm into another is pushed up 1.2 cm to stand 2 mm clear (%s)"
		% str(off))
	_ok(KeepOut.box_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)), box, under, box, Vector3.UP).is_zero_approx(),
		"control: a box apart from it is not pushed")
	var c := Vector3(0.0, 0.1, 0.0)
	var v := KeepOut.box_ball(under, box, c, 0.09)
	_ok(KeepOut.box_ball(under.translated(v), box, c, 0.09).length() < 1e-5 and v.y < 0.0,
		"a box pushed out of a ball stands out of it")
	var s := KeepOut.segment_ball(Vector3(-0.2, 0.05, 0.0), Vector3(0.2, 0.05, 0.0), 0.01, Vector3.ZERO, 0.1)
	_ok(absf(s.y - 0.06) < 1e-5, "a capsule through a ball is pushed out of it (%s)" % str(s))
	_ok(KeepOut.box_point(under, box, Vector3(1.0, 0.0, 0.0)).is_equal_approx(Vector3(0.05, 0.0, 0.0)),
		"a box's nearest point to a point")


func _check_track() -> void:
	var lying := Transform3D(Basis.IDENTITY, Vector3(0.0, -1.0, 0.0))
	var pose := func(t: float) -> Variant: return Transform3D(Basis(Vector3.UP, t), Vector3(t, 0.0, 0.0)) if t >= 1.0 and t <= 2.0 else null
	var tr := ThingTrack.sample(pose, 0.0, 3.0, 30.0, AABB(), lying)
	var mid: Variant = tr.at(1.5)
	_ok(mid is Transform3D and absf((mid as Transform3D).origin.x - 1.5) < 1e-3,
		"a track is read between its samples where it is held")
	_ok(tr.at(0.5) == null and tr.at(2.6) == null and tr.at(3.5) == null and tr.pose(10).origin.is_equal_approx(lying.origin),
		"nothing outside its stretch or where nothing holds it, lying where it was set down")
	_ok(tr.push_at(1.5).is_zero_approx(), "control: a track kept clear of nothing is pushed nowhere")


## Two blocks held one on the other while a point passes close in front: one push for both, one way.
func _check_group() -> void:
	var box := AABB(Vector3(-0.05, 0.0, -0.02), Vector3(0.1, 0.03, 0.04))
	var a := ThingTrack.sample(func(_t: float) -> Variant: return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), 0.0, 4.0, 30.0, box)
	var b := ThingTrack.sample(func(_t: float) -> Variant: return Transform3D.IDENTITY, 0.0, 4.0, 30.0, box)
	var eyes := PackedVector3Array()
	for i in a.size():
		var t := float(i) / 30.0
		eyes.append(Vector3(0.0, 0.03, 0.06 + 0.4 * absf(t - 2.0)))
	var before := _nearest(a, b, box, eyes)
	var push := ThingTrack.kept_out([a, b],
		[{"kind": "point", "at": eyes, "clear": 0.1, "way": Vector3(0.0, 0.0, -1.0), "least": 0.35,
		"most": 0.3, "window": 0.5, "speed": 0.5}])
	var after := _nearest(a, b, box, eyes)
	var alike := true
	var one_way := true
	for i in a.size():
		alike = alike and a.push[i].is_equal_approx(b.push[i])
		one_way = one_way and push[i].dot(Vector3(0.0, 0.0, -1.0)) >= -1e-6 and absf(push[i].x) < 1e-6
	_ok(before < 0.09, "control: unpushed, the point comes %.1f cm from them" % (before * 100.0))
	_ok(after >= 0.1 - 1e-3 and alike and one_way, "kept clear by one push for both, the one way: %.1f cm at the nearest"
		% (after * 100.0))


## A block lifted off another, pressed down by a point coming from above: kept off the one set down.
func _check_set_down() -> void:
	var box := AABB(Vector3(-0.05, 0.0, -0.02), Vector3(0.1, 0.03, 0.04))
	var lying := Transform3D.IDENTITY
	var lift := func(t: float) -> Variant: return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.031 + 0.05 * clampf(t - 1.0, 0.0, 1.0), 0.0))
	var eyes := PackedVector3Array()
	for i in 121:
		eyes.append(Vector3(0.0, 0.2 - 0.08 * clampf(float(i) / 30.0 - 1.0, 0.0, 1.0), 0.0))
	var down := {"kind": "point", "at": eyes, "clear": 0.12, "way": Vector3.DOWN, "least": 0.35, "most": 0.2, "window": 0.3,
		"speed": 0.5}
	var pressed := [ThingTrack.sample(lift, 0.0, 4.0, 30.0, box), ThingTrack.sample(func(_t: float) -> Variant: return null, 0.0, 4.0, 30.0, box, lying)]
	ThingTrack.kept_out(pressed, [down])
	var kept := [ThingTrack.sample(lift, 0.0, 4.0, 30.0, box), ThingTrack.sample(func(_t: float) -> Variant: return null, 0.0, 4.0, 30.0, box, lying)]
	ThingTrack.kept_out(kept, [down, {"kind": "set_down", "way": Vector3.UP, "clear": 0.002, "window": 0.3, "speed": 0.5}])
	var into_p := 0.0
	var into_k := 0.0
	for i in (kept[0] as ThingTrack).size():
		into_p = maxf(into_p, -((pressed[0] as ThingTrack).pose(i).origin.y))
		into_k = maxf(into_k, box.size.y - (kept[0] as ThingTrack).pose(i).origin.y)
	_ok(into_p > 0.005, "control: pressed down, it goes %.1f cm into the one set down" % (into_p * 100.0))
	_ok(into_k <= 0.0002, "kept off the one set down (%.2f mm into it at worst)" % (maxf(into_k, 0.0) * 1000.0))


## A block carried along x through a table's top (0.75 m up, a meter wide) and on past its edge, dipping 2 cm under the top in the
## middle and under the floor past it: kept over each; and one carried under the table, kept over the floor alone.
func _check_ground() -> void:
	var box := AABB(Vector3(-0.05, 0.0, -0.02), Vector3(0.1, 0.03, 0.04))
	var ground := [{"name": "the table", "y": 0.75, "thick": 0.04,
		"outline": PackedVector2Array([Vector2(-0.5, -0.4), Vector2(0.5, -0.4), Vector2(0.5, 0.4), Vector2(-0.5, 0.4)])},
		{"name": "the floor", "y": 0.0, "outline": PackedVector2Array(), "thick": INF}]
	var vol := {"kind": "ground", "surfaces": ground, "clear": 0.002, "window": 0.3, "speed": 0.5}
	# along x from the middle of the table out past its edge (down to the floor once it is clear of it), its foot on a wave down
	# through the top and, past it, through the floor by as much
	var way := func(t: float) -> Variant:
		var x := -0.3 + t * 0.4
		return Transform3D(Basis.IDENTITY, Vector3(x, (0.75 if x < 0.6 else 0.0) - 0.02 * absf(sin(t * PI * 0.5)), 0.0))
	var raw := ThingTrack.sample(way, 0.0, 4.0, 30.0, box)
	var kept := ThingTrack.sample(way, 0.0, 4.0, 30.0, box)
	ThingTrack.kept_out([kept], [vol])
	var under_raw := 0.0
	var under_kept := 0.0
	var down := false
	for i in kept.size():
		var surface := 0.75 if raw.pose(i).origin.x < 0.6 else 0.0
		under_raw = maxf(under_raw, surface - raw.pose(i).origin.y)
		under_kept = maxf(under_kept, surface - kept.pose(i).origin.y)
		down = down or kept.push[i].y < -1e-6 or not is_zero_approx(kept.push[i].x) or not is_zero_approx(kept.push[i].z)
	_ok(under_raw > 0.015, "control: unkept, it dips %.1f cm through the surface under it" % (under_raw * 100.0))
	_ok(under_kept <= 0.0002 and not down,
		"kept over the table's top and the floor past it, only ever lifted (%.2f mm under at worst)"
		% (maxf(under_kept, 0.0) * 1000.0))
	var beneath := ThingTrack.sample(func(t: float) -> Variant:
		return Transform3D(Basis.IDENTITY, Vector3(-0.2 + t * 0.1, 0.01, 0.0)), 0.0, 2.0, 30.0, box)
	ThingTrack.kept_out([beneath], [vol])
	var highest := 0.0
	for i in beneath.size():
		highest = maxf(highest, beneath.pose(i).origin.y)
	_ok(highest < 0.05, "under the table it stays on the floor, never lifted onto the top (%.1f cm up at most)"
		% (highest * 100.0))


## How near point [param eyes] comes to either of two tracks' boxes over their stretch (m).
static func _nearest(a: ThingTrack, b: ThingTrack, box: AABB, eyes: PackedVector3Array) -> float:
	var out := INF
	for i in a.size():
		for tr: Variant in [a, b]:
			out = minf(out, KeepOut.box_point((tr as ThingTrack).pose(i), box, eyes[i]).distance_to(eyes[i]))
	return out


## A brush 20 cm long, its tip on top of a ball 7 cm round, its handle standing straight up; an eye passing across over it 22 cm
## above the tip, kept 18 cm from its length by a turn about the tip.
func _check_swing() -> void:
	var rate := 30.0
	var n := 121
	var about := Vector3(0.0, -0.2, 0.0)
	var tip := Vector3(0.0, 0.07, 0.0)
	var xf := Transform3D(Basis(), tip - about)
	var tr := ThingTrack.sample(func(_t: float) -> Variant: return xf, 0.0, float(n - 1) / rate, rate)
	var eyes := PackedVector3Array()
	eyes.resize(tr.size())
	for i in eyes.size():
		eyes[i] = tip + Vector3(-0.5 + float(i) / float(eyes.size() - 1), 0.22, 0.05)
	var clear := 0.18
	var near := func(t: float, turned: bool) -> float:
		var at: Transform3D = tr.swung(tr.at(t), t) if turned else (tr.at(t) as Transform3D)
		var a := at * about
		var b := at * Vector3.ZERO
		var e: Vector3 = eyes[clampi(int(t * rate), 0, eyes.size() - 1)]
		var u := clampf((e - a).dot((b - a).normalized()), 0.0, (b - a).length())
		return (e - (a + (b - a).normalized() * u)).length()
	var least0 := INF
	for i in tr.size():
		least0 = minf(least0, near.call(float(i) / rate, false))
	_ok(least0 < clear, "control: unturned, the eye comes %.1f cm from the handle, inside %.0f cm"
		% [least0 * 100.0, clear * 100.0])
	tr.swung_from(eyes, about, clear, 1.3, 0.75, {"at": Vector3.ZERO, "r": 0.07})
	var least := INF
	var tip_moved := 0.0
	var into := 1.0
	var jump := 0.0
	var last := Quaternion.IDENTITY
	for i in tr.size():
		var t := float(i) / rate
		least = minf(least, near.call(t, true))
		var at := tr.swung(tr.at(t), t)
		tip_moved = maxf(tip_moved, (at * about).distance_to(tip))
		into = minf(into, (at.basis * -about).normalized().dot(tip.normalized()))
		var q := tr.swing_at(t)
		if i > 0:
			jump = maxf(jump, q.angle_to(last))
		last = q
	_ok(least >= clear - 0.01, "turned about its tip, the handle keeps %.1f cm from the eye (asked %.0f)" % [least * 100.0,
		clear * 100.0])
	_ok(tip_moved < 1e-4, "its tip never moves (%.4f m)" % tip_moved)
	_ok(into >= ThingTrack.SWING_OFF_BALL - 1e-3, "never turned to point into the ball (%.2f)" % into)
	_ok(jump < 0.2, "eased: never turning more than %.2f rad a sample (%.3f)" % [0.2, jump])
