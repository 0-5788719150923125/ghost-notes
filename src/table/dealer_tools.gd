extends AgentToolset
class_name DealerTools

## DealerTools - what a dealer can do while it lays an episode's cards out (next/notes.md step 9):
## place a card, flip it, look at the whole layout as the table will check it, and submit it. Served
## as tools ([AgentTools]) like [SetDresserTools]; every answer says what the table would object to
## (a card off the cloth, partly out of frame, over the deck - [method CardPositions.troubles]).
##
## It chooses where, never what: which card is which is the shuffle's. The dealer places "card 1",
## "card 2" in drawing order and is told no names. The plan's spread names each position.
##
## A handed-in layout is `layout.json` in the episode's folder (`{positions: [{card, x, z, yaw,
## face}]}`); the episode lays its coordinates over the plan's positions ([method TableEpisode.document])
## and the table lies its cards there ([method CardPositions.given]). A layout with any trouble is
## not accepted. What the dealer reads of its tools and their answers is rules/table/dealer.yaml's.

const RULES := "table/dealer"
## The file a handed-in layout is written to, in the episode's folder.
const LAYOUT := "layout.json"

const TOOLS := {
	"place": {"args": {"card": {"type": "integer", "minimum": 1, "maximum": "{cards}"},
			"x": {"type": "number"}, "z": {"type": "number"}, "yaw": {"type": "number"},
			"face": {"type": "string", "enum": ["up", "down"]}},
		"required": ["card", "x", "z"], "writes": "draft", "by": "_place"},
	"flip": {"args": {"card": {"type": "integer", "minimum": 1, "maximum": "{cards}"},
			"face": {"type": "string", "enum": ["up", "down"]}},
		"required": ["card", "face"], "writes": "draft", "by": "_flip"},
	"look": {"writes": "nothing", "by": "_look_answer"},
	"submit": {"writes": "episode", "by": "_submit"},
}

var episode: TableEpisode
var plan: Dictionary
var submitted := false

var _n := 0
var _draft := {}            # card (1-based) -> {x, z, yaw, face}


## [param n]: how many cards the episode draws.
func _init(ep: TableEpisode, episode_plan: Dictionary, n: int) -> void:
	episode = ep
	plan = episode_plan
	_n = n


func instructions() -> String:
	var v := {"cards": _n, "cloth": CardPositions.describe(episode.seed), "positions": _spread_line()}
	v.merge(_top_words())
	return say("instructions", v)


## Every operation answers at once: a caller need not await it.
func call_tool(name: String, args: Dictionary) -> Dictionary:
	return answer(name, args)


func _words() -> Dictionary:
	return {"cards": _n}


func _no_tool(name: String) -> Dictionary:
	return {"text": "", "error": reply("no_tool", {"name": name})}


func _look_answer() -> Dictionary:
	return {"text": _look()}


## The draft as slots, in card order - only the placed cards, each with its card number.
func slots() -> Array:
	var out: Array = []
	for k in range(1, _n + 1):
		if _draft.has(k):
			var s := CardPositions.slot_of(_draft[k], k - 1)
			s["card"] = k
			out.append(s)
	return out


func _place(args: Dictionary) -> Dictionary:
	var k := int(args.get("card", 0))
	if k < 1 or k > _n:
		return {"text": "", "error": reply("no_card", {"card": k, "cards": _n})}
	if not (typeof(args.get("x")) in [TYPE_INT, TYPE_FLOAT]) or not (typeof(args.get("z")) in [TYPE_INT, TYPE_FLOAT]):
		return {"text": "", "error": reply("no_place")}
	_draft[k] = {"x": float(args["x"]), "z": float(args["z"]), "yaw": float(args.get("yaw", 0.0)),
		"face": "down" if String(args.get("face", "up")) == "down" else "up"}
	return {"text": reply("placed", {"card": k, "x": "%.3f" % float(args["x"]), "z": "%.3f" % float(args["z"]),
		"yaw": "%.1f" % float(_draft[k]["yaw"]), "face": _draft[k]["face"], "objects": "; ".join(_troubles_of(k))})}


func _flip(args: Dictionary) -> Dictionary:
	var k := int(args.get("card", 0))
	if not _draft.has(k):
		return {"text": "", "error": reply("not_placed", {"card": k})}
	(_draft[k] as Dictionary)["face"] = "down" if String(args.get("face", "up")) == "down" else "up"
	return {"text": reply("flipped", {"card": k, "face": _draft[k]["face"]})}


