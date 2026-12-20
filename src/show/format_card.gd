extends VBoxContainer
class_name FormatCard

## FormatCard - what the note is shown in, one card. Its block in a document is `format:`.
##
## The format is what the show is carried on: a row of [member Format.REGISTRY] that no component owns (the seeded show, full
## frame, a comic, a novel, a notebook, a tablet, a letter, a dispatch desk). Under it stand the shared rows (the frame, scene
## hold and flourishes, the handwriting, the films), each shown only where the format `uses` it (how its camera moves is the
## Camera card's, `data/cards/camera.json`), and under those the format's own rows (a row's `card`: the Letter's desk and sketch
## writer, the Desk's desk, the Dispatch desk's number), built from the script the row names. One block holds them all, only what
## the format uses: switching a Letter to a Tablet drops the desk. What a note may set of a format's parts is a card of its own
## under them ([PartRows]: the rows each part marks `note`). The note's pictures stay the Pictures card's ([PicturesCard]).
##
## A format with rows of its own hands the reading what it reads (its `walk`, its `publish`), so the
## panel is built around it: picking or leaving one writes the block and opens the note again ([member
## _reshape]), the path a component attached or detached takes. Every other pick is live (a song's show
## restaged at once, a reading's on its next Play).
##
## What it offers follows the note: a note with only a song gets the formats that need nothing but a
## sound to cut on ([method Format.offered]), and Auto (the original show with nothing to set,
## Auto's definition) is first and shows nothing under the picker. A note whose block names a format it
## cannot have (a Letter whose Voice was detached) keeps it and says what it waits for ([member _held]).
##
## A table show's note (its Table brings this card) is offered Table's formats - its table, a desk - and only those
## ([method Format.offered]): the one picked is the block's, never the remembered format, and is what the next episode is
## made for; each episode is shown in the one it was made for (its `format`).
##
## A row a format cannot use is hidden, by each format's `uses` rather than by branching here; the rows
## move the moment the format does ([signal Director.format_changed]). The block is kept in the note so
## a chapter opened on another machine comes up in the same format and look. The film library stays
## behind: it is this machine's file paths.

## The block this card keeps under a document's `ghost:` key.
const KEY := "format"

## The shared rows the Director keeps (the frame's picker aside), each shown where the format `uses` its tag: the scenes' hold
## and flourishes, the handwriting (its options the hands, [method _hand_keys]) and how often a film is cut in.
const ROWS := {
	"scene_hold": {"type": "times", "label": "Scene hold", "uses": "scenes",
		"blurb": "How long each visual scene stays on screen before the show cuts to the next. 1 is the default; 2 roughly doubles it. The music still decides where in the range each scene lands, so the variety is kept - the whole range just moves. Nothing to do with the speaking voice."},
	"flourishes": {"type": "times", "label": "Flourishes", "min": 0.0, "uses": "scenes",
		"blurb": "How often the show breaks its rhythm - a burst of two or three quick cuts, or a run of beat-synced punches on the current scene. 0 turns them off entirely, 1 is the default. Set this to 0 first if the cutting feels busy: it separates 'too often' from 'too fast'."},
	"hand": {"type": "choice", "label": "Handwriting", "default": "kalam", "uses": "handwriting",
		"blurb": "The hand the words are written in, each stroke drawn by the pen. Random draws one: per session in the Notebook, which changes whenever the audio does; from the note's own number in a Letter, so it is written the same way every time. A named hand stays put, and travels with the note. In a Letter, where the lines and pages break follows it, so the voice's rests do too."},
	"film_frequency": {"type": "fraction", "label": "How often", "default": 0.5, "uses": "films",
		"blurb": "How often a comic page gives one of its panels to footage. This is per PAGE, not per panel, because only one panel may hold footage at a time - at 1 every page has one, at 0 none ever do. With no clips imported it does nothing.\n\nIt is NOT competing with the scene types: a film is not one more entry drawn against the seventy-odd others, it is a separate decision made when the page turns. Measured, a page averages 3.3 panels, so 0.5 is film on about half the pages and one panel in seven; 1 is every page and one panel in three, which is the ceiling one-at-a-time allows."},
}

