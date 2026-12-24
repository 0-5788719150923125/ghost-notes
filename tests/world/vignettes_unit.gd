extends "res://tests/unit_ok_case.gd"

## vignettes_unit - small scenes set apart in a world ([Vignettes]):
##
## - read with its lengths the model's centimeters turned to its meters, each thing with its place, size and turn, its snow only
##   where it has some (control: one with no place is no vignette), its storm and how far round it what stands gives way, in
##   meters (control: one that says none has neither), and its lights, directional where none is said, their places the model's;
## - its strings of lights: a bulb at each end of each string and every so far between, sagging most at its middle, in the model's
##   lengths, lit in order from where it hangs (control: none written is none);
## - nothing of it shows before it comes or after it has gone, all of it between `from` and `until`, eased in and out over
##   `fade` (control: with no fade it is there or not);
## - one that goes before it is wholly there is said to be wrong (control: a good one is not).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=vignettes_unit`)


func _init() -> void:
	var said := [{"at": [100, 0, -200], "turn": -45, "from": 0.4, "until": 0.5, "fade": 2.0,
		"things": [{"thing": "member_3", "at": [0, 300, 0], "size": [1000, 2000, 1000], "turn": 90}, {"thing": ""}],
		"snow": {"amount": 0.5, "wide": 4000, "high": 2000, "flake": 30}, "clears": 3300,
		"storm": {"amount": 1.0, "wide": 24000, "high": 11000, "flake": 50},
		"lights": [{"energy": 2.0, "rotation": [90, 0, 0]}, {"kind": "omni", "at": [0, 500, 0], "range": 3000}]},
		{"at": [0, 0, 0], "from": 0.1, "until": 0.2}, {"from": 0.1, "until": 0.2}]
	var list := Vignettes.of(said)
	_ok(list.size() == 2, "a vignette with no place is none: %d read" % list.size())
	var v := list[0]
	_ok(v.at.is_equal_approx(Vector3(1, 0, -2)) and is_equal_approx(v.turn, -45.0), "its place in meters: %s" % v.at)
	_ok(v.things.size() == 1 and (v.things[0]["at"] as Vector3).is_equal_approx(Vector3(0, 3, 0))
		and (v.things[0]["size"] as Vector3).is_equal_approx(Vector3(10, 20, 10))
			and is_equal_approx(float(v.things[0]["turn"]), 90.0),
		"each thing with its place, size and turn; one naming no thing left out")
	_ok(is_equal_approx(float(v.snow["wide"]), 40.0) and is_equal_approx(float(v.snow["flake"]), 0.3), "its snow in meters")
	_ok(list[1].snow.is_empty() and list[1].things.is_empty(), "CONTROL: one with no snow has none")
	_ok(is_equal_approx(v.clears, 33.0) and is_equal_approx(float(v.storm["wide"]), 240.0),
		"its clearing and its storm in meters")
	_ok(is_zero_approx(list[1].clears) and list[1].storm.is_empty(), "CONTROL: one that says none has neither")
	_ok(v.lights.size() == 2 and String(v.lights[0]["kind"]) == "directional"
		and is_equal_approx(float(v.lights[1]["range"]), 30.0)
		and is_equal_approx(float((v.lights[1]["at"] as Array)[1]), 5.0), "its lights, their places the model's: %s" % [v.lights])
	var length := 100.0
	_strings()
	_ok(Vignettes.seen(v, 37.9, length) == 0.0, "nothing of it shows before it comes")
	_ok(is_equal_approx(Vignettes.seen(v, 39.0, length), 0.5), "half of it half way through its coming")
	_ok(Vignettes.seen(v, 40.0, length) == 1.0 and Vignettes.seen(v, 50.0, length) == 1.0, "all of it from `from` until `until`")
	_ok(Vignettes.seen(v, 51.0, length) > 0.0 and Vignettes.seen(v, 51.0, length) < 1.0, "...going after it")
	_ok(Vignettes.seen(v, 52.1, length) == 0.0, "...and gone")
	var sudden := Vignettes.of([{"at": [0, 0, 0], "from": 0.4, "until": 0.5, "fade": 0.0}])[0]
	_ok(Vignettes.seen(sudden, 39.9, length) == 0.0 and Vignettes.seen(sudden, 40.0, length) == 1.0,
		"CONTROL: with no fade it is there or not")
	_ok(not Vignettes.problems([{"at": [0, 0, 0], "from": 0.5, "until": 0.4}], "v").is_empty(),
		"one gone before it is there is wrong")
	_ok(Vignettes.problems(said, "v").is_empty(), "CONTROL: good ones are not")
	quit(1 if _fails > 0 else 0)


func _strings() -> void:
	var bulbs := Vignettes.bulbs_of([{"from": [0, 1000, 0], "to": [[1000, 0, 0], [-1000, 0, 0]], "sag": 100, "every": 100,
		"bulb": 20, "colors": ["#ff0000", "#00ff00"]}])
	var at: PackedVector3Array = bulbs["at"]
	var along: PackedFloat32Array = bulbs["along"]
	var n := int(ceil(Vector3(10, -10, 0).length()))
	_ok(at.size() == 2 * (n + 1), "a bulb at each end and every meter between, both strings: %d" % at.size())
	_ok(at[0].is_equal_approx(Vector3(0, 10, 0)) and at[n].is_equal_approx(Vector3(10, 0, 0)),
		"its ends where they are, in meters")
	var mid := at[n / 2]
	var straight := Vector3(0, 10, 0).lerp(Vector3(10, 0, 0), along[n / 2])
	_ok(straight.y - mid.y > 0.9 and straight.y - mid.y <= 1.0, "it sags about its sag at its middle: %.2f"
		% (straight.y - mid.y))
	_ok(along[0] == 0.0 and along[n] == 1.0 and along[1] > along[0], "lit in order from where it hangs")
	_ok(is_equal_approx(float(bulbs["bulb"]), 0.2) and (bulbs["colors"] as PackedColorArray)[1] == Color.html("#00ff00"),
		"its bulbs' size in meters, colored in turn")
	_ok(Vignettes.bulbs_of([]).is_empty() and Vignettes.bulbs_of(null).is_empty(), "CONTROL: none written is none")
