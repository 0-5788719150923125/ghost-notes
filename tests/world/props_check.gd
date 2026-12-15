extends SceneTree

## The test of the shapes a thing is built from ([Props]): how a profile or a path is drawn, the loft, the coil and the warp, held
## to what they say they make. Built headless (meshes only).
##
##   godot --headless --path . --script tests/world/props_check.gd
##
## Where a point says control or two-sided, a control must fail it.
## - A flat base and a flat top stay flat in a smooth profile (control: the same points curved through with no corners kept sag
##   and dome).
## - A corner is where it is written: [r, h, 0] is a crisp corner in a smooth profile, the same point without its 0 is not.
## - A rounded elbow: a path point written with a rounding passes beside its corner, an arc away; unrounded it passes through.
## - A kink keeps its width: every point of a rod bent square lies a radius from its path (control: a ring square to the bend
##   pinches).
## - A loft is closed, solid or hollow: every edge has a face on both sides (control: the same mesh less one triangle).
## - A loft's sections are where they are said: round at its foot, the turned rectangle at its top (control: unturned).
## - A bend bends: a warped block's top comes round to where a bend that far puts it, and halfway up it lies on the curve
##   (control: built coarse and warped, it has nothing halfway up to bend).
## - Normals follow a warp: a ball scaled into an ellipsoid shades as the ellipsoid.
## - A wobble opens no seam, and the same seed wobbles the same (control: pushed out along its normals, it splits at its corners).
## - Whatever is written is buildable: junk sections, warps and roundings come out in range, and a word written as a list or a map
##   raises nothing (an outline written as its points is those points).
## - A scatter never leaves what it lies in: crowded in a dish it lays fewer, every copy whole inside the wall, none touching
##   (control: on the open cloth the same scatter lays every copy, spreading wider).
## - A clear liquid is seen through, as glass is (control: a murky one is not), and still known as a liquid by its `kind`
##   (control: clear crystal carries none).
## - A glass's color is how deep it is: a dark one is deep and drawn by glass that writes depth, so its near wall hides its far
##   wall (control: clear glass is not, and keeps the shader a flame inside a jar is seen through).
## - What is seen through solid (a lamp's spirit) draws before hollow glass whatever the angle (control: hollow glass keeps the
##   usual order), and a liquid bends what is behind it gently (control: a crystal ball bends it fully).
## - A table's agents are told a face as words on a thing - a book's title, a label - and never of a scene's pictures (control: an
##   agent building a prop a scene works is told the scene's face).
## - A spout pulls a vessel's rim out at one side into a pouring lip, its wall with it in one piece: the rim reaches past its
##   round there and nowhere else (control: with no spout the rim is as round that way as the other).
## - A thing's heaps settle together: a second heap in the same dish rests on the first, never through it (control: settled apart,
##   they pass through each other), and together they lay no more than Props.HEAP_MOST.
## - A strand rests on itself: where a coil or a tangle crosses itself the crossing rides over, never through, and it never lies
##   below the cloth or jumps up a step (two-sided: the same tangle laid flat passes through itself).
## - A strand draped over the table's edge hangs down past it as far as it ran past, to the floor at most, and never into the
##   table (two-sided: with no ground it lies flat).
## - Bones and skulls rest on the cloth, are the length asked, and a draped thing keeps only its strand.
## - A strand hung from point to point sags across a span and runs straight down a side (control: taut, the span is straight); its
##   bulbs glow in the materials they take in turn and each throws its own light, with its shadows, in its color, listed as a
##   thing that lights (control: `light` false throws none, and is not listed).
## - A sculpt is one closed surface; a carve goes right through; a mirrored stroke is on both sides; its hollows are shut in; a
##   stroke finer than the sculpt is cut is found before it is built; the skulls are sculpts (a bird's orbits are open right
##   through).
## - A faceted stone has no holes: every triangle of a faceted ball shows its front outward (two-sided: wound the other way,
##   found).
## - A heap of coins never shares space: fourteen coins on seven seeds lie flat and no two discs overlap (two-sided: two coins on
##   the same spot are found).
## - A scroll is closed and faces out; it is its size along its longest side (control: a standing volute is narrower than that
##   across); a c and an s lie along x and a volute stands; it is as deep as told, no deeper, thinning into its curls; a bud is a
##   ball at each eye.
## - A mirror copies a part across the middle of what it is in, its faces still out (two-sided: the same mirror with its triangles
##   wound as they were faces in); nothing that moves is mirrored (control: the same part fixed keeps its mirror).
## - A table's thing merges its plain parts, one mesh a material, the same triangles (control: unmerged, a mesh a part); a lit
##   thing, a working part and an ornamented one keep their own meshes.
## - A thing is held to its triangles: the parts past them are left out and counted (control: under them, none is); and to its
##   parts, now 48 (control: 60 written, 48 kept).
## - A cotton swab's tip is a tuft: short and rounded, wider in the middle than at its root, and barely bends - a fifth as far
##   aside as a round brush's of the same length (control: the round brush bends the whole way).
## - The set dresser is told all of it.

var _fails: Array = []
const PAL := ["#8a6a3a", "#c9b38a", "#3a3030"]


func _initialize() -> void:
	_flat_ends()
	_corners()
	_elbow()
	_kink()
	_loft_closed()
	_loft_sections()
	_bend()
	_warp_normals()
	_wobble()
	_junk()
	_strands()
	_lights_on_a_string()
	_draped()
	_bones()
	_sculpts()
	_coins()
	_scatter()
	_heaps_together()
	_spout()
	_deep_glass()
	_facets()
	_bud()
	_scrolls()
	_mirror()
	_merged()
	_budgets()
	_told()
	_toothed()
	if _fails.is_empty():
		print("props_check: ALL OK")
		quit(0)
		return
	print("props_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("  FAIL: " + String(f))
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


## One part, made safe as a thing's only part.
func _part(p: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [{"name": "t", "parts": [p]}]}, PAL)
	var things: Array = safe["things"]
	return (things[0] as Dictionary)["parts"][0] if not things.is_empty() else {}


func _geo(p: Dictionary, seed := 1) -> Props.Tris:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var geos := Props._geometry(PropPart.of(_part(p)), rng)
	return (geos[0] as Dictionary)["geo"]


## A cotton swab's tip: a bud tuft built short and rounded, and bending a little where a round brush's bends the whole way.
func _bud() -> void:
	var g := _geo({"shape": "tuft", "kind": "bud", "length": 0.9, "width": 0.5, "material": "cotton"})
	var top := 0.0
	var root_w := 0.0
	var mid_w := 0.0
	for q in g.v:
		top = maxf(top, q.y)
	for q in g.v:
		var r := Vector2(q.x, q.z).length()
		if q.y < top * 0.1:
			root_w = maxf(root_w, r)
		elif absf(q.y - top * 0.45) < top * 0.1:
			mid_w = maxf(mid_w, r)
	_ok(g.v.size() > 0 and absf(top - 0.009) < 0.002, "a bud tuft is built its length long: %.4f m" % top)
	_ok(mid_w > root_w * 1.05, "a bud tuft is rounded, wider in its middle than at its root: %.4f against %.4f" % [mid_w, root_w])
	var bend := func(kind: String) -> float:
		var got: Array = Bristles.target(Vector3(0.05, 0.0, 0.0), 1.0, 0.009, Vector3.UP, Vector3(0.0, 0.0, 0.2),
			Bristles.bends_of(kind))
		return (got[0] as Vector3).length() + float(got[1]) * 0.009
	_ok(bend.call("bud") < bend.call("round") * 0.2 + 1e-9, "a bud barely bends: %.5f, a round brush %.5f"
		% [bend.call("bud"), bend.call("round")])
	_ok(bend.call("round") > 0.001, "control: a round brush of its length bends the whole way: %.5f" % bend.call("round"))


