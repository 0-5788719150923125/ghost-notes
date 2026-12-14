extends PropSection
class_name RoleProps

## RoleProps - the things of a scene that play a role, as a section of its note's Props card ([PropsCard]): each a role
## ([PropMakes]) any make may play. Its row is the make playing it, pictured as it is written; Choose… opens the Dex on every make
## that can play it ([MakeShelf]), its picture opens it in 3D, and a refine of it is played by the version kept ([method
## refined]).
##
## Use: extend it and say what the scene has: [method things] that stand, the one a row's key stands for ([method thing_of]: a
## role, or a key one of many stands by, [method PropMakes.role_of_key]), the make each is played by ([method make_of]) and how
## one is chosen ([method choose]). A section's own rows begin as [method role_row] makes them, and it says the rest in them.
##
## Test: tests/studio/role_choice_check.gd.

## Where kept and seen props and their versions are, and every picture.
var library := LibraryProps.new()
## What its Choose… says on hover.
var choose_tip := "Pick another to play this part, from your library."
## The button back to a thing's own make, shown while another plays it: its label and what it says on hover; none where empty.
var own_button := PackedStringArray()
## What follows from a refine that lacks what the scene works, said after what it lacks.
var lacking := "it stays as it is"

## What the × of a thing that may be taken off says, of what it stands on.
const TAKE_OFF := "Take it off %s. \"+ Add a prop\" sets it out again."

var _lit: Array = []             # [method lit] as worked out for [member _lit_for]: each thing, its make and number
var _lit_for: Array = [null]


## The things that stand now, by key.
func things() -> Array:
	return []


## The thing row or offer [param key] stands for (`role:<thing>`), "" for none of the scene's.
func thing_of(key: String) -> String:
	var thing := key.trim_prefix("role:")
	return thing if key.begins_with("role:") and PropMakes.ROLES.has(PropMakes.role_of_key(thing)) else ""


## The make [param _thing] is played by: `{kept: name, ...}`, {} its own.
func make_of(_thing := "") -> Dictionary:
	return {}


## [param _thing] played by [param _choice] from now ({} its own). "" done, else why not.
func choose(_thing: String, _choice: Dictionary) -> String:
	return "nothing here takes that"


## The scene's own number for [param _thing]: what its own make is drawn from.
func seed_of(_thing: String) -> int:
	return 1


## [param thing]'s make for [param choice] as written, worked out once (a kept one again once its file changes, [method
## PropMakes.now_key]): `[hash, thing, materials]`.
func spec_of(thing: String, choice: Dictionary) -> Array:
	var role := PropMakes.role_of_key(thing)
	var number := seed_of(thing)
	return made_once("%s|%s|%d" % [role, PropMakes.now_key(choice), number],
		func() -> Array: return PropMakes.written(PropMakes.spec(role, choice, number)))


## [param thing]'s row under [param group], as every thing's begins: its make's name and picture, the part it plays and its size,
## Choose… and, where another plays it, the way back to its own.
func role_row(thing: String, group: String) -> Dictionary:
	var role := PropMakes.role_of_key(thing)
	var row: Dictionary = PropMakes.ROLES[role]
	var choice := make_of(thing)
	var sp := spec_of(thing, choice)
	var h := String(sp[0])
	var verbs: Array = [{"key": "choose", "label": "Choose…", "opens": true, "tip": choose_tip}]
	if not own_button.is_empty() and not choice.is_empty():
		verbs.append({"key": "own", "label": own_button[0], "tip": own_button[1]})
	return {"key": "role:" + thing, "name": PropMakes.name_of(role, choice), "line": said_of(String(row["label"]), h),
		"tip": String(row["blurb"]), "group": group,
		"picture": library.pictures.of(h, sp[1], sp[2]) if not h.is_empty() else null, "verbs": verbs}


## What a row says of the make pictured as [param h]: the part it plays ([param label]), then its size once it is known.
func said_of(label: String, h: String) -> String:
	var size := library.pictures.size_of(h)
	return label if size.is_empty() else "%s - %s" % [label, size]


## Where the make pictured as [param h] is kept, to end its row's line with; "" where it is not.
func kept_as(h: String) -> String:
	var name := String(library.kept_by_hash().get(h, ""))
	return "" if name.is_empty() else " - in your library as %s" % name


## What [param spec] (a thing told by its fields, `{seed, <its fields set>}`) sets of them: without its number.
static func set_of(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate()
	out.erase("seed")
	return out


## [param spec] with [param field] set to [param value]; null lets it go.
static func told(spec: Dictionary, field: String, value: Variant) -> Dictionary:
	var out := spec.duplicate(true)
	if value == null:
		out.erase(field)
	else:
		out[field] = value
	return out


func act(key: String, verb: String) -> String:
	var thing := thing_of(key)
	return choose(thing, {}) if verb == "own" and not thing.is_empty() else "nothing here does that"


func choices(key: String) -> PropSection:
	var thing := thing_of(key)
	return MakeShelf.of(thing, seed_of(thing), library, self, make_of.bind(thing))


func prop_of(key: String) -> Dictionary:
	var thing := thing_of(key)
	if thing.is_empty():
		return {}
	var choice := make_of(thing)
	var sp := spec_of(thing, choice)
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": PropMakes.name_of(PropMakes.role_of_key(thing), choice), "thing": sp[1], "materials": sp[2],
		"hash": String(sp[0])}


func model_of(key: String) -> Dictionary:
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


## The things whose make throws light ([method Props.lights_of]), each by its key. Worked out again only when a make or its number
## changes: the Environment card asks every second, and a kept make carries its version ([method PropMakes.chosen]).
func lit() -> Array:
	var now := things().map(func(t: String) -> Array: return [t, make_of(t), seed_of(t)])
	if now == _lit_for:
		return _lit
	var out: Array = []
	for t: String in things():
		var choice := make_of(t)
		var throws := Props.lights_of(spec_of(t, choice)[1])
		if not throws.is_empty():
			out.append({"key": t, "row": "role:" + t, "burns": throws["burns"],
				"name": PropMakes.name_of(PropMakes.role_of_key(t), choice)})
	_lit_for = now
	_lit = out
	return out


## A thing's prop is said, kept, to be what its part is.
func keep_line(key: String) -> String:
	return String((PropMakes.ROLES.get(PropMakes.role_of_key(thing_of(key)), {}) as Dictionary).get("blurb", ""))


func versions_of() -> PropVersions:
	return library.versions_of()


## A thing refined is played by the prop kept from it, every version of which it then follows - where the version used still has
## what the scene works on it ([method PropMakes.choose_kept]); one that lacks it leaves the choice as it was, saying what.
func refined(key: String, name: String) -> String:
	var thing := thing_of(key)
	if thing.is_empty():
		return ""
	var r := PropMakes.choose_kept(PropMakes.role_of_key(thing), name, make_of(thing))
	if not String(r["why"]).is_empty():
		return "%s, so %s" % [r["why"], lacking]
	return choose(thing, r["choice"]) if bool(r["changed"]) else ""


func pictures_from() -> Object:
	return library.pictures


## The pictures being taken waited for: before what holds this section goes.
func settle() -> void:
	if library != null:
		library.settle()
