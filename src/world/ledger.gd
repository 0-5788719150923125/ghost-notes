extends RefCounted
class_name Ledger

## Ledger - what is so in something played by agents, kept by no one who could fudge it: every sheet (whatever is written down of
## someone), which map is down, where each figure stands on it, every die rolled, every page shown ([CutoutStills]), whose turn it
## is. An agent forgets what it took, and a viewer does not.
##
## A sheet's fields are whatever the agents call them, numbers or lists, and what any of them means is the brief's. A map is
## squares or a free measure in any unit, and a move says how far it went and leaves whether that was allowed to the one running
## it. How big a map may be, its usual unit and the words an answer is said in are a row of `data/ledgers/` ([constant SCHEMA]).
##
## It is its events: the state at any moment is the sheets it began with and [method apply] over what happened, one by one, so a
## scene made again drops its own events and whatever came after it stands from what came before it. An event is plain data (`{id,
## kind, ...}`). What a viewer sees of one is a script's mark of the same name, its number the event's id ([Moves], `names`
## "event"); a `change` and the end (`over`) are only so.
##
## What an agent asks for is answered `{ok, event, words}`, and only an answer that is `ok` has happened: a refusal is words, what
## is so told in the call that got it wrong. Test: tests/world/ledger_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is kept."},
	"blurb": {"type": "text", "required": true, "blurb": "Of what, in a sentence."},
	"words": {"type": "text", "required": true,
		"blurb": "The rules file its answers are said from (rules/table/ledger.md has them all)."},
	"size": {"type": "pair", "min": 1.0, "max": 10000.0, "required": true,
		"blurb": "A map's size where none is said (its units)."},
	"side": {"type": "pair", "min": 1.0, "max": 10000.0, "required": true,
		"blurb": "The least and the most of a map's side (its units)."},
	"unit": {"type": "text", "required": true, "blurb": "What a map is measured in where nobody says."},
	"tall": {"type": "pair", "min": 0.0, "max": 100000.0, "required": true,
		"blurb": "The least and the most a figure may stand (centimeters)."}}}

var row := {}
## who -> {field: a number, a word or a list}
var sheets := {}
## A figure's name -> {at: [x, y], down, owner, looks, height, map}
var figures := {}
## Every map laid so far, in order: {name, looks, size: [w, h], grid, unit}. The last is the one down.
var maps: Array = []
## The pages shown, and what they have drawn.
var pages: CutoutStills
## Whose turn it is.
var turn := ""
## What has happened, in order.
var events: Array = []
var over := false
var over_how := ""


func _init(of_row: Dictionary) -> void:
	row = Schema.filled(of_row, SCHEMA)
	pages = CutoutStills.new(String(row["words"]))


## The ledger of `data/ledgers/` [param key] beginning from [param start] sheets, then all [param past] applied. [param board]:
## the map that is down before any is laid.
static func of(key: String, start := {}, past: Array = [], board := {}) -> Ledger:
	return Ledger.new(Data.read("ledgers", key)).began(start, past, board)


func began(start: Dictionary, past: Array = [], board := {}) -> Ledger:
	sheets = start.duplicate(true)
	if not board.is_empty():
		maps.append(board.duplicate(true))
	for e: Variant in past:
		if e is Dictionary:
			apply(e as Dictionary)
	return self


## The id the next event takes: they run on across every scene of an episode, and a script's mark names one.
func next_id() -> int:
	return (int((events.back() as Dictionary).get("id", 0)) + 1) if not events.is_empty() else 1


