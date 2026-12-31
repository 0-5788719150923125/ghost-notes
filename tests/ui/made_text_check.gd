extends SceneTree

## made_text_check - the words one step of an episode made, read and edited in a window of their own ([MadeText]), in a show
## unlike any of data/pipelines/ (tests/fixtures/pipelines/two_voices.json): a caller's turn, whose row says nothing of how it is
## edited. It holds:
##
## - the window shows the step's words as they stand, says nothing of its own where the row says nothing, and offers no marks of a
##   show's (control: one opened with a show's marks offers them);
## - words changed are the step's, written as they are, never locked, and nothing made from them goes stale (control: the answer,
##   which no one changed, stays as it was).
##
##   godot --headless --path . --script tests/ui/made_text_check.gd

const ROOT := "user://made_text_check"
const FILE := "res://tests/fixtures/pipelines/two_voices"
var _fails := 0
var _checks := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Rules.hold("fixture/two_voices", FileAccess.get_file_as_string(FILE + ".md"))
	var of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	Pipeline._held["two_voices"] = Pipeline.new(Schema.filled(of, Pipeline.SCHEMA), "two_voices")
	Files.remove_tree(ROOT)
	var ep := Episode.at_dir(ProjectSettings.globalize_path(ROOT.path_join("show").path_join("7")), "two_voices")
	DirAccess.make_dir_recursive_absolute(ep.dir)
	var maker := ShowProducer.new(ep, {"title": "Long Distance", "turns": 2, "voices": ["Ada", "Bo"]})
	ep.given = {"turns": 2}
	for step: String in ["caller:1", "answerer:1"]:
		ep.write_text(step, "I am out past the last lamp." if step == "caller:1" else "You are closer than you think.")
		ep.note_made(step, "test")
	var w := MadeText.new()
	w.episode = ep
	w.producer = maker
	w.step = "caller:1"
	w._text.text = w._readable()
	w._hint.text = w._row_says("hint")
	w._ask.tooltip_text = w._row_says("ask")
	w._quiet.took(w._text.text)
	w._base = w._text.text
	_ok(w._text.text == "I am out past the last lamp." and w._hint.text.is_empty() and w._ask.tooltip_text.is_empty(),
		"the turn as it stands, and nothing said its row does not say: %s" % w._hint.text)
	var shown := MadeText.new("script")
	var marks := func(of_window: MadeText) -> int: return of_window._palette.find_children("*", "Button", true, false).size()
	_ok(int(marks.call(shown)) > int(marks.call(w)), "no show's marks are offered (control: a show's are: %d, %d)"
		% [marks.call(w), marks.call(shown)])
	w._text.text = "I am out past the last lamp, and it is raining."
	_ok(w._quiet.flush() and ep.read_text("caller:1") == "I am out past the last lamp, and it is raining.",
		"words changed are the step's")
	_ok(not ep.kept("caller:1") and not ep.stale("answerer:1") and ep.read_text("answerer:1") == "You are closer than you think.",
		"...never locked, and nothing made from them stale (control: the answer as it was)")
	_help_stands_still(shown._palette)
	w.free()
	shown.free()
	Pipeline._held.erase("two_voices")
	Rules.clear()
	Files.remove_tree(ROOT)
	print("made_text_check: %s" % ("ALL OK" if _fails == 0 else "%d of %d FAILED" % [_fails, _checks]))
	quit(1 if _fails > 0 else 0)


# What a mark does is told in the same room whichever is pointed at, and all of it fits there or scrolls.
func _help_stands_still(p: MarkPalette) -> void:
	p.size = Vector2(300, 900)
	p._explain("quiet")
	p._fit()
	var tall := p._help_box.custom_minimum_size.y
	var long := ""
	for k in ScriptMarks.for_mode("script"):
		p._explain(k)
		if p._told(k).length() > long.length():
			long = p._told(k)
		if p._help_box.get_combined_minimum_size().y != tall:
			_ok(false, "pointing at %s changes the room it is told in: %.1f, %.1f"
				% [k, p._help_box.get_combined_minimum_size().y, tall])
	var needs := p._help.get_theme_font("font").get_multiline_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, 300,
		MarkPalette.HELP_SIZE).y
	_ok(tall >= minf(needs, p.size.y * MarkPalette.HELP_MOST) - 1.0 and tall <= p.size.y * MarkPalette.HELP_MOST + 1.0,
		"the room is as tall as the longest needs, at most so much of the list: %.0f for %.0f" % [tall, needs])
	print("  told in %.0f of %.0f, the longest needs %.0f" % [tall, p.size.y, needs])
	p.size = Vector2(540, 900)
	p._fit()
	_ok(p._help_box.custom_minimum_size.y < tall, "CONTROL: it is another where the list is wider")


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("  FAIL: ", what)
