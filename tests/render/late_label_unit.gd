extends "res://tests/unit_case.gd"

## late_label_unit - words made where the app's thread may not touch a Label3D ([LateLabel]): nothing but their settings until
## they enter the tree, then a Label3D made from every setting put, and kept in step with each put after.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=late_label_unit`)
##
## - Before it enters the tree there is no Label3D (control: after, there is one), and its settings read back as a label's
##   properties do.
## - Entering, the label takes every setting put; a setting put after reaches it at once.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("late_label_unit")
	var w := LateLabel.new()
	w.put("text", "GOOD")
	w.pixel_size = 0.002
	w.put("modulate", Color.RED)
	var before := w.label == null and w.get_child_count() == 0
	_ok(before and w.text == "GOOD" and is_equal_approx(w.pixel_size, 0.002) and w.font != null,
		"before the tree it holds settings alone, read as a label's")
	w._enter_tree()
	_ok(w.label != null and w.label.text == "GOOD" and is_equal_approx(w.label.pixel_size, 0.002)
		and w.label.modulate == Color.RED, "entering, the label takes every setting put (control: none before)")
	w.text = "A LONGER LINE"
	_ok(w.label.text == "A LONGER LINE", "a setting put after reaches the label at once")
	w.free()
	print("late_label_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
