extends SceneTree

## The test of the plan the bake's twin is handed ([constant Work.PLAN_FIELDS], [method Work.adopt_plan],
## [method WorkPhysics.rebind]), with no renderer.
##
##   timeout 300 godot --headless --path . --script res://tests/world/rebind_parity_check.gd
##
## - A changed act is posed alike by a fresh bake and by one bound again: a table of two things made only of jointed
##   parts (so no rigid part, and the twin finds where things are by the acts alone, [method Work._still]), the cube
##   carried across the table at 6-8 s; bound again to acts that first move the tower into the cube's way (2-4 s), the
##   twin poses both things at every moment as a table built with those acts does - the tower at rest between its move
##   and the cube's, the cube lifted over it. The control: the twin's stillness found under the old acts put back once
##   the new acts and their plan are taken up (the cache clear skipped), the cube goes through where the tower now stands.
## - What the twin is handed is the work's: after a rebind each field of [constant Work.PLAN_FIELDS] that is bound
##   is the work's own container (shared) or its value (copied), what is made from the plan is empty, and the plan's
##   entries are copies of their own. The control: the twin's fields as they were before the rebind are not the work's
##   acts and what they move.

var _fails := 0

const SPEC := {"things": [
	{"name": "tower", "parts": [{"name": "slab", "joint": {"kind": "slide", "axis": [0, 1, 0], "range": [0, 1]}, "parts": [
		{"shape": "box", "size": [5, 10, 5], "material": "oak"}]}]},
	{"name": "cube", "parts": [{"name": "core", "joint": {"kind": "slide", "axis": [0, 1, 0], "range": [0, 1]}, "parts": [
		{"shape": "box", "size": [4, 4, 4], "material": "oak"}]}]}],
	"materials": {"oak": {"kind": "wood", "color": "#6b4a2b"}}}

const CUBE := {"name": "carry cube", "beat": 1, "length": 2.0,
	"tracks": [{"thing": "cube", "law": "carry", "by": [40, 0, 0], "lift": 1}]}
const TOWER := {"name": "move tower", "beat": 1, "length": 2.0,
	"tracks": [{"thing": "tower", "law": "carry", "by": [0, 0, -20], "lift": 1}]}
