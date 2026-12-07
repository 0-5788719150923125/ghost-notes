extends SceneTree

## Test for who makes a voiced cartoon ([AnimationRows], the Animation format's rows on the Format card), out of the tree and
## with no agent run.
##
## - WHO IS THE NOTE'S: the rows hold no agent of their own ([AgentPick]) and keep none in their block; the producer rigs with
##   the note's Rigger and paints with its Painter ([NoteAgents]) - the defaults while the note sets none, and what is chosen once
##   it is, its model and level too; an agent that writes nothing chosen as the Rigger is its default (CONTROL).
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
	NoteAgents.take(null)
	var c: Node = rows.call("for_note", {})
	var picks: Array = c.find_children("*", "AgentPick", true, false)
	_check(picks.is_empty() and (c.call("capture") as Dictionary).is_empty(),
		"the rows hold no agent and keep none (%d picks, %s)" % [picks.size(), c.call("capture")])
	_check(_producer(c)["rigger"] == NoteAgents.default_of("rigger") and _producer(c)["painter"]
		== NoteAgents.default_of("painter"),
		"a note that names none rigs and paints with the defaults (%s)" % _producer(c))
	NoteAgents.choose("rigger", {"agent": "codex", "model": "some-model", "effort": "high"})
	NoteAgents.choose("painter", {"agent": "grok", "model": "", "effort": "low"})
	var w: Dictionary = _producer(c)["rigger"]
	_check(String(w["agent"]) == "codex" and String(w["model"]) == "some-model" and String(w["effort"]) == "high",
		"the note's Rigger rigs, its model and level too (%s)" % w)
	var p: Dictionary = _producer(c)["painter"]
	_check(String(p["agent"]) == "grok" and String(p["effort"]) == "low" and String(p["agent"]) == Illustrations.backend(),
		"the note's Painter paints, the Pictures card's too (%s)" % p)
	NoteAgents.choose("rigger", {"agent": "a painter of nothing"})
	_check(_producer(c)["rigger"] == NoteAgents.default_of("rigger"),
		"CONTROL: an agent that writes nothing is the Rigger's default")
	NoteAgents.take(null)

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

	for n: Node in [c, cast]:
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
	return {"rigger": made.get("rigger"), "painter": made.get("painter")}


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
