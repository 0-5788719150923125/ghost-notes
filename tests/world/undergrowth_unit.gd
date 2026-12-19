extends "res://tests/unit_ok_case.gd"

## undergrowth_unit - what grows close to the ground of a land bent onto a ribbon ([Undergrowth], [GroundEyes]).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=undergrowth_unit`)
##
## - A camera near the bent ground is found where it is over the level ground it was bent from, all along it, upside down on a
##   loop too. Control: one far off every ground is found nowhere.
## - Each of the land's lines along is told as the ribbon lies there. A level land has no eyes to tell.
## (What is drawn: tests/world/undergrowth_check.gd, on a graphics card.)

const BAND := {"width": 300, "thick": 8,
	"ahead": [{"length": 3000, "bend": 360, "aside": 500}, {"length": 2000, "bend": 30, "roll": 180}],
	"behind": [{"length": 3000, "bend": 200, "aside": 400}]}


func _init() -> void:
	var r := Ribbon.of(BAND)
	var eyes := GroundEyes.over(r, Undergrowth.NEAR)
	var worst := 0.0
	for k in 200:
		var z := lerpf(r.from + 60.0, r.to - 60.0, k / 199.0)
		var flat := Vector3(sin(k * 1.7) * 130.0, 2.0 + 70.0 * absf(sin(k * 0.9)), z)
		var got := eyes.lies(r.point(flat * 0.01))
		worst = maxf(worst, got.distance_to(flat) if got != GroundEyes.NONE else INF)
	_ok(worst < 1.5, "a camera over it is found over its level ground (%.2f cm off at most)" % worst)
	_ok(eyes.lies(r.point(Vector3(0.0, 2.5, 0.0))) == GroundEyes.NONE, "control: one far over it is found nowhere")
	eyes.free()
	var land := Landform.of({"shape": "plain", "height": 4}, 3, 100.0, 0.0, [], r.strip(), r.least())
	var lines := Undergrowth.lines_of(land, r)
	var j := land.rows / 3
	var told := lines.get_pixel(0, j)
	var f := r.frame(land.lines_along()[j])
	_ok(lines.get_height() == land.rows and Vector3(told.r, told.g, told.b).distance_to(f.origin) < 1e-4
		and is_equal_approx(told.a, land.lines_along()[j]), "its lines are told as they lie")
	print("undergrowth_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
