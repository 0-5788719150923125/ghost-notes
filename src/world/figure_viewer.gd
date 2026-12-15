extends Window
class_name FigureViewer

## FigureViewer - one 3D figure in a window of its own (next/figures_3d.md): seen whole, posed by hand, given a face, and acted,
## its poses, actions and the figure itself kept in the library. Opened on a character from the Reference card ([method
## open_character]: its kept figure, else the plain body fitted to its build, [FigureLibrary]) or on a kept figure from the Dex.
##
## POSED BY WHERE ITS JOINTS GO ([FigurePosing]): a dot on each joint; a dot dragged turns the joint it hangs from so the bone
## points where it went, a hand or a foot is reached for (the arm or leg bent to get it there), the hips move the whole body, and
## a drag with Shift twists the joint about its own bone. Mirror carries what is done on one side to the other; Fingers shows the
## fingers' dots; On the ground keeps its lowest foot or knee on the floor. Ctrl+Z steps back. A drag anywhere else turns the
## view, the wheel brings it closer, a right drag moves it, a double click sets it straight.
##
## What it wears is listed, each shown or hidden in the view while something else is worked on ([method show_wear]) and taken off
## with ×; + picks where a thing is worn and opens the Dex on the library's props to choose it ([WearShelf], [method put_on]):
## each change a version, and what a figure wears is always a prop of the library ([method FigureWear.kept_apart]). Under it,
## centered: Refine… and Act…, and last its versions (‹ ›), as in every window that refines. THE FIGURE SHOWN WHEN IT IS LEFT IS
## KEPT: as the view closes or opens another figure, what it shows is a version of it in the library, the one used ([method
## _keep_left]). Beside it, top down: its name; how it is drawn (Look: clean cel, woodcut, soft cel, plain lit, [FigureLook], to
## set side by side); a pose to start from, each hand's shape and a pose named (Enter keeps it); a face to wear, and every shape
## its face has as a slider, so any expression is made by hand; and an action
## - its keys on a strip under the view, Play (looped), Another take (the same action, another seed: never the same twice,
## [FigureTake]) and how much it varies, a key added where the strip stands from the pose by hand (Key here), set again (Set key)
## or taken out, and an action named (Enter keeps it). What it keeps is a pose or an action for every figure of its class, never
## for this one.
##
## Built on a worker ([method FigureBuild.build]); drawn only while shown. Test: tests/world/figure_viewer_check.gd.

## Its size, at most, against the room beside the panel, and how wide its column of controls is.
const SIZE := Vector2i(1120, 780)
const MOST := Vector2(0.86, 0.9)
const SIDE_W := 300
## How far a drag turns the view (radians a pixel), how near and far the wheel takes it, a notch at a time.
const TURN := 0.008
const NEAREST := 0.2
const FARTHEST := 4.0
const NOTCH := 1.12
## A joint's dot (px across), how near a press must be to take it, and how far a twist turns a joint (degrees a pixel).
const DOT := 9.0
const PICK := 12.0
const TWIST := 0.6
## How many steps Ctrl+Z goes back.
const UNDO_MOST := 64
## The joints shown no dot: the face's own, turned by the face.
const NO_DOT := ["eye_l", "eye_r", "lid_l", "lid_r"]
## The strip of an action's keys under the view (px tall), and how near a press must be to a key to take it (px).
const STRIP_H := 44
const KEY_PICK := 8.0
const DOT_COLOR := Color(0.95, 0.55, 0.2)
const DOT_REACH := Color(0.35, 0.75, 0.95)
const DOT_ON := Color(1.0, 0.95, 0.4)

var _vp: SubViewport
var _view: SubViewportContainer
var _cam: Camera3D
var _pivot: Node3D
var _dots: Control
var _strip: Control
var _waiting: Label
var _named: Label
var _ver: Label
var _prev: Button
var _next: Button
var _status: Label
var _look_pick: OptionButton
var _pose_pick: OptionButton
var _hand_picks := {}
var _face_pick: OptionButton
var _action_pick: OptionButton
var _mirror: CheckBox
var _fingers: CheckBox
var _ground: CheckBox
var _shapes: VBoxContainer
var _sliders: SchemaForm = null
var _play_btn: Button
var _vary: SchemaForm
var _pose_name: LineEdit
var _action_name: LineEdit

var _name := ""
var _spec := {}
var _wears_box: VBoxContainer = null
var _wear_add: MenuButton = null
var _wear_dex: DexWindow = null
var _hidden := {}                # what it wears hidden in the view while it is worked on, by its key: never kept
var _kept := false
var _asked := 0
var _fig := {}
var _rest := {}
var _turns := {}
var _root := Vector3.ZERO
var _hands := {"hand_l": "relaxed", "hand_r": "relaxed"}
var _face := {}
var _undo: Array = []
var _drag := ""
var _twist := false
var _turning := false
var _action := {}
var _take: FigureTake = null
var _seed := 1
var _t := 0.0
var _playing := false
var _line: Array = []                # what it says ([method say]): [method Visemes.timeline], from the take's start
var _line_end := 0.0
var _said_t := -1.0                  # how far into what it says, while it says it standing as posed
var _say_text: LineEdit
var _key := -1
var _dist := 3.0
var _zoom := 1.0
var _pan := Vector2.ZERO
var _center := Vector3(0, 0.85, 0)
var _look := FigureLook.FIRST
var _words := ""
var _reference: Array = []
var _refine_btn: Button
var _act_btn: Button


