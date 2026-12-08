extends "res://tests/unit_ok_case.gd"

## The test of how what is in a held glass is heard ([method HeldPiece._heard_slosh]): its sound is its liquid's own motion, the
## same slosh it is drawn with ([method HeldPiece.sloshed]), with no renderer.
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=held_slosh_unit`)
##
## - A glass swirled in circles keeps its liquid going round: heard all through the swirl, its surface fast at the wall and
##   steep enough to be thrown (control: the same glass held still is silent).
## - A glass tapped by a nail ripples and is never heard: its surface never steepens past a ripple.
## - An empty glass is never heard, however it is moved.

const RATE := Gesture.RATE


func _init() -> void:
	var box := AABB(Vector3(-0.04, 0.0, -0.04), Vector3(0.08, 0.09, 0.08))
	var geo := {"listener": Transform3D.IDENTITY, "held": {"piece": {"material": "glass", "wet": 0.2, "box": box}}}
	var n := int(8.0 * RATE)
	var still: Array = []
	var swirled: Array = []
	for i in n:
		var t := float(i) / RATE
		var ph := TAU * 0.83 * t
		still.append(Transform3D(Basis(), Vector3(0.0, 1.0, -0.4)))
		swirled.append(Transform3D(Basis(), Vector3(0.0, 1.0, -0.4) + Vector3(cos(ph) - 1.0, 0.0, sin(ph)) * 0.02
			* smoothstep(0.0, 1.0, t)))
	var kicks: Array = []
	for k in 12:
		kicks.append([2.0 + 0.4 * k, Vector3(-0.28, 0.0, 0.0)])
	var heard_swirl := _heard(swirled, [], box, geo)
	var heard_still := _heard(still, [], box, geo)
	var heard_taps := _heard(still, kicks, box, geo)
	_ok(heard_swirl["thrown"] > 0.9, "a swirled glass is heard all through its swirl (%.0f%% of it past 2 s)"
		% (100.0 * heard_swirl["thrown"]))
	_ok(heard_swirl["speed"] > 0.004, "its liquid moves at the wall (%.4f m/s)" % heard_swirl["speed"])
	_ok(heard_still["thrown"] == 0.0, "control: the same glass held still is silent")
	_ok(heard_taps["thrown"] == 0.0 and heard_taps["speed"] > 0.0,
		"a tapped glass ripples (%.4f m/s) and is never heard" % heard_taps["speed"])
	var dry := geo.duplicate(true)
	dry["held"]["piece"]["wet"] = 0.0
	var out := {"sound": {"contacts": []}}
	HeldPiece._heard_slosh("piece", swirled, HeldPiece.sloshed(swirled, [], box), dry, out)
	_ok((out["sound"]["contacts"] as Array).is_empty(), "an empty glass is never heard")
	print("held_slosh_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## How a glass moved along [param track] (tapped by [param kicks]) is heard past its first 2 s: the share of samples its liquid
## is thrown (its force) and its mean speed at the wall.
func _heard(track: Array, kicks: Array, box: AABB, geo: Dictionary) -> Dictionary:
	var out := {"sound": {"contacts": []}}
	HeldPiece._heard_slosh("piece", track, HeldPiece.sloshed(track, kicks, box), geo, out)
	var c: Dictionary = (out["sound"]["contacts"] as Array)[0]
	var force: PackedFloat32Array = c["lanes"]["force"]
	var speed: PackedFloat32Array = c["lanes"]["speed"]
	var thrown := 0
	var moved := 0.0
	var from := int(2.0 * RATE)
	for i in range(from, force.size()):
		thrown += 1 if force[i] > 0.0 else 0
		moved += speed[i]
	return {"thrown": float(thrown) / float(force.size() - from), "speed": moved / float(force.size() - from)}
