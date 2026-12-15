extends "res://tests/unit_ok_case.gd"

## The rotation ([SceneRoster]): what is drawn is what its declaration says.
##
## - every row is of a scene that is declared, a row a behavior, in the order of name then behavior, each kept by a key of its own
##   name and behavior;
## - a scene whose declaration lands in another folder is in the rotation once it is read again, with nothing naming it (the
##   Director picks it: scene_mix_check) (control: a declaration that names no rotation is not, and is still a scene; before the
##   folder is read neither is there);
## - whether it washes over another is its declaration's.
##
##   a unit of tests/scene/scene_units_check.gd (`-- --only=roster_unit`)

const PLACE := "res://tests/fixtures/scenes"
const LANDS := "woodcut"


func _init() -> void:
	var rows := SceneRoster.rows()
	var said := rows.map(func(r: SceneRoster.Row) -> String: return r.name + " " + r.behavior)
	var sorted := said.duplicate()
	sorted.sort()
	var keys := {}
	for r in rows:
		keys[r.key] = true
	_ok(rows.size() > 60 and said == sorted and keys.size() == rows.size(), "a row a behavior, by name then behavior (%d)"
		% rows.size())
	_ok(rows.all(func(r: SceneRoster.Row) -> bool: return r.behavior in GhostScene.declaration_named(r.name)["rotation"]),
		"each is as its declaration says")
	_ok(not said.has("wallpaper drift") and not SceneRoster.path_of("wallpaper").is_empty(),
		"one that names no rotation is a scene, and out of it")
	_ok(SceneRoster.washes("aurora") and not SceneRoster.washes("eye"),
		"an atmosphere washes over another scene, an eye does not")
	_ok(not said.any(_is_the_one) and SceneRoster.path_of(LANDS).is_empty(), "control: before its folder is read, it is nowhere")

	GhostScene.declare_in(PLACE)
	SceneRoster.refresh()
	var now := SceneRoster.rows()
	var landed := now.filter(func(r: SceneRoster.Row) -> bool: return r.name == LANDS)
	_ok(landed.size() == 2 and now.size() == rows.size() + 2 and rows.size() == said.size(),
		"a scene that lands is in it, each of its behaviors (%d rows, were %d), and who walks the old list keeps it"
			% [now.size(), rows.size()])
	_ok(not SceneRoster.path_of("pane").is_empty() and now.all(func(r: SceneRoster.Row) -> bool: return r.name != "pane"),
		"...and one beside it that names none is not")
	var scene := SceneRoster.make(LANDS)
	_ok(scene != null and scene.scene_name == LANDS, "it is made by its name")
	scene.free()
	GhostScene.declare_in(PLACE, false)
	SceneRoster.refresh()
	_ok(SceneRoster.rows().size() == rows.size(), "its folder let go, it is gone")
	print("roster_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _is_the_one(of: String) -> bool:
	return of.begins_with(LANDS)
