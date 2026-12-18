extends "res://tests/unit_ok_case.gd"

## A land of tiles (src/geometry/tiles.gd): a unit of tests/geometry/geometry_units_check.gd (`-- --only=tiles_unit`)
##
## - no tile repeats: two tiles' points, each seen from its own middle, share none (control: a tile against itself shares all).
## - nothing ends at a tile's edge: as many points stand in a band across an edge as in one as wide inside a tile, none closer
##   than its neighbors stray.
## - a land of more tiles holds the points a smaller one did, where they were.
## - far tiles keep fewer, each wider for it, and the ground they cover stays about the same.
## - what is drawn together grows with distance, and every place is in one square.
## - the lines of a patchwork are its parcels' borders: the two parcels beside one are equally far from it.

const THIN := [{"from": 2, "keep": 1.0}, {"from": 5, "keep": 0.25}]


func _init() -> void:
	_never_twice()
	_across_an_edge()
	_thinned()
	_squares()
	_borders()
	print("tiles_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _points(to: int, thin := [], seed := 5) -> Layouts.Points:
	var out := Layouts.Points.new()
	Tiles.scattered(0, to, 12.0, seed, thin, 1.0, out)
	return out


static func _in_tile(pts: Layouts.Points, tile: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts.at:
		if Tiles.of(p) == tile:
			out.append(p - Vector2(tile) * Tiles.ACROSS)
	return out


static func _shared(a: PackedVector2Array, b: PackedVector2Array) -> int:
	var n := 0
	for p in a:
		for q in b:
			if p.distance_to(q) < 0.05:
				n += 1
				break
	return n


func _never_twice() -> void:
	var pts := _points(2)
	var middle := _in_tile(pts, Vector2i.ZERO)
	var most := 0
	for t: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 2), Vector2i(-2, 1)]:
		most = maxi(most, _shared(middle, _in_tile(pts, t)))
	_ok(middle.size() > 200 and most <= 2, "no tile is another over again (%d of %d points alike)" % [most, middle.size()])
	_ok(_shared(middle, middle) == middle.size(), "control: a tile against itself is")
	var wider := _points(3).at
	var held := {}
	for p in wider:
		held[p] = true
	var gone := 0
	for p in pts.at:
		gone += 0 if held.has(p) else 1
	_ok(gone == 0, "a wider land holds the smaller one's points where they were (%d moved)" % gone)
	_ok(_shared(middle, _in_tile(_points(0, [], 6), Vector2i.ZERO)) < middle.size() / 20, "another number is another land")


func _across_an_edge() -> void:
	var edge := 0
	var inside := 0
	for p in _points(2).at:
		if absf(p.y) < 300.0:
			edge += 1 if absf(absf(p.x) - Tiles.ACROSS * 0.5) < 20.0 else 0
			inside += 1 if absf(absf(p.x) - Tiles.ACROSS) < 20.0 else 0
	_ok(absf(float(edge) / inside - 1.0) < 0.2, "as many stand across a tile's edge as inside one (%d, %d)" % [edge, inside])


func _thinned() -> void:
	var pts := _points(5, THIN)
	var near := 0
	var far := 0
	var wide := 0.0
	for i in pts.count():
		var r := Tiles.ring(pts.at[i])
		near += 1 if r == 1 else 0
		if r == 5:
			far += 1
			wide += pow(pts.bulk[i], 2.0)
	var a := near / 8.0
	var b := far / 40.0
	_ok(b < a * 0.45 and b > a * 0.2, "a far tile keeps its share (%.0f a tile near, %.0f far)" % [a, b])
	_ok(absf(wide / 40.0 / a - 1.0) < 0.15, "...each wider, the same ground covered (%.2f of it)" % (wide / 40.0 / a))


func _squares() -> void:
	var chunks := [{"from": 0, "across": 1}, {"from": 2, "across": 2}, {"from": 5, "across": 4}]
	_ok(Tiles.chunk(Vector2(10, 10), chunks).z == 1 and Tiles.chunk(Vector2(250 * 3, 0), chunks).z == 2
		and Tiles.chunk(Vector2(250 * 9, 0), chunks).z == 4, "what is drawn together grows with distance")
	var wrong := 0
	for i in 400:
		var p := Vector2(-2400.0 + 12.0 * i, 37.0 * (i % 60) - 1100.0)
		var c := Tiles.chunk(p, chunks)
		var t := Tiles.of(p)
		if floori(float(t.x) / c.z) != c.x or floori(float(t.y) / c.z) != c.y:
			wrong += 1
	_ok(wrong == 0, "every place is in the square it is drawn with (%d not)" % wrong)


func _borders() -> void:
	var lines := Tiles.parcel_lines(0, 1, 60.0, 77)
	var wrong := 0
	for l: Array in lines:
		var mid: Vector2 = ((l[0] as Vector2) + (l[1] as Vector2)) * 0.5
		var off := PackedFloat32Array()
		for j in range(int(l[3]) - 3, int(l[3]) + 4):
			for i in range(int(l[2]) - 3, int(l[2]) + 4):
				off.append(Tiles.parcel(i, j, 60.0, 77).distance_to(mid))
		off.sort()
		if off[1] - off[0] > 0.05:
			wrong += 1
	_ok(lines.size() > 100 and wrong == 0, "each line runs halfway between two parcels (%d of %d do not)" % [wrong, lines.size()])
