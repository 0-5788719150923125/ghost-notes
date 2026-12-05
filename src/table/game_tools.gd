extends AgentToolset
class_name GameTools

## GameTools - the table, live (next/tabletop.md): what the game master has while it runs one scene of a game really being played.
## Served as tools ([AgentTools]) like the set dresser's.
##
## The scene is written by the calls, in order, and the tools write the script ([method compose]):
##
##   say       lines, in batches: who, their words, whether they come in over the last line or together with it. Said is said.
##   roll dice thrown from where a person sits, what they must come to fixed first: the number comes back then, from the seed
##   ([GameLedger], [DiceNotation]),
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
## Where the table has a model's board ([member diorama], [GameDiorama]) it is the map: a figure is set at a place by its name or
## at centimeters, several go together in one move, and no other map is laid. A turn passes ([method GameLedger.turn_to]) to a
## player asked and to whoever throws, its mark where it happens, so the view goes round to them ([Cameras] `seat`).
##
## No game is named here: dice, fields, a board, a table of people. The rules are the brief's and the game master's.

const SUBMITTED := "submitted.json"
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
const WHO := {"type": "string", "description": "the person at the table: {people}"}

## `picture` is what the game master is told it is (next/tabletop.md), the angles, poses and effects filled in; on a model's board
## (`diorama`) the board is the map, a place is a name on it, and several figures go together.
const TOOLS := {
	"say": {"label": "Say", "blurb": "Lines said at the table, in order, each by one person. A line is only ever words a person says aloud. `over`: it comes in on the last line's last words, which are lost under it (true, or the seconds of overlap, at least half a second). `together`: it comes in with the last line, as a table reacts as one. Answered with how long the scene has run.",
		"args": {"lines": {"type": "array", "items": {"type": "object", "properties": {
			"who": WHO, "says": {"type": "string"}, "over": {"description": "true, or seconds"},
				"together": {"type": "boolean"},
				"chapter": {"type": "string", "description": "this line begins a chapter of the video, named so"}},
			"required": ["who", "says"]}}},
		"required": ["lines"], "writes": "scene", "by": "_say"},
	"delivery": {"label": "Delivery", "blurb": "Check how a line would be said before you write it: `terms`, what a [words]{terms} or <!-- delivery: terms --> mark would say. Answered with what each term does to the voice, and any word no delivery knows or that is set aside here. Nothing is said or written.",
		"args": {"terms": {"type": "string"}}, "required": ["terms"], "writes": "nothing", "by": "_delivery"},
	"roll": {"label": "Roll", "blurb": "Dice thrown onto the table, now, by the person named, from where they sit. Answered with what came up and, when it needed something, whether it made it: that stands, and nothing rolls it again. Say what the roll is for and who throws it BEFORE you know the result. Written as players write it: 1d20+5, 2d20kh1+5, 8d6, 20d6>=3, 1d100, 4dF.",
		"args": {"who": WHO, "dice": {"type": "string"}, "why": {"type": "string"},
			"needs": {"type": "string", "description": "what it must come to, decided now, before it lands, from what is happening: a number it must reach (15), a comparison (<=40 for a game rolled under, >=3 for counted successes), or none when nothing is to be reached (an amount, an order of turns, a table to read). Never changed after."},
			"hidden": {"type": "boolean",
				"description": "thrown behind a screen: the table sees and hears it land, and only the thrower knows"},
			"watch": {"type": "boolean", "description": "whether the view comes back from the pictures to the table to watch it land: every throw is watched unless this is false - false for a small one"}},
		"required": ["who", "dice", "why", "needs"], "writes": "scene", "by": "_roll"},
	"change": {"label": "Change", "blurb": "Write on a sheet: a field `by` a number, `to` a value, or `add` / `remove` from a list. Fields are named by you: the game's own. Answered with what it was and what it is.",
		"args": {"who": {"type": "string"}, "field": {"type": "string"}, "by": {"type": "number"}, "to": {},
			"add": {}, "remove": {}, "why": {"type": "string"}},
		"required": ["who", "field"], "writes": "scene", "by": "_change"},
	"map": {"label": "Map", "blurb": "Lay another map on the table. Whatever stood on the last comes off. `looks`: what it shows, from directly above, for the painter - any place at all, prepared or not. `size`: [across, down] in squares. `grid` false for a game measured with a tape, and `unit` what it measures in.",
		"args": {"name": {"type": "string"}, "looks": {"type": "string"},
			"size": {"type": "array", "items": {"type": "number"}}, "grid": {"type": "boolean"}, "unit": {"type": "string"}},
		"required": ["name", "looks"], "writes": "scene", "by": "_map", "when": "_on_map"},
	"place": {"label": "Place", "blurb": "Set a figure on the map. `looks`: what it shows, for the painter. `owner`: the person who plays it, if anyone. `at`: [x, y], (0, 0) the map's far left.",
		"args": {"figure": {"type": "string"}, "at": {"type": "array", "items": {"type": "number"}},
			"looks": {"type": "string"}, "owner": {"type": "string"}},
		"required": ["figure", "at", "looks"], "writes": "scene", "by": "_place", "when": "_on_map"},
	"place_on_board": {"label": "Place", "tool": "place", "blurb": "Set a figure on the board. `at`: a place's name, or [x, z] in centimeters from the board's far left. `looks`: what the figure is, for the one who models it. `owner`: the person who plays it, if anyone.",
		"args": {"figure": {"type": "string"}, "at": {"description": "a place's name, or [x, z]"},
			"looks": {"type": "string"}, "owner": {"type": "string"}},
		"required": ["figure", "at", "looks"], "writes": "scene", "by": "_place", "when": "_on_board"},
	"move": {"label": "Move", "blurb": "Take a figure to another place on the map. Answered with how far, for you to judge.",
		"args": {"figure": {"type": "string"}, "to": {"type": "array", "items": {"type": "number"}}},
		"required": ["figure", "to"], "writes": "scene", "by": "_move", "when": "_on_map"},
	"move_on_board": {"label": "Move", "tool": "move", "blurb": "Figures walk across the board to somewhere else: the view goes down beside them as they go, so say what they pass while they walk. `to`: a place's name, or [x, z] in centimeters. `figures`: several who go together. Answered with how far, for you to judge.",
		"args": {"figure": {"type": "string"}, "figures": {"type": "array", "items": {"type": "string"}},
			"to": {"description": "a place's name, or [x, z]"},
			"watch": {"type": "boolean", "description": "the view comes back from the pages to walk with them"}},
		"required": ["to"], "writes": "scene", "by": "_move", "when": "_on_board"},
	"fall": {"label": "Fall", "blurb": "Lay a figure flat where it stands: down, not gone.",
		"args": {"figure": {"type": "string"}}, "required": ["figure"], "writes": "scene", "by": "_fall"},
	"rise": {"label": "Rise", "blurb": "Stand a fallen figure up.",
		"args": {"figure": {"type": "string"}}, "required": ["figure"], "writes": "scene", "by": "_rise"},
	"remove": {"label": "Remove", "blurb": "Take a figure off the map.",
		"args": {"figure": {"type": "string"}}, "required": ["figure"], "writes": "scene", "by": "_remove"},
	"reveal": {"label": "Reveal", "blurb": "Hold a picture up for the table: what you hand across to show them. Painted later from `looks`. Few, and only what is worth a viewer's looking at.",
		"args": {"name": {"type": "string"}, "looks": {"type": "string"}}, "required": ["name", "looks"], "writes": "scene",
		"by": "_reveal"},
	"state": {"label": "State", "blurb": "Everything as it stands: every sheet, the map, where each figure is.",
		"writes": "nothing",
		"by": "_state"},
	"picture": {"label": "Picture", "blurb": "A picture of tonight's story, shown full frame: a SET (the place, painted once, empty) seen from one of its ANGLES, with its CAST standing in it - a scene, as a television cartoon shows one. It stays until the next picture, or until you go back to the table (`board`, or `watch` on a roll or a move). While it is up the talk is covered by itself: the camera goes close on whoever in the cast is speaking, their mouth moving with their words, and back to the whole scene. So a new picture only when the scene changes: they go somewhere else, someone arrives or leaves, someone does something worth seeing (their pose), or `close` brings the camera onto a thing that matters or onto someone at the moment that is theirs - a person you play, close, moves their mouth with your words. Each character keeps their looks and only their pose changes; most of the time it is `stand`. Someone or something is drawn from `looks` the first time; after that, by name alone. Open a scene on its wide angle and keep to it; another angle is for when the scene moves to another part of its set.\n\nANGLES:\n{angles}\n\nPOSES:\n{poses}\n\nEFFECTS (`fx`), only for the moment that turns the night:\n{effects}",
		"args": {
			"set": {"type": "string",
				"description": "the place this picture is in, by its name: the same name is the same painted place"},
			"looks": {"type": "string",
				"description": "only the first time a set is named: the place itself, EMPTY of people, as a painter is told it"},
			"angle": {"type": "string", "enum": "{angle_names}",
				"description": "which view of the set this picture is seen from (wide where unsaid)"},
			"where": {"type": "string", "enum": GameLedger.WHERE, "description": "which part of the set this picture is in (the curtain at the back is at the right, say): kept from the last picture on this set where unsaid"},
			"cast": {"type": "array", "description": "who and what is in the picture, LEFT TO RIGHT",
				"items": {"type": "object", "properties": {
				"who": {"type": "string", "description": "a character, by the one name the game uses"},
				"pose": {"type": "string", "description": "one of the poses, or a few words of your own for one they lack"},
				"thing": {"type": "string", "description": "in place of who: an object that matters, by name"},
				"looks": {"type": "string", "description": "only the first time someone or something is drawn tonight: what they look like, for the painter"},
				"height": {"type": "number", "description": "with looks: how tall they stand, or the thing is, in centimeters"},
				"facing": {"type": "string", "enum": ["left", "right"]},
				"depth": {"type": "string", "enum": GameLedger.DEPTHS}}}},
			"close": {"type": "string", "description": "who or what in the cast the camera is close on: a thing that matters, or someone at the moment that is theirs"},
			"fx": {"type": "array", "items": {"type": "string"}, "description": "effects marking this moment, from the list"},
			"name": {"type": "string", "description": "this moment, in a few words"}},
		"required": ["set", "cast"], "writes": "scene", "by": "_picture"},
	"board": {"label": "Board", "blurb": "Take the view from the pages back to the table, to watch what happens on it now: the board, the figures, the dice. Only when it is worth watching - the next page takes the view again.",
		"writes": "scene", "by": "_board"},
	"ask": {"label": "Ask", "blurb": "Ask a player something, or what they do: they answer as themselves, knowing only what they know. You may not decide it for them. What they say and do, they say and do.",
		"args": {"who": WHO,
			"what": {"type": "string", "description": "what you, the game master, say to them, in your own words"}},
		"required": ["who", "what"], "writes": "scene", "by": "_ask"},
	"ask_table": {"label": "Ask the table",
		"blurb": "Ask every player at once: each answers on their own, not hearing the others.",
		"args": {"what": {"type": "string"}}, "required": ["what"], "writes": "scene", "by": "_ask_table"},
	"end_scene": {"label": "End the scene", "blurb": "This stretch of the session is done, and is handed in as it stands. `chapter`: what this stretch turned out to be, named as a viewer would look for it in the video's chapters, now that it has happened.",
		"args": {"chapter": {"type": "string"}}, "writes": "job", "by": "_end_scene"},
	"game_over": {"label": "Game over", "blurb": "The game has ended, however it did: a triumph, everyone dead, or it simply stopped being that game. The scenes not yet played will not be. `how`: what became of them, in a line. `chapter`: this stretch's name, as for `end_scene`. The close is still played.",
		"args": {"how": {"type": "string"}, "chapter": {"type": "string"}}, "required": ["how"], "writes": "job",
			"by": "_end_game"},
}

