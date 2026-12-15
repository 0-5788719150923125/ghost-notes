extends SceneTree

## Test for what a book of scenes made in layers brings the Format card ([LayeredRows], the part `spread_layers`) and the Props
## card ([LayerEntries]), out of the tree, on a note of the test's own with no agent run:
##
## - ITS STEPS are the design's: the scenes made in layers, then each layer's picture made from them, by the painter; a note with
##   no design has the first alone (control).
## - A LAYER IS AN ENTRY under its scene, named by what it is, with the fields a hand sets; what a hand set in the note's design
##   is on its row, the other layers with none (control).
## - A field set goes to the note's design, which a test may not write and is told so; one that is none of a layer's is refused
##   before that (control).
##
##     godot --headless --path . --script tests/world/layered_rows_check.gd

const KEY := "popup"

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Illustrations.use_for_test({}, true)
	var dir := DirAccess.create_temp("ghost-layered-rows-check")
	var note := dir.get_current_dir().path_join("book.md")
	var f := FileAccess.open(note, FileAccess.WRITE)
	f.store_string("---\ntitle: A book\n---\n\nWords.\n")
	f.close()
	var made: Object = (load("res://src/world/layered_design.gd") as GDScript).call("of", KEY)
	var rows := load("res://src/world/layered_rows.gd") as GDScript
	var card: Object = rows.call("for_note", {"format": KEY, "path": note})
	var panel: Object = (load("res://src/reading/reading_panel.gd") as GDScript).new()
	panel.set("note_path", note)
	card.set("_panel", panel)
	var section := card.call("pipeline") as MadeSteps
	_ok(section.problems().is_empty(), "the card answers all its steps ask: %s" % str(section.problems()))
	_ok(card.call("made_steps") == ["design"], "control: a note with no design has its scenes to make and no layer: %s"
		% str(card.call("made_steps")))

	var kept := String(made.call("path_of", note))
	DirAccess.make_dir_recursive_absolute(kept.get_base_dir())
	f = FileAccess.open(kept, FileAccess.WRITE)
	f.store_string(JSON.stringify({"spreads": [{"back": {"picture": "far hills"}, "pieces": [
		{"picture": "a stone bridge", "z": -0.1, "x": 0.0, "hand": {"x": 0.2}}, {"picture": "a heron", "z": 0.12, "x": 0.1}]}]}))
	f.close()
	var steps: Array = card.call("made_steps")
	_ok(steps.size() == 4 and steps[0] == "design" and card.call("made_needs", steps[1]) == ["design"]
		and (card.call("made_needs", steps[0]) as Array).is_empty(), "each layer's picture is a step made from the scenes: %s"
			% [steps])
	var row := section.row_of(String(steps[1]))
	_ok(row.state == "missing" and row.group == "Layers" and row.label.begins_with("Scene 1") and not row.again.is_empty(),
		"a layer's row says its scene and is not painted: %s, %s, %s" % [row.label, row.state, row.group])

	var pieces := (load("res://src/world/layer_entries.gd") as GDScript).new(card) as PropSection
	var of := {}
	for r: Dictionary in pieces.rows():
		of[String(r["key"])] = r
	var names := of.values().map(func(r: Dictionary) -> String: return String(r["name"]))
	_ok(names.size() == 3 and names.has("Scenery") and names.has("Cut-out 1") and names.has("Cut-out 2")
		and pieces.groups().size() == 1,
		"each layer is an entry under its one scene: %s" % str(names))
	var key := ""
	var other := ""
	for k: String in of:
		if of[k]["name"] == "Cut-out 1":
			key = k
		elif of[k]["name"] == "Cut-out 2":
			other = k
	_ok(is_equal_approx(float((of[key]["values"] as Dictionary).get("x", -9.0)), 0.2)
		and not (of[other]["values"] as Dictionary).has("x"),
		"what a hand set is on its row alone: %s, %s" % [of[key]["values"], of[other]["values"]])
	var said := pieces.set_field(key, "z", 0.0)
	var refused := pieces.set_field(key, "nothing", 1)
	_ok(said.contains("may not write") and not refused.is_empty() and refused != said,
		"a field goes to the design, and one it has not is refused first: '%s', '%s'" % [said, refused])

	(card as Node).free()
	panel.call("free")
	print("layered_rows_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_fails += 1
