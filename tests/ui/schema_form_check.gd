extends "res://tests/check_case.gd"

## schema_form_check - a form's controls ([SchemaForm]).
##
##   godot --headless --path . --script res://tests/ui/schema_form_check.gd
##
## What it holds:
##   - a bounded number is a slider and its box: a drag is one edit, written as it ends (control: the steps of the drag write
##     nothing), the box writes what is typed, and unset both stand at the default, drawn as a value set is, with no ↺ (the
##     control: a value set has one);
##   - the box's edit is handed over after its press, so an owner that draws its form again never frees the box mid-press
##     (control: a slider's drag, handed over at once);
##   - a color is a picker, written `#rrggbb` once, handed over after it closes, so an owner that draws its form again never takes
##     the button out of its tree while it closes (control: a color dragged through writes nothing);
##   - a length is shown in the unit that suits it and written in meters, any unit typed into its box (control: what is no length
##     writes nothing);
##   - a reference is a choice among the names the context lists under its `of`, "" first;
##   - one row shape ([method SchemaForm.normalize]): a row with no type is typed by what it writes (a tonemap adjustment's and a
##     plain dial's sliders, a switch's box), and a choice with no options listed is a line (control: a row already in that shape
##     is left as it is).


func _initialize() -> void:
	_run.call_deferred()


## (A range says it changed on the next frame, so each change is awaited.)
func _run() -> void:
	var form := SchemaForm.new()
	root.add_child(form)
	var edits: Array = []
	form.edited.connect(func(k: String, v: Variant) -> void: edits.append([k, v]))
	var schema := {"fov": {"label": "Field of view", "type": "number", "min": 10.0, "max": 120.0, "step": 1.0, "default": 48.0,
		"blurb": "How wide."},
		"tint": {"label": "Tint", "type": "color", "default": "#ff0000", "blurb": "Its color."},
		"who": {"label": "Who", "type": "ref", "to": "actors", "blurb": "Whom it is aimed at."}}
	form.show_fields(schema, {"tint": "#00ff00"}, {"actors": ["blue", "red"]})
	var slide: HSlider = _first(form, "HSlider")
	var spin: SpinBox = _first(form, "SpinBox")
	var reset_of := func(key: String) -> Control: return (form._row_of[key] as Node).get_child(2) as Control
	_ok(slide != null and spin != null and is_equal_approx(slide.value, 48.0) and (slide.get_parent() as Control).modulate.a
		== 1.0 and (reset_of.call("fov") as Control).modulate.a == 0.0,
		"a bounded number unset is a slider and its box at the default, drawn as a value set is, with no ↺")
	_ok((reset_of.call("tint") as Control).modulate.a == 1.0, "control: a value set has its ↺")
	slide.drag_started.emit()
	slide.value = 60.0
	await process_frame
	slide.value = 70.0
	await process_frame
	_ok(edits.is_empty(), "the control: the steps of a drag write nothing")
	slide.drag_ended.emit(true)
	_ok(edits == [["fov", 70.0]] and is_equal_approx(spin.value, 70.0), "the drag is one edit, written as it ends: %s (box %s)"
		% [str(edits), spin.value])
	spin.value = 33.0
	await process_frame
	_ok(edits.back() == ["fov", 33.0] and is_equal_approx(slide.value, 33.0),
		"the box writes what is typed, the slider following: %s (slider %s)" % [str(edits.back()), slide.value])
	# The box's edit arrives after its press: an owner that draws its form again on an edit would free the box between its value
	# and its own repeat timer. Control: the slider's drag above, handed over at once
	var redraw := SchemaForm.new()
	root.add_child(redraw)
	var row := {"hold": {"type": "number", "label": "Hold", "default": 4.0, "min": 0.5, "max": 20.0, "step": 0.5}}
	var got: Array = []
	redraw.edited.connect(func(k: String, v: Variant) -> void:
		got.append([k, v])
		redraw.show_fields(row, {"hold": v}))
	redraw.show_fields(row, {"hold": 4.0})
	await process_frame
	var box: SpinBox = _first(redraw, "SpinBox")
	box.value = 4.5
	var during := got.size()
	await process_frame
	_ok(during == 0 and got.size() == 1 and box != _first(redraw, "SpinBox"),
		"the box's edit is handed over after its press, the form drawn again then (%d during, %d after)" % [during, got.size()])
	redraw.queue_free()
	await _length()
	var pick: ColorPickerButton = _first(form, "ColorPickerButton")
	_ok(pick != null and pick.color.is_equal_approx(Color("#00ff00")), "a color is a picker, showing what is written")
	var before := edits.size()
	pick.color = Color("#3366cc")
	pick.color_changed.emit(Color("#3366cc"))
	_ok(edits.size() == before, "the control: a color dragged through writes nothing")
	pick.popup_closed.emit()
	var closing := edits.size()
	await process_frame
	_ok(closing == before and edits.back() == ["tint", "#3366cc"],
		"written #rrggbb once the picker has closed, never while it closes (%d during): %s"
			% [closing - before, str(edits.back())])
	var ref: OptionButton = null
	for o in form.find_children("*", "OptionButton", true, false):
		if (o as OptionButton).item_count == 3:
			ref = o
	_ok(ref != null and ref.get_item_text(1) == "blue" and ref.get_item_text(2) == "red",
		"a reference is a choice among the names its context lists")
	# One row shape: a row with no type is typed by what it writes - a switch's bool a toggle, a tonemap adjustment (bounds) and a
	# number with no bounds (a dial) numbers with sliders - and a choice with its options listed is a pick, one with none a line;
	# control: a row already in this shape is left as it is
	var shapes := {"switch": {"label": "Switch", "default": false}, "words": {"label": "Words", "type": "text"},
		"exposure": Tonemaps.ADJUSTMENTS["exposure"], "slip": {"label": "Slip", "default": 0.45},
		"choice": {"label": "Kind", "type": "choice", "options": ["", "a", "b"]},
		"unlisted": {"label": "Named", "type": "choice", "default": "a"}}
	var n := {}
	for k: Variant in shapes:
		n[k] = SchemaForm.normalize(shapes[k])
	_ok(n["switch"]["type"] == "toggle" and n["words"]["type"] == "text" and n["exposure"]["type"] == "number"
		and n["slip"]["type"] == "number" and float(n["slip"]["max"]) == 1.0 and n["choice"]["type"] == "choice"
		and n["unlisted"]["type"] == "text",
		"every row is typed: %s" % str(n.values().map(func(r: Dictionary) -> String: return String(r["type"]))))
	var own := {"type": "number", "label": "Seconds", "min": 0.5, "max": 9.0, "default": 1.0}
	_ok(DataPath.same(SchemaForm.normalize(own), own), "the control: a row already in the shape is left as it is")
	form.show_fields(shapes, {})
	_ok(form.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).has_meta(&"toggle_words")
		).size() == 1 and form.find_children("*", "HSlider", true, false).size()
		== 2
		and form.find_children("*", "OptionButton", true, false).size() == 1,
			"drawn by each type's control: a switch, two sliders, a pick")
	form.queue_free()
	if _fails == 0:
		print("schema_form_check: ALL OK")
		quit(0)
		return
	print("schema_form_check: %d FAILED" % _fails)
	quit(1)


