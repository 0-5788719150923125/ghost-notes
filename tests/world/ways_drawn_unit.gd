extends "res://tests/unit_ok_case.gd"

## What is drawn of a place's ways (src/world/ways_drawn.gd, and DistributedPart.lanes_worn): a unit of
## tests/world/world_units_check.gd (`-- --only=ways_drawn_unit`)
##
## - a grid's streets are whole on dry ground; those that come to water with no bridge go back to the last street they met, and
##   one with a bridge goes over. Control: on dry land all of them go on.
## - a lane thinner than a pixel of the picture of them is whole in it.


func _init() -> void:
	var courses := Courses.of([{"key": "river", "at": [0, 20], "wide": 14, "cut": 5, "ease": 6}], 3)
	var land := Landform.of({"shape": "plain", "height": 0, "reach": 400, "water": {"level": -1}}, 3, 100.0, 0.0, courses)
	var dry := Landform.of({"shape": "plain", "height": 0, "reach": 400}, 3, 100.0)
	var p := Distribution.Placed.new()
	p.key = "town"
	p.street_width = 1.8
	for k in 5:
		p.streets.append_array([Vector2(k * 20 - 40, -70), Vector2(k * 20 - 40, 70), Vector2(-40, k * 35 - 70),
			Vector2(40, k * 35 - 70)])
	var placed: Array[Distribution.Placed] = [p]
	var none: Array[PackedVector3Array] = []
	var whole := WaysDrawn.of(placed, courses, dry, 0.0, 1.0, none, 500.0)
	_ok(whole.ways.size() == 10 and whole.places.size() >= 9, "the control: on dry land all go on (%d, %d places)"
		% [whole.ways.size(), whole.places.size()])
	var cut := WaysDrawn.of(placed, courses, land, 0.0, 1.0, none, 500.0)
	_ok(_wet(cut, land) == 0, "none goes under water (%d)" % _wet(cut, land))
	_ok(_short(cut) == 0, "none stops short at it (%d)" % _short(cut))
	p.spans = PackedVector3Array([Vector3(0, 0.2, 5), Vector3(0, 0.2, 35)])
	p.span_wide = PackedFloat32Array([1.8])
	var bridged := WaysDrawn.of(placed, courses, land, 0.0, 1.0, none, 500.0)
	_ok(_wet(bridged, land) > 0 and bridged.ways.size() == cut.ways.size() - 1, "one goes over its bridge (%d, %d)"
		% [bridged.ways.size(), cut.ways.size()])

	var thin := Distribution.Placed.new()
	thin.key = "lanes"
	thin.winding = true
	thin.street_width = 0.6
	for k in 200:
		thin.streets.append_array([Vector2(k * 10 - 1000, k * 3.3), Vector2(k * 10 - 990, k * 3.3 + 3.3)])
	var got := DistributedPart.lanes_worn([thin] as Array[Distribution.Placed], 0.0, [], false)
	var image: Image = got["image"]
	var rect: Rect2 = got["rect"]
	var gaps := 0
	for k in 400:
		var q := (Vector2(k * 5 - 1000, k * 1.65) * 0.01 - rect.position) / rect.size * Vector2(image.get_size()) - Vector2.ONE \
			* 0.5
		var i := Vector2i(q.floor())
		var f := q - Vector2(i)
		var off := lerpf(lerpf(image.get_pixel(i.x, i.y).r, image.get_pixel(i.x + 1, i.y).r, f.x),
			lerpf(image.get_pixel(i.x, i.y + 1).r, image.get_pixel(i.x + 1, i.y + 1).r, f.x), f.y)
		gaps += 1 if off > 0.0 else 0
	_ok(gaps == 0, "a thin lane has no gaps in the picture (%d of 400)" % gaps)
	print("ways_drawn_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _wet(of: WaysDrawn, land: Landform) -> int:
	var out := 0
	for way in of.ways:
		for q in way:
			out += 1 if land.wet_at(q.x, q.y) > 0.0 else 0
	return out


# Ends that are at no way and not at the grid's own edge.
func _short(of: WaysDrawn) -> int:
	var net := Squares.Net.new(of.ways, of.wide)
	var out := 0
	for i in of.ways.size():
		for e: Vector2 in [of.ways[i][0], of.ways[i][of.ways[i].size() - 1]]:
			out += 1 if absf(e.x) < 39.0 and absf(e.y) < 69.0 and net.nearest(e, i, Squares.MET).is_empty() else 0
	return out
