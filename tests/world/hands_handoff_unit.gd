extends "res://tests/unit_ok_case.gd"

## hands_handoff_unit - a thing heard as it is handed from act to act ([method HandsWork.handed_over]), on a scene set by hand: a
## brush on the windscreen's left from 0 s, taken at 5 s by another act whose own work is on the right.
##
## - WHAT ANOTHER ACT HOLDS, THIS ONE NO LONGER SOUNDS: the first act is silent from where the second takes the brush (CONTROL: as
##   made, it sounds on to its end).
## - ONE THING TOUCHING IS ONE SOUND: carried over still touching, the second act is heard all the way from where the first left
##   the brush to where its own work begins, pressed throughout, never a step across the ears (CONTROL: as made, it is silent
##   while it is brought and then sounds at once on the other side); its own stroke landing light, the press is carried on until
##   it is pressed in.
## - Taken up where the last act was not touching, or from another surface, the act is heard as made.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=hands_handoff_unit`)

const RATE := 10.0
const SECS := 10.0


func _init() -> void:
	var first := _made(-0.1, 0.0, 1.0, "fur")
	var second := _made(0.1, HandsWork.COME, 1.0, "fur")
	var s := _scene([first, second])

	print("-- what another act holds, this one no longer sounds")
	var a := HandsWork.handed_over(first, 0.0, s, 0, "brush")
	var fa: PackedFloat32Array = _lanes(a)["force"]
	_ok(fa[int(4.5 * RATE)] > 0.5 and fa[int(5.0 * RATE)] == 0.0 and fa[int(9.0 * RATE)] == 0.0,
		"the first act is heard until 5 s and silent after (%.2f, %.2f, %.2f)" % [fa[45], fa[50], fa[90]])
	_ok((_lanes(first["sound"])["force"] as PackedFloat32Array)[int(7.0 * RATE)] > 0.5,
		"CONTROL: as made, the first act sounds on after the brush is taken")

	print("-- one thing touching is one sound")
	var b := HandsWork.handed_over(second, 5.0, s, 1, "brush")
	var lb := _lanes(b)
	var fb: PackedFloat32Array = lb["force"]
	var xb: PackedFloat32Array = lb["x"]
	var come := int(HandsWork.COME * RATE)
	var least := INF
	var step := 0.0
	for j in come + 1:
		least = minf(least, fb[j])
		if j > 0:
			step = maxf(step, absf(xb[j] - xb[j - 1]))
	_ok(least > 0.5, "pressed all the way over (least %.2f)" % least)
	_ok(absf(xb[0] + 0.1) < 0.005 and absf(xb[come] - 0.1) < 0.005,
		"heard from where the first left it (%.3f) to where its own work begins (%.3f)" % [xb[0], xb[come]])
	_ok(step < 0.05, "no step across the ears (the most a sample moves: %.3f m)" % step)
	var raw: Dictionary = _lanes(second["sound"])
	_ok((raw["force"] as PackedFloat32Array)[0] == 0.0 and (raw["x"] as PackedFloat32Array)[come] > 0.09,
		"CONTROL: as made, it is silent while brought and sounds at once on the right")

	var light := _made(0.1, HandsWork.COME, 1.0, "fur", 1.0)
	var e := HandsWork.handed_over(light, 5.0, _scene([first, light]), 1, "brush")
	var fe: PackedFloat32Array = _lanes(e)["force"]
	var dip := INF
	for j in int((HandsWork.COME + 1.0) * RATE) + 1:
		dip = minf(dip, fe[j])
	_ok(dip > 0.5, "its own stroke landing light, the press carried on until it is pressed (least %.2f)" % dip)
	_ok((_lanes(light["sound"])["force"] as PackedFloat32Array)[come] == 0.0,
		"CONTROL: as made, the stroke lands with no press")

	print("-- taken where nothing touched, or from another surface: as made")
	var lifted := _scene([_made(-0.1, 0.0, 0.0, "fur"), second])
	var c := HandsWork.handed_over(second, 5.0, lifted, 1, "brush")
	_ok((_lanes(c)["force"] as PackedFloat32Array)[0] == 0.0, "after a lifted brush, silent while brought")
	var lens := _scene([_made(-0.1, 0.0, 1.0, "lens"), second])
	var d := HandsWork.handed_over(second, 5.0, lens, 1, "brush")
	_ok((_lanes(d)["force"] as PackedFloat32Array)[0] == 0.0, "from the lens to the fur, silent while brought")
	quit(1 if _fails > 0 else 0)


## An act holding the brush still at [param x] (m) for [constant SECS], its contact on [param on] pressed [param force] from
## [param from] s in (pressed in over [param lands] s, where it says).
static func _made(x: float, from: float, force: float, on: String, lands := 0.0) -> Dictionary:
	var pos := PackedVector3Array()
	var rot := PackedFloat32Array()
	var lx := PackedFloat32Array()
	var ly := PackedFloat32Array()
	var lz := PackedFloat32Array()
	var sp := PackedFloat32Array()
	var f := PackedFloat32Array()
	for j in int(SECS * RATE) + 1:
		pos.append(Vector3(x, 0.0, 0.0))
		rot.append_array([0.0, 0.0, 0.0, 1.0])
		lx.append(x)
		ly.append(0.0)
		lz.append(0.0)
		sp.append(0.05)
		f.append(force * clampf((float(j) / RATE - from) / lands, 0.0, 1.0) if lands > 0.0
			else (force if float(j) / RATE >= from else 0.0))
	return {"secs": SECS, "tracks": {"brush": {"pos": pos, "rot": rot, "rate": RATE}},
		"sound": {"secs": SECS, "lane_rate": RATE, "hits": [],
			"contacts": [{"kind": "brush", "on": on, "lanes": {"x": lx, "y": ly, "z": lz, "speed": sp, "force": f}}]}}


## The two acts placed at 0 s and 5 s, each ending where its seconds do.
static func _scene(made: Array) -> Dictionary:
	var rules := {"come": HandsWork.COME, "go": HandsWork.GO, "lift": HandsWork.CARRY_LIFT, "wait_ease": HandsWork.WAIT_EASE,
		"lag": HandsWork.HANDOFF_LAG, "pair_lift": HandsWork.HANDOFF_LIFT, "pair": [], "pair_box": AABB(), "drift": 0.0,
		"held_drift": 0.0, "held_turn": 0.0}
	return Work.handed(made, PackedFloat32Array([0.0, 5.0]), PackedFloat32Array([SECS, 5.0 + SECS]),
		[{"timed": true}, {"timed": true}], {"brush": Transform3D(Basis(), Vector3(0.0, -0.3, 0.0))}, rules, {}, true)


static func _lanes(sound: Dictionary) -> Dictionary:
	return ((sound["contacts"] as Array)[0] as Dictionary)["lanes"]
