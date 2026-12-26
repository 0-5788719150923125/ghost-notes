extends PanelContainer
class_name DepsPanel

## DepsPanel - the Setup panel above the bottom-right row, behind its wrench (Chrome): what ghost runs on.
##
## ghost runs on things it does not draw itself: FFmpeg for video, a Python and its per-feature
## environments for the voice, the trackers, URL import and page capture. ghost installs and updates them
## itself; this panel shows what is there, what version, what is downloading and how far along, and why
## something failed. The few things that stay the machine's own (Linux utilities, the AI CLIs) are listed
## with the command that installs them.
##
## It renders [Deps] and [Provision] and adds nothing of its own, so it cannot drift from the code that
## launches things: every row comes from the resolver [Subprocess] uses, every progress bar from the
## running job.
##
## A full [method Deps.report] runs one `--version` per installed program (a few hundred milliseconds, cold),
## so it runs on a [Thread] and the panel says "checking…" until the results land; it runs again when a job
## finishes. Progress between those comes from the Provisioner's signals.
##
## The backup is its first row, red until the history goes somewhere besides this machine. The wrench's light says nothing of it:
## a backup is the person's to want.

const COL_OK := Color(0.44, 0.84, 0.56)
const COL_BAD := Color(1.0, 0.50, 0.42)
const COL_RUN := Color(0.45, 0.66, 1.0)
const COL_IDLE := Color(0.40, 0.46, 0.56)
const COL_TEXT := Color(0.70, 0.78, 0.90)
const COL_DIM := Color(0.50, 0.57, 0.68)

const GROUPS := ["kept current by Ghost Notes", "built the first time a feature needs it",
	"from this machine"]

## A probe has landed: [Deps]' answers are fresh. A note's "+" grays what needs an agent off them as its
## menu opens, so a rescan after installing an agent CLI lights that component up.
signal probed
## The one-line state changed ([method state_line], [method state_color]) - the row's wrench shows it.
signal state_changed
## A probe found something a feature needs missing or failed: Chrome opens the panel without remembering
## that as the user's choice.
signal problem_found

var _rows: Array = []
var _thread: Thread
var _list: VBoxContainer
var _body: VBoxContainer
var _title: Label
var _detail: VBoxContainer
var _detail_text: Label
var _detail_link: LinkButton
var _retry: Button
var _checked: Label
var _check_now: Button
var _app_update: AppUpdate
var _app_version: Label
var _app_action: Button
var _kept := {}                  # the backup's row: {button, glyph, name, value} ([method _strip])
var _open_key := ""
var _ui := {}                    # key -> {button, glyph, name, value, bar}
var _reprobe := false            # a job finished while a probe was running
var _tick := 0.0


func _ready() -> void:
	_build_ui()
	_app_update = AppUpdate.new()
	_app_update.changed.connect(_refresh_app_update)
	add_child(_app_update)
	_refresh_app_update()
	var agent := Provision.agent()
	if agent != null:
		agent.connect("changed", _on_changed)
		agent.connect("finished", _on_finished)
	visibility_changed.connect(_on_shown)
	_start_probe()


## A probe in flight owns a thread, and Godot is loud about one still joinable at free time; a probe built
## without a Chrome (a test) can be freed while a cold probe is still running.
func _exit_tree() -> void:
	_join()
	HistoryBackup.hearers.erase(_on_backup)


func _join() -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


# --- layout ------------------------------------------------------------------

