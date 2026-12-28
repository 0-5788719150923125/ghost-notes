extends VBoxContainer
class_name SchemaForm

## SchemaForm - rows of controls built from rows of fields, for editing one map of data.
##
## A registry says what can be set - each field's label, type, default, bounds or choices, and a sentence
## for its tooltip ([constant Storyboard.ENTRY], [constant Actions.ARGS], [constant Cast.PARAMS]) - and
## this draws a row for each, so a field added to a table is a control in every editor that shows that
## table. Nothing here knows what a storyboard is.
##
## It edits nothing itself. A row moved raises [signal edited] with the field's key and its new value,
## and whoever owns the data makes the edit (a new tree, [DataPath]) and shows the result again with
## [method show_fields]. The form never holds a value the data does not.
##
## Unset is a value. A key the map does not have means "the default", so a row shows the default, and a row whose key is
## written carries an unset button, ↺ ([signal edited] with null): the button alone tells a value set from a default, every
## value drawn alike. Writing a default explicitly and leaving it unset are different things, and both are kept.
##
## Each row names a type of `data/types.json` ([Types]) and is drawn by its type's `control`: `toggle`, `choice`, `number`,
## `seed`, `text`, `scene` (a choice among [code]context.scenes[/code]), `actor` (one of [code]context.actors[/code]),
## `targets` (some of them; none is everyone), `sampled` (a number, or a range `lo..hi` sampled once per instance), `vec3`
## (three of those, `x, y, z`), `pair` (two plain numbers, `x, z`) and `data` (anything else, as JSON). A key the map has and
## the table does not gets a row by what its value is ([method infer]).
##
## A bounded number is a slider beside its box: dragged, it is one edit, written as the drag ends, and unset, it stands at the
## default and sets the value only once moved. `color` is a picker, written `#rrggbb` once it closes; `ref` a choice among the
## names the context lists under the field's `of` (an actor, a thing, a point), "" unsetting it. A `choice` picks among its
## `options`, listed on the row (its owner fills them in from their table where they are another's: [method
## Surroundings.fields_of]) or, where it says `options_of`, among the names the context lists under that; its `labels` name its
## options where they say more than the key, and its `tips` say each on hover.
##
## A card's settings are a bound form ([method bound]): a const of rows, each naming a type in `data/types.json` and writing only
## its own overrides, read and written through its owner's two callables, so a card holds no control of its own. Rows are drawn in
## their order. A [member live] form writes every step of a drag, for an owner that shows each one as it comes.

## A table of fields may be a file of data/forms/ ([constant ROWS]; `Data.read("forms", "act")`).

