extends VBoxContainer
class_name DispatchRows

## DispatchRows - the Dispatch desk's rows on the Format card: the note played at a desk late at night, seen from the
## chair - a typing terminal, labeled phones that ring, a radar, a receiver, a printer, small screens, roots across the
## desk ([DispatchPart]). A format of [FormatCard], not a component.
##
## The note is the script, word for word. Its `desk:` block names the phones' labels in order; everything else is built
## by code. The pictures the script's image marks describe are the note's Pictures card's ([PicturesCard]; which marks
## they are is [method ScreensPart.pictures_in]'s to say); an unpainted picture leaves its screen as it was.
##
## [FormatCard] builds the rows from the `dispatch` row's `card` while this is the format. They hand the reading what is
## read ([DispatchWalk]) and how it goes out ([DispatchRows.Publish]: the document a render draws the desk from), and say what
## the script asks of the desk, read again as the reading hands its words ([method set_script_text]).
##
## WHAT THE NOTE SETS OF THE DESK IS [DispatchPart]'S ROWS on the Format card's generic rows ([PartRows]; rows built alone, a
## test's, keep their own): the desk's number (`seed`, 0 the note's own file's, [method desk_seed]) - it places the things that
## can wander, grows the roots and draws the radar's aircraft, never what the script does - and, set on the Props card
## ([DispatchProps]), the makes chosen for its parts (`things`, `{role: choice}`, [PropMakes]), the desk itself (`desk`,
## [DispatchDesk]), the roots (`roots`, [Growth]), the phones' colors (`phones`, data/forms/phones.json), the
## terminal's and the radar's glass colors (`terminal_screen`, `radar_screen`, data/forms/terminal_glass.json, data/forms/radar_glass.json), the receiver's glows (`receiver_glow`, data/forms/receiver.json) and the security
## monitor's static (`feed_screen`, data/forms/feed.json), each `{seed, <its fields set>}` - none, their own.
## Changed while the note plays, they are handed to the reading's live document and the desk is drawn again at once ([method
## _redress_live]).

## Its format's key in [member Format.REGISTRY].
const KEY := "dispatch"
## The parts kept as properties and a number, and the form each is told by (data/forms/; the roots' is their own file's, [method
## fields_of]).
const PARTS := {"desk": "desk", "phones": "phones", "terminal_screen": "terminal_glass", "radar_screen": "radar_glass",
	"receiver_glow": "receiver", "feed_screen": "feed"}

signal noted(text: String)


## What part [param part] can be told ([constant PARTS], the roots' [method DispatchSet.roots_row]).
static func fields_of(part: String) -> Dictionary:
	return DispatchSet.roots_row()["told"] if part == "roots" else Data.read("forms", String(PARTS[part]))


## Every part kept as properties and a number, with what it can be told.
static func parts() -> Dictionary:
	var out := {}
	for part: String in PARTS.keys() + ["roots"]:
		out[part] = fields_of(part)
	return out


var _panel: ReadingPanel = null
var _seen := ""                  # the note as it was last read ([method _read_again])
var _parts_rows: PartRows        # the generic rows the desk's number, its makes and its parts are kept on
var _about: Label
var _wants := {}                 # what the script last read asks the desk to build only for it ([method wants])
var _works := {}                 # the spare things the script last read works ([method works])
var _phones := PackedStringArray()  # the phones' labels, as the script last read names them ([method phones])
var _films := {}                 # what each `play` mark plays -> what it is now ([method ScreenPlays.record_of])
var _films_t := 0.0


