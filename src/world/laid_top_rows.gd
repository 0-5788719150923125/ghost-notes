extends VBoxContainer
class_name LaidTopRows

## LaidTopRows - the rows on the Format card of a format whose show is walked from its script ([ScriptPart]) at a crowded top laid
## from a recipe ([LaidTop], its part `laid_top` names which): a line saying what the script asks of it, and behind that all the
## top is told. The note is the script, word for word; everything else is built by code. The pictures its image marks describe are
## the note's Pictures card's ([PicturesCard]; which marks they are is [method ScreensPart.pictures_in]'s to say); an unpainted
## picture leaves its screen as it was.
##
## [FormatCard] builds it from the part's `card` ([constant FormatPart.PARTS]). It hands the reading what is read ([ActsWalk]) and
## how it goes out ([LaidTopRows.Publish]: the document a render draws the top from, under the script part's `doc`), and reads the
## script again as the reading hands its words ([method set_script_text]).
##
## WHAT THE NOTE SETS OF THE TOP IS ROWS OF ONE OF ITS FORMAT'S PARTS, the one with a `things` row a note may set, on the Format
## card's generic rows ([PartRows]; rows built alone, a test's, keep their own): its number (`seed`, 0 the note's own file's,
## [method top_seed]) - never what the script does - and, set on the Props card ([LaidTopProps]), the makes chosen for its things
## (`things`, `{role: choice}`, [PropMakes]) and each thing the recipe `keeps` ([method LaidTop.kept_of]), `{seed, <its fields
## set>}` - none, its own. Changed while the note plays, they are handed to the reading's live document and the top is laid again
## at once ([method _redress_live]).
##
## Test: tests/world/laid_top_rows_check.gd (a watchmaker's bench), tests/legacy/bespoke/dispatch_props_check.gd.

signal noted(text: String)


## Its format's key ([member Format.REGISTRY]) and the recipe its top is laid from.
var key := ""
var recipe := ""

var _panel: ReadingPanel = null
var _part := ""                  # the part of the format whose rows a note sets its top by
var _doc := ""                   # the document's entry the script is given what it needs by
var _seen := ""                  # the note as it was last read ([method _read_again])
var _parts_rows: PartRows        # the generic rows the top's number, its makes and what it keeps are kept on
var _about: Label
var _wants := {}                 # what the script last read asks to be built only for it ([method wants])
var _works := {}                 # the spare things the script last read works ([method works])
var _labels := PackedStringArray()  # what its copies are labeled, as the script last read names them ([method labels])
var _films := {}                 # what each `play` mark plays -> what it is now ([method ScreenPlays.record_of])
var _films_t := 0.0


static func for_note(ctx: Dictionary) -> LaidTopRows:
	var card := LaidTopRows.new()
	card.key = String(ctx["format"])
	card.recipe = String(Format.part_settings(card.key, "laid_top")["recipe"])
	card._part = part_of(card.key)
	card._doc = String(Format.part_settings(card.key, "script")["doc"])
	card._panel = ctx.get("workspace") as ReadingPanel
	# (a playing top laid again as its number moves)
	card._parts_rows = PartRows.or_own(ctx.get("parts_rows") as PartRows, card.key, card)
	card._parts_rows.value_changed.connect(func(part: String, field: String, _was: Variant) -> void:
		if part == card._part and field == "seed":
			card._redress_live())
	if card._panel != null:
		var walk := ActsWalk.new(card.key, card.films)
		walk.sounds = SoundEffects.made_in
		card._panel.walk = walk
		card._panel.publish = Publish.new(card)
		# what stands on it, on the Props card
		card._panel.prop_sections.append(LaidTopProps.new(card))
	card._build()
	return card


## The part of format [param of] whose rows a note sets its top by: the one with a `things` row it may set, "" for none.
static func part_of(of: String) -> String:
	for r: Dictionary in Format.note_rows(of):
		if String(r["field"]) == "things":
			return String(r["part"])
	return ""