## What a file of data/forms/ holds ([Data]): each field of one kind of thing by its key, in the order a form draws them.
const ROWS := {"type": "map", "of": {"type": "record", "fields": {
	"type": {"type": "key", "required": true, "blurb": "Its type, data/types.json."},
	"label": {"type": "text", "required": true, "blurb": "Its name on the form."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is, said on hover."},
	"default": {"blurb": "What it is where nothing sets it."},
	"min": {"type": "number", "blurb": "The least it may be."},
	"max": {"type": "number", "blurb": "The most it may be."},
	"step": {"type": "number", "blurb": "How its dial steps."},
	"options": {"type": "list", "of": {"type": "key"}, "blurb": "For a `choice`: what it is one of."},
	"placeholder": {"type": "text", "blurb": "For a `text`: what stands in its box while it is empty."},
	"labels": {"type": "map", "of": {"type": "text"},
		"blurb": "Each option as a person reads it, where its key does not say it."},
	"roll": {"type": "data", "blurb": "What a roll draws it from ([Roll]): a list of options or colors, or [least, most, step]."},
	"at": {"type": "list", "of": {"type": "data"}, "blurb": "Where its value lies in the thing's description ([Described])."},
	"also": {"type": "list", "of": {"type": "data"}, "blurb": "What else its value writes there ([Described])."},
	"whole": {"type": "list", "of": {"type": "key"}, "blurb": "The options standing for all its path begins at ([Described])."},
	"keeps": {"type": "list", "of": {"type": "key"}, "blurb": "The rows that stay where it changes ([Described])."},
	"other": {"type": "key", "blurb": "The option a value of none of them is shown as ([Described])."},
	"where": {"type": "map", "of": {"type": "list", "of": {"type": "data"}},
		"blurb": "What other rows must be for it to apply ([Described])."},
	"unless": {"type": "map", "of": {"type": "list", "of": {"type": "data"}},
		"blurb": "What other rows must not be ([Described])."},
	"to": {"type": "key", "blurb": "For a `ref`: the names it is one of, as the form's context lists them."},
	"line": {"type": "toggle", "blurb": "A text that is one line, whatever was written."},
	"options_of": {"type": "key", "blurb": "For a `choice`: its options, as the form's context lists them."},
	"told": {"type": "map", "of": {"type": "told"}, "blurb": "Its options as an agent that picks one is told them."},
	"of": {"type": "data", "blurb": "For a `list`: what each is, a row's type and options ([method Described.safe])."},
	"least": {"type": "whole", "blurb": "...the fewest it may be: fewer, and it is its default."},
	"most": {"type": "whole", "blurb": "...and the most: the first so many."},
	"needed": {"type": "key", "blurb": "The line said where nothing is written at its place ([method Described.lacking])."},
	"each": {"type": "key",
		"blurb": "For a `map` that says something of each of those it is asked for: the line said of one it has nothing of."},
	"rows": {"type": "data", "blurb": "...and what it says of one, rows as these are."},
	"from": {"type": "list", "of": {"type": "data"},
		"blurb": "Where in what is made so far its default lies ([method Described.safe])."},
	"when": {"type": "list", "blurb": "What it is where other rows are something ([method Described.safe]).",
		"of": {"type": "record", "fields": {
		"where": {"type": "map", "of": {"type": "list", "of": {"type": "data"}}, "blurb": "What they must be."},
		"unless": {"type": "map", "of": {"type": "list", "of": {"type": "data"}}, "blurb": "What they must not be."},
		"default": {"blurb": "Its default then."}, "be": {"blurb": "What it is then, whatever was written."}}}}}}}

## A row was moved: the field's key and its new value; null unsets the key.
signal edited(key: String, value: Variant)

const LABEL_W := 92.0
## How much a number box's arrows and margins take beside its figures (px).
const SPIN_ARROWS := 34.0
## The longest words a line shows whole in a form that is only read; longer ones stand wrapped.
const READ_LINE := 26

## Rows are shown, never changed (a storyboard read from a file; a sound not yet made): a bound form drawn again so.
## The card family whose color a toggle row takes ([method Card.toggle_look]).
var family: StringName = &"paper"
var read_only := false:
	set(on):
		read_only = on
		_shown = null
		refresh()
## A bound form's rows (key -> row, [method bound]), drawn in their order: its owner may change one (a default a roll drew) or
## their order and [method refresh].
var rows := {}
## A slider or a color writes as the hand moves it, not once it lets go (a preview drawn at every step); the form is drawn again
## only after the hand lets go, so a row never goes from under it.
var live := false
## Rows set side by side, this many to a line, each its short label over its control and a number's slider alone (its value said
## on hover; a right-click unsets it): a long list of small dials, such as a face's shapes, kept in little room. 1: a row a line.
var columns := 1

var _building := false
var _held := false               # a hand on a live row: [method refresh] waits for it
var _boxes: Array = []           # each number box's text, for the keys let go of on a click elsewhere ([method _input])
var _read := Callable()          # a bound form's owner's values: (key) -> value, null for unset
var _context := {}
var _shown: Variant = null       # [rows, values] as last drawn: drawn again only where one changed
var _hidden := {}                # the keys whose rows are hidden ([method show_row])
var _row_of := {}                # key -> its row
var _grid: GridContainer = null  # the rows' grid where [member columns] is over 1


## A form that reads and writes for its owner: each of [param p_rows] (key -> row) shows what [param read] (`(key) -> Variant`)
## holds, unset (at its default) where that is null or the row's unset value; a row moved hands [param write] (`(key,
## value)`) its value, and its reset the unset value. A row's unset value is its default, or its `unset` where the owner holds
## another for it (its dial at its default where it lands once moved). [method refresh] shows what the owner holds now.
static func bound(p_rows: Dictionary, read: Callable, write: Callable, context := {}) -> SchemaForm:
	var form := SchemaForm.new()
	form.rows = p_rows.duplicate(true)
	form._read = read
	form._context = context
	form.edited.connect(func(key: String, value: Variant) -> void:
		write.call(key, value if value != null else form.unset_of(key))
		# drawn again once the control that was moved is done with its own signal
		form.refresh.call_deferred())
	form.refresh()
	return form


## A bound form shows what its owner holds now: drawn again only where a value, a row or their order changed.
func refresh() -> void:
	if not _read.is_valid() or _held:
		return
	var values := {}
	for key: Variant in rows:
		var v: Variant = _read.call(key)
		if v != null and not _same(v, unset_of(String(key))):
			values[key] = v
	var now := [rows.keys(), rows, values]
	if now == _shown:
		return
	_shown = now.duplicate(true)
	show_fields(rows, values, _context)


## What row [param key] of a bound form stands at: what its owner holds, else the row's default.
func value(key: String) -> Variant:
	var v: Variant = _read.call(key) if _read.is_valid() else null
	return v if v != null and not _same(v, unset_of(key)) else default_of(key)


## Row [param key] moved to [param v] as a hand moves it ([signal edited]; null unsets it).
func edit(key: String, v: Variant) -> void:
	_emit(key, v)


## Row [param key] shown ([param on]) or hidden, as it is drawn again too.
func show_row(key: String, on: bool) -> void:
	if on:
		_hidden.erase(key)
	else:
		_hidden[key] = true
	if is_instance_valid(_row_of.get(key)):
		(_row_of[key] as Control).visible = on


## Row [param key]'s default, its type's where it writes none.
func default_of(key: String) -> Variant:
	return Types.resolve(normalize(rows.get(key, {}) as Dictionary)).get("default")


## What row [param key]'s owner holds while it is unset ([method bound]).
func unset_of(key: String) -> Variant:
	var row: Dictionary = rows.get(key, {})
	return row["unset"] if row.has("unset") else default_of(key)


static func _same(a: Variant, b: Variant) -> bool:
	if _is_num(a) and _is_num(b):
		return is_equal_approx(float(a), float(b))
	return typeof(a) == typeof(b) and a == b


func _init() -> void:
	add_theme_constant_override("separation", 4)


## Show [param values] through [param schema] (key -> field row, in order). [param context]:
## `scenes` and `actors`, the choices the `scene` and `targets` types offer; `extra` true adds a
## row for each key the map has and the table does not.
func show_fields(schema: Dictionary, values: Dictionary, context := {}) -> void:
	_building = true
	_held = false
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_boxes = []
	_row_of = {}
	_grid = null
	if columns > 1:
		_grid = GridContainer.new()
		_grid.columns = columns
		_grid.add_theme_constant_override("h_separation", 8)
		_grid.add_theme_constant_override("v_separation", 2)
		add_child(_grid)
	for key: Variant in schema:
		_add_row(String(key), schema[key] as Dictionary, values, context)
	if bool(context.get("extra", false)):
		for key: Variant in values:
			if not schema.has(key):
				_add_row(String(key), infer(String(key), values[key]), values, context)
	_building = false


## One row shape: what this form reads - `type`, `label`, `blurb`, `default`,
## and `min`/`max`/`step`, `options` or `of` as its type has them. A row that names its type is read as it is, but a
## `choice` with no `options` listed or named, which is a line of text (a scene's names its table: [method SceneRoster.fields_of]
## lists its options first). A row with no type is typed by what it writes: the Look's tonemap adjustments
## (`min`/`max`/`step`) a number, a number with no bounds a dial from 0 to 1, a bool a toggle, a string
## text, anything else data.
static func normalize(row: Dictionary) -> Dictionary:
	var out := row.duplicate()
	match String(row.get("type", "")):
		"choice":
			if not (row.get("options") is Array) and not row.has("options_of"):
				out["type"] = "text"
		"":
			if row.has("min") and row.has("max"):
				out["type"] = "number"
			elif typeof(row.get("default")) in [TYPE_INT, TYPE_FLOAT]:
				out["type"] = "number"
				out["min"] = 0.0
				out["max"] = 1.0
			elif row.get("default") is bool:
				out["type"] = "toggle"
			elif row.get("default") is String:
				out["type"] = "text"
			else:
				out["type"] = "data"
	return out


## A field row for a value no table describes: a switch, a number, a line of text, or JSON.
static func infer(key: String, value: Variant) -> Dictionary:
	var row := {"label": key.capitalize(), "default": null, "blurb": "`%s`, as written." % key}
	match typeof(value):
		TYPE_BOOL:
			row["type"] = "toggle"
		TYPE_INT, TYPE_FLOAT:
			row["type"] = "sampled"
		TYPE_STRING, TYPE_STRING_NAME:
			row["type"] = "text"
		_:
			row["type"] = "vec3" if is_vec3(value) else ("sampled" if is_range(value) else "data")
	return row


## A range, `{"roll": [lo, hi]}` ([method Storyboard.sample]).
static func is_range(v: Variant) -> bool:
	return Roll.is_range(v)


## Three components, each a number or a range.
static func is_vec3(v: Variant) -> bool:
	if not (v is Array) or (v as Array).size() != 3:
		return false
	for c: Variant in v as Array:
		if not (_is_num(c) or is_range(c)):
			return false
	return true


## A number or a range as a person types it: `0.3`, or `0.3..0.4`.
static func num_text(v: Variant) -> String:
	if is_range(v):
		return "%s..%s" % [_trim(float(v["roll"][0])), _trim(float(v["roll"][1]))]
	return _trim(float(v)) if _is_num(v) else ""


## ...and read back: a number, a range `{"roll": [lo, hi]}`, or null for text that is neither.
static func parse_num(text: String) -> Variant:
	var t := text.strip_edges().trim_prefix("[").trim_suffix("]")
	for sep: Variant in ["..", ","]:
		if t.contains(sep):
			var parts := t.split(sep, false)
			if parts.size() == 2 and parts[0].strip_edges().is_valid_float() and parts[1].strip_edges().is_valid_float():
				return {"roll": [_number(parts[0]), _number(parts[1])]}
			return null
	return _number(t) if t.is_valid_float() else null


## Three components as a person types them: `0, 0, 4` (a component may be a range, `0.3..0.4`).
static func vec3_text(v: Variant) -> String:
	if not is_vec3(v):
		return ""
	var parts := PackedStringArray()
	for c: Variant in v as Array:
		parts.append(num_text(c))
	return ", ".join(parts)


## Two numbers as a person types them, `x, z` - a place on a table in centimeters, say. "" for anything else.
static func pair_text(v: Variant) -> String:
	if not (v is Array) or (v as Array).size() != 2 or not _is_num((v as Array)[0]) or not _is_num((v as Array)[1]):
		return ""
	return "%s, %s" % [num_text((v as Array)[0]), num_text((v as Array)[1])]


## ...and read back: `[x, z]`, or null for text that is not two numbers.
static func parse_pair(text: String) -> Variant:
	var parts := text.strip_edges().trim_prefix("[").trim_suffix("]").split(",", false)
	if parts.size() != 2 or not parts[0].strip_edges().is_valid_float() or not parts[1].strip_edges().is_valid_float():
		return null
	return [float(parts[0]), float(parts[1])]


## ...and read back: `[x, y, z]`, or null for text that is not three components.
static func parse_vec3(text: String) -> Variant:
	var parts := text.strip_edges().trim_prefix("[").trim_suffix("]").split(",", false)
	if parts.size() != 3:
		return null
	var out: Array = []
	for p in parts:
		var c: Variant = parse_num(p)
		if c == null:
			return null
		out.append(c)
	return out


static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


## A whole number stays an int, as the YAML it was read from had it.
static func _number(text: String) -> Variant:
	var t := text.strip_edges()
	return int(t) if t.is_valid_int() else float(t)


static func _trim(f: float) -> String:
	return str(int(f)) if is_equal_approx(f, roundf(f)) and absf(f) < 1e9 else str(snappedf(f, 0.0001))


func _add_row(key: String, raw: Dictionary, values: Dictionary, context: Dictionary) -> void:
	var field := Types.resolve(normalize(raw))
	if _grid != null:
		_add_cell(key, field, values, context)
		return
	var row := Controls.row(6)
	row.visible = not _hidden.has(key)
	_row_of[key] = row
	add_child(row)
	var label := Controls.label(String(field.get("label", key)), 12)
	label.tooltip_text = String(field.get("blurb", ""))
	label.custom_minimum_size = Vector2(LABEL_W, 0)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.clip_text = true
	row.add_child(label)
	var has := values.has(key)
	var value: Variant = values[key] if has else field.get("default")
	var control := _control(key, field, value, has, context)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.tooltip_text = String(field.get("blurb", ""))
	row.add_child(control)
	var reset := Controls.button("↺", "Unset: back to the default.", func() -> void: edited.emit(key, null))
	reset.flat = true
	reset.disabled = not has or read_only
	reset.modulate.a = 1.0 if has and not read_only else 0.0
	row.add_child(reset)


# Row [param key] as a cell of the grid ([member columns]): its label small over its control.
func _add_cell(key: String, field: Dictionary, values: Dictionary, context: Dictionary) -> void:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.visible = not _hidden.has(key)
	_row_of[key] = cell
	_grid.add_child(cell)
	var label := Controls.label(String(field.get("label", key)), 11)
	label.tooltip_text = String(field.get("blurb", ""))
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.clip_text = true
	cell.add_child(label)
	var has := values.has(key)
	var control := _control(key, field, values[key] if has else field.get("default"), has, context)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_child(control)
	cell.gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and not read_only:
			edited.emit(key, null))