## How many edges of [param g] have a face on one side only (an odd count of faces): 0 is closed.
func _open_edges(g: Props.Tris, skip := -1) -> int:
	var count := {}
	var key := func(v: Vector3) -> String:
		return "%d,%d,%d" % [roundi(v.x * 1e6), roundi(v.y * 1e6), roundi(v.z * 1e6)]
	for t in range(0, g.v.size(), 3):
		if t / 3 == skip:
			continue
		for e in 3:
			var a: String = key.call(g.v[t + e])
			var b: String = key.call(g.v[t + (e + 1) % 3])
			if a == b:
				continue
			var k := a + "|" + b if a < b else b + "|" + a
			count[k] = int(count.get(k, 0)) + 1
	var odd := 0
	for k: Variant in count:
		odd += int(count[k]) % 2
	return odd


func _flat_ends() -> void:
	# a set dresser's purple clay teapot, its body as written
	var prof := [[0.0, 0.0], [4.0, 0.0], [5.6, 2.0], [6.0, 4.0], [5.2, 6.4], [3.0, 7.3], [0.0, 7.3]]
	var g := _geo({"shape": "lathe", "smooth": true, "profile": prof})
	var lo := INF
	var hi := -INF
	for v in g.v:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	_ok(lo > -0.00001 and hi < 0.073 + 0.00001, "a smooth teapot's flat base or top is not flat: from %.5f to %.5f m (0 to 0.073)"
		% [lo, hi])
	# the control: curved through with no corners kept, it sags and domes
	var pts: Array = []
	for q: Variant in prof:
		pts.append(Vector2(q[0], q[1]) * 0.01)
	var c: Array = Props._curve(pts, PackedFloat32Array(), true, 6)["pts"]
	var clo := INF
	var chi := -INF
	for q: Variant in c:
		clo = minf(clo, (q as Vector2).y)
		chi = maxf(chi, (q as Vector2).y)
	_ok(clo < -0.0003 and chi > 0.0733, "the control did not sag or dome (%.5f to %.5f): the flat-end check proves nothing"
		% [clo, chi])


func _corners() -> void:
	var pts: Array = [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.04, 0.03), Vector2(0.02, 0.05), Vector2(0, 0.06)]
	var with := Props._curve(pts, PackedFloat32Array([-1, -1, 0, -1, -1]), true, 6)
	var without := Props._curve(pts, PackedFloat32Array([-1, -1, -1, -1, -1]), true, 6)
	var at := func(c: Dictionary) -> int:
		var ps: Array = c["pts"]
		for i in ps.size():
			if (ps[i] as Vector2).distance_to(Vector2(0.04, 0.03)) < 1e-7:
				return int((c["corner"] as PackedByteArray)[i])
		return -1
	_ok(at.call(with) == 1, "a point written [r, h, 0] is not a corner of the smooth curve")
	_ok(at.call(without) == 0, "the same point written without its 0 is a corner (or missing): the corner check proves nothing")
	# and read from what an agent writes
	var p := _part({"shape": "lathe", "smooth": true, "profile": [[0, 0], [3, 0], [4, 3, 0], [2, 5, 1.5], [0, 6]]})
	_ok(Array(p["rounds"]) == [-1.0, -1.0, 0.0, 1.5, -1.0], "a profile's roundings were not read as written: %s"
		% str(p["rounds"]))


func _elbow() -> void:
	var near := func(p: Dictionary) -> float:
		var c := Props._curve([Vector3(0, 0, 0), Vector3(0.05, 0, 0), Vector3(0.05, 0.05, 0)], Props._rounds_m(PropPart.of(p), 3),
			false)
		var d := INF
		for q: Variant in c["pts"]:
			d = minf(d, (q as Vector3).distance_to(Vector3(0.05, 0, 0)))
		return d
	var rounded: float = near.call(_part({"shape": "tube", "path": [[0, 0, 0], [5, 0, 0, 2], [5, 5, 0]], "smooth": false}))
	var square: float = near.call(_part({"shape": "tube", "path": [[0, 0, 0], [5, 0, 0], [5, 5, 0]], "smooth": false}))
	# a quarter turn rounded 2 cm passes about 0.7-0.8 cm inside its corner
	_ok(rounded > 0.005 and rounded < 0.01, "a 2 cm elbow passes %.4f m from its corner (about 0.007)" % rounded)
	_ok(square < 1e-6, "an unrounded corner is not passed through (%.4f m): the elbow check proves nothing" % square)


## The distance from [param q] to the nearest of the path's segments, each carried 2 cm on past its
## ends: a mitered joint's outer corner lies on both rods' surfaces, past where either segment ends.
func _to_path(q: Vector3, path: Array) -> float:
	var d := INF
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var along := (b - a).normalized() * 0.02
		d = minf(d, q.distance_to(Geometry3D.get_closest_point_to_segment(q, a - along, b + along)))
	return d


func _kink() -> void:
	var path := [Vector3(0, 0.01, 0), Vector3(0.06, 0.01, 0), Vector3(0.06, 0.07, 0)]
	var g := _geo({"shape": "tube", "radius": 1, "smooth": false, "path": [[0, 1, 0], [6, 1, 0], [6, 7, 0]]})
	var worst := 0.0
	for v in g.v:
		# the rod's ends are closed by caps across it: only its wall is a radius out
		if v.x < 0.0005 or v.y > 0.0695:
			continue
		worst = maxf(worst, absf(_to_path(v, path) - 0.01))
	_ok(worst < 0.0003, "a rod bent square is pinched or swollen at its bend: a point lies %.4f m off its radius" % worst)
	# the control: a ring square to the bend's middle, not stretched - its inside pinches to 0.71 of its radius
	var inside := Vector3(0.06, 0.01, 0) + Vector3(-1, 1, 0).normalized() * 0.01
	_ok(absf(_to_path(inside, path) - 0.01) > 0.002,
		"an unstretched ring at the bend lies a radius from the path: the kink check proves nothing")


func _loft_closed() -> void:
	var solid := _geo({"shape": "loft", "path": [[0, 0, 0], [2, 5, 0], [6, 8, 1]], "sections": [
		{"at": 0, "size": 3}, {"at": 0.5, "outline": "star", "sides": 5, "size": [3, 2], "turn": 40},
			{"at": 1, "outline": "rect", "size": [1, 2]}]})
	var hollow := _geo({"shape": "loft", "wall": 0.3, "path": [[0, 0, 0], [3, 3, 0], [5, 7, 0]],
		"sections": [{"size": 3}, {"size": 1.4}]})
	_ok(not solid.v.is_empty() and _open_edges(solid) == 0, "a solid loft is not closed: %d open edges" % _open_edges(solid))
	_ok(not hollow.v.is_empty() and _open_edges(hollow) == 0, "a hollow loft is not closed: %d open edges" % _open_edges(hollow))
	_ok(_open_edges(solid, 7) > 0, "the same loft less one triangle reads as closed: the closed check proves nothing")
	var coil := _geo({"shape": "coil", "turns": 3, "radius": 1, "radius2": 4, "thickness": 0.3})
	_ok(_open_edges(coil) == 0, "a coil is not closed: %d open edges" % _open_edges(coil))
	var lo := INF
	for v in coil.v:
		lo = minf(lo, v.y)
	_ok(absf(lo) < 0.0001, "a flat coil does not lie on the cloth (its lowest point at %.5f)" % lo)


func _loft_sections() -> void:
	var make := func(turn: float) -> Props.Tris:
		return _geo({"shape": "loft", "height": 10,
			"sections": [{"at": 0, "size": 4}, {"at": 1, "outline": "rect", "size": [2, 1], "turn": turn}]})
	var g: Props.Tris = make.call(90.0)
	var foot := 0.0
	var top := Vector2.ZERO
	for v in g.v:
		if v.y < 0.00001:
			foot = maxf(foot, absf(Vector2(v.x, v.z).length() - 0.02) if Vector2(v.x, v.z).length() > 0.001 else 0.0)
		if v.y > 0.1 - 0.00001:
			top = top.max(Vector2(absf(v.x), absf(v.z)))
	_ok(foot < 0.0003, "a loft's round foot is not round: a point %.5f m off its radius" % foot)
	_ok(absf(top.x - 0.005) < 0.0003 and absf(top.y - 0.01) < 0.0003, "a loft's top is not its rectangle turned 90: reaches %s m"
		% str(top))
	var g0: Props.Tris = make.call(0.0)
	var top0 := Vector2.ZERO
	for v in g0.v:
		if v.y > 0.1 - 0.00001:
			top0 = top0.max(Vector2(absf(v.x), absf(v.z)))
	_ok(absf(top0.x - 0.005) > 0.002, "the unturned top reads as turned: the section check proves nothing")


