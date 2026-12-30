extends VBoxContainer
class_name DistributionsCard

## DistributionsCard - what a note's show has many of, one list, each tuned as a whole: the CROWD heard round the voices (a
## distribution of voices, [CrowdCard]), each ROW of the open episode's `distributions.json` that does not live (its buildings,
## its trees, its lights: [PlacedRows]), the SMALL AGENTS flying over it, and the SETS OF COLORS its things are drawn from
## ([ColorSets]). An entry is there only where there is something to tune. ITS × TAKES IT OFF THE OPEN EPISODE - the crowd, a row
## - and "+ Add" puts it back as it was, or makes a set of colors.
##
## A SET's entry: its colors, how far each thing strays from them, and what it colors. A set of the episode's palette changed
## here, or one made here, is the note's: it stands over every episode's set of that name, shows at once, and the agent that lays
## out the next episode is told of it ([method DistributedPart.language]).
##
## WHAT IT COSTS to draw is under the rows, counted and grayed ([WorldBill]): which of them the triangles are, so one too heavy
## for how many there are of it is seen here. WHAT SHAPES IT is under that: the numbers in the code that act on this place, grayed
## ([ShapedBy], data/shaping/distributions.json).
##
## The note may take another PALETTE than its episodes' (`palette`, a file of data/palettes/): its sets stand over theirs, under
## the note's own.
##
## Its block is `distributions:` (`{crowd, palette, sets, agents}`, each left out where it says nothing). The reading reads the
## crowd's of it ([member ReadingPanel.distributions]); a format is handed the rest in its document ([method scene_block]).
##
## Test: tests/world/distributions_card_unit.gd.

const KEY := "distributions"
const AGENTS := {
	"many": {"label": "How many", "type": "count", "default": 1, "min": 1, "max": SmallAgent.MANY_MOST,
		"blurb": "How many of each small agent on the Agents card fly."},
}
## The choice of no other palette, and of no set for a part.
const OWN := "own"
const PALETTE := {
	"palette": {"label": "Palette", "type": "choice", "default": OWN, "options": [OWN], "labels": {OWN: "as the episode has it"},
		"blurb": "The sets of colors the place is drawn from, by name: another palette's walls, roofs and leaves in place of the episode's."},
}
const SET_ROWS := {
	"vary": {"label": "Strays", "type": "fraction", "default": 0.06, "blurb": "How far each thing's own color strays from the one it drew: 0 the same exactly, 0.06 as one batch of paint from the next, 0.2 weathered each its own way."},
	"blurb": {"label": "What for", "type": "text", "default": "",
		"blurb": "What it colors, in a few words: the agent that lays out an episode reads it."},
}
const NEW_SET := {"colors": ["#b8a789", "#a08a6a"], "vary": 0.06}
const SWATCH := Vector2(30, 24)
const COSTS := "Counted at the moment of the show where the most is drawn. Shown, not changed from here."
const SHAPES := "The numbers in the code that shape this place, only those acting on it now. Shown, not changed from here."

var crowd: CrowdCard
var _block := {}
var _panel: ReadingPanel = null
var _crowd_entry: EntryCard
var _rows_box: VBoxContainer
var _sets_box: VBoxContainer
var _rows_shown: EntryList
var _sets_shown: EntryList
var _bill_box: VBoxContainer
var _shapes_box: VBoxContainer
var _none: Label
var _add: MenuButton
var _adds: Array[Callable] = []  # what each item of "+ Add" does
var _palette: SchemaForm
var _open := {}
var _rows := PlacedRows.new()                  # which entries are open
var _seen: Array = []            # what the lists were drawn from
var _seen_file := {}             # ...the file, the very one held ([method Files.held])