func _control(key: String, field: Dictionary, value: Variant, has: bool, context: Dictionary) -> Control:
	match String(field.get("control", "data")):
		"toggle":
			var box := Button.new()
			box.toggle_mode = true
			box.button_pressed = bool(value) if value != null else false
			Card.toggle_look(box, family, "On")
			box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			box.disabled = read_only
			box.focus_mode = Control.FOCUS_NONE
			box.toggled.connect(func(on: bool) -> void: _emit(key, on))
			return box
		"choice":
			var options: Variant = field["options"] if field.has("options") else context.get(field.get("options_of", ""), [])
			return _choice(key, options as Array, String(value) if value != null else "",
				field.get("labels", {}) as Dictionary, field.get("tips", {}) as Dictionary)
		"scene":
			return _choice(key, context.get("scenes", []) as Array, String(value) if value != null else "")
		"actor":
			return _choice(key, [""] + (context.get("actors", []) as Array), String(value) if value != null else "")
		"number":
			# (a slider for one number: a range sampled once, `[lo, hi]`, or a value from a def stays the line it was)
			if field.has("min") and field.has("max") and (value == null or typeof(value) in [TYPE_INT, TYPE_FLOAT]) \
					and typeof(field.get("default", field["min"])) in [TYPE_INT, TYPE_FLOAT]:
				return _length(key, field, value, has) if field.has("meters") else _slider(key, field, value, has)
			return _line(key, num_text(value) if has else "", num_text(field.get("default")),
				func(t: String) -> Variant:
					if not t.strip_edges().is_valid_float():
						return null
					return int(t.strip_edges()) if bool(field.get("whole", false)) else float(t))
		"seed":
			return _seed(key, field, value, has)
		"sampled":
			return _line(key, num_text(value) if has else "", num_text(field.get("default")), parse_num)
		"vec3":
			return _line(key, vec3_text(value) if has else "", vec3_text(field.get("default")), parse_vec3)
		"pair":
			return _line(key, pair_text(value) if has else "", pair_text(field.get("default")), parse_pair)
		"text":
			if read_only and value != null and String(value).length() > READ_LINE:
				return _read_words(String(value))
			return _line(key, String(value) if has and value != null else "", String(field.get("placeholder", "")), func(t: String) -> Variant:
				return t.strip_edges() if not t.strip_edges().is_empty() else null)
		"targets":
			return _targets(key, value, context.get("actors", []) as Array)
		"color":
			var pick := ColorPickerButton.new()
			pick.custom_minimum_size = Vector2(48, 0)
			pick.color = Color.from_string(String(value if has and value != null else field.get("default", "#ffffff")),
				Color.WHITE)
			pick.edit_alpha = false
			pick.disabled = read_only
			# one edit as the picker closes, as a slider's is as its drag ends: never one for every color dragged through. Handed
			# on deferred: the button asks for its tree after `popup_closed`, and an edit that rebuilds the form (a Props card's
			# row) would have taken it out of the tree by then - an engine crash. A live form's picker writes each color, and the
			# form waits for it to close
			var was := pick.color
			pick.pressed.connect(func() -> void: _held = live)
			pick.color_changed.connect(func(c: Color) -> void:
				if live:
					_emit(key, "#" + c.to_html(false)))
			pick.popup_closed.connect(func() -> void:
				_held = false
				if live:
					refresh.call_deferred()
				elif not pick.color.is_equal_approx(was):
					_emit.call_deferred(key, "#" + pick.color.to_html(false)))
			return pick
		"ref":
			return _choice(key, [""] + (context.get(String(field.get("to", "")), []) as Array), String(value) if value != null
				else "")
	return _line(key, JSON.stringify(value) if has else "", "", func(t: String) -> Variant:
		return JSON.parse_string(t))