## The middle, across, of what a part's geometry has at height [param y] (within [param tol]).
func _slice_mid(g: Props.Tris, y: float, tol: float) -> Variant:
	var sum := Vector3.ZERO
	var n := 0
	for v in g.v:
		if absf(v.y - y) < tol:
			sum += v
			n += 1
	return sum / float(n) if n > 0 else null


func _bend() -> void:
	var g := _geo({"shape": "box", "size": [2, 20, 2], "round": 0.2, "warp": {"bend": 90}})
	var R := 0.2 / (PI * 0.5)
	_ok(g.top.distance_to(Vector3(R, R, 0)) < 0.003, "a block bent 90 does not come round to its side: its top at %s (about %s)"
		% [str(g.top), str(Vector3(R, R, 0))])
	# halfway round the curve the middle is at 30 degrees: x = R (1 - cos 30)
	var want := R * (1.0 - cos(PI / 6.0))
	var mid: Variant = _slice_mid(g, R * 0.5, 0.002)
	_ok(mid != null and absf((mid as Vector3).x - want) < 0.004, "a bent block is not on its curve halfway up: %s (x about %.4f)"
		% [str(mid), want])
	var front := _geo({"shape": "box", "size": [2, 20, 2], "warp": {"bend": 90, "bend_to": 90}})
	_ok(front.top.distance_to(Vector3(0, R, R)) < 0.003, "a block bent toward its front went to %s" % str(front.top))
	# the control: built coarse and then warped, it has nothing halfway up to bend
	var coarse := _part({"shape": "box", "size": [2, 20, 2], "round": 0.2})
	var rng := RandomNumberGenerator.new()
	var geos := Props._geometry(PropPart.of(coarse), rng)
	Props._warp(geos, {"bend": 90.0}, 1)
	var cmid: Variant = _slice_mid((geos[0] as Dictionary)["geo"], R * 0.5, 0.002)
	_ok(cmid == null or absf((cmid as Vector3).x - want) > 0.004,
		"a coarse block bends as well as a fine one: the bend check proves nothing")


func _warp_normals() -> void:
	var g := _geo({"shape": "ball", "size": [4, 4, 4], "warp": {"scale": [2, 1, 1]}})
	var plain := _geo({"shape": "ball", "size": [4, 4, 4]})
	var axes := Vector3(0.04, 0.02, 0.02)
	var worst := 0.0
	var worst_plain := 0.0
	for i in g.v.size():
		var q := g.v[i] - Vector3(0, 0.02, 0)
		var want := Vector3(q.x / (axes.x * axes.x), q.y / (axes.y * axes.y), q.z / (axes.z * axes.z)).normalized()
		worst = maxf(worst, rad_to_deg(g.n[i].angle_to(want)))
		worst_plain = maxf(worst_plain, rad_to_deg(plain.n[i].angle_to(want)))
	_ok(worst < 6.0, "a ball stretched to an ellipsoid shades %.1f degrees off the ellipsoid" % worst)
	_ok(worst_plain > 15.0, "the unwarped normals agree with the ellipsoid (%.1f degrees): the normal check proves nothing"
		% worst_plain)


func _wobble() -> void:
	var pot := {"shape": "lathe", "profile": [[0, 0], [3, 0], [4, 5], [3.5, 9], [3.2, 9], [3.6, 5], [2.6, 0.5], [0, 0.5]],
		"warp": {"wobble": 0.6}}
	var a := _geo(pot, 5)
	var b := _geo(pot, 5)
	_ok(a.v == b.v, "the same seed wobbled a pot two ways")
	var flat := _geo({"shape": "lathe", "profile": pot["profile"]}, 5)
	_ok(_unround(a) > 0.001 and _unround(flat) < 0.0001,
		"a wobble of 0.6 left the pot as round as a turned one (%.4f m against %.4f)"
		% [_unround(a), _unround(flat)])
	_ok(_open_edges(flat) == 0, "the pot is not closed before it is wobbled: %d open edges" % _open_edges(flat))
	_ok(_open_edges(a) == 0, "a wobble opened %d edges of the pot" % _open_edges(a))
	# the control: pushed out along its normals, its crisp rim and foot split
	var split := Props.Tris.new()
	for i in flat.v.size():
		split.v.append(flat.v[i] + flat.n[i] * 0.001)
	_ok(_open_edges(split) > 0, "pushing a pot out along its normals keeps it closed: the seam check proves nothing")


## How far from a turned thing [param g] is: the most its outer wall's distance from the axis varies
## at one height (2 mm bands).
func _unround(g: Props.Tris) -> float:
	var bands := {}
	for v in g.v:
		var r := Vector2(v.x, v.z).length()
		if r < 0.037:
			continue
		var k := roundi(v.y / 0.002)
		var span: Vector2 = bands.get(k, Vector2(INF, -INF))
		bands[k] = Vector2(minf(span.x, r), maxf(span.y, r))
	var most := 0.0
	for k: Variant in bands:
		most = maxf(most, (bands[k] as Vector2).y - (bands[k] as Vector2).x)
	return most


func _junk() -> void:
	var p := _part({"shape": "loft", "path": [[0, 0]],
		"sections": ["wide", 3, {"outline": "spiral", "size": [-4, 900], "at": 7, "turn": "x"}, {}],
		"warp": {"bend": 9000, "scale": [0, 99, "x"], "wobble": -1, "frobnicate": 3, "lean": [1, "z"]}})
	_ok(not p.is_empty(), "a loft of junk was dropped")
	var secs: Array = p["sections"]
	_ok(secs.size() == 3, "a loft kept %d sections of 4 written (one was not a section)" % secs.size())
	var ok_secs := true
	var last := -1.0
	for sd: Variant in secs:
		var d: Dictionary = sd
		ok_secs = ok_secs and Props.EXTRUDE_OUTLINES.has(String(d["outline"])) and float(d["at"]) >= last and float(d["at"]) \
			<= 1.0 \
			and (d["size"] as Vector2).x >= 0.0 and (d["size"] as Vector2).y <= Props.MAX_SIZE
		last = float(d["at"])
	_ok(ok_secs, "a loft's junk sections were kept as written: %s" % str(secs))
	var w: Dictionary = p["warp"]
	_ok(float(w.get("bend", 0)) == 270.0 and not w.has("wobble") and not w.has("frobnicate") and not w.has("lean")
		and (w["scale"] as Vector3) == Vector3(0.1, 4.0, 1.0), "a junk warp was kept as written: %s" % str(w))
	var g := _geo({"shape": "loft", "path": [[0, 0]], "sections": ["wide", {"size": 0}], "warp": {"wobble": 2, "twist": 90}})
	var bad := 0
	for i in g.v.size():
		bad += 0 if g.v[i].is_finite() and g.n[i].is_finite() and absf(g.n[i].length() - 1.0) < 0.01 else 1
	_ok(not g.v.is_empty() and bad == 0, "a junk loft built %d bad points or normals" % bad)
	# ...a word written as a list or a map is no word, and raises nothing: an outline written as its points is those points
	var lists := _part({"shape": "loft", "path": [[0, 0], [0, 4]], "outline": {"a": 1}, "material": ["x"],
		"sections": [{"outline": [[0, 0], [2, 0], [2, 2], [0, 2]]}, {"outline": {"kind": "star"}, "size": 2}]})
	_ok(not lists.is_empty() and ((lists["sections"] as Array)[0]["points"] as Array).size() == 4
		and Props.EXTRUDE_OUTLINES.has(String((lists["sections"] as Array)[1]["outline"])),
			"words written as lists or maps were not made safe: %s" % str(lists.get("sections")))
	var cut := _part({"shape": "extrude", "outline": [[0, 0], [3, 0], [3, 3]], "height": 1})
	_ok((cut["points"] as Array).size() == 3, "an extrude's outline written as its points was not taken as them: %s"
		% str(cut.get("points")))
	_ok(Props.word(["a"], "x") == "x" and Props.word({"a": 1}) == "" and Props.word("y", "x") == "y",
		"control: a word is a string, anything else its fallback")