## The card for a note's panel, from [param ctx] ([method NoteCards.make]): its `workspace`, handed the crowd it is heard with and
## its part of the document.
static func for_note(ctx: Dictionary) -> DistributionsCard:
	var c := DistributionsCard.new()
	c._panel = ctx.get("workspace") as ReadingPanel
	c._rows.panel = c._panel
	c._rows.takes_off = true
	c._rows.tell = c._tell
	var blocks: Variant = ctx.get("blocks")
	var own: Variant = (blocks as Dictionary).get(KEY) if blocks is Dictionary else null
	c.crowd.workspace = c._panel
	c.apply(own if own is Dictionary else {})
	if c._panel != null:
		c._panel.distributions = c.capture
		c._panel.document_parts[KEY] = func() -> Dictionary: return {KEY: c.scene_block()}
		c._panel.episode_changed.connect(func() -> void: c._retake.call_deferred())
		c._panel.own_put_back.connect(func() -> void: c._retake.call_deferred())
	return c


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_none = Controls.words("Nothing here is many yet: an episode seen as a place lists what it laid out here, its crowd among it.", 12)
	add_child(_none)
	crowd = CrowdCard.new()
	_crowd_entry = EntryCard.new("Crowd", "",
		"The people heard round the voices: a distribution of voices, drawn for each episode.")
	_crowd_entry.options.add_child(crowd)
	add_child(_crowd_entry)
	_rows_box = Controls.column(4)
	add_child(_rows_box)
	_rows_shown = EntryList.new(_rows_box)
	var fields := PALETTE.duplicate(true)
	var all := ColorSets.files()
	(fields["palette"]["options"] as Array).append_array(all.keys())
	(fields["palette"]["labels"] as Dictionary).merge(all)
	_palette = SchemaForm.bound(fields, func(k: String) -> Variant: return _block.get(k), func(k: String, v: Variant) -> void:
		if v == null or String(v) == OWN:
			_block.erase(k)
		else:
			_block[k] = String(v)
		_changed())
	add_child(_palette)
	_bill_box = Controls.column(4)
	add_child(_bill_box)
	_shapes_box = Controls.column(4)
	add_child(_shapes_box)
	_sets_box = Controls.column(4)
	add_child(_sets_box)
	_sets_shown = EntryList.new(_sets_box)
	_add = MenuButton.new()
	_add.text = "+ Add"
	_add.flat = false
	_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add.about_to_popup.connect(_offer)
	_add.get_popup().index_pressed.connect(func(i: int) -> void: _adds[i].call())
	add_child(_add)
	_crowd_entry.set_remove(_take_crowd.bind(true), "Take the crowd off this episode")
	crowd.changed.connect(_crowd_changed)


func _ready() -> void:
	_retake()


# --- the block ------------------------------------------------------------------------------------

## The note's block: its crowd, its sets of colors, its small agents.
func capture() -> Dictionary:
	var out := _block.duplicate(true)
	var c := crowd.capture()
	if c.is_empty():
		out.erase("crowd")
	else:
		out["crowd"] = c
	return out


func apply(block: Dictionary) -> void:
	_block = block.duplicate(true)
	crowd.apply(block.get("crowd", {}) if block.get("crowd") is Dictionary else {})
	_palette.refresh()
	_retake()


## The block as a format reads it: the note's sets of colors and small agents, and how the open episode's rows are tuned.
func scene_block() -> Dictionary:
	var out := {"rows": _rows.tuning()}
	var sets := sets_of(_block)
	if not sets.is_empty():
		out["sets"] = sets
	if _block.get("agents") is Dictionary:
		out["agents"] = (_block["agents"] as Dictionary).duplicate(true)
	return out


## The sets of colors a note's [param block] lays over its episodes': its palette's, its own over them.
static func sets_of(block: Dictionary) -> Dictionary:
	return sets_in({"colors": {"palette": String(block.get("palette", ""))}}, block.get("sets"))


# --- the open episode -----------------------------------------------------------------------------

# --- drawing --------------------------------------------------------------------------------------

