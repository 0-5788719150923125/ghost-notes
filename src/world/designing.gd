extends RefCounted
class_name Designing

## Designing - what is being designed for a set from words: what each design under way is doing, what a designer is told a scene
## works on a thing of it, and the asking ([Asking] `design`, `design_head`, `design_stop`). With nobody to ask it is answered why
## and the place in the set stays as it is, to be filled by hand from the library.

## What each design under way is doing, by the key it was started with: `{line, job}` (whose job it is, "" before it starts).
static var running := {}
## What a design that was stopped answers as its `error`: nothing went wrong, so nobody says it failed.
const STOPPED := ["cancelled", "stopped"]


## A thing that plays no role, in a role's row's place: [param words] what it is, [param where] what the scene is and does with
## it, [param tall] how tall it stands (cm, least and most).
static func thing_row(words: String, where: String, tall: Array) -> Dictionary:
	return {"label": words.strip_edges(), "blurb": where, "tall": tall, "faces": [], "needs": {}}


## A make of role [param role] described in a person's [param words]: the role's row ([constant PropMakes.ROLES]) with the words
## for what it is, held to what the role works on it.
static func role_row(role: String, words: String) -> Dictionary:
	var row: Dictionary = (PropMakes.ROLES.get(role, {}) as Dictionary).duplicate(true)
	row["label"] = words.strip_edges()
	return row


## What the scene works on any make of role [param role], a line each: its faces, named parts and points.
static func needs_text(role: String) -> String:
	return needs_of(PropMakes.ROLES.get(role, {}))


## What the scene works on a make of [param row] (a role's, or a thing of a person's own words that plays one), a line each.
static func needs_of(row: Dictionary) -> String:
	var needs := PackedStringArray()
	for f: Variant in row.get("faces", []):
		if not (row.get("needs", {}) as Dictionary).has("face " + String(f)):
			needs.append("- a face named \"%s\"" % String(f))
	for k: Variant in (row.get("needs", {}) as Dictionary):
		needs.append("- a %s named \"%s\": %s"
			% [String(k).get_slice(" ", 0), String(k).get_slice(" ", 1), String(row["needs"][k])])
	# ...and what of it is the designer's to make (`design`)
	if not String(row.get("design", "")).is_empty():
		needs.append(String(row["design"]))
	return "\n".join(needs)


## Role [param role]'s make designed for [param show] by [param pick] (`{agent, model, effort}`) and held in the library: `{name}`
## (what it is kept as) or `{error}`. [param key] names it in [member running]; [param others] are the scene's other things
## (`{name, line}`), [param was] the make it replaces, [param thing] a thing of a person's own words ([method thing_row]).
static func design(key: String, role: String, show: String, pick: Dictionary, others: Array = [],
	was: Dictionary = {}, thing := {}) -> Dictionary:
	return _answer(await Asking.ask("design", [key, role, show, pick, others, was, thing]))


## Show [param key]'s head phrases designed for [param show] by [param pick] and kept: `{count}` (how many) or `{error}`.
static func head(key: String, show: String, pick: Dictionary) -> Dictionary:
	return _answer(await Asking.ask("design_head", [key, show, pick]))


## The design running under [param key] given up: nothing comes of it.
static func stop(key: String) -> void:
	Asking.ask("design_stop", [key])


static func _answer(got: Variant) -> Dictionary:
	return got if got is Dictionary else {"error": Asking.NOBODY}
