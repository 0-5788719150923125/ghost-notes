extends "res://tests/unit_ok_case.gd"

## Copies drawn over a world of tiles (src/world/tiered_props.gd, world_tiers.gd, data/tiers/): a unit of
## tests/world/world_units_check.gd (`-- --only=tiered_props_unit`)
##
## - every copy is in one square, and wherever a copy may be handed over both ways are there: a way begins no later than the first
##   of its copies is (control: a tier's number changed alone moves where one hands over).
## - each way's material begins where the one before it ends, so a copy is always in one of them; with no band they meet at a
##   line.
## - the far shape has fewer faces and the prop's own outline, round for a round thing, and a part colored apart is still told
##   apart in it.
## - a thing covered in small pieces, which go as its faces are thinned, is as large thinned as whole (control: one with a lone
##   pole on it is not swelled to the pole's height).
## - a tree drawn far off keeps its trunk, sprays of its own leaves and how wide it was, plain and in its far shape (control: its
##   faces without its sprays make neither).
## - a thing is handed over by how tall it is seen: twice as large, twice as far.
## - a round thing is cut finer the closer it is seen, a rough one heaved; a plain box is no different, and is not drawn again.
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
	_round()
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
	_eyes()
	_thinned()
	_tree()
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


func _tree() -> void:
	var safe := Props.sanitize({"things": [{"name": "fir", "parts": [
		{"name": "trunk", "shape": "tube", "path": [[0, 0, 0], [0, 7, 0]], "radius": 0.4, "material": "stone"},
		{"name": "boughs", "shape": "crown", "form": "cone", "size": [6, 11, 6], "at": [0, 2, 0], "sprays": 400, "spray": 0.7,
			"material": "leaf"}]}], "materials": {"stone": STUFF["stone"], "leaf": {"kind": "plant", "color": "#224422"}}}, [])
	var built := Props.build(safe["things"][0], safe["materials"], 3)
	var f := TieredProps.faces_of(built)
	var sprays: Array = f["sprays"]
	var tips := PackedVector3Array()
	for s: Array in sprays:
		tips.append(s[1])
	var wide := _extent(tips).x
	_ok(sprays.size() == 400, "a crown's sprays are told one by one (%d)" % sprays.size())
	var bare := f.duplicate()
	bare["sprays"] = []
	for way: String in ["plain", "shape"]:
		var m := TieredProps.plain_of(f, 3000) if way == "plain" else TieredProps.shape_of(f)
		var none := TieredProps.plain_of(bare, 3000) if way == "plain" else TieredProps.shape_of(bare)
		var here := _told(m)
		_ok(here["foot"] < 0.004 and here["sprays"] >= 12 and here["sprays"] <= 80,
			"%s: it stands on its trunk (%.3f), with %d sprays"
			% [way, here["foot"], here["sprays"]])
		_ok(here["wide"] > wide * 0.75 and here["wide"] < wide * 1.5, "%s: as wide as it was (%.3f for %.3f)"
			% [way, here["wide"], wide])
		_ok(float(_told(none)["wide"]) < wide * 0.75, "the control: %s without them is not (%.3f)" % [way, _told(none)["wide"]])
	(built["node"] as Node).free()


# Of far drawing [param m]: how low what is not leaves comes, how many sprays it has and how wide its leaves reach.
static func _told(m: ArrayMesh) -> Dictionary:
	var arrays := MadeOf.arrays(m, 0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var twigs: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM2] if arrays[Mesh.ARRAY_CUSTOM2] is PackedFloat32Array \
		else PackedFloat32Array()
	var foot := INF
	var sprays := 0
	var lo := INF
	var hi := -INF
	for i in v.size():
		if uv[i].y < 0.5:
			foot = minf(foot, v[i].y)
			continue
		sprays += int(uv[i].y > 1.5)
		var out := twigs[i * 4] * 0.5 if uv[i].y > 1.5 else 0.0
		lo = minf(lo, v[i].x + out)
		hi = maxf(hi, v[i].x + out)
	return {"foot": foot, "sprays": sprays / 6, "wide": hi - lo}