## Everything the top keeps as properties and a number, with what each can be told ([method LaidTop.kept_of]).
func parts() -> Dictionary:
	return LaidTop.kept_of(recipe)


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

## How it goes out: the document a render draws the top from carries what these rows made.
class Publish extends ReadingPublish:
	var card: LaidTopRows

	func _init(c: LaidTopRows) -> void:
		card = c

	func book(d: Dictionary, _body: String) -> Dictionary:
		d[card._doc] = card.document()
		return d


## The rows' number, or the note's own file's (a draft with no file: the first).
func top_seed() -> int:
	var n := int(_parts_rows.value(_part, "seed"))
	if n > 0:
		return n
	var doc := _panel.doc_source() if _panel != null else null
	var path := doc.doc_path() if doc != null else ""
	return 1 if path.is_empty() else 1 + absi(hash(path)) % 99999


## The document's entry for it: the top's seed, each picture's file, each clip's frames ([method Illustrations.clip_of]), each
## film a `play` mark plays ([method films]), each sound made for a `sound:` mark ([method SoundEffects.made_in]) and the note's
## frontmatter (`head`: the blocks its parts read; the words a synced note is read with have none) - what [ScriptPart] and
## [LaidTopPart] read.
func document() -> Dictionary:
	var pictures := {}
	var clips := {}
	for im: Variant in ScreensPart.pictures_in(_body()):
		var named := String((im as Dictionary)["key"])
		if (im as Dictionary).has("clip"):
			var clip := Illustrations.clip_of(named)
			if not clip.is_empty():
				clips[named] = clip
			continue
		var path := Illustrations.path_for(named)
		if not path.is_empty():
			pictures[named] = ProjectSettings.globalize_path(path)
	var out := {"seed": top_seed(), "things": things().duplicate(true), "pictures": pictures, "clips": clips, "head": _head(),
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


## The films the script plays, read again: one that came in or changed is handed to the playing show at once.
func _read_films() -> void:
	var was := FilmLengths.of(_films)
	var now := {}
	for what in FilmsPart.films_in(_body(), key):
		now[what] = ScreenPlays.record_of(what)
	var states := func(d: Dictionary) -> String: return JSON.stringify(d.keys().map(func(k: String) -> String: return k + str((d[k] as Dictionary)["ready"])))
	var changed: bool = FilmLengths.of(now) != was or states.call(now) != states.call(_films)
	_films = now
	if changed:
		_redress_live()


## The makes chosen for its things: `{role: choice}` ([PropMakes]), a role not in it its own - only the roles it has, each a make
## the role can be.
func things() -> Dictionary:
	var out := {}
	var kept: Variant = _parts_rows.value(_part, "things")
	for role: Variant in (kept as Dictionary if kept is Dictionary else {}):
		var c: Variant = (kept as Dictionary)[role]
		if LaidTop.roles_of(recipe).has(String(role)) and c is Dictionary and not (c as Dictionary).is_empty() \
				and PropMakes.valid_for(String(role), c):
			out[String(role)] = (c as Dictionary).duplicate(true)
	return out


## Role [param role] played by [param choice] from here ({} its own): kept in the block and drawn at once while the note
## plays. "" done, else why not.
func choose(role: String, choice: Dictionary) -> String:
	if not LaidTop.roles_of(recipe).has(role):
		return "there is no such thing here to choose"
	if not PropMakes.valid_for(role, choice):
		return "that is not something the part can be played by"
	var made := things()
	if choice.is_empty():
		made.erase(role)
	else:
		made[role] = PropMakes.chosen(choice)
	_parts_rows.put(_part, "things", made)
	_redress_live()
	return ""


## What it keeps as [param name] (a key of [method parts]): `{seed, <its fields set>}`, {} its own.
func part(name: String) -> Dictionary:
	if not parts().has(name):
		return {}
	# (the row of that name, made safe as it is read)
	var kept: Variant = _parts_rows.value(_part, name)
	return Roll.clean_spec(parts()[name], kept if kept is Dictionary else {})


## [param name] kept as [param spec] from here ({} its own), made safe: kept in the block and drawn at once while the note
## plays. "" done, else why not.
func set_part(name: String, spec: Dictionary) -> String:
	if not parts().has(name):
		return "there is no such thing here"
	_parts_rows.put(_part, name, Roll.clean_spec(parts()[name], spec))
	_redress_live()
	return ""


## What the script asks to be built only for it, as last read ([method ScriptWalk.wants_of]).
func wants() -> Dictionary:
	return _wants


## The spare things the script works, which cannot be taken off ([method ScriptWalk.works_of]).
func works() -> Dictionary:
	return _works


## What its copies are labeled, in order, as the script was last read ([method HandsetPart.phones_in]).
func labels() -> PackedStringArray:
	return _labels


func _body() -> String:
	var doc := _panel.doc_source() if _panel != null else null
	if _panel != null and _panel.source_box() != null:
		return _panel.source_box().text
	return doc.pull() if doc != null else ""


## The note's frontmatter as written ("" for none): where its parts' own blocks are - a synced note's words, as the box and the
## voice have them, come without it.
func _head() -> String:
	var doc := _panel.doc_source() if _panel != null else null
	return doc.head() if doc != null else ""


## The note as written: its words, with its frontmatter on them where they come without it.
func _note() -> String:
	return FrontMatter.with_head(_body(), _head())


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


## What the script asks of the top: its labels, what is done there, and anything it gets wrong - read with its dates filled
## ([method Macros.dated]), as the show plays it, so a count's width is the count's and not its macro's. Read on a worker in the
## app ([method _read]), taken as it lands; in a render, here.
func _say_about(body: String) -> void:
	if _about == null:
		return
	body = Macros.dated(body)
	var played := films().duplicate(true)
	# (the made sounds looked up here: their library's cache is the app thread's)
	var made := SoundEffects.made_in(body)
	ScriptWalk.warm(key)
	if not ShowFeed.render_waits():
		var box := [{}]
		var of := key
		_read_box = box
		_read_task = WorkerThreadPool.add_task(func() -> void: box[0] = LaidTopRows._read(of, body, played, made), false, "the Format card's script")
		return
	_took_read(_read(key, body, played, made))


## What the card says of script [param body] in format [param of] (its films [param played], the sounds made for its marks [param
## made]): `{wants, works, labels, acts, warnings}`. A worker's.
static func _read(of: String, body: String, played: Dictionary, made: Dictionary) -> Dictionary:
	var p := ScriptWalk.read(body, played, made, of)
	return {"wants": p["wants"], "works": ScriptWalk.works_of(of, p), "labels": p["phones"],
		"acts": (p["actions"] as Array).size(), "warnings": p["warnings"]}


## The script as last read ([method _read]): what it asks, its labels and what it gets wrong, said under the rows as the recipe
## says it (`said.counted`).
func _took_read(got: Dictionary) -> void:
	if got.is_empty() or _about == null:
		return
	_wants = got["wants"]
	_works = got["works"]
	_labels = got["labels"]
	var line := String(LaidTop.said_of(recipe)["counted"]).format({"count": _labels.size(), "labels": ", ".join(_labels),
		"acts": int(got["acts"])})
	var warn: PackedStringArray = got["warnings"]
	StatusLog.warn(key + " script", warn)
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


## The top laid again while the note plays: its number, its makes and what it keeps as they stand, in the reading's live document
## ([LaidTopPart] lays it again when one changes).
func _redress_live() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	var live := {"seed": top_seed(), "things": things(), "films": _films}
	for p: Variant in parts():
		live[p] = part(p)
	_panel.publish_live(_doc, live, true)