func _build_ui() -> void:
	#Pinned to the bottom-right corner and grown up-left, so the panel's height can change without moving
	#its corner. The grow directions are set explicitly because the preset leaves GROW_DIRECTION_END, which
	#sends a minimum-size-driven panel off-screen.
	#The corner belongs to the shared toggle row (assistant, console): the panel stands on top of it, right
	#edges aligned, rather than pushing it up.
	anchor_left = 1.0
	anchor_top = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -Shell.ROW_MARGIN
	offset_top = -Shell.ROW_TOP - 8
	offset_right = -Shell.ROW_MARGIN
	offset_bottom = -Shell.ROW_TOP - 8
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(360, 0)
	#Own panel style: the notes list is nearly black and the default StyleBoxFlat reads as a modal dialog.
	var sb := Controls.box(Color(0.07, 0.08, 0.11, 0.92), 6, Color(0.18, 0.21, 0.27), 1)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)

	var col := Controls.column(4)
	add_child(col)
	Accessibility.place(self, null)
	col.layout_direction = Control.LAYOUT_DIRECTION_LTR

	#--- header: the state, and the two actions on the right (the row's wrench opens and closes the whole panel).
	var head := Controls.row(6)
	col.add_child(head)

	var toggle := Control.new()
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.tooltip_text = "What Ghost Notes runs on, and what it is installing."
	head.add_child(toggle)

	_title = Label.new()
	_title.text = "Setup"
	_title.add_theme_font_size_override("font_size", 13)
	_title.add_theme_color_override("font_color", COL_TEXT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	#Clipped: the summary is a list of names and a long one would draw over the buttons beside it.
	_title.clip_text = true
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toggle.add_child(_title)
	#The button must be tall enough for a label it does not measure.
	toggle.custom_minimum_size = Vector2(0, 20)

	#Words, not glyphs: a six-letter word reads everywhere.
	head.add_child(_action_button("rescan", "Look again - for after installing something", _rescan))
	head.add_child(_action_button("copy", "Copy the whole report as text, for a bug report",
		_copy_report))

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 2)
	col.add_child(_body)

	_body.add_child(HSeparator.new())

	_kept = _strip("Backup", "", func() -> void: _backup().call(&"open_over", self))
	_style_row(_kept["button"] as Button, false)
	(_kept["button"] as Button).visible = _can_back_up()
	_body.add_child(_kept["button"] as Button)
	_say_kept()
	HistoryBackup.hearers.append(_on_backup)

	#Say the rows can be clicked: the detail pane holds a failure's reason and an install command.
	var hint := Controls.words("Ghost Notes installs and updates these itself. Click one for what it does.", 10)
	hint.custom_minimum_size = Vector2(336, 0)
	hint.add_theme_color_override("font_color", COL_IDLE)
	_body.add_child(hint)
	var app_row := Controls.row(8)
	_body.add_child(app_row)
	_app_version = Label.new()
	_app_version.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_app_version.clip_text = true
	_app_version.add_theme_font_size_override("font_size", 11)
	_app_version.add_theme_color_override("font_color", COL_TEXT)
	app_row.add_child(_app_version)
	_app_action = _action_button("check app", "Check GitHub for a newer Ghost Notes build", _on_app_action)
	app_row.add_child(_app_action)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 1)
	_body.add_child(_list)

	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 3)
	_detail.visible = false
	_body.add_child(_detail)

	_detail.add_child(HSeparator.new())

	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(336, 0)
	_detail_text.add_theme_font_size_override("font_size", 11)
	_detail_text.add_theme_color_override("font_color", COL_DIM)
	_detail.add_child(_detail_text)

	var links := Controls.row(10)
	_detail.add_child(links)
	_retry = _action_button("retry", "Try the install again now", _on_retry)
	_retry.add_theme_color_override("font_color", COL_RUN)
	links.add_child(_retry)
	_detail_link = LinkButton.new()
	_detail_link.focus_mode = Control.FOCUS_NONE
	_detail_link.add_theme_font_size_override("font_size", 11)
	_detail_link.add_theme_color_override("font_color", Color(0.50, 0.70, 1.0))
	_detail_link.pressed.connect(_open_link)
	links.add_child(_detail_link)

	# --- how the interface is turned to the person at it
	_body.add_child(HSeparator.new())
	_body.add_child(_accessibility())

	# --- footer: the update policy, where the reader of the list would look for it.
	_body.add_child(HSeparator.new())
	var foot := Controls.row(6)
	_body.add_child(foot)
	var auto := CheckBox.new()
	auto.text = "keep up to date"
	auto.focus_mode = Control.FOCUS_NONE
	auto.tooltip_text = "Automatically check for new app builds and dependency releases."
	auto.add_theme_font_size_override("font_size", 10)
	auto.add_theme_color_override("font_color", COL_DIM)
	Settings.bind(auto, "deps", "auto_update", true, [], func(on: Variant) -> void:
		if bool(on) and _app_update != null:
			_app_update.check_now())
	foot.add_child(auto)
	_checked = Label.new()
	_checked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_checked.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_checked.add_theme_font_size_override("font_size", 10)
	_checked.add_theme_color_override("font_color", COL_IDLE)
	foot.add_child(_checked)
	_check_now = _action_button("check now", "Look for newer releases of everything installed",
		_on_check_now)
	foot.add_child(_check_now)

	_placeholder("checking…")
	_refresh_footer()


