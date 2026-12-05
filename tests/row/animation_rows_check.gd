extends SceneTree

## Test for who makes a voiced cartoon ([AnimationRows], the Animation format's rows on the Format card), out of the tree and
## with no agent run.
##
## - THE CARD SAYS WHO: a Painter row and a Writer row, each an [AgentPick].
## - THE WRITER RIGS: a note that names none rigs with the default writer; one naming another in its `format` block rigs with
##   that one, its model and level too, and the block round trips; a block naming an agent that writes nothing falls back to
##   the default (CONTROL).
## - THE PAINTER IS THE NOTE'S: the producer paints with the painter the Pictures card chooses ([Illustrations]), and the row
##   shows it.
## - KEY POSES ARE A STEP, after the puppet: in a scratch library where Ann is rigged, her rows are her model sheet, her puppet,
##   then her key poses, missing and ready to make; once her poses are cut that row is made; her model sheet, not painted, is
##   still missing.
##
##     godot --headless --path . --script tests/row/animation_rows_check.gd

var _fails: Array = []


func _init() -> void:
	_run.call_deferred()


# On the first frame: the rows name the Director, so they are loaded by path once the autoloads are up.
func _run() -> void:
	Illustrations.use_for_test({}, true)
	var rows: GDScript = load("res://src/row/animation_rows.gd")
	var knobs: Dictionary = rows.get("KNOBS")
	var c: Node = rows.call("for_note", {})
	var picks: Array = c.get_children().filter(func(n: Node) -> bool: return n is AgentPick)
	_check(picks.size() == 2 and (picks[0] as AgentPick).role == "painter" and (picks[1] as AgentPick).role == "writer",
		"the card says who: a painter row and a writer row (%d picks)" % picks.size())

	_check(String(_producer(c)["writer"]["agent"]) == String(knobs["rigger"]),
		"a note that names none rigs with %s" % String(_producer(c)["writer"]["agent"]))
	c.call("apply", {"rigger": "codex", "rigger_model": "some-model", "rigger_effort": "high"})
	var w: Dictionary = _producer(c)["writer"]
	_check(String(w["agent"]) == "codex" and String(w["model"]) == "some-model" and String(w["effort"]) == "high",
		"one naming another rigs with it, its model and level too (%s)" % w)
	var block: Dictionary = c.call("capture")
	var again: Node = rows.call("for_note", {})
	again.call("apply", block)
	_check(again.call("capture") == block, "the block round trips (%s)" % block)
	again.call("apply", {"rigger": "a painter of nothing"})
	_check(String(_producer(again)["writer"]["agent"]) == String(knobs["rigger"]),
		"CONTROL: an agent that writes nothing falls back to the default")

	var p: Dictionary = _producer(c)["painter"]
	_check(String(p["agent"]) == Illustrations.backend() and String(p["model"]) == Illustrations.painter_model(),
		"the producer paints with the note's painter (%s)" % p)
	_check((picks[0] as AgentPick).agent == Illustrations.backend(), "and the painter row shows it")

	# KEY POSES ARE A STEP
	var scratch := DirAccess.create_temp("ghost-animation-rows-check")
	Library.root = scratch.get_current_dir()
	var ann := PuppetRig.folder_of("Ann")
	DirAccess.make_dir_recursive_absolute(ann.path_join(PoseBank.DIR))
	FileAccess.open(ann.path_join(PuppetRig.FILE), FileAccess.WRITE).store_string("{}")
	var cast: Node = rows.call("for_note", {"blocks": {References.KEY: {"entries": [
		{"id": "character_a", "kind": "character", "title": "Ann", "text": "Tall."}]}}})
	var section: PipelineSection = cast.call("pipeline")
	var labels := section.rows().map(func(r: PipelineRow) -> String: return r.label)
	var poses := _row(section, "poses:Ann")
	_check(labels == ["Ann's model sheet", "Ann's puppet", "Ann's key poses"] and poses != null and poses.state == "missing"
		and poses.open and not poses.again.is_empty(), "Ann's rows: %s, her key poses %s" % [labels,
		poses.state if poses != null else "none"])
	FileAccess.open(ann.path_join(PoseBank.DIR).path_join(PoseBank.FILE), FileAccess.WRITE).store_string("{}")
	poses = _row(section, "poses:Ann")
	_check(poses != null and poses.state == "made" and not poses.asks.is_empty(), "once cut, her key poses are made")
	_check(bool(cast.call("missing")), "her model sheet, not painted, is still missing")

	for n: Node in [c, again, cast]:
		n.free()
	if _fails.is_empty():
		print("animation_rows_check: ALL OK")
		quit(0)
	else:
		for f: String in _fails:
			print("animation_rows_check: FAIL  " + f)
		quit(1)


# The row keyed [param key] of [param section], or null.
func _row(section: PipelineSection, key: String) -> PipelineRow:
	for r: PipelineRow in section.rows():
		if r.key == key:
			return r
	return null


# Its producer, as the card hands it the agents (named by path, as the rows are).
func _producer(card: Node) -> Dictionary:
	var made: Object = card.call("producer")
	return {"writer": made.get("writer"), "painter": made.get("painter")}


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