## The closest two points of [param line] come that lie further than [param apart] from each other along it.
func _closest_apart(line: PackedVector3Array, apart: float) -> float:
	var along := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		along.append(along[i - 1] + line[i].distance_to(line[i - 1]))
	var best := INF
	for i in line.size():
		for j in range(i + 1, line.size()):
			if along[j] - along[i] > apart:
				best = minf(best, line[i].distance_to(line[j]))
	return best


func _strands() -> void:
	for lay: Variant in ["coil", "heap", "flemish"]:
		for kind: Variant in ["rope", "cord", "wire"]:
			var p := _part({"shape": "strand", "kind": kind, "lay": lay, "length": 160, "thickness": 1.0, "loose": 0.6})
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			var line := Props.strand_line(PropPart.of(p), rng)
			var t := float(p["thickness"]) * 0.01
			var low := INF
			var step := 0.0
			for i in line.size():
				low = minf(low, line[i].y)
				if i > 0:
					step = maxf(step, absf(line[i].y - line[i - 1].y))
			_ok(_closest_apart(line, t * 2.0) >= t * 0.9, "a %s %s passes through itself (%.2f of its width)"
				% [lay, kind, _closest_apart(line, t * 2.0) / t])
			_ok(low >= t * 0.5 - 1e-5, "a %s %s lies below the cloth" % [lay, kind])
			_ok(step <= t * 0.5, "a %s %s jumps up a step of %.1f mm" % [lay, kind, step * 1000.0])
	# two-sided: the same tangle on the cloth throughout passes through itself
	var p := _part({"shape": "strand", "kind": "cord", "lay": "heap", "length": 160, "thickness": 1.0, "loose": 0.6})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var flat := Props._strand_flat(PropPart.of(p), rng)
	var flat3 := PackedVector3Array()
	for q in flat:
		flat3.append(Vector3(q.x, 0.005, q.y))
	_ok(_closest_apart(flat3, 0.02) < 0.009, "control: a tangle laid flat does not cross itself, so the measure sees nothing")
	# every kind builds, and what it builds stands on the cloth
	for kind: Variant in Props.STRANDS:
		var b := Props.build(Props.sanitize({"things": [{"name": "s",
			"parts": [{"shape": "strand", "kind": kind, "lay": "coil", "length": 80}]}]}, PAL)["things"][0], {}, 3)
		_ok(not (b["meshes"] as Array).is_empty() and absf((b["size"] as AABB).position.y) < 1e-4,
			"a %s strand did not build on the cloth" % kind)
		(b["node"] as Node).free()


func _lights_on_a_string() -> void:
	# across the top of a window a meter wide and down both its sides
	var path := [[-50, 20, 0], [-50, 120, 0], [50, 120, 0], [50, 20, 0]]
	var hung := _part({"shape": "strand", "kind": "wire", "lay": "hang", "path": path, "sag": 4})
	var taut := _part({"shape": "strand", "kind": "wire", "lay": "hang", "path": path, "sag": 0})
	var mid_y := func(line: PackedVector3Array) -> float:
		var best := INF
		var y := 0.0
		for q in line:
			if absf(q.x) < best and q.y > 0.6:
				best = absf(q.x)
				y = q.y
		return y
	var line := Props.strand_line(PropPart.of(hung), RandomNumberGenerator.new())
	var side := 0.0
	for q in line:
		if q.y < 1.15:
			side = maxf(side, absf(absf(q.x) - 0.5))
	_ok(absf(float(mid_y.call(line)) - 1.16) < 0.004 and side < 1e-4
		and absf(float(mid_y.call(Props.strand_line(PropPart.of(taut), RandomNumberGenerator.new()))) - 1.2) < 0.001,
		"a hung strand sags 4 cm across a meter's span (%.3f m at its middle) and runs straight down the sides (%.4f m off); taut, straight"
			% [float(mid_y.call(line)), side])
	var spec := {"materials": {"red bulb": {"kind": "glass", "color": "#e02020"},
		"green bulb": {"kind": "glass", "color": "#20c040"},
		"frame": {"kind": "wood"}},
		"things": [{"name": "window lights",
			"parts": [{"shape": "box", "size": [110, 4, 4], "at": [0, 122, -3], "material": "frame"},
			{"shape": "strand", "kind": "wire", "lay": "hang", "path": path, "sag": 4, "material": "frame",
				"bulbs": {"every": 10, "shape": "drop", "material": ["red bulb", "green bulb"], "light": {"strength": 0.5}}}]}]}
	var b := Props.build(Props.sanitize(spec, PAL)["things"][0], Props.sanitize(spec, PAL)["materials"], 3)
	var colors := {}
	var shaded := 0
	for l: Variant in b["lights"]:
		colors[((l as Dictionary)["node"] as Light3D).light_color.to_html(false)] = true
		shaded += int(((l as Dictionary)["node"] as Light3D).shadow_enabled)
	# (one bulb every 10 cm along the strand, hung as `hung` is: its length over that)
	var length := 0.0
	for i in range(1, line.size()):
		length += line[i].distance_to(line[i - 1])
	var bulbs := int(floor((length - 0.05) / 0.1)) + 1
	var glowing := 0
	for mi: Variant in b["meshes"]:
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat != null and float(mat.get_shader_parameter("glow") if mat.get_shader_parameter("glow") != null else 0.0) > 0.5:
			glowing += 1
	(b["node"] as Node).free()
	var dark := spec.duplicate(true)
	(((dark["things"][0] as Dictionary)["parts"] as Array)[1] as Dictionary)["bulbs"]["light"] = false
	var db := Props.build(Props.sanitize(dark, PAL)["things"][0], Props.sanitize(dark, PAL)["materials"], 3)
	_ok(absi((b["lights"] as Array).size() - bulbs) <= 1 and shaded == (b["lights"] as Array).size() and colors.size() == 2
		and glowing == 2
		and (db["lights"] as Array).is_empty()
		and Props.has_light((spec["things"][0] as Dictionary)["parts"])
			and not Props.has_light((dark["things"][0] as Dictionary)["parts"]),
		"a string of lights glows in its two bulbs' materials (%d glowing) and every bulb of %d throws its own light (%d, %d with shadows) in %d colors; with light false, none"
			% [glowing, bulbs, (b["lights"] as Array).size(), shaded, colors.size()])
	(db["node"] as Node).free()


func _draped() -> void:
	# a round top 1 m across: the path runs 30 cm past its right edge
	var o := BuiltTop.top_outline({"shape": "round", "size": [100.0, 100.0]})
	var ground := {"sdf": func(q: Vector2) -> float: return BuiltTop.sdf(o, q), "normal": func(q: Vector2) -> Vector2: return BuiltTop.normal(o, q),
		"origin": BuiltTop.ORIGIN, "drop": BuiltTop.DROP_MOST}
	var c: Vector2 = o["center"]
	var from := (c - BuiltTop.ORIGIN) * 100.0
	var p := _part({"shape": "strand", "kind": "rope", "lay": "drape", "path": [[from.x - 20.0, from.y], [from.x + 80.0, from.y]],
		"thickness": 1.0, "loose": 0.0})
	p["ground"] = ground
	var line := Props.strand_line(PropPart.of(p), RandomNumberGenerator.new())
	var lowest := INF
	var inside_low := INF
	for q in line:
		lowest = minf(lowest, q.y)
		if BuiltTop.sdf(o, Vector2(q.x, q.z)) < -0.001:
			inside_low = minf(inside_low, q.y)
	_ok(lowest < -0.2 and lowest > -0.32,
		"a strand run 30 cm past the edge hangs %.0f cm down, not about 30 - the bend round the edge taken" % (-lowest * 100.0))
	_ok(inside_low > 0.0, "a draped strand goes into the table (%.1f mm under its top)" % (-inside_low * 1000.0))
	var long := _part({"shape": "strand", "kind": "rope", "lay": "drape", "path": [[from.x, from.y], [from.x + 200.0, from.y]],
		"thickness": 1.0, "loose": 0.0})
	long["ground"] = ground
	var floor_low := INF
	for q in Props.strand_line(PropPart.of(long), RandomNumberGenerator.new()):
		floor_low = minf(floor_low, q.y)
	_ok(floor_low >= -BuiltTop.DROP_MOST, "a long draped strand hangs through the floor")
	# control: with no ground it lies on the cloth
	p.erase("ground")
	var flat_low := INF
	for q in Props.strand_line(PropPart.of(p), RandomNumberGenerator.new()):
		flat_low = minf(flat_low, q.y)
	_ok(flat_low > 0.0, "control: a drape with no table under it does not lie flat")
	var thing: Dictionary = Props.sanitize({"things": [{"name": "d",
		"parts": [{"shape": "box"}, {"shape": "strand", "lay": "drape", "path": [[0, 0], [10, 0]]}]}]}, PAL)["things"][0]
	_ok(Props.draped(thing) and (thing["parts"] as Array).size() == 1, "a draped thing kept parts beside its strand")


