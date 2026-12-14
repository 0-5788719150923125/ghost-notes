extends RefCounted
class_name PlayedKind

## PlayedKind - a kind of session told round a top, as a row of `data/played/` ([constant SCHEMA]) says: whose record it is
## ([Ledger]), how they sit ([SatRound]), the land in the middle where it is a model's ([LandKind]), and how what is thrown,
## stood, shown and filmed there is ([HandThrows], [StoodPieces], [ShownFlat], [LensPages], [FilmedTop]). [PlayedTop] plays one.
##
## A session's events are gathered into what the top and the painter need ([method gather]), whose things are whose ([method
## theirs]) and what stands in each throw's way ([method in_the_way]). Its script names each event by its number: read so a person
## can ([method readable]), round a picture ([method page_story]), and by the picture each line is said over ([method paged]).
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
	"throws": HandThrows.SCHEMA, "pieces": StoodPieces.SCHEMA, "shown": ShownFlat.SCHEMA, "pages": LensPages.SCHEMA}}

static var _of := {}

var row := {}
var sat: SatRound
var land: LandKind


func _init(of_row: Dictionary) -> void:
	row = Schema.whole(of_row, SCHEMA)
	sat = SatRound.of(String(row["round"]))
	land = LandKind.of(String(row["land"]), sat.middle)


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
	var pages: Array = []
	var maps: Array = []
	var figures: Array = []
	var figure_pic := {}
	var reveals: Array = []
	var told: Array = []
	var book := {"sets": [], "angles": [], "cast": [], "poses": [], "things": []}
	var looks_of := {}
	for e: Variant in events:
		if String((e as Dictionary).get("kind", "")) == "place":
			var nm := String((e as Dictionary).get("figure", "")).to_lower()
			if not looks_of.has(nm):
				looks_of[nm] = {"looks": String((e as Dictionary).get("looks", "")),
					"height": float((e as Dictionary).get("height", 0.0))}
	for e: Variant in events:
		var d: Dictionary = (e as Dictionary).duplicate()
		match String(d.get("kind", "")):
			"map":
				maps.append({"name": String(d.get("name", "")), "looks": String(d.get("looks", "")),
					"size": d.get("size", [20, 14]), "grid": bool(d.get("grid", true)),
					"unit": String(d.get("unit", Data.read("ledgers", String(row["ledger"]))["unit"]))})
				d["pic"] = maps.size()
			"place":
				var name := String(d.get("figure", ""))
				if not figure_pic.has(name):
					figures.append({"name": name, "looks": String(d.get("looks", "")), "owner": String(d.get("owner", ""))})
					figure_pic[name] = figures.size()
				d["pic"] = int(figure_pic[name])
			"reveal":
				reveals.append({"name": String(d.get("name", "")), "looks": String(d.get("looks", ""))})
				d["pic"] = reveals.size()
			"picture":
				if d.has("set"):
					pages.append(_stuck(d, book, looks_of))
				else:
					pages.append({"name": String(d.get("name", "")), "looks": String(d.get("looks", "")),
						"shows": d.get("shows", []) if d.get("shows") is Array else []})
				d["pic"] = pages.size()
		told.append(d)
	var out := {"events": told, "people": people, "seats": sat.seats(people, given_seats), "dice": theirs(people, prep),
		"maps": maps, "figures": figures, "reveals": reveals,
		"pages": pages, "board": board}
	if not (book["sets"] as Array).is_empty():
		out.merge(book)
	return out


