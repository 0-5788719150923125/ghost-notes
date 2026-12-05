extends Window
class_name DesignWindow

## DesignWindow - a painted design's elements as rows (next/editing.md step 4): reorder, move to a beat, re-time, remove.
##
## Each element of each design (`skin.json`, [Skins]) is a line - its id, the layer it lays, the tool and how, the pot, its place
## among the rest (up, down) and remove - over what may change of it, drawn by the one form: the beat it is laid in and the
## seconds it may take, written into its plan as they are moved. Apply hands the design back to whoever opened it ([member take]),
## who writes it as a hand's version and makes the work again from it; the elements' own programs (the host's) are untouched -
## only which run, when and for how long.

## What may change of an element, kept in its `plan` (its beat's options are the beats it may be laid in).
const ROWS := {
	"beat": {"type": "choice", "label": "Beat", "blurb": "The beat it is laid in."},
	"seconds": {"type": "seconds", "label": "Seconds", "min": 0.5, "max": 600.0, "default": 10.0,
		"blurb": "The seconds it may take."},
}

## (doc: Dictionary) -> String: the design written, "" when it was, else why not.
var take: Callable = Callable()

var _doc := {}
var _beats: Array = []
var _list: VBoxContainer
var _said: Label
var _forms: Array = []         # each element's form, in order


func _init() -> void:
	visible = false
	transient = true
	min_size = Vector2i(820, 440)
	title = "The design's elements"
	close_requested.connect(hide)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	for side: Variant in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	bg.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)
	_said = Label.new()
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.modulate = Color(1.0, 0.75, 0.45)
	_said.visible = false
	col.add_child(_said)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(hide)
	foot.add_child(cancel)
	var apply_b := Button.new()
	apply_b.text = "Apply"
	apply_b.tooltip_text = "Write the design as yours (what stood a version back) and make the work again from it."
	apply_b.pressed.connect(func() -> void: apply())
	foot.add_child(apply_b)


## Open on design document [param doc] (`skin.json`), its elements' beats chosen among [param beats] ("intro", "1", ... "close").
func open_on(doc: Dictionary, beats: Array, over: Node) -> void:
	_doc = doc.duplicate(true)
	_beats = beats
	_said.visible = false
	_build()
	if not is_inside_tree():
		over.add_child(self)
	TextField.pop_up(self, over, Vector2(0.72, 0.78))


func _build() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_forms = []
	var designs: Array = _doc.get("designs", []) if _doc.get("designs") is Array else []
	for gi in designs.size():
		var els: Array = (designs[gi] as Dictionary).get("elements", []) if designs[gi] is Dictionary else []
		for ei in els.size():
			var e: Dictionary = els[ei] if els[ei] is Dictionary else {}
			var plan: Dictionary = e.get("plan", {}) if e.get("plan") is Dictionary else {}
			var head := HBoxContainer.new()
			var l := Label.new()
			l.text = "%s  ·  %s  ·  %s, %s  ·  %s" % [String(e.get("id", "")), String(e.get("stage", "")),
				String(plan.get("part", "")), String(plan.get("how", "")), String(plan.get("pot", ""))]
			l.clip_text = true
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head.add_child(l)
			for glyph: Variant in ["↑", "↓", "✕"]:
				var b := Button.new()
				b.text = glyph
				b.flat = true
				b.tooltip_text = {"↑": "Laid before the one above it", "↓": "Laid after the one below it",
					"✕": "Not laid at all"}[glyph]
				b.pressed.connect(_press.bind(gi, ei, glyph))
				head.add_child(b)
			_list.add_child(head)
			if e.get("plan") is Dictionary:
				var form := SchemaForm.bound(ROWS.merged({"beat": (ROWS["beat"] as Dictionary).merged({"options": _beats})},
					true),
					func(k: String) -> Variant: return plan.get(k), func(k: String, v: Variant) -> void: plan[k] = v)
				_list.add_child(form)
				_forms.append(form)


func _press(gi: int, ei: int, glyph: String) -> void:
	var els: Array = ((_doc["designs"] as Array)[gi] as Dictionary)["elements"]
	match glyph:
		"✕":
			els.remove_at(ei)
		"↑":
			if ei > 0:
				var e: Variant = els[ei]
				els.remove_at(ei)
				els.insert(ei - 1, e)
		"↓":
			if ei < els.size() - 1:
				var e: Variant = els[ei]
				els.remove_at(ei)
				els.insert(ei + 1, e)
	_build()


## Apply: the design as the rows say, handed over; written, the window closes - refused, it stays, saying why.
func apply() -> String:
	var err: String = take.call(_doc.duplicate(true)) if take.is_valid() else "nothing here can take it"
	if err.is_empty():
		hide()
	else:
		_said.text = "Not written: " + err
		_said.visible = true
	return err


## The design as it stands in the rows (for a test).
func design() -> Dictionary:
	return _doc.duplicate(true)