const OLD_RUNS := [{"i": 0, "t0": 6.0, "t1": 8.0}]
const NEW_RUNS := [{"i": 0, "t0": 2.0, "t1": 4.0}, {"i": 1, "t0": 6.0, "t1": 8.0}]
## The moments looked at (show seconds): before anything moves, the tower going, the tower at rest before the cube's
## carry, the cube on its way, and both at rest after.
const MOMENTS := [1.0, 3.0, 5.0, 5.9, 6.4, 6.8, 7.0, 7.2, 7.6, 9.0]
## How far apart two poses may be and still be the same (meters).
const SAME := 1e-5


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	await process_frame
	var done: Variant = _parity()
	_ok(done == true, "the parity check stopped part way (a script error - see above)")
	done = _handed()
	_ok(done == true, "the handed check stopped part way (a script error - see above)")
	print("rebind_parity_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## A format with no stage, as far as [WrittenWork] reads one.
static func _format() -> EpisodeSetPart:
	var m := EpisodeSetPart.made("table")
	m._root3 = Node3D.new()
	m._props = Node3D.new()
	m._root3.add_child(m._props)
	m._wind = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	m._plan.cam_base = NamedPlaces.of("table").drawn_seat("seat", rng)["camera"]
	return m


static func _at(cm: Vector3) -> Vector3:
	return Vector3(BuiltTop.ORIGIN.x + cm.x * 0.01, cm.y * 0.01, BuiltTop.ORIGIN.y + cm.z * 0.01)


static func _stand(m: EpisodeSetPart, name: String, at: Vector3) -> void:
	var safe := Props.sanitize(SPEC, [])
	var thing: Dictionary = {}
	for t: Variant in safe["things"]:
		if String((t as Dictionary)["name"]) == name:
			thing = t
	m._work.materials = safe["materials"]
	var b := Props.build(thing, safe["materials"], 5)
	var node: Node3D = b["node"]
	node.transform = Transform3D(Basis.IDENTITY, at)
	m._props.add_child(node)
	m._work.take(thing, b, node, [])


## The bench: the cube 20 cm left of the middle, the tower 20 cm toward the far edge, built with [param acts] on [param runs] and
## baked to 10 s.
static func _bench(acts: Array, runs: Array) -> EpisodeSetPart:
	var m := _format()
	_stand(m, "cube", _at(Vector3(-20, 0, 0)))
	_stand(m, "tower", _at(Vector3(0, 0, 20)))
	m._work.build({"acts": acts}, 1)
	m._work.runs = runs
	m._work._timelines()
	m._tw.physics.bake_until(10.0)
	return m


## [param m]'s acts bound again to [param acts] on [param runs] and baked again to 10 s; [param stale] puts back the twin's
## stillness as the old acts had it once the new acts and their plan are taken up (the cache clear skipped).
static func _rebound(m: EpisodeSetPart, acts: Array, runs: Array, stale: bool) -> void:
	var ph: WorkPhysics = m._tw.physics
	var kept: Dictionary = ph.twin._still_of.duplicate()
	m._work.rebind({"acts": acts}, 1)
	m._work.runs = runs
	m._work._timelines()
	ph._take_plan()
	if stale:
		ph.twin._still_of = kept
	ph.bake_until(10.0)


static func _free(m: EpisodeSetPart) -> void:
	m._root3.free()
	m.format.free()


## Where the twin has each thing at each of [constant MOMENTS]: `[[tower, cube], ...]`.
static func _poses(m: EpisodeSetPart) -> Array:
	var twin: Work = m._tw.physics.twin
	var tower := m._work._thing_named("tower")
	var cube := m._work._thing_named("cube")
	var out: Array = []
	for t: Variant in MOMENTS:
		out.append([twin._thing_world(tower, float(t)), twin._thing_world(cube, float(t))])
	return out


## The farthest two sets of [method _poses] are apart (meters), and where: `[meters, moment, "tower"/"cube"]`.
static func _apart(a: Array, b: Array) -> Array:
	var worst := [0.0, 0.0, ""]
	for k in MOMENTS.size():
		for j in 2:
			var d := ((a[k] as Array)[j] as Transform3D).origin.distance_to(((b[k] as Array)[j] as Transform3D).origin)
			if d > float(worst[0]):
				worst = [d, float(MOMENTS[k]), "tower" if j == 0 else "cube"]
	return worst


func _parity() -> bool:
	var fresh := _bench([TOWER, CUBE], NEW_RUNS)
	var ph: WorkPhysics = fresh._tw.physics
	_ok(ph.rigid.bodies.is_empty(),
		"the bench has %d rigid bodies: the twin would ask the bake where things are, never its own stillness"
		% ph.rigid.bodies.size())
	var want := _poses(fresh)
	# ...the cube lifted over the tower where it now stands, and the tower at rest between the two acts
	var tower_at: Vector3 = ((want[2] as Array)[0] as Transform3D).origin
	var cube_mid: Vector3 = ((want[MOMENTS.find(7.0)] as Array)[1] as Transform3D).origin
	var cube_rest: Vector3 = ((want[0] as Array)[1] as Transform3D).origin
	_ok(tower_at.distance_to(_at(Vector3(0, 0, 0))) < 0.01, "the tower, moved at 2-4 s, rests at 5 s %.1f cm from the middle"
		% (tower_at.distance_to(_at(Vector3(0, 0, 0))) * 100.0))
	_ok(cube_mid.y - cube_rest.y > 0.09, "the cube carried over the tower is lifted only %.1f cm at 7 s (the tower is 10 cm high)"
		% ((cube_mid.y - cube_rest.y) * 100.0))
	_free(fresh)
	var got := {}
	for stale: Variant in [false, true]:
		var m := _bench([CUBE], OLD_RUNS)
		_rebound(m, [TOWER, CUBE], NEW_RUNS, stale)
		got[stale] = _poses(m)
		_free(m)
	var same: Array = _apart(want, got[false])
	var off: Array = _apart(want, got[true])
	print("  bound again: %.3f mm from the fresh bake at most; with the stillness of the old acts: %.1f cm (%s at %.1f s)" % [
		float(same[0]) * 1000.0, float(off[0]) * 100.0, off[2], float(off[1])])
	_ok(float(off[0]) > 0.02,
		"the control: the twin keeping the old acts' stillness poses alike within %.3f mm - the measure cannot tell"
		% (float(off[0]) * 1000.0))
	_ok(float(same[0]) < SAME,
		"bound again to the new acts, the twin poses the %s at %.1f s %.3f mm from where a table built with them does" % [
		same[2], float(same[1]), float(same[0]) * 1000.0])
	return true


## What of [param held] (the twin's bound fields, `{field: value}`) is not the work [param w]'s own: a shared field's
## container, a copied field's value - by name.
static func _unlike(w: Work, held: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for f: Variant in held:
		var mine: Variant = w.get(f)
		match String((Work.PLAN_FIELDS[f] as Array)[1]):
			"shared":
				if not is_same(mine, held[f]):
					out.append(f)
			"copied":
				if mine != held[f]:
					out.append(f)
	return out


## The twin's fields that a rebind hands again, as it holds them now.
static func _bound_of(twin: Work) -> Dictionary:
	var out := {}
	for f: Variant in Work.PLAN_FIELDS:
		if String((Work.PLAN_FIELDS[f] as Array)[0]) == "bound":
			out[f] = twin.get(f)
	return out


func _handed() -> bool:
	var m := _bench([CUBE], OLD_RUNS)
	var w := m._work
	var twin: Work = WrittenWork.of(w).physics.twin
	var before := _bound_of(twin)
	_ok(twin._still_of.size() > 0,
		"the control: the twin baking the old acts found no thing's stillness, so clearing it proves nothing")
	m._work.rebind({"acts": [TOWER, CUBE]}, 1)
	var wrong := _unlike(w, _bound_of(twin))
	if twin._still_of.size() > 0 or twin._laid_of.size() > 0:
		wrong.append("what is made from the plan (%d stillness, %d laid)" % [twin._still_of.size(), twin._laid_of.size()])
	_ok(wrong.is_empty(), "after a rebind the twin does not hold the work's own %s" % ", ".join(wrong))
	var stale := _unlike(w, before)
	_ok(stale.has("acts") and stale.has("_moved"),
		"the control: the twin as it was before the rebind holds the new acts and what they move (%s differ)" % ", ".join(stale))
	# ...and the plan's entries are the twin's own copies, each of the same track
	m._work.runs = NEW_RUNS
	m._work._timelines()
	WrittenWork.of(w).physics.bake_until(5.0)
	var copies := true
	for ch: Variant in w._chan:
		var mine: Array = w._chan[ch]
		var its: Array = twin._chan.get(ch, [])
		copies = copies and mine.size() == its.size()
		for k in mini(mine.size(), its.size()):
			copies = copies and not is_same(mine[k], its[k]) \
				and is_same((mine[k] as Dictionary)["track"], (its[k] as Dictionary)["track"])
	_ok(copies and not w._chan.is_empty(), "the twin's entries are not copies of the work's, each with the same track")
	_free(m)
	return true
