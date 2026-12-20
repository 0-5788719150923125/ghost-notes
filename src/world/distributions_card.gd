extends VBoxContainer
class_name DistributionsCard

## DistributionsCard - what a note's show has many of, one list, each tuned as a whole: the CROWD heard round the voices (a
## distribution of voices, [CrowdCard]), each ROW of the open episode's `distributions.json` (its buildings, its trees, its
## lights: [Distribution]), the SMALL AGENTS flying over it, and the SETS OF COLORS its things are drawn from ([ColorSets]). An
## entry is there only where there is something to tune; "+ Add" makes a set of colors.
##
## A ROW's entry: shown or not, how many of it, how large, how bright, and which set of colors each of its parts takes ([constant
## ROW]; a part is the name of a material of the props it copies). They are the open episode's own ([EpisodeOwn], [constant
## OWN_ROW]), never carried to another, whose rows are its own.
##
## A SET's entry: its colors, how far each thing strays from them, and what it colors. A set of the episode's palette changed
## here, or one made here, is the note's: it stands over every episode's set of that name, shows at once, and the agent that lays
## out the next episode is told of it ([method DistributedPart.language]).
##
## The note may take another PALETTE than its episodes' (`palette`, a file of data/palettes/): its sets stand over theirs, under
## the note's own.
##
## Its block is `distributions:` (`{crowd, palette, sets, agents}`, each left out where it says nothing). The reading reads the
## crowd's of it ([member ReadingPanel.distributions]); a format is handed the rest in its document ([method scene_block]).
##
## Test: tests/world/distributions_card_unit.gd.

const KEY := "distributions"
## The row of an episode's own that keeps how its rows are tuned ([EpisodeOwn]).
const OWN_ROW := "distributions.rows"
const FILE := "distributions.json"
## How one row is tuned ([method Distribution.tuned]).
const ROW := {
	"shown": {"label": "Shown", "type": "toggle", "default": true, "blurb": "Whether it is there at all."},
	"many": {"label": "How many", "type": "fraction", "default": 1.0,
		"blurb": "How many of its copies stand, of those the episode laid: 1 every one."},
	"size": {"label": "Size", "type": "number", "default": 1.0, "min": 0.3, "max": 3.0, "step": 0.05,
		"blurb": "Times the size the episode gave each copy."},
	"glow": {"label": "Glow", "type": "number", "default": 1.0, "min": 0.0, "max": 4.0, "step": 0.05,
		"blurb": "Times the light of its own each copy shines with, its lit windows too."},
}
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

var crowd: CrowdCard
var _block := {}
var _panel: ReadingPanel = null
var _crowd_entry: EntryCard
var _rows_box: VBoxContainer
var _sets_box: VBoxContainer
var _none: Label
var _palette: SchemaForm
var _open := {}                  # which entries are open
var _seen: Array = []            # what the lists were drawn from


## The card for a note's panel, from [param ctx] ([method NoteCards.make]): its `workspace`, handed the crowd it is heard with and
## its part of the document.
static func for_note(ctx: Dictionary) -> DistributionsCard:
	var c := DistributionsCard.new()
	c._panel = ctx.get("workspace") as ReadingPanel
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
	_sets_box = Controls.column(4)
	add_child(_sets_box)
	add_child(Controls.button("+ Add colors", "A set of colors of your own: give it to any part of what an episode laid out, and the agent laying out the next one is told of it.", _add_set))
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
	var out := {"rows": tuning()}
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

func _dir() -> String:
	var feed := _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	return feed.folder() if feed != null else ""


## How the open episode's rows are tuned: row key -> its [constant ROW] values and its `colors`, what is left out as laid.
func tuning() -> Dictionary:
	var rows: Variant = EpisodeOwn.read(_dir()).get("rows")
	var t: Variant = (rows as Dictionary).get(OWN_ROW) if rows is Dictionary else null
	return (t as Dictionary).duplicate(true) if t is Dictionary else {}


func _tune(row: String, k: String, v: Variant, default: Variant) -> void:
	var dir := _dir()
	if dir.is_empty():
		return
	var all := tuning()
	var mine: Dictionary = all.get(row, {}) if all.get(row) is Dictionary else {}
	if v == null or v == default:
		mine.erase(k)
	else:
		mine[k] = v
	if mine.is_empty():
		all.erase(row)
	else:
		all[row] = mine
	var own := EpisodeOwn.read(dir)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	if all.is_empty():
		rows.erase(OWN_ROW)
	else:
		rows[OWN_ROW] = all
	own["rows"] = rows
	var err := EpisodeOwn.write(dir, own)
	if not err.is_empty():
		push_warning("ghost: DistributionsCard - %s" % err)
	_tell()


