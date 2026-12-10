extends RefCounted
class_name EnvironmentLibrary

## EnvironmentLibrary - elements of an environment kept to use on any note ([Surroundings]): the library's `environment` shelf
## ([Library]), one file per element, `<slug>.json`: `{name, element}` - the element as a note keeps it, its kind, its number and
## what it sets, so it is the same variant wherever it is used. AN ELEMENT IS KEPT BY ITS NAME, as a class is ([method keep_all]):
## every element in use on a note or an episode is kept under its name, the newest of it - its Roll, a property set, a refinement
## - standing for that name; another variant of it is another name. Used, it is copied into the note. A file read from the shelf
## is made safe as a note's is ([method Surroundings.element]).

const SHELF := "environment"
## An element's versions, each kept in the folder of its Refine… beside the note or the episode it is round ([KeptVersions],
## [EnvironmentSoundDesign]): what is kept of one is [method kept]; making one the element again is [EnvironmentSection]'s.
static var versions := KeptVersions.new("element", "as it was", func(el: Dictionary) -> Dictionary: return kept(el))
## The shelf: an element a file ([Library]).
static var shelf := Library.new(SHELF, read_file)


## The entry in the file at [param path], made safe; {} where it is no element.
static func read_file(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (d is Dictionary):
		return {}
	var name := Props._text((d as Dictionary).get("name", ""), 60)
	var el := Surroundings.element((d as Dictionary).get("element"))
	if name.is_empty() or el.is_empty():
		return {}
	el.erase("off")
	el["name"] = name
	return {"name": name, "element": el}


## Element [param el] kept as [param name] (one of that name already kept is replaced; one kept as it is now writes nothing). ""
## kept, else why not.
static func keep(el: Dictionary, name: String) -> String:
	var to := name.strip_edges().left(60)
	var safe := Surroundings.element(el)
	if to.is_empty() or safe.is_empty():
		return "an element needs a name and a kind to be kept"
	var was := shelf.find(to)
	if not was.is_empty() and what(was["element"]) == what(safe):
		return ""
	safe.erase("off")
	safe["name"] = to
	return shelf.write(to, {"name": to, "element": safe})


## Every element of [param els] in use (not set aside) kept under its name ([method name_of]), the newest of
## each; nothing where the library may not be written. "" done, else the first reason one was not.
static func keep_all(els: Array) -> String:
	if not Library.writable():
		return ""
	var first := ""
	for el: Variant in els:
		if el is Dictionary and (el as Dictionary).get("off") != true:
			var why := keep(el, name_of(el))
			if first.is_empty():
				first = why
	return first


## The element kept as [param name] called [param new_name]. "" done, else why not.
static func rename(name: String, new_name: String) -> String:
	var e := shelf.find(name)
	var to := new_name.strip_edges().left(60)
	if not e.is_empty():
		(e["element"] as Dictionary)["name"] = to
	return shelf.rename(name, to, {"name": to, "element": e.get("element", {})})


## What an element is, kept as a version and told apart by: its kind, number and properties, never its name or whether it is set
## aside.
static func kept(el: Dictionary) -> Dictionary:
	var safe := Surroundings.element(el)
	safe.erase("name")
	safe.erase("off")
	return safe


## What an element is, as one value to tell two apart by ([method kept]).
static func what(el: Dictionary) -> String:
	return KeptVersions.what(kept(el))


## What element [param el] is called: the name it was kept as, a light by its preset, a creature by its own name, else its kind.
static func name_of(el: Dictionary) -> String:
	if el.has("name"):
		return String(el["name"])
	var kind := String(el.get("kind", ""))
	var own_name := String((el.get("own", {}) as Dictionary).get("name", "")) if kind == "creature" else ""
	if not own_name.is_empty():
		return own_name.left(1).to_upper() + own_name.substr(1)
	if kind == "light":
		var p := String(Surroundings.values_of(el)["preset"])
		return Registry.label(Surroundings.LIGHTS, p) if Surroundings.LIGHTS.has(p) else "The scene's own light"
	return Registry.label(Surroundings.KINDS, kind)