## A line for the panel's status ("Format: Comic book - takes effect on the next reading.").
signal noted(msg: String)

var _format_pick: OptionButton
var _frame_pick: OptionButton
var _forms := {}            # a shared row's tag -> the form drawing its rows ([constant ROWS])
var _film_list: VBoxContainer
var _film_status: Label
var _film_cutting := -1     # windows being cut when last told, so the status line only changes on change
var _film_dialog: FileDialog = null
var _waiting: Label         # what a format the note cannot have is waiting for
## Rows only some formats use, by the `uses` tag they answer to ([member Format.REGISTRY]).
var _format_rows := {}
## Rows every format that takes settings uses: hidden only under one that takes none (Auto).
var _setting_rows: Array = []
## The formats this card offers, in the picker's order ([method Format.offered]).
var _keys: Array = []
## Whether the note is a reading: a format picked then lands on the next one (a song's is shown at once).
var _reading := true
## The format's own rows ([member Format.REGISTRY] `card`), and the script they were built from ("" for none).
var _own: Control = null
var _own_card := ""
## Write the note as the cards hold it and open it again (the panel's, handed in `ctx`): a pick to or
## from a format with rows of its own.
var _reshape: Callable
## The block of a format the note cannot have, kept as it was until another is picked ({} for none).
var _held := {}
## A table show's note ([member _keys] Table's formats), the format its block names, and a block naming another format
## (a reading made a table show), kept as it was until one of Table's is picked ({} for none).
var _episodic := false
var _fmt := "table"
var _kept := {}


## This card for a note's panel, from what the panel says of itself ([method NoteCards.make]): `reading`
## (the note has a voice, so every format is offered), `provides` (an `episode`: a table show's, offered Table's formats),
## `blocks` (the note's, so the format's own rows
## stand from the first frame), `reshape` (write the note and open it again), and the whole of it handed
## on to the format's own rows (a reading's `workspace`).
static func for_note(ctx: Dictionary) -> FormatCard:
	return FormatCard.new(ctx)


func _init(ctx := {"reading": true}) -> void:
	_reading = bool(ctx.get("reading", false))
	_reshape = ctx.get("reshape", Callable())
	var blocks: Dictionary = ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {}
	_episodic = (ctx.get("provides", []) as Array).has("episode") \
		or Components.provided(Components.attached_of(blocks)).has("episode")
	_keys = Format.offered(["audio", "reading", "episode"] if _episodic else (["audio", "reading"] if _reading else ["audio"]))
	if _episodic:
		var named := String((blocks.get(KEY, {}) as Dictionary).get("use", "")) if blocks.get(KEY) is Dictionary else ""
		_fmt = named if _keys.has(named) else "table"
		if not named.is_empty() and not _keys.has(named):
			_kept = (blocks[KEY] as Dictionary).duplicate(true)
	add_theme_constant_override("separation", 8)
	_format_pick = _format_option()
	_waiting = Label.new()
	_waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_waiting.add_theme_font_size_override("font_size", 12)
	_waiting.add_theme_color_override("font_color", Color(1.0, 0.78, 0.4))
	_waiting.visible = false
	add_child(_waiting)
	_frame_pick = _frame_option()
	_setting_rows.append(_frame_pick.get_parent())
	_build_films()
	for tag: Variant in ["scenes", "handwriting"]:
		_shared_form(tag, self)
	_build_own(ctx)
	sync_format()
	Director.format_changed.connect(sync_format)


