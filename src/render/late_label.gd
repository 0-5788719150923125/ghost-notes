extends Node3D
class_name LateLabel

## LateLabel - words laid on a thing, made where the app's thread may not touch a [Label3D]: a thing built off the tree on a
## worker. Its settings are kept here ([method put], a [Label3D]'s property names), and the [Label3D] is made from them as this
## enters the tree - always on the app's thread - then kept in step with every setting put after. A [Label3D] set on a worker
## queues its own layout onto the app's thread, which lays it out while the worker is still setting it, and the engine crashes.
##
## Test: tests/render/late_label_unit.gd.

## The label's settings as put, by [Label3D] property name.
var settings := {}
## The label made from them once this is in the tree; null before.
var label: Label3D = null


## The label's setting [param prop] put to [param value]: kept, and set on the label at once where it is made.
func put(prop: String, value: Variant) -> void:
	settings[prop] = value
	if label != null:
		label.set(prop, value)


## Its words, the font they are set in (the engine's own where none was put), its size, scale, width and line spacing, as a
## [Label3D]'s own
## properties read: through [method put].
var text: String:
	get: return String(settings.get("text", ""))
	set(v): put("text", v)
var font: Font:
	get:
		var f: Variant = settings.get("font")
		return f if f is Font else ThemeDB.fallback_font
	set(v): put("font", v)
var font_size: int:
	get: return int(settings.get("font_size", 32))
	set(v): put("font_size", v)
var pixel_size: float:
	get: return float(settings.get("pixel_size", 0.005))
	set(v): put("pixel_size", v)
var width: float:
	get: return float(settings.get("width", 500.0))
	set(v): put("width", v)
var line_spacing: float:
	get: return float(settings.get("line_spacing", 0.0))
	set(v): put("line_spacing", v)


func _enter_tree() -> void:
	if label != null:
		return
	label = Label3D.new()
	label.name = "label"
	for k: Variant in settings:
		label.set(String(k), settings[k])
	add_child(label)