## A bounded number: a slider and its box, as one. The box writes what is typed; the slider writes once,
## as its drag ends (or at once for a click or a key; a [member live] form's at every step). Unset, both stand at the
## default.
func _slider(key: String, field: Dictionary, value: Variant, has: bool) -> Control:
	var whole := bool(field.get("whole", false))
	var row := HBoxContainer.new()
	var slide := HSlider.new()
	var spin := SpinBox.new()
	var now := float(value if has and value != null else field.get("default", field["min"]))
	for r: Variant in [slide, spin]:
		(r as Range).min_value = float(field["min"])
		(r as Range).max_value = float(field["max"])
		(r as Range).step = float(field.get("step", 1.0 if whole else 0.01))
		(r as Range).set_value_no_signal(now)
	# a range far wider than a drag can place finely (`slide`, `[lo, hi]`): the slider spans that, and the value it stands at; the
	# box takes the whole range
	var span: Variant = field.get("slide")
	if span is Array and (span as Array).size() == 2:
		slide.min_value = maxf(float(field["min"]), minf(float(span[0]), now))
		slide.max_value = minf(float(field["max"]), maxf(float(span[1]), now))
		slide.set_value_no_signal(now)
	spin.suffix = String(field.get("suffix", "")).strip_edges()
	# ...as wide as its longest value, every figure of it shown - of the slider's span where it has one, so a range far wider than
	# a drag (centimeters to 200 m) never widens the panel
	var reach := maxf(absf(float(field["min"])), absf(float(field["max"])))
	if span is Array and (span as Array).size() == 2:
		reach = minf(reach, maxf(absf(float(span[0])), absf(float(span[1]))))
	var longest := "-%s.00 %s" % [num_text(reach), spin.suffix]
	spin.custom_minimum_size.x = spin.get_theme_font("font", "LineEdit").get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1,
		spin.get_theme_font_size("font_size", "LineEdit")).x + SPIN_ARROWS
	# a field told `log` steps by ratio, not by amount: a few and hundreds both a short drag apart (its least above 0)
	if bool(field.get("log", false)) and float(field.get("min", 0.0)) > 0.0:
		slide.exp_edit = true
	slide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slide.custom_minimum_size = Vector2(90, 0)
	slide.editable = not read_only
	spin.editable = not read_only
	# Only a hand on it moves it: the slider takes no wheel (the wheel scrolls what holds the form) and keeps no keys, and the box
	# lets its keys go once a number is entered or a click lands anywhere else ([method _input]) - a key or the wheel meant for
	# something else never nudges a field left in focus, and what is being typed or selected in it is left alone.
	slide.scrollable = false
	slide.focus_mode = Control.FOCUS_NONE
	spin.get_line_edit().text_submitted.connect(func(_t: String) -> void: spin.get_line_edit().release_focus())
	_boxes.append(spin.get_line_edit())
	var out := func(v: float) -> Variant: return int(v) if whole else v
	var dragging := [false]
	slide.drag_started.connect(func() -> void:
		dragging[0] = true
		_held = live)
	slide.drag_ended.connect(func(changed: bool) -> void:
		dragging[0] = false
		_held = false
		if live:
			refresh.call_deferred()
		elif changed:
			_emit(key, out.call(slide.value)))
	slide.value_changed.connect(func(v: float) -> void:
		spin.set_value_no_signal(v)
		if live or not dragging[0]:
			_emit(key, out.call(v)))
	# The box's edit is handed over once its press is done: an arrow pressed sets the value and then
	# starts the box's own repeat timer, which fails if an owner that redraws its form on an edit freed the box in between.
	spin.value_changed.connect(func(v: float) -> void:
		slide.min_value = minf(slide.min_value, v)
		slide.max_value = maxf(slide.max_value, v)
		slide.set_value_no_signal(v)
		_emit.call_deferred(key, out.call(v)))
	if _grid != null:
		# (a cell's number is its slider alone: the value on hover, a right-click unsets it)
		var said := func(v: float) -> void:
			slide.tooltip_text = "%s: %s (right-click: back to the default)" % [String(field.get("label", key)), num_text(v)]
		said.call(now)
		slide.value_changed.connect(said)
		slide.gui_input.connect(func(e: InputEvent) -> void:
			var b := e as InputEventMouseButton
			if b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and not read_only:
				edited.emit(key, null))
		slide.custom_minimum_size = Vector2(40, 14)
		spin.free()
		_boxes.pop_back()
		return slide
	row.add_child(slide)
	row.add_child(spin)
	return row


