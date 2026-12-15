extends RefCounted
class_name PlayedKind

## PlayedKind - a kind of session told round a top, as a row of `data/played/` ([constant SCHEMA]) says: whose record it is
## ([Ledger]), how they sit ([SatRound]), the land in the middle where it is a model's ([LandKind]), and how what is thrown,
## stood, shown and filmed there is ([HandThrows], [StoodByHand], [ShownFlat], [OverFrame], [FilmedTop]). [PlayedTop] plays one.
##
## A session's events are gathered into what the top and the painter need ([method gather]), whose things are whose ([method
## theirs]) and what stands in each throw's way ([method in_the_way]). Its script names each event by its number ([MarkedScript]):
## read round a picture ([method page_story]), and by the picture each line is said over ([method paged], [method
## PlayedTold.heard_over]).
##
## Pure. Test: tests/world/game_tools_check.gd, tests/world/played_top_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is played."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is seen, in a sentence."},
	"ledger": {"type": "key", "required": true, "blurb": "Whose record it is (data/ledgers/)."},
	"round": {"type": "key", "required": true, "blurb": "How they sit (data/rounds/)."},
	"land": {"type": "key", "required": true, "blurb": "The land a model's board is (data/lands/)."},
	"film": {"type": "key", "required": true, "blurb": "How it is filmed (data/films/)."},
	"staging": {"type": "key", "required": true, "blurb": "How a page of cut-outs is staged (data/stagings/)."},
	"moves": {"type": "key", "required": true, "blurb": "The moves its script is marked with (data/moves/)."},
	"lists": {"type": "map", "default": {},
		"blurb": "What is kept of what happened beside the order it happened in, by an event's kind.",
		"of": {"type": "record", "fields": {
		"into": {"type": "choice", "options": ["maps", "figures", "reveals", "pages"], "required": true, "blurb": "The list."},
		"once": {"type": "toggle", "default": false, "blurb": "One of a name already there is that one again."},
		"fields": {"type": "map", "required": true, "blurb": "What is kept of one.", "of": {"type": "record", "fields": {
			"from": {"type": "key", "blurb": "The event's field, where it is called something else there."},
			"else": {"type": "data", "blurb": "What it is where the event says none; none, what the ledger has it."}}}}}}},
	"theirs": {"type": "record", "default": {},
		"blurb": "What each throws, where nobody said: no two people's alike, by a color from a wheel.", "fields": {
		"material": {"type": "text", "default": "plastic", "blurb": "What it is made of ([Substances])."},
		"hue": {"type": "fraction", "default": 0.0, "blurb": "The first person's hue..."},
		"step": {"type": "fraction", "default": 0.618, "blurb": "...and how far round the wheel the next one's is."},
		"rich": {"type": "fraction", "default": 0.6, "blurb": "How strong the color is."},
		"bright": {"type": "fraction", "default": 0.7, "blurb": "How bright."},
		"ink": {"type": "color", "default": "#ffffff", "blurb": "What is printed on it."},
		"size": {"type": "pair", "min": 0.01, "max": 100.0, "default": [1.0, 1.0],
			"blurb": "The least and most times its own size one may be."}}},
	"throws": HandThrows.SCHEMA, "pieces": StoodByHand.SCHEMA, "shown": ShownFlat.SCHEMA, "pages": OverFrame.SCHEMA}}

static var _of := {}

var row := {}
var sat: SatRound
var land: LandKind
## Its script, as its moves are marked.
var marks: MarkedScript


func _init(of_row: Dictionary) -> void:
	row = Schema.whole(of_row, SCHEMA)
	sat = SatRound.of(String(row["round"]))
	land = LandKind.of(String(row["land"]), sat.middle)
	marks = MarkedScript.of(String(row["moves"]))


## The kind [param key] names, one made and kept.
static func of(key: String) -> PlayedKind:
	var made: PlayedKind = _of.get(key)
	if made == null:
		made = PlayedKind.new(Data.read("played", key))
		_of[key] = made
	return made