## A sticker page's own entry, from its event [param d]; each set, character, pose and thing it names listed in [param book] the
## first time.
static func _stuck(d: Dictionary, book: Dictionary, looks_of: Dictionary) -> Dictionary:
	var where := String(d.get("set", ""))
	if _index(book["sets"], where) < 0:
		(book["sets"] as Array).append({"name": where, "looks": String(d.get("set_looks", "")),
			"air": Registry.key_in(CutoutWords.AIRS, d.get("set_air"), CutoutWords.AIR)})
	var cast: Array = []
	for c: Variant in d.get("cast", []) if d.get("cast") is Array else []:
		var m: Dictionary = (c as Dictionary).duplicate()
		var thing := m.has("thing")
		var nm := String(m.get("thing" if thing else "who", ""))
		var list: Array = book["things" if thing else "cast"]
		if _index(list, nm) < 0:
			var fig: Dictionary = looks_of.get(nm.to_lower(), {}) if not thing else {}
			var looks := String(m.get("looks", ""))
			if looks.is_empty():
				looks = String(fig.get("looks", ""))
			var tall := float(m.get("height", 0.0))
			if tall <= 0.0:
				tall = float(fig.get("height", 0.0))
			if tall <= 0.0:
				tall = CutoutPages.usual_tall(thing)
			list.append({"name": nm, "looks": looks, "height": tall})
		m.erase("looks")
		m.erase("height")
		cast.append(m)
	# ...each angle of a set but its wide, which its own painting is, listed once
	var angle := String(d.get("angle", "wide"))
	if angle != "wide" and not (book["angles"] as Array).any(func(a: Dictionary) -> bool: return String(a["set"]).to_lower() == where.to_lower() and String(a["angle"]) == angle):
		(book["angles"] as Array).append({"set": where, "angle": angle})
	var out := {"name": String(d.get("name", "")), "set": where, "cast": cast, "fx": d.get("fx", []) if d.get("fx") is Array
		else []}
	for k: Variant in ["where", "close", "shot", "angle"]:
		if d.has(k):
			out[k] = d[k]
	return out


## Where [param name] is in [param list] (each `{name}`), any case; -1 for nowhere.
static func _index(list: Array, name: String) -> int:
	for i in list.size():
		if String((list[i] as Dictionary).get("name", "")).to_lower() == name.to_lower():
			return i
	return -1


## Whose are whose: as [param prep] wrote them, made safe, and otherwise the row's, everyone's a color of their own.
func theirs(people: PackedStringArray, prep: Dictionary) -> Dictionary:
	var out := {}
	var mine: Dictionary = row["theirs"]
	var all: Dictionary = prep.get("people", {}) if prep.get("people") is Dictionary else {}
	for k in people.size():
		var d := {}
		for name: Variant in all:
			if String(name).to_lower() == people[k].to_lower():
				var said: Variant = (all[name] as Dictionary).get("dice") if all[name] is Dictionary else null
				d = said if said is Dictionary else {}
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


## What stands on the map at each throw: the figures, by their squares, as the events have them just before it. `[{id, figures:
## [{at: Vector2, w, down}]}]`, one a roll.
func in_the_way(game: Dictionary) -> Dictionary:
	var out := {}
	var map: Dictionary = game.get("board", {}) if game.get("board") is Dictionary else {}
	var maps: Array = game.get("maps", [])
	var standing := {}
	for d: Dictionary in game.get("events", []):
		match String(d.get("kind", "")):
			"map":
				var pic := int(d.get("pic", 0)) - 1
				map = maps[pic] if pic >= 0 and pic < maps.size() else {}
				standing.clear()
			"place":
				standing[String(d.get("figure", ""))] = {"at": d.get("at", [0, 0]), "down": false}
			"move":
				if standing.has(String(d.get("figure", ""))):
					(standing[String(d.get("figure", ""))] as Dictionary)["at"] = d.get("to", [0, 0])
			"fall", "rise":
				if standing.has(String(d.get("figure", ""))):
					(standing[String(d.get("figure", ""))] as Dictionary)["down"] = String(d.get("kind", "")) == "fall"
			"remove":
				standing.erase(String(d.get("figure", "")))
			"roll":
				var now: Array = []
				if not map.is_empty():
					for name: Variant in standing:
						var f: Dictionary = standing[name]
						now.append({"at": sat.square(map, f["at"]), "w": sat.figure_wide(map), "down": bool(f["down"])})
				out[int(d.get("id", 0))] = now
	return out


# --- its script ---------------------------------------------------------------------------------------------

## How much of the story a page's painter is told, in words: what was said just before the page came up, and what is said over it
## ([method page_story]).
const STORY_BEFORE := 90
const STORY_OVER := 120
## A table mark with what it is after a bar: `<!-- table: KIND ID | what it is -->`.
const MARK_RX := "<!--\\s*table:\\s*([a-z_]+)(?:\\s+([a-z0-9-]+))?\\s*(?:\\|([^>]*?))?\\s*-->"


