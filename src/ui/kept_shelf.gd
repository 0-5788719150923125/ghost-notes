extends ShelfSection
class_name KeptShelf

## KeptShelf - what one kind kept in the library ([Library]) puts on the Dex's shelves ([DexWindow]), one way for every kind:
## each entry an offer (key `kept:<name>`) on the shelf [method kept_shelf] says, heard from the file its kind keeps beside it,
## renamed in place where its kind renames ([method renamed]), and removed to the trash; opened from where a kept one is used,
## the Dex's add hands the one picked there ([member picked], in the words of [method uses]). A kind says only what is its own:
## its title, its shelf's words, what each entry's offer says and the verbs of its own ([method offer], [method act_on]), and
## any other shelves.

const KEPT := "kept:"

## The kind whose entries stand on the shelf.
var shelf: Library
## (name: String) -> void: the kept one used where the Dex was opened from; unset, the Dex was opened on its own.
var picked: Callable = Callable()


func _init(kind: Library, on_pick: Callable = Callable()) -> void:
	shelf = kind
	picked = on_pick


func version() -> int:
	return shelf.version


func shelves() -> Array:
	return [kept_shelf()]


## The shelf the kept entries stand on: `{key: "kept", label, tip}`.
func kept_shelf() -> Dictionary:
	return {"key": "kept", "label": "Kept", "tip": ""}


func offers() -> Array:
	var out: Array = []
	for e: Variant in shelf.entries():
		var o := offer(e)
		if o.is_empty():
			continue
		var name := String((e as Dictionary)["name"])
		var verbs: Array = (o.get("verbs", []) as Array).duplicate()
		verbs.append({"key": "forget", "label": "Remove", "tip": forget_tip(e)})
		o.merge({"key": KEPT + name, "name": name, "shelf": "kept", "named": renames()}, false)
		o["verbs"] = verbs
		out.append(o)
	return out


## What the offer of entry [param e] says: `{line, tip}`, with `sound` (a file to hear, [method heard]), `shelf` (where it is
## not the kept shelf), `picture` and `verbs` of its own (Remove follows them); {} to leave it off the shelf.
func offer(_e: Dictionary) -> Dictionary:
	return {}


## What Remove's tip says of entry [param e]: what becomes of whatever uses it.
func forget_tip(_e: Dictionary) -> String:
	return "Take it out of your library, to the trash. Notes that use it keep their copy."


## [param path] where there is a file there to hear, else "".
static func heard(path: String) -> String:
	return path if not path.is_empty() and FileAccess.file_exists(path) else ""


func act(key: String, verb: String) -> String:
	if not key.begins_with(KEPT):
		return "nothing here does that"
	var name := key.substr(KEPT.length())
	return forget(name) if verb == "forget" else act_on(name, verb)


## The kept one called [param name] taken off the shelf. "" done, else why not.
func forget(name: String) -> String:
	return shelf.remove(name)


## Verb [param verb] of its own done to the kept one called [param name]. "" done, else why not.
func act_on(_name: String, _verb: String) -> String:
	return "nothing here does that"


## Whether a kept one's name can be changed in place ([method renamed]).
func renames() -> bool:
	return false


func rename(key: String, name: String) -> String:
	if not key.begins_with(KEPT) or not renames():
		return "nothing here can be renamed"
	return renamed(key.substr(KEPT.length()), name)


## The kept one called [param name] called [param to]. "" done, else why not.
func renamed(_name: String, _to: String) -> String:
	return "nothing here can be renamed"


## What using a kept one where the Dex was opened from says: `{label, verb, tip}`.
func uses() -> Dictionary:
	return {"label": "Use it", "verb": "Use it", "tip": "Use it here."}


func adds() -> Dictionary:
	return uses() if picked.is_valid() else {}


func add(key: String) -> String:
	if not picked.is_valid():
		return "nothing here takes it"
	if not key.begins_with(KEPT):
		return "only a kept one can be used"
	picked.call(key.substr(KEPT.length()))
	return ""