func _bones() -> void:
	for kind: Variant in Props.BONES:
		var g := _geo({"shape": "bone", "kind": kind, "length": 20})
		var box := AABB(g.v[0], Vector3.ZERO)
		for q in g.v:
			box = box.expand(q)
		_ok(absf(box.position.y) < 1e-4, "a %s bone does not rest on the cloth" % kind)
		_ok(maxf(box.size.x, box.size.z) > 0.15 and maxf(box.size.x, box.size.z) < 0.3, "a %s bone of 20 cm is %.0f cm long"
			% [kind, maxf(box.size.x, box.size.z) * 100.0])
	for kind: Variant in Props.SKULLS:
		var rng := RandomNumberGenerator.new()
		var geos := Props._geometry(PropPart.of(_part({"shape": "skull", "kind": kind, "length": 18})), rng)
		var g: Props.Tris = (geos[0] as Dictionary)["geo"]
		var box := AABB(g.v[0], Vector3.ZERO)
		for q in g.v:
			box = box.expand(q)
		_ok(absf(box.position.y) < 1e-4, "a %s skull does not rest on the cloth" % kind)
		_ok(box.size.z > 0.12 and box.size.z < 0.26, "a %s skull of 18 cm is %.0f cm front to back" % [kind, box.size.z * 100.0])
		_ok(_open_edges(g) == 0 or kind == "horned", "a %s skull is not closed: %d open edges" % [kind, _open_edges(g)])
	# a bird's orbits, open through the thin wall between them; its braincase is not
	var f := Props._field_of(Props._strokes(Props.SKULL_FORMS["bird"]), true)
	var near := Props._near(f, AABB(Vector3(-4, -1, -5), Vector3(8, 6, 13)))
	var orbit := PackedVector3Array()
	var brain := PackedVector3Array()
	for i in 61:
		var x := -3.0 + 0.1 * float(i)
		orbit.append(Vector3(x, 1.9, 0.3))
		brain.append(Vector3(x, 2.0, -1.9))
	var through := true
	for d in Props._sample(f, near, orbit):
		through = through and d > 0.0
	var solid := false
	for d in Props._sample(f, near, brain):
		solid = solid or d < 0.0
	_ok(through, "a bird skull's orbits are not open through it")
	_ok(solid, "control: a line through a bird's braincase meets no bone")


func _sculpts() -> void:
	var ball := {"points": [[0, 3, 0]], "size": [6, 6, 6]}
	var bore := {"points": [[0, 3, -5, 1.0], [0, 3, 5, 1.0]], "carve": true}
	var carved := _geo({"shape": "sculpt", "strokes": [ball, bore]})
	var whole := _geo({"shape": "sculpt", "strokes": [ball]})
	_ok(not carved.v.is_empty() and _open_edges(carved) == 0, "a carved sculpt is not closed: %d open edges"
		% _open_edges(carved))
	_ok(not whole.v.is_empty() and _open_edges(whole) == 0, "a sculpted ball is not closed: %d open edges" % _open_edges(whole))
	_ok(_hits(carved, Vector3(0.0013, 0.0307, -0.1), Vector3(0, 0, 1)) == 0,
		"a carve does not go through: a line down the bore meets %d faces"
		% _hits(carved, Vector3(0.0013, 0.0307, -0.1), Vector3(0, 0, 1)))
	_ok(_hits(whole, Vector3(0.0013, 0.0307, -0.1), Vector3(0, 0, 1)) > 0,
		"control: the uncarved ball is open through its middle")
	# mirrored
	var arm := {"points": [[0, 2, 0, 1.0], [4, 2, 0, 0.6]]}
	var both := _geo({"shape": "sculpt", "mirror": true, "strokes": [arm]})
	var one := _geo({"shape": "sculpt", "strokes": [arm]})
	var bb := Props._bounds_of(both)
	var ob := Props._bounds_of(one)
	_ok(absf(bb.position.x + bb.end.x) < 0.002 and bb.size.x > 0.08, "a mirrored stroke is not on both sides: x %.3f..%.3f"
		% [bb.position.x, bb.end.x])
	_ok(ob.position.x > -0.015, "control: an unmirrored stroke on the right reaches the left")
	# a well carved into a ball is darker inside than out; a ball is open all round
	var cup := _geo({"shape": "sculpt",
		"strokes": [{"points": [[0, 3, 0]], "size": [6, 6, 6]}, {"points": [[0, 7, 0, 1.2], [0, 1.5, 0, 1.2]], "carve": true}]})
	var inside := []
	var outside := []
	for i in cup.v.size():
		var p := cup.v[i] * 100.0
		if Vector2(p.x, p.z).length() < 1.3 and p.y > 1.0 and p.y < 4.5:
			inside.append(cup.uv2[i].y)
		elif p.y < 2.0:
			outside.append(cup.uv2[i].y)
	_ok(not inside.is_empty() and _mean(inside) > _mean(outside) + 0.3, "a cup's inside is not shut in: %.2f inside, %.2f out"
		% [_mean(inside), _mean(outside)])
	var open := []
	for s in whole.uv2:
		open.append(s.y)
	_ok(_mean(open) < 0.05, "a ball's outside reads as a hollow: %.2f" % _mean(open))
	# a stroke too fine for its sculpt is found
	var fine := Props.sculpt_cut(PropPart.of({"strokes": Props._strokes([{"points": [[0, 0, 0]], "size": [40, 10, 10]},
		{"points": [[0, 6, 0, 0.04], [5, 6, 0, 0.04]]}])}))
	_ok(float(fine["thin"][1]) < float(fine["cell"]) * 0.6,
		"a hair-thin rod on a 40 cm sculpt is not found too fine (cell %.2f cm)" % float(fine["cell"]))
	_ok(float(fine["thin"][0]) > float(fine["cell"]) * 0.6, "control: the 10 cm body itself is found too fine")
	_ok(Props._sanitize_part({"shape": "sculpt", "strokes": [{"points": "x"}]}, {}, PAL).is_empty(),
		"a sculpt with no stroke is kept")


## Whether any two of the coins [param laid] (transforms: a unit-thickness-scaled disc of half-width
## [param a], half-thickness [param b]) share space: overlapping in plan, and in height.
func _coins_touch(laid: Array, a: float, b: float) -> bool:
	for i in laid.size():
		for j in range(i + 1, laid.size()):
			var ti: Transform3D = laid[i]
			var tj: Transform3D = laid[j]
			var ri := a * ti.basis.get_scale().x
			var rj := a * tj.basis.get_scale().x
			var hi := b * ti.basis.get_scale().y
			var hj := b * tj.basis.get_scale().y
			var d := ti.origin - tj.origin
			if Vector2(d.x, d.z).length() < (ri + rj) * 0.97 and absf(d.y) < (hi + hj) * 0.97:
				return true
	return false


