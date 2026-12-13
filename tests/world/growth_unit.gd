extends "res://tests/unit_ok_case.gd"

## growth_unit - runs grown through a space as a row says ([Growth]): ivy up a wall round a window
## (tests/fixtures/layouts/ivy_wall.json, a surface standing upright), and the Dispatch desk's roots row over a made room.
##
## - Every point of every stem lies on the wall's plane, off it by no more than its own thickness.
## - No point comes nearer the window than it is thick (CONTROL: grown knowing nothing of the window, a stem lies in it).
## - Every stem comes on at the wall's foot, climbs higher than it came on and reaches its least.
## - A stem never grows thicker along its way.
## - The same seed grows the same stems; another seed others.
## - The ivy row has nothing wrong with it (CONTROL: one with no salt, leaving by an edge it has not, is told so).
## - The Dispatch roots row has nothing wrong with it, and over a made room with two things on the desk grows runs in all four of
##   its systems, no walk inside a volume it is kept from, none lying on the desk nearer what stands there than it is thick.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=growth_unit`)

const Desk := preload("res://tests/legacy/bespoke/dispatch_kit.gd")
const FIXTURE := "res://tests/fixtures/layouts/ivy_wall.json"
const WINDOW := Rect2(0.9, 0.8, 1.2, 0.9)
const FEET := [Rect2(-0.3, -0.35, 0.6, 0.3), Rect2(0.6, -0.2, 0.3, 0.3)]


func _init() -> void:
	var row: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(FIXTURE)) as Dictionary)["ivy"]
	_ok(Growth.problems(row).is_empty(), "the ivy row has nothing wrong with it %s" % str(Growth.problems(row)))
	var broken := row.duplicate(true)
	broken.erase("salt")
	(broken["systems"][0] as Dictionary)["leave"] = "up"
	_ok(Growth.problems(broken).size() >= 2, "CONTROL: a row with no salt, leaving by an edge it has not, is told so %s"
		% str(Growth.problems(broken)))
	var off_plane := 0.0
	var in_window := false
	var blind_in := false
	var stems := 0
	var low := true
	var thicker := false
	var tendrils := 0
	for sd in range(1, 6):
		var g := Growth.new(row, _wall([WINDOW]))
		g.grow(sd)
		for run: Dictionary in g.runs:
			var pts: PackedVector3Array = run["points"]
			var rad: PackedFloat32Array = run["radii"]
			tendrils += int(run.get("tendril", false))
			for k in pts.size():
				off_plane = maxf(off_plane, absf(pts[k].z) - rad[k])
				in_window = in_window or _gap(Vector2(pts[k].x + 1.5, pts[k].y), WINDOW) < rad[k] - 0.0005
				if k > 0 and rad[k] > rad[k - 1] + 1e-6:
					thicker = true
		for c: Dictionary in g.crossings():
			stems += 1
			var from: Vector2 = c["from"]
			var to: Vector2 = c["to"]
			low = low and from.y <= 0.011 and to.y > from.y and float(c["reach"]) >= 0.3
		# (the control grown until it has failed once)
		if not blind_in:
			var blind := Growth.new(row, _wall([]))
			blind.grow(sd)
			for run: Dictionary in blind.runs:
				var pts: PackedVector3Array = run["points"]
				for k in pts.size():
					blind_in = blind_in or _gap(Vector2(pts[k].x + 1.5, pts[k].y), WINDOW) \
						< (run["radii"] as PackedFloat32Array)[k]
	_ok(off_plane < 1e-4 and stems > 10 and tendrils > 10,
		"every point lies on the wall, off it by no more than it is thick (%.5f m past; %d stems, %d tendrils)"
			% [off_plane, stems, tendrils])
	_ok(not in_window, "no stem comes nearer the window than it is thick")
	_ok(blind_in, "CONTROL: grown knowing nothing of the window, a stem lies in it")
	_ok(low, "every stem comes on at the wall's foot, climbs higher and reaches its least")
	_ok(not thicker, "no stem grows thicker along its way")
	var a := Growth.new(row, _wall([WINDOW]))
	var b := Growth.new(row, _wall([WINDOW]))
	var c := Growth.new(row, _wall([WINDOW]))
	a.grow(4)
	b.grow(4)
	c.grow(5)
	_ok(_points(a) == _points(b) and _points(a) != _points(c), "the same seed grows the same stems, another seed others")
	_roots()
	quit(1 if _fails > 0 else 0)


## The Dispatch desk's roots over a made room.
func _roots() -> void:
	var row: Dictionary = Layout.recipe("dispatch")["roots"]
	var said := Growth.problems(row, PackedStringArray(["ceiling", "half", "w", "d", "y", "far", "near"]))
	_ok(said.is_empty(), "the Dispatch roots row has nothing wrong with it %s" % str(said))
	var g := Desk.roots(FEET, [])
	g.grow(2)
	var systems := {}
	for run: Dictionary in g.runs:
		systems[String(run["system"])] = true
	_ok(systems.size() == 4, "the roots grow in all four of their systems (%s)" % ", ".join(systems.keys()))
	var inside := 0
	var vols: Dictionary = row["volumes"]
	for sys: Dictionary in row["systems"]:
		if String(sys["way"]) != "fall":
			continue
		for run: Dictionary in g.runs:
			if String(run["system"]) != String(sys["name"]):
				continue
			for p: Vector3 in run["points"]:
				for nm: Variant in sys.get("kept_from", []):
					var v: Dictionary = vols[nm]
					var rect := Layout.rect(v["rect"], {}).grow(-0.03)
					if rect.has_point(Vector2(p.x, p.z)) and p.y > float(v.get("above", -INF)) + 0.03:
						inside += 1
	_ok(inside == 0, "no walk goes inside a volume it is kept from (%d points)" % inside)
	var near := 0
	for run: Dictionary in g.over("top"):
		var pts: PackedVector3Array = run["points"]
		var rad: PackedFloat32Array = run["radii"]
		var end := int(run["off"])
		for k in range(int(run["from"]), pts.size() if end < 0 else end):
			for f: Rect2 in FEET:
				near += int(_gap(Vector2(pts[k].x, pts[k].z), f) < rad[k] - 0.001)
	_ok(g.crossings().size() >= 2 and near == 0,
		"roots cross the desk (%d), none nearer what stands there than it is thick (%d points)" % [g.crossings().size(), near])


## A wall 3 by 2.5 m standing at z = 0, facing +z, [param feet] on it in its own (u, v).
static func _wall(feet: Array) -> Dictionary:
	return {"measures": {}, "clear": [], "surfaces": {"wall": {"origin": Vector3(-1.5, 0.0, 0.0), "across": Vector3.RIGHT,
		"along": Vector3.UP, "up": Vector3.BACK, "size": Vector2(3.0, 2.5), "feet": feet}}}


## How far [param p] is from [param rect] (0 inside).
static func _gap(p: Vector2, rect: Rect2) -> float:
	return Vector2(maxf(maxf(rect.position.x - p.x, p.x - rect.end.x), 0.0),
		maxf(maxf(rect.position.y - p.y, p.y - rect.end.y), 0.0)).length()


static func _points(g: Growth) -> Array:
	return g.runs.map(func(run: Dictionary) -> PackedVector3Array: return run["points"])
