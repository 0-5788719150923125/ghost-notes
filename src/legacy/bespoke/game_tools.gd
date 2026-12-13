extends AgentToolset
class_name GameTools

## GameTools - the table, live (next/tabletop.md): what the game master has while it runs one scene of a game really being played.
## Served as tools ([AgentTools]) like the set dresser's.
##
## The scene is written by the calls, in order, and the tools write the script ([method compose]):
##
##   say       lines, in batches: who, their words, whether they come in over the last line or together with it. Said is said.
##   roll dice thrown from where a person sits, what they must come to fixed first: the number comes back then, from the seed
##   ([Ledger], [RollNotation]),
##             with whether it made it, and its mark is in the script at this point.
##   change    a field of a sheet                  move, place, fall, rise, remove   a figure on the map
##   map       another map goes down               reveal                            a picture held up
##   state     everything as it stands
##   picture a page of the night's book (next/tabletop.md): a set with its cast stuck on it in poses, close on one of them, with
##   its
##             effects - each set, character, pose and thing painted once, later, and shown over the table until the next page
##   board     the view back from the pages to the table, to watch it (as `watch` on a roll or a move)
##   ask       a player, asked: see below           ask_table                         all of them at once
##   end_scene this scene is done, and named game_over the game is done, and the scenes left will not be played
##
## So nothing written can contradict the dice, which came first; no mark can be malformed; a roll cannot be hidden or re-thrown,
## for everything rolled is on the table by the time the agent knows it; what a roll needed is set before it lands and judged by
## the ledger; and everyone speaking is someone at the table. No tool takes anything back. A scene is not handed in on a roll
## nobody has answered, and a stretch of the session with fewer throws than its words call for ([constant ROLL_WORDS]) is handed
## in only when asked twice. The answer to a roll never carries the event's id: a number in it is read as a die.
##
## The players are other agents: [method _ask] starts a job for that person, knowing only their sheet, their own want and what has
## been said aloud, and hands its answer back to this one's call. The game master may not decide what they do, only what comes of
## it. A gate replaces the job ([member asker]).
##
## Where the table has a model's board ([member diorama], [ModeledLand]) it is the map: a figure is set at a place by its name or
## at centimeters, several go together in one move, and no other map is laid. A turn passes ([method Ledger.turn_to]) to a
## player asked and to whoever throws, its mark where it happens, so the view goes round to them ([Cameras] `seat`).
##
## No game is named here: dice, fields, a board, a table of people. The rules are the brief's and the game master's. What the game
## master reads of its tools and their answers is rules/table/game_master.md's.

const RULES := "table/game_master"
## How dice are written, as the roll's words show them: notation, filled in here, since no rules file names a die a game is
## known by.
const NOTATIONS := "1d20+5, 2d20kh1+5, 8d6, 20d6>=3, 1d100, 4dF"
## How far a line may come in over the one before, when it says ([constant Manuscript.OVER]): less than half a second is heard as
## one voice handing straight on to the next.
const OVER_LEAST := 0.5
const OVER_MOST := 3.0
## The most words said with nothing shown before the game master is told to show something ([method _running]), and the least
## share of that a stretch must have shown to be handed in ([method _submit]): pictures break up the talk, and the viewer sees the
## story through them.
const PICTURE_EVERY := 100
const PICTURES_LEAST := 0.6
## How many words of a stretch of play go with one throw of the dice, at most: a stretch with fewer throws than its words call for
## is sent back once ([method _submit]) - a game is played by rolling, and a story told with no dice is no game.
const ROLL_WORDS := 70
## The most lines in one call: a scene is said in stretches, each answered with how long it has run.
const LINES_MOST := 40
## How much of what has been said a player is told, in words (the rest is long ago, and the cost of a question grows with it).
const HEARD_MOST := 1500
## How long a player has to answer, in ms: past it, they said nothing.
const ANSWER_MS := 180000
## The person at the table a call names.
const WHO := {"type": "string"}

