extends "res://tests/probe_case.gd"

## wordless_take_check - an episode nobody speaks in has a script, a reading and a take like any other's:
##
##   tests/run_boot_probe.sh tests/reading/wordless_take_check.gd 90
##
##   - its script ([method ScriptEdit.joined] with how long the plan says) is its moves with silence between them, all as long as
##     the plan says together, and the rests the moves take;
##   - that script's reading is stretches nobody speaks in, and no word;
##   - its take is rendered with no voice started, as long as that and the silence held at its ends, with a sidecar of no words.
##
## Control: the same moves with a word said after one of them have a reading with words in it.
##
##   - a passage written in it (by a hand or an agent) is in its script, the plan's silence no longer laid over the passages
##     (control: with every passage empty, the silence is).

const ROOT := "user://wordless_take_check"
const MINUTES := [0.1, 0.3]
const MOVES := [{"kind": "begin", "card": 0}, {"kind": "work", "card": 1}, {"kind": "work", "card": 2}]


func _ready() -> void:
	var root := ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(root)
	DirAccess.make_dir_recursive_absolute(root)
	var ep := Episode.new()
	var by := MarkedScript.of("table")
	var script := by.speakable(ScriptEdit.joined("table", MOVES, ep, false, [], MINUTES))
	var chunks: Array = ReadingPlan.make(script, "", {"reader": "Ana"})["chunks"]
	var long := 0.0
	var words := 0
	for c: Dictionary in chunks:
		long += float(c.get("still", 0.0))
		words += (c["words"] as Array).size()
	_ok(words == 0 and not chunks.is_empty() and long >= 12.0 and long < 18.0, "%d stretches, %.1f s, %d words: %s"
		% [chunks.size(), long, words, script.c_escape()])
	var spoken: Array = ReadingPlan.make(script + "\n\nHello there.", "", {"reader": "Ana"})["chunks"]
	_ok(spoken.any(func(c: Dictionary) -> bool: return not (c["words"] as Array).is_empty()), "CONTROL: with a word it has words")

	var dir := root.path_join("written")
	DirAccess.make_dir_recursive_absolute(dir)
	var written := Episode.at_dir(dir, "table")
	var said := MOVES.map(func(mv: Dictionary) -> Dictionary: return mv.merged({"say": "say:%d" % int(mv["card"])}))
	said[0]["say"] = "say:intro"
	var path_of := written.file_of("say:1")
	_ok(not path_of.is_empty(), "a passage's file is named (%s)" % path_of)
	var quiet := ScriptEdit.joined("table", said, written, false, [], MINUTES)
	_ok(quiet.contains("quiet:"), "THE CONTROL: every passage empty, the plan's silence is laid")
	Files.write_text(path_of, "<!-- speaker: Ana -->\nIs it good, or bad?\n")
	var kept := ScriptEdit.joined("table", said, written, false, [], MINUTES)
	_ok(kept.contains("Is it good, or bad?"), "a passage written is in the script: %s" % kept.c_escape())

	var ed := ReadingPanel.new()
	ed._build_panel()
	if ed._doc != null:
		ed._doc._sync = false
	ed.take_dir = ROOT
	var host := VoiceHost.new()
	add_child(host)
	ed._host = host
	ed.walk = Said.new(script)
	ed._cast._names = PackedStringArray([Manuscript.NARRATOR])
	ed._cast._slots = [ReadingPanel.SLOT_DEFAULTS.duplicate()]
	ed._cast._stash = {}
	ed._cast._order = PackedStringArray([Manuscript.NARRATOR])
	ed._cast.slot = 0
	# (a voice to be chosen, as the panel has with its host up; none is asked to speak)
	ed._cast.voice_pick.add_item("A voice")
	ed._cast.voice_pick.select(0)
	var path: String = await ed.render_take()
	_ok(not path.is_empty() and FileAccess.file_exists(path), "a take is made: \"%s\"" % path.get_file())
	if not path.is_empty():
		var side: Dictionary = Files.json(path.get_basename() + ".json")
		_ok((side["words"] as Array).is_empty(), "its sidecar has no words")
		var bytes := FileAccess.open(path, FileAccess.READ).get_length()
		_ok(bytes > 22050 * 2 * 11, "...and the take is as long as the silence is (%d bytes)" % bytes)
	ed.free()
	Files.remove_tree(root)
	print("wordless_take_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


class Said extends TextWalk:
	var text := ""

	func _init(t: String) -> void:
		text = t

	func body(_pulled: String) -> String:
		return text
