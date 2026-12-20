extends Window
class_name GoogleSetup

## GoogleSetup - the Google client an upload needs, made by the person in three steps: Google's page for each opened in ghost's
## browser ([Browsing]), and the file it hands out found as it lands in the downloads folder.
##
##   setup.begin()             # up, with nothing found yet
##   setup.kept                # a client was imported: its key ([method YouTube.client_key])
##   setup.sign_in             # the last step pressed
##   setup.file_asked          # the person has the file already, and wants to pick it ([method take] is handed it)
##
## GHOST OPENS PAGES AND READS ONE FILE. Nothing is pressed or read in the person's Google account for them. What is looked at in
## the downloads folder is JSON no bigger than [constant MOST], written since [method begin], and only while this is up; what is
## no Google client is passed by, and the file stays where it is.
##
## The client is made in Google's Personal mode: for the account that made it alone, with no consent screen to fill, no test
## users, and a sign-in that does not lapse after a week. A client made the long way is imported just the same.
##
## Test: tests/export/google_setup_check.gd.

signal kept(key: String)
signal sign_in
signal file_asked

const YouTube := preload("res://src/export/youtube.gd")
const CLIENT_PAGE := "https://console.cloud.google.com/auth/overview/personal"
const API_PAGE := "https://console.cloud.google.com/apis/library/youtube.googleapis.com"
## Seconds between looks at the downloads folder.
const LOOK_S := 1.0
const MOST := 16384

## Where a browser puts what it downloads; a test's own.
static var downloads := ""

## The client imported here, {} until there is one.
var client := {}

var _since := 0.0
var _left := 0.0
var _looking := false
var _passed := {}               # files that were no client, as "path:time": each read once
var _said: Label
var _opens: Array[Button] = []


func _init() -> void:
	title = "Set up YouTube uploads"
	visible = false
	transient = true
	min_size = Vector2i(560, 380)
	close_requested.connect(hide)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	bg.add_child(margin)
	var col := Controls.column(14)
	margin.add_child(col)
	col.add_child(Controls.words("YouTube takes uploads from an app through a key of your own. It is free, and made once."))
	_step(col, "1", "Make the key, signed in to the Google account that owns your channel. Pick Desktop app, agree and continue, "
		+ "then press Download JSON.", "Open Google", func() -> void: _open(CLIENT_PAGE))
	_step(col, "2", "Switch YouTube on for it: press Enable.", "Open Google", func() -> void: _open(api_page()))
	_step(col, "3", "Sign in, and choose your channel.", "Sign in", func() -> void:
		hide()
		sign_in.emit())
	_said = Controls.words("")
	_said.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_said)
	var foot := Controls.row(6)
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	foot.add_child(Controls.button("I have the file…",
		"Import a key made before: a \"Desktop app\" OAuth client's JSON from Google Cloud.",
		func() -> void: file_asked.emit()))
	foot.add_child(Controls.button("Close", "", hide))


func _step(col: VBoxContainer, number: String, words: String, does: String, act: Callable) -> void:
	var row := Controls.row(12)
	col.add_child(row)
	row.add_child(Controls.label(number, 20))
	var said := Controls.words(words)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(said)
	var b := Controls.button(does, "", act)
	b.custom_minimum_size.x = 120.0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	_opens.append(b)


## Up, waiting for a new client's file.
func begin() -> void:
	client = {}
	_passed = {}
	_since = floorf(Time.get_unix_time_from_system())
	_left = 0.0
	_show()
	if is_inside_tree():
		popup_centered(Vector2i(640, 400))


## The page that switches YouTube on, for the client's own project where it is known.
func api_page() -> String:
	var project := String(client.get("project_id", ""))
	return API_PAGE if project.is_empty() else API_PAGE + "?project=" + project.uri_encode()


func _open(url: String) -> void:
	var why := Browsing.open(url)
	if not why.is_empty():
		_said.text = "⚠  %s. The page is %s" % [why, url]


func _process(delta: float) -> void:
	if not visible or not client.is_empty() or _looking:
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = LOOK_S
	_looking = true
	var dir := downloads if not downloads.is_empty() else OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	var got: Dictionary = await Workers.away(found_in.bind(dir, _since, _passed.duplicate()), "a Google client's file", {})
	_looking = false
	for k: Variant in got.get("passed", []):
		_passed[k] = true
	if visible and client.is_empty() and not String(got.get("path", "")).is_empty():
		take(got["path"])


## The client's file in [param dir] written since [param since], as `path`, with the files that are none as `passed` (those
## already in [param passed] are not read again).
static func found_in(dir: String, since: float, passed: Dictionary) -> Dictionary:
	var none: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir):
		return {"path": "", "passed": none}
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() != "json":
			continue
		var path := dir.path_join(f)
		var when := FileAccess.get_modified_time(path)
		var known := "%s:%d" % [path, when]
		if when < since or passed.has(known) or FileAccess.get_size(path) > MOST:
			continue
		if not YouTube.parse_client(FileAccess.get_file_as_string(path)).has("error"):
			return {"path": path, "passed": none}
		none.append(known)
	return {"path": "", "passed": none}


## Import the client file at [param path]: "" on success, else why not, said here too.
func take(path: String) -> String:
	var err: String = YouTube.import_client(path)
	if not err.is_empty():
		_said.text = "⚠  " + err
		return err
	client = YouTube.client()
	_show()
	kept.emit(YouTube.client_key(String(client["client_id"])))
	return ""


func _show() -> void:
	var has := not client.is_empty()
	_opens[2].disabled = not has
	_said.text = "Step 1's file is picked up by itself once it is downloaded." if not has else \
		"✓  Key kept, for %s. The downloaded file is no longer needed." % YouTube.client_name(client)