## What the mark on [param line] of a session's script says, for the person reading it; "" for a line with none.
static func mark_line(line: String) -> String:
	var m := RegEx.create_from_string(MARK_RX).search(line)
	if m == null:
		return ""
	var said := m.get_string(3).strip_edges()
	return "%s %s: %s  - %s" % [m.get_string(1).capitalize(), m.get_string(2), said if not said.is_empty() else "(nothing more)",
		"its words may be changed" if m.get_string(1) == "picture" else "stands as it happened"]


## A game's script with every table mark saying what it is: a picture its name and what
## it shows, a throw who threw what and what came of it, a figure where it goes. What follows the bar is read back only from a
## picture's mark; every other mark's is for reading. [param events], what happened in it.
static func readable(text: String, events: Array) -> String:
	var by_id := {}
	for e: Variant in events:
		by_id[int((e as Dictionary).get("id", 0))] = e
	var rx := RegEx.create_from_string(MARK_RX)
	var out := ""
	var at := 0
	for m in rx.search_all(text):
		out += text.substr(at, m.get_start() - at)
		var kind := m.get_string(1)
		var id := m.get_string(2)
		var said := mark_said(kind, by_id.get(int(id), {}) if id.is_valid_int() else {})
		out += "<!-- table: %s%s%s -->" \
			% [kind, (" " + id) if not id.is_empty() else "", (" | " + said) if not said.is_empty() else ""]
		at = m.get_end()
	return out + text.substr(at)


## What a mark of [param kind] says it is, from its event [param e]: its line of rules/ (`mark_said_KIND`), "" for one with none.
static func mark_said(kind: String, e: Dictionary) -> String:
	var line := "table/show.mark_said_" + kind
	if e.is_empty() or not Rules.has(line):
		return ""
	var told := {"name": "", "looks": "", "who": "", "notation": "", "why": "", "words": "", "figure": "", "to": "", "at": ""}
	for field: String in told:
		told[field] = str(e.get(field, ""))
	return " ".join(Rules.say(line, told).replace("-->", "").replace("--", "-").replace(">", "").split("\n", false)).strip_edges()


## The story round a page, for its painter ([param script], the episode's; [param id], the page's event; [param people], the game
## master first): `before`, the last [constant STORY_BEFORE] words said before the page came up, and `over`, what is said while it
## is up - up to the next page or the view's going back to the table, at most [constant STORY_OVER] words - each a line a speaker,
## by name. {} where the page's mark is not in the script.
static func page_story(script: String, id: int, people: PackedStringArray) -> Dictionary:
	if id < 0:
		return {}
	var mark := Manuscript._rx("<!--\\s*table:\\s*picture\\s+%d\\s*-->" % id).search(script)
	if mark == null:
		return {}
	var after := script.substr(mark.get_end())
	var stop := Manuscript._rx("<!--\\s*table:\\s*(?:picture|board)\\s+\\d+\\s*-->").search(after)
	var gm := people[0] if not people.is_empty() else ""
	var before := _story_lines(script.substr(0, mark.get_start()), people, gm)
	var over := _story_lines(after.substr(0, stop.get_start()) if stop != null else after, people, String(before["who"]))
	return {"before": "\n".join(_last_words(before["lines"], STORY_BEFORE)),
		"over": "\n".join(_first_words(over["lines"], STORY_OVER))}


## A stretch of the script as lines a speaker, `Name: words`, marks gone, the game master's under their own name; [param who]
## speaks until a cue says otherwise. `{lines, who}`, [param who] the last to speak.
static func _story_lines(text: String, people: PackedStringArray, who: String) -> Dictionary:
	var out := PackedStringArray()
	var cue := Manuscript._rx("<!--\\s*speaker\\s*:\\s*([^>]*?)\\s*-->")
	var any := Manuscript._rx("<!--[\\s\\S]*?-->")
	for block in text.split("\n\n", false):
		var m := cue.search(block)
		if m != null:
			who = m.get_string(1)
			if who == Manuscript.NARRATOR and not people.is_empty():
				who = people[0]
		var words := " ".join(any.sub(block, "", true).strip_edges().split("\n", false)).strip_edges()
		if not words.is_empty():
			out.append("%s: %s" % [who, words])
	return {"lines": out, "who": who}


