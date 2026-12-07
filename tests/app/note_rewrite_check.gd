extends "res://tests/probe_case.gd"

## note_rewrite_check - a note written once as a note keeps it now ([NoteRewrite]), on a made note, nothing on a disk.
##
##   tests/run_boot_probe.sh tests/app/note_rewrite_check.gd 90
##
## - The Environment's maps (`lights`, `flicker`, `heard`) are each thing's entry, gone from the block.
## - The desk's maps (`turns`, `places`, `sizes`) are each thing's on the desk; a thing no longer on it is dropped (control:
##   the one on it kept).
## - A studio's places, kept on the format's block before they were its set's, are each role's.
## - The note's own facets keep only what differs, an older shape read as it is now (`filters: {noir}` is `noir`), and the
##   camera's list as it was.
## - It is stamped with the first defaults, and written by FrontMatter it reads back whole as it was, its defaults dropped
##   from the text.
## - What it plays is told apart: a block read whole otherwise than before is said (control: the note as rewritten is not).
##
## A boot probe: the set's roles are its format's ([method SetPart.roles_of]).


func _ready() -> void:
	var ghost := {
		"voice": {"turn": 1.0, "hesitate": 1.5, "hesitate_on": true,
			"voices": {"Ann": (ReadingPanel.SLOT_DEFAULTS as Dictionary).merged({"speaker": 4}, true)}},
		"environment": {"elements": [], "lights": {"lamp": 0.6}, "flicker": {"lamp": 0.5}, "heard": {"radio": 0.25}},
		"format": {"use": "letter", "parts": {"desk_look": {"things": ["mug"], "turns": {"mug": 10.0, "gone": 20.0},
			"places": {"mug": [0.1, 0.2]}}}},
		"look": {"filters": {"noir": 0.3, "bloom": 0.0}, "subtitles": "word"},
		"bookends": {"intro": Facets.made("bookends", "intro"), "outro": 3.0},
		"camera": {"cameras": [{"kind": "dice"}]},
	}
	var now := NoteRewrite.rewritten(ghost)
	var things: Dictionary = now.get(Things.KEY, {})
	var env: Dictionary = now["environment"]
	_ok(not env.has("lights") and not env.has("flicker") and not env.has("heard"), "the Environment's maps are gone (%s)" % env)
	_ok(Defaults.same(things.get("lamp"), {"light": {"strength": 0.6, "flicker": 0.5}})
		and Defaults.same(things.get("radio"), {"heard": {"loudness": 0.25}}),
		"...each thing's entry instead (%s, %s)" % [things.get("lamp"), things.get("radio")])
	var mug: Variant = things.get("mug")
	_ok(mug is Dictionary and Defaults.same((mug as Dictionary).get("placed"), {"turn": 10.0, "at": [0.1, 0.2]}),
		"the desk's maps are each thing's on the desk (%s)" % str(mug))
	_ok(not things.has("gone"), "a thing no longer on the desk is dropped")
	var parts: Dictionary = (now["format"] as Dictionary).get("parts", {})
	var desk: Variant = parts.get("desk_look")
	_ok(desk is Dictionary and not (desk as Dictionary).has("turns") and not (desk as Dictionary).has("places"),
		"...and gone from the desk's part (%s)" % str(desk))
	var roles := SetPart.roles_of("studio")
	if roles.is_empty():
		_ok(false, "the studio's set names roles")
	else:
		var role := String(roles[0])
		var studio := NoteRewrite.rewritten({"format": {"use": "studio", "places": {role: {"x": 1.5}}}})
		var moved: Variant = (studio.get(Things.KEY, {}) as Dictionary).get(role)
		_ok(moved is Dictionary and float(((moved as Dictionary).get("moved", {}) as Dictionary).get("x", 0.0)) == 1.5
			and not (studio["format"] as Dictionary).has("places"),
			"a studio's places kept on its format's block are each role's (%s: %s)" % [role, str(moved)])
	_ok(Defaults.same(now["look"], {"noir": 0.3, "subtitles": "word"}) or Defaults.same(now["look"], {"noir": 0.3}),
		"the look keeps only what differs, read as it is now (%s)" % str(now["look"]))
	_ok(Defaults.same(now["bookends"], {"outro": 3.0}), "the bookends keep only what differs (%s)" % str(now["bookends"]))
	_ok(Defaults.same(now["camera"], {"cameras": [{"kind": "dice"}]}), "the camera's list as it was (%s)" % str(now["camera"]))
	_ok(String(now.get(Defaults.KEY, "")) == Defaults.current(), "stamped with the current defaults")
	var text := FrontMatter.put_block("Words.\n", now)
	var back := FrontMatter.read_block(text)
	_ok(bool(back.ok) and Defaults.same(back.data, Defaults.filled(now)), "written, it reads back whole as it was")
	_ok(not text.contains("hesitate_on") and not text.contains("vibrato") and text.contains("speaker: 4"),
		"...its defaults dropped from the text, what differs kept")
	_ok(NoteRewrite._plays_unlike(ghost, now).is_empty(), "CONTROL: the note as rewritten plays as it did")
	var off := now.duplicate(true)
	(off["voice"] as Dictionary)["turn"] = 2.0
	_ok(not NoteRewrite._plays_unlike(ghost, off).is_empty(), "a block read whole otherwise than before is said")
	print("note_rewrite_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	get_tree().quit(1 if _fails > 0 else 0)