func _init() -> void:
	visible = false
	title = "Figure"
	close_requested.connect(_close)
	window_input.connect(_on_key)
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var outer := Controls.column(6)
	bg.add_child(outer)
	var split := Controls.row(8)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(split)
	var left := Controls.column(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	left.add_child(stage)
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	var root := Node3D.new()
	_vp.add_child(root)
	_cam = Camera3D.new()
	_cam.fov = StudioLook.FOV
	_cam.near = 0.01
	_cam.far = 40.0
	_cam.environment = StudioLook.environment()
	root.add_child(_cam)
	StudioLook.light(root)
	_pivot = Node3D.new()
	root.add_child(_pivot)
	_dots = Control.new()
	_dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dots.mouse_filter = Control.MOUSE_FILTER_STOP
	_dots.tooltip_text = ("Drag a joint's dot to pose it: a hand or foot is reached for, the hips move it, any other turns the "
		+ "joint above it; with Shift it twists. Drag elsewhere to turn the view, the wheel to come closer, the right button to "
		+ "move it; a double click sets it straight.")
	_dots.draw.connect(_draw_dots)
	_dots.gui_input.connect(_on_input)
	stage.add_child(_dots)
	_waiting = Label.new()
	_waiting.set_anchors_preset(Control.PRESET_CENTER)
	_waiting.modulate = Color(1, 1, 1, 0.6)
	_waiting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_waiting)
	_strip = Control.new()
	_strip.custom_minimum_size = Vector2(0, STRIP_H)
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_strip.tooltip_text = "The action's keys: a click stands it there, on a key chooses that key."
	_strip.draw.connect(_draw_strip)
	_strip.gui_input.connect(_on_strip)
	left.add_child(_strip)
	var side := Controls.column(6)
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(SIDE_W + 26, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# (room on its right, so the scroll bar never lies over its buttons)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_right", 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(side)
	scroll.add_child(pad)
	split.add_child(scroll)
	_build_side(side)
	# its buttons in a centered row, and under it, last, its versions stepped through, as in every window that refines
	var acts := Controls.row(8)
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_child(acts)
	acts.add_child(_refine_btn)
	acts.add_child(_act_btn)
	var vrow := Controls.row(8)
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_child(vrow)
	vrow.add_child(_prev)
	vrow.add_child(_ver)
	vrow.add_child(_next)


# --- opening -----------------------------------------------------------------------------------------------------------------

## Character [param name]'s figure shown: its kept one, else the plain body fitted to [param build] ([method
## FigureLibrary.of_character]), built on a worker.
func open_character(name: String, build: Dictionary, words := "", reference: Array = []) -> void:
	var got := FigureLibrary.of_character(name, build)
	open_spec(name, got[0], bool(got[1]))
	_words = words
	_reference = reference


## Figure [param spec] shown as [param name], kept in the library or not ([param kept]): shown at once, the figure once built.
func open_spec(name: String, spec: Dictionary, kept: bool) -> void:
	var mine := _begin(name, spec, kept)
	_pop_up()
	var folder := FigureLibrary.folder_of(name) if kept else ""
	var spec_now := _spec
	var got: Dictionary = await Workers.away(func() -> Dictionary: return FigureBuild.build(spec_now, folder), "figure view", {})
	if mine != _asked or not is_instance_valid(self):
		if got.get("node") is Node:
			(got["node"] as Node).queue_free()
		return
	hold(got)


## Figure [param spec] shown as [param name] (kept or not, [param kept]) already built as [param fig] ([method
## FigureBuild.build]): held at once, with no worker.
func open_built(name: String, spec: Dictionary, kept: bool, fig: Dictionary) -> void:
	_begin(name, spec, kept)
	hold(fig)


# What it shows from now: [param name]'s [param spec], what was being built let go. Which opening this is.
func _begin(name: String, spec: Dictionary, kept: bool) -> int:
	if name != _name:
		_keep_left()
	_asked += 1
	_drop()
	if name != _name:
		_words = ""
		_reference = []
		_hidden = {}
	_name = name
	_spec = spec.duplicate(true)
	_kept = kept
	_look = String(_spec.get("look", FigureLook.FIRST))
	title = "%s - 3D figure" % name
	_named.text = name
	_show_versions()
	_list_wears()
	_select(_look_pick, _look)
	_waiting.text = "Building it…"
	_waiting.visible = true
	_say("")
	return _asked


## Built figure [param fig] ([method FigureBuild.build]) held to be posed: standing, its face at rest, its shapes' sliders made.
func hold(fig: Dictionary) -> void:
	_drop()
	if not (fig.get("node") is Node3D):
		_waiting.text = "There is nothing here to build."
		_waiting.visible = true
		return
	_waiting.visible = false
	_fig = fig
	_rest = fig["rest"]
	_pivot.add_child(fig["node"] as Node3D)
	FigureLook.apply(_fig, _look)
	for k: Variant in _hidden:
		var mi: Variant = (_fig.get("wears", {}) as Dictionary).get(k)
		if mi is Node3D:
			(mi as Node3D).visible = false
	var tall := FigureBody.tall_of(_rest) / 100.0
	_center = Vector3(0, tall * 0.5, 0)
	(fig["node"] as Node3D).position = -_center
	var half := deg_to_rad(StudioLook.FOV) * 0.5
	_dist = tall * 0.62 / tan(half)
	_make_sliders()
	_turns = {}
	_root = Vector3.ZERO
	_hands = {"hand_l": "relaxed", "hand_r": "relaxed"}
	_face = FigureTake.face_of("rest")
	_undo.clear()
	_select(_pose_pick, "stand")
	_select(_face_pick, "rest")
	_pick_action(String(_action_pick.get_item_metadata(maxi(_action_pick.selected, 0))) if _action_pick.item_count > 0 else "")
	set_straight()
	_apply()
	var errs: Array = fig.get("wear_errors", [])
	if not errs.is_empty():
		_say("What it wears: " + "; ".join(PackedStringArray(errs)))


## Back as it opened: seen from its front, a little above, whole in the window.
func set_straight() -> void:
	_pivot.basis = Basis(Vector3.RIGHT, deg_to_rad(8.0))
	_zoom = 1.0
	_pan = Vector2.ZERO
	_place_camera()


# --- posing ------------------------------------------------------------------------------------------------------------------

## The pose named [param name] (shipped or kept) stood in: its turns, hands and where its hips go.
func use_pose(name: String) -> void:
	if _rest.is_empty() or not FigureBody.has_pose(name):
		return
	_remember()
	_stop()
	_turns = FigureBody.pose(name, "l", _rest)
	var h := FigureBody.hands(name, "l")
	_hands = {"hand_l": String(h["hand_l"]), "hand_r": String(h["hand_r"])}
	_root = FigureBody.root_of(name, "l", _rest)
	for hand: String in ["hand_l", "hand_r"]:
		_select(_hand_picks[hand] as OptionButton, String(_hands[hand]))
	_select(_pose_pick, name)
	_apply()


## Joint [param j] (or a tip) taken to [param target] (centimeters, the figure's own space at its place) as a drag takes it: a
## hand or foot reached for, the hips moved, any other the joint above it turned; mirrored where Mirror is on. [param remember]: a
## step Undo goes back to (a drag by the pointer remembers once, as it is pressed).
func drag_joint(j: String, target: Vector3, remember := true) -> void:
	if _rest.is_empty():
		return
	if remember:
		_remember()
	if j == "hips":
		var f := FigureBody.frames(_rest, _turns)
		_root += target - (f["hips"] as Transform3D).origin - Vector3(0, _grounded(), 0)
	elif FigurePosing.REACHED.has(j):
		_turns = FigurePosing.reached(_rest, _turns, j, target)
	else:
		_turns = FigurePosing.aimed(_rest, _turns, j, target)
	_mirror_now(j)
	_apply()


## Joint [param j] twisted [param degrees] about its own bone (a tip, the joint it is the tip of).
func twist_joint(j: String, degrees: float, remember := true) -> void:
	if remember:
		_remember()
	var at := j.trim_suffix("_tip")
	_turns = FigurePosing.twisted(_rest, _turns, at, degrees)
	_mirror_now(at)
	_apply()


## Hand [param hand] (`hand_l`, `hand_r`) in shape [param shape] (data/figures/hands.json).
func set_hand(hand: String, shape: String) -> void:
	_remember()
	_hands[hand] = shape
	for f: String in FigureBody.FINGERS:
		for i: int in [1, 2, 3]:
			_turns.erase("%s_%d_%s" % [f, i, hand.right(1)])
	_apply()


## The face [param key] worn (a row of data/figures/faces.json), its sliders following.
func use_face(key: String) -> void:
	_face = FigureTake.face_of(key)
	_select(_face_pick, key)
	if _sliders != null:
		_sliders.refresh()
	_apply()


## One step back: the turns, hands and place before the last change.
func undo() -> void:
	if _undo.is_empty():
		return
	var was: Array = _undo.pop_back()
	_turns = was[0]
	_root = was[1]
	_hands = was[2]
	_apply()


## The pose shown as a pose row ([method FigurePoses.row_from]), its hands' shapes in it.
func pose_row() -> Dictionary:
	return FigurePoses.row_from(_turns, {"l": String(_hands["hand_l"]), "r": String(_hands["hand_r"])}, _root,
		FigureBody.tall_of(_rest))


## The pose shown kept as [param name] for every figure of its class: "" kept, else why not.
func keep_pose(name: String) -> String:
	var why := FigurePoses.keep(name, pose_row())
	if why.is_empty():
		_list_poses()
		_select(_pose_pick, name.strip_edges())
	_say(why if not why.is_empty() else "Kept the pose %s in your library." % name.strip_edges())
	return why


# The look chosen kept as the figure's at once, beside its versions ([method FigureLibrary.set_look]): no version is made, and
# stepping through versions or a designer's turn landing keeps it.
func _keep_look() -> void:
	_spec["look"] = _look
	if not _kept or _name.is_empty():
		return
	var why := FigureLibrary.set_look(_name, _look)
	if not why.is_empty():
		_say("The look is not kept: %s." % why)


## The figure shown kept in the library as it stands, the version used ([method keep_figure]: one it is already is chosen again,
## never kept twice): before another is opened, and as the view closes. Nothing for no figure, or a library that may not be
## written.
func _keep_left() -> void:
	if _name.is_empty() or _spec.is_empty() or not Library.writable():
		return
	keep_figure()


## The figure as it stands (its look chosen) kept in the library as a version of it: "" kept, else why not.
func keep_figure() -> String:
	_spec["look"] = _look
	var why := FigureLibrary.keep(_name, _spec)
	if why.is_empty():
		why = FigureLibrary.set_look(_name, _look)
	if why.is_empty():
		_kept = true
		_show_versions()
	_say(why if not why.is_empty() else "Kept %s in your library." % _name)
	return why


# --- what it wears ------------------------------------------------------------------------------------------------------------

# What it wears listed, each with Take off; the library's props offered to put on.
func _list_wears() -> void:
	for c: Node in _wears_box.get_children():
		c.queue_free()
	var wears: Array = _spec.get("wears", []) if _spec.get("wears") is Array else []
	for w: Variant in wears:
		if not (w is Dictionary):
			continue
		var row := Controls.row(4)
		var slot: Dictionary = FigureWear.SLOTS.get(String((w as Dictionary).get("slot", "")), {})
		var said := Controls.label("%s  ·  %s%s" % [_worn_name(w), String(slot.get("label", (w as Dictionary).get("slot", ""))),
			" (right)" if String((w as Dictionary).get("side", "")) == "r" else ""], 12)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.clip_text = true
		row.add_child(said)
		var key := FigureWear.key_of(w)
		var shown := Controls.button("Shown", "Show or hide it in this view while you work on something else: it stays worn.",
			func() -> void: pass)
		shown.toggle_mode = true
		shown.button_pressed = not _hidden.has(key)
		shown.text = "Shown" if shown.button_pressed else "Hidden"
		shown.toggled.connect(func(on: bool) -> void:
			shown.text = "Shown" if on else "Hidden"
			show_wear(key, on))
		row.add_child(shown)
		row.add_child(Controls.button("×", "Take it off: a version of the figure. The prop stays in your library.",
			take_off.bind(key)))
		_wears_box.add_child(row)
	if _wears_box.get_child_count() == 0:
		_wears_box.add_child(Controls.label("Nothing", 12))


## The Dex opened on the library's props, the one picked worn at [param slot] ([param side] `l`, `r` or ""), [param said] where
## it is worn in words.
func choose_wear(slot: String, side: String, said: String) -> void:
	if _wear_dex == null or not is_instance_valid(_wear_dex):
		_wear_dex = DexWindow.new()
		add_child(_wear_dex)
	_wear_dex.open([WearShelf.new(said, func(prop: String) -> String:
		var why := put_on(prop, slot, side)
		if why.is_empty():
			_wear_dex.hide()
		return why)], func(err: String) -> void: _say(err))


## What it wears at [param key] shown in the view, or hidden while something else is worked on ([param on]); it stays worn.
func show_wear(key: String, on: bool) -> void:
	if on:
		_hidden.erase(key)
	else:
		_hidden[key] = true
	var mi: Variant = (_fig.get("wears", {}) as Dictionary).get(key)
	if mi is Node3D and is_instance_valid(mi):
		(mi as Node3D).visible = on


static func _worn_name(w: Dictionary) -> String:
	var src := FigureWear.source_of(w)
	if not src.is_empty():
		return String((src["thing"] as Dictionary).get("name", "a thing"))
	return String(w.get("prop", ""))


## Library prop [param prop] put on at [param slot] ([param side] `l` or `r` on a sided one), in place of what is worn there, kept
## as a version of the figure.
func put_on(prop: String, slot: String, side := "") -> String:
	var row := {"prop": prop, "slot": slot}
	if not side.is_empty():
		row["side"] = side
	var key := FigureWear.key_of(row)
	var wears: Array = (_spec.get("wears", []) as Array).filter(func(w: Variant) -> bool:
		return w is Dictionary and FigureWear.key_of(w as Dictionary) != key) if _spec.get("wears") is Array else []
	wears.append(row)
	return _rewear(wears, "put on %s" % prop)


## What it wears at [param key] ([method FigureWear.key_of]) taken off, kept as a version of the figure.
func take_off(key: String) -> String:
	var wears: Array = _spec.get("wears", []) if _spec.get("wears") is Array else []
	var left := wears.filter(func(w: Variant) -> bool: return not (w is Dictionary and FigureWear.key_of(w as Dictionary) == key))
	return _rewear(left, "took off the %s" % key)


func _rewear(wears: Array, note: String) -> String:
	var spec := _spec.duplicate(true)
	spec["wears"] = wears
	spec["look"] = _look
	var why := FigureLibrary.keep(_name, spec, note)
	if not why.is_empty():
		_say(why)
		return why
	open_spec(_name, FigureLibrary.spec_of(_name), true)
	return ""


# --- acting ------------------------------------------------------------------------------------------------------------------

## Action [param name] (shipped or kept) chosen to work on: a copy of it, its take made, the strip at its start.
func use_action(name: String) -> void:
	var row := FigureActions.row_of(name)
	_action = row.duplicate(true) if not row.is_empty() else {"keys": []}
	_select(_action_pick, name)
	_vary.refresh()
	_key = -1
	_t = 0.0
	_retake()


## Played (looped) or stopped.
func play(on: bool) -> void:
	if on and (_take == null or _take.frames == 0):
		on = false
	_playing = on
	_play_btn.text = "Stop" if on else "Play"
	if not on:
		_show_take()


## Its mouth saying [param text] at an even pace ([method FigureFace.phones_of]): over the action from its start where one
## plays, else standing as posed, once; "" stops it.
func say(text: String) -> void:
	_line = Visemes.timeline(FigureFace.phones_of(text)) if not text.strip_edges().is_empty() else []
	_line_end = float((_line[-1] as Dictionary)["t1"]) + 0.3 if not _line.is_empty() else 0.0
	if _playing:
		_t = 0.0
		_said_t = -1.0
	else:
		_said_t = 0.0 if not _line.is_empty() else -1.0
		_apply()


## Another take of the action: the same keys, another seed.
func another_take() -> void:
	_seed += 1
	_retake()


## The pose by hand made a key where the strip stands (one there already set again).
func key_here() -> void:
	var keys: Array = _action.get("keys", [])
	var at := snappedf(_t, 0.01)
	var key := {"t": at, "pose": pose_row()}
	var face := _face_row()
	if not face.is_empty():
		key["face"] = face
	for i in keys.size():
		if absf(float((keys[i] as Dictionary).get("t", 0.0)) - at) < 0.02:
			keys[i] = key
			_key = i
			_action["keys"] = keys
			_retake()
			return
	keys.append(key)
	keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("t", 0.0)) < float(b.get("t", 0.0)))
	_action["keys"] = keys
	_key = keys.find(key)
	_retake()


