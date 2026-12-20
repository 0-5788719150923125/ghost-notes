extends VBoxContainer
class_name NoteGrid

## NoteGrid - the notes, as a notes app shows them: the name, a search field with the owner's icon
## buttons beside it ([member actions], [Icons]), and every note as a square [NoteTile] in a centered
## grid that scrolls up and down, newest first ([method NoteStore.list]). The desktop's [NotesList] and
## the phone's [PhoneShell] both show it; only [member s], the size of everything, differs.
##
## Every tile is one size, as many columns as fit between [constant LEAST_COLS] and [constant MOST_COLS]:
## at most [constant TILE] square, never under [constant TILE_LEAST] while a column can be given up
## instead, and the column the tiles make is the header's width too ([method _layout]).
##
## The search narrows the grid as it is typed: a note stays when every word typed is in its title, its
## words or the names of its components and its Format's format ([method NoteStore.summary_of] `words`).
## Escape clears it; Enter opens the first note left.
##
## A note saved, made or deleted elsewhere shows up as its file or folder is seen to change ([FileWatch]) - at once while the
## grid is shown, else as it is shown again - and a note's file is read again only when it changed.

signal opened(path: String)
signal delete_asked(path: String)

const TILE := 272.0
const TILE_LEAST := 200.0
const GAP := 16.0
const MARGIN := 24.0
const MOST_COLS := 3
const LEAST_COLS := 2

## The size of everything on it: 1 on a desktop, larger on a phone.
var s := 1.0
## Whether a tile carries an × ([signal delete_asked]).
var deletable := true
## Where the owner puts its buttons, right of the search.
var actions: HBoxContainer
var search: LineEdit
## How many columns the tiles stand in, and how big each is, as last laid out.
var columns := 0
var side := 0.0

var _top: Control
var _header: VBoxContainer
var _scroll: ScrollContainer
var _column: VBoxContainer
var _grid: GridContainer
var _empty: Label
var _tiles: Array = []          # [NoteTile], in the list's order
var _known := {}                # path -> {mtime, summary}: a file read again only when it changed
var _seen := ""
var _stale := false             # a note changed while the grid was hidden


func _init(p_scale := 1.0, p_deletable := true) -> void:
	s = p_scale
	deletable = p_deletable
	add_theme_constant_override("separation", roundi(18 * s))
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build()


func _ready() -> void:
	resized.connect(_layout)
	visibility_changed.connect(func() -> void:
		if _stale and is_visible_in_tree():
			refresh())
	refresh(true)
	_layout()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var at := get_global_mouse_position()
	var view := _scroll.get_global_rect()
	for tile: NoteTile in _tiles:
		tile.set_hover(tile.visible and view.has_point(at) and tile.get_global_rect().has_point(at))


func _build() -> void:
	# A plain control, not a container, and the header placed in it by hand ([method _layout]): a container
	# takes its child's width as its own least, so the grid could never lay out narrower than the last layout.
	_top = Control.new()
	_top.resized.connect(_place_header)
	add_child(_top)
	_header = VBoxContainer.new()
	_header.add_theme_constant_override("separation", roundi(4 * s))
	_top.add_child(_header)
	var name := Controls.label(Boot.NAME)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_font_size_override("font_size", roundi(24 * s))
	_header.add_child(name)
	var sub := Controls.label(Boot.TAGLINE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", roundi(12 * s))
	sub.modulate = Color(1, 1, 1, 0.55)
	_header.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, roundf(10 * s))
	_header.add_child(gap)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(8 * s))
	_header.add_child(row)
	search = LineEdit.new()
	search.placeholder_text = "Search notes"
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.custom_minimum_size = Vector2(0, roundf(38 * s))
	search.clear_button_enabled = true
	search.right_icon = Icons.texture("search", roundi(16 * s))
	search.add_theme_font_size_override("font_size", roundi(14 * s))
	for state: Variant in ["normal", "focus", "read_only"]:
		search.add_theme_stylebox_override(state, _pill(state == "focus"))
	search.text_changed.connect(func(_t: String) -> void: filter())
	search.text_submitted.connect(func(_t: String) -> void:
		var first := visible_paths()
		if not search.text.strip_edges().is_empty() and not first.is_empty():
			opened.emit(first[0]))
	search.gui_input.connect(func(e: InputEvent) -> void:
		var k := e as InputEventKey
		if k != null and k.pressed and k.keycode == KEY_ESCAPE and not search.text.is_empty():
			search.clear()
			filter()
			search.accept_event())
	row.add_child(search)
	actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", roundi(2 * s))
	row.add_child(actions)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# never shown and never needed (the tiles are laid out to fit), and unlike disabled it does not take the
	# tiles' width as the grid's least - the same trap as the header's
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	var mid := CenterContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.use_top_left = false
	_scroll.add_child(mid)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", roundi(GAP * s))
	mid.add_child(_column)
	_empty = Label.new()
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.add_theme_font_size_override("font_size", roundi(13 * s))
	_empty.modulate = Color(1, 1, 1, 0.55)
	_empty.visible = false
	_column.add_child(_empty)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", roundi(GAP * s))
	_grid.add_theme_constant_override("v_separation", roundi(GAP * s))
	_column.add_child(_grid)
	# room under the last row, so it scrolls clear of the bottom-right row of buttons
	var foot := Control.new()
	foot.custom_minimum_size = Vector2(0, Shell.ROW_TOP * s)
	_column.add_child(foot)