## The format's own rows, for the format the note's block names (else the one this run shows): built from
## its row's `card` and handed [param ctx]. None for a format the note cannot have, which is waiting.
func _build_own(ctx: Dictionary) -> void:
	var blocks: Dictionary = ctx.get("blocks", {})
	var block: Variant = blocks.get(KEY)
	var fmt := String((block as Dictionary).get("use", "")) if block is Dictionary else ""
	if fmt.is_empty():
		fmt = _fmt if _episodic else Director.resolved_format()
	if _keys.has(fmt):
		_parts = PartRows.for_note(ctx.merged({"format": fmt}))
		if _parts != null:
			_parts_of = fmt
			_parts.noted.connect(func(msg: String) -> void: noted.emit(msg))
			add_child(_parts)
		_hand_props(ctx.merged({"format": fmt, "parts_rows": _parts}))
	var path := _card_of(fmt)
	if path.is_empty() or not _keys.has(fmt):
		return
	var script: GDScript = load(path) as GDScript
	if script == null:
		push_warning("ghost: the %s format's rows are not built - no script at %s" % [fmt, path])
		return
	_own = script.call("for_note", ctx.merged({"format": fmt, "parts_rows": _parts})) as Control
	_own_card = path
	if _own.has_signal("noted"):
		_own.connect("noted", func(msg: String) -> void: noted.emit(msg))
	var line := HSeparator.new()
	line.modulate = Color(1, 1, 1, 0.35)
	add_child(line)
	_own.set_meta("line", line)
	add_child(_own)


## What the format's parts set down on the note's Props card: each part whose row names a `props` section ([constant
## FormatPart.PARTS], by path) handed [param ctx] and given to the reading's panel (its `prop_sections`), where it has one.
func _hand_props(ctx: Dictionary) -> void:
	var panel: Object = ctx.get("workspace")
	var sections: Variant = panel.get("prop_sections") if panel != null else null
	_handed.clear()
	if not (sections is Array):
		return
	for p: Variant in (Format.REGISTRY.get(String(ctx["format"]), {}) as Dictionary).get("parts", []):
		var row: Dictionary = FormatPart.PARTS.get(String((p as Dictionary).get("part", "")), {}) if p is Dictionary else {}
		if not row.has("props"):
			continue
		var script: GDScript = load(String(row["props"])) as GDScript
		var sec: Variant = script.call("for_note", ctx) if script != null else null
		if sec is PropSection:
			(sections as Array).append(sec)
			_handed.append(sec)


## The note's words, whenever the reading reads them: each section handed to the Props card that shows them is told
## (`words_changed`: a book's cover says the note's title), and the format's own rows where they read them (the Dispatch desk's
## script).
func set_script_text(body: String) -> void:
	for sec: Variant in _handed:
		if (sec as Object).has_method("words_changed"):
			(sec as Object).call("words_changed")
	if _own != null and _own.has_method("set_script_text"):
		_own.call("set_script_text", body)


## What the note may set of its format's parts ([PartRows]), null where they mark nothing, and the format it was built for.
var _parts: PartRows = null
var _parts_of := ""
## The sections handed to the note's Props card.
var _handed: Array = []


## Whether format [param key] has other rows than the ones built: its own rows' script, or what a note may set of its parts.
func _built_other(key: String) -> bool:
	return _card_of(key) != _own_card or (_parts_of != key and (_parts != null or not Format.note_rows(key).is_empty()))


## The script of [param key]'s own rows ([member Format.REGISTRY] `card`), "" for a format with none.
static func _card_of(key: String) -> String:
	var own := String(Registry.field(Format.REGISTRY, key, "card", ""))
	if not own.is_empty() or not Format.REGISTRY.has(key):
		return own
	# (a format made of parts: the rows the first of them with rows brings, [constant FormatPart.PARTS] `card`, or of a part whose
	# own hold those (`card_holds`) - a generated set's only where it writes a thing an episode asks for beside its generator's:
	# what the generator stands is made from what its format hands it, never designed thing by thing; and a recipe's top has none
	# of its own)
	var out := ""
	var of := ""
	for p: Variant in (Format.REGISTRY[key] as Dictionary).get("parts", []):
		var row: Dictionary = FormatPart.PARTS.get(String((p as Dictionary).get("part", "")), {}) if p is Dictionary else {}
		var told: Dictionary = (p as Dictionary).get("settings", {}) if p is Dictionary \
			and (p as Dictionary).get("settings") is Dictionary else {}
		var asks: bool = (told.get("things", []) as Array).any(func(t: Variant) -> bool:
			return t is Dictionary and bool((t as Dictionary).get("asked", false))) if told.get("things") is Array else false
		if row.has("card") and (asks or not told.has("generator")) and not told.has("recipe") \
			and (out.is_empty() or String(row.get("card_holds", "")) == of):
			out = String(row["card"])
			of = String((p as Dictionary).get("part", ""))
	return out