## The chosen key set again from the pose by hand.
func set_key() -> void:
	var keys: Array = _action.get("keys", [])
	if _key < 0 or _key >= keys.size():
		_say("Choose a key on the strip first.")
		return
	_t = float((keys[_key] as Dictionary).get("t", 0.0))
	key_here()


## The chosen key taken out.
func remove_key() -> void:
	var keys: Array = _action.get("keys", [])
	if _key < 0 or _key >= keys.size():
		_say("Choose a key on the strip first.")
		return
	keys.remove_at(_key)
	_key = -1
	_retake()


## The action as it stands kept as [param name] for every figure of its class: "" kept, else why not.
func keep_action(name: String) -> String:
	var why := FigureActions.keep(name, _action)
	if why.is_empty():
		_list_actions()
		_select(_action_pick, name.strip_edges())
	_say(why if not why.is_empty() else "Kept the action %s in your library." % name.strip_edges())
	return why


## What it holds now: `{fig, turns, root, hands, face, action, take}`, for a test or an agent beside it.
func state() -> Dictionary:
	return {"fig": _fig, "turns": _turns, "root": _root, "hands": _hands, "face": _face, "action": _action, "take": _take,
		"name": _name, "kept": _kept, "look": _look}


## The designer's conversation docked into the view, or folded away: the figure kept first where it is not yet.
func toggle_refine() -> void:
	if not _kept and not keep_figure().is_empty():
		_refine_btn.set_pressed_no_signal(false)
		return
	var d := FigureDesign.of(_name)
	if not _words.is_empty():
		d.words = _words
	if not _reference.is_empty():
		d.reference.clear()
		d.reference.append_array(_reference)
	if not d.changed.is_connected(_on_design):
		d.changed.connect(_on_design)
	d.toggle(self, _refine_btn)


