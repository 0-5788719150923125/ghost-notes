extends CanvasLayer
class_name FeedbackConsole

## FeedbackConsole - the authoring feedback channel. Press the toggle key and a window opens beside the show, which stays seen as
## it is: write what feels off about the scene on screen, in as many lines as it takes, press Send (Shift+Enter; Enter starts a
## new line), and it writes a self-contained record to `res://feedback/` in the editor or `user://feedback/` in an exported app:
##
##   feedback/NNNN.json  - the typed scene descriptor (name / behavior / shot / seed / params / the audio
##                         frame) plus the query.
##   feedback/NNNN.png   - a screenshot of exactly that frame (the console hides itself first).
##
## The pair is enough to reproduce a complaint: the seed makes the scene deterministic and the image shows
## what "wrong" looked like. The editor directory is git-ignored; records in an export live in app data.
##
## What is written is kept until it is sent: closed and opened again, the window holds the same words over a new picture.
##
## Refine… docks a conversation with a writer into the window ([TextRefine]): it looks at the picture and what the app knew of
## the moment ([FeedbackTools]) and writes the report where the author sees it (rules/agents/feedback.md). Only the author sends
## it, and a report sent ends its conversation.

## Emitted whenever the console closes (submit or cancel). The session lifecycle waits on it rather than
## tearing the console out from under a user who is mid-feedback.
signal closed

## Emitted right after a submission is written to disk (see _write): index, query and stem are everything
## Assistant.enqueue needs. [param ask] is the console's "Ask the assistant" box: off, the note is only
## logged (written and listed in the browser, where its Send button can still dispatch it later).
signal submitted(index: int, query: String, stem: String, ask: bool)

const DIR := "res://feedback"
## The dark round the window and at the show's edges, the show clear between them.
const DIM := preload("res://shaders/frame_dim.gdshader")
## How far the window keeps from the app's edges, its title bar's height, and the least room beside the show it is stood in (px).
const MARGIN := 18.0
const TITLE := 36.0
const BESIDE_LEAST := 560.0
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
var frame: Callable = Callable()      # -> Rect2: where the show is on screen, which the window stands clear of; unset, all of it

var _ui: Control
var _dim: ColorRect
var _window: Window
var _info: Label
var _shot: TextureRect
var _edit: GrowingText
var _ask: CheckBox
var _send_btn: Button
var _refine_btn: Button
var _refine: TextRefine = null
var _chat: TalkedOver = null
var _open := false
var _shot_img: Image = null      # the frame snapshotted the instant the console opened
var _shot_desc: Dictionary = {}  # the scene descriptor at that same instant


