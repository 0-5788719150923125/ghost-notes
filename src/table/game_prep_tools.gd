extends AgentToolset
class_name GamePrepTools

## GamePrepTools - what the game master has alone, before anyone sits down (next/tabletop.md): real dice for what the game's rules
## roll when a character is made, and handing the preparation in. Nothing thrown here is on any table.

const SUBMITTED := "submitted.json"

const TOOLS := {
	"roll": {"label": "Roll",
		"blurb": "Real dice, now. Written as players write them: 4d6dl1, 1d20+5, 2d6. What comes up stands. Say what it is for.",
		"args": {"dice": {"type": "string"}, "why": {"type": "string"}}, "required": ["dice"], "writes": "nothing",
			"by": "_roll"},
	"submit_prep": {"label": "Hand in",
		"blurb": "Hand in the whole preparation, in the shape you were shown. Answered with what is missing, if anything.",
		"args": {"prep": {"type": "object"}}, "required": ["prep"], "writes": "job", "by": "_submit_prep"},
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
	for f in DirAccess.get_files_at(dir):
		if String(f) == SUBMITTED or String(f) == "tools.jsonl":
			DirAccess.remove_absolute(dir.path_join(String(f)))


func release() -> void:
	_released = true


func instructions() -> String:
	return "Real dice, for what the rules roll when a character is made, and handing your preparation in."


## Every operation answers at once: a caller need not await it.
func call_tool(name: String, args: Dictionary) -> Dictionary:
	return answer(name, args)


func _refuse(_name: String) -> Dictionary:
	if _released or submitted:
		return {"text": "This preparation is handed in.", "error": true}
	return {}


func _no_tool(name: String) -> Dictionary:
	return {"text": "No tool called %s." % name, "error": true}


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
	var path := dir.path_join(SUBMITTED)
	if not Files.write_text(path, JSON.stringify(prep)).is_empty():
		return {"text": "could not write it", "error": true}
	submitted = true
	return {"text": "Handed in. Your work is done."}


## What a preparation lacks, each said in words: only what the table reads is required - every player a sheet and a want.
static func problems(prep: Variant, the_players: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	if not (prep is Dictionary):
		return PackedStringArray(["the preparation is an object"])
	var d: Dictionary = prep
	if String(d.get("starts", "")).strip_edges().is_empty():
		out.append("`starts`: the situation they are dropped into")
	if not (d.get("people") is Dictionary):
		out.append("`people`: each player's character, sheet and want")
		return out
	var people: Dictionary = d["people"]
	for who in the_players:
		var got: Variant = _named(people, who)
		if not (got is Dictionary):
			out.append("`people`: nothing for %s" % who)
			continue
		var g: Dictionary = got
		if not (g.get("sheet") is Dictionary) or (g["sheet"] as Dictionary).is_empty():
			out.append("%s has no `sheet`" % who)
		if String(g.get("wants", "")).strip_edges().is_empty():
			out.append("%s has no `wants`" % who)
	return out


static func _named(people: Dictionary, who: String) -> Variant:
	if people.has(who):
		return people[who]
	for k: Variant in people:
		if String(k).to_lower() == who.to_lower():
			return people[k]
	return null
