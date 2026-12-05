extends SceneTree

## mask_panel_check - the Masking panel's options are one live form ([SchemaForm] over [constant MaskSession.KNOBS]).
##   godot --headless --path . --script res://tests/masking/mask_panel_check.gd
##
## - The editor makes no slider of its own: every slider on its panel is a row of the form, and the wheel moves none of them.
## - Only the effect's knobs show, named as it means them: clown's Smear and Wear, then snow's Sensitivity and Gust once the
##   marker's effect changes, clown's Bleed gone.
## - Energy sorts the rows fullest first, a knob with no slider below every slider; A → Z sorts them by label.
## - A drag is live and never moves a row: each step writes the marker (the preview follows the hand), the slider dragged stays
##   the one drawn, and the rows keep their order through the release. The control: picking the marker again sorts it anew,
##   and the dragged row moves - the order the drag would have made had it sorted.
##
## The session is made here and never saved (it has no path); no author's session is opened.

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# (by path, as the editor names the autoloads: a class named here would compile before them)
	var ed: Node = load("res://src/masking/mask_editor.gd").new()
	var s := MaskSession.new()
	s.duration = 10.0
	var m := {}
	for k: String in MaskSession.VECTOR_FIELDS:
		m[k] = MaskSession.DEFAULTS.get(k, 0.0)
	m["effect_a"] = float(MaskSession.EFFECT_CLOWN)
	m["fx_density"] = 0.0
	s.markers.append(m)
	ed.session = s
	root.add_child(ed)
	ed._timeline = MaskTimeline.new()
	ed.add_child(ed._timeline)
	ed._build_panel()
	ed._select_marker(m)
	await _frames()
	var form: SchemaForm = ed._form

	var all := _of(ed, "HSlider")
	var ours := _of(form, "HSlider")
	_ok(not ours.is_empty() and all.size() == ours.size(), "every slider on the panel is the form's (%d of %d)"
		% [ours.size(), all.size()])
	_ok(all.all(func(h: HSlider) -> bool: return not h.scrollable), "the wheel moves no slider")
	var labels := _labels(form)
	_ok(labels.has("Smear") and labels.has("Wear") and labels.has("Bleed") and not labels.has("Contrast")
		and not labels.has("Pan X"), "clown's knobs show, as clown names them: %s" % str(labels))

	# Energy: fullest first, then what has no slider
	var fills: Array = []
	for key: String in form.rows:
		fills.append(ed._fill(form.rows[key] as Dictionary, ed._knob(key, m)))
	var falling := true
	for i in range(1, fills.size()):
		falling = falling and float(fills[i]) <= float(fills[i - 1]) + 1e-6
	_ok(falling and float(fills.back()) < 0.0 and labels.slice(-2) == ["Kind", "Region"],
		"Energy: rows fullest first, Kind and Region (no slider) last: %s" % str(labels))

	# A live drag on Wear, at the bottom of the sliders
	var before := _labels(form)
	var slide: HSlider = _of(form._row_of["fx_density"] as Node, "HSlider")[0]
	slide.drag_started.emit()
	var seen: Array = []
	for v: float in [0.3, 0.6, 1.0]:
		slide.value = v
		seen.append(float(m["fx_density"]))
		await process_frame
	_ok(seen == [0.3, 0.6, 1.0], "each step of the drag writes the marker: %s" % str(seen))
	_ok(is_instance_valid(slide) and slide.is_inside_tree() and _labels(form) == before,
		"during the drag the slider stays the one drawn and no row moves")
	slide.drag_ended.emit(true)
	await _frames()
	_ok(_labels(form) == before and is_equal_approx(float(form.value("fx_density")), 1.0),
		"after the release the rows keep their order, Wear at 1: %s" % str(_labels(form)))
	ed._select_marker(m)
	await _frames()
	var after := _labels(form)
	_ok(after != before and after.find("Wear") < before.find("Wear"),
		"the control: picking the marker again sorts it anew, Wear risen (%d -> %d)" % [before.find("Wear"), after.find("Wear")])

	# A → Z
	ed._sort_dropdown.select(0)
	ed._sort_dropdown.item_selected.emit(0)
	await _frames()
	var az := _labels(form)
	var sorted := az.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return a.nocasecmp_to(b) < 0)
	_ok(az == sorted, "A → Z sorts the rows by label: %s" % str(az))

	# Another effect: its knobs, its names
	ed._edit("effect_a", float(MaskSession.EFFECT_SNOW))
	await _frames()
	var snow := _labels(form)
	_ok(snow.has("Sensitivity") and snow.has("Gust") and snow.has("Wind X") and not snow.has("Bleed")
		and not snow.has("Smear"), "snow's knobs replace clown's, as snow names them: %s" % str(snow))

	ed.queue_free()
	await _frames()
	print("mask_panel_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _frames() -> void:
	for i in 3:
		await process_frame


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


## The form's row labels, top to bottom.
func _labels(form: SchemaForm) -> Array:
	var out: Array = []
	for row: Node in form.get_children():
		if not row.is_queued_for_deletion():
			out.append((row.get_child(0) as Label).text)
	return out


func _of(n: Node, cls: String) -> Array:
	var out: Array = []
	if n.is_class(cls) and not n.is_queued_for_deletion():
		out.append(n)
	for c: Node in n.get_children():
		out.append_array(_of(c, cls))
	return out