## The episode this is a scene of, the scene ("intro", "close", or a number).
var episode: TableEpisode
var step := ""
var plan := {}
var prep := {}
## Everyone at the table, the game master first. The names are the show's voices.
var people: PackedStringArray = PackedStringArray()
var ledger: GameLedger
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
## The model's board this game is played on ([GameDiorama]), or {} for maps laid as it goes.
var diorama := {}

var _asked := {}          # a person -> [{q, a}] in this scene
var _jobs := 0
var _diceless_told := false
var _pictures_told := false


func _init(ep: TableEpisode, scene: String, plan_data: Dictionary, prep_data: Dictionary, cast: PackedStringArray,
	start: GameLedger, job_dir: String, before: String) -> void:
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
	for f in DirAccess.get_files_at(dir):
		if String(f) == SUBMITTED or String(f) == "tools.jsonl":
			DirAccess.remove_absolute(dir.path_join(String(f)))


func release() -> void:
	_released = true


func instructions() -> String:
	return "The table, live: what you call happens, in the order you call it, and what is said cannot be taken back. Say lines, throw dice, ask the players, and end the scene."


func _words() -> Dictionary:
	return {"people": ", ".join(people), "angles": StickerPoses.angles_told(), "poses": StickerPoses.told(),
		"effects": StickerPoses.effects_told(), "angle_names": StickerPoses.ANGLES.keys()}


