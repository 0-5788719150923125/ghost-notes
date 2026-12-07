extends "res://tests/unit_ok_case.gd"

## defaults_unit - a note's defaults pinned by version ([code]src/core/defaults.gd[/code]) and kept by [FrontMatter]. No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=defaults_unit`)
##
## - Written, a note drops each value its snapshot holds, in a block, in each entry of a map (`*`) and down a nested map, its
##   defaults line first; a value that differs stays (the control), and so does a block the snapshot names nothing of.
## - Read, the snapshot is laid back under it: what is read whole is what was written whole, and a block the note does not have
##   is never made (a block attaches a card).
## - A note naming a snapshot this build lacks is an error that names it, read or written; never today's defaults.
## - FrontMatter: a block written where the document had none takes the current defaults; a note that names none is written
##   as it is (the control: its defaults stay written out); one on the current defaults stays on them, and one on older ones is
##   written onto the current, what only the older held written out so it plays as it did; a block of nothing but the line is
##   no block.

const FIXTURE := "fixture-defaults"
const OLDER := "fixture-defaults-older"


func _initialize() -> void:
	print("defaults_unit")
	Defaults._held[FIXTURE] = {"blocks": {
		"voice": {"turn": 1.0, "voices": {Defaults.EACH: {"pace": 1.0, "speaker": 0, "formant": {}}}},
		"look": {"self_reference": {"image": true, "sketch": true}, "painter": "codex"}}}
	_trimmed()
	_filled()
	_missing()
	_written()
	print("defaults_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _note() -> Dictionary:
	var voices := {"Ann": {"pace": 1.0, "speaker": 3, "formant": {}}, "Bo": {"pace": 1.2, "speaker": 0}}
	return {"voice": {"turn": 1.0, "voices": voices},
		"look": {"self_reference": {"image": true, "sketch": false}, "painter": "codex"}, "other": {"x": 1}}


func _trimmed() -> void:
	var t := Defaults.trimmed(_note(), FIXTURE)
	_ok(t.keys()[0] == Defaults.KEY and t[Defaults.KEY] == FIXTURE, "the defaults line is written first (%s)" % str(t.keys()))
	_ok(not (t["voice"] as Dictionary).has("turn"), "a block's value its snapshot holds is dropped")
	var ann: Dictionary = t["voice"]["voices"]["Ann"]
	var bo: Dictionary = t["voice"]["voices"]["Bo"]
	_ok(ann == {"speaker": 3} and bo == {"pace": 1.2}, "each entry of a map keeps only what differs (%s, %s)" % [ann, bo])
	_ok(t["look"] == {"self_reference": {"sketch": false}}, "down a nested map, only what differs (%s)" % str(t["look"]))
	_ok(t["other"] == {"x": 1}, "CONTROL: a block the snapshot names nothing of stays as it is")
	_ok(Defaults.same(1, 1.0) and not Defaults.same("1", 1) and not Defaults.same({"a": 1}, {"a": 2}),
		"one value: a whole number written as a fraction is the same, a word is not a number")


func _filled() -> void:
	var note := _note()
	note[Defaults.KEY] = FIXTURE
	var whole := Defaults.filled(note)
	var again := Defaults.filled(Defaults.trimmed(note, FIXTURE))
	_ok(Defaults.same(whole, again), "read whole, the note written is the note as it was, read whole")
	_ok(Defaults.same(whole["voice"]["voices"]["Bo"]["formant"], {}) and int(whole["voice"]["voices"]["Bo"]["speaker"]) == 0,
		"what an entry did not write is read as its snapshot holds it (%s)" % str(whole["voice"]["voices"]["Bo"]))
	var bare := Defaults.filled({Defaults.KEY: FIXTURE, "other": {}})
	_ok(not bare.has("voice") and not bare.has("look"), "a block the note does not have is never made (%s)" % str(bare.keys()))


func _missing() -> void:
	var why := Defaults.fill({Defaults.KEY: "no-such-defaults", "voice": {}})
	_ok(why.contains("no-such-defaults"), "a snapshot this build lacks is an error naming it (%s)" % why)
	var raw := "---\nghost:\n  defaults: no-such-defaults\n  voice:\n    pace: 2.0\n---\nWords.\n"
	var res := FrontMatter.read_block(raw)
	_ok(not bool(res.ok) and String(res.error).contains("no-such-defaults"), "...read, it is said, never read with today's (%s)"
		% String(res.error))
	_ok(not Defaults.snapshot(Defaults.current()).is_empty(), "this build has the current defaults (%s)" % Defaults.current())


func _written() -> void:
	var fresh := FrontMatter.put_block("Words.\n", {"voice": {"turn": 1.0, "hesitate": 2.0}})
	_ok(fresh.contains("defaults: " + Defaults.current()) and not fresh.contains("turn:") and fresh.contains("hesitate: 2.0"),
		"a block written where the document had none takes the current defaults and keeps what differs")
	var old := "---\nghost:\n  voice:\n    turn: 1.0\n---\nWords.\n"
	var kept := FrontMatter.put_block(old, {"voice": {"turn": 1.0, "hesitate": 2.0}})
	_ok(not kept.contains("defaults:") and kept.contains("turn: 1.0"),
		"CONTROL: a note that names no defaults is written as it is, its defaults written out")
	Defaults.pinned = FIXTURE
	var named := "---\nghost:\n  defaults: %s\n  voice:\n    hesitate: 2.0\n---\nWords.\n" % FIXTURE
	var again := FrontMatter.put_block(named, {"voice": {"turn": 1.0, "hesitate": 3.0}})
	_ok(again.contains("defaults: " + FIXTURE) and not again.contains("turn:") and again.contains("hesitate: 3.0"),
		"a note on the current defaults stays on them as it is written")
	Defaults._held[OLDER] = {"blocks": {"voice": {"turn": 2.0}}}
	var older := "---\nghost:\n  defaults: %s\n  voice:\n    hesitate: 2.0\n---\nWords.\n" % OLDER
	var moved := FrontMatter.put_block(older, {"voice": {"hesitate": 3.0}})
	var moved_back := FrontMatter.read_block(moved)
	_ok(moved.contains("defaults: " + FIXTURE) and moved.contains("turn: 2.0") and bool(moved_back.ok)
		and float(((moved_back.data as Dictionary)["voice"] as Dictionary)["turn"]) == 2.0,
		"a note on older defaults is written onto the current, what only the older held written out (%s)" % moved)
	var gone := FrontMatter.put_block(named, {Defaults.KEY: FIXTURE})
	_ok(not gone.contains("ghost:"), "a block of nothing but its defaults line is no block")
	var read := FrontMatter.read_block(again)
	_ok(bool(read.ok) and Defaults.same((read.data as Dictionary).get("voice"), {"turn": 1.0, "hesitate": 3.0, "voices": {}}),
		"...and read back whole (%s)" % str(read.data))
	Defaults.pinned = ""