## What the session came to, for the table and the painter: every event, who sits where with which dice, and each thing it asked
## to have painted, once by name (`maps`, `figures`, `reveals`, `pages`, each `{name, looks, ...}`). An event is told which one by
## `pic`, its place in its list, 1 up. [param board]: the model's board as a map ([method LandKind.map_of]), what the figures
## stand on before any map is laid (`board`). A sticker page (a `picture` with a `set`, next/tabletop.md) is laid out of what is
## painted once: its page says its set, its cast (each `{who, pose}` or `{thing}`), `angle`, `where`, `close` and `fx`; each set
## (`sets`) and each of its angles but its wide (`angles`: {set, angle}), each character (`cast`: {name, looks, height}, its looks
## its own the first time it was drawn, else its figure's), and each thing (`things`: {name, looks, height}) listed once by name,
## in the order they came up; `poses` stays empty, each character's poses being its bank's ([PoseMaker]), painted from the pages.
func gather(events: Array, people: PackedStringArray, prep: Dictionary, given_seats: Dictionary,
	board := {}) -> Dictionary:
	var out := {"events": [], "people": people, "seats": sat.seats(people, given_seats), "dice": theirs(people, prep),
		"maps": [], "figures": [], "reveals": [], "pages": [], "board": board}
	var book := {"sets": [], "angles": [], "cast": [], "poses": [], "things": []}
	var looks_of := {}
	for e: Dictionary in events:
		if String(e.get("kind", "")) == "place" and not looks_of.has(String(e.get("figure", "")).to_lower()):
			looks_of[String(e.get("figure", "")).to_lower()] = {"looks": String(e.get("looks", "")),
				"height": float(e.get("height", 0.0))}
	for e: Dictionary in events:
		var d := e.duplicate()
		var by: Dictionary = (row["lists"] as Dictionary).get(String(d.get("kind", "")), {})
		if not by.is_empty():
			var list: Array = out[by["into"]]
			var entry := CutoutStills.bound(d, book, looks_of) if d.has("set") else _entry(d, by["fields"])
			var at := list.find_custom(func(o: Dictionary) -> bool: return o["name"] == entry["name"]) if by.get("once", false) else -1
			if at < 0:
				list.append(entry)
			d["pic"] = at + 1 if at >= 0 else list.size()
		(out["events"] as Array).append(d)
	if not (book["sets"] as Array).is_empty():
		out.merge(book)
	return out


## Event [param d] as a list keeps one ([param fields]: what is kept of it, each from the event's own of that name or another, and
## what it is where the event says nothing of that kind - null for what the ledger has it).
func _entry(d: Dictionary, fields: Dictionary) -> Dictionary:
	var out := {}
	for k: String in fields:
		var f: Dictionary = fields[k]
		var plain: Variant = f["else"] if f.get("else") != null else Data.read("ledgers", String(row["ledger"]))[k]
		var said: Variant = d.get(f.get("from", k))
		out[k] = said if typeof(said) == typeof(plain) else DataPath.copy(plain)
	return out


## Whose are whose: as [param prep] wrote them, made safe, and otherwise the row's, everyone's a color of their own.
func theirs(people: PackedStringArray, prep: Dictionary) -> Dictionary:
	var out := {}
	var mine: Dictionary = row["theirs"]
	var all: Dictionary = prep.get("people", {}) if prep.get("people") is Dictionary else {}
	for k in people.size():
		var d := DataPath.record(DataPath.record(DataPath.named(all, people[k])).get("dice"))
		var color := Color.from_hsv(fposmod(float(mine["hue"]) + float(k) * float(mine["step"]), 1.0), float(mine["rich"]),
			float(mine["bright"]))
		var made_of := String(d.get("material", mine["material"])).to_lower()
		out[people[k]] = {
			"material": made_of if Substances.has(made_of) else String(mine["material"]),
			"color": _color(d.get("color"), "#" + color.to_html(false)), "ink": _color(d.get("ink"), String(mine["ink"])),
			"size": clampf(float(d.get("size", 1.0)), float(mine["size"][0]), float(mine["size"][1]))}
	return out


static func _color(said: Variant, otherwise: String) -> String:
	return String(said) if said is String and Color.html_is_valid(String(said)) else otherwise