## Show only what the format can use. Asked of the Director, not the picker: a picker driven from code
## has the `item_selected` signal without the index, and `resolved_format` also knows a run launched
## with `--format comic`.
func sync_format() -> void:
	var key := _fmt if _episodic else Director.resolved_format()
	var bare := not Format.takes_settings(key) or not _held.is_empty()
	for row: Variant in _setting_rows:
		(row as Control).visible = not bare
	_refresh_forms()
	Format.show_rows(_format_rows, key)
	if bare:
		for tag: Variant in _format_rows:
			for row: Variant in _format_rows[tag] as Array:
				if is_instance_valid(row):
					(row as Control).visible = false
	if _parts != null and is_instance_valid(_parts):
		_parts.visible = _held.is_empty() and key == _parts_of
	if _own != null and is_instance_valid(_own):
		var mine := _held.is_empty() and _card_of(key) == _own_card
		_own.visible = mine
		(_own.get_meta("line") as Control).visible = mine
	if not _held.is_empty():
		var held := String(_held.get("use", ""))
		_waiting.text = ("⚠  The note is shown as %s, which shows a reading - attach a Voice, or pick another format."
			% Registry.label(Format.REGISTRY, held))
		_format_pick.select(-1)
	elif _keys.has(_shown()):
		_format_pick.select(_keys.find(_shown()))
	_waiting.visible = not _held.is_empty()
	_sync_frames()


## The format the picker shows: the block's at a table show, else the remembered format.
func _shown() -> String:
	return _fmt if _episodic else Director.format


## A format that takes no settings was picked: the dials go back to their defaults, so what it shows is
## the same for every note (Auto's definition, `bare`).
func _to_defaults() -> void:
	Director.set_pacing(1.0)
	Director.set_flourish(1.0)
	Director.set_frame("landscape")
	_refresh_forms()


## The block for a document: the format, and only what it uses - its shared rows' values and its own rows' block. A
## format the note cannot have is its block as it was.
func capture() -> Dictionary:
	if not _held.is_empty():
		return _held.duplicate(true)
	if _episodic:
		if not _kept.is_empty():
			return _kept.duplicate(true)
		var mine := {"use": _fmt}
		# ...and its frame where it is not landscape (portrait, for TikTok): every other table show's block stays as it was
		if Director.frame != "landscape":
			mine["frame"] = Director.frame
		if _own != null and _card_of(_fmt) == _own_card and _own.has_method("capture"):
			mine.merge(_own.call("capture") as Dictionary, false)
		if _parts != null and _fmt == _parts_of:
			mine.merge(_parts.capture(), false)
		return mine
	var key := Director.format
	var out := {"use": key}
	if not Format.takes_settings(key):
		return out
	out["frame"] = Director.frame
	if Format.uses(key, "scenes"):
		out["scene_hold"] = snappedf(Director.pacing, 0.01)
		out["flourishes"] = snappedf(Director.flourish, 0.01)
	if Format.uses(key, "handwriting"):
		out["hand"] = Director.hand
	if Format.uses(key, "films"):
		out["film_frequency"] = snappedf(Films.frequency(), 0.01)
	if _own != null and _card_of(key) == _own_card and _own.has_method("capture"):
		out.merge(_own.call("capture") as Dictionary, false)
	if _parts != null and key == _parts_of:
		out.merge(_parts.capture(), false)
	return out