## What the event makes so. Never fails: an event only reaches here having passed what made it, and an old one read again must not
## change what follows.
func apply(e: Dictionary) -> void:
	match String(e.get("kind", "")):
		"change":
			(sheets.get_or_add(String(e.get("who", "")), {}) as Dictionary)[String(e.get("field", ""))] = e.get("to")
		"move":
			var f := _figure(e)
			if not f.is_empty():
				f["at"] = e.get("to", f.get("at", [0, 0]))
		"place":
			figures[String(e.get("figure", ""))] = {"at": e.get("at", [0, 0]), "down": false, "owner": String(e.get("owner", "")),
				"looks": String(e.get("looks", "")), "height": float(e.get("height", 0.0)), "map": maps.size() - 1}
		"fall":
			_lay(_figure(e), true)
		"rise":
			_lay(_figure(e), false)
		"remove":
			figures.erase(String(e.get("figure", "")))
		"map":
			maps.append({"name": String(e.get("name", "")), "looks": String(e.get("looks", "")),
				"size": e.get("size", row["size"]),
				"grid": bool(e.get("grid", true)), "unit": String(e.get("unit", row["unit"]))})
			figures.clear()
		"picture":
			pages.apply(e)
		"turn":
			turn = String(e.get("who", ""))
		"over":
			over = true
			over_how = String(e.get("how", ""))
	events.append(e)


func _figure(e: Dictionary) -> Dictionary:
	return figures.get(String(e.get("figure", "")), {})


static func _lay(figure: Dictionary, down: bool) -> void:
	if not figure.is_empty():
		figure["down"] = down


# --- what an agent asks for


func _say(part: String, vars := {}) -> String:
	return Rules.say(String(row["words"]) + "." + part, vars)


func _no(part: String, vars := {}) -> Dictionary:
	return {"ok": false, "words": _say("refused." + part, vars)}


# [param e] happens: given its id and applied, answered in [param words].
func _did(e: Dictionary, words: String) -> Dictionary:
	var event := {"id": next_id()}
	event.merge(e)
	apply(event)
	return {"ok": true, "event": event, "words": words}


## Roll [param notation] for [param who], the next thing to happen in an episode of [param seed]. `hidden`: thrown behind a
## screen, so no number reaches anyone at the table but the one who threw it. [param needs]: what it must come to, fixed before it
## lands ([method RollNotation.needs_of]); then the ledger, never the one who asked, says whether it did (`made`). The event's
## `words` are the dice alone, as the table saw them land; the answer's add what came of it, for the one running it.
func roll(who: String, notation: String, why: String, seed: int, hidden := false, needs: Variant = "") -> Dictionary:
	var asked := str(int(needs)) if needs is float or needs is int else str(needs)
	var need := RollNotation.needs_of(asked)
	if not bool(need["ok"]):
		return _no("needs", {"said": asked})
	# ...the salt of every roll ever thrown: another re-rolls every episode played
	var got := RollNotation.roll(notation, hash([seed, "game", next_id()]))
	if not bool(got["ok"]):
		return {"ok": false, "words": String(got["error"])}
	var e := {"kind": "roll", "who": who, "notation": notation, "why": why, "hidden": hidden, "total": got["total"],
		"natural": got["natural"], "successes": got["successes"], "thrown": got["thrown"], "words": got["words"]}
	var said := PackedStringArray([String(got["words"])])
	var cmp := String(need["cmp"])
	var target := int(need["target"])
	if not cmp.is_empty():
		var counted := bool(got["counted"])
		var came := int(got["successes"]) if counted else int(got["total"])
		e["needs"] = "%s%d" % [cmp, target]
		e["made"] = RollNotation.hits(came, cmp, target)
		said.append(_say("needed", {"need": _say("needs." + String(RollNotation.NEEDS[cmp]), {"n": target}), "counted": counted,
			"came": came, "made": e["made"]}))
	var face := RollNotation.one_kept(got)
	if face.x > 0 and (face.x == face.y or face.x == 1):
		e["extreme"] = "highest" if face.x == face.y else "lowest"
		said.append(_say("extreme", {"face": face.x, "which": e["extreme"]}))
	return _did(e, ". ".join(said))


