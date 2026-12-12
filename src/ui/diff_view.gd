extends Control
class_name DiffView

## DiffView - what changed from one text to another, side by side as a code editor shows it: the first on the left, its lines the
## second has not in red; the second on the right, its lines the first had not in green; and in each the words that differ in a
## deeper color. Its rows are [TextDiff]'s.
##
## THE TWO STAND LEVEL AND SCROLL AS ONE: a line and its counterpart start at the same height, empty lines filling in where one
## side has fewer, or wraps to fewer ([method _lay], again whenever the width changes). A long stretch that is the same is one
## line saying how long; a click on it opens it.
##
## Read, never written. [member find] searches the side last clicked.

const GONE := Color(1.0, 0.18, 0.18, 0.17)
const PUT := Color(0.36, 0.78, 0.30, 0.17)
const GONE_WORD := Color(1.0, 0.25, 0.25, 0.34)
const PUT_WORD := Color(0.42, 0.88, 0.36, 0.30)
const GONE_SIGN := Color(1.0, 0.50, 0.45)
const PUT_SIGN := Color(0.55, 0.85, 0.50)
const EMPTY := Color(1, 1, 1, 0.025)
const DIM := Color(0.50, 0.55, 0.62)
## Lines kept round a change; a stretch is folded where it hides at least this many.
const ROUND := 3
const FOLD := 4

## The first text's side and the second's.
var was: Pane
var now: Pane
var find: FindBar

var _rows: Array = []
## What stands level: each `[left, right]`, a row's index on each side (-1 none), or `[fold, rows hidden]` with `fold` below -1:
## the first row hidden is -fold - 2.
var _pairs: Array = []
var _opened := {}                # the folds a click opened, by their first row
var _go := -1                    # the pair to stand at until a hand moves the view
var _due := false
var _moving := false


func _init(mode := "generative") -> void:
	clip_contents = true
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 6)
	add_child(both)
	both.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	was = Pane.new(mode)
	now = Pane.new(mode)
	find = FindBar.new(now, true)
	add_child(find)
	for s: Pane in [was, now]:
		both.add_child(s)
		var other := now if s == was else was
		s.get_v_scroll_bar().value_changed.connect(_follow.bind(s, other))
		s.get_v_scroll_bar().visibility_changed.connect(_lay_soon)
		s.resized.connect(_lay_soon)
		s.focus_entered.connect(func() -> void: find.look_in(s))
		s.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton or e is InputEventKey:
				_go = -1)
		s.opened.connect(func(first: int) -> void:
			_opened[first] = true
			_lay())
	# one bar is enough: the left's keeps its width, so both sides wrap alike
	was.get_v_scroll_bar().modulate.a = 0.0
	was.get_v_scroll_bar().mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_lay_soon)


## [param rows] ([method TextDiff.rows]) shown, from the first change.
func show_rows(rows: Array) -> void:
	_rows = rows
	_opened = {}
	_pair()
	_go = 0
	for i in _pairs.size():
		var p: Array = _pairs[i]
		if int(p[0]) >= -1 and (int(p[0]) < 0 or String(_rows[p[0]]["kind"]) != "same"):
			_go = i
			break
	_lay()


## How many lines went and how many came: "−3 +5".
func counts() -> String:
	var n := func(kind: String) -> int: return _rows.filter(func(r: Dictionary) -> bool: return r["kind"] == kind).size()
	return "−%d +%d" % [n.call("gone"), n.call("put")]


func _pair() -> void:
	_pairs = []
	var i := 0
	while i < _rows.size():
		var to := i
		while to < _rows.size() and String(_rows[to]["kind"]) == "same":
			to += 1
		if to > i:
			var from := i + (ROUND if i > 0 else 0)
			var upto := to - (ROUND if to < _rows.size() else 0)
			var folds := upto - from >= FOLD and not _opened.has(from)
			for r in range(i, to):
				if not folds or r < from or r >= upto:
					_pairs.append([r, r])
				elif r == from:
					_pairs.append([-from - 2, upto - from])
			i = to
			continue
		var put := i
		while put < _rows.size() and String(_rows[put]["kind"]) == "gone":
			put += 1
		to = put
		while to < _rows.size() and String(_rows[to]["kind"]) == "put":
			to += 1
		for k in maxi(put - i, to - put):
			_pairs.append([i + k if i + k < put else -1, put + k if put + k < to else -1])
		i = to


func _lay_soon() -> void:
	if not _due:
		_due = true
		(func() -> void:
			_due = false
			if is_visible_in_tree():
				_lay()).call_deferred()


## Both sides filled, level: each first as it wraps, then with the empty lines that bring the shorter of two to the other's
## height.
func _lay() -> void:
	_pair()
	var top := _pair_at(now.get_first_visible_line())
	var lines := [[], []]
	for k in _pairs.size():
		for s in 2:
			(lines[s] as Array).append(_line(k, s))
	_moving = true
	was.fill(lines[0] as Array)
	now.fill(lines[1] as Array)
	var full := [[], []]
	var level := true
	for k in _pairs.size():
		var high := [was.get_line_wrap_count(k), now.get_line_wrap_count(k)]
		for s in 2:
			(full[s] as Array).append(lines[s][k])
			for n in int(high[1 - s]) - int(high[s]):
				(full[s] as Array).append({"pair": k})
				level = false
	if not level:
		was.fill(full[0] as Array)
		now.fill(full[1] as Array)
	var to := _go if _go >= 0 else top
	for s: Pane in [was, now]:
		var line := s.line_of(to)
		if line < 0:
			continue
		if _go >= 0:
			s.set_line_as_center_visible(line)
		else:
			s.set_line_as_first_visible(line)
	_moving = false
	was.scroll_vertical = now.scroll_vertical