## The animator's conversation docked into the view, or folded away, on the action shown: the figure kept first where it is not.
func toggle_act() -> void:
	if not _kept and not keep_figure().is_empty():
		_act_btn.set_pressed_no_signal(false)
		return
	var a := FigureActing.of(_name)
	a.hold(_action)
	if not a.changed.is_connected(_on_acting):
		a.changed.connect(_on_acting)
	a.toggle(self, _act_btn)


# A turn of the designer ended: the version it made shown.
func _on_design() -> void:
	var d := FigureDesign.of(_name)
	if d.busy():
		_say(d.doing)
		# (the draft the designer is looking at, shown as it works)
		var draft := d.shown.duplicate(true)
		FigureDesign.own_look(draft, _spec)
		if not d.shown.is_empty() and KeptVersions.hash_of(draft) != KeptVersions.hash_of(_spec):
			open_spec(_name, draft, _kept)
		return
	if not d.error.is_empty():
		_say(d.error)
	var now := FigureLibrary.spec_of(_name)
	if not now.is_empty() and KeptVersions.hash_of(now) != KeptVersions.hash_of(_spec):
		open_spec(_name, now, true)


# A turn of the animator ended: the action it left worked on and played.
func _on_acting() -> void:
	var a := FigureActing.of(_name)
	if a.busy():
		_say(a.doing)
		return
	var got := a.action()
	if got.is_empty() or KeptVersions.hash_of(got) == KeptVersions.hash_of(_action):
		return
	_action = got
	_vary.refresh()
	_key = -1
	_t = 0.0
	_retake()
	play(true)


