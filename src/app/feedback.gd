extends CanvasLayer
class_name FeedbackConsole

## FeedbackConsole - the authoring feedback channel. Press the toggle key, type what feels off about the
## scene on screen, hit Enter, and it writes a self-contained record to `res://feedback/` in the editor or
## `user://feedback/` in an exported app:
##
##   feedback/NNNN.json  - the typed scene descriptor (name / behavior / shot / seed / params / the audio
##                         frame) plus the query.
##   feedback/NNNN.png   - a screenshot of exactly that frame (the console hides itself first).
##
## The pair is enough to reproduce a complaint: the seed makes the scene deterministic and the image shows
## what "wrong" looked like. The editor directory is git-ignored; records in an export live in app data.

## Emitted whenever the console closes (submit or cancel). The session lifecycle waits on it rather than
## tearing the console out from under a user who is mid-feedback.
signal closed

## Emitted right after a submission is written to disk (see _write): index, query and stem are everything
## Assistant.enqueue needs. [param ask] is the console's "Ask the assistant" box: off, the note is only
## logged (written and listed in the browser, where its Send button can still dispatch it later).
signal submitted(index: int, query: String, stem: String, ask: bool)

const DIR := "res://feedback"
## The backtick key. In a text box only its backtick opens the console: what else it types there (a tilde) is typed.
const TOGGLE_KEY := KEY_QUOTELEFT
## The character the console's key opens it with in a text box.
const TOGGLE_CHAR := 96
## Where the Ask box is remembered: one choice for every mode, kept between sessions.
const ASK_SECTION := "feedback"
const ASK_KEY := "ask_assistant"

## Injection points for modes that don't run through the Director (the mask editor): what to snapshot, how
## to freeze the scene while typing, and what to do after a submission. Unset Callables fall back to the
## Director.
var describe: Callable = Callable()   # -> Dictionary: the state descriptor
## Where records are written. A gate points it at a scratch folder, so it never writes into the
## author's feedback.
var dir := DIR
var freeze: Callable = Callable()     # (bool): hold the scene while console is open
var advance: Callable = Callable()    # (): after submit (Director cuts to next scene)

var _ui: Control
var _info: Label
var _edit: LineEdit
var _ask: CheckBox
var _open := false
var _shot_img: Image = null      # the frame snapshotted the instant the console opened
var _shot_desc: Dictionary = {}  # the scene descriptor at that same instant


static func default_dir() -> String:
	return DIR if OS.has_feature("editor") else "user://feedback"


func _init() -> void:
	dir = default_dir()


func _ready() -> void:
	layer = 128                      # draw above every scene
	add_to_group("feedback_console") # so the Assistant can hold a pending reload while this is open
	_ensure_dir()
	_build_ui()
	# every window the app opens passes the toggle key on: a capture is taken while a prop's 3D view, the Dex or a Refine window
	# has the keyboard, and shows it (the windows are drawn into the app's own)
	WindowKeys.watch(get_tree(), &"feedback_key", _key_in)


# --- UI construction (in code; no .tscn to hand-edit) -----------------------

func _build_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.visible = false
	add_child(_ui)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_bottom", 90)
	_ui.add_child(margin)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	var title := Controls.label("send feedback  —  what feels wrong with this scene?")
	title.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	col.add_child(title)

	_info = Label.new()
	_info.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0, 0.8))
	col.add_child(_info)

	var row := Controls.row(16)
	col.add_child(row)

	_edit = LineEdit.new()
	_edit.placeholder_text = "describe it, then Enter to save  (Esc or ` to cancel)"
	_edit.custom_minimum_size = Vector2(640, 0)
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.text_submitted.connect(_on_submit)
	row.add_child(_edit)

	#Off: the note is written and listed, nothing is sent. Never takes focus, so ticking it mid-sentence
	#leaves the cursor in the note.
	_ask = CheckBox.new()
	_ask.text = "Ask the assistant"
	_ask.focus_mode = Control.FOCUS_NONE
	_ask.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	Settings.bind(_ask, ASK_SECTION, ASK_KEY, true)
	row.add_child(_ask)


# --- Input ------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	var key: int = ke.keycode
	if toggles(get_viewport(), ke):
		_toggle()
		get_viewport().set_input_as_handled()
	elif _open and key == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()
	# All other keys fall through to the LineEdit (typing) and the rest of the app.


## Whether [param ke], pressed in [param where], opens or closes the console: the toggle key, and in a text box only as a
## backtick ([constant TOGGLE_CHAR]) - a tilde is typed there ([method WindowKeys.typing]).
static func toggles(where: Viewport, ke: InputEventKey) -> bool:
	if ke.keycode != TOGGLE_KEY:
		return false
	return not WindowKeys.typing(where, ke) or ke.unicode == TOGGLE_CHAR


## A key pressed in window [param w] ([WindowKeys]): the toggle key taken from it, the app's own window given the keyboard (the
## console types there), and the console opened or closed. Whether it took the key.
func _key_in(w: Window, ke: InputEventKey) -> bool:
	if not toggles(w, ke):
		return false
	get_tree().root.grab_focus()
	_toggle()
	return true


func _toggle() -> void:
	if _open:
		_close()
	else:
		_open_console()


