extends LineEdit
class_name TimeField

## TimeField - a moment or a length typed as a clock says it: minutes and seconds (1:30), or seconds (90), with tenths where it
## has them. Its owner's two callables hold the value ([param read] `() -> float`, [param write] `(seconds) -> void`); what does
## not read as a time is said ([signal refused]) and the one it had shown again.
##
##   row.add_child(TimeField.new("How far into itself it starts.", read, write))

signal refused

var _read := Callable()
var _write := Callable()


func _init(tip: String, read: Callable, write: Callable, unset := "0:00") -> void:
	_read = read
	_write = write
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	placeholder_text = unset
	select_all_on_focus = true
	tooltip_text = tip
	text_submitted.connect(func(_t: String) -> void:
		take()
		release_focus())
	focus_exited.connect(take)
	show_now()


## What is typed in it, taken.
func take() -> void:
	var at := Clock.parse(text) if not text.strip_edges().is_empty() else 0.0
	if at < 0.0:
		refused.emit()
	elif absf(at - float(_read.call())) > 0.0005:
		_write.call(at)
	show_now()


func show_now() -> void:
	var now := float(_read.call())
	text = said(now) if now > 0.0 or placeholder_text == "0:00" else ""


## [param t] seconds as the clock says it, with its tenths where it has them.
static func said(t: float) -> String:
	var whole := Clock.text(t)
	var tenths := int(round(fposmod(t, 1.0) * 10.0))
	return whole if tenths == 0 or tenths == 10 else "%s.%d" % [whole, tenths]