## What stands on the map at each throw, as [Ledger] has it just before: `{id: [{at: Vector2, w, down}]}`, one a roll of [param
## kept] ([method gather]).
func in_the_way(kept: Dictionary) -> Dictionary:
	var out := {}
	var so := Ledger.of(String(row["ledger"]), {}, [], kept.get("board", {}) if kept.get("board") is Dictionary else {})
	for d: Dictionary in kept.get("events", []):
		if String(d.get("kind", "")) == "roll":
			out[int(d.get("id", 0))] = so.figures.values().map(func(f: Dictionary) -> Dictionary:
				var map: Dictionary = so.maps.back()
				return {"at": sat.square(map, f["at"]), "w": sat.figure_wide(map), "down": bool(f["down"])}) \
				if not so.maps.is_empty() else []
		so.apply(d)
	return out


# --- its script ---------------------------------------------------------------------------------------------

## How much of the story a page's painter is told, in words: what was said just before the page came up, and what is said over it
## ([method page_story]).
const STORY_BEFORE := 90
const STORY_OVER := 120


## [param script] a turn at a time ([method MarkedScript.turns]), each with the event of the page it is said over (`page`, 0
## before the first) and where the view went just before it (`view`, [member Moves.Move.view]).
func _turns(script: String) -> Array:
	var page := 0
	var out := marks.turns(script)
	for turn: Dictionary in out:
		turn["view"] = ""
		for m: Array in turn["marks"]:
			var view := marks.moves.move(String(m[0])).view
			if view == "page":
				page = int(m[1])
			if not view.is_empty():
				turn["view"] = view
		turn["page"] = page
	return out


## The story round a page, for its painter ([param script], the episode's; [param id], the page's event; [param people], whoever
## runs it first): `before`, the last [constant STORY_BEFORE] words said before the page came up, and `over`, what is said while
## it is up - up to the next page or the view's going back to the top, at most [constant STORY_OVER] words - each a line a
## speaker, by name. {} where the page's mark is not in the script.
func page_story(script: String, id: int, people: PackedStringArray) -> Dictionary:
	var turns := _turns(script)
	var up := -1
	var till := turns.size()
	for i in turns.size():
		var t: Dictionary = turns[i]
		if up < 0 and String(t["view"]) == "page" and int(t["page"]) == id:
			up = i
		elif up >= 0 and String(t["view"]) in ["page", "top"]:
			till = i
			break
	if up < 0:
		return {}
	return {"before": "\n".join(_last_words(_story_lines(turns.slice(0, up), people), STORY_BEFORE)),
		"over": "\n".join(_first_words(_story_lines(turns.slice(up, till), people), STORY_OVER))}