## `picture`'s words take the angles, poses and effects; on a model's board (`diorama`) the board is the map, a place is a name on
## it, and several figures go together.
const TOOLS := {
	"say": {"args": {"lines": {"type": "array", "items": {"type": "object", "properties": {
			"who": WHO, "says": {"type": "string"}, "over": {}, "together": {"type": "boolean"}, "chapter": {"type": "string"}},
			"required": ["who", "says"]}}},
		"required": ["lines"], "writes": "scene", "by": "_say"},
	"delivery": {"args": {"terms": {"type": "string"}}, "required": ["terms"], "writes": "nothing", "by": "_delivery"},
	"roll": {"args": {"who": WHO, "dice": {"type": "string"}, "why": {"type": "string"}, "needs": {"type": "string"},
			"hidden": {"type": "boolean"}, "watch": {"type": "boolean"}},
		"required": ["who", "dice", "why", "needs"], "writes": "scene", "by": "_roll"},
	"change": {"args": {"who": {"type": "string"}, "field": {"type": "string"}, "by": {"type": "number"}, "to": {},
			"add": {}, "remove": {}, "why": {"type": "string"}},
		"required": ["who", "field"], "writes": "scene", "by": "_change"},
	"map": {"args": {"name": {"type": "string"}, "looks": {"type": "string"},
			"size": {"type": "array", "items": {"type": "number"}}, "grid": {"type": "boolean"}, "unit": {"type": "string"}},
		"required": ["name", "looks"], "writes": "scene", "by": "_map", "when": "_on_map"},
	"place": {"args": {"figure": {"type": "string"}, "at": {"type": "array", "items": {"type": "number"}},
			"looks": {"type": "string"}, "height": {"type": "number"}, "owner": {"type": "string"}},
		"required": ["figure", "at", "looks", "height"], "writes": "scene", "by": "_place", "when": "_on_map"},
	"place_on_board": {"tool": "place", "args": {"figure": {"type": "string"}, "at": {}, "looks": {"type": "string"},
			"height": {"type": "number"}, "owner": {"type": "string"}},
		"required": ["figure", "at", "looks", "height"], "writes": "scene", "by": "_place", "when": "_on_board"},
	"move": {"args": {"figure": {"type": "string"}, "to": {"type": "array", "items": {"type": "number"}}},
		"required": ["figure", "to"], "writes": "scene", "by": "_move", "when": "_on_map"},
	"move_on_board": {"tool": "move", "args": {"figure": {"type": "string"},
			"figures": {"type": "array", "items": {"type": "string"}}, "to": {}, "watch": {"type": "boolean"}},
		"required": ["to"], "writes": "scene", "by": "_move", "when": "_on_board"},
	"fall": {"args": {"figure": {"type": "string"}}, "required": ["figure"], "writes": "scene", "by": "_fall"},
	"rise": {"args": {"figure": {"type": "string"}}, "required": ["figure"], "writes": "scene", "by": "_rise"},
	"remove": {"args": {"figure": {"type": "string"}}, "required": ["figure"], "writes": "scene", "by": "_remove"},
	"reveal": {"args": {"name": {"type": "string"}, "looks": {"type": "string"}}, "required": ["name", "looks"],
		"writes": "scene", "by": "_reveal"},
	"state": {"writes": "nothing", "by": "_state"},
	"picture": {"args": {
			"set": {"type": "string"},
			"looks": {"type": "string"},
			"air": {"type": "string", "enum": "{air_names}"},
			"angle": {"type": "string", "enum": "{angle_names}"},
			"where": {"type": "string", "enum": CutoutPages.WHERE},
			"cast": {"type": "array", "items": {"type": "object", "properties": {
				"who": {"type": "string"}, "pose": {"type": "string"}, "thing": {"type": "string"}, "looks": {"type": "string"},
				"height": {"type": "number"}, "facing": {"type": "string", "enum": ["left", "right"]},
				"depth": {"type": "string", "enum": CutoutPages.DEPTHS}, "view": {"type": "string", "enum": "{view_names}"},
				"shadow": {"type": "boolean"}}}},
			"close": {"type": "string"},
			"shot": {"type": "string", "enum": "{shot_names}"},
			"fx": {"type": "array", "items": {"type": "string"}},
			"name": {"type": "string"}},
		"required": ["set", "cast"], "writes": "scene", "by": "_picture"},
	"board": {"writes": "scene", "by": "_board"},
	"ask": {"args": {"who": WHO, "what": {"type": "string"}}, "required": ["who", "what"], "writes": "scene", "by": "_ask"},
	"ask_table": {"args": {"what": {"type": "string"}}, "required": ["what"], "writes": "scene", "by": "_ask_table"},
	"end_scene": {"args": {"chapter": {"type": "string"}}, "writes": "job", "by": "_end_scene"},
	"game_over": {"args": {"how": {"type": "string"}, "chapter": {"type": "string"}}, "required": ["how"], "writes": "job",
		"by": "_end_game"},
}