## How far from its default a length's slider reaches either way, times it, where its bounds are farther apart than a drag can
## place finely.
const LENGTH_REACH := 30.0


## A bounded length ([Types]' `meters`): a slider, and its words beside it in the unit that suits it ([Measure]), which takes any
## unit typed ("2.5 km") and a bare number in the one shown. The unit holds still while the slider is dragged. A length whose
## least is above 0 and whose most is far from it goes by ratio.
func _length(key: String, field: Dictionary, value: Variant, has: bool) -> Control:
	var meters := float(field["meters"])
	var per := "/" + String(field["per"]) if field.has("per") else ""
	var least := float(field["min"])
	var most := float(field["max"])
	var now := float(value if has and value != null else field.get("default", least))
	var usual := absf(float(field["default"])) if typeof(field.get("default")) in [TYPE_INT, TYPE_FLOAT] else absf(now)
	var span: Variant = field.get("slide")
	if span is Array and (span as Array).size() == 2:
		least = maxf(least, float(span[0]))
		most = minf(most, float(span[1]))
	elif most > LENGTH_REACH * maxf(usual, 0.1) and least >= 0.0 and most >= 10000.0:
		least = maxf(least, usual / LENGTH_REACH)
		most = minf(most, maxf(usual, least) * LENGTH_REACH)
	least = minf(least, now)
	most = maxf(most, now)
	var by_ratio := least > 0.0 and most > least * 100.0
	var row := HBoxContainer.new()
	var slide := HSlider.new()
	slide.min_value = 0.0 if by_ratio else least
	slide.max_value = 1.0 if by_ratio else most
	slide.step = 0.0001 if by_ratio else float(field.get("step", 0.01))
	slide.set_value_no_signal(Measure.along(now, least, most) if by_ratio else now)
	slide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slide.custom_minimum_size = Vector2(90, 0)
	slide.editable = not read_only
	slide.scrollable = false
	slide.focus_mode = Control.FOCUS_NONE
	var held := {"unit": String(Measure.row_for((now if now != 0.0 else usual) * meters)["unit"]), "v": now}
	var words := func(v: float) -> String:
		return Measure.in_unit(v * meters, String(held["unit"]), SHOWN_FIGURES) + per
	var at := func(v: float) -> float:
		return Measure.rounded(Measure.at(v, least, most), Measure.FIGURES) if by_ratio else v
	var box := LineEdit.new()
	box.text = words.call(now)
	box.editable = not read_only
	box.custom_minimum_size.x = box.get_theme_font("font").get_string_size("-12,300.5 cm" + per, HORIZONTAL_ALIGNMENT_LEFT, -1,
		box.get_theme_font_size("font_size")).x
	var dragging := [false]
	slide.drag_started.connect(func() -> void:
		dragging[0] = true
		_held = live)
	slide.drag_ended.connect(func(changed: bool) -> void:
		dragging[0] = false
		_held = false
		held["unit"] = String(Measure.row_for(float(held["v"]) * meters)["unit"]) if float(held["v"]) != 0.0 else held["unit"]
		box.text = words.call(float(held["v"]))
		if live:
			refresh.call_deferred()
		elif changed:
			_emit(key, held["v"]))
	slide.value_changed.connect(func(v: float) -> void:
		held["v"] = at.call(v)
		box.text = words.call(float(held["v"]))
		if live or not dragging[0]:
			_emit(key, held["v"]))
	if _grid != null:
		var said := func(_v: float) -> void:
			slide.tooltip_text = "%s: %s (right-click: back to the default)" % [String(field.get("label", key)),
				words.call(float(held["v"]))]
		said.call(now)
		slide.value_changed.connect(said)
		slide.gui_input.connect(func(e: InputEvent) -> void:
			var b := e as InputEventMouseButton
			if b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and not read_only:
				edited.emit(key, null))
		slide.custom_minimum_size = Vector2(40, 14)
		box.free()
		return slide
	var commit := func() -> void:
		if box.text == String(words.call(float(held["v"]))):
			return
		var read: Variant = Measure.read(box.text.strip_edges().trim_suffix(per), String(held["unit"]))
		if read != null:
			var v := clampf(Measure.rounded(float(read) / meters), float(field["min"]), float(field["max"]))
			held["v"] = v
			held["unit"] = String(Measure.row_for(v * meters)["unit"]) if v != 0.0 else held["unit"]
			slide.set_value_no_signal(Measure.along(v, least, most) if by_ratio else v)
			_emit.call_deferred(key, v)
		box.text = words.call(float(held["v"]))
	box.text_submitted.connect(func(_t: String) -> void: box.release_focus())
	box.focus_exited.connect(commit)
	_boxes.append(box)
	row.add_child(slide)
	row.add_child(box)
	return row