# --- the column beside it ----------------------------------------------------------------------------------------------------

func _build_side(side: VBoxContainer) -> void:
	_named = Controls.label("", 18)
	side.add_child(_named)
	_prev = Controls.button("‹", "The version before.", func() -> void: _step(-1))
	_next = Controls.button("›", "The version after.", func() -> void: _step(1))
	_ver = Controls.label("", 12)
	_refine_btn = Controls.button("Refine…", "Work on the figure with its designer, who builds it, photographs it beside the "
		+ "character's sheets and changes it as you ask: each change a version.",
		toggle_refine)
	_refine_btn.toggle_mode = true
	_refine_btn.visible = TalkedOver.offered()
	_act_btn = Controls.button("Act…", "Work on the action with an animator, who plays takes of it on this figure and changes "
		+ "it as you ask; keep it once it acts as it should.", toggle_act)
	_act_btn.toggle_mode = true
	side.add_child(_heading("Look"))
	_look_pick = _picker(FigureLook.LOOKS, func(k: String) -> void:
		_look = k
		if not _fig.is_empty():
			FigureLook.apply(_fig, k)
		_keep_look())
	_look_pick.tooltip_text = "How it is drawn: set looks side by side to choose one."
	side.add_child(_look_pick)

	var wh := Controls.row(6)
	side.add_child(wh)
	var wl := _heading("Wears")
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wh.add_child(wl)
	_wear_add = MenuButton.new()
	_wear_add.text = "+"
	_wear_add.flat = false
	_wear_add.tooltip_text = "Put something on: pick where it is worn, then choose it on the Dex."
	var menu := _wear_add.get_popup()
	for k: Variant in FigureWear.SLOTS:
		var row: Dictionary = FigureWear.SLOTS[k]
		var label := String(row.get("label", k))
		var sides := ["l", "r"] if bool(row.get("sided", false)) else [""]
		for sd: String in sides:
			menu.add_item(label if sd.is_empty() else "%s: %s" % ["Left" if sd == "l" else "Right", label.to_lower()])
			menu.set_item_metadata(menu.item_count - 1, "%s:%s" % [k, sd])
			menu.set_item_tooltip(menu.item_count - 1, String(row.get("blurb", "")))
	menu.index_pressed.connect(func(i: int) -> void:
		var at := String(menu.get_item_metadata(i)).split(":")
		choose_wear(at[0], at[1], menu.get_item_text(i)))
	wh.add_child(_wear_add)
	_wears_box = Controls.column(4)
	side.add_child(_wears_box)

	side.add_child(_heading("Pose"))
	_pose_pick = OptionButton.new()
	_pose_pick.tooltip_text = "A pose to start from: the app's, and those kept in your library."
	_pose_pick.item_selected.connect(func(i: int) -> void: use_pose(String(_pose_pick.get_item_metadata(i))))
	side.add_child(_pose_pick)
	_list_poses()
	var checks := Controls.row(6)
	side.add_child(checks)
	_mirror = _check(checks, "Mirror", "What is done to one side is done to the other.")
	_fingers = _check(checks, "Fingers", "Show a dot on each finger's joints.")
	_fingers.toggled.connect(func(_on: bool) -> void: _dots.queue_redraw())
	_ground = _check(checks, "On the ground", "Keep its lowest foot or knee on the floor.")
	_ground.button_pressed = true
	_ground.toggled.connect(func(_on: bool) -> void: _apply())
	for hand: String in ["hand_l", "hand_r"]:
		var hr := Controls.row(6)
		side.add_child(hr)
		hr.add_child(Controls.label("Left hand" if hand == "hand_l" else "Right hand", 12))
		var pick := _picker(FigureBody.HANDS, func(k: String) -> void: set_hand(hand, k))
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(pick)
		_hand_picks[hand] = pick
	var prow := Controls.row(4)
	side.add_child(prow)
	prow.add_child(Controls.button("Undo", "Step back (Ctrl+Z).", undo))
	_pose_name = LineEdit.new()
	_pose_name.placeholder_text = "Name a pose"
	_pose_name.tooltip_text = "Name the pose shown and press Enter: it is in your library, for every figure."
	_pose_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pose_name.text_submitted.connect(func(t: String) -> void: keep_pose(t))
	prow.add_child(_pose_name)

	side.add_child(_heading("Face"))
	_face_pick = _picker(FigureTake.FACES, use_face)
	_face_pick.tooltip_text = "A face to wear; every shape it is made of is a slider below."
	side.add_child(_face_pick)
	_shapes = Controls.column(0)
	side.add_child(_shapes)

	side.add_child(_heading("Action"))
	_action_pick = OptionButton.new()
	_action_pick.tooltip_text = "An action to act or work on: the app's, and those kept in your library."
	_action_pick.item_selected.connect(func(i: int) -> void: _pick_action(String(_action_pick.get_item_metadata(i))))
	side.add_child(_action_pick)
	_list_actions()
	var arow := Controls.row(4)
	side.add_child(arow)
	_play_btn = Controls.button("Play", "Play the action, looped.", func() -> void: play(not _playing))
	arow.add_child(_play_btn)
	arow.add_child(Controls.button("Another take", "The same action again with another seed: never the same twice.",
		another_take))
	var vr := Controls.row(4)
	side.add_child(vr)
	_vary = SchemaForm.bound({"pose": {"type": "share", "label": "Varies", "default": 1.0,
		"blurb": "How far each take may vary from its keys: none at the left."}},
		func(_k: String) -> Variant:
			return (_action.get("vary", {}) as Dictionary).get("pose") if _action.get("vary") is Dictionary else null,
		func(_k: String, v: Variant) -> void:
			var vy: Dictionary = _action.get("vary", {}) if _action.get("vary") is Dictionary else {}
			vy["pose"] = float(v)
			_action["vary"] = vy
			_retake())
	_vary.live = true
	_vary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vr.add_child(_vary)
	var krow := Controls.row(4)
	side.add_child(krow)
	krow.add_child(Controls.button("Key here", "Make the pose by hand a key where the strip stands.", key_here))
	krow.add_child(Controls.button("Set key", "Set the chosen key again from the pose by hand.", set_key))
	krow.add_child(Controls.button("Remove key", "Take the chosen key out.", remove_key))
	var nrow := Controls.row(4)
	side.add_child(nrow)
	_action_name = LineEdit.new()
	_action_name.placeholder_text = "Name an action"
	_action_name.tooltip_text = "Name the action and press Enter: it is in your library, for every figure."
	_action_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_name.text_submitted.connect(func(t: String) -> void: keep_action(t))
	nrow.add_child(_action_name)
	var srow := Controls.row(4)
	side.add_child(srow)
	_say_text = LineEdit.new()
	_say_text.placeholder_text = "Words to say"
	_say_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say_text.text_submitted.connect(func(t: String) -> void: say(t))
	srow.add_child(_say_text)
	srow.add_child(Controls.button("Say", "Its mouth says these words at an even pace, over the action as it plays, or as it "
		+ "stands; empty, it stops.", func() -> void: say(_say_text.text)))
	_status = Controls.words("", 12)
	side.add_child(_status)