func _on_map() -> bool:
	return diorama.is_empty()


func _on_board() -> bool:
	return not diorama.is_empty()


## The deliveries the note sets aside, as its plan tells them ([method TablePrompts.told_deliveries]).
func _set_aside() -> Array:
	for line in String(plan.get("deliveries_told", "")).split("\n"):
		if String(line).begins_with("Set aside here, never to be written: "):
			return Array(String(line).trim_prefix("Set aside here, never to be written: ").split(", ", false))
	return []


func _refuse(_name: String) -> Dictionary:
	if _released or submitted:
		return {"text": "This scene is over and its tools are closed.", "error": true}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"text": "No tool called %s." % name, "error": true}


func _delivery(args: Dictionary) -> Dictionary:
	return {"text": DeliveryBank.explained(String(args.get("terms", "")), _set_aside())}


func _roll(args: Dictionary) -> Dictionary:
	var needs: Variant = args.get("needs")
	var need := str(int(needs)) if needs is float or needs is int else str(needs) if needs != null else ""
	if need.strip_edges().is_empty():
		return {"text": "`needs`: what it must come to, decided before it lands - a number (15), a comparison (<=40, >=3), or none. Nothing was thrown.", "error": true}
	# ...the thrower's turn first, where the throw can be made at all
	if bool(GameLedger.needs_of(need)["ok"]) and bool(DiceNotation.roll(String(args.get("dice", "")), 0)["ok"]):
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
		bool(args.get("grid", true)), String(args.get("unit", GameLedger.UNIT))), "map")