# A square far from the middle that a place's own passes go by is drawn as one near it is.
func _eyes() -> void:
	var by := {"passes": {"ways": [{"key": "in", "path": [[3000, 50, 0], [2000, 50, 0]]}]}}
	var told := WorldTiers.for_place("land", by)
	_ok(WorldTiers.nearest(told, Vector2(25.0, 1.5)) < 1.0, "a pass comes near what is far from the middle")
	_ok(WorldTiers.nearest(WorldTiers.of("land"), Vector2(25.0, 1.5)) > 15.0, "CONTROL: with none, nothing does")
	_ok(WorldTiers.nearest(told, Vector2(-25.0, 0.0)) > 15.0, "...nor what no pass goes by")
	_ok(WorldTiers.nearest(WorldTiers.for_place("land", {"passes": {"ways": [{"key": "f", "form": "x"}]}}), Vector2(50.0, 0.0))
		== 0.0,
		"a pass along something of the place's may be anywhere")


func _handed_over(built: Dictionary, copies: InstancedProps.Copies, tiers: Dictionary) -> void:
	var faces := TieredProps.faces_of(built, ["roof"])
	var drawn := TieredProps.drawn(built, faces, copies, tiers)
	var ways := _ways(drawn)
	var of := _of_copies(drawn)
	var gaps := 0
	for i: int in of:
		for n in range(1, (of[i] as Array).size()):
			gaps += 0 if float(of[i][n][1]) < float(of[i][n - 1][2]) else 1
	_ok(of.size() == copies.count() and gaps == 0,
		"each copy's next drawing is there before the one before it ends (%d copies, %d gaps)"
		% [of.size(), gaps])
	var nodes := {}
	for m: MultiMeshInstance3D in drawn.get_children():
		if not m.has_meta("casts"):
			nodes[String(m.get_meta("way"))] = int(nodes.get(String(m.get_meta("way")), 0)) + 1
	_ok(int(nodes["shape"]) < int(nodes["plain"]) or int(nodes["shape"]) <= TieredProps.squares(copies, tiers["chunks"]).size(),
		"the far shape is cut no finer than its few faces ask (%s)" % nodes)
	var order := ["close", "whole", "half", "plain", "shape"].filter(func(way: String) -> bool: return nodes.has(way))
	var meet := order.size() > 2
	for n in range(1, order.size()):
		var one := _handed(drawn, order[n - 1])
		var next := _handed(drawn, order[n])
		meet = meet and one.y > 0.0 and is_equal_approx(one.y, next.x) and is_equal_approx(one.z, next.z) and one.z > 0.0 \
			and is_equal_approx(one.w, next.w)
	_ok(meet, "a copy is handed from each way to the next at one distance (%s)" % ", ".join(order))
	var sooner := tiers.duplicate(true)
	for row: Dictionary in sooner["draws"]:
		row["until"] = float(row["until"]) * 1.5
	var other := TieredProps.drawn(built, faces, copies, sooner)
	var first := func(w: Dictionary) -> float:
		var most := 0.0
		for box: AABB in w:
			for row: Array in w[box]:
				most = maxf(most, float(row[2]) if String(row[0]) == "plain" else 0.0)
		return most
	_ok(float(first.call(_ways(other))) < float(first.call(ways)), "control: a tier's number alone hands over sooner")
	drawn.free()
	other.free()
	var light := TieredProps.for_weight(tiers, TieredProps.HEAVY)
	var heavy := TieredProps.for_weight(tiers, TieredProps.HEAVY * 4)
	_ok(TieredProps.crowd_of(40, TieredProps.HEAVY * 4) == 10 and TieredProps.crowd_of(40, 10000000) == TieredProps.CROWD_LEAST,
		"the heavier a thing, the fewer are drawn together")
	_ok(TieredProps.crowd_of(40, 300) == 200 and TieredProps.crowd_of(0, 90000) == 0,
		"CONTROL: a light one's many more, and none asked is none")
	_ok(light == tiers and is_equal_approx(float(heavy["draws"][2]["until"]), float(tiers["draws"][2]["until"]) * 2.0) \
		and heavy["draws"][0] == tiers["draws"][0] and heavy["draws"][1] == tiers["draws"][1],
			"a prop of four times the faces has the last of its worked drawings only twice as large, and the light one as it was")
	_ok(TieredProps.plain_most(20000) == 2000 and TieredProps.plain_most(20000, 1000) == 600
		and TieredProps.plain_most(20000, 100000) == TieredProps.PLAIN_MOST, "a thing strewn by the thousand keeps fewer plain")
	var most := TieredProps.for_weight(tiers, TieredProps.PLAIN_HEAVY * 10)
	var ends: Array = (most["draws"] as Array).map(func(row: Dictionary) -> float: return float(row["until"]))
	_ok(is_equal_approx(ends[3], float(tiers["draws"][3]["until"])
		* sqrt(float(TieredProps.PLAIN_HEAVY) / TieredProps.PLAIN_MOST)),
		"one whose plain drawing keeps the most goes to its far shape sooner, by as much (%.3f)" % ends[3])
	for n: int in [1, 2, 4, 10, 40, 400]:
		var each: Array = (TieredProps.for_weight(tiers, TieredProps.HEAVY * n)["draws"] as Array)
		_ok(range(1, each.size()).all(func(i: int) -> bool: return float(each[i]["until"]) < float(each[i - 1]["until"])),
			"%d times heavy: still each way after the one before it" % n)
	_upgraded()


