extends "res://tests/probe_case.gd"

## own_rows_check - a format's own rows on the Format card keep no store of their own ([WrittenRows], [EpisodeTopRows],
## [LayeredRows], [LaidTopRows], [SetRows]; the desk's [TopRows]): every setting is a part's row on the card's generic rows
## ([PartRows]), and a note's Format block as the older rows wrote it opens to the same settings.
##
##   tests/run_boot_probe.sh tests/world/own_rows_check.gd 120
##
## - A Format block as the older rows wrote it - the desk's number, its cards' words, what is on it and what plays it (a letter,
##   a pop-up book, an episode at the desk); the Dispatch desk's number, its makes and its desk; the studio's makes, takes, words
##   and levels - opens to the same settings, read through the rows as the show and the Props card read them, the card's block
##   keeping them under its `parts` and never under the old keys. The control: the own rows' block keeps none of them and they
##   hold no store of their own (no `_knobs`).
## - Rows built alone (a test's) keep their format's generic rows under them, their block those rows'.
## - Nothing polls a frame: the desk's rows run no `_process`; the Dispatch desk's script is read once its rows are in the tree
##   (out of it, never) and then as the reading hands its words ([method LaidTopRows.set_script_text]) - the control: words
##   changed and not handed are still not read past the settle a poll of them waited.


func _ready() -> void:
	_run.call_deferred()


## A Format card opened on the note's Format block [param block] (no panel; a table show's where [param episodic]).
func _opened(block: Dictionary, episodic := false) -> Control:
	var card: Control = (load("res://src/show/format_card.gd") as GDScript).new({"reading": true, "blocks": {"format": block},
		"provides": ["episode"] if episodic else []})
	card.call("apply", block)
	return card