## A length's row: its box in the unit that suits it, any unit typed into it, a speed by the second.
func _length() -> void:
	var form := SchemaForm.new()
	root.add_child(form)
	var edits: Array = []
	form.edited.connect(func(k: String, v: Variant) -> void: edits.append([k, v]))
	form.show_fields({"tall": {"label": "Height", "type": "length", "min": 0.0, "max": 100000.0, "default": 450.0}},
		{"tall": 14.0})
	var box: LineEdit = _first(form, "LineEdit")
	var read := func(words: String) -> void:
		box.text = words
		box.focus_exited.emit()
		await process_frame
	_ok(box.text == "14 m", "a length is shown in the unit that suits it (%s)" % box.text)
	await read.call("2.3 km")
	_ok(edits.back() == ["tall", 2300.0] and box.text == "2.3 km", "another unit is typed, and meters written: %s" % str(edits))
	await read.call("8cm")
	_ok(edits.back() == ["tall", 0.08], "...a small one too: %s" % str(edits.back()))
	await read.call("tall")
	_ok(edits.size() == 2 and box.text == "8 cm", "control: what is no length writes nothing, the box as it was (%s)" % box.text)
	form.show_fields({"fast": {"label": "Speed", "type": "speed", "min": 0.0, "max": 100.0, "default": 0.5}}, {})
	box = _first(form, "LineEdit")
	_ok(box.text == "50 cm/s", "a speed is a length a second (%s)" % box.text)
	form.queue_free()


func _first(n: Node, cls: String) -> Node:
	var found := n.find_children("*", cls, true, false)
	return found[0] if not found.is_empty() else null