## The lines of [param lines] from the last one back, until they hold [param most] words (the first of them whole).
static func _last_words(lines: PackedStringArray, most: int) -> PackedStringArray:
	var out := PackedStringArray()
	var n := 0
	for i in range(lines.size() - 1, -1, -1):
		if n >= most:
			break
		out.insert(0, lines[i])
		n += lines[i].split(" ", false).size()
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


## Beats [param beats], each copied with the index of the page of [param game] its words are said over (`page`, where found):
## the last `<!-- table: picture N -->` mark of the script before them ([method PlayedOut.transcript]), N an event whose page is
## its `pic`.
static func paged(beats: Variant, game: Dictionary, script: String) -> Array:
	var pic := {}
	for e: Variant in game.get("events", []) if game.get("events") is Array else []:
		if String((e as Dictionary).get("kind", "")) == "picture" and int((e as Dictionary).get("pic", 0)) >= 1:
			pic[int((e as Dictionary).get("id", 0))] = int((e as Dictionary)["pic"]) - 1
	var mark := RegEx.create_from_string("<!--\\s*table:\\s*picture\\s+(\\d+)\\s*-->")
	var cue := RegEx.create_from_string("^\\s*<!--\\s*speaker\\s*:\\s*(.+?)\\s*-->\\s*$")
	var said: Array = []   # [speaker, plain text of the turn so far, page]
	var page := -1
	var who := ""
	for line: String in script.split("\n"):
		var c := cue.search(line)
		if c != null:
			who = c.get_string(1).to_lower()
			continue
		for m: RegExMatch in mark.search_all(line):
			page = int(pic.get(int(m.get_string(1)), page))
		var plain := _plain_words(mark.sub(line, " ", true))
		if not plain.is_empty():
			said.append([who, " %s " % plain, page])
	var out: Array = []
	for b: Variant in beats if beats is Array else []:
		var beat: Dictionary = (b as Dictionary).duplicate() if b is Dictionary else {}
		var at := _plain_words(String(beat.get("at", "")))
		var by := String(beat.get("says", "")).to_lower().strip_edges()
		for s: Variant in said:
			if not at.is_empty() and String((s as Array)[0]) == by and String((s as Array)[1]).contains(" %s " % at) \
					and int((s as Array)[2]) >= 0:
				beat["page"] = int((s as Array)[2])
				break
		out.append(beat)
	return out


# Text [param t]'s words, lower case, punctuation aside, one space between.
static func _plain_words(t: String) -> String:
	return " ".join(RegEx.create_from_string("[^a-z0-9']+").sub(t.to_lower(), " ", true).split(" ", false))


## Who of [param people] is [param who], however either is cased; null for nobody.
static func named(people: Dictionary, who: String) -> Variant:
	if people.has(who):
		return people[who]
	for k: Variant in people:
		if String(k).to_lower() == who.to_lower():
			return people[k]
	return null


# --- how long it runs ---------------------------------------------------------------------------------------


# --- as its agents are told it ----------------------------------------------------------------------------------


## What is said round picture [param k] (1 up) of those that [param events] call for, by [param people] in [param script] ([method
## page_story]).
static func story_round(script: String, events: Array, people: Array, k: int) -> Dictionary:
	var pictures := events.filter(func(e: Variant) -> bool: return String((e as Dictionary).get("kind", "")) == "picture")
	return page_story(script, int((pictures[k - 1] as Dictionary).get("id", -1)) if k <= pictures.size() else -1,
		PackedStringArray(people))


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


## ...with the pages a look restaged ([param staging], [method restaged]) laid over it, and how its cast acts it ([param acting]),
## each beat on the page its words of [param script] are over ([method paged]).
static func session(game: Dictionary, staging: Variant, acting: Variant, script: Variant) -> Dictionary:
	var out := restaged(game, DataPath.record(staging)).duplicate()
	if acting is Dictionary:
		out["acting"] = paged((acting as Dictionary).get("beats", []), out, String(script) if script is String else "")
	return out