## The two choices of [Accessibility], a row each under its name.
func _accessibility() -> Control:
	var box := Controls.column(3)
	var heading := Controls.label("Accessibility", 11)
	heading.add_theme_color_override("font_color", COL_TEXT)
	box.add_child(heading)
	for of: Array in [["Controls", Accessibility.HAND, Accessibility.HANDS],
		["Reading", Accessibility.READING, Accessibility.READINGS]]:
		var rows: Dictionary = of[2]
		var row := Controls.row(8)
		box.add_child(row)
		var what := Controls.label(String(of[0]), 11)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.add_theme_color_override("font_color", COL_DIM)
		row.add_child(what)
		var pick := OptionButton.new()
		pick.focus_mode = Control.FOCUS_NONE
		pick.add_theme_font_size_override("font_size", 11)
		for k: String in rows:
			pick.add_item(Registry.label(rows, k))
			pick.set_item_tooltip(pick.item_count - 1, Registry.blurb(rows, k))
		pick.tooltip_text = "\n\n".join(PackedStringArray(rows.keys().map(
			func(k: String) -> String: return "%s: %s" % [Registry.label(rows, k), Registry.blurb(rows, k)])))
		Settings.bind(pick, Accessibility.SECTION, String(of[1]), "right", rows.keys())
		row.add_child(pick)
	return box


func _action_button(label: String, tip: String, action: Callable) -> Button:
	var b := Controls.button(label, tip, action)
	b.flat = true
	b.custom_minimum_size = Vector2(0, 20)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", COL_DIM)
	return b


func _placeholder(text: String) -> void:
	for c in _list.get_children():
		c.queue_free()
	_ui = {}
	var l := Controls.label(text, 11)
	l.add_theme_color_override("font_color", COL_DIM)
	_list.add_child(l)


func _open_link() -> void:
	if not _detail_link.text.is_empty():
		OS.shell_open(_detail_link.text)


# --- the probe ---------------------------------------------------------------

func _start_probe() -> void:
	if _thread != null and _thread.is_alive():
		_reprobe = true
		return
	_join()
	if _rows.is_empty():
		_placeholder("checking…")
	_thread = Thread.new()
	#`Deps.report` only reads the filesystem and spawns short-lived `--version` processes; nothing it
	#touches is a Godot resource, so no main-thread hop is needed until the results come back.
	_thread.start(_probe_worker.bind(is_visible_in_tree()))


## [param shown]: the panel is open, so the xvfb-run row is checked by starting a render on it (Exporter.display_check, a few
## seconds, once a session) - never at launch, where nobody is looking and a second ghost would boot on every start.
func _probe_worker(shown: bool) -> void:
	var rows := Deps.report()
	Exporter.mark_display(rows, shown)
	_apply.call_deferred(rows)


## Opened: the xvfb-run row is checked if it has not been this session ([method _probe_worker]).
func _on_shown() -> void:
	_say_kept()
	if not is_visible_in_tree() or not Exporter.display_known().is_empty():
		return
	# (no row yet: the launch probe is still out, and is asked again behind it)
	var x := _row("xvfb")
	if x.is_empty() or bool(x.get("found", false)) or bool(x.get("broken", false)):
		_start_probe()


## Whether a history is kept on this machine, so there is one to back up: where git runs.
static func _can_back_up() -> bool:
	return Provision.unsupported("git").is_empty()


