extends VBoxContainer
class_name PartRows

## PartRows - what a note may set of its format's parts, on the Format card ([FormatCard]): each settings row a part marks `note`
## ([method Format.note_rows]) as a control - a `num` its slider over its `range`, a `bool` its toggle, a `choice` its picker of
## `options` - its words the row's `label` and `blurb`. Kept in the card's block as `parts` (`{part: {setting: value}}`, only
## what differs from the definition) and handed to the playing show as the document's `parts`, which the format lays over the
## definition's settings at once ([method Format.take_note]). A format whose parts mark no row has none.
##
## Test: tests/formats/format_parts_check.gd (a note's settings of its parts).

signal noted(text: String)

var _key := ""
var _rows: Array = []
var _set := {}                          # what the note set: {part: {field: value}}, only where it differs from the definition
var _controls := {}                     # "part.field" -> its control
var _panel: Object = null               # the reading's panel (`document_parts`, `publish_live_block`), null in a test


## The card for format [param ctx]`.format`, the reading's panel its `workspace`; null where its parts mark no row.
static func for_note(ctx: Dictionary) -> PartRows:
	var key := String(ctx.get("format", ""))
	if Format.note_rows(key).is_empty():
		return null
	var card := PartRows.new()
	card._key = key
	card._panel = ctx.get("workspace")
	card._build()
	if card._panel != null and card._panel.get("document_parts") is Dictionary:
		(card._panel.get("document_parts") as Dictionary)["parts"] = func() -> Dictionary:
			return {"parts": card.capture().get("parts", {})} if is_instance_valid(card) else {}
	return card


func _build() -> void:
	add_theme_constant_override("separation", 6)
	_rows = Format.note_rows(_key)
	for r in _rows:
		var part := String((r as Dictionary)["part"])
		var field := String((r as Dictionary)["field"])
		var row: Dictionary = (r as Dictionary)["row"]
		var label := String(row.get("label", field))
		var tip := String(row.get("blurb", ""))
		var defined: Variant = (r as Dictionary)["defined"]
		match String(row.get("type", "")):
			"num":
				var lo := float((row["range"] as Array)[0])
				var hi := float((row["range"] as Array)[1])
				var step := float(row.get("step", (hi - lo) / 100.0))
				_controls[part + "." + field] = Card.slider_row(self, label, lo, hi, step, float(defined), tip,
					func(v: float) -> void: _put(part, field, v))
			"bool":
				var b := Button.new()
				b.toggle_mode = true
				b.tooltip_text = tip
				Card.toggle_look(b, &"format", label)
				Card.put_toggle(b, bool(defined))
				b.toggled.connect(func(on: bool) -> void: _put(part, field, on))
				add_child(b)
				_controls[part + "." + field] = b
			"choice":
				var o := OptionButton.new()
				o.tooltip_text = tip
				var options: Array = row.get("options", [])
				for opt in options:
					o.add_item(String(opt))
				o.select(maxi(0, options.find(defined)))
				o.item_selected.connect(func(i: int) -> void: _put(part, field, options[i]))
				var line := HBoxContainer.new()
				var l := Label.new()
				l.text = label
				l.custom_minimum_size = Vector2(72, 0)
				l.add_theme_font_size_override("font_size", 12)
				line.add_child(l)
				o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				line.add_child(o)
				add_child(line)
				_controls[part + "." + field] = o


## Setting [param field] of [param part] set to [param value] by a hand: kept where it differs from the definition, and handed to
## the playing show.
func _put(part: String, field: String, value: Variant) -> void:
	var defined: Variant = _defined(part, field)
	var mine: Dictionary = _set.get(part, {})
	if typeof(value) == typeof(defined) and value == defined \
			or (value is float and (defined is float or defined is int) and is_equal_approx(float(value), float(defined))):
		mine.erase(field)
	else:
		mine[field] = value
	if mine.is_empty():
		_set.erase(part)
	else:
		_set[part] = mine
	if _panel != null and _panel.has_method("publish_live_block"):
		_panel.call("publish_live_block", "parts", _set.duplicate(true))
	noted.emit("%s: %s" % [Registry.label(Format.REGISTRY, _key), _label_of(part, field)])


func _defined(part: String, field: String) -> Variant:
	for r in _rows:
		if String((r as Dictionary)["part"]) == part and String((r as Dictionary)["field"]) == field:
			return (r as Dictionary)["defined"]
	return null


func _label_of(part: String, field: String) -> String:
	for r in _rows:
		if String((r as Dictionary)["part"]) == part and String((r as Dictionary)["field"]) == field:
			return String(((r as Dictionary)["row"] as Dictionary).get("label", field))
	return field


## The block's `parts`: what the note set ({} where it set nothing).
func capture() -> Dictionary:
	return {"parts": _set.duplicate(true)} if not _set.is_empty() else {}


## ...and back: each setting the block's `parts` names shown on its control; one no row of the card has is left out.
func apply(block: Dictionary) -> void:
	_set = {}
	var told: Dictionary = block.get("parts", {}) if block.get("parts") is Dictionary else {}
	for r in _rows:
		var part := String((r as Dictionary)["part"])
		var field := String((r as Dictionary)["field"])
		var mine: Dictionary = told.get(part, {}) if told.get(part) is Dictionary else {}
		var v: Variant = mine.get(field, (r as Dictionary)["defined"])
		if mine.has(field):
			if not _set.has(part):
				_set[part] = {}
			(_set[part] as Dictionary)[field] = v
		var c: Control = _controls.get(part + "." + field)
		if c is HSlider:
			var line := c.get_parent()
			Card.put_slider(c as HSlider, line.get_child(line.get_child_count() - 1) as Label, float(v))
		elif c is Button:
			Card.put_toggle(c as Button, bool(v))
		elif c is OptionButton:
			(c as OptionButton).select(maxi(0, (((r as Dictionary)["row"] as Dictionary).get("options", []) as Array).find(v)))
