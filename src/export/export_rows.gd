extends VBoxContainer
class_name ExportRows

## ExportRows - the Upload card's list of the videos the note is exported as ([ExportList]): an entry each, its shape, quality,
## length and where it goes inside it, "+ Add" another and × takes it off. The export button offers them by these names.

signal changed

var list: Array = []:
	set(to):
		list = to
		_shown.owe()

var _box := VBoxContainer.new()
var _shown := EntryList.new(_box)
var _open := {}
var _seen: Array = []


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)
	_shown.source = _rows
	var add := Controls.button("+ Add", "Another video to export: a shape, a quality, a length, and where it goes.", _add)
	add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(add)


## The list drawn again where the show it is of changed (its frame, its length).
func look() -> void:
	var now := _show()
	if now != _seen:
		_seen = now
		_shown.owe()


# The show the entries are of: its frame, those it can be exported in, its length and its outro.
static func _show() -> Array:
	var frames := PackedStringArray()
	for f: String in ExportList.SHAPES:
		if f != "standard" and Format.supports(Director.resolved_format(), f):
			frames.append(f)
	return [Director.resolved_frame(), frames, Director.video_length, Director.outro_hold]


func _rows() -> Array[EntryList.Row]:
	var out: Array[EntryList.Row] = []
	var show := _show()
	for i in list.size():
		out.append(EntryList.Row.new(str(i), [list[i], show], _entry.bind(i), _again.bind(i)))
	return out


func _entry(i: int) -> EntryCard:
	var show := _show()
	var en := Entry.new(str(i), ExportList.name_of(list[i], show[0]), ExportList.line_of(list[i], show[0], show[2]), "")
	en.remove = func() -> void:
		_open.clear()
		_put(list.slice(0, i) + list.slice(i + 1))
	en.remove_tip = "Take this video off the list. Files already saved stay."
	var form := SchemaForm.bound(_fields(i), _value.bind(i), func(k: String, v: Variant) -> void:
		var row := DataPath.record(_fields(i).get(k))
		_put(ExportList.put(list, i, k, v if not DataPath.same(v, row.get("default")) else null)))
	form.family = &"publish"
	en.opens.append(form)
	return EntryCard.of(en, _open)


func _again(card: EntryCard, i: int) -> void:
	var show := _show()
	card.name_label.text = ExportList.name_of(list[i], show[0])
	card.line_label.text = ExportList.line_of(list[i], show[0], show[2])
	var form := card.options.get_child(0) as SchemaForm
	form.rows = _fields(i)
	form.refresh()


func _fields(i: int) -> Dictionary:
	var show := _show()
	return ExportList.rows(list[i], show[0], show[1], show[2], show[3]) if i < list.size() else {}


func _value(k: String, i: int) -> Variant:
	if i >= list.size():
		return null
	return ExportList.to_of(list[i]).has(k) if ExportList.TARGETS.has(k) else (list[i] as Dictionary).get(k)


func _put(to: Array) -> void:
	list = to
	changed.emit()


func _add() -> void:
	_open[str(list.size())] = true
	_put(list + [{"to": ["youtube"]}])