## [param game] (a book as [method PlayedKind.gather] gathers it) with the pages a look restaged ([param staging], its file) laid
## over it: each only where the page is still as it was when it was looked at, an angle no page asked for before listed after the
## others. Pure: the session as it is kept is laid by it, and what the look draws its stills from.
static func restaged(game: Dictionary, staging: Dictionary) -> Dictionary:
	var pages: Array = game.get("pages", [])
	var by: Dictionary = staging.get("pages", {}) if staging.get("pages") is Dictionary else {}
	if pages.is_empty() or by.is_empty():
		return game
	var out := game.duplicate()
	var list := pages.duplicate()
	var angles: Array = (game.get("angles", []) as Array).duplicate()
	for k: Variant in by:
		var n := String(k).to_int()
		var e: Variant = by[k]
		if n < 1 or n > list.size() or not (e is Dictionary) or (e as Dictionary).get("was") != pages[n - 1] \
				or not ((e as Dictionary).get("page") is Dictionary):
			continue
		var p: Dictionary = (e as Dictionary)["page"]
		list[n - 1] = p
		var angle := String(p.get("angle", "wide"))
		if angle != "wide" and not angles.any(func(a: Dictionary) -> bool:
				return String(a.get("set", "")).to_lower() == String(p.get("set", "")).to_lower() and String(a.get("angle", "")) \
					== angle):
			angles.append({"set": String(p.get("set", "")), "angle": angle})
	out["pages"] = list
	if not angles.is_empty():
		out["angles"] = angles
	return out


## What is heard while each page of [param game] is up, by page: `[{who, says}]` out of its [param script], and `{table: true}`
## where the view goes to the table between them (a roll, a figure moved).
static func heard_over(game: Dictionary, script: Variant) -> Array:
	var of_id := {}
	for d: Dictionary in game.get("events", []):
		if String(d.get("kind", "")) == "picture" and d.has("pic"):
			of_id[int(d.get("id", 0))] = int(d["pic"]) - 1
	var out: Array = []
	for i in (game.get("pages", []) as Array).size():
		out.append([])
	var page := -1
	var who := ""
	for block: String in DataPath.text(script).split("\n\n", false):
		var text := PackedStringArray()
		for line: String in block.split("\n"):
			var l := line.strip_edges()
			if l.begins_with("<!-- table:"):
				var bits := l.trim_prefix("<!-- table:").trim_suffix("-->").strip_edges().split(" ", false)
				if bits.size() >= 2 and bits[0] == "picture" and of_id.has(String(bits[1]).to_int()):
					page = int(of_id[String(bits[1]).to_int()])
				elif page >= 0 and bits.size() >= 1 and bits[0] in ["roll", "move", "board"] \
						and ((out[page] as Array).is_empty() or not ((out[page] as Array).back() as Dictionary).has("table")):
					(out[page] as Array).append({"table": true})
			elif l.begins_with("<!-- speaker:"):
				who = l.trim_prefix("<!-- speaker:").trim_suffix("-->").strip_edges()
			elif not l.begins_with("<!--") and not l.is_empty():
				text.append(l)
		if page >= 0 and not text.is_empty():
			(out[page] as Array).append({"who": who, "says": " ".join(text)})
	return out


