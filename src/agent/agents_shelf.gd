extends KeptShelf
class_name AgentsShelf

## AgentsShelf - the small agents the library keeps, on the Dex's shelves ([KeptShelf], [AgentLibrary]): each with what it is
## and what it was cloned from, or removed to the trash. Opened from an Agents card's "+ Add", one picked is added there, and
## New agent… has a designer clone the nearest of these (or a shipped kind) and change what differs ([AgentDesign]).


## The note the agents live in, as a designer is told it.
var show := ""
var _key := ""


func _init(on_pick: Callable = Callable()) -> void:
	super(AgentLibrary.shelf, on_pick)


func title() -> String:
	return "Agents"


func category() -> String:
	return "Things"


func kept_shelf() -> Dictionary:
	return {"key": "kept", "label": "Agents",
		"tip": "Every small agent made on an Agents card - creatures, birds, dragons - kept for every note: a new one starts from the nearest of these."}


func offer(e: Dictionary) -> Dictionary:
	var from := String(e.get("from", ""))
	return {"line": String(e.get("line", "")), "tip": String(e.get("line", "")) + ("\nCloned from %s." % from
		if not from.is_empty() else "")}


func forget_tip(_e: Dictionary) -> String:
	return "Take this agent out of your library, to the trash. Where it flies already it stays."


func uses() -> Dictionary:
	return {"label": "Add it", "verb": "Add it", "tip": "Add a copy of this agent to the open episode's world."}


func designs() -> Dictionary:
	return {"label": "New agent…",
		"tip": "Describe one: a designer clones the nearest agent here and changes what differs, keeps it in your Dex and adds it.",
		"hint": "What it is, how it moves, how large."}


func design(words: String, pick: Dictionary, told: Callable) -> String:
	_key = "agent %d" % get_instance_id()
	var got := await AgentDesign.design(_key, words, show, pick, told)
	if not got.has("name"):
		return String(got.get("error", "it could not be designed"))
	if picked.is_valid():
		picked.call(String(got["name"]))
	return ""


func stop_design() -> void:
	AgentDesign.stop(_key)
