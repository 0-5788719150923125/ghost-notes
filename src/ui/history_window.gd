extends Window
class_name HistoryWindow

## HistoryWindow - every state a note, a script or an episode has been in ([History]), what changed in each, and any of it put
## back.
##
## On the left the saves, rolled up into what a person did ([method HistoryRoll.roll]): who, when, and what changed; one opens
## into its saves. Beside it the change itself, word by word, a file at a time: what that entry changed, or how it stood against
## the text now, where each passage can be put back on its own. PUTTING BACK IS A CHANGE LIKE ANY OTHER: what stood is kept, so
## nothing is lost either way.
##
## NOTHING IN THE APP OPENS IT YET: it waits for a better way to look through a history. Made by [method open_on], which is told the places in the history it shows and how a text is put back where it came from. What
## the history does not hold - an episode's pictures as they stood - is listed among the rest where the caller has it
## ([param others]), put back whole.
##
## Everything is read off the app's thread; a newer pick drops an older one's answer. Test: tests/ui/history_window_check.gd.

const TIP := ("Every state there has been, newest first, and what changed in each, word by word: your saves, the agents' changes, "
	+ "another program's. Put back a passage or the whole; what stands now is kept, so nothing is lost either way.")
## The most saves listed, and the most lines of one file's change shown.
const MOST := 4000
const LINES := 300
## A stretch of words nothing changed in is shown this long at each end (characters).
const ROUND := 160

## The places of the history shown, how a text is put back (`(place, text) -> String`, "" done), what else is listed
## (`() -> Array` of `{at, where, said}`) and how one of those is put back (`(entry) -> String`).
var places := PackedStringArray()
var put := Callable()
var others := Callable()
var put_other := Callable()

var _tree: Tree
var _side: VBoxContainer
var _said: Label
var _words: CheckBox
var _against: CheckBox
var _saves: Array = []
var _asked := 0
var _picked: Dictionary = {}


## The history at [param at] open over [param over] (its one window, made the first time), [param name] on its bar.
static func open_on(over: Node, name: String, at: PackedStringArray, put_it: Callable, more := Callable(),
	put_more := Callable()) \
		-> HistoryWindow:
	var w: HistoryWindow = null
	for c in over.get_children():
		if c is HistoryWindow:
			w = c
	if w == null:
		w = HistoryWindow.new()
		over.add_child(w)
	w.title = "History" + (" - " + name if not name.is_empty() else "")
	w.places = at
	w.put = put_it
	w.others = more
	w.put_other = put_more
	TextField.pop_up(w, over, Vector2(0.82, 0.82))
	w.fill()
	return w


func _init() -> void:
	visible = false
	transient = true
	min_size = Vector2i(760, 440)
	close_requested.connect(hide)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	bg.add_child(margin)
	var col := Controls.column(8)
	margin.add_child(col)
	var top := Controls.row(14)
	col.add_child(top)
	_words = _check("Words only", "Leave out the saves that only changed settings.", func() -> void: _list())
	top.add_child(_words)
	_against = _check("Against now",
		"Show how it stood against the text as it is now, where a passage can be put back on its own, "
		+ "rather than what the entry changed.", func() -> void: _show())
	top.add_child(_against)
	_said = Controls.words("")
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_said.modulate = Color(1, 1, 1, 0.7)
	top.add_child(_said)
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(split)
	_tree = Tree.new()
	_tree.custom_minimum_size = Vector2(520, 0)
	_tree.select_mode = Tree.SELECT_ROW
	_tree.hide_root = true
	_tree.columns = 2
	_tree.set_column_expand(0, false)
	_tree.set_column_custom_minimum_width(0, 168)
	_tree.item_selected.connect(_on_picked)
	split.add_child(_tree)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)
	_side = Controls.column(10)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_side)
	var foot := Controls.row(6)
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	foot.add_child(Controls.button("Done", "", hide))
	visibility_changed.connect(func() -> void:
		if visible:
			History.kept = fill
		elif History.kept == Callable(fill):
			History.kept = Callable())


