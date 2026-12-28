extends RefCounted
class_name Used

## Used - one part of how a thing was made, as it is shown to a person: what it is called ([member label]), a line, and the
## settings it was made with, each a row ([member rows], as a form draws one: [SchemaForm]) and what it stood at ([member
## values]) - whoever set it, an agent or a hand. Parts of its own are [member under] it, or worked out as it is opened ([member
## more]), for a list too long to make at once.
##
## A row is the one its setting is changed by wherever it can be ([Crowd], [Layouts], data/forms/), so what is shown and what can
## be set never say two things. A setting that says nothing - unset, with no default - has no row ([method set_row]).
##
## Drawn by [UsedList]. Test: tests/world/episode_used_unit.gd.

var key := ""
var label := ""
var line := ""
var tip := ""
var rows := {}
var values := {}
var under: Array[Used] = []
## The parts under it, where they wait until it is opened: `() -> Array[Used]`.
var more := Callable()
## Words of it a person may want elsewhere, copied by a button that says [member copy_label] ("" for none), and what it says of
## them.
var copies := ""
var copy_label := "Copy"
var copy_tip := ""


func _init(p_key: String, p_label: String, p_line := "", p_tip := "") -> void:
	key = p_key
	label = p_label
	line = p_line
	tip = p_tip


## Setting [param named], drawn as [param row], stood at [param value] (null: its default). A list of plain things is said as
## words.
func set_row(named: String, row: Dictionary, value: Variant) -> void:
	var v: Variant = value if value != null else row.get("default")
	if says_nothing(v):
		return
	var drawn := row.duplicate(true)
	if v is Array and (v as Array).all(func(x: Variant) -> bool: return not (x is Array or x is Dictionary)):
		drawn = {"type": "text", "label": row.get("label", named), "blurb": row.get("blurb", "")}
		v = ", ".join(PackedStringArray((v as Array).map(func(x: Variant) -> String: return plain(x))))
	if not drawn.has("label"):
		drawn["label"] = named.capitalize()
	rows[named] = drawn
	values[named] = v


## Setting [param named] said in words: [param text], none where it is empty.
func say(named: String, p_label: String, text: String, blurb := "") -> void:
	set_row(named, {"type": "text", "label": p_label, "blurb": blurb}, text)


## Whether it has anything to show once open.
func opens() -> bool:
	return not rows.is_empty() or not under.is_empty() or more.is_valid()


## The parts under it, worked out now where they waited.
func parts() -> Array[Used]:
	if more.is_valid():
		under.append_array(more.call() as Array)
		more = Callable()
	return under


static func says_nothing(v: Variant) -> bool:
	return v == null or (v is String and (v as String).strip_edges().is_empty()) or (v is Array and (v as Array).is_empty()) \
		or (v is Dictionary and (v as Dictionary).is_empty())


## [param v] as a person reads it: a whole number with no point, any other to four places.
static func plain(v: Variant) -> String:
	if v is float:
		return str(int(v)) if is_equal_approx(v, roundf(v)) and absf(v) < 1e9 else str(snappedf(v, 0.0001))
	return str(v)