## The lists drawn again where what they show changed.
func _retake() -> void:
	if not is_inside_tree():
		return
	# (the file is held until it changes, so the same one is the very same object: never hashed whole)
	var file := _rows.file()
	var small := _small_agents()
	var bill := _bill()
	var off := PackedStringArray()
	for row in PlacedRows.of(file, false):
		if _rows.is_off(String(row["key"])):
			off.append(String(row["key"]))
	var now := [_rows.dir(), sets_of(_block).hash(), small, bill, off, EpisodeOwn.crowdless(_rows.dir())]
	var other := not Files.same_held(file, _seen_file)
	if now != _seen or other:
		_seen = now
		_seen_file = file
		_draw_rows(file, small)
		_draw_sets(file)
		_draw_bill(file, bill)
		if other:
			_draw_shapes(_shapes_box, file)
		_crowd_changed()


# What the open episode's place costs to draw, {} while it is not the one that plays.
func _bill() -> Dictionary:
	return WorldTiers.bill if not _rows.dir().is_empty() and WorldTiers.bill.get("dir", "") == _rows.dir() else {}


func _draw_bill(file: Dictionary, bill: Dictionary) -> void:
	for c in _bill_box.get_children():
		c.queue_free()
	var names := {}
	for row: Dictionary in Distribution.rows_of(file):
		names[String(row["key"])] = String(row["label"])
	_bill_box.visible = not bill.is_empty()
	if not bill.is_empty():
		_bill_box.add_child(UsedList.new(WorldBill.used(bill, names), "What it costs", COSTS))


# (apart from the bill, which comes as the show plays: an entry left open stays open)
static func _draw_shapes(into: VBoxContainer, file: Dictionary) -> void:
	for c in into.get_children():
		c.queue_free()
	into.set_meta("of", file)
	# (read on a worker: a number may stand in a script nothing has loaded yet. The card may be gone, or on another place, by
	# then)
	var parts: Array[Used] = await Workers.away(func() -> Array[Used]:
		return ShapedBy.used(KEY, file, TrueLengths.scale_of(file)), "what shapes a place", [] as Array[Used])
	if is_instance_valid(into) and is_same(into.get_meta("of"), file):
		into.add_child(UsedList.new(parts, "What shapes it", SHAPES))


func _process(_delta: float) -> void:
	# (an episode's file lands as its step is made)
	if Engine.get_process_frames() % 60 == 0:
		_retake()


func _crowd_changed() -> void:
	var there := crowd.voices() > 0
	_crowd_entry.visible = not EpisodeOwn.crowdless(_rows.dir()) and (there or not crowd.capture().is_empty())
	_crowd_entry.line_label.text = "%d voices" % crowd.voices() if there else ""
	_crowd_entry.line_label.visible = there
	_palette.visible = _sets_shown.size() > 0 or _rows_shown.size() > 0
	_none.visible = not _crowd_entry.visible and _rows_shown.size() == 0 and _sets_shown.size() == 0


func _small_agents() -> int:
	var b: Variant = _panel.block_now(SmallAgent.BLOCK) if _panel != null and is_instance_valid(_panel) else null
	if not (b is Dictionary):
		return 0
	var feed := _panel.episode_feed()
	return SmallAgent.in_use(SmallAgent.list_of({SmallAgent.BLOCK: b}), feed.seed() if feed != null else SmallAgent.ANY).size()


func _draw_rows(file: Dictionary, small: int) -> void:
	var shown: Array[EntryList.Row] = []
	var scale := TrueLengths.scale_of(file)
	var sets := sets_in(file, sets_of(_block))
	for row: Dictionary in PlacedRows.of(file, false):
		if not _rows.is_off(String(row["key"])):
			shown.append(EntryList.Row.new("row:" + String(row["key"]), [_rows.dir(), scale, row, sets.keys()],
				_row_entry.bind(row, sets, scale)))
	if small > 0:
		shown.append(EntryList.Row.new("agents", [small, _block.get("agents")], _agents_entry.bind(small)))
	_rows_shown.show_rows(shown)


func _row_entry(row: Dictionary, sets: Dictionary, scale: float) -> EntryCard:
	var e := _rows.entry(row, sets, scale)
	e.set_remove(_take_row.bind(String(row["key"]), true), "Take it off this episode")
	return e


# --- taken off, and put back ----------------------------------------------------------------------

func _take_row(key: String, off: bool) -> void:
	_rows.take_off(key, off)
	_retake()


