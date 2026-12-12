extends VBoxContainer
class_name OfferedForm

## OfferedForm - a titled form of the rows its owner offers now ([SchemaForm]): its head's label and line over the rows, each
## unset at its default. Shown only while a row is offered; looked at again when its owner says what it offers may have changed
## ([method refresh]), drawn again only when the rows or their values did. Nothing polls.

## The rows drawn.
var form: SchemaForm
var _rows: Callable           # () -> Dictionary: key -> field, as a form draws them
var _values: Callable         # () -> Dictionary: key -> value, what the owner holds
var _seen := 0


## A form under [param head] (`{label, blurb}`) of the rows [param rows] offers, at the values [param values] holds, a row moved
## handed to [param set_value] (`(key, value or null)`).
func _init(head: Dictionary, rows: Callable, values: Callable, set_value: Callable) -> void:
	_rows = rows
	_values = values
	add_theme_constant_override("separation", 4)
	add_child(Controls.label(String(head.get("label", "")), 12))
	var said := Controls.words(String(head.get("blurb", "")), 11)
	said.modulate = Color(1, 1, 1, 0.6)
	add_child(said)
	form = SchemaForm.new()
	form.edited.connect(func(key: String, value: Variant) -> void:
		set_value.call(key, value)
		refresh(true))
	add_child(form)
	refresh()


## What is offered, looked at again: shown with rows and hidden without, drawn again where the rows or their values changed
## ([param force]: drawn again regardless).
func refresh(force := false) -> void:
	var rows: Dictionary = _rows.call() if _rows.is_valid() else {}
	var values: Dictionary = _values.call() if _values.is_valid() else {}
	visible = not rows.is_empty()
	var h := hash([JSON.stringify(rows), JSON.stringify(values)])
	if h == _seen and not force:
		return
	_seen = h
	form.show_fields(rows, values)


## How many rows are offered now.
func row_count() -> int:
	return (_rows.call() as Dictionary).size() if _rows.is_valid() else 0