## How many figures of a length its box shows.
const SHOWN_FIGURES := 4


## A seed: its number, typed, and Roll beside it drawing another ([Roll]).
func _seed(key: String, field: Dictionary, value: Variant, has: bool) -> Control:
	var row := HBoxContainer.new()
	var spin := SpinBox.new()
	spin.min_value = float(field.get("min", 0))
	spin.max_value = float(field.get("max", 99999))
	spin.step = 1
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.editable = not read_only
	spin.set_value_no_signal(float(value if has and value != null else field.get("default", 0)))
	spin.get_line_edit().text_submitted.connect(func(_t: String) -> void: spin.get_line_edit().release_focus())
	_boxes.append(spin.get_line_edit())
	spin.value_changed.connect(func(v: float) -> void: _emit.call_deferred(key, int(v)))
	row.add_child(spin)
	var again := Controls.button("Roll")
	again.disabled = read_only
	# (its tooltip the row's `roll_tip`, or a `roll` written as words)
	again.tooltip_text = String(field.get("roll_tip", field["roll"] if field.get("roll") is String
		else "Another, drawn at random."))
	again.pressed.connect(func() -> void: spin.value = randi_range(int(spin.min_value) + 1, int(spin.max_value)))
	row.add_child(again)
	return row


## A click anywhere but in the number box that has the keys lets them go (what was typed in it is taken), as a desktop field does.
func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	for b: Variant in _boxes:
		var le := b as LineEdit
		if le != null and is_instance_valid(le) and le.has_focus() \
			and not le.get_global_rect().has_point(le.get_global_mouse_position()):
			le.release_focus()


