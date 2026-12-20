extends VBoxContainer
class_name LivingRows

## LivingRows - what lives in the open episode's place, listed on the Agents card ([AgentsCard]): its birds, its animals, its
## people, each row of them an entry saying what they do ([method PlacedRows.lives]), opened to show them or not, how many, how
## large and in which colors. They are the episode's own, as laid out with it; nothing is listed, not even the heading, where
## nothing lives.
##
## Test: tests/world/placed_rows_unit.gd.

const DISTRIBUTIONS := "distributions"

var _rows := PlacedRows.new()
var _list: EntryList
var _seen: Array = []


static func on(panel: ReadingPanel) -> LivingRows:
	var l := LivingRows.new()
	l._rows.panel = panel
	l._rows.tell = l._tell
	if panel != null:
		panel.episode_changed.connect(func() -> void: l._retake.call_deferred())
		panel.own_put_back.connect(func() -> void: l._retake.call_deferred())
	return l


func _init() -> void:
	add_theme_constant_override("separation", 4)
	var head := Controls.label("Living in this episode", 11)
	head.modulate = Color(1, 1, 1, 0.6)
	head.tooltip_text = "The birds, animals and people laid out with this episode's place."
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(head)
	var box := Controls.column(4)
	add_child(box)
	_list = EntryList.new(box)
	visible = false


func _ready() -> void:
	_retake()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PROCESS and Engine.get_process_frames() % 60 == 0:
		_retake()


func _enter_tree() -> void:
	set_process(true)


## Those of [param file] shown.
func show_file(file: Dictionary) -> void:
	var sets := DistributionsCard.sets_in(file, DistributionsCard.sets_of(_note_block()))
	var scale := TrueLengths.scale_of(file)
	var shown: Array[EntryList.Row] = []
	for row in PlacedRows.of(file, true):
		var line := PlacedRows.doing(row, file)
		shown.append(EntryList.Row.new("row:" + String(row["key"]), [_rows.dir(), scale, row, line, sets.keys()],
			_rows.entry.bind(row, sets, scale, line)))
	_list.show_rows(shown)
	visible = not shown.is_empty()


func count() -> int:
	return _list.size()


func _retake() -> void:
	if not is_inside_tree():
		return
	var file := _rows.file()
	var now := [_rows.dir(), file.hash(), _note_block().hash()]
	if now != _seen:
		_seen = now
		show_file(file)


func _note_block() -> Dictionary:
	var b: Variant = _rows.panel.block_now(DISTRIBUTIONS) if _rows.panel != null and is_instance_valid(_rows.panel) else null
	return b if b is Dictionary else {}


# The playing show handed the rows as they are tuned now, with the rest of what the Distributions card says.
func _tell() -> void:
	if _rows.panel == null or not is_instance_valid(_rows.panel):
		return
	var said: Variant = _rows.panel.document_parts.get(DISTRIBUTIONS)
	var block: Dictionary = DataPath.record(((said as Callable).call() as Dictionary).get(DISTRIBUTIONS)) \
		if said is Callable and (said as Callable).is_valid() else {}
	block["rows"] = _rows.tuning()
	_rows.panel.publish_live_block(DISTRIBUTIONS, block)