func _on_backup() -> void:
	_say_kept()
	_refresh_title()


## The Backup window's script, compiled as it is first asked: this panel is there before the home screen is.
static func _backup() -> GDScript:
	return load("res://src/ui/backup_window.gd") as GDScript


## The backup's row: red until it is set up, and again when the last one did not go; its tooltip says the rest
## ([method BackupWindow.line]).
func _say_kept() -> void:
	var glyph := "●"
	var tint := COL_OK
	var value := "backed up"
	if not History.fault.is_empty() and Git.ready():
		glyph = "▲"
		tint = COL_BAD
		value = "no history kept"
	elif HistoryBackup.destination().is_empty():
		tint = COL_BAD
		value = "not set up"
	elif not HistoryBackup.fault.is_empty():
		glyph = "▲"
		tint = COL_BAD
		value = "not sent"
	(_kept["glyph"] as Label).text = glyph
	(_kept["glyph"] as Label).add_theme_color_override("font_color", tint)
	(_kept["value"] as Label).text = value
	(_kept["value"] as Label).add_theme_color_override("font_color", COL_DIM if tint == COL_OK else tint)
	if not is_visible_in_tree():
		return
	var line: String = await _backup().call(&"line")
	(_kept["button"] as Button).tooltip_text = line + "\n\n" + String(_backup().get_script_constant_map()["TIP"])
	if (_kept["value"] as Label).text == "backed up" and line.ends_with(" to send."):
		(_kept["value"] as Label).text = line.trim_suffix(".")


func _apply(rows: Array) -> void:
	_join()
	_rows = rows
	_render()
	probed.emit()
	#Something a feature needs that is missing or failed overrides a remembered close.
	if not _problem().is_empty():
		problem_found.emit()
	if _reprobe:
		_reprobe = false
		_start_probe()


func _rescan() -> void:
	Deps.forget_all()
	Exporter.forget_display()
	var agent := Provision.agent()
	if agent != null:
		agent.call("forget")
	_start_probe()


func _copy_report() -> void:
	DisplayServer.clipboard_set(Deps.format_report(_rows))
	_title.text = "Setup  · copied"
	get_tree().create_timer(1.5).timeout.connect(_refresh_title)


# --- live progress -------------------------------------------------------------

func _on_changed(key: String) -> void:
	if key.is_empty():
		_refresh_footer()
		return
	_live(key)
	_refresh_title()
	if key == _open_key:
		_fill_detail(key)
	set_process(not Provision.active().is_empty())


func _on_finished(_key: String, _ok: bool, _message: String) -> void:
	_start_probe()


func _process(dt: float) -> void:
	#A running job's line carries its elapsed time, which moves even when the job says nothing.
	_tick += dt
	if _tick < 0.5:
		return
	_tick = 0.0
	var running := Provision.active()
	for key in running:
		_live(key)
	_refresh_title()
	if running.is_empty():
		set_process(false)


## Paint one row from what is on disk and what its job is doing right now.
func _live(key: String) -> void:
	var ui: Dictionary = _ui.get(key, {})
	if ui.is_empty():
		return
	var r := _row(key)
	var s := Provision.state(key)
	var found := bool(r.get("found", false))
	#Only what the user has to install is a problem while absent. What ghost installs is not there yet: gray
	#until downloading (blue) or failed (red).
	var yours := Deps.group_of(r) == 2 and int(r.get("tier", Deps.TIER_EXTRA)) == Deps.TIER_FEATURE
	var glyph := "●" if found else ("▲" if yours else "○")
	var tint := COL_OK if found else (COL_BAD if yours else COL_IDLE)
	var value := String(r.get("version", ""))
	if value.is_empty():
		value = String(r.get("note", "not found"))
	var bar: ProgressBar = ui["bar"]
	if bool(s.get("running", false)):
		glyph = "◌"
		tint = COL_RUN
		var f := float(s.get("fraction", -1.0))
		value = String(s.get("phase", "working"))
		if f >= 0.0:
		#The number first: the column clips from the right, and the percent is the part that moves.
			value = "%d%% · %s" % [int(f * 100.0), value]
		bar.visible = true
		bar.indeterminate = f < 0.0
		if f >= 0.0:
			bar.value = f * 100.0
	else:
		bar.visible = false
		if s.has("error") and not found:
			glyph = "▲"
			tint = COL_BAD
			value = "failed - click for why"
		elif bool(r.get("broken", false)):
			#installed, and checked by using it: it does not work (Exporter.mark_display)
			glyph = "▲"
			tint = COL_BAD
			value = String(r.get("note", "not working"))
	(ui["glyph"] as Label).text = glyph
	(ui["glyph"] as Label).add_theme_color_override("font_color", tint)
	(ui["name"] as Label).add_theme_color_override("font_color", COL_TEXT if found else COL_DIM)
	(ui["value"] as Label).text = value
	(ui["value"] as Label).add_theme_color_override("font_color",
		COL_DIM if found and not bool(s.get("running", false)) else tint)