func _check(text: String, tip: String, act: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.tooltip_text = tip
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(_on: bool) -> void: act.call())
	return c


func _exit_tree() -> void:
	if History.kept == Callable(fill):
		History.kept = Callable()


## The saves read again and listed, what is picked staying picked.
func fill() -> void:
	if _saves.is_empty():
		_said.text = "Reading…"
	var got: Array = await History.saves(places, MOST)
	if not is_inside_tree():
		return
	_saves = HistoryRoll.shown(got)
	_list()


func _list() -> void:
	var keep := _picked
	_tree.clear()
	var root := _tree.create_item()
	var rows := HistoryRoll.roll(_saves, _words.button_pressed)
	if others.is_valid():
		for e: Dictionary in others.call():
			rows.append({"at": e["at"], "other": e})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) > float(b["at"]))
	var again: TreeItem = null
	for e: Dictionary in rows:
		var it := _tree.create_item(root)
		_row(it, e)
		if _same(e, keep):
			again = it
		for s: Dictionary in e.get("saves", []) if (e.get("saves", []) as Array).size() > 1 else []:
			var one := {"at": s["at"], "by": s["by"], "said": s["said"], "files": {}, "saves": [s]}
			for f: Dictionary in s["files"]:
				one["files"][f["place"]] = {"was": f["was"], "now": f["now"]}
			var under := _tree.create_item(it)
			_row(under, one)
			if again == null and _same(one, keep):
				again = under
		it.collapsed = true
	_said.text = "" if not rows.is_empty() else "Nothing is kept here yet: each save is, from now on."
	if not History.is_open() and not History.fault.is_empty():
		_said.text = "The full history is not open: " + History.fault
	if again == null:
		again = root.get_first_child()
	if again != null:
		again.select(0)
	else:
		_picked = {}
		_show()


func _same(a: Dictionary, b: Dictionary) -> bool:
	return not b.is_empty() and float(a["at"]) == float(b["at"]) and a.has("other") == b.has("other")


func _row(it: TreeItem, e: Dictionary) -> void:
	it.set_metadata(0, e)
	it.set_text(0, moment(float(e["at"])))
	var n := (e.get("saves", []) as Array).size()
	it.set_text(1, "%s: %s" % [e["other"]["where"], e["other"]["said"]] if e.has("other") else _line(e, n))
	it.set_tooltip_text(1, it.get_text(1))


## An entry of [param n] saves in a line: who, unless nobody knows, how many saves, and what changed.
static func _line(e: Dictionary, n: int) -> String:
	var lead := PackedStringArray()
	if String(e["by"]) != "before":
		lead.append(HistoryRoll.who(String(e["by"])))
	if n > 1:
		lead.append("%d saves" % n)
	return (", ".join(lead) + ": " if not lead.is_empty() else "") + String(e["said"])


## Unix time [param at] as a list says it, on this machine's clock.
static func moment(at: float) -> String:
	var bias := int(Time.get_time_zone_from_system()["bias"]) * 60
	return Time.get_datetime_string_from_unix_time(int(at) + bias, true).left(16)


func _on_picked() -> void:
	var it := _tree.get_selected()
	if it != null:
		_picked = it.get_metadata(0)
		_show()


## The picked entry's change beside the list, each of its files in a box.
func _show() -> void:
	_asked += 1
	var mine := _asked
	var e := _picked
	var blocks: Array[Control] = []
	if e.has("other"):
		blocks.append(_other_box(e["other"]))
	for place: String in e.get("files", {}):
		var f: Dictionary = e["files"][place]
		var now := History.newest(place)
		var against := _against.button_pressed
		var hunks: Array = await History.diff(String(f["now"]), now) if against \
			else await History.diff(String(f["was"]), String(f["now"]))
		if mine != _asked:
			return
		blocks.append(_box(place, String(f["now"]), now, hunks, against))
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	for b in blocks:
		_side.add_child(b)


