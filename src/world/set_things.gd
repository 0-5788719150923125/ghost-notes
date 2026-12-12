extends RoleProps
class_name SetThings

## SetThings - each set's things (the `things` of `data/sets/`, [Sets]) on the Dex's shelf `<set>_things` as `<set>:<kind>`: each
## its role's own prop ([PropMakes]), to turn in 3D and keep in the library. A thing lying under another (`layer`) is not offered.

## Each thing offered, by its key (`<set>:<kind>`) -> its row of its set's catalog.
var offered := {}


## The things of [param sets] (`{set: its things}`); none handed, of every set of `data/sets/`.
func _init(sets := {}) -> void:
	for s: String in Data.keys("sets") if sets.is_empty() else PackedStringArray(sets.keys()):
		var things: Dictionary = sets[s] if sets.has(s) else Data.read("sets", s)["things"]
		for k: String in things:
			if not bool((things[k] as Dictionary).get("layer", false)):
				offered["%s:%s" % [s, k]] = things[k]


func offers() -> Array:
	var out: Array = []
	var pics := library.pictures
	for key: String in offered:
		var h := String(spec_of(thing_of(key), {})[0])
		out.append({"key": key, "name": thing_name(String(offered[key]["label"])), "tip": String(offered[key]["blurb"]),
			"shelf": key.get_slice(":", 0) + "_things", "line": pics.size_of(h), "picture": pics.image(h)})
	return out


## A set's thing is said, kept, to be what its row says it is - a stack's, what its one make is.
func keep_line(key: String) -> String:
	var row: Dictionary = offered.get(key, {})
	return String(PropMakes.own_of(key.get_slice(":", 1)).get("line", row["blurb"])) if row.has("stack") \
		else String(row.get("blurb", ""))


func thing_of(key: String) -> String:
	return key.get_slice(":", 1) if offered.has(key) else ""


func seed_of(_thing: String) -> int:
	return 0


func prop_of(key: String) -> Dictionary:
	var p := super(key)
	return p.merged({"name": thing_name(String(offered[key]["label"]))}, true) if not p.is_empty() else p


## A thing's name on a card: its label without its article, capitalized ("a cup of pencils": "Cup of pencils").
static func thing_name(label: String) -> String:
	for a: String in ["a ", "an "]:
		if label.begins_with(a):
			label = label.substr(a.length())
	return label.substr(0, 1).to_upper() + label.substr(1)