# A thing seen closer is cut finer where it is round and rougher where it is rough, and only where that is any different.
func _upgraded() -> void:
	var weights := {}
	for named: String in ["ball", "rock", "crate"]:
		var part: Dictionary = {"ball": {"shape": "ball", "size": 6, "at": [0, 3, 0], "material": "stone"},
			"rock": {"shape": "box", "size": [6, 6, 6], "at": [0, 3, 0], "material": "rough"},
			"crate": {"shape": "box", "size": [6, 6, 6], "at": [0, 3, 0], "round": 0, "material": "stone"}}[named]
		var safe := Props.sanitize({"things": [{"name": named, "parts": [part]}], "materials": {"stone": STUFF["stone"],
			"rough": {"kind": "painted", "color": "#887766", "texture": {"kind": "chipped", "size": 1.5, "depth": 1.0}}}}, [])
		var built := Props.build(safe["things"][0], safe["materials"], 3)
		var longest := (built["size"] as AABB).get_longest_axis_size()
		var ways := TieredProps.near_ways(TieredProps.merged(InstancedProps.meshes_of(built)), longest)
		var told := TieredProps.told_apart(WorldTiers.of("land"), ways)
		weights[named] = {"close": TieredProps.weight_of(ways["close"]), "half": TieredProps.weight_of(ways["half"]),
			"draws": (told["draws"] as Array).map(func(row: Dictionary) -> String: return row["draw"])}
		(built["node"] as Node).free()
	_ok(int(weights["ball"]["close"]) > int(weights["ball"]["half"]) * 1.5,
		"a round thing is cut finer the closer it is seen (%s)" % weights["ball"])
	_ok(int(weights["rock"]["close"]) > int(weights["crate"]["close"]) * 3, "a rough one is heaved (%s)" % weights["rock"])
	_ok(not (weights["crate"]["draws"] as Array).has("close"), "CONTROL: a plain box is no finer up close (%s)"
		% weights["crate"])


# Each copy's drawings, by its number, the nearest first: `[drawing, begin, end]`s.
static func _of_copies(holder: Node3D) -> Dictionary:
	var out := {}
	for m: MultiMeshInstance3D in holder.get_children():
		if m.has_meta("casts"):
			continue
		for i: int in m.get_meta(InstancedProps.WHICH):
			var row := [int(m.get_meta(TieredProps.DRAWING)), m.visibility_range_begin,
				m.visibility_range_end if m.visibility_range_end > 0.0 else INF]
			var here: Array = out.get_or_add(i, [])
			if not here.has(row):
				here.append(row)
	for i: int in out:
		(out[i] as Array).sort()
	return out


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


