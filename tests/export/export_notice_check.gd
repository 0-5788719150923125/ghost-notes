extends SceneTree

## export_notice_check - what an export's show audit found reaches whoever made it, though nothing waits on it ([Exporter],
## [RenderAudit], [RowStatus]). It holds:
##
## - the render ended with findings: every finding is logged, a line each, the worst first, and the window asks for attention;
##   ended clean, it asks for none (the control);
## - a finding rides every line the export says after its render - an upload's ending line too - amber where the line would be
##   green; a clean audit leaves the line as it was (the control);
## - what is found is read from the findings, never the words: a thing named for cleaning is still a finding (the control: read by
##   its words, it was not);
## - a line saying how the export ended stays while the window is not looked at, counts down once it is, and the findings go with
##   it: a later line carries none.
##
##   godot --headless --path . --script tests/export/export_notice_check.gd

const DIR := "user://export_notice_check"


## The exporter, its window looked at or not as the test says, counting how often it asks for attention: made once the autoloads
## stand (the exporter names them), as export_status_check loads it.
const WATCHED := """extends "res://src/export/exporter.gd"
var seen := true
var asked := 0

func _window_seen() -> bool:
	return seen

func _ask_to_be_seen() -> void:
	if not seen:
		asked += 1
"""


var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var settings := root.get_node_or_null("Settings")
	if settings != null:
		settings.set("_read_only", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var found := {"audited": true, "frames": 900, "findings": [
		{"rule": "speed", "things": ["cleaning rag"], "at": 12.0, "worst": 1.7},
		{"rule": "through", "things": ["mug", "tablet"], "at": 40.0, "worst": 3.0}]}
	var clean := {"audited": true, "frames": 900, "findings": []}
	var found_path := _kept("found.json", found)
	var clean_path := _kept("clean.json", clean)
	# built by hand (the exporter's _ready would clear a live render's override.cfg), its frame kept off the Export button
	var watched := GDScript.new()
	watched.source_code = WATCHED
	watched.reload()
	var ex: Variant = watched.new()
	ex._build_ui()
	ex.suppressed = true
	ex.seen = false
	ex._audit_ended(found_path)
	var logged := String(StatusLog._last.get("export audit", ""))
	var lines := logged.split("\n", false)
	_ok(lines.size() == 2 and lines[0].begins_with("⚠ Through") and lines[1].contains("cleaning rag") and ex.asked == 1,
		"ended with findings: each logged, the worst first, and the window asks for attention (%s)" % logged.replace("\n", " | "))
	var calm: Variant = watched.new()
	calm._build_ui()
	calm.seen = false
	calm._audit_ended(clean_path)
	_ok(calm.asked == 0 and String(StatusLog._last.get("export audit", "")).begins_with("Show audit: clean"),
		"the control: ended clean, it asks for nothing and says clean")
	# rides every later line
	ex._set_status("✓  Uploaded  https://example.invalid/v", ex.SAID_DONE)
	var up: String = ex._status.text
	_ok(up.begins_with("✓  Uploaded") and up.contains("Show audit: 2 found") and up.contains("cleaning rag")
		and ex._status.get_theme_color("font_color") == ex.SAID_FOUND
			and String(StatusLog._last.get("export", "")).contains("2 found"),
		"an upload's ending line carries the findings, amber, and is logged: %s" % up.replace("\n", " | "))
	calm._set_status("✓  Uploaded  https://example.invalid/v", calm.SAID_DONE)
	_ok(not calm._status.text.contains("Show audit") and calm._status.get_theme_color("font_color") == calm.SAID_DONE,
		"the control: after a clean audit the line is as it was, green")
	# read from the findings, not the words
	var said: String = ex._audit_said
	var by_words: bool = said.begins_with("Show audit: ") and not said.contains("clean")
	_ok(ex._audit_found() and not by_words,
		"a thing named for cleaning is still a finding (control: read by its words, it was not)")
	# stays until looked at, and the findings go with it
	ex._state = "done"
	ex._done_t = 0.5
	for i in 5:
		ex._process(0.25)
	var held: bool = ex._state == "done" and ex._status.visible
	ex.seen = true
	for i in 5:
		ex._process(0.25)
	var gone: bool = ex._state == "idle" and not ex._status.visible and not ex._audit_found()
	ex._set_status("✓  Signed in to YouTube as someone", ex.SAID_DONE)
	_ok(held and gone and not ex._status.text.contains("Show audit"),
		"the ending line stays while the window is not looked at, goes once it is, and takes the findings with it")
	ex.free()
	calm.free()
	for f in DirAccess.get_files_at(ProjectSettings.globalize_path(DIR)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR).path_join(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("export_notice_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## [param found] kept as a render keeps its audit, at [param name] in the test's folder; its path.
func _kept(name: String, found: Dictionary) -> String:
	var path := ProjectSettings.globalize_path(DIR).path_join(name)
	Files.write_json(path, found)
	return path