func _coins() -> void:
	var a := 0.012
	var b := 0.001
	var bounds := {"reach": a, "girth": a, "low": -b, "high": b}
	for seed in 7:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed + 1
		var laid := Props._strewn(true, 14, 1.0, 0.03, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng)
		_ok(laid.size() == 14, "seed %d: all fourteen coins are laid" % seed)
		_ok(not _coins_touch(laid, a, b), "seed %d: two coins in a heap share space" % seed)
		for t: Variant in laid:
			_ok((t as Transform3D).basis.y.normalized().dot(Vector3.UP) > 0.9999, "seed %d: a coin lies flat" % seed)
	var same := [Transform3D(Basis(), Vector3(0, b, 0)), Transform3D(Basis(), Vector3(0.005, b, 0))]
	_ok(_coins_touch(same, a, b), "the control: two coins on one spot are found overlapping")


## Whether a lump of [param one] passes through a lump of [param two] (each a rounded lump [param a] wide and [param b] high, half
## sizes, scaled as its transform is).
func _lumps_cross(one: Array, two: Array, a: float, b: float) -> bool:
	for t1: Variant in one:
		for t2: Variant in two:
			var s1 := (t1 as Transform3D).basis.get_scale().x
			var s2 := (t2 as Transform3D).basis.get_scale().x
			var d := (t1 as Transform3D).origin - (t2 as Transform3D).origin
			# as near as a heap lets two lumps nestle (Props.NESTLE), a little nearer for rounding
			var A := a * (s1 + s2) * Props.NESTLE * 0.97
			var B := b * (s1 + s2) * Props.NESTLE * 0.97
			if (d.x * d.x + d.z * d.z) / (A * A) + d.y * d.y / (B * B) < 1.0:
				return true
	return false


func _deep_glass() -> void:
	var amber := {"kind": "glass", "color": "#3a1c07", "clarity": 0.9}
	var clear := {"kind": "glass", "color": "#eef4f5", "clarity": 0.95}
	var deep := Props.material(amber, {}, 4.0, 6.0, 1, false)
	var plain := Props.material(clear, {}, 4.0, 6.0, 1, false)
	_ok(Props.deep_glass(amber) and deep.shader.code.contains("depth_draw_always")
		and not deep.shader.code.contains("depth_draw_opaque"),
		"a dark glass is deep, drawn by glass that writes depth")
	_ok(not Props.deep_glass(clear) and plain.shader == Props._GLASS, "the control: clear glass is not, and keeps its own shader")
	var spirit := Props.material({"kind": "liquid", "color": "#e4e8f2", "clarity": 0.9}, {}, 4.0, 3.0, 1, true)
	_ok(spirit.shader == Props._LENS and spirit.render_priority < plain.render_priority and plain.render_priority == 0,
		"what is seen through solid draws before hollow glass; the control: hollow glass keeps the usual order")
	var ball := Props.material({"kind": "crystal", "color": "#e8eef8", "clarity": 0.95}, {}, 4.0, 4.0, 1, true)
	_ok(float(spirit.get_shader_parameter("bend")) == Props.LIQUID_BEND and float(ball.get_shader_parameter("bend")) == 1.0,
		"a clear liquid bends what is behind it gently; the control: a crystal ball bends it as glass does")
	var told := Props.describe()
	var working := Props.describe(true)
	_ok(told.contains("- face: " + Props.FACE_WORDS) and not told.contains("handed by the part's `name`")
		and working.contains("handed by the part's `name`"),
		"a table's agents are told a face as words on a thing; the control: a scene's prop is told the scene's face")


func _spout() -> void:
	var beaker := {"shape": "lathe", "material": "glass",
		"profile": [[0, 0], [3.4, 0, 0.2], [3.4, 9.0, 0], [3.6, 9.5, 0], [3.2, 9.5, 0], [3.15, 0.25], [0, 0.25]]}
	var spouted := beaker.duplicate(true)
	spouted["warp"] = {"spout": {"toward": 90, "out": 0.7, "width": 60, "depth": 1.4}}
	var reach := func(g: Props.Tris, way: Vector3) -> float:
		var most := 0.0
		for q in g.v:
			if q.y > 0.09:
				most = maxf(most, q.dot(way))
		return most
	var plain := _geo(beaker)
	var lipped := _geo(spouted)
	var front: float = reach.call(lipped, Vector3(0, 0, 1))
	var back: float = reach.call(lipped, Vector3(0, 0, -1))
	_ok(front > back + 0.005 and absf(back - float(reach.call(plain, Vector3(0, 0, -1)))) < 0.001 and _open_edges(lipped)
		== _open_edges(plain),
		"a spout pulls the rim out at its side only, in one piece (front %.4f, back %.4f m)" % [front, back])
	_ok(absf(float(reach.call(plain, Vector3(0, 0, 1))) - float(reach.call(plain, Vector3(0, 0, -1)))) < 0.001,
		"the control: with no spout the rim reaches as far either way")


func _heaps_together() -> void:
	var a := 0.0028
	var b := 0.0016
	var bounds := {"reach": a, "girth": a, "low": -b, "high": b}
	var walls := {"radius": 0.025, "top": 0.018}
	var together := {"mids": PackedVector3Array(), "wide": PackedFloat32Array(), "high": PackedFloat32Array()}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var first := Props._strewn(true, 30, 0.5, 0.02, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng, walls, [], together)
	var second := Props._strewn(true, 30, 0.5, 0.02, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng, walls, [], together)
	_ok(first.size() == 30 and second.size() == 30 and not _lumps_cross(first, second, a, b),
		"a second heap in the same dish rests on the first, never through it")
	rng.seed = 5
	var alone_one := Props._strewn(true, 30, 0.5, 0.02, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng, walls)
	var alone_two := Props._strewn(true, 30, 0.5, 0.02, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng, walls)
	_ok(_lumps_cross(alone_one, alone_two, a, b), "the control: two heaps settled apart pass through each other")
	var third := Props._strewn(true, 90, 0.5, 0.02, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng, walls, [], together)
	_ok(third.size() == Props.HEAP_MOST - 60, "together a thing's heaps lay no more than %d (%d more laid)"
		% [Props.HEAP_MOST, third.size()])


func _scatter() -> void:
	var r := 0.006
	var bounds := {"reach": r, "girth": r, "low": -0.001, "high": 0.001}
	for seed in 5:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed + 1
		var crowded := Props._strewn(false, 36, 0.6, 0.04, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng,
			{"radius": 0.04, "top": 0.01})
		var past := crowded.filter(func(t: Transform3D) -> bool: return Vector2(t.origin.x, t.origin.z).length() + r * t.basis.get_scale().x > 0.04 + 1e-6)
		_ok(crowded.size() < 36 and crowded.size() > 8 and past.is_empty(),
			"seed %d: a scatter crowded in a dish lays fewer, every one inside its wall (%d laid, %d past it)"
				% [seed, crowded.size(), past.size()])
		rng.seed = seed + 1
		var open := Props._strewn(false, 36, 0.6, 0.04, Transform3D.IDENTITY, Vector3.ZERO, bounds, rng)
		_ok(open.size() == 36, "seed %d: the control: on the open cloth it lays every copy, spreading wider (%d)"
			% [seed, open.size()])
	_ok(Props.see_through({"kind": "liquid", "clarity": 0.95}) and not Props.see_through({"kind": "liquid", "clarity": 0.4}),
		"a clear liquid is seen through, as glass is; the control: a murky one is not")
	var water := Props.material({"kind": "liquid", "color": "#c9d8dc", "clarity": 0.8}, {}, 6.0, 5.0, 1, true)
	var gem := Props.material({"kind": "crystal", "color": "#e8eef8", "clarity": 0.95}, {}, 4.0, 4.0, 1, true)
	_ok(water.get_shader_parameter("kind") != null and int(water.get_shader_parameter("kind"))
		== int((Props.MATERIALS["liquid"] as Dictionary)["code"])
		and gem.get_shader_parameter("kind") == null,
		"seen through, a clear liquid is still known as a liquid (a brush is rinsed in it, it is poured and drunk); the control: clear crystal carries no kind")