## ...and back. Each key the block names is set through the control a hand would use, so the card shows
## it and the Director saves it; a key it does not name is left alone. A block whose format has other own
## rows than the ones built (an edit made outside Ghost Notes) opens the note again around them.
func apply(block: Dictionary) -> void:
	var fmt := String(block.get("use", ""))
	if _episodic:
		if _keys.has(fmt):
			_fmt = fmt
			_kept = {}
		elif not fmt.is_empty():
			_kept = block.duplicate(true)
		if Format.FRAME_SIZES.has(String(block.get("frame", ""))):
			Director.set_frame(String(block["frame"]))
		if _parts != null and _fmt == _parts_of:
			_parts.apply(block)
		if _own != null and _card_of(_fmt) == _own_card:
			if _own.has_method("apply"):
				_own.call("apply", block)
		elif _keys.has(fmt) and _built_other(fmt) and _reshape.is_valid():
			_reshape.call_deferred()
		sync_format()
		return
	if Format.REGISTRY.has(fmt) and Format.mode_of(fmt).is_empty() and not _keys.has(fmt):
		_held = block.duplicate(true)
		sync_format()
		return
	_held = {}
	if _keys.has(fmt) and fmt != Director.format:
		Director.set_format(fmt)
		_format_pick.select(_keys.find(fmt))
		if not Format.takes_settings(fmt):
			_to_defaults()
			return
	if Format.FRAME_SIZES.has(String(block.get("frame", ""))):
		Director.set_frame(String(block["frame"]))
		_sync_frames()
	for k: Variant in ["hand", "scene_hold", "flourishes", "film_frequency"]:
		if block.has(k):
			_write(k, block[k])
	_refresh_forms()
	if _parts != null and fmt == _parts_of:
		_parts.apply(block)
	if _own != null and _card_of(fmt) == _own_card:
		if _own.has_method("apply"):
			_own.call("apply", block)
	elif _keys.has(fmt) and _built_other(fmt) and _reshape.is_valid():
		_reshape.call_deferred()
	sync_format()


## What the format's own rows hand the note's Pipeline card (the Letter's sketches), null for none.
func pipeline() -> PipelineSection:
	if _own != null and _own.has_method("pipeline"):
		return _own.call("pipeline") as PipelineSection
	return null


## The format's own rows, null for a format with none.
func own() -> Control:
	return _own


func _tag(feature: String, row: Control) -> void:
	(_format_rows.get_or_add(feature, []) as Array).append(row)


## The format picker: what the show is carried on (see [Format]). Built off the registry, so a new
## presentation appears by being registered. It sits at the top of the card, as the settings below are
## qualified by it. A format impossible on this machine ([member Format.REGISTRY] `capabilities`) is
## grayed, saying why.
func _format_option() -> OptionButton:
	var row := Controls.row(8)
	add_child(row)
	var l := Controls.label("Format", 12)
	l.custom_minimum_size = Vector2(72, 0)
	row.add_child(l)
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var keys: Array = _keys
	var tip := ("What the show is drawn ON, as opposed to what drives it." + (" Takes effect on the "
		+ "next reading, not the one already playing." if _reading else "") + "\n")
	for k: Variant in keys:
		opt.add_item(Registry.label(Format.REGISTRY, k))
		var why := Capabilities.impossible_any(Registry.field(Format.REGISTRY, k, "capabilities", []) as Array)
		opt.set_item_disabled(opt.item_count - 1, not why.is_empty())
		opt.set_item_tooltip(opt.item_count - 1, Registry.blurb(Format.REGISTRY, k) + ("" if why.is_empty() else "\n\n" + why))
		tip += "\n%s - %s" % [Registry.label(Format.REGISTRY, k), Registry.blurb(Format.REGISTRY, k)]
	opt.tooltip_text = tip
	# The Director is the truth for this one (a whole-app setting the export render reads), so the
	# picker drives the setter, which persists it through Settings.
	opt.select(maxi(0, keys.find(_shown())))
	opt.item_selected.connect(_pick)
	row.add_child(opt)
	return opt