## What a hand's edit [param text] of a played script comes to ([method readable]'s, or as it is), the script and its passages as
## [param ep] has them and [param moves] its stretches: `{"writes": {a step: its words}, "beside": {a file: its text}}`, or
## `{"error": why}`. The words between the stretches' marks go back to their passages; a picture's mark may be moved, taken out,
## given new words ("NAME: what it shows", painted again from them) or added (`picture new`); every other mark must stand as it
## stood, in order - what was thrown was thrown.
static func play_back(text: String, moves: Array, ep: Episode) -> Dictionary:
	var rx := RegEx.create_from_string(MARK_RX)
	var events := ep.fact("events_now") as Array
	var by_id := {}
	var next := 0
	for e: Variant in events:
		by_id[int((e as Dictionary).get("id", 0))] = e
		next = maxi(next, int((e as Dictionary).get("id", 0)))
	# ...every mark but a picture's, in order, as the script stands and as written
	var fixed := func(t: String) -> Array:
		var out: Array = []
		for m in rx.search_all(t):
			if m.get_string(1) != "picture":
				out.append("%s %s" % [m.get_string(1), m.get_string(2)])
		return out
	var was: Array = fixed.call(ep.read_text("script"))
	var now: Array = fixed.call(text)
	if was != now:
		for i in mini(was.size(), now.size()) + 1:
			if i >= was.size() or i >= now.size() or was[i] != now[i]:
				return {"error": "the table's marks are as they happened: \"%s\" is where \"%s\" was - edit the words and the pictures, and leave the rest as it stands" % [now[i] if i < now.size() else "nothing", was[i] if i < was.size() else "nothing"]}
	# ...each picture's words taken; a new one made; every mark written back bare
	var renamed := {}
	var made: Array = []
	var bare := ""
	var at := 0
	for m in rx.search_all(text):
		bare += text.substr(at, m.get_start() - at)
		var kind := m.get_string(1)
		var id := m.get_string(2)
		if kind == "picture":
			var said := m.get_string(3).strip_edges()
			var colon := said.find(":")
			var name := said.substr(0, colon).strip_edges() if colon > 0 else ""
			var looks := said.substr(colon + 1).strip_edges() if colon > 0 else said
			if id == "new":
				if looks.is_empty():
					return {"error": "a new picture says what it shows: <!-- table: picture new | NAME: what it shows -->"}
				next += 1
				id = str(next)
				made.append({"id": next, "kind": "picture", "name": name if not name.is_empty() else looks.left(40),
					"looks": looks, "shows": []})
			elif not id.is_valid_int() or not by_id.has(int(id)):
				return {"error": "there is no picture %s in this episode: a new one is written \"picture new\"" % id}
			elif not looks.is_empty():
				var e: Dictionary = by_id[int(id)]
				if looks != String(e.get("looks", "")) or (not name.is_empty() and name != String(e.get("name", ""))):
					renamed[int(id)] = {"name": name if not name.is_empty() else String(e.get("name", "")), "looks": looks}
		bare += "<!-- table: %s%s -->" % [kind, (" " + id) if not id.is_empty() else ""]
		at = m.get_end()
	bare += text.substr(at)
	return _stretches_back(bare, renamed, made, rx, moves, ep)


# The words and pictures of it: the files of the session's events with the pictures as they now are (a new one the session's last,
# so no page that is painted already changes its number), and each stretch's words.
static func _stretches_back(bare: String, renamed: Dictionary, made: Array, rx: RegEx, moves: Array, ep: Episode) -> Dictionary:
	var stretches := moves.filter(func(mv: Dictionary) -> bool: return not String(mv.get("say", "")).is_empty() \
		and not (String(mv["kind"]) == "work" and ep.read_text(String(mv["say"])).is_empty()))
	var beside := {}
	var files := stretches.map(func(mv: Dictionary) -> String: return events_file(String(mv["say"]))).filter(
		func(f: String) -> bool: return FileAccess.file_exists(ep.dir.path_join(f)))
	if not renamed.is_empty() or not made.is_empty():
		for i in files.size():
			var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(ep.dir.path_join(String(files[i]))))
			if not (got is Array):
				continue
			for e: Variant in got:
				if renamed.has(int((e as Dictionary).get("id", 0))):
					(e as Dictionary).merge(renamed[int((e as Dictionary)["id"])], true)
			if i == files.size() - 1:
				(got as Array).append_array(made)
			beside[files[i]] = JSON.stringify(got)
	var starts: Array = []
	for m in rx.search_all(bare):
		if starts.size() < stretches.size() and m.get_string(1) == String(stretches[starts.size()]["kind"]) \
				and int(m.get_string(2)) == int((stretches[starts.size()] as Dictionary).get("card", 0)):
			starts.append({"say": String(stretches[starts.size()]["say"]), "from": m.get_end(), "mark": m.get_start()})
	if starts.size() != stretches.size():
		return {"error": "a stretch's own mark is missing: the script's stretches begin where they did"}
	var writes := {}
	for i in starts.size():
		var end := bare.length() if i + 1 >= starts.size() else int(starts[i + 1]["mark"])
		var words := bare.substr(int(starts[i]["from"]), end - int(starts[i]["from"])).strip_edges()
		if words != ep.read_text(String(starts[i]["say"])).strip_edges():
			writes[starts[i]["say"]] = words
	return {"writes": writes, "beside": beside}


