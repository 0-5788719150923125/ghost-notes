extends "res://tests/unit_ok_case.gd"

## What moves by the show's clock ([Movers]): a way's places are a [constant Movers.PACE] apart and lie on its land's water, a
## copy handed its numbers is where its speed has carried it, round again at the end of its way, and the picture a shader reads
## them from holds the same places.


func _init() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 200)])
	var ring := PackedVector2Array([Vector2(0, 0), Vector2(60, 0), Vector2(60, 60), Vector2(0, 60), Vector2(0, 0)])
	var ways: Array[PackedVector2Array] = [line, ring]
	var told := Movers.laid(ways, PackedFloat32Array(), null)
	var places: PackedVector3Array = told["places"]
	var count: PackedInt32Array = told["count"]
	var first: PackedInt32Array = told["first"]
	var length: PackedFloat32Array = told["length"]
	_ok(count[0] == 101 and absf(length[0] - 3.0) < 0.001, "a way of 3 m is 101 places (%d, %.2f m)" % [count[0], length[0]])
	_ok(first[1] == 101 and places.size() == count[0] + count[1], "the next way's come after it")
	_ok(told["round"] == PackedByteArray([0, 1]), "a way back to where it began is a ring, and one that is not is none")
	var widest := 0.0
	for i in count[0] - 1:
		widest = maxf(widest, places[i].distance_to(places[i + 1]))
	_ok(widest < Movers.PACE * 1.05, "no two places are farther apart than a pace (%.4f)" % widest)
	_ok(places[count[0] - 1].distance_to(Vector3(1, 0, 2)) < 0.001, "it ends where its way does")
	var boat := Movers.travelling(Vector3.ONE, 0.0, 0.5, false, 0.2, length[0], count[0], first[0], 0.25)
	_ok(Movers.place_at(boat, places, 0.0).distance_to(Vector3(0.25, 0.2, 0)) < 0.002,
		"a copy begins where it is put, as high over its way")
	_ok(Movers.place_at(boat, places, 2.5).distance_to(Vector3(1, 0.2, 0.5)) < 0.01,
		"2.5 s on it has gone 1.25 m, round the corner")
	_ok(Movers.place_at(boat, places, 6.0).distance_to(Movers.place_at(boat, places, 0.0)) < 0.01,
		"a whole way on it is back where it was")
	_ok(Movers.place_at(boat, places, 1.0).distance_to(Movers.place_at(boat, places, 0.0)) > 0.4,
		"THE CONTROL: a second on it is not")
	var pic := Movers.picture(places)
	var at := pic.get_pixel(57, 0)
	_ok(pic.get_width() == Movers.ROW and Vector3(at.r, at.g, at.b).distance_to(places[57]) < 0.0001,
		"the picture holds the places")
	var land := Landform.of({"shape": "hills", "height": 20, "size": 90, "water": {"level": 60}}, 3)
	var wet: PackedVector3Array = Movers.laid(ways, PackedFloat32Array(), land)["places"]
	_ok(wet[10].y > 0.599, "a way over water lies on it (%.2f m)" % wet[10].y)
	var up: PackedVector3Array = Movers.laid(ways, PackedFloat32Array([90.0, 120.0]), land)["places"]
	_ok(is_equal_approx(up[10].y, 0.9) and is_equal_approx(up[150].y, 1.2), "a way in the air is level, as high as it says")
	_ok(not Movers.problems("travel", {"use": "scatter"}, "x").is_empty()
		and Movers.problems("travel", {"use": "along"}, "x").is_empty(),
		"what travels needs a line to go along")
	quit(0 if _fails == 0 else 1)