func _row(key: String) -> Dictionary:
	for r: Dictionary in _rows:
		if String(r.get("key", "")) == key:
			return r
	return {}


# --- rendering ---------------------------------------------------------------

func _render() -> void:
	for c in _list.get_children():
		c.queue_free()
	_ui = {}
	var group := -1
	for r: Dictionary in _rows:
		var g := Deps.group_of(r)
		if g != group:
			group = g
			_list.add_child(_group_label(GROUPS[g]))
		_list.add_child(_row_widget(r))
		_live(String(r.get("key", "")))
	_refresh_title()
	if not _open_key.is_empty():
		_fill_detail(_open_key)
	set_process(not Provision.active().is_empty())


func _group_label(text: String) -> Control:
	var box := Controls.column(2)
	if _list.get_child_count() > 0:
		box.add_child(HSeparator.new())
	var l := Controls.label(text, 10)
	l.add_theme_color_override("font_color", COL_IDLE)
	box.add_child(l)
	return box


## The one-line state for the header, in order of what the reader most needs: a failure, something a
## feature needs that is missing, an install in progress, all well.
func _problem() -> String:
	if not History.fault.is_empty() and Git.ready():
		return "history not kept"
	if not HistoryBackup.fault.is_empty():
		return "backup not sent"
	for r: Dictionary in _rows:
		var key := String(r.get("key", ""))
		var s := Provision.state(key)
		if s.has("error") and not bool(s.get("running", false)) and not bool(r.get("found", false)) \
				and Provision.unsupported(key).is_empty():
			return "%s failed" % String(r.get("name", key))
	for r: Dictionary in _rows:
		if bool(r.get("broken", false)):
			return "%s: %s" % [String(r.get("name", "?")), String(r.get("note", "not working"))]
	var missing := PackedStringArray()
	for r: Dictionary in _rows:
		if Deps.group_of(r) == 2 and int(r.get("tier", Deps.TIER_EXTRA)) == Deps.TIER_FEATURE \
				and not bool(r.get("found", false)):
			missing.append(String(r.get("name", "?")))
	if not missing.is_empty():
		return "missing: " + ", ".join(missing)
	return ""


## How many of the things ghost installs at launch are not there yet (and not failing).
func _pending() -> int:
	var n := 0
	for r: Dictionary in _rows:
		if Deps.group_of(r) == 0 and not bool(r.get("found", false)) \
				and Provision.unsupported(String(r.get("key", ""))).is_empty():
			n += 1
	return n