func _heading(text: String) -> Label:
	var l := Controls.label(text, 14)
	l.modulate = Color(1, 1, 1, 0.75)
	return l


func _check(row: HBoxContainer, text: String, tip: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.tooltip_text = tip
	row.add_child(c)
	return c


# A picker of [param rows]' keys (each row's `label`), [param on_pick] called with the key chosen.
func _picker(rows: Dictionary, on_pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for k: Variant in rows:
		var row: Variant = rows[k]
		o.add_item(String((row as Dictionary).get("label", k)) if row is Dictionary else String(k))
		o.set_item_metadata(o.item_count - 1, String(k))
	o.item_selected.connect(func(i: int) -> void: on_pick.call(String(o.get_item_metadata(i))))
	o.fit_to_longest_item = false
	o.clip_text = true
	return o


func _select(o: OptionButton, key: String) -> void:
	for i in o.item_count:
		if String(o.get_item_metadata(i)) == key:
			o.select(i)
			return


func _list_poses() -> void:
	_pose_pick.clear()
	for k: Variant in FigureBody.POSES:
		var row: Dictionary = FigureBody.POSES[k]
		_pose_pick.add_item(String(row.get("label", k)))
		_pose_pick.set_item_metadata(_pose_pick.item_count - 1, String(k))
	for n: Variant in FigurePoses.names():
		_pose_pick.add_item("%s (kept)" % n)
		_pose_pick.set_item_metadata(_pose_pick.item_count - 1, String(n))


func _list_actions() -> void:
	_action_pick.clear()
	for n: Variant in FigureActions.names():
		var row := FigureActions.row_of(String(n))
		var label := String(row.get("label", n))
		_action_pick.add_item(label if FigureActions.shipped(String(n)) else "%s (kept)" % n)
		_action_pick.set_item_metadata(_action_pick.item_count - 1, String(n))


func _make_sliders() -> void:
	for c in _shapes.get_children():
		c.queue_free()
	_sliders = null
	var face: Dictionary = _fig.get("face", {})
	if face.is_empty():
		_shapes.add_child(Controls.words("This figure has no face that moves.", 12))
		return
	var names: Array = [FigureTake.LIDS, FigureTake.NARROW, "jawOpen"]
	names.append_array(FigureFace.shapes_of(face).keys())
	var rows := {}
	for n: Variant in names:
		rows[String(n)] = {"type": "fraction", "label": _short(String(n)), "default": 1.0 if String(n) == FigureTake.LIDS
			else 0.0,
			"blurb": "%s: how far the face makes it, none at the left, its fullest at the right." % n}
	_sliders = SchemaForm.bound(rows, func(k: String) -> Variant: return _face.get(k),
		func(k: String, v: Variant) -> void:
			_face[k] = float(v) if v != null else float(rows[k]["default"])
			_apply())
	_sliders.live = true
	_sliders.columns = 3
	_shapes.add_child(_sliders)


# Face shape [param k] said short: `browDownLeft` "brow down L", the lids' own "lids open" and "lids narrow".
static func _short(k: String) -> String:
	if k == FigureTake.LIDS:
		return "lids open"
	if k == FigureTake.NARROW:
		return "lids narrow"
	var side := ""
	var base := k
	for end: String in ["Left", "Right"]:
		if base.ends_with(end):
			base = base.trim_suffix(end)
			side = " " + end.left(1)
	var out := ""
	for ch in base:
		out += (" " + ch.to_lower()) if ch != ch.to_lower() else ch
	return out.strip_edges() + side


# --- drawing it --------------------------------------------------------------------------------------------------------------

# The figure shown as it stands: posed by hand, or the take where the strip stands.
func _apply() -> void:
	if _fig.is_empty():
		return
	var face := FigureFace.spoken(_face, _said_t, _line) if _said_t >= 0.0 else _face
	FigureBuild.stand(_fig, _turns, _hands, face, _root + Vector3(0, _grounded(), 0), -_center)
	_dots.queue_redraw()


func _grounded() -> float:
	return FigureBody.grounded(_rest, _turns) if _ground.button_pressed else 0.0


func _show_take() -> void:
	if _take == null or _take.frames == 0 or _fig.is_empty():
		return
	FigureBuild.stand(_fig, _take.turns_at(_t), {}, FigureFace.spoken(_take.face_at(_t), _t, _line), _take.root_at(_t), -_center)
	_strip.queue_redraw()
	_dots.queue_redraw()


func _retake() -> void:
	_take = null
	if not _rest.is_empty() and _action.get("keys") is Array and not (_action["keys"] as Array).is_empty():
		_take = FigureTake.make(_action, _seed, _rest)
		if not _take.errors.is_empty():
			_say("; ".join(PackedStringArray(_take.errors)))
	_t = clampf(_t, 0.0, _take.length if _take != null else 0.0)
	if _take != null and (_playing or _t > 0.0):
		_show_take()
	_strip.queue_redraw()


func _pick_action(name: String) -> void:
	if name.is_empty():
		return
	use_action(name)


func _stop() -> void:
	if _playing:
		play(false)


func _face_row() -> Dictionary:
	var out := {}
	for k: Variant in _face:
		var v := float(_face[k])
		var at_rest := 1.0 if String(k) == FigureTake.LIDS else 0.0
		if absf(v - at_rest) > 0.005:
			out[String(k)] = snappedf(v, 0.01)
	return out


func _process(delta: float) -> void:
	if not visible:
		return
	if _playing and _take != null and _take.length > 0.0:
		_t += delta
		var loop := maxf(_take.length, _line_end)
		if _t > loop:
			_t = fmod(_t, loop)
		_show_take()
	elif _said_t >= 0.0:
		_said_t += delta
		if _said_t > _line_end:
			_said_t = -1.0
		_apply()


# Every joint's dot where it is on screen: a hand or foot one color (reached for), the one held another.
func _draw_dots() -> void:
	if _fig.is_empty() or _playing:
		return
	var on := _on_screen()
	for j: Variant in on:
		var name := String(j)
		var c := DOT_ON if name == _drag else (DOT_REACH if FigurePosing.REACHED.has(name) or name == "hips" else DOT_COLOR)
		var r := DOT * (0.35 if _is_finger(name) else 0.5)
		_dots.draw_circle(on[j] as Vector2, r + 1.5, Color(0.08, 0.06, 0.05, 0.85))
		_dots.draw_circle(on[j] as Vector2, r, c)


# The joints shown a dot, and their tips (the head's, a hand's, a toe's), each in the figure's own space (centimeters).
func _dot_places() -> Dictionary:
	var out := {}
	if _fig.is_empty():
		return out
	var f := FigureBody.frames(_rest, _current_turns())
	for j: Variant in f:
		var name := String(j)
		if NO_DOT.has(name) or (_is_finger(name) and not _fingers.button_pressed):
			continue
		out[name] = (f[j] as Transform3D).origin
	return out


func _current_turns() -> Dictionary:
	if _playing and _take != null:
		return _take.turns_at(_t)
	return _turns


func _is_finger(j: String) -> bool:
	for f: String in FigureBody.FINGERS:
		if j.begins_with(f + "_"):
			return true
	return false


# Where each joint with a dot is on screen (the view's pixels), those behind the camera left out.
func _on_screen() -> Dictionary:
	var out := {}
	var node := _fig["node"] as Node3D
	var k := _dots.size / Vector2(_vp.size).max(Vector2.ONE)
	var places := _dot_places()
	for j: Variant in places:
		var world := node.global_transform * ((places[j] as Vector3) / 100.0)
		if not _cam.is_position_behind(world):
			out[j] = _cam.unproject_position(world) * k
	return out


# The joint whose dot is under [param at] (the view's pixels), "" for none.
func _dot_at(at: Vector2) -> String:
	var best := ""
	var least := PICK
	var on := _on_screen()
	for j: Variant in on:
		var d := (on[j] as Vector2).distance_to(at)
		if d < least:
			least = d
			best = String(j)
	return best


# Where a pointer at [param at] puts joint [param j]: on the plane through it facing the camera (centimeters, the figure's own).
func _place_of(j: String, at: Vector2) -> Vector3:
	var node := _fig["node"] as Node3D
	var places := _dot_places()
	var world := node.global_transform * ((places.get(j, Vector3.ZERO) as Vector3) / 100.0)
	var px := at * (Vector2(_vp.size) / _dots.size.max(Vector2.ONE))
	var from := _cam.project_ray_origin(px)
	var way := _cam.project_ray_normal(px)
	var normal := -_cam.global_transform.basis.z
	var plane := Plane(normal, world)
	var hit: Variant = plane.intersects_ray(from, way)
	if not (hit is Vector3):
		return places.get(j, Vector3.ZERO)
	return node.global_transform.affine_inverse() * (hit as Vector3) * 100.0


func _draw_strip() -> void:
	var w := _strip.size.x
	var h := _strip.size.y
	_strip.draw_rect(Rect2(Vector2.ZERO, _strip.size), Color(0.07, 0.08, 0.09))
	var length := _take.length if _take != null else 1.0
	if length <= 0.0:
		return
	var y := h * 0.5
	_strip.draw_line(Vector2(8, y), Vector2(w - 8, y), Color(1, 1, 1, 0.25), 2.0)
	var keys: Array = _action.get("keys", []) if _action.get("keys") is Array else []
	for i in keys.size():
		var x := _x_of(float((keys[i] as Dictionary).get("t", 0.0)), length)
		var c := DOT_ON if i == _key else Color(0.9, 0.9, 0.95)
		_strip.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 7), Vector2(x + 6, y), Vector2(x, y + 7),
			Vector2(x - 6, y)]), c)
	var px := _x_of(_t, length)
	_strip.draw_line(Vector2(px, 4), Vector2(px, h - 4), DOT_COLOR, 2.0)
	_strip.draw_string(get_theme_default_font(), Vector2(10, h - 4), "%.2f s of %.2f" % [_t, length],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.6))