## The rectangle the notes and their header fill (global), whatever is scrolled out of sight.
func filled() -> Rect2:
	var r := _column.get_global_rect()
	return Rect2(r.position.x, global_position.y, r.size.x, size.y)


## The tiles, and the rectangle they scroll in (global).
func cards() -> Array[Control]:
	var out: Array[Control] = []
	out.assign(_tiles)
	return out


func within() -> Rect2:
	return _scroll.get_global_rect()


## Rebuild the tiles when the notes changed ([param force]: whether or not they did).
func refresh(force := false) -> void:
	_stale = false
	var notes := NoteStore.list()
	_watch(notes)
	var sig := JSON.stringify(notes)
	if sig == _seen and not force:
		return
	_seen = sig
	for t: Variant in _tiles:
		(t as Node).queue_free()
	_tiles.clear()
	var known := {}
	for n: Variant in notes:
		var p := String(n["path"])
		var m := int(n["mtime"])
		# (read again when its file changed, though its place in the list stays where a tool's rewrite left it)
		var stamp := NoteStore.stamp(p)
		var was: Dictionary = _known.get(p, {})
		var summary: Dictionary = was["summary"] if int(was.get("mtime", -1)) == stamp else NoteStore.summary_of(p)
		known[p] = {"mtime": stamp, "summary": summary}
		var tile := NoteTile.new(p, summary, m, s, deletable)
		tile.set_meta("words", String(summary.get("words", "")))
		tile.opened.connect(func(q: String) -> void: opened.emit(q))
		tile.delete_asked.connect(func(q: String) -> void: delete_asked.emit(q))
		_grid.add_child(tile)
		_tiles.append(tile)
	_known = known
	_layout()
	filter()


## Each note's file and every folder notes are listed from watched ([FileWatch]).
func _watch(notes: Array) -> void:
	FileWatch.unwatch("", self)
	var told := func(_path: String) -> void:
		if is_visible_in_tree():
			refresh()
		else:
			_stale = true
	for p: String in PackedStringArray([NoteStore.folder()]) + NoteStore.sources():
		FileWatch.watch(p, self, told)
	for n: Variant in notes:
		FileWatch.watch(String((n as Dictionary)["path"]), self, told)


## Show only the notes the search finds, and say so when none is left.
func filter() -> void:
	var terms := Array(search.text.to_lower().split(" ", false))
	var shown := 0
	for tile: NoteTile in _tiles:
		var words := String(tile.get_meta("words", ""))
		tile.visible = terms.all(func(w: String) -> bool: return words.contains(w))
		shown += 1 if tile.visible else 0
	if _tiles.is_empty():
		_empty.text = "No notes yet. The + above makes one."
	elif shown == 0:
		_empty.text = "No note says \"%s\"." % search.text.strip_edges()
	_empty.visible = shown == 0
	_grid.visible = shown > 0


## The notes the grid shows, in its order.
func visible_paths() -> Array:
	return _tiles.filter(func(t: NoteTile) -> bool: return t.visible).map(func(t: NoteTile) -> String: return t.path)


## The tile for [param path], or null.
func tile_of(path: String) -> NoteTile:
	for t: Variant in _tiles:
		if (t as NoteTile).path == path:
			return t
	return null


## As many columns as fit, each tile as big as it may be: from [constant MOST_COLS] down, the first count
## whose tiles are at least [constant TILE_LEAST], never under [constant LEAST_COLS] (narrower than that,
## the tiles shrink instead).
func _layout() -> void:
	if size.x <= 0.0:
		return
	var gap := GAP * s
	var room := size.x - 2.0 * MARGIN * s
	var cols := MOST_COLS
	while cols > LEAST_COLS and cols * TILE_LEAST * s + (cols - 1) * gap > room:
		cols -= 1
	var px := maxf(floorf(minf(TILE * s, (room - (cols - 1) * gap) / cols)), 40.0)
	columns = cols
	side = px
	_grid.columns = cols
	for t: Variant in _tiles:
		(t as NoteTile).set_side(px)
	var w := cols * px + (cols - 1) * gap
	_header.custom_minimum_size = Vector2(w, 0)
	_empty.custom_minimum_size = Vector2(w, 0)
	_place_header()


## The header centered over the tiles, as wide as they are; its row as tall as it is.
func _place_header() -> void:
	var h := _header.get_combined_minimum_size()
	_top.custom_minimum_size = Vector2(0, h.y)
	_header.size = h
	_header.position = Vector2(floorf((_top.size.x - h.x) / 2.0), 0)


func _pill(focused: bool) -> StyleBoxFlat:
	var b := Controls.box(Color(1, 1, 1, 0.07 if focused else 0.05), roundi(8 * s), Color(1, 1, 1, 0.28 if focused else 0.1), 1)
	b.content_margin_left = roundf(14 * s)
	b.content_margin_right = roundf(10 * s)
	b.content_margin_top = roundf(6 * s)
	b.content_margin_bottom = roundf(6 * s)
	return b
