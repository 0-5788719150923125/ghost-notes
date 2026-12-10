extends "res://tests/unit_ok_case.gd"

## shape_field_unit - solids of one shape share what is made of it ([ShapeField]), and a distance asked alone is a sample's:
##
## - ONE SHAPE'S FIELD IS MADE ONCE: a second leaf of the same outline takes the grid kept for the first (a mark planted in what
##   is kept comes back in it) and nothing more is kept; its surface points are the first's (CONTROL: a leaf whose outline
##   differs by half a millimeter at one point has a grid of its own, and one moved in its box has points of its own).
## - EVERY NUMBER A SAMPLE READS TELLS TWO SHAPES APART: each member of a field changed in turn changes [method
##   ShapeField._shape_key], but those that follow from the rest ([constant FOLLOWS]) - so a member added and left out of the
##   key fails here (CONTROL: `ready`, which follows, changed leaves the key as it was).
## - A DISTANCE IS ITS SAMPLE'S, TO THE BIT: [method ShapeField.distance] at 729 points in and round each kind of solid, one of
##   them scaled, is `sample().x` (CONTROL: a sheet's distance before it is rounded as a sample rounds it differs at some).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=shape_field_unit`)

## The members a sample does not read, or that follow from those it does.
const FOLLOWS := ["spec", "ready", "grid", "gw", "gh", "cell", "g0", "_least", "_surface", "_surface_made"]


func _init() -> void:
	ShapeField._grids.clear()
	ShapeField._surfaces.clear()
	print("-- one shape's field is made once")
	var a := _leaf()
	a.prepare()
	var pts := a.surface_points()
	_ok(ShapeField._grids.size() == 1 and ShapeField._surfaces.size() == 1 and a.gw > 8 and pts.size() > 20,
		"a leaf's field is made and kept: %d x %d cells, %d surface points" % [a.gw, a.gh, pts.size()])
	var kept: Array = ShapeField._grids.values()[0]
	var grid: PackedFloat32Array = kept[0]
	var marked := grid.duplicate()
	marked[0] = 123.0
	kept[0] = marked
	var b := _leaf()
	b.prepare()
	_ok(b.grid[0] == 123.0 and b.gw == a.gw and b.gh == a.gh and b.cell == a.cell and b.g0 == a.g0
		and ShapeField._grids.size() == 1, "a second leaf of the same outline takes the grid kept, and nothing more is kept")
	kept[0] = grid
	_ok(_leaf().surface_points() == pts and ShapeField._surfaces.size() == 1, "...and its surface points are the first's")
	var c := _leaf()
	c.prof[3] = (c.prof[3] as Vector2) + Vector2(0.0005, 0.0)
	c.prepare()
	_ok(ShapeField._grids.size() == 2 and c.grid != a.grid,
		"CONTROL: a leaf whose outline differs at one point has a grid of its own")
	var d := _leaf()
	d.box.position.y -= 0.0004
	_ok(d.surface_points() != pts and ShapeField._surfaces.size() == 2, "CONTROL: a leaf moved in its box has points of its own")

	print("-- every number a sample reads tells two shapes apart")
	var plain := JSON.stringify(var_to_str(_leaf()._shape_key()))
	var named := 0
	for p: Dictionary in _leaf().get_property_list():
		var name := String(p["name"])
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or FOLLOWS.has(name):
			continue
		var f := _leaf()
		var to: Variant = _changed(f.get(name))
		if to == null:
			_ok(false, "`%s` is of a kind this unit cannot change" % name)
			continue
		f.set(name, to)
		named += 1
		if JSON.stringify(var_to_str(f._shape_key())) == plain:
			_ok(false, "`%s` changed changes the key" % name)
	_ok(named >= 26, "each of %d members changed in turn changes the key" % named)
	var e := _leaf()
	e.ready = not e.ready
	_ok(JSON.stringify(var_to_str(e._shape_key())) == plain, "CONTROL: `ready`, which follows from the rest, leaves it as it was")

	print("-- a distance is its sample's, to the bit")
	var scaled := _leaf()
	scaled.scale = Vector3(1.2, 0.8, 1.0)
	scaled._least = 0.8
	var kinds := {"a sheet": _leaf(), "a scaled sheet": scaled, "a walled extrude": _tray(), "a lathe": _cup(),
		"a box": _plain("box"), "a ball": _plain("ball"), "a ring": _plain("ring"), "a tube": _plain("capsules")}
	for what: String in kinds:
		var f: ShapeField = kinds[what]
		var off := 0
		var inside := 0
		for p in _round(f.box):
			var s := f.sample(p).x
			off += 1 if f.distance(p) != s else 0
			inside += 1 if s < 0.0 else 0
		_ok(off == 0 and inside > 0, "%s: its distance is its sample's at every point (%d of 729 inside it)" % [what, inside])
	var raw := 0
	var leaf := _leaf()
	leaf.prepare()
	for p in _round(leaf.box):
		raw += 1 if leaf._sheet_d(p) != leaf.sample(p).x else 0
	_ok(raw > 0, "CONTROL: a sheet's distance before it is rounded differs from its sample's at %d points" % raw)
	ShapeField._grids.clear()
	ShapeField._surfaces.clear()
	quit(1 if _fails > 0 else 0)


