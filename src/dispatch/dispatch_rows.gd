extends VBoxContainer
class_name DispatchRows

## DispatchRows - the Dispatch desk's rows on the Format card: the note played at a desk late at night, seen from the
## chair - a typing terminal, labeled phones that ring, a radar, a receiver, a printer, small screens, roots across the
## desk ([DispatchPart], next/dispatch.md). A format of [FormatCard], not a component.
##
## The note is the script, word for word. Its `desk:` block names the phones' labels in order; everything else is built
## by code. The pictures the script's image marks describe are the note's Pictures card's ([PicturesCard]; which marks
## they are is [method ScreensPart.pictures_in]'s to say); an unpainted picture leaves its screen as it was.
##
## [FormatCard] builds the rows from the `dispatch` row's `card` while this is the format. They hand the reading what is
## read ([DispatchWalk]) and how it goes out ([DispatchRows.Publish]: the document a render draws the desk from).
## `seed` is kept in the Format card's one block.
##
## The desk's number is the note's own file's unless the Format card's Seed row gives one ([method desk_seed], [DispatchPart]'s
## `seed` on the generic rows): it places the things that
## can wander, grows the roots and draws the radar's aircraft - never what the script does. Changed while the note plays, it
## is handed to the reading's live document and the desk is drawn again at once ([method _redress_live]).
##
## What is on the desk is on the Props card ([DispatchProps]): the parts any make can play (the mug, the cup of pencils) are
## chosen there, kept in the block's `things` (`{role: choice}`, [PropMakes]) and handed to the desk as the seed is; so are the
## desk itself (`desk`, [DispatchDesk]), the roots (`roots`, [DispatchRoots]), the phones' colors (`phones`, [constant
## DispatchSet.PHONE_FIELDS]), the terminal's and the radar's glass colors (`terminal_screen`, `radar_screen`, [constant
## DispatchSet.TERMINAL_FIELDS], [constant DispatchSet.RADAR_FIELDS]), the receiver's glows (`receiver_glow`, [constant
## DispatchSet.RECEIVER_FIELDS]) and the security monitor's static (`feed_screen`, [constant DispatchSet.FEED_FIELDS]), each
## `{seed, <its fields set>}` - none, their own.

## Its format's key in [member Format.REGISTRY].
const KEY := "dispatch"
## Its keys in the Format card's block: the desk's seed (0: the note's own), the makes chosen for its parts (`{role: choice}`,
## none for the desk's own), and the desk, the roots, the phones, the terminal's and the radar's glass, the receiver's glows and
## the security monitor's static as they are kept (none: their own).
const KNOBS := {"seed": 0, "things": {}, "desk": {}, "roots": {}, "phones": {}, "terminal_screen": {}, "radar_screen": {},
	"receiver_glow": {}, "feed_screen": {}}
## The parts kept as properties and a number, and what each can be told.
const PARTS := {"desk": DispatchDesk.FIELDS, "roots": DispatchRoots.FIELDS, "phones": DispatchSet.PHONE_FIELDS,
	"terminal_screen": DispatchSet.TERMINAL_FIELDS, "radar_screen": DispatchSet.RADAR_FIELDS,
		"receiver_glow": DispatchSet.RECEIVER_FIELDS,
	"feed_screen": DispatchSet.FEED_FIELDS}

signal noted(text: String)

var _knobs := KNOBS.duplicate(true)
var _panel: ReadingPanel = null
var _syncing := false
var _row_t := 0.0
var _seen := ""
var _typing := ""                # the words as last looked at, and how long they have rested
var _rested := 0.0
var _seed_box: SpinBox
var _parts_rows: PartRows = null  # the Format card's generic rows the desk's number is kept on, null for none
var _about: Label
var _wants := {}                 # what the script last read asks the desk to build only for it ([method wants])
var _works := {}                 # the spare things the script last read works ([method works])
var _phones := PackedStringArray()  # the phones' labels, as the script last read names them ([method phones])
var _films := {}                 # what each `play` mark plays -> what it is now ([method ScreenPlays.record_of])
var _films_t := 0.0


