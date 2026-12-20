extends "res://tests/unit_ok_case.gd"

## The ground a distribution stands on (src/geometry/landform.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=landform_unit`)
##
## - A land as written is made sure of: every number in its range, a shape it does not know the plain; what is wrong is said
##   (control: a land as a land field writes it, nothing).
## - Level over the city's core, rising past it to hills of about its height (control: the same land with no rise is as high near
##   the city as far off); falling away below the city's level where its rise is below 0.
## - The same numbers and seed give the same land, another seed another; every shape is level at its core and stands above it.
## - What stands on it never floats: the lowest under a footprint is no higher than the land at its middle; a level core has no
##   slope; its heights as an image are its heights in meters; its mesh has a point at every other grid point.
## - A course that is a coast has the sea all along one side of it and dry land on the other, its brink a cliff where it has no
##   beach (control: the same course with no sea leaves the land as it was).
## - A river never goes through a mountain: at its foot it has a head, and the mountain over it keeps its height but for a ravine
##   (control: the river on this side of it is cut to the water through its hills as ever).


func _init() -> void:
	_sanitized()
	_level()
	_seeded()
	_stood_on()
	_wide()
	_ranges()
	_coast()
	_rivers_head()
	print("landform_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A river that runs at a great mountain, whose peak it would go through.
func _rivers_head() -> void:
	var said := {"shape": "hills", "height": 40, "size": 400, "reach": 14000, "water": {"level": -6},
		"beyond": {"shape": "massifs", "from": 2000, "full": 5000, "height": 4000, "size": 9000, "share": 0.0,
			"summit": [9000, 0]}}
	var river := {"key": "river", "at": [0, 0], "wide": 30, "cut": 9, "ease": 34, "wander": 0}
	var plain := Landform.of(said, 5, 200.0).shaped([] as Array[Courses.Line])
	var land := Landform.of(said, 5, 200.0).shaped(Courses.of([river], 5))
	var deepest := 0.0
	var wet := 0
	var tall := 0.0
	var rises := true
	for k in 120:
		var p := Vector2(100.0 * k, 0.0)
		var h := land.at(p).x
		if p.x <= 1500.0:
			wet += int(h < -6.0)
		tall = maxf(tall, plain.at(p).x)
		if plain.at(p).x > 400.0:
			deepest = maxf(deepest, plain.at(p).x - h)
			rises = rises and h > 300.0
	_ok(wet == 16, "this side of the mountain it is a river all along (%d of 16)" % wet)
	_ok(tall > 2000.0 and rises and deepest <= Landform.HEAD.z + 0.1,
		"a mountain of %.0f keeps its height but for a ravine (%.1f cm at the deepest)" % [tall, deepest])


## The sea on one side of a course, the land on the other.
func _coast() -> void:
	var said := {"shape": "hills", "height": 40, "size": 400, "reach": 1500, "water": {"level": -6}}
	var row := {"key": "coast", "at": [-300, 0], "turn": 90, "sea": "right", "cut": 40, "cliff": 45, "face": 12, "ease": 100,
		"beach": 0.0}
	var plain := Landform.of(said, 5, 200.0)
	var land := Landform.of(said, 5, 200.0, 0.0, Courses.of([row], 5))
	var sea := 0
	var dry := 0
	var brink := -INF
	for k in 41:
		var z := -1000.0 + 50.0 * k
		sea += int(land.wet_at(-700.0, z) > 20.0)
		dry += int(land.wet_at(-200.0, z) < 0.0)
		for j in 12:
			brink = maxf(brink, land.height_at(-345.0 + 8.0 * j, z))
	_ok(sea == 41 and dry == 41, "a coast has the sea on its one side and land on the other (%d, %d of 41)" % [sea, dry])
	_ok(brink > 20.0, "its brink is a cliff (%.0f cm)" % brink)
	_ok(absf(land.height_at(500.0, 0.0) - plain.height_at(500.0, 0.0)) < 0.01, "far inland the land is as it was")
	row["bays"] = [{"at": [-300, 0], "size": 300}]
	var bay := Landform.of(said, 5, 200.0, 0.0, Courses.of([row], 5))
	var top := func(on: Landform, z: float) -> float:
		var out := -INF
		for j in 8:
			out = maxf(out, on.height_at(-345.0 + 8.0 * j, z))
		return out
	_ok(top.call(bay, 0.0) < 8.0 and top.call(land, 0.0) > 15.0 and absf(top.call(bay, 600.0) - top.call(land, 600.0)) < 0.01,
		"a bay is a low shore where it is said, the cliff as it was elsewhere (%.0f cm for %.0f)"
			% [top.call(bay, 0.0), top.call(land, 0.0)])
	row.erase("bays")
	row["sea"] = "none"
	row["cut"] = 0
	_ok(Landform.of(said, 5, 200.0, 0.0, Courses.of([row], 5)).heights == plain.heights, "a course with no sea changes nothing")


## Mountains along a strip's edges ([Ranges]): their close mesh meets the land's at their foot, some peaks far over the rest
## (control: none `wild`), and a tall one leans in over the land (control: upright).
func _ranges() -> void:
	var strip := Rect2(-200, -2000, 400, 4000)
	var rims := {"height": 60, "wide": 80, "size": 60, "long": 400, "wild": 0.7, "arch": 0.5}
	var tell := func(more: Dictionary) -> Landform:
		return Landform.of({"shape": "plain", "height": 0, "rims": rims.merged(more, true)}, 5, 100.0, 0.0, [], strip)
	var land: Landform = tell.call({})
	var foot := land.ranges_from()
	_ok(foot > 100.0 and foot <= 120.0 and land.height_at(foot, 37.0) < 0.5 and land.height_at(0.0, 0.0) < 0.5,
		"they stand from their foot out, the land between them level (%.0f cm out)" % foot)
	var even: Landform = tell.call({"wild": 0.0})
	_ok(land.high > even.high * 1.6, "a few peaks tower (%.0f cm; control: %.0f with none wild)" % [land.high, even.high])
	var verts := 0
	var inner := INF
	for m in land.ranges.meshes(land):
		var box := m.get_aabb()
		inner = minf(inner, minf(absf(box.position.x), absf(box.end.x)))
		verts += (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_ok(verts > land.heights.size() and land.ranges.lean(100.0) > 10.0
		and (tell.call({"arch": 0.0}) as Landform).ranges.lean(100.0) == 0.0,
		"drawn far more closely than the land (%d points to its %d), the tall leaning in" % [verts, land.heights.size()])
	_ok(inner > 0.2, "none reaches the middle (%.2f m)" % inner)
	# against a band's walls: no cleft behind them, the tall onto the top, none out through the metal or far outside
	var band := Ribbon.of({"width": 400.0, "thick": 14.0, "wall": 54.0, "ahead": [{"length": 2000.0}],
		"behind": [{"length": 2000.0}]})
	var rim := band.rim_thick()
	var cap := 54.0 + rim * 0.6
	var met := {}
	var astray := 0
	var banked := 0
	for grows: float in [1.0, 0.0]:
		var held: Landform = tell.call({"grows": grows})
		var onto := 0
		var apart := 0
		for k in 60:
			var z := -900.0 + 30.0 * k
			var top := Vector2(196.0, 10.0 + 2.5 * k)
			var back := held.ranges._back(top, 0.0, z, 1.0, band)
			var last := back[back.size() - 1]
			onto += 1 if last.x > 200.0 and last.y > cap - 12.0 else 0
			apart += 1 if last.y < minf(top.y, cap) - 12.0 else 0
			if grows > 0.0:
				banked += 1 if held.ranges._banked(5.0, cap, z, 1.0) > 15.0 else 0
				for p in back:
					astray += 1 if p.x > 200.0 + rim * 2.0 or (top.y < cap and p.x > 200.0) else 0
		met[grows] = Vector2i(onto, apart)
	_ok((met[1.0] as Vector2i).x > 30 and (met[1.0] as Vector2i).y == 0 and (met[0.0] as Vector2i).x == 0
		and (met[0.0] as Vector2i).y > 30,
			"they grow onto a wall, with no cleft behind (%s of 60 onto its top, %s apart; control: %s)"
			% [(met[1.0] as Vector2i).x, (met[1.0] as Vector2i).y, met[0.0]])
	_ok(astray == 0 and banked > 15 and banked < 60,
		"none comes out through the wall or far past it (%d), the low banked up against it in places (%d of 60)"
			% [astray, banked])


func _wide() -> void:
	var raw := {"shape": "plain", "height": 5, "rise": 0.0, "mounds": [{"at": [100, -60], "size": 80, "height": 20, "top": 0.5}],
		"beyond": {"shape": "mountains", "height": 600, "size": 900, "from": 900, "full": 2500}}
	var land := Landform.of(raw, 5, 80.0, 1000.0)
	_ok(absf(land.height_at(100, -60) - land.height_at(112, -60)) < 1.5 and land.height_at(100, -60) > 15.0,
		"a mound rises where it is put, level on top (%.1f cm)" % land.height_at(100, -60))
	var near := 0.0
	var far := 0.0
	for a in 24:
		var d := Vector2.from_angle(TAU * a / 24.0)
		near = maxf(near, land.height_at(d.x * 500.0, d.y * 500.0))
		far = maxf(far, land.height_at(d.x * 2800.0, d.y * 2800.0))
	_ok(far > 200.0 and near < 30.0, "mountains stand beyond, none near (%.0f cm off, %.0f near)" % [far, near])
	_ok(land.rect.size.x >= Landform.HORIZON * 2.0 - 1.0, "under a world of tiles it goes on to the horizon")
	_ok(Landform.of(Landform.sanitize(raw), 5, 80.0, 1000.0).height_at(100, -60) > 15.0,
		"a land made sure of twice keeps its mounds")
	var rect := Rect2(-200, -30000, 400, 70000)
	var band := Landform.of(raw, 5, 80.0, 1000.0, [], rect)
	_ok(absf(band.height_at(100, -60) - band.height_at(112, -60)) < 1.5 and band.height_at(100, -60) > 15.0,
		"...as it does on a ribbon's strip (%.1f cm)" % band.height_at(100, -60))
	var z := band._lines_z
	_ok(z[0] == rect.position.y and z[-1] == rect.end.y and band.heights.size() <= Landform.STRIP_MOST * 1.05
		and z[int(band.open.z)] == 0.0 and z[int(band.open.z) + 1] <= Landform.STRIP_CELL * 1.05 and z[-1] - z[-2] > 20.0,
		"whose lines run from end to end, close at its middle and opening out (%d, the last %.0f cm)" % [z.size(), z[-1] - z[-2]])
	var off := 0.0
	for k in 60:
		var zz := -29000.0 + 1150.0 * k + 3.0
		var at := band._between_z(zz)
		off = maxf(off, absf(lerpf(z[int(at)], z[int(at) + 1], at - int(at)) - zz))
	_ok(off < 0.5, "a place along it is found between its own two lines (%.2f cm off)" % off)
	raw.erase("mounds")
	_ok(Landform.of(raw, 5, 80.0, 1000.0).height_at(100, -60) < 8.0, "THE CONTROL: no mound, no rise")
	_ok(not Landform.problems({"shape": "plain", "mounds": [{"size": 5}]}).is_empty()
		or not Landform.problems({"shape": "plain", "paint": {"grass": "#00ff00"}}).is_empty(),
			"what is no mound or paint is said")


func _sanitized() -> void:
	var safe := Landform.sanitize({"shape": "moon", "height": 9999, "rough": -2, "color": "nope"}, "#123456")
	_ok(String(safe["shape"]) == "plain" and float(safe["height"]) == 800.0 and float(safe["rough"]) == 0.0
		and String(safe["color"]) == "#123456" and float(safe["size"]) == 300.0,
		"a land as written is made sure of: shape, numbers in range, its color, defaults (%s)" % str(safe))
	var wrong := Landform.problems({"shape": "moon", "height": "tall", "colour": "#fff"})
	_ok(wrong.size() == 3, "a shape it does not know, a number that is not one, a word it is not told are said (%s)"
		% "; ".join(wrong))
	_ok(Landform.problems({"shape": "hills", "height": 80, "size": 400, "color": "#151922"}).is_empty(),
		"THE CONTROL: a land as a land field writes it, nothing")


func _level() -> void:
	var land := Landform.of({"shape": "hills", "height": 100, "size": 300, "rise": 0.6, "reach": 1500}, 3, 200.0)
	var core := 0.0
	for a in 12:
		# (a grid cell in from its edge: the grid's blend reaches one cell)
		var p := Vector2.from_angle(TAU * a / 12.0) * (200.0 * Landform.CORE - land.rect.size.x / float(Landform.GRID - 1))
		core = maxf(core, absf(land.height_at(p.x, p.y)))
	_ok(core < 0.01, "level over the city's core (%.4f cm at most)" % core)
	_ok(land.high > 30.0 and land.high <= 100.0 and land.low >= 0.0,
		"rising past it to hills of about its height, never below the city's level (%.1f to %.1f cm)" % [land.low, land.high])
	var near := _ring(land, 400.0)
	var far := _ring(land, 1200.0)
	var flat_rise := Landform.of({"shape": "hills", "height": 100, "size": 300, "rise": 0.0, "reach": 1500}, 3, 200.0)
	_ok(far > near * 1.4, "higher far off than near the city (%.1f against %.1f cm)" % [far, near])
	_ok(_ring(flat_rise, 400.0) > near * 1.4, "THE CONTROL: with no rise it is as high near the city (%.1f cm)"
		% _ring(flat_rise, 400.0))
	var falling := Landform.of({"shape": "hills", "height": 100, "size": 300, "rise": -1.0, "reach": 1500}, 3, 200.0)
	_ok(falling.low < -40.0, "falling away from a city on a rise (%.1f cm at its lowest)" % falling.low)


## The land's mean height on a ring [param r] cm round the middle.
func _ring(land: Landform, r: float) -> float:
	var s := 0.0
	for a in 48:
		var p := Vector2.from_angle(TAU * a / 48.0) * r
		s += land.height_at(p.x, p.y)
	return s / 48.0


func _seeded() -> void:
	var a := Landform.of({"shape": "ridges", "height": 200}, 5)
	_ok(a.heights == Landform.of({"shape": "ridges", "height": 200}, 5).heights, "the same numbers and seed, the same land")
	_ok(a.heights != Landform.of({"shape": "ridges", "height": 200}, 6).heights, "THE CONTROL: another seed, another")
	for shape: String in Landform.SHAPES:
		var l := Landform.of({"shape": shape, "height": 150, "size": 400, "reach": 2000}, 7, 300.0)
		_ok(absf(l.height_at(0.0, 0.0)) < 0.01 and l.high > 5.0,
			"%s: level at its core, standing up to %.0f cm past it" % [shape, l.high])


func _stood_on() -> void:
	var land := Landform.of({"shape": "hills", "height": 120, "size": 250, "rough": 0.8, "reach": 1200}, 9, 100.0)
	var floats := 0
	for i in 200:
		var at := Vector2(float(i % 20) * 50.0 - 500.0, float(i / 20) * 100.0 - 500.0)
		if land.under(at, 30.0, 20.0, float(i * 17)) > land.height_at(at.x, at.y) + 0.001:
			floats += 1
	_ok(floats == 0, "the lowest under a footprint is never above the land at its middle (%d of 200)" % floats)
	_ok(land.slope_at(0.0, 0.0) < 0.001 and land.slope_at(700.0, 300.0) > 0.0, "a level core has no slope, the hills some")
	var img := land.image()
	var at := Vector2i(150, 40)
	var x := land.rect.position.x + float(at.x) * land.rect.size.x / float(Landform.GRID - 1)
	var z := land.rect.position.y + float(at.y) * land.rect.size.y / float(Landform.GRID - 1)
	_ok(img.get_width() == Landform.GRID and absf(img.get_pixelv(at).r - land.height_at(x, z) * 0.01) < 1e-4
		and land.rect_m().size.x == land.rect.size.x * 0.01,
		"its heights as an image are its heights, in meters, over its rectangle in meters")
	var mesh := land.mesh(2)
	var n := (Landform.GRID - 1) / 2 + 1
	_ok((mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == n * n,
		"its mesh has a point at every other grid point (%d)" % (n * n))
