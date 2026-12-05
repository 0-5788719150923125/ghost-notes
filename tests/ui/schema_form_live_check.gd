extends SceneTree

## schema_form_live_check - a live form and the order of its rows ([member SchemaForm.live], [member SchemaForm.rows]).
##
##   godot --headless --path . --script res://tests/ui/schema_form_live_check.gd
##
## What it holds:
##   - a live bound form writes every step of a drag, and the form is not drawn again until the hand lets go: the slider dragged
##     stays the one in the tree through the steps, and after the release the row is drawn again, set (control: the same drag on
##     a form that is not live writes once, as it ends);
##   - a live color writes each color while its picker is open, the button kept until it closes;
##   - rows are drawn in their order, and the same rows in another order are drawn again so (control: the two orders compare
##     equal as dictionaries, so the order alone is what draws them again).

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rows := {"a": {"type": "fraction", "label": "A"}, "b": {"type": "fraction", "label": "B"},
		"tint": {"type": "color", "label": "Tint", "default": "#ff0000"}}
	var held := {}
	var writes: Array = []
	var live := SchemaForm.bound(rows, func(k: String) -> Variant: return held.get(k),
		func(k: String, v: Variant) -> void:
			held[k] = v
			writes.append([k, v]))
	live.live = true
	root.add_child(live)
	var slide := _first(live, "HSlider") as HSlider
	slide.drag_started.emit()
	for v: float in [0.2, 0.5, 0.8]:
		slide.value = v
		await process_frame
	_ok(writes == [["a", 0.2], ["a", 0.5], ["a", 0.8]] and slide.is_inside_tree() and slide == _first(live, "HSlider"),
		"a live drag writes each step, the slider kept through them: %s" % str(writes))
	slide.drag_ended.emit(true)
	await process_frame
	await process_frame
	var again := _first(live, "HSlider") as HSlider
	_ok(again != slide and is_equal_approx(again.value, 0.8) and again.get_parent().modulate.a == 1.0,
		"after the release the row is drawn again, set at 0.8")

	var still := {}
	var once: Array = []
	var calm := SchemaForm.bound(rows, func(k: String) -> Variant: return still.get(k),
		func(k: String, v: Variant) -> void:
			still[k] = v
			once.append([k, v]))
	root.add_child(calm)
	var other := _first(calm, "HSlider") as HSlider
	other.drag_started.emit()
	for v: float in [0.2, 0.5, 0.8]:
		other.value = v
		await process_frame
	other.drag_ended.emit(true)
	_ok(once == [["a", 0.8]], "the control: a form that is not live writes the drag once, as it ends: %s" % str(once))

	writes.clear()
	var pick := _first(live, "ColorPickerButton") as ColorPickerButton
	pick.pressed.emit()
	for c: String in ["#3366cc", "#33cc66"]:
		pick.color_changed.emit(Color(c))
		await process_frame
	_ok(writes == [["tint", "#3366cc"], ["tint", "#33cc66"]] and pick == _first(live, "ColorPickerButton"),
		"a live color writes each color while its picker is open, the button kept: %s" % str(writes))
	pick.popup_closed.emit()
	await process_frame
	await process_frame
	_ok(_first(live, "ColorPickerButton") != pick, "once it closes the form is drawn again")

	var order := {"b": rows["b"], "tint": rows["tint"], "a": rows["a"]}
	_ok(order == live.rows, "the control: the rows in another order compare equal as dictionaries")
	live.rows = order
	live.refresh()
	_ok(_labels(live) == ["B", "Tint", "A"], "the rows in another order are drawn again so: %s" % str(_labels(live)))

	print("schema_form_live_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _labels(form: SchemaForm) -> Array:
	var out: Array = []
	for row: Node in form.get_children():
		if not row.is_queued_for_deletion():
			out.append((row.get_child(0) as Label).text)
	return out


func _first(n: Node, cls: String) -> Node:
	for c: Node in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c.is_class(cls):
			return c
		var got := _first(c, cls)
		if got != null:
			return got
	return null