## Turns [param turns] as lines a speaker, `Name: words`, their marks gone, whoever runs it under their own name.
static func _story_lines(turns: Array, people: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for t: Dictionary in turns:
		var who := String(t["who"])
		if (who.is_empty() or who == Manuscript.NARRATOR) and not people.is_empty():
			who = people[0]
		var words := " ".join(_unmarked(String(t["text"])).split("\n", false)).strip_edges()
		if not words.is_empty():
			out.append("%s: %s" % [who, words])
	return out


static func _unmarked(text: String) -> String:
	return Manuscript._rx(Manuscript.COMMENT).sub(text, "", true).strip_edges()


## The lines of [param lines] from the last one back, until they hold [param most] words (the first of them whole).
static func _last_words(lines: PackedStringArray, most: int) -> PackedStringArray:
	var back := lines.duplicate()
	back.reverse()
	var out := _first_words(back, most)
	out.reverse()
	return out


## The lines of [param lines] from the first, until they hold [param most] words (the last of them whole).
static func _first_words(lines: PackedStringArray, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	var n := 0
	for l in lines:
		if n >= most:
			break
		out.append(l)
		n += l.split(" ", false).size()
	return out


## The index of each page of [param kept] by the event that put it up.
static func _page_of(kept: Dictionary) -> Dictionary:
	var out := {}
	for e: Dictionary in kept.get("events", []):
		if String(e.get("kind", "")) == "picture" and int(e.get("pic", 0)) >= 1:
			out[int(e.get("id", 0))] = int(e["pic"]) - 1
	return out


## Beats [param beats] (`{says, at}`: whose, and at which of their words), each copied with the index of the page of [param kept]
## its words are said over (`page`, where found).
func paged(beats: Variant, kept: Dictionary, script: String) -> Array:
	var pages := _page_of(kept)
	var said: Array = _turns(script).filter(func(t: Dictionary) -> bool: return pages.has(int(t["page"])))
	var out: Array = []
	for b: Variant in beats if beats is Array else []:
		var beat: Dictionary = (b as Dictionary).duplicate() if b is Dictionary else {}
		var at := _plain_words(String(beat.get("at", "")))
		var by := String(beat.get("says", "")).to_lower().strip_edges()
		for t: Dictionary in said:
			if not at.is_empty() and String(t["who"]).to_lower() == by \
					and (" %s " % _plain_words(_unmarked(String(t["text"])))).contains(" %s " % at):
				beat["page"] = int(pages[int(t["page"])])
				break
		out.append(beat)
	return out


# Text [param t]'s words, lower case, punctuation aside, one space between.
static func _plain_words(t: String) -> String:
	return " ".join(RegEx.create_from_string("[^a-z0-9']+").sub(t.to_lower(), " ", true).split(" ", false))


## What is said round picture [param k] (1 up) of those that [param events] call for, by [param people] in [param script] ([method
## page_story]), in a session of kind [param key].
static func story_round(key: String, script: String, events: Array, people: Array, k: int) -> Dictionary:
	var pictures := events.filter(func(e: Variant) -> bool: return String((e as Dictionary).get("kind", "")) == "picture")
	return of(key).page_story(script, int((pictures[k - 1] as Dictionary).get("id", -1)), PackedStringArray(people)) \
		if k <= pictures.size() else {}


# --- the session as it is kept ---------------------------------------------------------------------

## The session as it was played, by the laws of [param key]: its [param events], its [param people], whoever runs it first, what
## was prepared ([param prep]), the [param seats] the note gives them, the [param land] modeled for it, and whether its pictures
## are held to ink ([param inked]).
static func gathered(key: String, events: Array, people: Array, prep: Variant, seats: Variant, land: Variant,
	inked: bool) -> Dictionary:
	var of_it := PlayedKind.of(key)
	var modeled: Dictionary = of_it.land.sanitize(land) if land is Dictionary else {}
	var game := of_it.gather(events, PackedStringArray(people), DataPath.record(prep), DataPath.record(seats),
		of_it.land.map_of(modeled) if not modeled.is_empty() else {})
	if inked:
		game["ink"] = true
	return game


## ...with the pages a look restaged ([param staging], [method CutoutStills.restaged]) laid over it, and how its cast acts it
## ([param acting]), each beat on the page its words of [param script] are over ([method paged]).
static func session(key: String, game: Dictionary, staging: Variant, acting: Variant, script: Variant) -> Dictionary:
	var out := CutoutStills.restaged(game, DataPath.record(staging)).duplicate()
	if acting is Dictionary:
		out["acting"] = of(key).paged((acting as Dictionary).get("beats", []), out, String(script) if script is String else "")
	return out


## The land [param doc] says a session of kind [param key] is played on ([ModeledLand]), {} for none.
static func land_in(key: String, doc: Variant) -> Dictionary:
	return of(key).land.sanitize(doc) if doc is Dictionary else {}


## The land of kind [param kind] as [param raw] writes it, made buildable ([method LandKind.sanitize]).
static func land_safe(kind: String, raw: Dictionary) -> Dictionary:
	return of(kind).land.sanitize(raw)


## Land [param made] of kind [param kind] in words.
static func land_said(kind: String, made: Dictionary) -> String:
	return of(kind).land.told(made)


## What may be written of a land of kind [param kind].
static func land_takes(kind: String) -> String:
	return of(kind).land.takes()


## The land [param raw] writes, from straight above; {} where nothing can be drawn.
static func land_plan(kind: String, raw: Dictionary, seed: int) -> Dictionary:
	var img: Variant = await Workers.away(func() -> Image:
		return ModeledLand.new(of(kind).land, of(kind).land.sanitize(raw), seed).plan_image(), "a land planned")
	return {"image": img} if img != null else {}
