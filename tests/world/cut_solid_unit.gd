extends "res://tests/unit_ok_case.gd"

## cut_solid_unit - a flat-faced solid with words on its faces ([CutSolid]), on the six dice as shipped
## (data/props/die_N.prop.json) and on a second thing that is no die, a lettered gem of eight faces written here:
##
## - THE DICE ARE DICE: N matching faces each, any one turned onto any other; on all but the four, opposite numbers add up alike;
##   each its real size across.
## - WHAT WAS ROLLED IS WHAT SHOWS: lying on any face, with the printing turned for any number, the face it is read by is that
##   number's - the four's by the point it stands up. Control: left unturned, most read something else.
## - PRINTING IS GEOMETRY: built as a prop ([method Props.build]) the gem is two meshes, its body in its material and its letters
##   in their ink, the letters lying just off its faces; with nothing printed it is one. No [FaceWords] node is made.
## - Many of one printing share one mesh, and another printing is another.
## - Made safe: corners in a plane are no part, a number is printed as it is written, texts past a solid's most are cut.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=cut_solid_unit`)

# faces -> how far across from face to face (mm; the four from its middle to a point)
const DICE := {4: 18.0, 6: 19.0, 8: 23.0, 10: 22.66, 12: 25.0, 20: 26.0}
const GEM := {"shape": "solid", "points": [[0, 3, 0], [0, -3, 0], [2, 0, 0], [-2, 0, 0], [0, 0, 2], [0, 0, -2]], "bevel": 0.15,
	"printed": ["A", "B", "C", "D", "E", "F", "G", "H"], "material": "jade", "printing": "gilt", "hand": "roman"}
const STUFF := {"jade": {"kind": "stone", "color": "#3c7a5a"}, "gilt": {"kind": "metal", "color": "#d8b048"}}


func _init() -> void:
	_dice()
	_reads()
	_gem()
	_safe()
	print("cut_solid_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _die(n: int) -> PropPart:
	return PropMakes.solid_of("res://data/props/die_%d.prop.json" % n)


func _dice() -> void:
	for n: int in DICE:
		var p := _die(n)
		var c := CutSolid.convex(p)
		var turns := true
		for k in n:
			turns = turns and c.onto_itself(c.turn(0, k))
		_ok(c.faces.size() == n and p.printed.size() == n and turns, "a die of %d has %d faces, each turned onto any other"
			% [n, n])
		var across := (CutSolid.reach(p) if n == 4 else CutSolid.lift(p) * 2.0) * 1000.0
		_ok(absf(across - float(DICE[n])) < 0.01, "...and is %.2f mm across (%.2f)" % [DICE[n], across])
		var pairs := c.paired()
		_ok(n == 4 or range(n).all(func(k: int) -> bool:
			return c.faces[pairs[k]].normal.dot(c.faces[pairs[n - 1 - k]].normal) < -0.999), "...its opposite numbers alike")


func _reads() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n: int in DICE:
		var p := _die(n)
		var c := CutSolid.convex(p)
		var pairs := c.paired()
		var told := 0
		var unturned := 0
		for trial in 40:
			var lying := rng.randi_range(0, n - 1)
			var want := rng.randi_range(0, n - 1)
			var body := Basis(Quaternion(c.faces[lying].normal, CutSolid.read_way(p)))
			var read := CutSolid.lies(p, body)
			var shown := body * CutSolid.turn_for(p, want, int(read.x)) * c.faces[pairs[want]].normal
			told += int(int(read.x) == lying and read.y > 0.999 and shown.dot(CutSolid.read_way(p)) > 0.999)
			unturned += int((body * c.faces[pairs[want]].normal).dot(CutSolid.read_way(p)) > 0.999)
		_ok(told == 40 and unturned < 25, "a die of %d shows what was rolled, however it fell (control: unturned, %d of 40)"
			% [n, unturned])


func _gem() -> void:
	var built := _built(GEM)
	var meshes: Array = built["meshes"]
	_ok(meshes.size() == 2 and (meshes[0] as Node).get_meta("material") == "jade" and (meshes[1] as Node).get_meta("material")
		== "gilt",
		"a lettered gem is its body and its letters, each in its own material")
	var c := CutSolid.convex({"points": (GEM["points"] as Array).map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2]))})
	var off := PackedFloat32Array()
	for v: Vector3 in ((meshes[1] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var most := -INF
		for f in c.faces:
			most = maxf(most, (v * 100.0 - f.center).dot(f.normal))
		off.append(most)
	var flat := Array(off)
	_ok(float(flat.min()) > 0.005 and float(flat.max()) < 0.05, "...the letters on its faces, %.3f to %.3f cm off them"
		% [flat.min(), flat.max()])
	_ok((built["node"] as Node).find_children("*", "FaceWords", true, false).is_empty() and (built["faces"] as Array).is_empty(),
		"...and nothing of them made as it enters the tree")
	(built["node"] as Node).free()
	_ok((ThingLibrary.entry_of({"name": "a gem", "parts": [GEM]}, STUFF)["materials"] as Dictionary).has("gilt"),
		"kept in the library, it keeps its letters' material")
	var plain := _built(GEM.merged({"printed": []}, true))
	_ok((plain["meshes"] as Array).size() == 1, "with nothing printed it is the body alone")
	(plain["node"] as Node).free()
	var six := _die(6)
	_ok(CutSolid.mesh(six, ["1", "2"]) == CutSolid.mesh(six, ["1", "2"]) and CutSolid.mesh(six, ["1", "2"])
		!= CutSolid.mesh(six, ["2", "1"])
		and CutSolid.mesh(six, ["1"]).get_surface_count() == 2 and CutSolid.mesh(six, []).get_surface_count() == 1,
		"many of one printing are one mesh, another printing another")


func _safe() -> void:
	var flat: Array = _parts({"shape": "solid", "points": [[0, 0, 0], [1, 0, 0], [0, 0, 1], [1, 0, 1]]})
	_ok(flat.is_empty(), "corners in one plane are no part")
	var many := range(200).map(func(k: int) -> float: return float(k))
	var part: Dictionary = _parts(GEM.merged({"printed": many, "bevel": 90.0, "hand": "nobody's"}, true))[0]
	var printed: Array = part["printed"]
	_ok(printed[7] == "7" and printed.size() == Convex.MOST * 2 and float(part["bevel"]) <= 5.0
		and FaceWords.HANDS.has(part["hand"]),
		"a number is printed as written, and what is past the bounds is brought inside them")


static func _parts(part: Dictionary) -> Array:
	var safe := Props.sanitize({"things": [{"name": "a gem", "parts": [part]}], "materials": STUFF}, [])
	return (safe["things"][0] as Dictionary)["parts"] if not (safe["things"] as Array).is_empty() else []


static func _built(part: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [{"name": "a gem", "parts": [part]}], "materials": STUFF}, [])
	return Props.build(safe["things"][0], safe["materials"], 1)
