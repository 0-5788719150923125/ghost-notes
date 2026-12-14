extends VBoxContainer
class_name TagsRow

## TagsRow - a document's tags as chips, with how much of the upload's room they take under them: the one list its videos go up
## with (its `tags:` line). A chip added or removed is written at once; a tag past the room is dimmed.
##
## Use: TagsRow.new(tip, empty, write) - [param write] `(tags: PackedStringArray) -> String`, "" once written - and [method
## show_tags] as the document changes, which waits while they are being typed in. [method say] puts more on its line. Test:
## tests/export/tags_row_check.gd.

const YouTube := preload("res://src/export/youtube.gd")
const TagField := preload("res://src/ui/tag_field.gd")

## The tags could not be written: why.
signal refused(err: String)

var field: TagField
var _count: Label
var _empty := ""
var _write: Callable


func _init(tip: String, empty: String, write: Callable) -> void:
	_empty = empty
	_write = write
	add_theme_constant_override("separation", 8)
	field = TagField.new()
	field.tooltip_text = tip
	field.changed.connect(_kept)
	add_child(field)
	_count = Controls.words("", 11)
	_count.modulate = Color(1, 1, 1, 0.65)
	add_child(_count)


## [param tags] shown, unless they are being typed in.
func show_tags(tags: PackedStringArray) -> void:
	if field.typing():
		return
	if field.get_tags() != tags:
		field.set_tags(tags)
	say()


func tags() -> PackedStringArray:
	return field.get_tags()


## The line under them: their count against the room there is, then [param more] - or [param instead] of both.
func say(more := "", instead := "") -> void:
	var now := tags()
	field.mark(YouTube.left_out(now))
	var line := instead if not instead.is_empty() else (YouTube.count_of(now) if not now.is_empty() else _empty) + more
	if _count.text != line:
		_count.text = line


func _kept() -> void:
	var err := String(_write.call(tags()))
	if not err.is_empty():
		refused.emit(err)
	say()