func _take_crowd(off: bool) -> void:
	# (with no episode open, what is listed is the note's own setting of it)
	if _rows.dir().is_empty():
		crowd.apply({})
		_changed()
		return
	var err := EpisodeOwn.set_crowdless(_rows.dir(), off)
	if not err.is_empty():
		push_warning("ghost: DistributionsCard - %s" % err)
	_retake()


# What "+ Add" offers now: a set of colors, and whatever was taken off the open episode.
func _offer() -> void:
	var menu := _add.get_popup()
	menu.clear()
	_adds = []
	_put("Colors", "A set of colors of your own: give it to any part of what an episode laid out, and the agent laying out the next one is told of it.",
		_add_set)
	if EpisodeOwn.crowdless(_rows.dir()):
		_put("Crowd", "The people heard round the voices, as they were.", _take_crowd.bind(false))
	for row in PlacedRows.of(_rows.file(), false):
		var key := String(row["key"])
		if _rows.is_off(key):
			_put(String(row["label"]) if not String(row["label"]).is_empty() else key, "Back where the episode laid it.",
				_take_row.bind(key, false))


func _put(name: String, tip: String, act: Callable) -> void:
	_add.get_popup().add_item(name)
	_add.get_popup().set_item_tooltip(_adds.size(), tip)
	_adds.append(act)


func _agents_entry(small: int) -> EntryCard:
	var e := EntryCard.of(Entry.new("agents", "Small agents", "%d on the Agents card" % small,
		"The small agents flying over the place, listed on the Agents card."), _open)
	e.options.add_child(SchemaForm.bound(AGENTS,
		func(k: String) -> Variant: return (_block.get("agents", {}) as Dictionary).get(k),
		func(k: String, v: Variant) -> void:
			_block["agents"] = {k: v}
			if v == null or int(v) == 1:
				_block.erase("agents")
			_changed()))
	return e


# --- sets of colors -------------------------------------------------------------------------------

## The sets of colors to show for an episode whose file is [param file]: those its rows use and those it wrote, the note's
## ([param own]) over them, each as written.
static func sets_in(file: Dictionary, own: Variant) -> Dictionary:
	var block: Variant = file.get("colors")
	var out := {}
	if block is Dictionary:
		var palette := String((block as Dictionary).get("palette", ""))
		if Data.keys("palettes").has(palette):
			out.merge(Data.read("palettes", palette)["sets"])
		if (block as Dictionary).get("sets") is Dictionary:
			out.merge(block["sets"], true)
	if own is Dictionary:
		out.merge(own, true)
	return out.duplicate(true)


func _draw_sets(file: Dictionary) -> void:
	var shown: Array[EntryList.Row] = []
	var own: Dictionary = _block.get("sets", {})
	var all := sets_in(file, sets_of(_block))
	var laid := sets_in(file, sets_of({"palette": _block.get("palette", "")}))
	for key: String in all:
		shown.append(EntryList.Row.new("set:" + key, [all[key], laid.get(key), own.has(key)],
			_set_entry.bind(key, all[key], laid, own.has(key))))
	_sets_shown.show_rows(shown)


func _set_entry(key: String, s: Dictionary, laid: Dictionary, own: bool) -> EntryCard:
	var entry := Entry.new("set:" + key, key.replace("_", " ").capitalize(), String(s.get("blurb", "")),
		"A set of colors: each thing that takes it draws its own.")
	if own:
		entry.remove = func() -> void: _drop_set(key)
		entry.remove_tip = "Put it back as the episode has it" if laid.has(key) else "Take this set away"
		entry.remove_word = "Put back?" if laid.has(key) else "Remove?"
	var e := EntryCard.of(entry, _open)
	e.set_banner(_strip(s))
	e.fill_on_open(func() -> void: _fill_set(e.options, key, s, laid.get(key, {})))
	return e