static func default_dir() -> String:
	return FeedbackFile.dir()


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

	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark := ShaderMaterial.new()
	dark.shader = DIM
	_dim.material = dark
	_ui.add_child(_dim)

	_window = Window.new()
	_window.title = "Feedback - what feels wrong with this scene?"
	_window.visible = false
	_window.transient = true
	_window.min_size = Vector2i(520, 340)
	_window.close_requested.connect(_close)
	_window.window_input.connect(func(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k != null and k.pressed and k.keycode == KEY_ESCAPE and _open:
			_close())
	add_child(_window)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.add_child(bg)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	bg.add_child(margin)
	var col := Controls.column(10)
	margin.add_child(col)

	var about := Controls.row(12)
	col.add_child(about)
	_shot = TextureRect.new()
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_shot.custom_minimum_size = Vector2(192, 108)
	_shot.tooltip_text = "The picture sent with this report: the screen as it was when you pressed the key."
	about.add_child(_shot)
	_info = Controls.words("", 12)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0, 0.8))
	about.add_child(_info)

	_edit = GrowingText.new(6, 6)
	_edit.placeholder_text = "Describe it, in as many lines as it takes."
	_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_edit.caret_blink = true
	_edit.add_theme_font_size_override("font_size", 16)
	_edit.add_theme_constant_override("line_spacing", 6)
	_edit.sent.connect(func() -> void: _on_submit(_edit.text))
	_edit.text_changed.connect(_show_send)
	_edit.text_set.connect(_show_send)
	col.add_child(_edit)

	var foot := Controls.row(10)
	col.add_child(foot)
	#Off: the note is written and listed, nothing is sent. Never takes focus, so ticking it mid-sentence
	#leaves the cursor in the note.
	_ask = CheckBox.new()
	_ask.text = "Ask the assistant"
	_ask.focus_mode = Control.FOCUS_NONE
	Settings.bind(_ask, ASK_SECTION, ASK_KEY, true)
	foot.add_child(_ask)
	var hint := Controls.words("Shift+Enter sends. Esc closes and keeps what you wrote.", 11)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.modulate = Color(1, 1, 1, 0.55)
	foot.add_child(hint)
	_refine_btn = Button.new()
	_refine_btn.text = "Refine…"
	_refine_btn.toggle_mode = true
	_refine_btn.visible = TalkedOver.offered()
	_refine_btn.tooltip_text = ("Write it with a writer: say what is wrong in a few words, and it looks at the picture and writes "
		+ "the report here, for you to change and send.")
	_refine_btn.pressed.connect(_toggle_refine)
	foot.add_child(_refine_btn)
	_send_btn = Button.new()
	_send_btn.text = "Send"
	_send_btn.tooltip_text = "Save this report with its picture (Shift+Enter), and send it to the assistant where that is ticked."
	_send_btn.pressed.connect(func() -> void: _on_submit(_edit.text))
	foot.add_child(_send_btn)
	_show_send()


# Send is there to press once something is written.
func _show_send() -> void:
	if _send_btn != null:
		_send_btn.disabled = _edit.text.strip_edges().is_empty()


# --- the report written with a writer ----------------------------------------

## The conversation about this report, bound to the window's box.
func chat() -> TalkedOver:
	if _chat == null:
		_chat = TalkedOver.at(dir.path_join("refine"))
		_chat.rules = "agents/feedback"
	_chat.read_text = func() -> String: return _edit.text
	_chat.apply = func(at: int, gone: int, put: String) -> void: TextRefine.splice(_edit, at, gone, put)
	_chat.read_note = _summary
	_chat.about = func() -> Dictionary: return {"what": "a report", "title": _title()}
	_chat.toolset = func(text: Object) -> Object:
		return Asking.ask("tools", ["feedback", {"text": text, "seen": _seen}])
	return _chat


func _toggle_refine() -> void:
	if _refine == null or not is_instance_valid(_refine):
		_refine = TextRefine.new(chat(), "Feedback")
		_window.add_child(_refine)
	_refine.toggle(_refine_btn, _refine_btn)
	_stand()


## What the report is about, as its writer looks at it ([member FeedbackTools.seen]).
func _seen() -> Dictionary:
	return {"picture": _shot_img, "facts": JSON.stringify(to_jsonable(_shot_desc), " ")}


## The note on screen, "" where the moment names none.
func _title() -> String:
	var ep: Variant = _shot_desc.get("episode")
	return String((ep as Dictionary).get("title", "")) if ep is Dictionary else ""


func _process(_delta: float) -> void:
	if _open:
		_darken()
	if _chat != null:
		_chat.poll()


func _exit_tree() -> void:
	if _chat != null:
		_chat.let_go()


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
	# All other keys fall through to the rest of the app.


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
	#...and what a table draws off where it stood, and why ([method WrittenWork.drawn_report])
	if Director._format != null and Director._format.answerer("work_report") != null:
		_shot_desc["table"] = Director._format.asked("work_report")
	# ...and which episode, at what moment of it: a report may be of its data, not the code (EpisodePart.episode_report)
	if Director._format != null and Director._format.answerer("episode_report") != null:
		var ep: Dictionary = Director._format.asked("episode_report")
		if not ep.is_empty():
			_shot_desc["episode"] = ep
	# (...said by the process the show plays in, where that is another: it comes while the note is written)
	if Director.away != null:
		var desc := _shot_desc
		Director.away.ask(&"report", {}, func(said: Dictionary) -> void: desc.merge(said, true))
	_open = true
	_ui.visible = true
	#The panels above the bottom-right row draw over every scene, this console included: opening it closes
	#them (Chrome.panel_opened).
	var ch := Chrome.of(self)
	if ch != null:
		ch.panel_opened(&"feedback")
	_info.text = _summary()
	_shot.texture = ImageTexture.create_from_image(_shot_img) if _shot_img != null and not _shot_img.is_empty() else null
	_show_ask()
	_stand()
	_window.popup()
	_stand()
	_edit.grab_focus()
	# Keep the scene from cutting/playing away while typing.
	if freeze.is_valid():
		freeze.call(true)
	else:
		Director.hold(true)