## A field of a sheet, by a number (`by`, added), to a value (`to`), or a list's `add` or `remove`. Nothing about a field is
## checked but that the change makes sense for what is there.
func change(who: String, field: String, ask: Dictionary, why := "") -> Dictionary:
	if who.is_empty() or field.is_empty():
		return _no("no_field")
	var have: Variant = (sheets.get(who, {}) as Dictionary).get(field)
	var to: Variant = have
	if ask.has("by"):
		if have != null and not (have is float or have is int):
			return _no("no_number", {"who": who, "field": field, "have": str(have)})
		to = float(have if have != null else 0) + float(ask["by"])
	elif ask.has("to"):
		to = ask["to"]
	elif ask.has("add") or ask.has("remove"):
		var list: Array = (have as Array).duplicate() if have is Array else ([] if have == null else [have])
		if ask.has("add"):
			list.append(ask["add"])
		if ask.has("remove"):
			if not list.has(ask["remove"]):
				return _no("not_held", {"who": who, "field": field, "what": str(ask["remove"]), "list": str(list)})
			list.erase(ask["remove"])
		to = list
	else:
		return _no("no_change")
	return _did({"kind": "change", "who": who, "field": field, "to": to, "was": have, "why": why},
		_say("changed", {"who": who, "field": field, "was": plain(have), "to": plain(to)}))


## A new map goes down, whatever stood on the last off it. [param size] in squares (or the free measure's units), [param grid]
## false for one measured with a tape.
func map_down(name: String, looks: String, size: Array, grid := true, unit := "") -> Dictionary:
	if name.is_empty():
		return _no("no_map_name")
	var sides: Array = []
	for i in 2:
		sides.append(clampi(int(size[i]) if size.size() > i else int(row["size"][i]), int(row["side"][0]), int(row["side"][1])))
	var measure := unit if not unit.is_empty() else String(row["unit"])
	return _did({"kind": "map", "name": name, "looks": looks, "size": sides, "grid": grid, "unit": measure},
		_say("map",
			{"name": name, "width": sides[0], "depth": sides[1], "unit": measure,
			"off": ", ".join(PackedStringArray(figures.keys()))}))


## A new figure on the map. `owner`: the person who plays it, if anyone does; [param height]: how tall it stands (centimeters, 0
## unsaid), which its pages draw it at until one says otherwise.
func place(figure: String, at: Array, looks: String, owner := "", height: Variant = 0.0) -> Dictionary:
	if figure.is_empty():
		return _no("no_figure_name")
	if maps.is_empty():
		return _no("no_map")
	if figures.has(figure):
		return _no("on_already", {"figure": figure, "at": _at(figures[figure]["at"])})
	var off := _off_map(at)
	if not off.is_empty():
		return off
	var e := {"kind": "place", "figure": figure, "at": _clean_at(at), "looks": looks, "owner": owner}
	if (height is float or height is int) and float(height) > 0.0:
		e["height"] = clampf(float(height), float(row["tall"][0]), float(row["tall"][1]))
	return _did(e, _say("placed", {"figure": figure, "at": _at(at), "shared": _standing_at(at)}))


## A figure taken somewhere else: answered with how far, which is the one running it's to judge.
func move(figure: String, to: Array) -> Dictionary:
	if not figures.has(figure):
		return _no("no_figure", {"figure": figure, "figures": ", ".join(PackedStringArray(figures.keys()))})
	var off := _off_map(to)
	if not off.is_empty():
		return off
	var from: Array = (figures[figure] as Dictionary)["at"]
	var far := distance(from, to)
	return _did({"kind": "move", "figure": figure, "from": from.duplicate(), "to": _clean_at(to), "far": far},
		_say("moved",
			{"figure": figure, "far": String.num(far, 1), "unit": String((maps.back() as Dictionary)["unit"]), "from": _at(from),
			"to": _at(to), "shared": _standing_at(to, figure)}))


## A figure down (`fall`), up (`rise`) or off (`remove`).
func figure_state(kind: String, figure: String) -> Dictionary:
	if not figures.has(figure):
		return _no("no_figure", {"figure": figure, "figures": ", ".join(PackedStringArray(figures.keys()))})
	var down := bool((figures[figure] as Dictionary)["down"])
	if (kind == "fall" and down) or (kind == "rise" and not down):
		return _no("down" if down else "up", {"figure": figure})
	return _did({"kind": kind, "figure": figure}, _say(kind, {"figure": figure}))


