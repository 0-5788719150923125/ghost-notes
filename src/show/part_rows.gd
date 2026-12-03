extends VBoxContainer
class_name PartRows

## PartRows - what a note may set of its format's parts, on the Format card ([FormatCard]): each settings row a part marks `note`
## ([method Format.note_rows]) as a control - a `num` its slider over its `range`, a `bool` its toggle, a `choice` its picker of
## `options`, a `seed` its number and Roll (0: the note's own), a `text` its words - its words the row's `label` and `blurb`; a
## `list` or a `map` kept and not drawn (another card's hand sets it, [method put]). Kept in the card's block as `parts` (`{part:
## {setting: value}}`, only what differs from the definition) and handed to the playing show as the document's `parts`, which the
## format lays over the definition's settings at once ([method Format.take_note]). A format whose parts mark no row has none.
##
## Test: tests/format/format_parts_check.gd (a note's settings of its parts).

signal noted(text: String)
## A setting changed by a hand, here or through [method put]: what it [param was] before.
signal value_changed(part: String, field: String, was: Variant)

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
		# (a row another card sets - its `set_on` - is kept here and drawn there)
		if row.has("set_on"):
			continue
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
			"seed":
				var line := HBoxContainer.new()
				line.add_theme_constant_override("separation", 6)
				var l := Label.new()
				l.text = label
				l.custom_minimum_size = Vector2(64, 0)
				l.add_theme_font_size_override("font_size", 12)
				line.add_child(l)
				var box := SpinBox.new()
				box.min_value = 0
				box.max_value = 99999
				box.step = 1
				box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				box.tooltip_text = tip
				box.set_value_no_signal(float(defined))
				box.value_changed.connect(func(v: float) -> void: _put(part, field, int(v)))
				line.add_child(box)
				var again := Button.new()
				again.text = "Roll"
				again.tooltip_text = String(row.get("roll", "Another, drawn at random."))
				again.pressed.connect(func() -> void: box.value = randi_range(1, 99999))
				line.add_child(again)
				add_child(line)
				_controls[part + "." + field] = box
			"text":
				var tf := TextField.new(label, String(row.get("empty", "")), tip)
				tf.text_changed.connect(func() -> void: _put(part, field, tf.text, TEXT_SETTLE))
				add_child(tf)
				_controls[part + "." + field] = tf


## How long a text row's words rest unchanged before the playing show is handed them (seconds).
const TEXT_SETTLE := 0.6


## Setting [param field] of [param part] set to [param value] by a hand: kept where it differs from the definition, and handed to
## the playing show.
func _put(part: String, field: String, value: Variant, settle := 0.0) -> void:
	var was: Variant = value(part, field)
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
	value_changed.emit(part, field, was)
	if _panel != null and _panel.has_method("touch"):
		_panel.call("touch")
	if settle > 0.0:
		_due = settle
	else:
		_publish()
	noted.emit("%s: %s" % [Registry.label(Format.REGISTRY, _key), _label_of(part, field)])


## What the note set handed to the playing show ([method Format.take_note]).
func _publish() -> void:
	_due = 0.0
	if _panel != null and _panel.has_method("publish_live_block"):
		_panel.call("publish_live_block", "parts", _set.duplicate(true))


func _process(delta: float) -> void:
	if _due > 0.0:
		_due -= delta
		if _due <= 0.0:
			_publish()


var _due := 0.0


## Setting [param field] of [param part] as the note has it (the definition's where it set none): what another card shows of a
## row this card keeps but does not draw (a desk's things, ticked on the Props card).
func value(part: String, field: String) -> Variant:
	var mine: Dictionary = _set.get(part, {})
	return mine[field] if mine.has(field) else _defined(part, field)


## ...and set by another card's hand ([method _put]).
func put(part: String, field: String, v: Variant) -> void:
	_put(part, field, v)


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
	var told: Dictionary = (block.get("parts", {}) as Dictionary).duplicate(true) if block.get("parts") is Dictionary else {}
	# (a setting a note kept in its block before it was a part's row - the row's `was` - taken into `parts` once, the note
	# written so)
	var moved := false
	for r in _rows:
		var was := String(((r as Dictionary)["row"] as Dictionary).get("was", ""))
		var part := String((r as Dictionary)["part"])
		if was.is_empty() or not block.has(was):
			continue
		var mine: Dictionary = told.get(part, {}) if told.get(part) is Dictionary else {}
		if not mine.has(String((r as Dictionary)["field"])):
			mine[String((r as Dictionary)["field"])] = block[was]
			told[part] = mine
			moved = true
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
		if c is SpinBox:
			(c as SpinBox).set_value_no_signal(float(v))
		elif c is TextField:
			(c as TextField).text = String(v)
		elif c is HSlider:
			var line := c.get_parent()
			Card.put_slider(c as HSlider, line.get_child(line.get_child_count() - 1) as Label, float(v))
		elif c is OptionButton:
			# before Button: an OptionButton is one, and a choice is no flag
			(c as OptionButton).select(maxi(0, (((r as Dictionary)["row"] as Dictionary).get("options", []) as Array).find(v)))
		elif c is Button:
			Card.put_toggle(c as Button, bool(v))
	if moved and _panel != null and _panel.has_method("touch"):
		_panel.call_deferred("touch")