# A cap on its stem is round from afar and lit from outside; a crate keeps its four sides (CONTROL).
func _round() -> void:
	for k: String in ["ball", "box"]:
		var safe := Props.sanitize({"things": [{"name": "thing", "parts": [
			{"shape": k, "size": [8, 5, 8], "at": [0, 4, 0], "material": "stone"}]}], "materials": STUFF}, [])
		var built := Props.build(safe["things"][0], safe["materials"], 3)
		var far := TieredProps.shape_of(TieredProps.faces_of(built, [])).surface_get_arrays(0)
		(built["node"] as Node).free()
		var ways := {}
		var out := true
		var at: PackedVector3Array = far[Mesh.ARRAY_VERTEX]
		var mid := Vector3.ZERO
		for p in at:
			mid += p / at.size()
		for i in at.size():
			var n: Vector3 = (far[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i]
			out = out and n.dot(at[i] - mid) > 0.0
			if absf(n.y) < 0.9:
				ways[roundi(atan2(n.x, n.z) / TAU * 16.0) % 16] = true
		_ok(out and (ways.size() >= 8 if k == "ball" else ways.size() == 4),
			"a %s faces %d ways from afar, each outward (%s)" % [k, ways.size(), out])


func _thinned() -> void:
	var scales: Array[Transform3D] = []
	for i in 900:
		var up := 1.0 - 2.0 * (i + 0.5) / 900.0
		var round_by := i * 2.39996
		var out := Vector3(cos(round_by) * sqrt(1.0 - up * up), up, sin(round_by) * sqrt(1.0 - up * up))
		scales.append(Transform3D(Basis.looking_at(out,
			Vector3(0.3, 0.9, 0.1).normalized()).scaled_local(Vector3(0.03, 0.03, 0.1)),
			out * 0.95))
	var covered := _held_size(scales)
	var bare := _held_size([Transform3D(Basis.from_scale(Vector3(0.02, 0.5, 0.02)), Vector3(0, 1.0, 0))])
	_ok((covered[0] - covered[1]).abs().length() < 0.1 and covered[2].x < 1500,
		"one covered in scales is as large with few faces as whole (%s, %s)" % [covered[0], covered[1]])
	_ok(absf(bare[1].x - 1.6) < 0.1, "CONTROL: one with a pole on it is no wider for it (%s, %s)" % [bare[0], bare[1]])


# A ball 1.6 across with boxes at [param boxes] on it: how large it is whole and thinned, and (x) how many faces that has.
func _held_size(boxes: Array[Transform3D]) -> Array[Vector3]:
	var ball := SphereMesh.new()
	ball.radius = 0.8
	ball.height = 1.6
	var st := SurfaceTool.new()
	st.append_from(ball, 0, Transform3D.IDENTITY)
	for at in boxes:
		st.append_from(BoxMesh.new(), 0, at)
	st.index()
	var made := st.commit()
	var verts := MeshFaces.held(made)
	var white := PackedColorArray()
	white.resize(verts.size())
	white.fill(Color.WHITE)
	var parts := PackedFloat32Array()
	parts.resize(verts.size())
	var normals := PackedVector3Array()
	for v in verts:
		normals.append(v.normalized())
	var thin := Thinned.of(TieredProps.joined({"verts": verts, "normals": normals, "colors": white, "parts": parts}),
		700)
	var left := MeshFaces.held(thin)
	return [_extent(verts), _extent(left), Vector3(left.size() / 3.0, 0, 0)]


func _extent(v: PackedVector3Array) -> Vector3:
	var b := AABB(v[0], Vector3.ZERO)
	for p in v:
		b = b.expand(p)
	return b.size
