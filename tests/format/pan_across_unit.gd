extends "res://tests/unit_ok_case.gd"

## pan_across_unit - a camera's one pan over what is read in two halves ([PanAcross]): a cafe's two menu boards, the drinks and
## the cakes, seen from across the counter. No renderer.
##
## - It arrives as far across as its row says, pans at one speed through the words and lands at the right end (control: a
##   smoothstep's speed is not one).
## - Firm, it waits for the reading to cross to the right board; with no drift it is that step alone.
## - A board with nothing written on it: the other's end is held.
## - The look is mixed from the four at its corners, each as it was fitted at its own corner.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=pan_across_unit`)

const ROW := {"enter": 0.4, "ease": 0.25}


func _init() -> void:
	var pan := PanAcross.new(ROW)
	var plain := PanAcross.new()
	_ok(is_equal_approx(pan.at(-3, 0, 30, 12, 0.0, 1.0), 0.4) and is_equal_approx(pan.at(30, 0, 30, 12, 0.0, 1.0), 1.0)
		and is_equal_approx(plain.at(0, 0, 30, 12, 0.0, 1.0), 0.2),
		"it starts as far across as its row says, and ends at the right")
	var even := PackedFloat32Array()
	var smooth := PackedFloat32Array()
	for u: float in [0.3, 0.4, 0.5, 0.6]:
		even.append(pan.steady(u + 0.1) - pan.steady(u))
		smooth.append(smoothstep(0.0, 1.0, u + 0.1) - smoothstep(0.0, 1.0, u))
	_ok(absf(even[0] - even[3]) < 1e-4 and absf(even[0] - even[1]) < 1e-4 and absf(smooth[0] - smooth[1]) > 0.01,
		"it goes at one speed between its ends (control: a smoothstep does not)")
	_ok(pan.at(11, 0, 30, 12, 1.0, 1.0) == 0.0 and pan.at(12, 0, 30, 12, 1.0, 1.0) == 1.0 and pan.at(11, 0, 30, 12, 0.0, 0.0)
		== 0.0
		and pan.at(11, 0, 30, 12, 0.0, 1.0) > 0.5,
			"firm, or with no drift, it waits for the second board (control: else it is under way)")
	_ok(pan.at(5, 0, 30, -1, 0.0, 1.0) == 0.0 and pan.at(5, -1, 30, 12, 0.0, 1.0) == 1.0, "an empty board: the other's end")
	_ok(pan.mix(0.5, 0.5).dist == 0.0, "control: with no looks fitted there is none")
	for c: Vector3 in [Vector3(-1.0, 2.0, 40.0), Vector3(-1.0, 1.4, 44.0), Vector3(1.0, 2.0, 50.0), Vector3(1.0, 1.4, 54.0)]:
		pan.looks.append(BookKit.View.new(2.0 + c.x, c.z, Vector3(c.x, c.y, 0.0)))
	var right := true
	for i in 4:
		var got := pan.mix(float(i / 2), float(i % 2))
		right = right and got.aim == pan.looks[i].aim and got.dist == pan.looks[i].dist and got.pitch == pan.looks[i].pitch
	var mid := pan.mix(0.5, 0.0)
	_ok(right and is_equal_approx(mid.aim.x, 0.0) and is_equal_approx(mid.pitch, 45.0),
		"each corner's look is its own, between them a mix")
	print("pan_across_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