## The format picked: set, and where its own rows are not the ones standing, the note opened again around them.
func _pick(i: int) -> void:
	if i < 0 or i >= _keys.size():
		return
	var k := String(_keys[i])
	_held = {}
	if _episodic:
		_fmt = k
		_kept = {}
		var said := "Format: %s - the next episode is made for it; each is shown in the one it was made for." \
			% Registry.label(Format.REGISTRY, k)
		if _built_other(k) and _reshape.is_valid():
			noted.emit(said + " The note opens again with its settings.")
			_reshape.call_deferred()
			return
		sync_format()
		noted.emit(said)
		return
	if not Format.takes_settings(k):
		_to_defaults()
	Director.set_format(k)
	var label := Registry.label(Format.REGISTRY, k)
	if _built_other(k) and _reshape.is_valid():
		noted.emit("Format: %s - the note opens again with its settings." % label)
		_reshape.call_deferred()
		return
	sync_format()
	noted.emit("Format: %s%s" % [label, " - takes effect on the next reading." if _reading else "."])


## The frame: landscape 16:9 or portrait 9:16, a property of the show kept beside the
## format. Only what the format can be shown in is offered (its row's `frames`, [method Format.frames]);
## a frame it cannot is grayed, saying so, and the show plays in landscape. A table show's frame is the
## note's, not an episode's: an episode is shown in whichever, and its pictures painted for it go stale
## in another ([method Pipeline.key_of]).
func _frame_option() -> OptionButton:
	var row := Controls.row(8)
	add_child(row)
	var l := Controls.label("Frame", 12)
	l.custom_minimum_size = Vector2(72, 0)
	row.add_child(l)
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.fit_to_longest_item = false      # the panel's width is fixed; the platforms are in the tooltip
	opt.clip_text = true
	for k: Variant in Format.FRAME_SIZES:
		opt.add_item(String(Format.FRAME_LABELS[k]))
	opt.item_selected.connect(func(i: int) -> void:
		Director.set_frame(String(Format.FRAME_SIZES.keys()[i])))
	row.add_child(opt)
	return opt


func _sync_frames() -> void:
	if _frame_pick == null:
		return
	var med := Director.resolved_format()
	var keys := Format.FRAME_SIZES.keys()
	var missing := PackedStringArray()
	for i in keys.size():
		var ok := Format.supports(med, String(keys[i]))
		_frame_pick.set_item_disabled(i, not ok)
		if not ok:
			missing.append(String(Format.FRAME_LABELS[keys[i]]).get_slice(" ", 0).to_lower())
	_frame_pick.select(maxi(0, keys.find(Director.resolved_frame())))
	var tip := "What the show is framed as - and exported at. Standard is an old screen's 4:3; portrait is for Shorts, Reels and TikTok."
	if not missing.is_empty():
		tip += "\n%s has no %s frame - it frames a spread or a desk such a view cannot hold." % [
			Registry.label(Format.REGISTRY, med), " or ".join(missing)]
	_frame_pick.tooltip_text = tip


## The shared rows tagged [param tag] ([constant ROWS] `uses`), a form on [param box] shown where the format uses the tag.
func _shared_form(tag: String, box: Control) -> void:
	var rows := {}
	for k: Variant in ROWS:
		if String(ROWS[k]["uses"]) == tag:
			rows[k] = ROWS[k]
	if rows.has("hand"):
		rows["hand"] = (rows["hand"] as Dictionary).merged({"options": _hand_keys(), "labels": _hand_labels()})
	var form := SchemaForm.bound(rows, _read, _write)
	box.add_child(form)
	_tag(tag, form)
	_forms[tag] = form


## A shared row's value, as the Director (or the film library) holds it.
func _read(k: String) -> Variant:
	match k:
		"scene_hold":
			return Director.pacing
		"flourishes":
			return Director.flourish
		"hand":
			return Director.hand
		"film_frequency":
			return Films.frequency()
	return null