## How many triangles of [param g] show their front toward its middle (Godot draws clockwise fronts, so a
## triangle's front is against its counterclockwise cross product): each one is a hole seen from outside.
func _turned_in(g: Props.Tris) -> int:
	var box := AABB(g.v[0], Vector3.ZERO)
	for q in g.v:
		box = box.expand(q)
	var mid := box.get_center()
	var n := 0
	for t in range(0, g.v.size(), 3):
		var front := -(g.v[t + 1] - g.v[t]).cross(g.v[t + 2] - g.v[t])
		if front.dot((g.v[t] + g.v[t + 1] + g.v[t + 2]) / 3.0 - mid) < 0.0:
			n += 1
	return n


func _facets() -> void:
	var turned := 0
	var total := 0
	for seed in 12:
		var g := _geo({"shape": "ball", "size": [9, 6.5, 7.5], "lumpy": 0.7, "facets": true}, seed + 1)
		turned += _turned_in(g)
		total += g.v.size() / 3
	_ok(total > 0 and turned == 0, "a faceted stone has %d of %d triangles facing in: the cloth shows through" % [turned, total])
	# the control: the same stone with some triangles wound the other way is found
	var g := _geo({"shape": "ball", "size": [9, 6.5, 7.5], "lumpy": 0.7, "facets": true}, 1)
	for t in range(0, g.v.size(), 30):
		var swap := g.v[t + 1]
		g.v[t + 1] = g.v[t + 2]
		g.v[t + 2] = swap
	_ok(_turned_in(g) > 0, "the control: a triangle wound inward is found - the hole check proves nothing")


## How many faces of [param g] a line from [param from] along [param dir] meets - in centimeters: Godot's test
## takes a triangle under a millimeter for one lying along the line.
func _hits(g: Props.Tris, from: Vector3, dir: Vector3) -> int:
	var n := 0
	for t in range(0, g.v.size(), 3):
		if Geometry3D.ray_intersects_triangle(from * 100.0, dir, g.v[t] * 100.0, g.v[t + 1] * 100.0, g.v[t + 2] * 100.0) != null:
			n += 1
	return n


func _mean(a: Array) -> float:
	var s := 0.0
	for x: Variant in a:
		s += float(x)
	return s / maxf(float(a.size()), 1.0)


func _told() -> void:
	var words := Props.describe()
	for k: Variant in ["- strand:", "- bone:", "- skull:", "- sculpt:", "- scroll:", "\"mirror\": {", "`carve`", "`mirror`",
		"DRAPED:",
		"- loft:", "- coil:", "WARP:", "\"bend\"", "\"wobble\"", "[x, y, z, r]", "[radius, height, 0]", "WHERE PARTS MEET:",
		"lens", "drop"]:
		_ok(words.contains(k), "the set dresser is not told %s" % k)


## How many triangles of [param g] face against their own normals - wound inward.
func _against(g: Props.Tris) -> int:
	var n := 0
	for t in range(0, g.v.size(), 3):
		var front := -(g.v[t + 1] - g.v[t]).cross(g.v[t + 2] - g.v[t])
		if front.dot(g.n[t] + g.n[t + 1] + g.n[t + 2]) < 0.0:
			n += 1
	return n


func _box(g: Props.Tris) -> AABB:
	var box := AABB(g.v[0], Vector3.ZERO)
	for q in g.v:
		box = box.expand(q)
	return box


func _scrolls() -> void:
	for kind: Variant in ["volute", "c", "s"]:
		for sec: Variant in ["round", "square"]:
			var g := _geo({"shape": "scroll", "kind": kind, "size": 6, "width": 0.4, "depth": 0.5, "section": sec, "bud": 0.5,
				"material": "brass"})
			_ok(g.v.size() > 0 and _open_edges(g) == 0, "a %s scroll, %s, is closed (%d open edges)"
				% [kind, sec, _open_edges(g) if g.v.size() > 0 else -1])
			_ok(_against(g) == 0, "a %s scroll, %s, faces out (%d triangles in)" % [kind, sec, _against(g)])
			var b := _box(g)
			var longest := maxf(b.size.x, b.size.y)
			_ok(absf(longest - 0.06) < 0.006, "a %s scroll is its size along its longest side: %.4f m" % [kind, longest])
			_ok(b.size.z <= 0.0051 and b.size.z > 0.0049 * 0.3, "a %s scroll is as deep as told and no deeper: %.4f m"
				% [kind, b.size.z])
			if kind == "volute":
				_ok(b.size.y > b.size.x, "a volute stands, taller than it is wide: %.4f by %.4f" % [b.size.x, b.size.y])
				_ok(b.size.x < 0.054, "the control: a standing volute is narrower than its size across (%.4f)" % b.size.x)
			else:
				_ok(b.size.x > b.size.y, "a %s scroll lies along x, wider than it is tall: %.4f by %.4f"
					% [kind, b.size.x, b.size.y])
	# a bud is a ball at each eye: more to it than the band alone
	var bare := _geo({"shape": "scroll", "kind": "c", "size": 6, "width": 0.4, "material": "brass"})
	var budded := _geo({"shape": "scroll", "kind": "c", "size": 6, "width": 0.4, "bud": 0.6, "material": "brass"})
	_ok(budded.v.size() - bare.v.size() == 2 * 8 * 14 * 6, "a c scroll's buds are a ball at each eye (%d more corners)"
		% (budded.v.size() - bare.v.size()))
	# thinning into its curls: a tapered band is thinner through than an untapered one at its eye, as deep at its widest
	var even := _geo({"shape": "scroll", "kind": "volute", "size": 6, "width": 0.4, "taper": 0.0, "material": "brass"})
	var thin := _geo({"shape": "scroll", "kind": "volute", "size": 6, "width": 0.4, "taper": 0.9, "material": "brass"})
	_ok(_box(thin).size.z > 0.0039 and _box(even).size.z > 0.0039, "a tapered scroll is as deep as told at its widest")
	_ok(_volume(thin) < _volume(even) * 0.8, "a tapered scroll thins into its curl: %s against %s"
		% [str(_volume(thin)), str(_volume(even))])


## The volume a closed mesh holds (the divergence sum of its triangles).
func _volume(g: Props.Tris) -> float:
	var v := 0.0
	for t in range(0, g.v.size(), 3):
		v += g.v[t].dot(g.v[t + 1].cross(g.v[t + 2])) / 6.0
	return absf(v)


func _mirror() -> void:
	var part := _part({"shape": "box", "size": [2, 2, 1], "at": [4, 1, 0], "material": "brass",
		"copies": {"mirror": {"axis": "x"}}})
	_ok(String((part.get("copies", {}) as Dictionary).get("kind", "")) == "mirror", "a mirror is kept on a fixed part")
	var rng := RandomNumberGenerator.new()
	var geos := Props._geometry(PropPart.of(part), rng)
	var xforms := Props._placements(PropPart.of(part), rng, geos)
	var g: Props.Tris = ((geos[0] as Dictionary)["geo"] as Props.Tris).placed(xforms)
	var b := _box(g)
	_ok(xforms.size() == 2 and absf(b.position.x + 0.05) < 1e-4 and absf(b.end.x - 0.05) < 1e-4,
		"a mirror copies a part across the middle: from %.3f to %.3f m" % [b.position.x, b.end.x])
	_ok(_against(g) == 0, "a mirrored copy still faces out (%d triangles in)" % _against(g))
	# the control: the mirrored copy with its triangles wound as they were faces in
	var src: Props.Tris = (geos[0] as Dictionary)["geo"]
	var raw := Props.Tris.new()
	var t: Transform3D = xforms[1]
	var nb := t.basis.inverse().transposed()
	for i in src.v.size():
		raw.v.append(t * src.v[i])
		raw.n.append((nb * src.n[i]).normalized())
	_ok(_against(raw) == raw.v.size() / 3, "the control: unwound, every mirrored triangle faces in (%d of %d)"
		% [_against(raw), raw.v.size() / 3])
	var lone := _part({"shape": "box", "size": [2, 2, 1], "at": [4, 1, 0], "material": "brass", "mirror": true})
	_ok(String((lone.get("copies", {}) as Dictionary).get("kind", "")) == "mirror", "`mirror` true on a part is a mirror")
	var moving := _part({"shape": "box", "size": [2, 2, 1], "at": [4, 1, 0], "material": "brass", "loose": true, "mirror": true})
	_ok((moving.get("copies", {}) as Dictionary).is_empty(), "a loose part is never mirrored")
	var sculpt := _part({"shape": "sculpt", "strokes": [{"points": [[1, 1, 0, 0.5]]}], "mirror": true, "material": "bone"})
	_ok((sculpt.get("copies", {}) as Dictionary).is_empty(),
		"a sculpt's `mirror` stays its own (one surface, the same both sides)")