func _place(args: Dictionary) -> Dictionary:
	var at := _where(args.get("at"), String(args.get("figure", "")))
	if at.is_empty():
		return {"text": _nowhere(args.get("at")), "error": true}
	return _did(ledger.place(String(args.get("figure", "")), at, String(args.get("looks", "")),
		_owner(args.get("owner", ""))), "place")


func _board() -> Dictionary:
	return _did(ledger.to_board(), "board")


func _picture(args: Dictionary) -> Dictionary:
	return _did(ledger.page(args), "picture")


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


## An answer that happened, its mark put in the script at this point when a viewer sees it ([constant GameLedger.KINDS] `table`).
func _did(got: Dictionary, mark := "") -> Dictionary:
	if not bool(got.get("ok", false)):
		return {"text": String(got.get("words", "no")), "error": true}
	var e: Dictionary = got["event"]
	if not mark.is_empty():
		items.append({"mark": mark, "id": int(e["id"])})
	var text := String(got["words"])
	if String(e.get("kind", "")) == "roll":
		text = "%s's throw: %s." % [String(e["who"]), text]
		if bool(e.get("hidden", false)):
			text += " Behind the screen: only you know it."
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
	var at := GameDiorama.place_at(diorama, String(v))
	if at.is_empty():
		return []
	# ...a few figures sent to one place stand round it, as a hand sets them down
	var k := 0
	for name: Variant in ledger.figures:
		if String(name) != figure and ledger.distance((ledger.figures[name] as Dictionary)["at"], at) < 6.0:
			k += 1
	var a := float(k) * 2.4
	var r := 0.0 if k == 0 else 3.2 + float(k) * 0.35
	return [clampf(float(at[0]) + cos(a) * r, 0.0, GameDiorama.SIZE.x),
		clampf(float(at[1]) + sin(a) * r, 0.0, GameDiorama.SIZE.y)]