func _refresh_title() -> void:
	var running := Provision.active()
	var problem := _problem()
	if _rows.is_empty():
		_title.text = "Setup"
		_title.add_theme_color_override("font_color", COL_TEXT)
	elif not running.is_empty():
		var s := Provision.state(running[0])
		var name := String(Deps.entry(running[0]).get("name", running[0]))
		var f := float(s.get("fraction", -1.0))
		_title.text = "Setup  ·  %s %s%s" % [
			"updating" if String(s.get("action", "")) == "update" else "installing", name,
			("  %d%%" % int(f * 100.0)) if f >= 0.0 else ""]
		if running.size() > 1:
			_title.text += "  +%d" % (running.size() - 1)
		_title.add_theme_color_override("font_color", COL_RUN)
	elif not problem.is_empty():
		_title.text = "Setup  ·  " + problem
		_title.add_theme_color_override("font_color", COL_BAD)
	elif _app_update != null and _app_update.update_ready:
		_title.text = "Setup  ·  app update ready"
		_title.add_theme_color_override("font_color", COL_RUN)
	elif _pending() > 0:
		_title.text = "Setup  ·  %d to download" % _pending()
		_title.add_theme_color_override("font_color", COL_DIM)
	else:
		_title.text = "Setup  ·  all present"
		_title.add_theme_color_override("font_color", COL_OK)
	state_changed.emit()


func _refresh_app_update() -> void:
	if _app_update == null or _app_version == null:
		return
	_app_version.text = "Ghost Notes  ·  " + _app_update.status
	_app_action.visible = _app_update.enabled
	_app_action.text = "restart" if _app_update.update_ready else "check app"
	_app_action.tooltip_text = "Restart to install the verified update" if _app_update.update_ready \
		else "Check GitHub for a newer Ghost Notes build"
	_refresh_title()


func _on_app_action() -> void:
	if _app_update.update_ready:
		_app_update.restart_now()
	else:
		_app_update.check_now()


## The panel's state in one line - the row's wrench tooltip.
func state_line() -> String:
	return _title.text if _title != null else "Setup"


## ...and its color: the light on the wrench.
func state_color() -> Color:
	return _title.get_theme_color("font_color") if _title != null else COL_IDLE


func _refresh_footer() -> void:
	if _checked == null:
		return
	var agent := Provision.agent()
	var busy := agent != null and bool(agent.call("checking"))
	_check_now.disabled = busy or agent == null or not bool(agent.call("enabled"))
	if busy:
		_checked.text = "checking for updates…"
		return
	var at := int(agent.call("last_checked")) if agent != null else 0
	if at <= 0:
		_checked.text = "never checked"
		return
	var ago := int(Time.get_unix_time_from_system()) - at
	_checked.text = "checked " + ("just now" if ago < 120 else "%d min ago" % (ago / 60)
		if ago < 7200 else "%d h ago" % (ago / 3600) if ago < 172800 else "%d days ago" % (ago / 86400))


func _on_check_now() -> void:
	var agent := Provision.agent()
	if agent != null:
		agent.call("check_updates")
	_refresh_footer()


func _on_retry() -> void:
	var agent := Provision.agent()
	if agent != null and not _open_key.is_empty():
		agent.call("retry", _open_key)
		_fill_detail(_open_key)


## One row: a flat [Button] (so hover and keyboard focus come from the theme) and a thin progress bar
## under it while a job runs. The labels inside ignore the mouse so the strip is one click target.
func _row_widget(r: Dictionary) -> Control:
	var key := String(r.get("key", ""))
	var box := Controls.column(0)
	var ui := _strip(String(r.get("name", "?")), String(r.get("used_for", "")) + "\n(click for more)", _toggle_detail.bind(key))
	_style_row(ui["button"] as Button, key == _open_key)
	box.add_child(ui["button"] as Button)

	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 3)
	var bg := Controls.box(Color(0.14, 0.17, 0.22))
	var fill := Controls.box(COL_RUN)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.visible = false
	box.add_child(bar)

	ui["bar"] = bar
	_ui[key] = ui
	return box