## ...and set: the Director (or the film library) takes it and saves it.
func _write(k: String, v: Variant) -> void:
	match k:
		"scene_hold":
			Director.set_pacing(float(v))
		"flourishes":
			Director.set_flourish(float(v))
		"hand":
			Director.set_hand(String(v))
		"film_frequency":
			Films.set_frequency(float(v))


func _refresh_forms() -> void:
	for tag: Variant in _forms:
		(_forms[tag] as SchemaForm).refresh()


## The hands' names as the picker says them ("Random" for a hand drawn at random).
func _hand_labels() -> Dictionary:
	var out := {}
	for k: Variant in _hand_keys():
		out[k] = "Random" if k == "random" else String(k).capitalize()
	return out


func _hand_keys() -> Array:
	var keys: Array = WritingHands.ROWS.keys()
	keys.sort()
	return keys + ["random"]


# --- films: real footage in a comic panel -------------------------------------
# The film library sits under the format picker because it only means anything to the comic, and it is
# hidden when the format cannot use it: a control that does nothing teaches nothing, and the picker is
# the row directly above, so the controls appear where the eye already is.

## The film library block: the list, an import button and the frequency dial, in a group of its own so
## the block is shown or hidden as one (see a format's `uses`).
func _build_films() -> void:
	var box := Controls.column(8)
	add_child(box)
	_tag("films", box)
	var head := Label.new()
	head.text = "Films"
	head.add_theme_font_size_override("font_size", 12)
	head.tooltip_text = ("Real footage, cut into the comic among the drawn panels. Adding one "
		+ "is instant - nothing is converted up front. A clip is prepared in short windows, "
		+ "cut from the original only where the show is about to look, so a two-hour film "
		+ "costs the same as a two-minute one and a page that arrives before its window is "
		+ "ready simply goes without footage.\n\n"
		+ "KEEP THE ORIGINAL FILE where it is: windows are cut from it as they are needed, so "
		+ "moving or deleting it drops the clip from the list.\n\n"
		+ "A clip does NOT start from the beginning each time it appears. It plays from wherever "
		+ "it would be if it had been looping since the show started, so it reads as one film "
		+ "running behind the page that the comic occasionally cuts into.\n\n"
		+ "Only one panel at a time ever holds footage - two showing the same clip would show "
		+ "the same picture twice, because the position is decided by the clock alone.")
	box.add_child(head)

	_film_list = VBoxContainer.new()
	_film_list.add_theme_constant_override("separation", 2)
	box.add_child(_film_list)

	var row := Controls.row(8)
	box.add_child(row)
	var add := Button.new()
	add.text = "Import a clip…"
	add.focus_mode = Control.FOCUS_NONE
	add.tooltip_text = ("Pick a video file. It is added immediately - there is no transcode "
		+ "to wait for. The parts the show actually reaches are converted in the background, "
		+ "about a minute of film at a time, and the original is only ever read from.")
	add.pressed.connect(_open_film_dialog)
	row.add_child(add)
	_film_status = Label.new()
	_film_status.add_theme_font_size_override("font_size", 11)
	_film_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.75, 0.85))
	_film_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_film_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_film_status)
	var from := LineEdit.new()
	from.placeholder_text = "...or paste an address: https://..."
	from.tooltip_text = ("A video's page (YouTube and the many sites like it), a stream's address, or a video file's on the "
		+ "web. Fetched once and kept, then cut into the comic as an imported clip is.")
	from.text_submitted.connect(func(t: String) -> void:
		_film_from(t)
		from.clear()
		from.release_focus())
	box.add_child(from)
	Films.follow(_say_films)

	_shared_form("films", box)
	_refresh_films()


