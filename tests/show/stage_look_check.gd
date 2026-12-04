extends Node

## stage_look_check - the stage takes only what is on it ([method StageLook.on_stage]).
##
##   tests/run_boot_probe.sh tests/show/stage_look_check.gd 90
##
## Through the real main scene, a note with a voice open (a notes folder of the test's own, `NoteStore.root`), its stage up as a
## show puts it up with nothing playing, and the Assistant's panel open over it with two notes in its list: too few to scroll, so
## the list has no use for the wheel. Held: with the pointer on the bare stage it is on the stage; over an entry of the list, and
## over the gap between two entries, it is not, though both lie inside the frame.
##
## The control: a wheel notch over that gap is taken by no control and arrives unhandled, where the stage's look-over reads it -
## by the frame alone it would have been the stage's.
##
## The list is a folder of its own (`Assistant.root`), never the author's feedback.

const DIR := "user://stage_look_check"
const NOTES := "user://stage_look_check_notes"

var _fails: Array = []
var _unhandled := 0


func _ready() -> void:
	_run.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_unhandled += 1


func _run() -> void:
	Assistant.root = DIR
	NoteStore.root = NOTES
	NoteStore.discard = func(p: String) -> int: return DirAccess.remove_absolute(p)
	DirAccess.make_dir_recursive_absolute(NOTES)
	var path := ProjectSettings.globalize_path(NOTES).path_join("look.md")
	FrontMatter.create(path, {"voice": {}}, "Words to be read.\n", "", FrontMatter.KEY, {"title": "Look"})
	get_tree().root.size = Vector2i(1600, 900)
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	for _i in 20:
		await get_tree().process_frame
	main._list._open(path)           # as a press on its tile opens it: the list goes
	for _i in 20:
		await get_tree().process_frame
	# the stage up as a show puts it up, with nothing playing
	main._stage_host()
	main._sync_stage_size()
	for _i in 4:
		await get_tree().process_frame
	var assistant: Assistant = (main._chrome as Chrome).assistant
	for i in 2:
		assistant._entries.push_front({
			"index": i + 1, "query": "a note left for the assistant, number %d" % (i + 1), "stem": "%04d" % (i + 1),
			"status": "orphaned", "session_id": "", "response": "", "cost_usd": 0.0, "pid": -1, "out_path": "",
			"err_path": "", "error_text": "", "expanded": false, "pending_prompt": "", "backend": "", "usage": "",
		})
	assistant._set_expanded(true)
	for _i in 6:
		await get_tree().process_frame
	var rows := assistant._list_col.get_children()
	_ok(rows.size() == 2, "the list shows its two notes (%d)" % rows.size())
	if rows.size() == 2:
		var first := (rows[0] as Control).get_global_rect()
		var second := (rows[1] as Control).get_global_rect()
		var on_row := first.get_center()
		var in_gap := Vector2(first.get_center().x, (first.end.y + second.position.y) * 0.5)
		var bare := Director.frame_rect.position + Director.frame_rect.size * Vector2(0.25, 0.4)
		_ok(second.position.y - first.end.y >= 2.0, "two entries leave a gap between them (%.1f px)"
			% (second.position.y - first.end.y))
		_ok(Director.frame_rect.has_point(on_row) and Director.frame_rect.has_point(in_gap),
			"the list lies over the stage's frame (%s)" % str(Director.frame_rect))
		await _point(bare)
		_ok(StageLook.on_stage(get_viewport(), bare), "the pointer on the bare stage is on the stage (over %s)"
			% str(get_viewport().gui_get_hovered_control()))
		await _point(on_row)
		_ok(not StageLook.on_stage(get_viewport(), on_row), "the pointer over an entry of the list is not on the stage")
		await _point(in_gap)
		_ok(not StageLook.on_stage(get_viewport(), in_gap), "the pointer over the gap between two entries is not on the stage")
		# the control: the notch is nobody's, and comes unhandled
		var before := _unhandled
		var notch := InputEventMouseButton.new()
		notch.button_index = MOUSE_BUTTON_WHEEL_DOWN
		notch.pressed = true
		notch.position = in_gap
		notch.global_position = in_gap
		get_viewport().push_input(notch, true)
		await get_tree().process_frame
		_ok(_unhandled == before + 1, "the control: a wheel notch over the gap arrives unhandled (%d)" % (_unhandled - before))
	Assistant.root = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NOTES))
	if _fails.is_empty():
		print("stage_look_check: ALL OK")
		get_tree().quit(0)
		return
	print("stage_look_check: %d FAILURE(S)" % _fails.size())
	get_tree().quit(1)


## The pointer moved to [param at] (window pixels), as a hand moves it.
func _point(at: Vector2) -> void:
	for i in 4:
		var mm := InputEventMouseMotion.new()
		mm.position = at + Vector2(i, 0)
		mm.global_position = mm.position
		get_viewport().push_input(mm, true)
		await get_tree().process_frame


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
		print("  FAIL  " + msg)
