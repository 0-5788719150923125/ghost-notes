extends "res://tests/unit_ok_case.gd"

## defaults_unit - what a note holds where it says nothing ([code]src/core/defaults.gd[/code]), as [FrontMatter] reads and writes
## it.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=defaults_unit`)
##
## - Written, a note drops each value the defaults hold, in a block, in each entry of a map (`*`) and down a nested map; a value
##   that differs stays (the control), and so does a block the defaults name nothing of.
## - Read, the defaults are laid back under it: what is read whole is what was written whole, and a block the note does not have
##   is never made (a block attaches a card).
## - A default changed, added or taken away: a note that says nothing of it follows, one that wrote its own value keeps it (the
##   control), and none is refused.
## - data/defaults.yaml is there and read.

const FIXTURE := {"blocks": {
	"voice": {"turn": 1.0, "voices": {"*": {"pace": 1.0, "speaker": 0, "formant": {}}}},
	"look": {"self_reference": {"image": true, "sketch": true}, "painter": "codex"}}}


func _initialize() -> void:
	print("defaults_unit")
	_ok((Defaults.held().get("blocks", {}) as Dictionary).has("voice"), "data/defaults.yaml is read")
	Defaults.pinned = FIXTURE
	_trimmed()
	_filled()
	_written()
	_changed()
	Defaults.pinned = {}
	print("defaults_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _note() -> Dictionary:
	var voices := {"Ann": {"pace": 1.0, "speaker": 3, "formant": {}}, "Bo": {"pace": 1.2, "speaker": 0}}
	return {"voice": {"turn": 1.0, "voices": voices},
		"look": {"self_reference": {"image": true, "sketch": false}, "painter": "codex"}, "other": {"x": 1}}


func _trimmed() -> void:
	var t := Defaults.trimmed(_note())
	_ok(not (t["voice"] as Dictionary).has("turn"), "a block's value the defaults hold is dropped")
	var ann: Dictionary = t["voice"]["voices"]["Ann"]
	var bo: Dictionary = t["voice"]["voices"]["Bo"]
	_ok(ann == {"speaker": 3} and bo == {"pace": 1.2}, "each entry of a map keeps only what differs (%s, %s)" % [ann, bo])
	_ok(t["look"] == {"self_reference": {"sketch": false}}, "down a nested map, only what differs (%s)" % str(t["look"]))
	_ok(t["other"] == {"x": 1}, "CONTROL: a block the defaults name nothing of stays as it is")
	_ok(Defaults.same(1, 1.0) and not Defaults.same("1", 1) and not Defaults.same({"a": 1}, {"a": 2}),
		"one value: a whole number written as a fraction is the same, a word is not a number")


func _filled() -> void:
	var note := _note()
	var whole := Defaults.filled(note)
	var again := Defaults.filled(Defaults.trimmed(note))
	_ok(Defaults.same(whole, again), "read whole, the note written is the note as it was, read whole")
	_ok(Defaults.same(whole["voice"]["voices"]["Bo"]["formant"], {}) and int(whole["voice"]["voices"]["Bo"]["speaker"]) == 0,
		"what an entry did not write is read as the defaults hold it (%s)" % str(whole["voice"]["voices"]["Bo"]))
	var bare := Defaults.filled({"other": {}})
	_ok(not bare.has("voice") and not bare.has("look"), "a block the note does not have is never made (%s)" % str(bare.keys()))


func _written() -> void:
	var text := FrontMatter.put_block("Words.\n", {"voice": {"turn": 1.0, "hesitate": 2.0}})
	_ok(not text.contains("turn:") and text.contains("hesitate: 2.0") and not text.contains("defaults"),
		"a block written keeps what differs, and names no defaults (%s)" % text)
	var again := FrontMatter.put_block(text, {"voice": {"turn": 1.5, "hesitate": 2.0}})
	_ok(again.contains("turn: 1.5"), "CONTROL: a value that differs is written")
	var read := FrontMatter.read_block(text)
	_ok(bool(read.ok) and Defaults.same((read.data as Dictionary).get("voice"), {"turn": 1.0, "hesitate": 2.0, "voices": {}}),
		"...and read back whole (%s)" % str(read.data))
	_ok(not FrontMatter.put_block(text, {}).contains("ghost:"), "a block with nothing in it is no block")


func _changed() -> void:
	var says := FrontMatter.put_block("Words.\n", {"voice": {"turn": 2.0}})
	var quiet := FrontMatter.put_block("Words.\n", {"voice": {"hesitate": 2.0}})
	Defaults.pinned = {"blocks": {"voice": {"turn": 1.5, "added": 7}}}
	var a: Dictionary = (FrontMatter.read_block(says).data as Dictionary)["voice"]
	var b: Dictionary = (FrontMatter.read_block(quiet).data as Dictionary)["voice"]
	_ok(float(b["turn"]) == 1.5 and int(b["added"]) == 7 and not b.has("voices"),
		"a note that says nothing of a default follows it as it is changed, added or taken away (%s)" % str(b))
	_ok(float(a["turn"]) == 2.0, "CONTROL: one that wrote its own value keeps it")
	Defaults.pinned = FIXTURE