## The episode this is a scene of, the scene ("intro", "close", or a number).
var episode: TableEpisode
var step := ""
var plan := {}
var prep := {}
## Everyone at the table, the game master first. The names are the show's voices.
var people: PackedStringArray = PackedStringArray()
var ledger: Ledger
var dir := ""
## What was said in the scenes before this one, with names ([method heard]).
var said_before := ""
## Who plays the players, and at what: `{backend, model, effort}` - the writer's own.
var players := {}
var seed_value := 0
## The items of the script, in order: `{who, says, over, together}`, `{mark, id}`, `{chapter}`.
var items: Array = []
var submitted := false
var game_over := false
## A test's seam: answers a question in place of an agent, `(who, question) -> String`.
var asker: Callable = Callable()
## How long this scene is meant to run, in words said (the rules tell it).
var words_aim := Vector2i(400, 1000)
## The most words said with nothing shown before the game master is told to show something: the plan's pace
## ([method TablePrompts.picture_words]), else [constant PICTURE_EVERY].
var picture_every := PICTURE_EVERY
## The model's board this game is played on ([ModeledLand]), or {} for maps laid as it goes.
var diorama := {}

var _asked := {}          # a person -> [{q, a}] in this scene
var _jobs := 0
var _diceless_told := false
var _pictures_told := false


func _init(ep: TableEpisode, scene: String, plan_data: Dictionary, prep_data: Dictionary, cast: PackedStringArray,
	start: Ledger, job_dir: String, before: String) -> void:
	episode = ep
	step = scene
	plan = plan_data
	prep = prep_data
	people = cast
	ledger = start
	dir = job_dir
	said_before = before
	seed_value = ep.seed if ep != null else 0
	DirAccess.make_dir_recursive_absolute(dir)
	clear_run(dir)


func release() -> void:
	_released = true


func instructions() -> String:
	return say("instructions")


func _words() -> Dictionary:
	return {"people": ", ".join(people), "angles": Registry.told(CutoutWords.ANGLES), "poses": CutoutWords.told(),
		"effects": Registry.told(CutoutWords.EFFECTS), "angle_names": CutoutWords.ANGLES.keys(), "notations": NOTATIONS,
		"views": CutoutWords.views_told(), "view_names": FigureBody.VIEWS.keys(), "shots": Registry.told(CutoutWords.SHOTS),
		"shot_names": CutoutWords.SHOTS.keys(), "airs": Registry.told(CutoutWords.AIRS), "air_names": CutoutWords.AIRS.keys(),
		"held": _held_told(), "most": PoseMaker.asked_most()}


# What each character the night knows - one with a sheet, or drawn already - has drawings of, a line each: "Name: pose, pose".
func _held_told() -> String:
	var names := PackedStringArray(ledger.sheets.keys()) if ledger != null else PackedStringArray()
	for n: Variant in ledger.pages.drawn if ledger != null else {}:
		if not bool((ledger.pages.drawn[n] as Dictionary).get("thing", false)) and not names.has(String(n)):
			names.append(String(n))
	var out := PackedStringArray()
	for n: String in names:
		out.append("%s: %s" % [n, ", ".join(PoseMaker.kit_poses(n))])
	return "\n".join(out)


func _on_map() -> bool:
	return diorama.is_empty()


func _on_board() -> bool:
	return not diorama.is_empty()


## The deliveries the note sets aside, as its plan tells them ([method TablePrompts.told_deliveries]).
func _set_aside() -> Array:
	return DeliveryBank.set_aside_in(String(plan.get("deliveries_told", "")))