func _nowhere(v: Variant) -> String:
	if diorama.is_empty():
		return "`at` is [x, y] on the map."
	var names := PackedStringArray()
	for p: Variant in diorama.get("places", []):
		names.append(String((p as Dictionary)["name"]))
	return "There is no place called \"%s\" on the board. Its places: %s; or give [x, z] in centimeters." \
		% [String(v), ", ".join(names)]


## One figure moved, or several together (`figures`), each its own move.
func _move(args: Dictionary) -> Dictionary:
	var names: Array = []
	if args.get("figures") is Array:
		names = args["figures"]
	if not String(args.get("figure", "")).is_empty():
		names.push_front(String(args["figure"]))
	if names.is_empty():
		return {"text": "`figure`, or `figures` for several going together.", "error": true}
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
			return got if said.is_empty() else {"text": "; ".join(said) + ". Then: " + String(got["text"]), "error": true}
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
		return {"text": "`lines` is a list of {who, says}: nothing was said.", "error": true}
	if lines.size() > LINES_MOST:
		return {"text": "%d lines at once is more than a call takes (%d): say them in stretches." % [lines.size(), LINES_MOST],
			"error": true}
	var taken: Array = []
	for l: Variant in lines:
		if not (l is Dictionary):
			return {"text": "each line is {who, says}: nothing was said.", "error": true}
		var who := _person((l as Dictionary).get("who", ""))
		if not people.has(who):
			return {"text": "nobody called \"%s\" is at the table: %s. Nothing was said."
				% [String((l as Dictionary).get("who", "")), ", ".join(people)], "error": true}
		var said := _spoken(String((l as Dictionary).get("says", "")))
		if said.is_empty():
			return {"text": "%s's line has no words to say. Nothing was said." % who, "error": true}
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
	var said := "This scene so far: %d words, about %d minutes, %d rolls, %d pictures (aim: %d to %d words)." \
		% [n, roundi(float(n) * TablePrompts.SAID_WORD / 60.0), rolled, _pictures(), words_aim.x, words_aim.y]
	var bare := _words_unshown()
	if bare >= picture_every:
		said += " %d words have gone by with nothing shown: call `picture` now, for what the viewer should be seeing while these words are said." % bare
	return said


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
		return {"text": "%s is no player here: %s." % [String(args.get("who", "")), ", ".join(people.slice(1))], "error": true}
	var q := String(args.get("what", "")).strip_edges()
	if q.is_empty():
		return {"text": "`what` is what you say to them.", "error": true}
	_turn(who)
	var a: String = await _answer_of(who, q)
	return {"text": "%s: %s" % [who, a]}