func _run() -> void:
	_desks()
	_dispatch()
	_studio()
	await _polls()
	get_node("/root/Director").call("reset_show")
	print("own_rows_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The desk's rows, a letter's, a pop-up book's and an episode's at the desk.
func _desks() -> void:
	print("-- the desk's rows")
	var old := {"seed": 42, "card_text": "Send letters to:", "things": ["mug", "pencil", "taper"],
		"makes": {"mug": {"kept": "test mug", "v": "f661b9742965fc4c"}}}
	for use: String in ["letter", "popup", "desk"]:
		var card := _opened(old.merged({"use": use}), use == "desk")
		var own: Control = card.call("own")
		var desk: TopRows = own.get("_top")
		var block: Dictionary = card.call("capture")
		var kept: Dictionary = (block.get("parts", {}) as Dictionary).get("desk_look", {})
		_ok(desk.top_seed() == 42 and desk.card_text() == "Send letters to:" and desk.things_on() == old["things"]
			and desk.kept_makes() == old["makes"] and kept.get("seed") == 42 and kept.get("things") == old["things"]
			and ["seed", "card_text", "things", "makes"].all(func(k: String) -> bool: return not block.has(k)),
			"%s: the older block reads the same through the desk's rows, kept under the parts and never the old keys (%s)"
				% [use, str(block)])
		var own_kept: Dictionary = own.call("capture") if own.has_method("capture") else {}
		_ok(["seed", "card_text", "things", "makes", "parts"].all(func(k: String) -> bool: return not own_kept.has(k))
			and desk.capture().is_empty() and desk.get("_knobs") == null and desk.parts() == card.get("_parts"),
			"control: %s's own rows keep nothing of the desk, its rows the card's (%s)" % [use, str(own_kept)])
		card.free()
	var alone := TopRows.new("letter", func() -> int: return 7)
	alone.apply(old)
	_ok(alone.top_seed() == 42 and alone.parts().get_parent() == alone
		and ((alone.capture().get("parts", {}) as Dictionary).get("desk_look", {}) as Dictionary).get("seed") == 42,
		"a desk built alone keeps its rows under it, its block theirs")
	alone.free()


## The Dispatch desk's rows.
func _dispatch() -> void:
	print("-- the Dispatch desk's rows")
	var old := {"use": "dispatch", "seed": 7, "things": {"mug": {"kept": "tin cup"}}, "desk": {"seed": 3, "base": "legs"}}
	var card := _opened(old)
	var own: LaidTopRows = card.call("own")
	var block: Dictionary = card.call("capture")
	var kept: Dictionary = (block.get("parts", {}) as Dictionary).get("dispatch", {})
	_ok(own.top_seed() == 7 and own.things() == old["things"] and own.part("desk").get("base") == "legs"
		and kept.get("seed") == 7 and not block.has("seed") and not block.has("things") and not block.has("desk"),
		"the older block reads the same through the desk's rows, kept under the parts and never the old keys (%s)" % str(block))
	_ok(own.capture().is_empty() and own.get("_knobs") == null and own.get("_seed_form") == null,
		"control: its own rows keep nothing of their own and draw no number")
	card.free()
	var alone := LaidTopRows.for_note({"format": "dispatch"})
	alone.apply(old)
	var rows: PartRows = alone.get("_parts_rows")
	_ok(alone.top_seed() == 7 and rows.get_parent() == alone and rows.drawn("dispatch", "seed")
		and alone.capture() == rows.capture(), "rows built alone keep their own generic rows, its number drawn there")
	alone.free()


## The studio's rows.
func _studio() -> void:
	print("-- the studio's rows")
	var old := {"use": "studio", "makes": {"camera": {"kept": "box camera"}}, "takes": {"3": 2}, "marks": {"3": "rub: fur"},
		"levels": {"all": {"db": -3.0, "muffle": 0.2}}}
	var card := _opened(old, true)
	var own: SetRows = card.call("own")
	var block: Dictionary = card.call("capture")
	var parts: Dictionary = block.get("parts", {})
	_ok(own.makes.make_of("camera") == {"kept": "box camera"} and own.sounds.level_of("") == {"db": -3.0, "muffle": 0.2}
		and (parts.get("hands", {}) as Dictionary).get("act_takes") == {"3": 2}
		and ["makes", "takes", "marks", "levels"].all(func(k: String) -> bool: return not block.has(k)),
		"the older block reads the same through the studio's rows, kept under the parts and never the old keys (%s)" % str(block))
	_ok(own.capture().is_empty() and own.get("_knobs") == null, "control: its own rows keep nothing of their own")
	card.free()


## Nothing polls a frame for a change.
func _polls() -> void:
	print("-- nothing polls")
	for path: String in ["res://src/world/episode_top_rows.gd", "res://src/world/top_rows.gd"]:
		var names: Array = (load(path) as GDScript).get_script_method_list().map(func(m: Dictionary) -> String: return m["name"])
		_ok(not names.has("_process"), "%s runs no frame of its own" % path.get_file())
	# (a panel whose script's box is the test's)
	var words := GDScript.new()
	words.source_code = "extends \"res://src/reading/reading_panel.gd\"\nvar box := TextEdit.new()\n" \
		+ "func source_box() -> TextEdit:\n\treturn box\n"
	words.reload()
	var ed: ReadingPanel = words.new()
	var text: TextEdit = ed.get("box")
	text.text = "Hello.\n<!-- ring: AISLE -->\nThere."
	var fmt := LaidTopRows.for_note({"format": "dispatch", "workspace": ed})
	fmt.set_script_text(text.text)
	_ok(Array(fmt.labels()).is_empty(), "a card out of the tree (a panel built by hand) reads nothing (%s)" % str(fmt.labels()))
	add_child(fmt)
	await _read(fmt)
	_ok(Array(fmt.labels()) == ["AISLE"], "read once its rows are up: the script's phones (%s)" % str(fmt.labels()))
	text.text = "Hello.\n<!-- ring: VAN -->\nThere."
	await get_tree().create_timer(1.6).timeout
	_ok(Array(fmt.labels()) == ["AISLE"], "control: words changed and not handed are not read, however long they rest")
	fmt.set_script_text(text.text)
	await _read(fmt)
	_ok(Array(fmt.labels()) == ["VAN"], "...and handed, they are read (%s)" % str(fmt.labels()))
	fmt.free()
	text.free()
	ed.free()


## Frames until [param fmt]'s read of its script has landed (a few hundred at most).
func _read(fmt: LaidTopRows) -> void:
	for i in 300:
		await get_tree().process_frame
		if int(fmt.get("_read_task")) < 0 and i > 1:
			return