func _file() -> Dictionary:
	var dir := _dir()
	var d: Variant = Files.held(dir.path_join(FILE), _parsed) if not dir.is_empty() else null
	return d if d is Dictionary else {}


static func _parsed(path: String) -> Variant:
	return TrueLengths.read(path)


# --- drawing --------------------------------------------------------------------------------------

## The lists drawn again where what they show changed.
func _retake() -> void:
	if not is_inside_tree():
		return
	var file := _file()
	var small := _small_agents()
	var now := [_dir(), file.hash(), sets_of(_block).hash(), small]
	if now != _seen:
		_seen = now
		_draw_rows(file, small)
		_draw_sets(file)
	_crowd_changed()


func _process(_delta: float) -> void:
	# (an episode's file lands as its step is made)
	if Engine.get_process_frames() % 60 == 0:
		_retake()


func _crowd_changed() -> void:
	var there := crowd.voices() > 0
	_crowd_entry.visible = there or not crowd.capture().is_empty()
	_crowd_entry.line_label.text = "%d voices" % crowd.voices() if there else ""
	_crowd_entry.line_label.visible = there
	_palette.visible = _sets_box.get_child_count() > 0 or _rows_box.get_child_count() > 0
	_none.visible = not _crowd_entry.visible and _rows_box.get_child_count() == 0 and _sets_box.get_child_count() == 0


func _small_agents() -> int:
	var b: Variant = _panel.block_now(SmallAgent.BLOCK) if _panel != null and is_instance_valid(_panel) else null
	return SmallAgent.in_use(SmallAgent.list_of({SmallAgent.BLOCK: b})).size() if b is Dictionary else 0


func _draw_rows(file: Dictionary, small: int) -> void:
	_clear(_rows_box)
	var rows := Distribution.rows_of(file)
	var scale := TrueLengths.scale_of(file)
	var sets := sets_in(file, sets_of(_block))
	for row: Dictionary in rows:
		var key := String(row["key"])
		var e := EntryCard.of(Entry.new("row:" + key, String(row["label"]) if not String(row["label"]).is_empty() else key,
			row_line(row, scale), "One of the episode's distributions: copies laid out and each made its own."), _open)
		e.fill_on_open(func() -> void: e.options.add_child(_row_form(row, sets)))
		_rows_box.add_child(e)
	if small > 0:
		var e := EntryCard.of(Entry.new("agents", "Small agents", "%d on the Agents card" % small,
			"The small agents flying over the place, listed on the Agents card."), _open)
		e.options.add_child(SchemaForm.bound(AGENTS,
			func(k: String) -> Variant: return (_block.get("agents", {}) as Dictionary).get(k),
			func(k: String, v: Variant) -> void:
				_block["agents"] = {k: v}
				if v == null or int(v) == 1:
					_block.erase("agents")
				_changed()))
		_rows_box.add_child(e)


func _row_form(row: Dictionary, sets: Dictionary) -> SchemaForm:
	var key := String(row["key"])
	var laid: Dictionary = row.get("colors", {})
	var fields := ROW.duplicate(true)
	if not lights(row):
		fields.erase("glow")
	var names := PackedStringArray(sets.keys())
	for part in _parts_of(row):
		fields["color:" + part] = {"label": part.capitalize(), "type": "choice", "default": String(laid.get(part, OWN)),
			"options": [OWN] + Array(names), "labels": {OWN: "as made"},
				"blurb": "The set of colors its %s is drawn from, each copy its own." % part}
	return SchemaForm.bound(fields,
		func(k: String) -> Variant:
			var mine: Dictionary = tuning().get(key, {})
			if k.begins_with("color:"):
				return (mine.get("colors", {}) as Dictionary).get(k.trim_prefix("color:"))
			return mine.get(k),
		func(k: String, v: Variant) -> void:
			if not k.begins_with("color:"):
				_tune(key, k, v, (ROW[k] as Dictionary)["default"])
				return
			var part := k.trim_prefix("color:")
			var colors: Dictionary = (tuning().get(key, {}) as Dictionary).get("colors", {})
			if v == null or String(v) == String(laid.get(part, OWN)):
				colors.erase(part)
			else:
				colors[part] = String(v)
			_tune(key, "colors", colors, {}))