func _emit(key: String, value: Variant) -> void:
	if not _building and not read_only:
		edited.emit(key, value)


## One of [param options], each read as [param labels] names it where it does and said on hover as [param tips] does; "" among
## them reads "(unset)" and unsets the key.
func _choice(key: String, options: Array, current: String, labels := {}, tips := {}) -> OptionButton:
	var pick := OptionButton.new()
	# sized by the row, not by its longest item (see HeldWidth)
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.focus_mode = Control.FOCUS_NONE
	pick.disabled = read_only
	var opts := options.duplicate()
	if not current.is_empty() and not opts.has(current):
		opts.append(current)               # a value the table does not list is still shown
	for o: Variant in opts:
		pick.add_item(String(labels.get(o, String(o).replace("_", " "))) if not String(o).is_empty() else "(unset)")
		pick.set_item_metadata(pick.item_count - 1, String(o))
		pick.set_item_tooltip(pick.item_count - 1, String(tips.get(o, "")))
		if String(o) == current:
			pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(i: int) -> void:
		var v := String(pick.get_item_metadata(i))
		_emit(key, v if not v.is_empty() else null))
	return pick


# Words only read, too long for a line: whole, and grayed as a line that cannot be typed in is.
func _read_words(text: String) -> Label:
	var said := Controls.words(text, 12)
	said.modulate.a = 0.6
	return said


