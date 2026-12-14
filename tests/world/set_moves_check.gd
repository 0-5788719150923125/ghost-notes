extends SceneTree

## Test for what a set does of itself over show time ([SetPart]: `prop`, `lid`, `moves`, `mixed`, `shows`), in a format with
## nothing dealt in it and nothing of a table (tests/fixtures/formats/desk_tin.json): ticket stubs fanned by a law, a lidded tin,
## a printed face on a screen.
##
## - THE TIN comes in from its side, settles, and only then is its lid lifted over the rim and laid beside it, on what it stands
##   on (CONTROL: a tin with no lid, whose move is for one that has, never stirs).
## - A MOVE AT A MOMENT a part names waits where it comes from until that moment is known (CONTROL: one no part knows is not
##   begun).
## - THE STUBS are mixed by their law alone, each from where it was stood, and come back to their places.
## - THE FACE is a card's, drawn once and shown on the screen of a thing no card lies in.
## - NO STATE: a moment posed after a later one is posed as it was.
##
##     godot --headless --path . --script tests/world/set_moves_check.gd

var _fails := 0
var _set: SetPart
var _rigs: Dictionary


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	_fails += 0 if cond else 1


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 90)
	vp.own_world_3d = true
	root.add_child(vp)
	var f := Format.assemble(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/formats/desk_tin.json")) as Dictionary)
	f.mount(vp)
	_set = f.part_by("set") as SetPart
	_set.restand({})
	_rigs = f.world_set["rigs"]
	_ok(f.part_by("dealt") == null and _rigs.size() == 8, "a set of eight things and nothing dealt (%d)" % _rigs.size())
	_tin()
	_stubs()
	_face()
	f.release()
	print("set_moves_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _at(name: String, t: float) -> Transform3D:
	_set.pose(t)
	return (_rigs[name] as PropRig).node.transform


func _tin() -> void:
	var lid: Node3D = (_set.stood["lids"] as Dictionary)["tin"]
	var rig: PropRig = _rigs["tin"]
	var rest := _at("tin", 60.0)
	var off := _at("tin", 0.0)
	_ok(off.origin.distance_to(rest.origin) > 0.35 and absf(off.basis.x.normalized().dot(rest.basis.x.normalized())) < 0.1,
		"the tin waits aside, turned (%.2f m off)" % off.origin.distance_to(rest.origin))
	_ok(_set.moved_at("tin", 0.0).origin.length() > 0.1 and _set.moved_at("tin", 60.0) == Transform3D.IDENTITY,
		"what lies in it goes as far, and is at rest with it")
	var shut := lid.transform
	_ok(_at("tin", 4.9).is_equal_approx(rest) and lid.transform == shut, "it settles before its lid is touched")
	var top := (rig.built["size"] as AABB).end.y
	_set.pose(5.0 + 3.7)
	_ok(lid.position.y > top + 0.04, "the lid is lifted over the rim (%.0f mm)" % ((lid.position.y - top) * 1000.0))
	_set.pose(60.0)
	_ok(lid.position.x > (rig.built["size"] as AABB).size.x and lid.position.y < 0.01 and lid.transform.basis.y.y < -0.99,
		"and lies beside the tin, on its back")
	_ok(_at("tin", 0.0).is_equal_approx(off) and lid.transform.is_equal_approx(shut), "a moment posed again is as it was")
	_ok(_at("bare", 0.0).is_equal_approx(_at("bare", 30.0)),
		"control: one with no lid, whose move is for a lidded one, never stirs")
	_ok(_at("screen", 0.0).is_equal_approx(_at("screen", 500.0)), "control: a moment no part knows is never begun")


func _stubs() -> void:
	var names := ["stub", "stub 2", "stub 3", "stub 4", "stub 5"]
	var home: Array = names.map(func(n: String) -> Transform3D: return _at(n, 0.0))
	var widest := 0.0
	var back := false
	for k in range(1, 120):
		var moved := 0.0
		for i in names.size():
			moved = maxf(moved, _at(names[i], float(k) * 0.1).origin.distance_to((home[i] as Transform3D).origin))
		widest = maxf(widest, moved)
		back = back or (widest > 0.01 and moved < 0.0005)
	_ok(widest > 0.01 and back, "the stubs fan out (%.0f mm) and gather where they were" % (widest * 1000.0))


func _face() -> void:
	var face: Faces.Shown = _set._shown[0]
	var mat := ((_rigs["screen"] as PropRig).face("screen") as MeshInstance3D).material_override as ShaderMaterial
	_ok(face.printed != null and String(face.printed.card["name"]) == "Garden Peas" and mat != null,
		"a card's printed face is on a screen")
