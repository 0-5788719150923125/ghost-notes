extends FormatPart
class_name WrittenActsPart

## WrittenActsPart - a show's work done by a pen on one page under the words read ([WrittenActs]): the document's show (`table`:
## its folder, seed and how many beats its acts are numbered by) and its script (`source`). Its acts and their ink are read from
## the show's folder and watched: blocked or laid out again on the disk, the page is worked out again.
##
## When each thing is done is the pen's ([PenPart]), the page turns under it ([PagePart]), and the top it lies on is dressed as the
## show's number draws it ([TopPart]).
##
## A format that sets its own table lands it from here too (`table`, [method own_table]): each thing in a role, the make chosen
## for it or the role's own.
##
## Test: tests/legacy/bespoke/episode_desk_check.gd.

const FIELDS := {
	"table": {"label": "Table", "type": "map",
		"fields": {"idea": {"type": "told"},
		"things": {"type": "list",
		"of": {"type": "record",
		"fields": {"name": {"type": "text"}, "role": {"type": "ref", "to": "roles"}, "group": {"type": "key"},
		"at": {"type": "pair"}, "turn": {"type": "degrees"}, "why": {"type": "told"}}}}}, "default": {},
		"blurb": "What the show's acts are blocked on, as a set dresser writes a table: its `idea` and its `things`, each a prop in a role (`{name, role, group, at: [x, z] cm, turn, why}`), the make each role's own or the one chosen."},
	"moves": {"label": "Moves", "type": "ref", "to": "moves", "default": "table", "blurb": "The marks its script is written with."},
	"pad": {"label": "Pad", "type": "ref", "to": "pads", "default": "legal", "blurb": "What the pen writes on."},
}

## The page beside it ([PagePart], found by its key, never its class): what is laid out on it, the moment it is at, its pen; and
## what it shares ([PageState]).
var pg: FormatPart
var page_st: PageState
## The pen part beside it ([PenPart], by its key): when the pen does each thing.
var pen_part: FormatPart
## What the show wrote nothing for: lines TeX has not laid out, strikes and points at nothing - said once a load.
var notes := PackedStringArray()
var _acts: WrittenActs
## The show's number: how its hand wavers. The top's own is its part's ([TopPart]).
var _hand := 1
var _laid := ""                        # the document last laid out ("" for none yet)
## Who says each spoken word ([method WrittenActs.word_ends]), empty where they could not be counted as the reading's.
var _voices := PackedStringArray()
var _files_dir := ""
var _files_changed := 0                # how many times the show's acts or ink changed on the disk while it plays


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	pg = format.part_by("page")
	pen_part = format.part_by("pen")
	page_st = PageState.of(format)


static func _acts_of(told: Dictionary) -> WrittenActs:
	return WrittenActs.new(MarkedScript.of(String(told.get("moves", "table"))), Pad.page(String(told.get("pad", "legal"))))


## The table a show in format [param key] is blocked on, as its definition writes it (the part's `table`): each thing
## the make [param choices] chose for its role (role -> a [PropMakes] choice; none, the role's own), put on the table as a set
## dresser's things are ([method ThingLibrary.put_on]) - what the producer lands for it ([member Format.REGISTRY] `own_set`).
static func own_table(key: String, choices := {}) -> Dictionary:
	var told: Dictionary = Format.part_settings(key, "written_acts").get("table", {})
	var out := {"idea": String(told.get("idea", "")), "materials": {}, "things": []}
	for s: Variant in told.get("things", []):
		var row: Dictionary = s
		var role := String(row["role"])
		var make := PropMakes.spec(role, choices.get(role, {}) if choices.get(role) is Dictionary else {}, 0)
		if make.is_empty():
			continue
		var at: Array = row.get("at", [0.0, 0.0])
		out = ThingLibrary.put_on(out, {"name": row["name"], "thing": make["thing"], "materials": make["materials"]},
			Vector2(float(at[0]), float(at[1])))
		(out["things"][-1] as Dictionary).merge({"group": row.get("group", ""), "turn": float(row.get("turn", 0.0)),
			"why": row.get("why", "")}, true)
	return out


## A reading bound again is laid out again.
func bind_captions(_subs: Variant) -> bool:
	_laid = ""
	return false


func release() -> void:
	_laid = ""


func took_document(doc: Dictionary, _changed: PackedStringArray) -> void:
	_lay(doc)


func before_advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if _laid.is_empty() and not format.document.is_empty():
		_lay(format.document)


## The show document [param d] holds laid out, where it is not the one laid.
func _lay(d: Dictionary) -> void:
	var pay: Dictionary = d.get("table", {}) if d.get("table") is Dictionary else {}
	var src := String(d.get("source", ""))
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	var dir := String(pay.get("dir", ""))
	# ...and the files the acts and their ink are read from, as they stand: blocked or laid out again, the page is too
	var key := "%s|%d|%d|%d|%s" % [dir, int(pay.get("seed", 0)), src.hash(), _files_changed, " ".join(start)]
	_watch_files(dir)
	if key == _laid:
		return
	_laid = key
	load_show(pay, src, start, int(d.get("start_index", -1)))


## Load a show: [param pay] (`{dir, seed, beats}`), its script [param src]; for a reading started mid-way its first words [param
## start] (normalized), [param near] the index they are about. Public for a test, which hands it one by hand.
func load_show(pay: Dictionary, src: String, start := PackedStringArray(), near := -1) -> void:
	_hand = int(pay.get("seed", 1))
	format.asked("dress_top", [{"table": pay.merged({"seed": _hand})}])
	if _acts == null:
		_acts = WrittenActs.new(MarkedScript.of(String(setting("moves"))), Pad.page(String(setting("pad"))))
	var got := _acts.read(String(pay.get("dir", "")), src, int(pay.get("beats", 0)), _hand)
	var parsed: Dictionary = got[0]
	var lesson: WrittenActs.Lesson = got[1]
	_voices = parsed["voices"]
	page_st.records = lesson.records
	page_st.strokes = lesson.strokes
	notes = lesson.notes
	for n in notes:
		push_warning("ghost: acts on a page - %s" % n)
	page_st.actions = _acts.laid(lesson)
	var spoken: PackedStringArray = parsed["spoken"]
	pg.call(&"read_out", spoken, start, near, func() -> PackedFloat32Array: return _steady(spoken.size()))


## [param text], a show's script, as the voice reads it in format [param key] ([method Format.answer] hands it first), with the
## rests its pen needs ([method WrittenActs.rested]). [param pay] is the show's `{dir, seed, beats}`.
static func voiced(key: String, text: String, pay: Dictionary) -> String:
	return _acts_of(Format.part_settings(key, "written_acts")).rested(text, String(pay.get("dir", "")), int(pay.get("beats", 0)),
		int(pay.get("seed", 1)), String(Format.part_settings(key, "pen").get("travel", "page")) == "hand")


## Each of [param n] words' start in a steady voice, from the top: what the page guesses a reading started mid-way by.
static func _steady(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in n:
		out.append(Openings.SETTLE + float(i) * Manuscript.SAID_WORD)
	return out


## The show's acts and ink watched ([FileWatch]).
func _watch_files(dir: String) -> void:
	if dir == _files_dir:
		return
	FileWatch.unwatch("", self)
	_files_dir = dir
	if dir.is_empty():
		return
	for f: Variant in ["acts.json", "ink.json"]:
		FileWatch.watch(dir.path_join(f), self, _file_moved)


func _file_moved(_path: String) -> void:
	_files_changed += 1
	_laid = ""