func _x_of(t: float, length: float) -> float:
	return 8.0 + (_strip.size.x - 16.0) * clampf(t / length, 0.0, 1.0)


# --- input -------------------------------------------------------------------------------------------------------------------

func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.double_click:
				set_straight()
			else:
				_drag = _dot_at(mb.position) if not _playing else ""
				_twist = mb.shift_pressed
				_turning = _drag.is_empty()
				if not _drag.is_empty():
					_remember()
					_say(_said(_drag))
			_dots.accept_event()
		elif not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = ""
			_turning = false
			_dots.queue_redraw()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(NEAREST, _zoom / NOTCH)
			_place_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(FARTHEST, _zoom * NOTCH)
			_place_camera()
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not _drag.is_empty():
				if _twist:
					twist_joint(_drag, mm.relative.x * TWIST, false)
				else:
					drag_joint(_drag, _place_of(_drag, mm.position), false)
			elif _turning:
				var b := Basis(Vector3.UP, mm.relative.x * TURN) * Basis(Vector3.RIGHT, mm.relative.y * TURN)
				_pivot.basis = (b * _pivot.basis).orthonormalized()
				_dots.queue_redraw()
			_dots.accept_event()
		elif mm.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var per := 2.0 * tan(deg_to_rad(StudioLook.FOV) * 0.5) * _dist * _zoom / maxf(_dots.size.y, 1.0)
			_pan -= Vector2(mm.relative.x, -mm.relative.y) * per
			_place_camera()
			_dots.accept_event()