func _refuse(_name: String) -> Dictionary:
	if _released or submitted:
		return {"text": reply("closed"), "error": true}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"text": reply("no_tool", {"name": name}), "error": true}


func _delivery(args: Dictionary) -> Dictionary:
	return {"text": DeliveryBank.explained(String(args.get("terms", "")), _set_aside())}


func _roll(args: Dictionary) -> Dictionary:
	var needs: Variant = args.get("needs")
	var need := str(int(needs)) if needs is float or needs is int else str(needs) if needs != null else ""
	if need.strip_edges().is_empty():
		return {"text": reply("needs"), "error": true}
	# ...the thrower's turn first, where the throw can be made at all
	if bool(RollNotation.needs_of(need)["ok"]) and bool(RollNotation.roll(String(args.get("dice", "")), 0)["ok"]):
		_turn(_person(args.get("who", "")))
	var thrown := ledger.roll(_person(args.get("who", "")), String(args.get("dice", "")), String(args.get("why", "")),
		seed_value, bool(args.get("hidden", false)), need)
	if bool(thrown.get("ok", false)) and args.has("watch"):
		(thrown["event"] as Dictionary)["watch"] = args["watch"] == true
	return _did(thrown, "roll")


func _change(args: Dictionary) -> Dictionary:
	return _did(ledger.change(String(args.get("who", "")), String(args.get("field", "")), _how_changed(args),
		String(args.get("why", ""))))


func _map(args: Dictionary) -> Dictionary:
	var size: Array = args.get("size", [20, 14]) if args.get("size") is Array else [20, 14]
	return _did(ledger.map_down(String(args.get("name", "")), String(args.get("looks", "")), size,
		bool(args.get("grid", true)), String(args.get("unit", ""))), "map")


func _place(args: Dictionary) -> Dictionary:
	var at := _where(args.get("at"), String(args.get("figure", "")))
	if at.is_empty():
		return {"text": _nowhere(args.get("at")), "error": true}
	var h: Variant = args.get("height", 0.0)
	return _did(ledger.place(String(args.get("figure", "")), at, String(args.get("looks", "")),
		_owner(args.get("owner", "")), float(h) if h is float or h is int else 0.0), "place")


func _board() -> Dictionary:
	return _did(ledger.to_board(), "board")


func _picture(args: Dictionary) -> Dictionary:
	# ...a character in a pose its bank holds, free; in another pose of the vocabulary while it has asked for fewer new drawings
	# this episode than the starter allows ([method PoseMaker.asked_most]), each painted after; else nothing is shown
	for c: Variant in args.get("cast", []) if args.get("cast") is Array else []:
		if not (c is Dictionary) or (c as Dictionary).has("thing") or not (c as Dictionary).has("pose"):
			continue
		var who := String((c as Dictionary).get("who", ""))
		var kit := PoseMaker.kit_poses(who)
		var key := CutoutWords.key_of(String((c as Dictionary)["pose"]))
		if key.is_empty() or not PoseMaker.vocabulary().has(key):
			return {"text": reply("no_pose", {"pose": String((c as Dictionary)["pose"]),
				"poses": ", ".join(PoseMaker.vocabulary())}), "error": true}
		var asked := _asked_new(who, kit)
		if not kit.has(key) and not asked.has(key) and asked.size() >= PoseMaker.asked_most():
			return {"text": reply("no_new_pose", {"name": who, "pose": key, "poses": ", ".join(kit),
				"asked": ", ".join(asked), "most": PoseMaker.asked_most()}), "error": true}
	return _did(ledger.page(args), "picture")


