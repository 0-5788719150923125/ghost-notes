extends "res://tests/probe_case.gd"

## The Research card (src/show/research_card.gd):
##
##   tests/run_boot_probe.sh tests/show/research_card_check.gd 60
##
## - It stands on a note as any card does: offered, attached, its block read back as it was written.
## - It lists what its paper's portfolio has, newest first; with nothing on the stage the button says so and the paper is as it
##   was.
## - An episode its paper has a picture of is known, and one it has none of is not (the control).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_ok(Components.REGISTRY.has("research") and (Components.WORKSPACES["table"]["hosts"] as Array).has("research"),
		"a table's panel can show it")
	var card := NoteCards.make("research", {}) as ResearchCard
	_ok(card != null, "made as the registry says")
	add_child(card)
	card.apply({"paper": "res://research/progressive_generation.md", "auto": false})
	_ok(card.capture() == {"paper": "res://research/progressive_generation.md", "auto": false},
		"its block is read back as written")
	var before := FileAccess.get_file_as_string("res://research/progressive_generation.md")
	card.take()
	await get_tree().process_frame
	_ok(FileAccess.get_file_as_string("res://research/progressive_generation.md") == before, "nothing on the stage, nothing kept")
	var shown := Portfolio.shown(card.paper())
	var listed := card.find_children("*", "EntryCard", true, false)
	_ok(listed.size() == shown.size(), "an entry for each picture: %d" % shown.size())
	if not shown.is_empty():
		_ok((listed[0] as EntryCard).name_label.text == String(shown[-1]["title"]), "the newest first")
		_ok(card.has_one(String(shown[0]["title"])), "an episode pictured is known")
	_ok(not card.has_one("No such episode"), "CONTROL: one that is not is not")
	card.queue_free()
	await get_tree().process_frame
	print("research_card_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