## Rebuild the list of imported clips (a handful of rows, so no diff).
func _refresh_films() -> void:
	if _film_list == null or not is_instance_valid(_film_list):
		return
	for c in _film_list.get_children():
		c.queue_free()
	var list := Films.clips()
	if list.is_empty():
		var none := Controls.label("  (none imported)", 11)
		none.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75, 0.6))
		_film_list.add_child(none)
		return
	for i in list.size():
		var c: Dictionary = list[i]
		var row := Controls.row(6)
		_film_list.add_child(row)
		var l := Label.new()
		var dur := float(c.get("duration", 0.0))
		l.text = "  %s  ·  %s" % [String(c.get("name", "clip")), Clock.text(dur)]
		l.add_theme_font_size_override("font_size", 11)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.tooltip_text = String(c.get("source", ""))
		row.add_child(l)
		var x := Button.new()
		x.text = "×"
		x.focus_mode = Control.FOCUS_NONE
		x.tooltip_text = "Forget this clip and delete the windows cut from it. The original "\
			+ "file is not touched."
		var at := i
		x.pressed.connect(func() -> void:
			Films.remove(at)
			_refresh_films())
		row.add_child(x)


func _open_film_dialog() -> void:
	if _film_dialog != null and is_instance_valid(_film_dialog):
		return
	_film_dialog = FileDialog.new()
	_film_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_film_dialog.access = FileDialog.ACCESS_FILESYSTEM
	# In-window, never native: the portal dialog shows nothing on a Linux box without
	# xdg-desktop-portal (Masking's own importer carries the same note).
	_film_dialog.use_native_dialog = false
	_film_dialog.title = "Import a clip for the comic"
	_film_dialog.filters = PackedStringArray(["*.mp4, *.mov, *.mkv, *.webm, *.avi, *.ogv ; Video"])
	var downloads := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not downloads.is_empty():
		_film_dialog.current_dir = downloads
	_film_dialog.size = Vector2i(820, 560)
	_film_dialog.file_selected.connect(_start_film_import)
	_film_dialog.file_selected.connect(func(_p: Variant) -> void: _close_film_dialog())
	_film_dialog.canceled.connect(_close_film_dialog)
	add_child(_film_dialog)
	_film_dialog.popup_centered()


func _close_film_dialog() -> void:
	if _film_dialog != null and is_instance_valid(_film_dialog):
		_film_dialog.queue_free()
	_film_dialog = null


## Adding a clip is instant: there is no transcode, a clip is prepared a window at a time when something
## wants to play it (see Films.WINDOW), so this reads a duration and writes a row.
func _start_film_import(source: String) -> void:
	var err := Films.add(source)
	if not err.is_empty():
		_film_status.text = "⚠  " + err
		return
	_film_status.text = "✓  Added %s" % source.get_file().get_basename()
	_refresh_films()


## A clip fetched from address [param t] and added once it is kept ([method MediaFeed.film_of]), the status line saying how it
## goes.
func _film_from(t: String) -> void:
	var address := t.strip_edges()
	var why := MediaFeed.fetch(address, true)
	if not why.is_empty():
		_film_status.text = "⚠  " + why
		return
	while is_inside_tree():
		var at := MediaFeed.look(address, true)
		if at["step"] == "kept":
			why = Films.add(MediaFeed.film_of(address), String(MediaFeed.about(address, true).get("title", "")))
			_film_status.text = "✓  Added" if why.is_empty() else "⚠  " + why
			_refresh_films()
			break
		if at["step"] == "failed":
			_film_status.text = "⚠  " + String(at["said"])
			break
		_film_status.text = String(at["said"])
		await get_tree().create_timer(0.5).timeout


## The status line following the cutting ([method Films.follow]: told as each window's cut starts and ends).
func _say_films() -> void:
	if _film_status == null or not is_instance_valid(_film_status):
		return
	var cutting := 0
	for c: Variant in Films.clips():
		if Films.busy(c):
			cutting += 1
	if cutting != _film_cutting:
		_film_cutting = cutting
		if cutting > 0:
			_film_status.text = "⏳  Preparing %d window%s…" % [cutting,
				"" if cutting == 1 else "s"]
		elif not Films.clips().is_empty():
			_film_status.text = "✓  Ready"