static func for_note(ctx: Dictionary) -> DispatchRows:
	var card := DispatchRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	# (the desk's number is the Format card's generic rows', [DispatchPart]'s `seed`: a playing desk dressed again as it moves)
	card._parts_rows = ctx.get("parts_rows") as PartRows
	if card._parts_rows != null:
		card._parts_rows.value_changed.connect(func(part: String, field: String, _was: Variant) -> void:
			if part == "dispatch" and field == "seed":
				card._redress_live())
	if card._panel != null:
		var walk := DispatchWalk.new(card.films)
		walk.sounds = SoundEffects.made_in
		card._panel.walk = walk
		card._panel.publish = Publish.new(card)
		# what is on the desk, on the Props card ([DispatchProps])
		card._panel.prop_sections.append(DispatchProps.new(card))
	card._build()
	return card


## The script is read again once its words have rested this long (seconds); a long note parses in tens of milliseconds.
const SETTLE := 1.0
## The note's dates, filled as the show fills them ([method _say_about]).
const Macros := preload("res://src/data/macros.gd")


func _process(delta: float) -> void:
	ScreenPlays.pump()
	_films_t -= delta
	if _films_t <= 0.0:
		_films_t = 1.0
		_read_films()
	_row_t -= delta
	if _row_t > 0.0:
		return
	_row_t = 0.25
	var body := _note()
	if body != _typing:
		_typing = body
		_rested = 0.0
		return
	_rested += 0.25
	if _read_task >= 0 and WorkerThreadPool.is_task_completed(_read_task):
		WorkerThreadPool.wait_for_task_completion(_read_task)
		_read_task = -1
		_took_read(_read_box[0])
	if body != _seen and _rested >= SETTLE and _read_task < 0:
		_seen = body
		_say_about(body)


# --- the block ---------------------------------------------------------------------------------------------------------

func capture() -> Dictionary:
	var out := _knobs.duplicate(true)
	if _parts_rows != null:
		out.erase("seed")
		out.erase("things")
		for part in PARTS:
			out.erase(part)
	# a part kept as its own says nothing in the block
	for part in PARTS:
		if out.has(part) and (out[part] as Dictionary).is_empty():
			out.erase(part)
	return out


func apply(cfg: Dictionary) -> void:
	_knobs = KNOBS.duplicate(true)
	if cfg.has("seed") and _parts_rows == null:
		_knobs["seed"] = int(cfg["seed"])
	if cfg.get("things") is Dictionary and _parts_rows == null:
		for role in (cfg["things"] as Dictionary):
			var c: Variant = (cfg["things"] as Dictionary)[role]
			if DispatchSet.MAKE_SALTS.has(String(role)) and PropMakes.valid_for(String(role), c) \
				and not (c as Dictionary).is_empty():
				_knobs["things"][String(role)] = (c as Dictionary).duplicate(true)
	for part in PARTS:
		_knobs[part] = Roll.clean_spec(PARTS[part], cfg.get(part)) if _parts_rows == null else {}
	_show_knobs()


# --- what it hands the reading -----------------------------------------------------------------------------------------

## How it goes out: the document a render draws the desk from carries what these rows made.
class Publish extends ReadingPublish:
	var card: DispatchRows

	func _init(c: DispatchRows) -> void:
		card = c

	func book(d: Dictionary, _body: String) -> Dictionary:
		d["dispatch"] = card.document()
		return d


## The rows' seed, or the note's own file's (a draft with no file: the first).
func desk_seed() -> int:
	var n := int(_parts_rows.value("dispatch", "seed")) if _parts_rows != null else int(_knobs["seed"])
	if n > 0:
		return n
	var doc := _panel.doc_source() if _panel != null else null
	var path := doc.doc_path() if doc != null else ""
	return 1 if path.is_empty() else 1 + absi(hash(path)) % 99999


## The document's `dispatch`: the desk's seed, each picture's file, each clip's frames ([method Illustrations.clip_of]), each film
## a `play` mark plays ([method films]), each sound made for a `sound:` mark ([method SoundEffects.made_in]) and the note's
## frontmatter (`head`, its `desk:` and `terminal:` blocks; the words a synced note is read with have none) - what
## [DispatchPart] reads.
func document() -> Dictionary:
	var pictures := {}
	var clips := {}
	for im in ScreensPart.pictures_in(_body()):
		var key := String((im as Dictionary)["key"])
		if (im as Dictionary).has("clip"):
			var clip := Illustrations.clip_of(key)
			if not clip.is_empty():
				clips[key] = clip
			continue
		var path := Illustrations.path_for(key)
		if not path.is_empty():
			pictures[key] = ProjectSettings.globalize_path(path)
	var out := {"seed": desk_seed(), "things": things().duplicate(true), "pictures": pictures, "clips": clips, "head": _head(),
		"films": films().duplicate(true), "sounds": SoundEffects.made_in(_body())}
	for p in PARTS:
		out[p] = part(p)
	return out


