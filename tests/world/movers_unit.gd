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
	_pooled()
	quit(0 if _fails == 0 else 1)


# Two rows down one street, laid from its two ends: a walker as wide as most of it, and cars coming at it. Worked alone, neither
# row knows the other is there; worked together, they never stand in one place.
func _pooled() -> void:
	var street := PackedVector2Array([Vector2(0, 0), Vector2(60, 0)])
	var back := PackedVector2Array([Vector2(60, 0), Vector2(0, 0)])
	var walker := _row("walker", street, 1, Vector3(2.4, 3.0, 2.6) * 0.01, 0.6, Vector2(0.0, 0.3))
	var cars := _row("cars", back, 6, Vector3(1.0, 1.4, 2.2) * 0.01, 2.8, Vector2(0.6, 1.4))
	var alone := {"walker": Movers.among(walker[0], walker[1], walker[2], walker[3], {}, 1),
		"cars": Movers.among(cars[0], cars[1], cars[2], cars[3], {}, 2)}
	_ok(_met(alone, walker, cars) > 0, "control: rows worked alone, the walker's legs go through the cars (%d moments)"
		% _met(alone, walker, cars))
	var together := Movers.among_all([_entry("walker", walker), _entry("cars", cars)], 3)
	_ok(_met(together, walker, cars) == 0 and (together["walker"]["by"]["walker#a"] as Array)[0][0] >= 0,
		"worked together, the walker among them, walker and cars give way to each other (%d moments)"
		% _met(together, walker, cars))
	var g: Traffic.Goer = (together["cars"]["by"]["car#a"] as Array)[0][1]
	_ok(g.way == 0 and g.dir == 1.0, "each goer is given back its own way and direction, as its row draws it")


# A row of `many` copies of a thing `size` (the model's lengths: a hundredth of a meter each) going down `line` at `speed`, kept
# `side` right of its middle: [placed, moves, ways, boxes].
func _row(key: String, line: PackedVector2Array, many: int, size: Vector3, speed: float, side: Vector2) -> Array:
	var p := Distribution.Placed.new()
	p.key = key
	p.moving = true
	p.ways = [line]
	p.way_wide = PackedFloat32Array([7.0])
	var c := InstancedProps.Copies.new()
	for i in many:
		c.xforms.append(Transform3D.IDENTITY)
		c.own.append(float(i))
		# (the walker begins clear of every car, which begin a sixth of the street apart)
		c.on.append(Vector2(0.0, (float(i) + (0.3 if many > 1 else 0.5)) / float(many)))
		c.lift.append(0.0)
	var vk := ("walker#a" if key == "walker" else "car#a")
	p.copies = {vk: c}
	var ways := Movers.laid(p.ways, PackedFloat32Array(), null, p.way_wide)
	ways["wide"] = p.way_wide
	var moves := {"does": "travel", "passes": true, "both": false, "speed": [speed, speed], "side": [side.x, side.y]}
	return [p, moves, ways, {vk: AABB(-size * 0.5, size)}]


func _entry(key: String, row: Array) -> Dictionary:
	return {"key": key, "placed": row[0], "moves": row[1], "ways": row[2], "boxes": row[3], "goes": {}, "seed": hash(key)}


# How many seconds a walker and a car of `got` are in one place: along the street from its first end (cm), and across it.
func _met(got: Dictionary, walker: Array, cars: Array) -> int:
	var long := float((walker[2]["length"] as PackedFloat32Array)[0]) * 100.0
	var w: Traffic.Goer = (got["walker"]["by"]["walker#a"] as Array)[0][1]
	var out := 0
	if w.told.is_empty():
		return -1
	for n in int(Traffic.LASTS):
		var a := Traffic.at(w, float(n))
		var sa := fposmod(w.from + w.dir * a.x, long)
		for pair: Array in got["cars"]["by"]["car#a"]:
			var c: Traffic.Goer = pair[1]
			if c.told.is_empty():
				continue
			var b := Traffic.at(c, float(n))
			var sb := long - fposmod(c.from + c.dir * b.x, long)
			var off := absf(fposmod(sa - sb + long * 0.5, long) - long * 0.5)
			if off < (w.long + c.long) * 0.5 - 0.1 and absf(a.z + b.z) < w.half + c.half - 0.05:
				out += 1
	return out