func _ask_table(args: Dictionary) -> Dictionary:
	var q := String(args.get("what", "")).strip_edges()
	if q.is_empty():
		return {"text": "`what` is what you say to them.", "error": true}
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
		return "(no answer: this session cannot start agents)"
	var began := Time.get_ticks_msec()
	while AgentJobs.state(id) in ["queued", "running"]:
		if _released or Time.get_ticks_msec() - began > ANSWER_MS:
			AgentJobs.cancel(id)
			return "(says nothing)"
		await TablePreview._tree().process_frame
	var res := AgentJobs.result(id)
	AgentJobs.forget(id)
	var a := String(res.get("text", "")).strip_edges()
	if a.is_empty():
		a = "(says nothing)"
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
	for it: Variant in list:
		var d: Dictionary = it
		if d.has("says"):
			out.append("%s: %s" % [String(d["who"]), String(d["says"])])
		elif String(d.get("mark", "")) == "roll":
			var e: Dictionary = by_id.get(int(d["id"]), {})
			out.append("(%s rolls%s)"
				% [String(e.get("who", "")), " behind the screen" if bool(e.get("hidden", false)) else ": %s"
				% String(e.get("words", ""))])
	return "\n".join(out)


# --- handing it in --------------------------------------------------------------------------------------------------------------

## Hand the scene in, named [param chapter] if a name is given (the first thing in it, so it names the stretch); [param ending]:
## the game is over, [param how].
func _submit(chapter := "", ending := false, how := "") -> Dictionary:
	if words_said(items) < 1:
		return {"text": "Nothing has been said in this scene.", "error": true}
	if not items.is_empty() and String((items.back() as Dictionary).get("mark", "")) == "roll":
		return {"text": "The last dice thrown have not been answered: someone says what landed, and you say what came of it, before this ends. Nothing was handed in.", "error": true}
	var rolls_wanted := maxi(1, floori(float(words_said(items)) / float(ROLL_WORDS)))
	if not ending and step.is_valid_int() and not _diceless_told and _rolls() < rolls_wanted:
		_diceless_told = true
		return {"text": "This stretch has thrown %d dice in %d words; a game is played by rolling, about %d here. Play on: when someone tries something, call for the roll, they throw it, the number is said and the table reacts - then end it. Nothing was handed in." % [_rolls(), words_said(items), rolls_wanted], "error": true}
	var wanted := floori(float(words_said(items)) / float(maxi(picture_every, 1)) * PICTURES_LEAST)
	if not _pictures_told and _pictures() < wanted:
		_pictures_told = true
		return {"text": "This stretch has shown %d pictures in %d words: the viewer sees the story through them, so it wants about %d. Play on a little and show what is happening as it is said - then end it. Nothing was handed in." % [_pictures(), words_said(items), wanted], "error": true}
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
	var path := dir.path_join(SUBMITTED)
	if not Files.write_text(path,
		JSON.stringify({"text": compose(items, people), "items": items, "events": ledger.events, "over": game_over})).is_empty():
		return {"text": "could not write the scene", "error": true}
	return {"text": "Handed in. Your work is done."}


## How many throws this stretch has made.
func _rolls() -> int:
	var n := 0
	for it: Variant in items:
		if String((it as Dictionary).get("mark", "")) == "roll":
			n += 1
	return n


## The scene as a script ([CardReading]): each line under its speaker's cue, an overlap's mark after the cue, each thing a viewer
## sees as its own-line mark, in order. The game master speaks as the reader ([constant Manuscript.NARRATOR]), since the show's
## first voice is its voice.
static func compose(list: Array, cast: PackedStringArray) -> String:
	var out := PackedStringArray()
	var last := ""
	var gm := cast[0] if not cast.is_empty() else ""
	for it: Variant in list:
		var d: Dictionary = it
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