## A picture held up for the table to see.
func reveal(name: String, looks: String) -> Dictionary:
	if name.is_empty() or looks.is_empty():
		return _no("no_picture")
	return _did({"kind": "reveal", "name": name, "looks": looks}, _say("reveal", {"name": name}))


## A page of drawings laid out, as [method CutoutStills.page] says.
func page(said: Dictionary) -> Dictionary:
	var got := pages.page(said, figures)
	return _did(got["event"], String(got["words"])) if bool(got["ok"]) else got


## The view comes back from the pages to the table: what happens on it next is watched.
func to_board() -> Dictionary:
	return _did({"kind": "board"}, _say("board"))


## The turn passes to [param who]: nothing where it is theirs already.
func turn_to(who: String) -> Dictionary:
	if who.is_empty() or who == turn:
		return {"ok": false, "words": ""}
	return _did({"kind": "turn", "who": who}, _say("turn", {"who": who}))


## It is over, however it came to that.
func end_game(how: String) -> Dictionary:
	return _did({"kind": "over", "how": how}, _say("over"))


# --- reading it


# Whether the map down is in squares.
func _grid() -> bool:
	return maps.is_empty() or bool((maps.back() as Dictionary).get("grid", true))


## How far from [param a] to [param b]: on squares, as most games count them, a diagonal one square; with a free measure, a
## straight line.
func distance(a: Array, b: Array) -> float:
	var dx := absf(float(a[0]) - float(b[0]))
	var dy := absf(float(a[1]) - float(b[1]))
	return maxf(dx, dy) if _grid() else sqrt(dx * dx + dy * dy)


## Everything as it stands, as an agent reads it.
func describe() -> String:
	var people: Array = []
	for who: String in sheets:
		var fields := PackedStringArray()
		for k: String in sheets[who]:
			fields.append("%s: %s" % [k, plain(sheets[who][k])])
		people.append({"who": who, "fields": "; ".join(fields)})
	var on: Array = []
	for name: String in figures:
		var f: Dictionary = figures[name]
		on.append({"figure": name, "at": _at(f["at"]), "down": bool(f["down"]), "owner": String(f["owner"])})
	var m: Dictionary = maps.back() if not maps.is_empty() else {"name": "", "size": [0, 0], "unit": row["unit"]}
	return _say("state",
		{"people": people, "mapped": not maps.is_empty(), "map": m["name"], "width": str(m["size"][0]),
		"depth": str(m["size"][1]),
		"unit": m.get("unit", row["unit"]), "figures": on, "sets": CutoutStills.names(pages.sets),
			"drawn": CutoutStills.names(pages.drawn), "over": over, "how": over_how})


# {} where [param at] is on the map down, else what is wrong with it.
func _off_map(at: Array) -> Dictionary:
	if at.size() < 2:
		return _no("no_place")
	if maps.is_empty():
		return _no("no_map")
	var size: Array = (maps.back() as Dictionary)["size"]
	if float(at[0]) < 0.0 or float(at[1]) < 0.0 or float(at[0]) >= float(size[0]) or float(at[1]) >= float(size[1]):
		return _no("off_map", {"at": _at(at), "across": int(size[0]) - 1, "down": int(size[1]) - 1})
	return {}


func _clean_at(at: Array) -> Array:
	return [int(at[0]), int(at[1])] if _grid() else [float(at[0]), float(at[1])]


func _standing_at(at: Array, but := "") -> String:
	var found := PackedStringArray()
	for name: String in figures:
		if name != but and distance((figures[name] as Dictionary)["at"], at) < 0.5:
			found.append(name)
	return ", ".join(found)


static func _at(at: Variant) -> String:
	var a: Array = at if at is Array else [0, 0]
	return "(%s, %s)" % [plain(a[0]), plain(a[1])]


## A value as an agent reads it: 12, not 12.0.
static func plain(v: Variant) -> String:
	if v == null:
		return "nothing"
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	if v is Array:
		return "[%s]" % ", ".join(PackedStringArray((v as Array).map(func(x: Variant) -> String: return plain(x))))
	return str(v)
