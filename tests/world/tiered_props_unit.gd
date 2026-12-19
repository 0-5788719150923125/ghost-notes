extends "res://tests/unit_ok_case.gd"

## Copies drawn over a world of tiles (src/world/tiered_props.gd, world_tiers.gd, data/tiers/): a unit of
## tests/world/world_units_check.gd (`-- --only=tiered_props_unit`)
##
## - every copy is in one square, and wherever a copy may be handed over both ways are there: a way begins no later than the first
##   of its copies is (control: a tier's number changed alone moves where one hands over).
## - each way's material begins where the one before it ends, so a copy is always in one of them; with no band they meet at a
##   line.
## - the far shape has fewer faces and the prop's own outline, and a part colored apart is still told apart in it.
## - a thing is handed over by how tall it is seen: twice as large, twice as far.
## - every tiers file reads, its ways in order.

const STUFF := {"stone": {"kind": "painted", "color": "#ffffff"}, "thatch": {"kind": "painted", "color": "#ff0000"}}


func _init() -> void:
	var safe := Props.sanitize({"things": [{"name": "cottage", "parts": [
		{"name": "walls", "shape": "box", "size": [6, 4, 4], "at": [0, 2, 0], "material": "stone"},
		{"name": "roof", "shape": "cone", "size": [8, 3, 8], "at": [0, 5.5, 0], "material": "thatch"},
		{"shape": "ball", "size": 1.5, "at": [2, 7, 0], "material": "stone"}]}], "materials": STUFF}, [])
	var built := Props.build(safe["things"][0], safe["materials"], 3)
	var copies := InstancedProps.Copies.new()
	for i in 240:
		var a := i * 2.4
		copies.add(Transform3D(Basis.IDENTITY, Vector3(cos(a), 0.0, sin(a)) * (0.1 * i)))
		copies.paint("roof", Color.from_hsv(fposmod(i * 0.1, 1.0), 0.5, 0.5))
	var tiers := WorldTiers.of("land")
	_squares(copies, tiers)
	_handed_over(built, copies, tiers)
	_far_shape(built)
	(built["node"] as Node).free()
	_ok(is_equal_approx(WorldTiers.distance(0.2, 0.01, 38.0), 2.0 * WorldTiers.distance(0.1, 0.01, 38.0))
		and WorldTiers.distance(1.0, 0.0, 38.0) == INF, "twice as large is handed over twice as far")
	for key: String in Data.keys("tiers"):
		var t := WorldTiers.of(key)
		var last := INF
		var falls := true
		for row: Dictionary in t["draws"]:
			falls = falls and float(row["until"]) < last
			last = float(row["until"])
		_ok(falls and not (t["chunks"] as Array).is_empty(), "%s: each way until a smaller size than the one before" % key)
	print("tiered_props_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _squares(copies: InstancedProps.Copies, tiers: Dictionary) -> void:
	var n := 0
	var cut := TieredProps.squares(copies, tiers["chunks"])
	for at: Vector3i in cut:
		n += (cut[at] as InstancedProps.Copies).count()
	_ok(n == copies.count() and cut.size() > 8, "every copy in one square (%d in %d squares)" % [n, cut.size()])


# Each square's ways, by the box they share: `[way, begin, end]`s.
static func _ways(holder: Node3D) -> Dictionary:
	var out := {}
	for m: MultiMeshInstance3D in holder.get_children():
		if m.has_meta("casts"):
			continue
		var row := [String(m.get_meta("way")), m.visibility_range_begin, m.visibility_range_end]
		var here: Array = out.get(m.custom_aabb, [])
		if not here.has(row):
			here.append(row)
		out[m.custom_aabb] = here
	return out


func _handed_over(built: Dictionary, copies: InstancedProps.Copies, tiers: Dictionary) -> void:
	var faces := TieredProps.faces_of(built, ["roof"])
	var drawn := TieredProps.drawn(built, faces, copies, tiers)
	var ways := _ways(drawn)
	var gaps := 0
	for box: AABB in ways:
		for i in range(1, (ways[box] as Array).size()):
			gaps += 0 if float(ways[box][i][1]) < float(ways[box][i - 1][2]) else 1
	_ok(ways.size() > 8 and gaps == 0, "each way is there before the one before it ends (%d squares, %d gaps)"
		% [ways.size(), gaps])
	var whole := _handed(drawn, "whole")
	var plain := _handed(drawn, "plain")
	_ok(whole.y > 0.0 and is_equal_approx(whole.y, plain.x) and is_equal_approx(whole.z, plain.z) and whole.z > 0.0
		and is_equal_approx(whole.w, plain.w), "a copy is handed from one way to the next at one distance (%s, %s)"
			% [whole, plain])
	var sooner := tiers.duplicate(true)
	sooner["draws"][0]["until"] = 0.07
	var other := TieredProps.drawn(built, faces, copies, sooner)
	var first := func(w: Dictionary) -> float:
		var most := 0.0
		for box: AABB in w:
			for row: Array in w[box]:
				most = maxf(most, float(row[2]) if String(row[0]) == "whole" else 0.0)
		return most
	_ok(float(first.call(_ways(other))) < float(first.call(ways)), "control: a tier's number alone hands over sooner")
	drawn.free()
	other.free()
	var light := TieredProps.for_weight(tiers, TieredProps.HEAVY)
	var heavy := TieredProps.for_weight(tiers, TieredProps.HEAVY * 4)
	_ok(light == tiers and is_equal_approx(float(heavy["draws"][0]["until"]), float(tiers["draws"][0]["until"]) * 2.0) \
		and heavy["draws"][1] == tiers["draws"][1],
			"a prop of four times the faces is drawn whole only twice as large, and the light one as it was")


# Where the first drawing of way [param way] begins and ends for a copy, as its shader is told.
func _handed(holder: Node3D, way: String) -> Vector4:
	for m: MultiMeshInstance3D in holder.get_children():
		if not m.has_meta("casts") and String(m.get_meta("way")) == way:
			return (m.material_override as ShaderMaterial).get_shader_parameter("handed")
	return Vector4.ZERO


func _far_shape(built: Dictionary) -> void:
	var faces := TieredProps.faces_of(built, ["roof"])
	var far := TieredProps.shape_of(faces)
	var near := TieredProps.joined(faces)
	var n := far.surface_get_array_len(0)
	_ok(n < near.surface_get_array_len(0) / 2, "the far shape has few faces (%d points of %d)"
		% [n, near.surface_get_array_len(0)])
	var a := near.get_aabb()
	var b := far.get_aabb()
	_ok((a.size - b.size).abs().length() < a.size.length() * 0.15, "...and the prop's own outline (%s, %s)" % [a.size, b.size])
	var of := {}
	var arr: PackedFloat32Array = far.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
	for i in range(0, arr.size(), 4):
		of[[arr[i], arr[i + 1], arr[i + 2], arr[i + 3]].max()] = true
	_ok(of.size() > 1, "a part colored apart is told apart in it (%s)" % str(of.keys()))