## A thing written as [param parts] with materials brass and wood, built ([param merge] or not): `[meshes, triangles, over]`.
func _built(parts: Array, merge: bool) -> Array:
	var safe := Props.sanitize({"things": [{"name": "t", "parts": parts}],
		"materials": {"brass": {"kind": "metal", "color": "#c9a24a"},
		"wood": {"kind": "wood", "color": "#5a3a20"}, "wax": {"kind": "wax", "color": "#eeeeee"}}}, PAL)
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 3, false, merge)
	var tris := 0
	for m: Variant in b["meshes"]:
		tris += ((m as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	var out := [(b["meshes"] as Array).size(), tris, int(b.get("over", 0))]
	(b["node"] as Node).free()
	return out


func _merged() -> void:
	var plain := [{"shape": "box", "size": [2, 1, 2], "at": [0, 0, 0], "material": "wood"},
		{"shape": "box", "size": [1, 3, 1], "at": [3, 0, 0], "material": "wood"},
		{"shape": "ball", "size": [1, 1, 1], "at": [-3, 0, 0], "material": "brass"},
		{"shape": "scroll", "kind": "c", "size": 3, "at": [0, 3, 0], "material": "brass", "mirror": true},
		{"shape": "lathe", "profile": [[0, 0], [1, 0], [1, 2], [0, 2]], "at": [0, 0, 3], "material": "wood"}]
	var apart := _built(plain, false)
	var joined := _built(plain, true)
	_ok(int(joined[0]) == 2 and int(joined[1]) == int(apart[1]),
		"a table's plain parts merge, one mesh a material, the same triangles: %d meshes, %d against %d triangles"
		% [joined[0], joined[1], apart[1]])
	_ok(int(apart[0]) == 5, "the control: unmerged, a mesh a part (%d)" % apart[0])
	var lit := plain.duplicate(true)
	lit.append({"shape": "lathe", "profile": [[0, 0], [1, 0], [1, 4], [0, 4]], "at": [5, 0, 0], "material": "wax", "wick": true})
	_ok(int(_built(lit, true)[0]) == 6, "a lit thing keeps a mesh a part, as its flames' shadows ask (%d)" % _built(lit, true)[0])
	var worked := plain.duplicate(true)
	worked[0]["name"] = "lid"
	worked[0]["joint"] = {"kind": "hinge"}
	var ornamented := plain.duplicate(true)
	ornamented[1]["ornament"] = {"kind": "bands", "count": 3}
	_ok(int(_built(worked, true)[0]) == 3, "a working part keeps its own mesh (%d)" % _built(worked, true)[0])
	_ok(int(_built(ornamented, true)[0]) == 3, "an ornamented part keeps its own mesh (%d)" % _built(ornamented, true)[0])


func _budgets() -> void:
	# a dense coil copied round: about 370 thousand triangles; a second one is past the budget
	var heavy := {"shape": "coil", "turns": 20, "radius": 3, "radius2": 1, "height": 4, "thickness": 0.2, "material": "brass",
		"copies": {"ring": {"count": 24, "radius": 8}}}
	var one := _built([heavy], false)
	var two := _built([heavy, heavy.duplicate(true)], false)
	_ok(int(one[2]) == 0 and int(one[1]) > 200000, "the control: under its triangles, nothing is left out (%d triangles)"
		% one[1])
	_ok(int(two[2]) == 1 and int(two[1]) <= Props.MAX_TRIANGLES,
		"past its triangles, the last part is left out and counted (%d left out, %d triangles)" % [two[2], two[1]])
	var many: Array = []
	for i in Props.MAX_PARTS + 14:
		many.append({"shape": "ball", "size": [1, 1, 1], "at": [float(i % 16), 0.0, float(i / 16)], "material": "brass"})
	var kept: Array = ((Props.sanitize({"things": [{"name": "t", "parts": many}]},
		PAL)["things"] as Array)[0] as Dictionary)["parts"]
	_ok(Props.MAX_PARTS >= 256 and kept.size() == Props.MAX_PARTS, "a thing keeps up to %d parts: %d written, %d kept"
		% [Props.MAX_PARTS, many.size(), kept.size()])
	var told := Props.left_out({"parts": many})
	_ok(told.size() == 1 and told[0].contains("parts[%d]" % Props.MAX_PARTS) and told[0].contains("and 2 more"),
		"the parts left out are named (%s)" % str(told))
	_ok(Props.left_out({"parts": many.slice(0, Props.MAX_PARTS)}).is_empty(), "control: none left out, nothing said")
	_ok(Props.adrift({"over": 1}).size() == 1 and Props.adrift({"over": 1})[0].begins_with("LEFT OUT"),
		"a part left out for its triangles is said")


## A sheet drawn with a toothed outline (a fern's frond, 52 points): kept whole, its face covers the whole outline, every tooth on
## both sides, and its edge faces out all round, into each notch - written either way round. Control: an outline past
## [constant Props.MAX_POINTS] is cut, and the cut is told.
func _toothed() -> void:
	var pts: Array = [[0.15, -7.0], [0.15, -3.8]]
	for i in 12:
		var y := -3.2 + float(i) * 0.85
		pts.append([2.4 - absf(float(i) - 3.0) * 0.18, y])
		pts.append([0.25, y + 0.4])
	pts.append([0.1, 7.0])
	pts.append([-0.1, 7.0])
	for i in range(11, -1, -1):
		var y := -3.2 + float(i) * 0.85
		pts.append([-0.25, y + 0.4])
		pts.append([-2.4 + absf(float(i) - 3.0) * 0.18, y])
	pts.append([-0.15, -3.8])
	pts.append([-0.15, -7.0])
	_ok(pts.size() > 40 and pts.size() <= Props.MAX_POINTS, "the frond is written in %d points" % pts.size())
	var cm := PackedVector2Array()
	for q: Variant in pts:
		cm.append(Vector2(float(q[0]), float(q[1])) * 0.01)
	var whole := 0.0
	for i in cm.size():
		whole += cm[i].cross(cm[(i + 1) % cm.size()])
	whole = absf(whole) * 0.5
	for way: Variant in [pts, pts.duplicate()]:
		if way != pts:
			(way as Array).reverse()
		var g := _geo({"shape": "sheet", "points": way, "thickness": 0.1})
		var face := 0.0
		var inward := 0
		for t in range(0, g.v.size(), 3):
			var nn := g.n[t]
			var a := Vector2(g.v[t].x, g.v[t].z)
			var b := Vector2(g.v[t + 1].x, g.v[t + 1].z)
			var c := Vector2(g.v[t + 2].x, g.v[t + 2].z)
			if nn.y > 0.9:
				face += absf((b - a).cross(c - a)) * 0.5
			elif absf(nn.y) < 0.1:
				var probe := (a + b + c) / 3.0 + Vector2(nn.x, nn.z) * 0.0005
				if Geometry2D.is_point_in_polygon(probe, cm):
					inward += 1
		_ok(absf(face - whole) < whole * 0.001, "a toothed sheet's face covers its whole outline, every tooth (%f of %f)"
			% [face, whole])
		_ok(inward == 0, "its edge faces out all round, into every notch (%d facing in)" % inward)
	_ok(Props.left_out({"parts": [{"shape": "sheet", "points": pts}]}).is_empty(), "kept whole, nothing is told")
	var long := pts.duplicate()
	while long.size() <= Props.MAX_POINTS:
		long.append(long[-1])
	var told := Props.left_out({"parts": [{"shape": "sheet", "points": long}]})
	_ok(told.size() == 1 and told[0].contains("points past point %d" % Props.MAX_POINTS),
		"control: an outline past %d points is cut, and told (%s)" % [Props.MAX_POINTS, str(told)])