# The poses [param who] has been shown in this episode that are not among [param kit] (what its bank holds): the new drawings it
# has asked for, each once.
func _asked_new(who: String, kit: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for e: Variant in ledger.events:
		if String((e as Dictionary).get("kind", "")) != "picture":
			continue
		for m: Variant in (e as Dictionary).get("cast", []) if (e as Dictionary).get("cast") is Array else []:
			var pose := String((m as Dictionary).get("pose", ""))
			if String((m as Dictionary).get("who", "")).to_lower() == who.to_lower() and not pose.is_empty() \
					and not kit.has(pose) and not out.has(pose):
				out.append(pose)
	return out


func _fall(args: Dictionary) -> Dictionary:
	return _did(ledger.figure_state("fall", String(args.get("figure", ""))), "fall")


func _rise(args: Dictionary) -> Dictionary:
	return _did(ledger.figure_state("rise", String(args.get("figure", ""))), "rise")


func _remove(args: Dictionary) -> Dictionary:
	return _did(ledger.figure_state("remove", String(args.get("figure", ""))), "remove")


func _reveal(args: Dictionary) -> Dictionary:
	return _did(ledger.reveal(String(args.get("name", "")), String(args.get("looks", ""))), "reveal")


func _state() -> Dictionary:
	return {"text": ledger.describe() + "\n\n" + _running()}


func _end_scene(args: Dictionary) -> Dictionary:
	return _submit(String(args.get("chapter", "")))


func _end_game(args: Dictionary) -> Dictionary:
	return _submit(String(args.get("chapter", "")), true, String(args.get("how", "")))


## An answer that happened, its mark put in the script at this point when a viewer sees it ([Moves], `names` "event").
func _did(got: Dictionary, mark := "") -> Dictionary:
	if not bool(got.get("ok", false)):
		return {"text": String(got.get("words", "no")), "error": true}
	var e: Dictionary = got["event"]
	if not mark.is_empty():
		items.append({"mark": mark, "id": int(e["id"])})
	var text := String(got["words"])
	if String(e.get("kind", "")) == "roll":
		text = reply("thrown", {"who": String(e["who"]), "words": text, "hidden": bool(e.get("hidden", false))})
	return {"text": text}


## The turn passes to [param who], its mark here: nothing where it is theirs already.
func _turn(who: String) -> void:
	var got := ledger.turn_to(who)
	if bool(got.get("ok", false)):
		items.append({"mark": "turn", "id": int((got["event"] as Dictionary)["id"])})


## Where [param v] says on the map: [x, y], or on a model's board a place's name, a little apart from whatever already stands
## there.
func _where(v: Variant, figure: String) -> Array:
	if v is Array:
		return v
	if diorama.is_empty() or not (v is String):
		return []
	var at := LandKind.place_at(diorama, String(v))
	if at.is_empty():
		return []
	# ...a few figures sent to one place stand round it, as a hand sets them down
	var k := 0
	for name: Variant in ledger.figures:
		if String(name) != figure and ledger.distance((ledger.figures[name] as Dictionary)["at"], at) < 6.0:
			k += 1
	var a := float(k) * 2.4
	var r := 0.0 if k == 0 else 3.2 + float(k) * 0.35
	return [clampf(float(at[0]) + cos(a) * r, 0.0, PlayedKind.of("board").land.size.x),
		clampf(float(at[1]) + sin(a) * r, 0.0, PlayedKind.of("board").land.size.y)]


func _nowhere(v: Variant) -> String:
	if diorama.is_empty():
		return reply("on_the_map")
	var names := PackedStringArray()
	for p: Variant in diorama.get("places", []):
		names.append(String((p as Dictionary)["name"]))
	return reply("no_place", {"name": String(v), "places": ", ".join(names)})


## One figure moved, or several together (`figures`), each its own move.
func _move(args: Dictionary) -> Dictionary:
	var names: Array = []
	if args.get("figures") is Array:
		names = args["figures"]
	if not String(args.get("figure", "")).is_empty():
		names.push_front(String(args["figure"]))
	if names.is_empty():
		return {"text": reply("no_figure"), "error": true}
	var said := PackedStringArray()
	for n: Variant in names:
		var to := _where(args.get("to"), String(n))
		if to.is_empty():
			return {"text": _nowhere(args.get("to")), "error": true}
		var moved := ledger.move(String(n), to)
		if bool(moved.get("ok", false)) and args.get("watch") == true:
			(moved["event"] as Dictionary)["watch"] = true
		var got := _did(moved, "move")
		if bool(got.get("error", false)):
			return got if said.is_empty() else {"text": reply("then", {"moved": "; ".join(said), "wrong": String(got["text"])}),
				"error": true}
		said.append(String(got["text"]))
	return {"text": "; ".join(said)}


func _how_changed(args: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in ["by", "to", "add", "remove"]:
		if args.has(k):
			out[k] = args[k]
	return out


func _at(v: Variant) -> Array:
	return v if v is Array else []


## The name of someone at the table as this table spells it, whoever asked; or as it was given, for the ledger to answer.
func _person(v: Variant) -> String:
	var s := String(v).strip_edges()
	for p in people:
		if p.to_lower() == s.to_lower():
			return p
	return s


func _owner(v: Variant) -> String:
	return _person(v) if not String(v).is_empty() else ""


func _say(args: Dictionary) -> Dictionary:
	var lines: Array = args.get("lines", []) if args.get("lines") is Array else []
	if lines.is_empty():
		return {"text": reply("no_lines"), "error": true}
	if lines.size() > LINES_MOST:
		return {"text": reply("too_many", {"count": lines.size(), "most": LINES_MOST}), "error": true}
	var taken: Array = []
	for l: Variant in lines:
		if not (l is Dictionary):
			return {"text": reply("not_a_line"), "error": true}
		var who := _person((l as Dictionary).get("who", ""))
		if not people.has(who):
			return {"text": reply("nobody", {"name": String((l as Dictionary).get("who", "")), "people": ", ".join(people)}),
				"error": true}
		var said := _spoken(String((l as Dictionary).get("says", "")))
		if said.is_empty():
			return {"text": reply("wordless", {"who": who}), "error": true}
		var item := {"who": who, "says": said}
		var over: Variant = (l as Dictionary).get("over")
		if over is bool and over:
			item["over"] = 0.0
		elif (over is float or over is int) and float(over) > 0.0:
			item["over"] = clampf(float(over), OVER_LEAST, OVER_MOST)
		if (l as Dictionary).get("together") == true:
			item["together"] = true
		var named := String((l as Dictionary).get("chapter", "")).strip_edges()
		if not named.is_empty():
			taken.append({"chapter": " ".join(named.split("\n", false))})
		taken.append(item)
	items.append_array(taken)
	return {"text": _running()}


## What a person can say: words and the voice's own marks. A stage direction or bracket is nothing a voice can read ([method
## TableProducer.clean_spoken]); a change of speaker is the line's own.
static func _spoken(text: String) -> String:
	var t := TableProducer.clean_spoken(text)
	t = Manuscript._rx(Manuscript.SPEAKER).sub(t, "", true)
	for bad: Variant in ["<!-- speaker", "<!-- table"]:
		if t.contains(bad):
			t = Manuscript._rx("<!--\\s*(?:speaker|table)\\s*:[^>]*-->").sub(t, "", true)
	return t.strip_edges()


## How long the scene has run, in words and in what they come to.
func _running() -> String:
	var n := words_said(items)
	var rolled := 0
	for it: Variant in items:
		if String((it as Dictionary).get("mark", "")) == "roll":
			rolled += 1
	var bare := _words_unshown()
	return reply("running", {"words": n, "minutes": roundi(float(n) * Manuscript.SAID_WORD / 60.0), "rolls": rolled,
		"pictures": _pictures(), "lo": words_aim.x, "hi": words_aim.y, "bare": bare, "unshown": bare >= picture_every})


## How many pages this stretch has shown.
func _pictures() -> int:
	var n := 0
	for it: Variant in items:
		if String((it as Dictionary).get("mark", "")) == "picture":
			n += 1
	return n


## How many words have been said since the last thing a viewer was shown: a page, or figures walking.
func _words_unshown() -> int:
	var n := 0
	for i in range(items.size() - 1, -1, -1):
		var d: Dictionary = items[i]
		if String(d.get("mark", "")) in ["picture", "move"]:
			break
		if d.has("says"):
			n += String(d["says"]).split(" ", false).size()
	return n


static func words_said(list: Array) -> int:
	var n := 0
	for it: Variant in list:
		if (it as Dictionary).has("says"):
			n += String((it as Dictionary)["says"]).split(" ", false).size()
	return n


# --- the players ----------------------------------------------------------------------------------------------------------------

func _ask(args: Dictionary) -> Dictionary:
	var who := _person(args.get("who", ""))
	if not _is_player(who):
		return {"text": reply("no_player", {"name": String(args.get("who", "")), "players": ", ".join(people.slice(1))}),
			"error": true}
	var q := String(args.get("what", "")).strip_edges()
	if q.is_empty():
		return {"text": reply("no_what"), "error": true}
	_turn(who)
	var a: String = await _answer_of(who, q)
	return {"text": "%s: %s" % [who, a]}


func _ask_table(args: Dictionary) -> Dictionary:
	var q := String(args.get("what", "")).strip_edges()
	if q.is_empty():
		return {"text": reply("no_what"), "error": true}
	# all at once, each on their own: started together, waited for in turn
	var jobs := {}
	for who in people.slice(1):
		if not asker.is_valid():
			jobs[who] = _start_answer(who, q)
	var out := PackedStringArray()
	for who in people.slice(1):
		var a: String = String(asker.call(who, q)) if asker.is_valid() else await _wait_answer(String(jobs[who]), who, q)
		out.append("%s: %s" % [who, a])
	return {"text": "\n".join(out)}


func _is_player(who: String) -> bool:
	return people.has(who) and who != people[0]


func _answer_of(who: String, q: String) -> String:
	if asker.is_valid():
		var a := String(asker.call(who, q))
		_remember(who, q, a)
		return a
	return await _wait_answer(_start_answer(who, q), who, q)


func _start_answer(who: String, q: String) -> String:
	_jobs += 1
	var sheet: Dictionary = (ledger.sheets.get(who, {}) as Dictionary)
	var p := TablePrompts.game_player(String(plan.get("_show_title", "")), String(plan.get("_brief", "")), plan, who, people,
		sheet, _want_of(who), heard(who), _asked.get(who, []), q, _prepared(who, "character"))
	var ask_dir := dir.path_join("ask_%03d" % _jobs)
	DirAccess.make_dir_recursive_absolute(ask_dir)
	return AgentJobs.submit({"kind": "text", "slot": "aside", "backend": String(players.get("backend", "claude")), "tier": "best",
		"dir": ask_dir,
		"system": String(p["system"]), "prompt": String(p["prompt"]), "label": "table ask %s" % who,
		"model": String(players.get("model", "")), "effort": String(players.get("effort", ""))})


func _wait_answer(id: String, who: String, q: String) -> String:
	if id.is_empty():
		return reply("no_agents")
	var began := Time.get_ticks_msec()
	while AgentJobs.state(id) in ["queued", "running"]:
		if _released or Time.get_ticks_msec() - began > ANSWER_MS:
			AgentJobs.cancel(id)
			return reply("silent")
		await TablePreview._tree().process_frame
	var res := AgentJobs.result(id)
	AgentJobs.forget(id)
	var a := String(res.get("text", "")).strip_edges()
	if a.is_empty():
		a = reply("silent")
	_remember(who, q, a)
	return a


func _remember(who: String, q: String, a: String) -> void:
	if not _asked.has(who):
		_asked[who] = []
	(_asked[who] as Array).append({"q": q, "a": a})


func _want_of(who: String) -> String:
	return _prepared(who, "wants")


## What the preparation wrote of [param who] under [param key], found by the person as the table spells them.
func _prepared(who: String, key: String) -> String:
	var got: Variant = GamePrepTools._named(prep.get("people", {}) as Dictionary, who) if prep.get("people") is Dictionary \
		else null
	return String((got as Dictionary).get(key, "")) if got is Dictionary else ""


## What has been said aloud, as [param who] heard it: names on the lines, a hidden roll no number, the last [constant HEARD_MOST]
## words.
func heard(_who := "") -> String:
	var text := said_before
	var here := transcript(items, ledger.events)
	if not here.is_empty():
		text = (text + "\n" + here).strip_edges()
	var words := text.split(" ", false)
	if words.size() > HEARD_MOST:
		text = "... " + " ".join(words.slice(words.size() - HEARD_MOST))
	return text


## A script as it was heard: each line with its speaker, each roll as what the table saw land ([param events]: the rolls by their
## ids).
static func transcript(list: Array, events: Array) -> String:
	var by_id := {}
	for e: Variant in events:
		by_id[int((e as Dictionary).get("id", 0))] = e
	var out := PackedStringArray()
	for d: Dictionary in list:
		if d.has("says"):
			out.append("%s: %s" % [String(d["who"]), String(d["says"])])
		elif String(d.get("mark", "")) == "roll":
			var e: Dictionary = by_id.get(int(d["id"]), {})
			out.append(Rules.say(RULES + ".heard_roll", {"who": String(e.get("who", "")), "words": String(e.get("words", "")),
				"hidden": bool(e.get("hidden", false))}))
	return "\n".join(out)


# --- handing it in --------------------------------------------------------------------------------------------------------------

## Hand the scene in, named [param chapter] if a name is given (the first thing in it, so it names the stretch); [param ending]:
## the game is over, [param how].
func _submit(chapter := "", ending := false, how := "") -> Dictionary:
	if words_said(items) < 1:
		return {"text": reply("nothing_said"), "error": true}
	if not items.is_empty() and String((items.back() as Dictionary).get("mark", "")) == "roll":
		return {"text": reply("unanswered"), "error": true}
	var rolls_wanted := maxi(1, floori(float(words_said(items)) / float(ROLL_WORDS)))
	if not ending and step.is_valid_int() and not _diceless_told and _rolls() < rolls_wanted:
		_diceless_told = true
		return {"text": reply("diceless", {"rolls": _rolls(), "words": words_said(items), "wanted": rolls_wanted}), "error": true}
	var wanted := floori(float(words_said(items)) / float(maxi(picture_every, 1)) * PICTURES_LEAST)
	if not _pictures_told and _pictures() < wanted:
		_pictures_told = true
		return {"text": reply("unpictured", {"pictures": _pictures(), "words": words_said(items), "wanted": wanted}),
			"error": true}
	if ending:
		ledger.end_game(how)
		game_over = true
	var named := " ".join(chapter.strip_edges().split("\n", false))
	if not named.is_empty():
		if (items[0] as Dictionary).has("chapter"):
			items[0] = {"chapter": named}
		else:
			items.push_front({"chapter": named})
	submitted = true
	var path := dir.path_join(SUBMISSION)
	if not Files.write_text(path,
		JSON.stringify({"text": compose(items, people), "items": items, "events": ledger.events, "over": game_over})).is_empty():
		return {"text": reply("unwritten"), "error": true}
	return {"text": reply("handed_in")}


## How many throws this stretch has made.
func _rolls() -> int:
	var n := 0
	for it: Variant in items:
		if String((it as Dictionary).get("mark", "")) == "roll":
			n += 1
	return n


## The scene as a script ([MarkedScript]): each line under its speaker's cue, an overlap's mark after the cue, each thing a viewer
## sees as its own-line mark, in order. The game master speaks as the reader ([constant Manuscript.NARRATOR]), since the show's
## first voice is its voice.
static func compose(list: Array, cast: PackedStringArray) -> String:
	var out := PackedStringArray()
	var last := ""
	var gm := cast[0] if not cast.is_empty() else ""
	for d: Dictionary in list:
		if d.has("chapter"):
			out.append("<!-- chapter: %s -->" % String(d["chapter"]))
		elif d.has("mark"):
			out.append("<!-- table: %s %d -->" % [String(d["mark"]), int(d["id"])])
		else:
			var who := String(d["who"])
			var cue := Manuscript.NARRATOR if who == gm else who
			var lines := PackedStringArray()
			if cue != last or d.has("over") or d.has("together"):
				lines.append("<!-- speaker: %s -->" % cue)
			last = cue
			if d.has("together"):
				lines.append("<!-- together -->")
			elif d.has("over"):
				var by := float(d["over"])
				lines.append("<!-- over -->" if by <= 0.0 else "<!-- over: %s -->" % String.num(by, 2))
			lines.append(String(d["says"]))
			out.append("\n".join(lines))
	return "\n\n".join(out)