## What side [param s] (0 the first's) has at the pair [param k]: `{pair, row}`, `{pair, fold, hides}`, or `{pair}` for nothing.
func _line(k: int, s: int) -> Dictionary:
	var p: Array = _pairs[k]
	if int(p[0]) < -1:
		return {"pair": k, "fold": -int(p[0]) - 2, "hides": p[1]}
	return {"pair": k, "row": _rows[p[s]]} if int(p[s]) >= 0 else {"pair": k}


func _pair_at(line: int) -> int:
	return int(now.lines[line]["pair"]) if line >= 0 and line < now.lines.size() else 0


func _follow(_v: float, from: Pane, to: Pane) -> void:
	if _moving:
		return
	_moving = true
	to.scroll_vertical = from.scroll_vertical
	_moving = false


## One side: its lines, their numbers and signs in its gutters, the words that differ in bands behind them.
class Pane extends TextEdit:
	## A click on the fold whose first row is [param first].
	signal opened(first: int)

	## Each line shown ([method DiffView._line]).
	var lines: Array = []
	var _over: Control

	func _init(mode: String) -> void:
		editable = false
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_theme_font_size_override("font_size", 16)
		add_theme_constant_override("line_spacing", 6)
		add_theme_color_override("font_readonly_color", Color(0.86, 0.88, 0.91))
		syntax_highlighter = Marks.new(mode)
		for g in 2:
			add_gutter()
			set_gutter_width(g, [46, 18][g])
			set_gutter_type(g, TextEdit.GUTTER_TYPE_STRING)
			set_gutter_draw(g, true)
		_over = Control.new()
		_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_over.clip_contents = true
		_over.draw.connect(_draw_words)
		add_child(_over)
		draw.connect(_over.queue_redraw)

	func fill(with: Array) -> void:
		lines = with
		(syntax_highlighter as Marks).lines = with
		var said := PackedStringArray()
		for l: Dictionary in lines:
			said.append("⋯  %d lines the same" % int(l["hides"]) if l.has("fold")
				else (String(l["row"]["text"]) if l.has("row") else ""))
		text = "\n".join(said)
		for i in lines.size():
			var row: Dictionary = (lines[i] as Dictionary).get("row", {})
			var kind := String(row.get("kind", ""))
			var bare: bool = row.is_empty() and not (lines[i] as Dictionary).has("fold")
			set_line_background_color(i, GONE if kind == "gone"
				else (PUT if kind == "put" else (EMPTY if bare else Color(0, 0, 0, 0))))
			var number := int(row.get("was", 0)) if kind == "gone" or _left() else int(row.get("now", 0))
			set_line_gutter_text(i, 0, str(number) if number > 0 else "")
			set_line_gutter_item_color(i, 0, DIM)
			set_line_gutter_text(i, 1, "−" if kind == "gone" else ("+" if kind == "put" else ""))
			set_line_gutter_item_color(i, 1, GONE_SIGN if kind == "gone" else PUT_SIGN)

	## The first line of the pair [param k], -1 for none.
	func line_of(k: int) -> int:
		for i in lines.size():
			if int(lines[i]["pair"]) == k:
				return i
		return -1

	func _left() -> bool:
		return get_index() == 0

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb == null or mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or has_selection():
			return
		var line := get_line_column_at_pos(Vector2i(mb.position)).y
		if line < lines.size() and (lines[line] as Dictionary).has("fold"):
			opened.emit(int(lines[line]["fold"]))

	## What is copied is the text's own lines: the ones that only fill in are left out.
	func _copy(_caret: int) -> void:
		if not has_selection():
			return
		var out := PackedStringArray()
		for i in range(get_selection_from_line(), get_selection_to_line() + 1):
			if not (lines[i] as Dictionary).has("row"):
				continue
			var upto := get_selection_to_column() if i == get_selection_to_line() else get_line(i).length()
			var from := get_selection_from_column() if i == get_selection_from_line() else 0
			out.append(get_line(i).substr(from, upto - from))
		DisplayServer.clipboard_set("\n".join(out))

	## The words that differ, over the lines in sight: a band behind each, row by row as the line wraps.
	func _draw_words() -> void:
		for line in range(get_first_visible_line(), mini(get_last_full_visible_line() + 2, lines.size())):
			var row: Dictionary = (lines[line] as Dictionary).get("row", {})
			for m: Vector2i in row.get("marks", []):
				var band := Rect2()
				for c in range(m.x, m.y):
					var r := get_rect_at_line_column(line, c + 1)
					if r.position.x < 0:
						continue
					if band.size.x > 0 and r.position.y == int(band.position.y):
						band = band.merge(Rect2(r))
					else:
						_band(band, row["kind"])
						band = Rect2(r)
				_band(band, row["kind"])

	func _band(r: Rect2, kind: String) -> void:
		if r.size.x > 0:
			_over.draw_rect(r, GONE_WORD if kind == "gone" else PUT_WORD)


## The marks' colors as the editor has them, a fold's line dim.
class Marks extends ScriptHighlighter:
	var lines: Array = []

	func _get_line_syntax_highlighting(line: int) -> Dictionary:
		if line < lines.size() and (lines[line] as Dictionary).has("fold"):
			return {0: {"color": DIM}}
		return super(line)