func _other_box(e: Dictionary) -> Control:
	var col := Controls.column(6)
	col.add_child(Controls.words("%s: %s" % [e["where"], e["said"]]))
	col.add_child(Controls.button("Put back", "Put it back as it stood; what stands now is kept.", func() -> void:
		_told(String(put_other.call(e)))))
	return col


## One file's change: its name, what puts it back or copies it, and its passages.
func _box(place: String, then: String, now: String, hunks: Array, against: bool) -> Control:
	var col := Controls.column(6)
	var head := Controls.row(6)
	col.add_child(head)
	var name := Controls.label(place.get_slice("/beside/", 1) if place.contains("/beside/") else place.get_file(), 15)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	if then != now and not then.is_empty():
		head.add_child(Controls.button("Put back", "The whole of it as it stood here; what stands now is kept.", func() -> void:
			_put_whole(place, then)))
	if not then.is_empty():
		head.add_child(Controls.button("Copy", "The whole of it as it stood here, on the clipboard.", func() -> void:
			DisplayServer.clipboard_set(String((await History.texts(PackedStringArray([then]))).get(then, "")))))
	if hunks.is_empty():
		col.add_child(Controls.label("As it stands now." if against else "Nothing in it changed.", 12))
	var left := LINES
	for h: Dictionary in hunks:
		if left <= 0:
			col.add_child(Controls.label("…and more of it, not shown.", 12))
			break
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.selection_enabled = true
		l.text = bbcode(h["lines"], left)
		left -= (h["lines"] as Array).size()
		col.add_child(l)
		if against and not then.is_empty() and not now.is_empty():
			var b := Controls.button("Put this passage back", "These lines as they stood here, the rest as it is now.", func() -> void:
				_put_passage(place, then, now, h))
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			col.add_child(b)
	return col


## [param lines] of a hunk ([method HistoryRoll.hunks_in]), [param most] at most: what went struck through, what came in green, a
## long stretch neither touched shown by its ends.
static func bbcode(lines: Array, most := LINES) -> String:
	var out := PackedStringArray()
	for runs: Array in lines.slice(0, most):
		var l := ""
		for i in runs.size():
			var words := String(runs[i][1])
			# (a word in another's place stands apart from it)
			if i > 0 and runs[i][0] == "put" and runs[i - 1][0] == "gone" and not String(runs[i - 1][1]).ends_with(" ") \
					and not words.begins_with(" "):
				l += " "
			match String(runs[i][0]):
				"gone":
					l += "[color=#%s][s]%s[/s][/color]" % [TextRefine.COL_GONE.to_html(false), TextRefine.escaped(words)]
				"put":
					l += "[color=#%s]%s[/color]" % [TextRefine.COL_PUT.to_html(false), TextRefine.escaped(words)]
				_:
					if words.length() > ROUND * 3:
						words = (words.left(ROUND) if i > 0 else "") + " … " + (words.right(ROUND) if i < runs.size() - 1 else "")
					l += TextRefine.escaped(words)
		out.append(l)
	return "\n".join(out)


func _put_whole(place: String, then: String) -> void:
	var got: Dictionary = await History.texts(PackedStringArray([then]))
	if not got.has(then):
		_told("that state could not be read")
		return
	_told(String(put.call(place, String(got[then]))))


## Hunk [param h] of the change from [param then] to [param now] taken back. The text the two were told apart on has to be the one
## that stands: one changed since is shown again instead.
func _put_passage(place: String, then: String, now: String, h: Dictionary) -> void:
	await History.settle()
	if History.newest(place) != now:
		_told("it has changed since this was drawn: look again")
		fill()
		return
	var got: Dictionary = await History.texts(PackedStringArray([then, now]))
	if not got.has(then) or not got.has(now):
		_told("that state could not be read")
		return
	_told(String(put.call(place, HistoryRoll.put_back(String(got[then]), String(got[now]), h))))


func _told(why: String) -> void:
	_said.text = "Put back." if why.is_empty() else "Not put back: " + why
