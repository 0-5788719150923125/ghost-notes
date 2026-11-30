extends "res://tests/unit_case.gd"

## Is a thing handed from act to act over show time where its acts have it ([method Work.thing_in]; next/formats_as_data.md)? Each
## item names its control, which must fail the assertion.
##
## - Within its act a thing is where the act's track has it, and nowhere before the act begins (control: before it, null).
## - Once a timed act ends it is carried back to where it rests (control: half way back it is between the two, not at either).
## - Taken up by the next act soon after, it is brought from where the act before has it (control: with no act before, it starts
##   where its own track does).
## - The latest act that has a thing wins ([method Work.posed_in]).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=work_handed_unit`)

const RULES := {"come": 1.0, "go": 1.0, "lift": 0.0, "wait_ease": 0.5, "lag": 0.4, "pair_lift": Vector2(0.07, 0.02),
	"pair": ["", ""], "pair_box": AABB(), "drift": 0.0, "held_drift": 0.0, "held_turn": 0.0}

var _fails := 0


func _init() -> void:
	_within()
	_back()
	_handed()
	print("work_handed_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


## A track from [param a] to [param b] over [param secs], at 10 samples a second.
func _track(a: Vector3, b: Vector3, secs: float) -> Dictionary:
	var pos := PackedVector3Array()
	var rot := PackedFloat32Array()
	var n := int(secs * 10.0)
	for i in n + 1:
		pos.append(a.lerp(b, float(i) / float(n)))
		rot.append_array(PackedFloat32Array([0.0, 0.0, 0.0, 1.0]))
	return {"pos": pos, "rot": rot, "rate": 10.0}


func _act(track: Dictionary, secs: float) -> Dictionary:
	return {"tracks": {"cup": track}, "secs": secs, "come": 0.5, "go": 1.0}


func _within() -> void:
	var made := [_act(_track(Vector3.ZERO, Vector3(1, 0, 0), 2.0), 2.0)]
	var t0 := PackedFloat32Array([1.0])
	var t1 := PackedFloat32Array([3.0])
	var s := Work.handed(made, t0, t1, [{"timed": true}], {}, RULES)
	var mid: Variant = Work.thing_in(s, 0, "cup", 2.0)
	_ok(mid is Transform3D and (mid as Transform3D).origin.is_equal_approx(Vector3(0.5, 0, 0)),
		"within its act a thing is where the track has it (%s)" % str(mid))
	_ok(Work.thing_in(s, 0, "cup", 0.5) == null, "control: before its act, it is nowhere")


func _back() -> void:
	var rest := Transform3D(Basis.IDENTITY, Vector3(0, 0, 2))
	var made := [_act(_track(Vector3.ZERO, Vector3(1, 0, 0), 2.0), 2.0)]
	var s := Work.handed(made, PackedFloat32Array([0.0]), PackedFloat32Array([1.0]), [{"timed": false}], {"cup": rest}, RULES)
	var gone: Variant = Work.thing_in(s, 0, "cup", 2.05)
	var half: Variant = Work.thing_in(s, 0, "cup", 1.5)
	_ok(gone is Transform3D and (gone as Transform3D).origin.distance_to(rest.origin) < 0.01,
		"once its act ends it is carried back to where it rests (%s)" % str(gone))
	_ok(half is Transform3D and (half as Transform3D).origin.distance_to(rest.origin) > 0.1
		and (half as Transform3D).origin.distance_to(Vector3(0.5, 0, 0)) > 0.1,
		"control: half way back it is between the two (%s)" % str(half))


func _handed() -> void:
	var rest := Transform3D(Basis.IDENTITY, Vector3(0, 0, 2))
	var first := _act(_track(Vector3.ZERO, Vector3(1, 0, 0), 1.0), 1.0)
	var second := _act(_track(Vector3(0, 1, 0), Vector3(0, 1, 1), 1.0), 1.0)
	var s := Work.handed([first, second], PackedFloat32Array([0.0, 1.2]), PackedFloat32Array([1.0, 2.2]),
		[{"timed": true}, {"timed": true}], {"cup": rest}, RULES, {}, true)
	var taken: Variant = Work.thing_in(s, 1, "cup", 1.21)
	_ok(taken is Transform3D and (taken as Transform3D).origin.distance_to(Vector3(1, 0, 0)) < 0.3
		and (taken as Transform3D).origin.distance_to(Vector3(0, 1, 0)) > 0.5,
		"taken up by the next act, it comes from where the act before has it (%s)" % str(taken))
	var alone := Work.handed([null, second], PackedFloat32Array([INF, 1.2]), PackedFloat32Array([INF, 2.2]),
		[{"timed": true}, {"timed": true}], {"cup": rest}, RULES)
	var fresh: Variant = Work.thing_in(alone, 1, "cup", 1.21)
	_ok(fresh is Transform3D and (fresh as Transform3D).origin.distance_to(Vector3(0, 1, 0)) < 0.05,
		"control: with no act before, it starts where its own track does (%s)" % str(fresh))
	var latest: Variant = Work.posed_in(s, "cup", 1.7)
	_ok(latest is Transform3D and (latest as Transform3D).origin.y > 0.5, "the latest act that has it wins (%s)" % str(latest))