static func for_note(ctx: Dictionary) -> DispatchRows:
	var card := DispatchRows.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	# (a playing desk dressed again as its number moves)
	card._parts_rows = PartRows.or_own(ctx.get("parts_rows") as PartRows, KEY, card)
	card._parts_rows.value_changed.connect(func(part: String, field: String, _was: Variant) -> void:
		if part == KEY and field == "seed":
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


## The note's dates, filled as the show fills them ([method _say_about]).
const Macros := preload("res://src/core/macros.gd")


func _process(delta: float) -> void:
	ScreenPlays.pump()
	_films_t -= delta
	if _films_t <= 0.0:
		_films_t = 1.0
		_read_films()
	if _read_task >= 0 and WorkerThreadPool.is_task_completed(_read_task):
		WorkerThreadPool.wait_for_task_completion(_read_task)
		_read_task = -1
		_took_read(_read_box[0])
		_read_again()


# --- the block ---------------------------------------------------------------------------------------------------------

## What it keeps in the Format card's block: nothing - the generic rows keep it (built alone, theirs).
func capture() -> Dictionary:
	return _parts_rows.capture() if _parts_rows.get_parent() == self else {}


## ...and back (built alone, taken by its own rows), the script read again.
func apply(cfg: Dictionary) -> void:
	if _parts_rows.get_parent() == self:
		_parts_rows.apply(cfg)
	_read_again.call_deferred()


## The note's words, whenever the reading reads them ([method FormatCard.set_script_text]): the script read again.
func set_script_text(_body: String) -> void:
	_read_again()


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
	var n := int(_parts_rows.value(KEY, "seed"))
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
	for im: Variant in ScreensPart.pictures_in(_body()):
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
	for p: Variant in parts():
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


## The makes chosen for the desk's parts: `{role: choice}` ([PropMakes]), a part not in it the desk's own - only the roles the
## desk has, each a make its part can be.
func things() -> Dictionary:
	var out := {}
	var kept: Variant = _parts_rows.value(KEY, "things")
	for role: Variant in (kept as Dictionary if kept is Dictionary else {}):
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
	var made := things()
	if choice.is_empty():
		made.erase(role)
	else:
		made[role] = PropMakes.chosen(choice)
	_parts_rows.put(KEY, "things", made)
	_redress_live()
	return ""


## Part [param name] (a key of [method parts]) as kept: `{seed, <its fields set>}`, {} its own.
func part(name: String) -> Dictionary:
	if not parts().has(name):
		return {}
	# ([DispatchPart]'s row of that name, made safe as it is read)
	var kept: Variant = _parts_rows.value(KEY, name)
	return Roll.clean_spec(parts()[name], kept if kept is Dictionary else {})


## Part [param name] kept as [param spec] from here ({} its own), made safe: kept in the block and drawn at once while the note
## plays. "" done, else why not.
func set_part(name: String, spec: Dictionary) -> String:
	if not parts().has(name):
		return "the desk has no such part"
	_parts_rows.put(KEY, name, Roll.clean_spec(parts()[name], spec))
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
	_about = Label.new()
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.add_theme_font_size_override("font_size", 11)
	add_child(_about)


## Read once the card is up, then as the reading hands its words.
func _enter_tree() -> void:
	_read_again.call_deferred()


## The note read again where it changed since it was last read and no read is under way (the one under way, landing, reads
## again); a card out of the tree reads nothing.
func _read_again() -> void:
	var note := _note() if is_inside_tree() else _seen
	if note == _seen or _read_task >= 0:
		return
	_seen = note
	_say_about(note)


## What the script asks of the desk: its phones, its voices through them, and anything it gets wrong - read with its dates filled
## ([method Macros.dated]), as the show plays it, so a count's width is the count's and not its macro's. Read on a worker in the
## app ([method _read]), taken as it lands; in a render, here.
func _say_about(body: String) -> void:
	if _about == null:
		return
	body = Macros.dated(body)
	var played := films().duplicate(true)
	# (the made sounds looked up here: their library's cache is the app thread's)
	var made := SoundEffects.made_in(body)
	DispatchScript.warm()
	if not ShowFeed.render_waits():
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


## The desk drawn again while the note plays: the seed and the parts' makes as they stand, in the reading's live document
## ([DispatchPart] draws the desk again when either changes).
func _redress_live() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	var live := {"seed": desk_seed(), "things": things(), "films": _films}
	for p: Variant in parts():
		live[p] = part(p)
	_panel.publish_live("dispatch", live, true)