## What each thing the script plays is now: `what` -> [method ScreenPlays.record_of] (a note to play live, or a video file), read
## again once a second.
func films() -> Dictionary:
	if _films.is_empty() and _films_t <= 0.0:
		_read_films()
	return _films


## The films the script plays, read again: one that came in or changed is handed to the playing desk at once.
func _read_films() -> void:
	var was := FilmLengths.of(_films)
	var now := {}
	for what in DispatchScript.films_in(_body()):
		now[what] = ScreenPlays.record_of(what)
	var states := func(d: Dictionary) -> String: return JSON.stringify(d.keys().map(func(k: String) -> String: return k + str((d[k] as Dictionary)["ready"])))
	var changed: bool = FilmLengths.of(now) != was or states.call(now) != states.call(_films)
	_films = now
	if changed:
		_redress_live()


## The makes chosen for the desk's parts: `{role: choice}` ([PropMakes]), a part not in it the desk's own.
func things() -> Dictionary:
	if _parts_rows == null:
		return _knobs["things"]
	# (kept on the Format card's generic rows, [DispatchPart]'s `things`: only the roles the desk has, each a make its part can
	# be)
	var out := {}
	var kept: Variant = _parts_rows.value("dispatch", "things")
	for role in (kept as Dictionary if kept is Dictionary else {}):
		var c: Variant = (kept as Dictionary)[role]
		if DispatchSet.MAKE_SALTS.has(String(role)) and c is Dictionary and not (c as Dictionary).is_empty() \
				and PropMakes.valid_for(String(role), c):
			out[String(role)] = (c as Dictionary).duplicate(true)
	return out


## Role [param role] played by [param choice] from here ({} the desk's own): kept in the block and drawn at once while the note
## plays. "" done, else why not.
func choose(role: String, choice: Dictionary) -> String:
	if not DispatchSet.MAKE_SALTS.has(role):
		return "the desk has no such part to choose"
	if not PropMakes.valid_for(role, choice):
		return "that is not something the part can be played by"
	var made := things() if _parts_rows != null else (_knobs["things"] as Dictionary)
	if choice.is_empty():
		made.erase(role)
	else:
		made[role] = PropMakes.chosen(choice)
	if _parts_rows != null:
		_parts_rows.put("dispatch", "things", made)
	_touch()
	_redress_live()
	return ""


## Part [param name] (a key of [constant PARTS]) as kept: `{seed, <its fields set>}`, {} its own.
func part(name: String) -> Dictionary:
	if _parts_rows != null and PARTS.has(name):
		# (kept on the Format card's generic rows, [DispatchPart]'s row of that name, made safe as it is read)
		var kept: Variant = _parts_rows.value("dispatch", name)
		return Roll.clean_spec(PARTS[name], kept if kept is Dictionary else {})
	return (_knobs.get(name, {}) as Dictionary).duplicate(true)


## Part [param name] kept as [param spec] from here ({} its own), made safe: kept in the block and drawn at once while the note
## plays. "" done, else why not.
func set_part(name: String, spec: Dictionary) -> String:
	if not PARTS.has(name):
		return "the desk has no such part"
	if _parts_rows != null:
		_parts_rows.put("dispatch", name, Roll.clean_spec(PARTS[name], spec))
	else:
		_knobs[name] = Roll.clean_spec(PARTS[name], spec)
	_touch()
	_redress_live()
	return ""


## The note as written, its frontmatter on it ([method _note]).
func note() -> String:
	return _note()


## What the script asks the desk to build only for it, as last read: `clock`, `tablet` ([method DispatchScript.wants_of]).
func wants() -> Dictionary:
	return _wants


## The spare things the script works, which cannot be taken off ([method DispatchScript.works_of]).
func works() -> Dictionary:
	return _works


## The phones' labels, in order, as the script was last read ([method PhonesPart.phones_in]).
func phones() -> PackedStringArray:
	return _phones


func _body() -> String:
	var doc := _panel.doc_source() if _panel != null else null
	if _panel != null and _panel.source_box() != null:
		return _panel.source_box().text
	return doc.pull() if doc != null else ""


## The note's frontmatter as written ("" for none): where the desk's `desk:` and `terminal:` blocks are - a synced note's
## words, as the box and the voice have them, come without it.
func _head() -> String:
	var doc := _panel.doc_source() if _panel != null else null
	return doc.head() if doc != null else ""


