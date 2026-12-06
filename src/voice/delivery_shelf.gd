extends KeptShelf
class_name DeliveryShelf

## DeliveryShelf - the deliveries on the Dex's shelves ([DexWindow]): those kept in the library ([KeptShelf], [DeliveryLibrary]),
## each heard from its last test, renamed in place or removed to the trash, and the bank's own ([DeliveryBank]) by family, and
## the acts a word can take. Opened from a note's Voice card, "Add it" puts the one picked on the note's list of deliveries to
## tune ([member picked]).

const SHELVES := [
	{"key": "kept", "label": "Kept deliveries", "tip": "The deliveries in your library, kept from any note's Voice card: one kept under a bank name is said that way in every note, one under a name of its own is a word every script may say."},
	{"key": "bank", "label": "The bank",
		"tip": "Every delivery Ghost Notes knows, as it comes: expressions, ways of telling, ramps over a stretch."},
	{"key": "acts", "label": "On a word", "tip": "What one word can do: a pitch shape, drawn out, clipped, cut off, stressed."},
	{"key": "new", "label": "New", "tip": "A delivery that moves nothing yet, named by you and shaped in its Lab."},
]


func _init(on_pick: Callable = Callable()) -> void:
	super(DeliveryLibrary.shelf, on_pick)


func title() -> String:
	return "Deliveries"


func category() -> String:
	return "Voices"


func kept_shelf() -> Dictionary:
	return SHELVES[0]


func shelves() -> Array:
	return SHELVES if picked.is_valid() else SHELVES.slice(0, 3)


func offer(e: Dictionary) -> Dictionary:
	var line := DeliveryBank.line_of(e["spec"])
	return {"line": line, "tip": String(e.get("about", "")) if not String(e.get("about", "")).is_empty() else line,
		"sound": heard(String(e["wav"]))}


func forget_tip(_e: Dictionary) -> String:
	return "Take it out of your library, to the trash. A note that tuned its own keeps it."


func renames() -> bool:
	return true


func renamed(name: String, to: String) -> String:
	return DeliveryLibrary.rename(name, to)


func offers() -> Array:
	var out := super.offers()
	for k: Variant in DeliveryBank.BANK:
		var row: Dictionary = DeliveryBank.BANK[k]
		out.append({"key": "bank:" + String(k), "name": String(k), "line": String(row["blurb"]), "shelf": "bank", "named": false,
			"tip": "%s - %s" % [Registry.label(DeliveryBank.FAMILIES, String(row["family"])), String(row["terms"])], "verbs": []})
	for k: Variant in DeliveryBank.ACTS:
		out.append({"key": "bank:" + String(k), "name": String(k), "line": String(DeliveryBank.ACTS[k]["blurb"]), "shelf": "acts",
			"named": false, "tip": String(DeliveryBank.ACTS[k]["blurb"]), "verbs": []})
	if picked.is_valid():
		out.append({"key": "new:", "name": "A new delivery", "line": "Moves nothing yet: name it and shape it in its Lab.",
			"shelf": "new",
			"named": false, "tip": "A delivery of this note's own, said in its script by the name you give it.", "verbs": []})
	return out


func uses() -> Dictionary:
	return {"label": "Add it", "verb": "Add it", "tip": "Put it on this note's list of deliveries, to hear and tune in its Lab."}


func add(key: String) -> String:
	if not picked.is_valid():
		return "no note to add it to"
	if key == "new:":
		picked.call("")
		return ""
	var i := key.find(":")
	if i < 0:
		return "nothing here takes it"
	picked.call(key.substr(i + 1))
	return ""