## The strip a row is: its dot, [param said] and what stands at its right, all one button that does [param act].
func _strip(said: String, tip: String, act: Callable) -> Dictionary:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 17)
	b.tooltip_text = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(act)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 6)
	b.add_child(row)
	var glyph := _cell("", COL_IDLE, 11, 12, HORIZONTAL_ALIGNMENT_CENTER)
	row.add_child(glyph)
	var name_cell := _cell(said, COL_TEXT, 11, 0, HORIZONTAL_ALIGNMENT_LEFT)
	name_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_cell)
	var value := _cell("", COL_DIM, 11, 156, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(value)
	return {"button": b, "glyph": glyph, "name": name_cell, "value": value}


## A row's look: nothing at rest, a faint band under the pointer, a stronger band for the row whose detail
## pane is open.
const ROW_HOVER := Color(0.16, 0.19, 0.25, 0.9)
const ROW_OPEN := Color(0.19, 0.26, 0.38, 0.95)

func _style_row(b: Button, open: bool) -> void:
	var rest := Controls.box(ROW_OPEN if open else Color(0, 0, 0, 0), 3)
	var over := Controls.box(ROW_OPEN if open else ROW_HOVER, 3)
	if open:
		over.bg_color = ROW_OPEN.lightened(0.08)
	b.add_theme_stylebox_override("normal", rest)
	b.add_theme_stylebox_override("hover", over)
	b.add_theme_stylebox_override("pressed", over)
	b.add_theme_stylebox_override("hover_pressed", over)


func _cell(text: String, tint: Color, size: int, min_w: int, align: int) -> Label:
	var l := Controls.label(text, size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_color_override("font_color", tint)
	if min_w > 0:
		l.custom_minimum_size = Vector2(min_w, 0)
	return l


## Clicking a row opens what it is for, where it lives, and what is happening to it: a job's progress, a
## failure's reason and a retry, or for the machine's own programs the install command for this platform.
## Clicking the same row again closes it.
func _toggle_detail(key: String) -> void:
	var was := _open_key
	if key == _open_key:
		_open_key = ""
		_detail.visible = false
		_restyle(was)
		return
	if _row(key).is_empty():
		return
	_open_key = key
	_fill_detail(key)
	_detail.visible = true
	_restyle(was)
	_restyle(key)


func _fill_detail(key: String) -> void:
	var r := _row(key)
	if r.is_empty():
		return
	var s := Provision.state(key)
	var group := Deps.group_of(r)
	var lines: PackedStringArray = [String(r.get("name", "?")), String(r.get("used_for", ""))]
	var path := String(r.get("path", ""))
	var why := Provision.unsupported(key)
	if not why.is_empty():
		lines.append("Not available on this machine: %s." % why)
	elif bool(s.get("running", false)):
		lines.append(Provision.describe(key, s))
	elif s.has("error") and not bool(r.get("found", false)):
		lines.append("The last attempt failed: %s" % String(s["error"]))
		lines.append("Its log: " + Provision.log_path(key))
	if bool(r.get("broken", false)):
		lines.append("found at: " + path)
		lines.append("Checked by starting a render on it: %s" % String(r.get("why", "")))
		lines.append("Exports render on the desktop meanwhile, and stop if their window is hidden or the screen locks.")
	elif group == 2:
		if bool(r.get("found", false)):
			lines.append("found at: " + path)
		else:
			var hint := Deps.install_hint(r)
			if not hint.is_empty():
				lines.append("install:  " + hint)
	elif bool(r.get("found", false)):
		if group == 0 and not bool(r.get("own", true)):
			lines.append("Using this machine's copy (%s) until Ghost Notes' own has downloaded." % path)
		else:
			lines.append("at: " + path)
	elif why.is_empty() and not bool(s.get("running", false)):
		lines.append(("Downloads at launch" if group == 0 else "Installed the first time it is needed")
			+ (" · %s" % String(r.get("size", "")) if not String(r.get("size", "")).is_empty() else "")
			+ ((" · into " + path) if not path.is_empty() else "") + ".")
	_detail_text.text = "\n".join(lines)
	_retry.visible = group != 2 and s.has("error") and not bool(s.get("running", false)) \
		and why.is_empty() and Provision.can_install()
	_detail_link.text = String(r.get("site", ""))
	_detail_link.visible = not _detail_link.text.is_empty()


func _restyle(key: String) -> void:
	var ui: Dictionary = _ui.get(key, {})
	if not ui.is_empty() and is_instance_valid(ui["button"]):
		_style_row(ui["button"] as Button, key == _open_key)