## The file of an episode's folder the events of stretch [param say] are kept in.
static func events_file(say: String) -> String:
	return "events_%s.json" % say.trim_prefix("say:")


## Every event of episode [param ep]'s scenes before [param say] (all of them, for ""), in order: what a [Ledger] stands from.
static func events_before(ep: Episode, say := "") -> Array:
	var out: Array = []
	for step: String in ep.steps():
		if step == say:
			break
		var at := ep.dir.path_join(events_file(step))
		var got: Variant = Episode.json_at(at) if step.begins_with("say:") and ep.has(step) and FileAccess.file_exists(at) \
			else null
		if got is Array:
			out = got
	return out


## The land [param doc] says the board is played on ([ModeledLand]), {} for none.
static func land_in(doc: Variant) -> Dictionary:
	return of("board").land.sanitize(doc) if doc is Dictionary else {}


# --- what is made before it is played ----------------------------------------------------------------------------------

## What preparation [param prep] lacks, each said in words: only what is read of it is required - each of [param players] a sheet
## and a want.
static func prep_lacks(prep: Variant, players: Variant) -> PackedStringArray:
	var lacks := func(flag: String, who := "") -> String: return Rules.say("table/game_prep.problems", {flag: true, "who": who})
	if not (prep is Dictionary):
		return PackedStringArray([lacks.call("not_object")])
	var out := PackedStringArray()
	if String((prep as Dictionary).get("starts", "")).strip_edges().is_empty():
		out.append(lacks.call("no_start"))
	if not ((prep as Dictionary).get("people") is Dictionary):
		out.append(lacks.call("no_people"))
		return out
	for who in DataPath.strings(Array(players) if players is PackedStringArray else players):
		var got: Variant = named(prep["people"], who)
		if not (got is Dictionary):
			out.append(lacks.call("no_one", who))
			continue
		if not ((got as Dictionary).get("sheet") is Dictionary) or (got["sheet"] as Dictionary).is_empty():
			out.append(lacks.call("no_sheet", who))
		if String((got as Dictionary).get("wants", "")).strip_edges().is_empty():
			out.append(lacks.call("no_wants", who))
	return out


## The preparation in [param reply], where it lacks nothing for [param players]; else `{"error": why}`.
static func prep_kept(players: Variant, reply: String) -> Dictionary:
	var got: Variant = JSON.parse_string(reply)
	var wrong := prep_lacks(got, players)
	return got if wrong.is_empty() else {"error": "; ".join(wrong)}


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


## Those of [param figures] (`[{name}]`) that an earlier night of [param show] than [param seed] modeled, newest first, with their
## materials: `{figures: [{name, thing}], materials}`.
static func figures_before(figures: Array, show: String, seed: int) -> Dictionary:
	var want := {}
	for f: Dictionary in figures:
		want[String(f["name"]).to_lower()] = String(f["name"])
	var out := {"figures": [], "materials": {}}
	for h: Variant in Episode.history(show) if not want.is_empty() else []:
		var s := int((h as Dictionary)["seed"])
		var m: Variant = Episode.open(show, s).read_json("minis") if s != seed else null
		if not (m is Dictionary) or not ((m as Dictionary).get("figures") is Dictionary):
			continue
		var mats: Dictionary = (m as Dictionary).get("materials", {}) if (m as Dictionary).get("materials") is Dictionary else {}
		for name: String in m["figures"]:
			if not want.has(name.to_lower()) or not (m["figures"][name] is Dictionary):
				continue
			var placed := ThingLibrary.put_on({"things": [], "materials": out["materials"]},
				{"thing": m["figures"][name], "materials": mats}, null)
			out["materials"] = placed["materials"]
			(out["figures"] as Array).append({"name": want[name.to_lower()], "thing": (placed["things"] as Array)[0]})
			want.erase(name.to_lower())
	return out