# Its colors in a row, each as wide as its share.
static func _strip(s: Dictionary) -> Control:
	var row := Controls.row(0)
	var shares: Array = s.get("shares", []) if s.get("shares") is Array else []
	var colors: Array = s.get("colors", [])
	for i in colors.size():
		var c := ColorRect.new()
		c.color = Color.from_string(String(colors[i]), Color.GRAY)
		c.custom_minimum_size = Vector2(4, 10)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = maxf(float(shares[i]), 0.05) if i < shares.size() else 1.0
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(c)
	return row


func _fill_set(into: VBoxContainer, key: String, s: Dictionary, laid: Dictionary) -> void:
	var flow := HFlowContainer.new()
	into.add_child(flow)
	var colors: Array = s.get("colors", [])
	for i in colors.size():
		var pick := ColorPickerButton.new()
		pick.custom_minimum_size = SWATCH
		pick.color = Color.from_string(String(colors[i]), Color.GRAY)
		pick.edit_alpha = false
		pick.tooltip_text = "One of its colors. Right-click takes it away."
		pick.popup_closed.connect(func() -> void:
			var now := "#" + pick.color.to_html(false)
			if now != String(colors[i]):
				var all := colors.duplicate()
				all[i] = now
				_set_field(key, s, {"colors": all}))
		pick.gui_input.connect(func(e: InputEvent) -> void:
			var b := e as InputEventMouseButton
			if b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and colors.size() > 1:
				_set_field(key, s, without_color(s, i)))
		flow.add_child(pick)
	if colors.size() < ColorSets.MOST:
		flow.add_child(Controls.button("+", "Another color, as common as the rest.", func() -> void:
			_set_field(key, s, with_color(s, String(colors.back()) if not colors.is_empty() else "#888888"))))
	# (put back, a dial goes to what the episode's set has)
	var fields := SET_ROWS.duplicate(true)
	for k: String in fields:
		(fields[k] as Dictionary)["default"] = laid.get(k, (fields[k] as Dictionary)["default"])
	into.add_child(SchemaForm.bound(fields, func(k: String) -> Variant: return s.get(k),
		func(k: String, v: Variant) -> void: _set_field(key, s, {k: v})))


## What set [param s] changes by with color [param i] gone, its share with it.
static func without_color(s: Dictionary, i: int) -> Dictionary:
	var colors: Array = (s["colors"] as Array).duplicate()
	colors.remove_at(i)
	var out := {"colors": colors}
	if s.get("shares") is Array and (s["shares"] as Array).size() > i:
		var shares: Array = (s["shares"] as Array).duplicate()
		shares.remove_at(i)
		out["shares"] = shares
	return out


## ...and with [param color] after the rest, as common as they are between them.
static func with_color(s: Dictionary, color: String) -> Dictionary:
	var out := {"colors": (s.get("colors", []) as Array) + [color]}
	var shares: Array = s.get("shares", []) if s.get("shares") is Array else []
	if not shares.is_empty():
		var sum := 0.0
		for w: Variant in shares:
			sum += float(w)
		out["shares"] = shares + [sum / shares.size()]
	return out


# Set [param key], as shown [param s], the note's from now with [param changed] laid over it.
func _set_field(key: String, s: Dictionary, changed: Dictionary) -> void:
	var sets: Dictionary = _block.get("sets", {})
	var now := s.merged(changed, true)
	for k: String in now.keys():
		if now[k] == null:
			now.erase(k)
	sets[key] = now
	_block["sets"] = sets
	_changed()


func _add_set() -> void:
	var sets: Dictionary = _block.get("sets", {})
	var all := sets_in(_rows.file(), sets_of(_block))
	var n := 1
	while all.has("colors_%d" % n):
		n += 1
	var key := "colors_%d" % n
	sets[key] = NEW_SET.duplicate(true)
	_block["sets"] = sets
	_open["set:" + key] = true
	_changed()


func _drop_set(key: String) -> void:
	var sets: Dictionary = _block.get("sets", {})
	sets.erase(key)
	if sets.is_empty():
		_block.erase("sets")
	_changed()


# --- telling --------------------------------------------------------------------------------------

func _changed() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.touch()
	_retake.call_deferred()
	_tell()


func _tell() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live_block(KEY, scene_block())