func _open_console() -> void:
	#Snapshot the exact frame and scene the user is reacting to now, before the overlay is shown and before
	#anything can cut (un-holding the Director on close can cut a new scene in).
	_shot_img = get_viewport().get_texture().get_image()
	_shot_desc = describe.call() if describe.is_valid() else Director.current_descriptor()
	#...and what a table draws off where it stood, and why ([method WorkActs.drawn_report])
	if Director._format != null and Director._format.answerer("work_report") != null:
		_shot_desc["table"] = Director._format.asked("work_report")
	# ...and which episode, at what moment of it: a report may be of its data, not the code (TablePart.episode_report)
	if Director._format != null and Director._format.answerer("episode_report") != null:
		var ep: Dictionary = Director._format.asked("episode_report")
		if not ep.is_empty():
			_shot_desc["episode"] = ep
	_open = true
	_ui.visible = true
	#The panels above the bottom-right row draw over every scene, this console included: opening it closes
	#them (Chrome.panel_opened).
	var ch := Chrome.of(self)
	if ch != null:
		ch.panel_opened(&"feedback")
	_edit.text = ""
	_edit.grab_focus()
	_info.text = _summary()
	_show_ask()
	# Keep the scene from cutting/playing away while typing.
	if freeze.is_valid():
		freeze.call(true)
	else:
		Director.hold(true)


## True while the console is open and accepting input.
func is_open() -> bool:
	return _open


func _close() -> void:
	_open = false
	_ui.visible = false
	_edit.release_focus()
	if freeze.is_valid():
		freeze.call(false)
	else:
		Director.hold(false)
	closed.emit()


## The Ask box as it stands now: with no assistant to send to (none chosen on the Agents card, the chosen one's
## CLI not installed, or no AI installed - [method AssistantBackends.gap]) it is shown off and unclickable.
## The remembered choice is untouched.
func _show_ask() -> void:
	var gap := AssistantBackends.gap()
	var none := not gap.is_empty()
	_ask.disabled = none
	_ask.set_pressed_no_signal(not none and bool(Settings.read(ASK_SECTION, ASK_KEY, true)))
	_ask.tooltip_text = (gap.left(1).to_upper() + gap.substr(1) + " - the note is only logged") if none \
		else "Off: the screenshot and note are only logged (send one later from the feedback list)"


## Whether this note goes to the assistant.
func asks() -> bool:
	return _ask.button_pressed and not _ask.disabled


func _summary() -> String:
	var d := _shot_desc
	if d.is_empty():
		return ""
	if d.get("mode", "") == "mask":
		return "mask · t=%s · %d markers · %d live layers" % [
			str(d.get("time_str", "?")), int(d.get("marker_count", 0)),
			int(d.get("layer_count", 0))]
	return "%s · %s · %s · seed %d" % [
		d.get("scene", "?"), d.get("render_kind", "?"),
		d.get("behavior", "?"), int(d.get("seed", 0))]


# --- Capture + write --------------------------------------------------------

func _on_submit(text: String) -> void:
	var query := text.strip_edges()
	var img := _shot_img
	var desc := _shot_desc.duplicate(true)
	var ask := asks()
	_close()
	if query.is_empty() or img == null:
		return
	_write(query, img, desc, ask)
	#Cut to the next scene the moment the feedback lands rather than waiting out the next harmonic cue.
	#(Director.next() no-ops if the session is ending; the mask editor injects a no-op.)
	if advance.is_valid():
		advance.call()
	else:
		Director.next()


# Write the snapshot taken at open time (no live capture - that races the Director).
func _write(query: String, img: Image, desc: Dictionary, ask: bool) -> void:
	var n := _next_index()
	var stem := "%s/%04d" % [dir, n]
	var png_ok := Files.save_image(img, stem + ".png").is_empty()
	desc["query"] = query
	desc["index"] = n
	#The machine, in the record: a dispatched fix that sees "no ffmpeg" does not chase a Masking bug that is
	#a missing dependency. Built only when a note is submitted, never per frame.
	desc["environment"] = Deps.snapshot()
	if png_ok:
		desc["screenshot"] = "%04d.png" % n
	var json := JSON.stringify(to_jsonable(desc), "\t")
	Files.write_text(stem + ".json", json)
	print("ghost: feedback saved -> ", ProjectSettings.globalize_path(stem + ".json"),
		"" if ask else " (logged only)")
	submitted.emit(n, query, stem, ask)


func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))


# Highest existing NNNN.json index in the feedback dir (0 if none), so records
# accumulate across runs instead of clobbering each other.
func _next_index() -> int:
	var da := DirAccess.open(dir)
	if da == null:
		return 1
	var best := 0
	for fn in da.get_files():
		if fn.ends_with(".json"):
			var stem := fn.get_basename()
			if stem.is_valid_int():
				best = maxi(best, int(stem))
	return best + 1


## Flatten a descriptor into JSON-native types: scene params carry Godot values (Vector2 / Vector3 / Color
## / packed arrays) that JSON.stringify can't encode. Recurses through dictionaries and arrays.
static func to_jsonable(v: Variant) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var o := {}
			for k: Variant in v:
				o[str(k)] = to_jsonable(v[k])
			return o
		TYPE_ARRAY:
			var a := []
			for e: Variant in v:
				a.append(to_jsonable(e))
			return a
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [v.x, v.y]
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return [v.x, v.y, v.z]
		TYPE_COLOR:
			return {"h": v.h, "s": v.s, "v": v.v, "hex": (v as Color).to_html()}
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, \
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			var p := []
			for e: Variant in v:
				p.append(to_jsonable(e))
			return p
		_:
			return v
