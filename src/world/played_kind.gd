extends RefCounted
class_name PlayedKind

## PlayedKind - a kind of session told round a top, as a row of `data/played/` ([constant SCHEMA]) says: whose record it is ([Ledger]), how
## they sit ([SatRound]), the land in the middle where it is a model's ([LandKind]), and how what is thrown, stood, shown and filmed there
## is ([HandThrows], [StoodPieces], [ShownFlat], [LensPages], [FilmedTop]). [PlayedTop] plays one.
##
## A session's events are gathered into what the top and the painter need ([method gather]), whose things are whose ([method theirs]) and
## what stands in each throw's way ([method in_the_way]).
##
## Pure. Test: tests/legacy/bespoke/game_tools_check.gd, tests/world/played_top_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is played."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is seen, in a sentence."},
	"ledger": {"type": "key", "required": true, "blurb": "Whose record it is (data/ledgers/)."},
	"round": {"type": "key", "required": true, "blurb": "How they sit (data/rounds/)."},
	"land": {"type": "key", "required": true, "blurb": "The land a model's board is (data/lands/)."},
	"film": {"type": "key", "required": true, "blurb": "How it is filmed (data/films/)."},
	"staging": {"type": "key", "required": true, "blurb": "How a page of cut-outs is staged (data/stagings/)."},
	"theirs": {"type": "record", "default": {}, "blurb": "What each throws, where nobody said: no two people's alike, by a color from a wheel.", "fields": {
		"material": {"type": "text", "default": "plastic", "blurb": "What it is made of ([Substances])."},
		"hue": {"type": "fraction", "default": 0.0, "blurb": "The first person's hue..."},
		"step": {"type": "fraction", "default": 0.618, "blurb": "...and how far round the wheel the next one's is."},
		"rich": {"type": "fraction", "default": 0.6, "blurb": "How strong the color is."},
		"bright": {"type": "fraction", "default": 0.7, "blurb": "How bright."},
		"ink": {"type": "color", "default": "#ffffff", "blurb": "What is printed on it."},
		"size": {"type": "pair", "min": 0.01, "max": 100.0, "default": [1.0, 1.0], "blurb": "The least and most times its own size one may be."}}},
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
		var color := Color.from_hsv(fposmod(float(mine["hue"]) + float(k) * float(mine["step"]), 1.0), float(mine["rich"]), float(mine["bright"]))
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
