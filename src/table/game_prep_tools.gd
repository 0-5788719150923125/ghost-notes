extends AgentToolset
class_name GamePrepTools

## GamePrepTools - what the game master has alone, before anyone sits down (next/tabletop.md): real dice for what the game's rules
## roll when a character is made, and handing the preparation in. Nothing thrown here is on any table. What the game master reads
## of its tools and their answers is rules/table/game_prep.yaml's.

const RULES := "table/game_prep"
## How dice are written, as the roll's words show them: notation, filled in here, since no rules file names a die a game is
## known by.
const NOTATIONS := "4d6dl1, 1d20+5, 2d6"

const TOOLS := {
	"roll": {"args": {"dice": {"type": "string"}, "why": {"type": "string"}}, "required": ["dice"], "writes": "nothing",
		"by": "_roll"},
	"submit_prep": {"args": {"prep": {"type": "object"}}, "required": ["prep"], "writes": "job", "by": "_submit_prep"},
}

var dir := ""
var seed_value := 0
## Every player who must have a sheet.
var players: PackedStringArray = PackedStringArray()
var submitted := false
var _rolled := 0


func _init(job_dir: String, seed_of: int, the_players: PackedStringArray) -> void:
	dir = job_dir
	seed_value = seed_of
	players = the_players
	DirAccess.make_dir_recursive_absolute(dir)
	clear_run(dir)


func release() -> void:
	_released = true


func instructions() -> String:
	return say("instructions")


## Every operation answers at once: a caller need not await it.
func call_tool(name: String, args: Dictionary) -> Dictionary:
	return answer(name, args)


func _words() -> Dictionary:
	return {"notations": NOTATIONS}


func _refuse(_name: String) -> Dictionary:
	if _released or submitted:
		return {"text": reply("closed"), "error": true}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"text": reply("no_tool", {"name": name}), "error": true}


func _roll(args: Dictionary) -> Dictionary:
	_rolled += 1
	var got := DiceNotation.roll(String(args.get("dice", "")), hash([seed_value, "prep", _rolled]))
	if not bool(got["ok"]):
		return {"text": String(got["error"]), "error": true}
	return {"text": String(got["words"])}


func _submit_prep(args: Dictionary) -> Dictionary:
	var prep: Variant = args.get("prep")
	var wrong := problems(prep, players)
	if not wrong.is_empty():
		return {"text": "\n".join(wrong), "error": true}
	if not Files.write_text(dir.path_join(SUBMISSION), JSON.stringify(prep)).is_empty():
		return {"text": reply("unwritten"), "error": true}
	submitted = true
	return {"text": reply("handed_in")}


## What a preparation lacks, each said in words: only what the table reads is required - every player a sheet and a want.
static func problems(prep: Variant, the_players: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	if not (prep is Dictionary):
		return PackedStringArray([_lacks("not_object")])
	var d: Dictionary = prep
	if String(d.get("starts", "")).strip_edges().is_empty():
		out.append(_lacks("no_start"))
	if not (d.get("people") is Dictionary):
		out.append(_lacks("no_people"))
		return out
	var people: Dictionary = d["people"]
	for who in the_players:
		var got: Variant = _named(people, who)
		if not (got is Dictionary):
			out.append(_lacks("no_one", who))
			continue
		var g: Dictionary = got
		if not (g.get("sheet") is Dictionary) or (g["sheet"] as Dictionary).is_empty():
			out.append(_lacks("no_sheet", who))
		if String(g.get("wants", "")).strip_edges().is_empty():
			out.append(_lacks("no_wants", who))
	return out


## The line of the rules' `problems` that [param flag] names, said of [param who].
static func _lacks(flag: String, who := "") -> String:
	return Rules.say(RULES + ".problems", {flag: true, "who": who})


static func _named(people: Dictionary, who: String) -> Variant:
	if people.has(who):
		return people[who]
	for k: Variant in people:
		if String(k).to_lower() == who.to_lower():
			return people[k]
	return null