## The parts of what [param row] copies that may be colored apart: those its episode colors, then each material of its props.
func _parts_of(row: Dictionary) -> PackedStringArray:
	var out := PackedStringArray((row.get("colors", {}) as Dictionary).keys())
	var got: Variant = (_panel.document_parts["parts"] as Callable).call() if _panel != null \
		and _panel.document_parts.get("parts") is Callable else {}
	var makes: Variant = DataPath.at(got, ["parts", "set", "makes"])
	var plan: Variant = Files.held(_dir().path_join("plan.json"), _parsed)
	var adds: Variant = (plan as Dictionary).get("adds", []) if plan is Dictionary else []
	for m: Dictionary in row["members"]:
		var choice := PropMakes.make_for(String(m["thing"]), makes if makes is Dictionary else {}, adds if adds is Array
			else [])
		var mats: Variant = PropMakes.spec("member", choice, 0).get("materials") if not choice.is_empty() else null
		for k: Variant in mats if mats is Dictionary else {}:
			if ColorSets.part_for(String(k), {}.merged(_as_keys(out))).is_empty():
				out.append(String(k))
	return out


static func _as_keys(names: PackedStringArray) -> Dictionary:
	var out := {}
	for n in names:
		out[n] = true
	return out


## Whether row [param row] shines: its law gives a glow, or its things' lit parts a light.
static func lights(row: Dictionary) -> bool:
	return (row.get("law", []) as Array).any(func(t: Variant) -> bool:
		return t is Dictionary and String((t as Dictionary).get("name", "")) in ["glow", "lit"])


## How many times the copies of a row are drawn to tell how tall they come ([method tall_of]).
const TALL_TRIES := 64


## How tall the copies of [param row] stand in a place at [param scale], said ("11 to 15 m tall"); "" where it is their ground's to
## say, or their layout's.
static func tall_of(row: Dictionary, scale: float) -> String:
	for t: Variant in row.get("law", []):
		var term := DataPath.record(t)
		if String(term.get("name", "")) != "h":
			continue
		var names := Formula.names_in(String(term.get("formula", "")))
		for n in names:
			if not n.begins_with("r") or not n.substr(1).is_valid_int():
				return ""
		var made := Formula.compile(String(term["formula"]), names)
		if not bool(made["ok"]):
			return ""
		var r := Roll.rng(1, "tall")
		var lo := INF
		var hi := -INF
		for i in TALL_TRIES:
			var at := {}
			for n in names:
				at[n] = r.randf()
			var h := float(Formula.run(made["code"], at))
			lo = minf(lo, h)
			hi = maxf(hi, h)
		var by := scale / 100.0 if scale > 0.0 else 1.0
		return Measure.span(lo * by, hi * by, 2) + " tall"
	return ""


## Row [param row]'s line: how it is laid, how tall its copies stand in a place at [param scale], and what its parts are colored
## from.
static func row_line(row: Dictionary, scale := 0.0) -> String:
	var out := PackedStringArray([String((row["layout"] as Dictionary).get("use", ""))])
	var tall := tall_of(row, scale)
	if not tall.is_empty():
		out.append(tall)
	var tiles: Array = row.get("tiles", [])
	if tiles.size() == 2:
		out.append("%d tiles out" % int(tiles[1]))
	for part: Variant in row.get("colors", {}):
		out.append("%s: %s" % [part, row["colors"][part]])
	return " · ".join(out)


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
	_clear(_sets_box)
	var own: Dictionary = _block.get("sets", {})
	var all := sets_in(file, sets_of(_block))
	var laid := sets_in(file, sets_of({"palette": _block.get("palette", "")}))
	for key: String in all:
		var s: Dictionary = all[key]
		var entry := Entry.new("set:" + key, key.replace("_", " ").capitalize(), String(s.get("blurb", "")),
			"A set of colors: each thing that takes it draws its own.")
		if own.has(key):
			entry.remove = func() -> void: _drop_set(key)
			entry.remove_tip = "Put it back as the episode has it" if laid.has(key) else "Take this set away"
			entry.remove_word = "Put back?" if laid.has(key) else "Remove?"
		var e := EntryCard.of(entry, _open)
		e.set_banner(_strip(s))
		e.fill_on_open(func() -> void: _fill_set(e.options, key, s, laid.get(key, {})))
		_sets_box.add_child(e)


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
	var all := sets_in(_file(), sets_of(_block))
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


static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