## The note as written: its words, with its frontmatter on them where they come without it.
func _note() -> String:
	return DispatchScript.whole(_body(), _head())


# --- the rows ----------------------------------------------------------------------------------------------------------

func _build() -> void:
	add_theme_constant_override("separation", 8)
	if _parts_rows == null:
		_build_seed()
	_about = Label.new()
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.add_theme_font_size_override("font_size", 11)
	add_child(_about)
	_show_knobs()


## The desk's number on a row of its own, for rows built with no generic rows to keep it on (a test).
func _build_seed() -> void:
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	add_child(srow)
	var sl := Label.new()
	sl.text = "Seed"
	sl.custom_minimum_size.x = 64.0
	sl.add_theme_font_size_override("font_size", 12)
	srow.add_child(sl)
	_seed_box = SpinBox.new()
	_seed_box.min_value = 0
	_seed_box.max_value = 99999
	_seed_box.step = 1
	_seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_box.tooltip_text = ("Which desk, by number: how the roots grow, how the phones lie in their rows, the aircraft "
		+ "on the radar - never what the script does. 0 is the note's own desk, the same every time. Seen at once while the "
		+ "show plays, paused or not.")
	_seed_box.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			_knobs["seed"] = int(v)
			_touch()
			_redress_live())
	srow.add_child(_seed_box)
	var again := Button.new()
	again.text = "Roll"
	again.tooltip_text = "Another desk, drawn at random: the roots grown anew, the phones laid again."
	again.pressed.connect(func() -> void: _seed_box.value = randi_range(1, 99999))
	srow.add_child(again)


## What the script asks of the desk: its phones, its voices through them, and anything it gets wrong - read with its dates filled
## ([method Macros.dated]), as the show plays it, so a count's width is the count's and not its macro's. Read on a worker in the
## app ([method _read]), taken as it lands; in a render and a test, here.
func _say_about(body: String) -> void:
	if _about == null:
		return
	body = Macros.dated(body)
	var played := films().duplicate(true)
	# (the made sounds looked up here: their library's cache is the app thread's)
	var made := SoundEffects.made_in(body)
	DispatchScript.warm()
	if is_inside_tree() and not ShowFeed.render_waits():
		var box := [{}]
		_read_box = box
		_read_task = WorkerThreadPool.add_task(func() -> void: box[0] = DispatchRows._read(body, played, made), false, "the dispatch card's script")
		return
	_took_read(_read(body, played, made))


## What the card says of script [param body] (its films [param played], the sounds made for its marks [param made]): `{wants,
## works, phones, acts, warnings}`. A worker's.
static func _read(body: String, played: Dictionary, made: Dictionary) -> Dictionary:
	var p := DispatchScript.parse(body, played, made)
	return {"wants": DispatchScript.wants_of(p, body), "works": DispatchScript.works_of(p), "phones": p["phones"],
		"acts": (p["actions"] as Array).size(), "warnings": p["warnings"]}


## The script as last read ([method _read]): what it asks of the desk, its phones and what it gets wrong, said under the rows.
func _took_read(got: Dictionary) -> void:
	if got.is_empty() or _about == null:
		return
	_wants = got["wants"]
	_works = got["works"]
	var phones: PackedStringArray = got["phones"]
	_phones = phones
	var line := "%d phones (%s); %d things the desk does." % [phones.size(), ", ".join(phones), int(got["acts"])]
	var warn: PackedStringArray = got["warnings"]
	StatusLog.warn("dispatch desk", warn)
	if not warn.is_empty():
		line += "\n⚠  " + "\n⚠  ".join(warn.slice(0, 4))
		if warn.size() > 4:
			line += "\n⚠  ...and %d more (the log has them all)" % (warn.size() - 4)
	_about.text = line
	noted.emit(line)


## The card's read let go, never waited for, as the card goes ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_read_task)


var _read_task := -1
var _read_box: Array = [{}]


func _show_knobs() -> void:
	if _seed_box == null:
		return
	_syncing = true
	_seed_box.value = int(_knobs["seed"])
	_syncing = false


func _touch() -> void:
	if _panel != null:
		_panel.touch()


## The desk drawn again while the note plays: the seed and the parts' makes as they stand, in the reading's live document
## ([DispatchPart] draws the desk again when either changes).
func _redress_live() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	var live := {"seed": desk_seed(), "things": things(), "films": _films}
	for p in PARTS:
		live[p] = part(p)
	_panel.publish_live("dispatch", live, true)

