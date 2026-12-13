extends "res://tests/unit_ok_case.gd"

## set_spots_unit - where the camera looks at each thing of a set, by rows ([SetSpots]), over a top with a bowl standing to the
## left.
##
## - A spot aims at its thing where that stands, its offset turned by the side it stands on, and leans its share of the way.
## - A spot that needs a thing the set lacks is none; one with no label is a spot, and never offered.
## - Where another thing stands, a row is read with what it says of that.
## - Looking over a sheet lying flat the eye is as far as its row says, above it, the sheet's head at the top.
## - A face is looked at squarely, no further off the seat than it can lean.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=set_spots_unit`)

const SEAT := Vector3(0, 1.3, 0.9)
const ROWS := {
	"bowl": {"label": "The bowl", "aim": {"place": "bowl", "off": [0.1, 0.05, 0.0], "mirror": "side"}, "eye": {"toward": 0.5},
		"fov": 30.0,
		"with": {"spoon": {"fov": 20.0}}},
	"same": {"label": "Again", "as": "bowl"},
	"hidden": {"aim": {"place": "bowl"}, "fov": 40.0},
	"jug": {"label": "The jug", "needs": "jug", "aim": {"place": "jug"}, "fov": 30.0},
	"sheet": {"label": "The sheet", "aim": {"place": "bowl"}, "eye": {"away": 0.4, "down": 60.0}, "fov": 30.0}}


func _init() -> void:
	var on := StoodOn.new({"w": 2.0, "far": -0.5, "near": 0.5, "y": 0.8}, null, SEAT)
	on.at["bowl"] = Vector2(-0.4, -0.1)
	var s := SetSpots.new(ROWS, on, {})
	var bowl := s.of("bowl")
	var aim: Vector3 = bowl["aim"]
	_ok(aim.is_equal_approx(Vector3(-0.5, 0.85, -0.1)) and (bowl["eye"] as Vector3).is_equal_approx((SEAT + aim) * 0.5),
		"it aims at its thing, off it by the side it stands on, and leans half the way")
	_ok(s.of("same") == bowl and s.of("jug").is_empty() and not s.of("hidden").is_empty()
		and s.offered().keys() == ["bowl", "same", "sheet"],
			"a spot needing what is not there is none; one with no label is never offered")
	on.at["spoon"] = Vector2.ZERO
	_ok(float(bowl["fov"]) == 30.0 and float(s.of("bowl")["fov"]) == 20.0,
		"a row is read with what it says of another thing standing")
	var over := s.of("sheet")
	var d: Vector3 = (over["eye"] as Vector3) - (over["aim"] as Vector3)
	_ok(is_equal_approx(d.length(), 0.4) and is_equal_approx(d.y, 0.4 * sin(PI / 3.0)) and d.z > 0.0,
		"a sheet is looked down at from its foot")
	var by := {"before": 0.5, "up": 0.0, "back": 0.0, "lean": 0.2}
	var near := SetSpots.before(by, SEAT, Vector3(0, 1.3, 0.3), Vector3.BACK)
	var far := SetSpots.before(by, SEAT, Vector3(1.5, 1.3, 0.3), Vector3.BACK)
	_ok(near.is_equal_approx(Vector3(0, 1.3, 0.8)) and is_equal_approx(far.distance_to(SEAT), 0.2),
		"a face is looked at squarely, no further off the seat than it can lean")
	print("set_spots_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