# The window beside the show where there is room for it there (a portrait frame in a wide window), else along its foot: what is
# reported is seen over it. Its refine, where it stands open, is stood with it.
func _stand() -> void:
	var host := get_viewport().get_visible_rect().size
	var at := Accessibility.turned(frame.call() as Rect2 if frame.is_valid() else Rect2(Vector2.ZERO, host), host.x)
	var refined := RefineDock.WIDTH if RefineDock.is_open(_refine) else 0
	var beside := host.x - at.end.x >= BESIDE_LEAST
	var want := Vector2(minf(host.x - at.end.x - MARGIN * 2.0, 760.0), host.y * 0.62) if beside \
		else Vector2(clampf(host.x * 0.5, 640.0, 1000.0), clampf(host.y * 0.36, 350.0, 480.0))
	if refined > 0 and not beside:
		want.y = clampf(host.y * 0.46, 400.0, 620.0)
	want.x = minf(want.x + refined, host.x - MARGIN * 2.0)
	want.y = minf(want.y, host.y - MARGIN * 2.0 - TITLE)
	_window.size = Vector2i(want)
	want = Vector2(_window.size)
	var spot := Vector2(host.x - want.x - MARGIN, (host.y - want.y) * 0.5) if beside \
		else Vector2((host.x - want.x) * 0.5, host.y - want.y - MARGIN)
	_window.position = Vector2i(Accessibility.turned(Rect2(spot, want), host.x).position)


# The dark drawn round the window wherever it is dragged.
func _darken() -> void:
	var m := _dim.material as ShaderMaterial
	m.set_shader_parameter("size", _dim.size)
	m.set_shader_parameter("about",
		Vector4(_window.position.x, _window.position.y - TITLE, _window.size.x, _window.size.y + TITLE))


## True while the console is open and accepting input.
func is_open() -> bool:
	return _open


func _close() -> void:
	_open = false
	_ui.visible = false
	_window.hide()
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
	if query.is_empty():
		return
	_close()
	if img == null or not _write(query, img, desc, ask):
		return
	_edit.text = ""
	if _chat != null:
		_chat.stop()
		_chat.clear()
	#Cut to the next scene the moment the feedback lands rather than waiting out the next harmonic cue.
	#(Director.next() no-ops if the session is ending; the mask editor injects a no-op.)
	if advance.is_valid():
		advance.call()
	else:
		Director.next()


# Write the snapshot taken at open time (no live capture - that races the Director): whether it was written.
func _write(query: String, img: Image, desc: Dictionary, ask: bool) -> bool:
	desc["query"] = query
	#The machine, in the record: a dispatched fix that sees "no ffmpeg" does not chase a Masking bug that is
	#a missing dependency. Built only when a note is submitted, never per frame.
	desc["environment"] = Deps.snapshot()
	var n := FeedbackFile.write(to_jsonable(desc), [img], dir, false)
	if n < 0:
		push_warning("ghost: feedback could not be saved in " + ProjectSettings.globalize_path(dir))
		return false
	var stem := "%s/%04d" % [dir, n]
	print("ghost: feedback saved -> ", ProjectSettings.globalize_path(stem + ".json"),
		"" if ask else " (logged only)")
	submitted.emit(n, query, stem, ask)
	return true


func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir)):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))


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
