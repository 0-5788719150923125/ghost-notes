extends ShelfSection
class_name ShelfUnion

## ShelfUnion - several sections' offers on one shelf of the Dex ([DexWindow]): what is kept in more than one place - the props
## in the library, those a set dresser made for an episode, those a desk comes with - browsed as one list with nothing between
## them. Each offer's key is its section's number and its own key (`2|kept:mug`), and whatever is asked of an offer is asked of
## the section it came from ([method part_of]); what is asked of the shelf as a whole (New…, a file taken in) is asked of the
## first section that answers it.
##
## Test: tests/ui/shelf_union_unit.gd.

const SEP := "|"

## The sections whose offers stand on it, in order.
var parts: Array[ShelfSection] = []
var _shelf := {}


## Over [param sections], on [param shelf] (`{key, label, tip}`; {} the first section's first shelf).
func _init(sections: Array, shelf: Dictionary) -> void:
	for s: Variant in sections:
		if s is ShelfSection:
			parts.append(s as ShelfSection)
	_shelf = shelf
	if _shelf.is_empty() and not parts.is_empty() and not parts[0].shelves().is_empty():
		_shelf = parts[0].shelves()[0]


## The section offer [param key] came from and its own key there: `[section, key]`, [] for a key none of them made.
func part_of(key: String) -> Array:
	var at := key.find(SEP)
	if at < 0:
		return []
	var i := key.left(at).to_int()
	if i < 0 or i >= parts.size() or not key.left(at).is_valid_int():
		return []
	return [parts[i], key.substr(at + 1)]


func title() -> String:
	return String(_shelf.get("label", ""))


func category() -> String:
	return parts[0].category() if not parts.is_empty() else title()


func version() -> int:
	var n := 0
	for p: ShelfSection in parts:
		n += p.version()
	return n


func find() -> String:
	for p: ShelfSection in parts:
		if not p.find().is_empty():
			return p.find()
	return ""


func shelves() -> Array:
	return [_shelf]


func offers() -> Array:
	var out: Array = []
	for i in parts.size():
		for o: Variant in parts[i].offers():
			var od := (o as Dictionary).duplicate()
			od["key"] = "%d%s%s" % [i, SEP, String(od["key"])]
			od["shelf"] = String(_shelf["key"])
			out.append(od)
	return out


func act(key: String, verb: String) -> String:
	var at := part_of(key)
	return (at[0] as ShelfSection).act(String(at[1]), verb) if not at.is_empty() else "nothing here does that"


func want_pictures(keys: Array) -> void:
	var by := _by_part(keys)
	for i: int in by:
		parts[i].want_pictures(by[i])


func prepare_pictures(keys: Array) -> void:
	var by := _by_part(keys)
	for i in parts.size():
		parts[i].prepare_pictures(by.get(i, []))


func picture(key: String) -> Variant:
	var at := part_of(key)
	return (at[0] as ShelfSection).picture(String(at[1])) if not at.is_empty() else null


func rename(key: String, name: String) -> String:
	var at := part_of(key)
	return (at[0] as ShelfSection).rename(String(at[1]), name) if not at.is_empty() else "nothing here can be renamed"


func model_of(key: String) -> Dictionary:
	var at := part_of(key)
	if at.is_empty():
		return {}
	return await (at[0] as ShelfSection).model_of(String(at[1]))


func turns() -> bool:
	return parts.any(func(p: ShelfSection) -> bool: return p.turns())


func adds() -> Dictionary:
	for p: ShelfSection in parts:
		if not p.adds().is_empty():
			return p.adds()
	return {}


func add(key: String) -> String:
	var at := part_of(key)
	return (at[0] as ShelfSection).add(String(at[1])) if not at.is_empty() else "nothing here takes it"


func designs() -> Dictionary:
	var p := _designer()
	return p.designs() if p != null else {}


func design(words: String, pick: Dictionary, told: Callable) -> String:
	var p := _designer()
	if p == null:
		return "nothing here is designed"
	return await p.design(words, pick, told)


func stop_design() -> void:
	var p := _designer()
	if p != null:
		p.stop_design()


func file_kind() -> Dictionary:
	var p := _taker()
	return p.file_kind() if p != null else {}


func exportable(key: String) -> bool:
	var at := part_of(key)
	return not at.is_empty() and (at[0] as ShelfSection).exportable(String(at[1]))


func export_to(key: String, path: String) -> String:
	var at := part_of(key)
	return (at[0] as ShelfSection).export_to(String(at[1]), path) if not at.is_empty() else "nothing here can be exported"


func import_from(path: String) -> String:
	var p := _taker()
	return p.import_from(path) if p != null else "nothing here takes a file"


## The first section that designs ("New…"), null for none.
func _designer() -> ShelfSection:
	for p: ShelfSection in parts:
		if not p.designs().is_empty():
			return p
	return null


## The first section that takes a file in, null for none.
func _taker() -> ShelfSection:
	for p: ShelfSection in parts:
		if not p.file_kind().is_empty():
			return p
	return null


## Offers [param keys] by the section each came from: {section's number: [its own keys]}, in their order.
func _by_part(keys: Array) -> Dictionary:
	var by := {}
	for k: Variant in keys:
		var at := String(k).find(SEP)
		if at < 0:
			continue
		var i := String(k).left(at).to_int()
		if i < 0 or i >= parts.size():
			continue
		if not by.has(i):
			by[i] = []
		(by[i] as Array).append(String(k).substr(at + 1))
	return by