## A line of text read by [param parse] (`(String) -> Variant`, null for text it cannot read) when
## Enter is pressed or the line is left. An empty line unsets the key; unreadable text is put back.
func _line(key: String, text: String, placeholder: String, parse: Callable) -> LineEdit:
	var line := LineEdit.new()
	line.text = text
	line.placeholder_text = placeholder
	line.editable = not read_only
	line.add_theme_font_size_override("font_size", 12)
	# what the line last said, so leaving it after Enter is not a second edit of the same value
	var said := {"text": text}
	var commit := func() -> void:
		if line.text == String(said["text"]):
			return
		if line.text.strip_edges().is_empty():
			said["text"] = line.text
			_emit(key, null)
			return
		var v: Variant = parse.call(line.text)
		if v == null:
			line.text = String(said["text"])
			return
		said["text"] = line.text
		_emit(key, v)
	line.text_submitted.connect(func(_t: String) -> void: commit.call())
	line.focus_exited.connect(commit)
	return line


## Which actors: a menu of ticks. None ticked is everyone, written as no key at all.
func _targets(key: String, value: Variant, actors: Array) -> MenuButton:
	var chosen: Array = []
	if value is Array:
		chosen = (value as Array).duplicate()
	elif value != null and String(value) != "all" and not String(value).is_empty():
		chosen = [String(value)]
	var menu := MenuButton.new()
	menu.flat = false
	menu.clip_text = true
	menu.alignment = HORIZONTAL_ALIGNMENT_LEFT
	menu.disabled = read_only
	menu.text = ", ".join(PackedStringArray(chosen)) if not chosen.is_empty() else "everyone"
	var pop := menu.get_popup()
	pop.hide_on_checkable_item_selection = false
	var ids := actors.duplicate()
	for c: Variant in chosen:
		if not ids.has(c):
			ids.append(c)
	for id: Variant in ids:
		pop.add_check_item(String(id))
		pop.set_item_checked(pop.item_count - 1, chosen.has(id))
	pop.popup_hide.connect(func() -> void:
		var now: Array = []
		for i in pop.item_count:
			if pop.is_item_checked(i):
				now.append(pop.get_item_text(i))
		var was := chosen.duplicate()
		var is_now := now.duplicate()
		was.sort()
		is_now.sort()
		if was == is_now:
			return
		# one actor is written as its name, several as a list - as a storyboard is by hand
		_emit(key, null if now.is_empty() else (now[0] if now.size() == 1 else now)))
	pop.index_pressed.connect(func(i: int) -> void: pop.set_item_checked(i, not pop.is_item_checked(i)))
	return menu
