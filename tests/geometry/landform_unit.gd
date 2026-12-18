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


func _init() -> void:
	_sanitized()
	_level()
	_seeded()
	_stood_on()
	_wide()
	print("landform_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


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