func _on_strip(e: InputEvent) -> void:
	if _take == null:
		return
	if e is InputEventMouseMotion:
		if (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			_scrub((e as InputEventMouseMotion).position.x)
		return
	if not (e is InputEventMouseButton) or not (e as InputEventMouseButton).pressed \
			or (e as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var x := (e as InputEventMouseButton).position.x
	var keys: Array = _action.get("keys", []) if _action.get("keys") is Array else []
	_key = -1
	for i in keys.size():
		if absf(_x_of(float((keys[i] as Dictionary).get("t", 0.0)), _take.length) - x) < KEY_PICK:
			_key = i
	_scrub(x)


func _scrub(x: float) -> void:
	_stop()
	_t = clampf((x - 8.0) / maxf(_strip.size.x - 16.0, 1.0), 0.0, 1.0) * _take.length
	_show_take()


func _on_key(e: InputEvent) -> void:
	if not (e is InputEventKey) or not (e as InputEventKey).pressed:
		return
	var k := e as InputEventKey
	# (a text box with the keyboard keeps its own keys: a space typed, Ctrl+Z undoing its words)
	var f := gui_get_focus_owner()
	var typing := f is LineEdit or f is TextEdit
	if k.keycode == KEY_ESCAPE:
		_close()
	elif typing:
		return
	elif k.keycode == KEY_Z and k.ctrl_pressed:
		undo()
	elif k.keycode == KEY_SPACE:
		play(not _playing)


func _said(j: String) -> String:
	var label := String(FigureBody.joint(j.trim_suffix("_tip"), "label", j))
	if j.ends_with("_tip"):
		label = "the tip of " + label
	if FigurePosing.REACHED.has(j):
		return "Reaching with %s." % label
	if j == "hips":
		return "Moving it by its hips."
	return ("Twisting %s." if _twist else "Turning what %s hangs from.") % label


func _remember() -> void:
	_undo.append([_turns.duplicate(), _root, _hands.duplicate()])
	if _undo.size() > UNDO_MOST:
		_undo.pop_front()


func _mirror_now(j: String) -> void:
	if not _mirror.button_pressed:
		return
	var side := "l" if j.ends_with("_l") or j.contains("_l_") else ("r" if j.ends_with("_r") or j.contains("_r_") else "")
	if side.is_empty():
		return
	_turns = FigurePosing.mirrored(_turns, side)


# --- versions and the window -------------------------------------------------------------------------------------------------

func _show_versions() -> void:
	var vs := FigureLibrary.versions_of(_name) if _kept else []
	var u := FigureLibrary.used_of(_name) if _kept else -1
	_ver.text = ("Version %d of %d" % [u + 1, vs.size()]) if not vs.is_empty() else "Not kept yet"
	_prev.disabled = u <= 0
	_next.disabled = u < 0 or u >= vs.size() - 1


func _step(by: int) -> void:
	if not _kept:
		return
	var i := FigureLibrary.used_of(_name) + by
	var got := FigureLibrary.use(_name, i)
	if not got.is_empty():
		open_spec(_name, got, true)


func _place_camera() -> void:
	_cam.transform = Transform3D(Basis.IDENTITY, Vector3(_pan.x, _pan.y, _dist * _zoom))
	_dots.queue_redraw()


func _pop_up() -> void:
	if visible:
		return
	if get_parent() == null or not is_inside_tree():
		return
	var room := Shell.room_beside(get_parent())
	size = Vector2i(mini(SIZE.x, int(room.size.x * MOST.x)), mini(SIZE.y, int(room.size.y * MOST.y)))
	popup()
	Shell.center_beside(self, get_parent())


func _say(text: String) -> void:
	_status.text = text
	if not text.is_empty():
		StatusLog.say("figure", text)


func _drop() -> void:
	_stop()
	_fig = {}
	_rest = {}
	_take = null
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()


func _close() -> void:
	_keep_left()
	_asked += 1
	_drop()
	hide()

