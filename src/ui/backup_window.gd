extends Window
class_name BackupWindow

## BackupWindow - where the history is backed up to, and what comes back from there ([HistoryBackup]): the Setup panel's Backup…
##
## One destination, taken as it is entered: a private repository's address or a folder. A token is typed once, handed to what
## keeps it, and never shown again. What this machine lacks is listed with a tick each, and only what is ticked is written - never
## over a file that is there.
##
## Test: tests/ui/backup_window_check.gd.

const TIP := ("Where every save goes besides this machine - a private repository or a folder - and how notes come back from there.")

var _to: LineEdit
var _token: LineEdit
var _token_row: Control
var _state: Label
var _now: Button
var _join: Button
var _list: VBoxContainer
var _back: Button
var _ticks := {}                 # a group of [method HistoryBackup.missing] by its id -> {box, group}
var _asked := 0


static func open_over(over: Node) -> BackupWindow:
	var w: BackupWindow = null
	for c in over.get_children():
		if c is BackupWindow:
			w = c
	if w == null:
		w = BackupWindow.new()
		over.add_child(w)
	TextField.pop_up(w, over, Vector2(0.5, 0.7))
	w.refresh()
	return w


func _init() -> void:
	title = "Backup"
	visible = false
	transient = true
	min_size = Vector2i(620, 460)
	close_requested.connect(hide)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	bg.add_child(margin)
	var col := Controls.column(8)
	margin.add_child(col)
	var row := Controls.row(6)
	col.add_child(row)
	_to = LineEdit.new()
	_to.placeholder_text = "https://github.com/you/private-repository, or a folder"
	_to.tooltip_text = "A repository only you can read, or a folder on another disk. Empty sends nothing anywhere."
	_to.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_to.text_submitted.connect(func(_t: String) -> void: _take())
	_to.focus_exited.connect(_take)
	row.add_child(_to)
	row.add_child(Controls.button("Folder…", "Pick a folder to back up into.", _pick))
	_token = LineEdit.new()
	_token.secret = true
	_token.placeholder_text = "access token, only if this machine's git is not signed in already"
	_token.tooltip_text = ("A token that may write to that one repository. It is kept in a file only you can read, beside the history, "
		+ "and never in a note or a setting. Enter keeps it; an empty one with Enter takes it away.")
	_token.text_submitted.connect(_give)
	_token_row = _token
	col.add_child(_token)
	_state = Controls.words("")
	col.add_child(_state)
	var acts := Controls.row(6)
	col.add_child(acts)
	_now = Controls.button("Back up now", "Send every save not sent yet. It goes by itself a minute after you stop working.",
		func() -> void: HistoryBackup.send())
	acts.add_child(_now)
	_join = Controls.button("Take in what is there",
		"Read the history another machine sent there in beside this one's. Nothing you "
		+ "have changes; what only it has is listed below.", func() -> void:
			await HistoryBackup.take_in()
			_look())
	acts.add_child(_join)
	col.add_child(HSeparator.new())
	col.add_child(Controls.words("What the history has and this machine does not:"))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = Controls.column(2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var foot := Controls.row(6)
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	_back = Controls.button("Bring back", "Write what is ticked where it goes, never over a file that is there. The pictures and "
		+ "takes made from it are made again by Generate.", _bring)
	foot.add_child(_back)
	foot.add_child(Controls.button("Done", "", hide))
	visibility_changed.connect(func() -> void:
		if visible:
			HistoryBackup.changed = _say
		elif HistoryBackup.changed == Callable(_say):
			HistoryBackup.changed = Callable())


func _exit_tree() -> void:
	if HistoryBackup.changed == Callable(_say):
		HistoryBackup.changed = Callable()


func refresh() -> void:
	_to.text = HistoryBackup.destination()
	_token.text = ""
	_say()
	_look()


func _take() -> void:
	if HistoryBackup.address_of(_to.text) == HistoryBackup.destination():
		return
	var why: String = await HistoryBackup.send_to(_to.text)
	if not why.is_empty():
		_state.text = "Not taken: " + why
		return
	_to.text = HistoryBackup.destination()
	_say()


func _give(token: String) -> void:
	var why := HistoryBackup.give_token(token)
	_token.text = ""
	_say()
	if not why.is_empty():
		_state.text = why


func _pick() -> void:
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = true
	d.dir_selected.connect(func(dir: String) -> void:
		_to.text = dir
		_take())
	add_child(d)
	d.popup_centered_ratio(0.6)


## Where it stands, in a line: what is not sent, when the last went, or why it did not.
func _say() -> void:
	var to := HistoryBackup.destination()
	_token_row.visible = to.begins_with("https://")
	_token.placeholder_text = "a token is kept: a new one takes its place" if HistoryBackup.has_token() \
		else "access token, only if this machine's git is not signed in already"
	_now.disabled = to.is_empty() or not History.is_open()
	_join.disabled = _now.disabled
	_asked += 1
	var mine := _asked
	_state.text = await line()
	if mine == _asked and HistoryBackup.parted:
		_state.text += "."


## [method _say]'s line, as the Setup panel says it too.
static func line() -> String:
	if not History.is_open():
		return "There is no history yet" + (": " + History.fault if not History.fault.is_empty() else ".")
	if HistoryBackup.destination().is_empty():
		return "Every save is kept on this machine, and nowhere else."
	if not HistoryBackup.fault.is_empty():
		return "Not sent: " + HistoryBackup.fault
	var n: int = await HistoryBackup.waiting()
	if n > 0:
		return "%d save%s to send." % [n, "" if n == 1 else "s"]
	return "Everything is backed up."


func _look() -> void:
	var got: Array = await HistoryBackup.missing()
	if not is_inside_tree():
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_ticks.clear()
	for g: Dictionary in got:
		var c := CheckBox.new()
		c.text = "%s - %s" % [g["name"], g["said"]]
		c.focus_mode = Control.FOCUS_NONE
		c.clip_text = true
		_list.add_child(c)
		_ticks[g["id"]] = {"box": c, "group": g}
	if got.is_empty():
		_list.add_child(Controls.label("Nothing: all of it is here."))
	_back.disabled = got.is_empty()


func _bring() -> void:
	var picked: Array = []
	for id: String in _ticks:
		if (_ticks[id]["box"] as CheckBox).button_pressed:
			picked.append(_ticks[id]["group"])
	if picked.is_empty():
		_state.text = "Tick what is to come back."
		return
	var why: String = await HistoryBackup.bring_back(picked)
	_look()
	_state.text = "Not all of it came back: " + why if not why.is_empty() else "%d brought back." % picked.size()