## 729 points in and round [param box], a few millimeters past it.
static func _round(box: AABB) -> PackedVector3Array:
	var b := box.grow(0.003)
	var out := PackedVector3Array()
	for i in 9:
		for j in 9:
			for k in 9:
				out.append(b.position + b.size * Vector3(i, j, k) / 8.0)
	return out


## [param v] as another value of its kind; null for a kind not known here.
static func _changed(v: Variant) -> Variant:
	match typeof(v):
		TYPE_STRING:
			return String(v) + "x"
		TYPE_FLOAT:
			return float(v) + 0.125
		TYPE_VECTOR2:
			return (v as Vector2) + Vector2(0.125, 0.0)
		TYPE_VECTOR3:
			return (v as Vector3) + Vector3(0.125, 0.0, 0.0)
		TYPE_AABB:
			return (v as AABB).grow(0.125)
		TYPE_ARRAY:
			return (v as Array) + [Vector2(0.5, 0.5)]
		TYPE_PACKED_VECTOR3_ARRAY:
			return (v as PackedVector3Array) + PackedVector3Array([Vector3.ONE])
		TYPE_PACKED_FLOAT32_ARRAY:
			return (v as PackedFloat32Array) + PackedFloat32Array([0.125])
	return null


## A fern's leaf: a thin bent sheet 6 mm by 24, its outline 24 points.
static func _leaf() -> ShapeField:
	var f := ShapeField.new()
	f.kind = "sheet"
	f.thick = 0.0008
	f.bend = 0.15
	f.fold = 0.25
	f.sheet_w = 0.006
	f.sheet_l = 0.024
	f.sheet_o = Vector2(0.0, -0.012)
	for i in 24:
		var a := TAU * float(i) / 24.0
		f.prof.append(Vector2(0.003 * sin(a), -0.012 * cos(a)))
	f.box = AABB(Vector3(-0.003, 0.0, -0.012), Vector3(0.006, 0.003, 0.024))
	f.pivot = Vector3(0.0, 0.0, 0.0)
	return f


## A tray: a five-sided outline raised 2 cm, hollowed above its floor.
static func _tray() -> ShapeField:
	var f := ShapeField.new()
	f.kind = "extrude"
	f.prof = [Vector2(-0.02, -0.015), Vector2(0.02, -0.015), Vector2(0.025, 0.005), Vector2(0.0, 0.02), Vector2(-0.025, 0.005)]
	f.height = 0.02
	f.k_in = 0.7
	f.floor_y = 0.003
	f.mid2 = Vector2(0.0, 0.0)
	f.box = AABB(Vector3(-0.025, 0.0, -0.015), Vector3(0.05, 0.02, 0.035))
	return f


## A cup: a profile turned about its axis, hollow.
static func _cup() -> ShapeField:
	var f := ShapeField.new()
	f.kind = "lathe"
	f.prof = [Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.03, 0.02), Vector2(0.025, 0.05), Vector2(0.02, 0.05),
		Vector2(0.022, 0.02), Vector2(0.015, 0.006), Vector2(0.0, 0.006)]
	f.box = AABB(Vector3(-0.03, 0.0, -0.03), Vector3(0.06, 0.05, 0.06))
	return f


## A solid in a closed form ([param kind]: box, ball, ring or capsules), 4 cm by 2 by 3.
static func _plain(kind: String) -> ShapeField:
	var f := ShapeField.new()
	f.kind = kind
	f.ready = true
	f.box = AABB(Vector3(-0.02, 0.0, -0.015), Vector3(0.04, 0.02, 0.03))
	f.half = f.box.size * 0.5
	f.round_r = 0.003
	f.radii = f.box.size * 0.5
	f.ring_r = 0.012
	f.ring_t = 0.004
	f.caps_a = PackedVector3Array([Vector3(-0.015, 0.01, 0.0), Vector3(0.0, 0.01, 0.0)])
	f.caps_b = PackedVector3Array([Vector3(0.0, 0.01, 0.0), Vector3(0.015, 0.012, 0.008)])
	f.caps_r = PackedFloat32Array([0.004, 0.003])
	return f