func _look() -> String:
	var placed: Array = []
	for s: Variant in slots():
		var p: Vector3 = s["pos"]
		placed.append({"card": int(s["card"]), "x": "%.3f" % p.x, "z": "%.3f" % p.z, "yaw": "%.1f" % rad_to_deg(float(s["yaw"])),
			"face": s["face"]})
	var missing := PackedStringArray()
	for k in range(1, _n + 1):
		if not _draft.has(k):
			missing.append(reply("card", {"card": k}))
	return reply("layout", {"placed": placed, "missing": ", ".join(missing), "objects": "; ".join(troubles()),
		"overlaps": "; ".join(CardPositions.notes(slots()))})


## The table's top once the set dresser has set it ([Tables], made safe), or {} before: a round or
## oval top may not reach every corner of the cloth, and a card off it is refused as the table builds.
func _top() -> Dictionary:
	var t: Variant = episode.read_json("table")
	if not (t is Dictionary):
		return {}
	var td: Dictionary = t
	return Tables.sanitize(td.get("top"), td.get("layers"), Props.sanitize(td, [])["materials"], [])["top"]


## The table's top as the dealer is told it: `top` where it is no plain rectangle, with its shape, its size and how far its middle
## is toward the reader (centimeters).
func _top_words() -> Dictionary:
	var top := _top()
	if top.is_empty() or String(top.get("shape", "rect")) == "rect":
		return {"top": false}
	var size: Array = top["size"]
	var shape := String(top["shape"])
	return {"top": true, "round": shape == "round", "oval": shape == "oval", "sided": shape != "round" and shape != "oval",
		"sides": int(top.get("sides", 8)), "across": roundi(float(size[0])), "deep": roundi(float(size[1])),
		"toward": roundi(Tables.TOP_AT.y * 100.0)}


## What the table objects to in the draft as it stands, each said on its own card's number.
func troubles() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Array in _objections():
		out.append(reply("objection", {"card": t[0], "trouble": t[1]}))
	return out


## What the table objects to, `[card, trouble]` each: the slots are the placed cards in order, so each trouble goes back on its
## own card's number.
func _objections() -> Array:
	var placed := slots()
	var out: Array = []
	for line in CardPositions.troubles(placed, episode.seed, _top()):
		var i := int(String(line).get_slice(" ", 1).trim_suffix(":")) - 1
		var k := int((placed[i] as Dictionary)["card"]) if i >= 0 and i < placed.size() else i + 1
		out.append([k, String(line).get_slice(": ", 1)])
	return out


func _troubles_of(k: int) -> PackedStringArray:
	var out := PackedStringArray()
	for t: Array in _objections():
		if int(t[0]) == k:
			out.append(String(t[1]))
	return out


func _submit() -> Dictionary:
	if _draft.size() < _n:
		return {"text": "", "error": reply("unplaced", {"missing": _look().get_slice("\n", _draft.size())})}
	var t := troubles()
	if not t.is_empty():
		return {"text": "", "error": reply("objected", {"objects": "; ".join(t)})}
	var positions: Array = []
	for k in range(1, _n + 1):
		var d: Dictionary = _draft[k]
		positions.append({"card": k, "x": snappedf(float(d["x"]), 0.0001), "z": snappedf(float(d["z"]), 0.0001),
			"yaw": snappedf(float(d["yaw"]), 0.01), "face": d["face"]})
	DirAccess.make_dir_recursive_absolute(episode.dir)
	if not Files.write_text(episode.dir.path_join(LAYOUT), JSON.stringify({"positions": positions}, "\t")).is_empty():
		return {"text": "", "error": reply("unwritten", {"code": FileAccess.get_open_error()})}
	submitted = true
	return {"text": reply("handed_in", {"cards": _n})}


## The plan's positions, each by the card that lies in it.
func _spread_line() -> String:
	var names := PackedStringArray()
	var spread: Variant = plan.get("spread", {})
	for p: Variant in ((spread as Dictionary).get("positions", []) if spread is Dictionary else []):
		if p is Dictionary:
			names.append(reply("position", {"card": names.size() + 1, "name": String((p as Dictionary).get("name", "?"))}))
	return "; ".join(names)
