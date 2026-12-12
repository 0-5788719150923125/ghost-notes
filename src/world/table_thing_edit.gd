extends RefCounted
class_name TableThingEdit

## TableThingEdit - one property of a thing on a table (a `table.json`'s `things`) set by hand: the thing found by its name, a
## part of it by its path ([DataPath]), the value set or, null, unset. Pure: it changes the table it is handed and writes nothing;
## whoever holds the table writes it as a hand's version.
##
## Test: tests/app/episode_props_check.gd.


## The index of the thing called [param name] in [param table]'s `things`, -1 where none is.
static func index_of(table: Dictionary, name: String) -> int:
	var things: Array = table.get("things", []) if table.get("things") is Array else []
	for i in things.size():
		if things[i] is Dictionary and String((things[i] as Dictionary).get("name", "")) == name:
			return i
	return -1


## The path to part [param name] inside [param thing] (`["parts", i, "parts", j, ...]`, as [DataPath] reads one), the first found
## depth first; [] for none.
static func part_path(thing: Dictionary, name: String) -> Array:
	if name.is_empty():
		return []
	var parts: Array = thing.get("parts", []) if thing.get("parts") is Array else []
	for i in parts.size():
		if not (parts[i] is Dictionary):
			continue
		var p: Dictionary = parts[i]
		if String(p.get("name", "")) == name:
			return ["parts", i]
		var deeper := part_path(p, name)
		if not deeper.is_empty():
			return ["parts", i] + deeper
	return []


## The materials [param table] names (its `materials` map), for a part's choice.
static func materials_of(table: Dictionary) -> Array:
	var m: Variant = table.get("materials", {})
	var out: Array = (m as Dictionary).keys() if m is Dictionary else []
	out.sort()
	return out


## [param table] with property [param key] of thing [param name] (or of its part at [param path]) set to [param value], null
## unset. "" set, else why not.
static func set_field(table: Dictionary, name: String, path: Array, key: String, value: Variant) -> String:
	var ti := index_of(table, name)
	if ti < 0:
		return "%s is not on the table" % name
	var node: Variant = DataPath.at((table["things"] as Array)[ti], path) if not path.is_empty() \
		else (table["things"] as Array)[ti]
	if not (node is Dictionary):
		return "that part is no longer there"
	if value == null:
		(node as Dictionary).erase(key)
	else:
		(node as Dictionary)[key] = value
	return ""
