extends "res://tests/unit_ok_case.gd"

## made_figure_unit - a figure of the figure tools walking down a place's streets ([MadeFigure]):
##
## - its walk goes round with no seam: its last moment is no farther from its first than any is from the next (control: half a
##   cycle on, it is far);
## - the foot that stands stands still on the ground as it goes by (control: gone by half as fast again, it slides);
## - a piece left out is left out and one in another color has it, and the spec it was made from is as it was;
## - who walks beside one goes at their pace, to their left, out of step with them, as many as `company` says.
##
##   a unit of tests/world/cities_units_check.gd (`-- --only=made_figure_unit`)
##
## Group: cities


func _init() -> void:
	var who := LivingFigures.figure("man_in_boots")
	_ok(who != null and who.mesh.get_surface_count() > 0 and who.tall > 1.4 and who.tall < 2.0, "he is built, %.2f m tall"
		% who.tall)
	var act: LivingFigures.Doing = who.acts["walks"]
	var n := act.poses.size()
	var steps := PackedFloat32Array()
	for i in n:
		steps.append(_apart(act.poses[i], act.poses[(i + 1) % n]))
	var most := 0.0
	for i in n - 1:
		most = maxf(most, steps[i])
	_ok(steps[n - 1] <= most * 1.25, "his walk goes round with no seam (%.3f over it, %.3f at most in it)" % [steps[n - 1], most])
	_ok(_apart(act.poses[0], act.poses[n / 2]) > most * 2.0, "CONTROL: half a cycle on is far from where he began")
	_ok(_slides(who, act, act.goes) < 0.06, "the foot that stands stands still (%.3f m)" % _slides(who, act, act.goes))
	_ok(_slides(who, act, act.goes * 1.5) > _slides(who, act, act.goes) * 1.5,
		"CONTROL: gone by half as fast again, it slides (%.3f m)" % _slides(who, act, act.goes * 1.5))
	var low := Vector2(INF, -INF)
	for p: Array in act.poses:
		var feet := _feet(who, p)
		var y := minf(feet[0].y, feet[1].y)
		low = Vector2(minf(low.x, y), maxf(low.y, y))
	_ok(low.y - low.x < 0.06, "one foot or the other is on the ground all the while (%.3f m)" % (low.y - low.x))

	var spec := {"pieces": [{"name": "coat", "color": "#111111"}, {"name": "cap", "color": "#222222"}]}
	var now := MadeFigure.dressed(spec, {"coat": "#abcdef"}, ["cap"])
	_ok((now["pieces"] as Array).size() == 1 and now["pieces"][0]["color"] == "#abcdef",
		"a cap left out, a coat in another color")
	_ok((spec["pieces"] as Array).size() == 2 and spec["pieces"][0]["color"] == "#111111",
		"and what it was made from is as it was")
	_beside()
	quit(0 if _fails == 0 else 1)


# How far apart two poses are: the most any joint turns from one to the other.
func _apart(a: Array, b: Array) -> float:
	var out := 0.0
	for i in (a[1] as Array).size():
		out = maxf(out, (a[1][i] as Quaternion).angle_to(b[1][i]))
	return out


func _feet(who: LivingFigures.Figure, pose: Array) -> PackedVector3Array:
	var at: Array[Transform3D] = []
	var out := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	for i in who.names.size():
		var up := who.parent[i]
		var here := Transform3D(Basis(pose[1][i] as Quaternion), pose[0] if up < 0 else who.rest[i] - who.rest[up])
		at.append(here if up < 0 else at[up] * here)
		if who.names[i] == "foot_l":
			out[0] = at[i].origin
		elif who.names[i] == "foot_r":
			out[1] = at[i].origin
	return out


# How far the standing foot slips in one time round, gone by at `goes` cm a second.
func _slides(who: LivingFigures.Figure, act: LivingFigures.Doing, goes: float) -> float:
	var n := act.poses.size()
	var out := 0.0
	var gone := goes * 0.01 * act.every / n
	for i in n:
		var a := _feet(who, act.poses[i])
		var b := _feet(who, act.poses[(i + 1) % n])
		var on := 0 if a[0].y + b[0].y < a[1].y + b[1].y else 1
		out += b[on].z - a[on].z + gone
	return absf(out)


func _beside() -> void:
	var line: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 0), Vector2(6000, 0)])]
	var ways := Movers.laid(line, PackedFloat32Array(), null)
	ways["wide"] = PackedFloat32Array([500.0])
	var copies := InstancedProps.Copies.new()
	for i in 40:
		copies.xforms.append(Transform3D.IDENTITY)
		copies.own.append(float(i) / 40.0)
		copies.on.append(Vector2(0.0, float(i) / 40.0))
		copies.lift.append(0.0)
		copies.glow.append(0.0)
		copies.tint.append(Color.WHITE)
	var box := AABB(Vector3(-0.3, 0, -0.2), Vector3(0.6, 1.7, 0.4))
	var moves := {"does": "travel", "speed": [100.0, 100.0], "side": [-40.0, 40.0], "both": true}
	var told := Schema.filled(moves, Movers.SHAPES["travel"]) as Dictionary
	var a := Movers.going(copies, box, told, ways, 5, [])
	var b := Movers.going(copies, box, told, ways, 5, [], Vector3(0.72, 0.14, 0.5))
	var there := 0
	var held := true
	for i in 40:
		var p := a[i]
		var q := b[i]
		if q.basis.x.length() < 0.001:
			continue
		there += 1
		held = held and is_equal_approx(p.basis.y.y, q.basis.y.y) and absf(p.basis.y.x - q.basis.y.x - 0.72) < 0.001 \
			and absf(absf(q.origin.y - p.origin.y) - 0.14) < 0.001
	_ok(there > 8 and there < 32, "about half have someone beside them (%d of 40)" % there)
	_ok(held, "who goes at their pace, to their left and a little ahead")
