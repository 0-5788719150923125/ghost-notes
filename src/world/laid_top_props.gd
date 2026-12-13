extends RoleProps
class_name LaidTopProps

## LaidTopProps - the things of a crowded top ([LaidTop]) as props on a note's Props card, for whatever recipe its format lays
## ([LaidTopRows]): an entry for every thing its script works - each a role any make can play ([PropMakes]): Choose… opens the Dex
## on its makes ([MakeShelf]), the button back puts its own there again, and its picture opens it in 3D, where it is refined into
## versions the top follows ([method refined]). A spare thing's × takes it off (its row's `spare`, unless the script works it); "+
## Add a prop" opens the Dex on what was taken off, Use setting it out again. Every other thing's × stands grayed. Opened with no
## note (the Dex on its own), it is a shelf of every such format's things as the first top draws them, to look at in 3D and keep.
##
## WHAT THE TOP KEEPS BESIDE ITS MAKES IS THE RECIPE'S `keeps` ([constant LaidTop.KEEP]), each properties a person sets or Roll
## draws from a number of its own: one with a `role` is said on that thing's entry (the colors many copies are drawn in, a glass's
## glow); one with none stands above them with an entry of its own - the desk itself ([DescribedDesk], whose Choose… opens the Dex
## on desks drawn from many numbers, [DeskDraws]) and what grows over the top ([Growth]: pictured grown round the note's own top,
## the desk standing with it for scale). What any of it is called is the recipe's `said` ([constant LaidTop.SAID]).
##
## A row's make is pictured from what it is written as ([PropPictures], [ThingLibrary.hash_of]), on a worker, as every prop is:
## its faces show their own materials and words, never the program run on them.
##
## Test: tests/world/laid_top_rows_check.gd (a watchmaker's bench), tests/legacy/bespoke/dispatch_props_check.gd.

## What is grown, as the recipe keeps it: it has no form, its properties the `roots` row's.
const GROWN := "roots"
## ...and the desk itself.
const DESK := "desk"

var _rows: LaidTopRows
var _recipe := ""               # its recipe, "" for a shelf of every one ([method recipes])
var _said := {}                  # ...and how it is said ([constant LaidTop.SAID])
var _grown_hash := ""            # what was last grown ([method _roots_grown]), kept to hand out copies of
var _grown: Node3D = null
var _grown_box := AABB()


## The things of the top [param rows] keep (its note's Props card), or with none, the shelf of every recipe's.
func _init(rows: LaidTopRows = null) -> void:
	_rows = rows
	_recipe = rows.recipe if rows != null else ""
	_said = LaidTop.said_of(_recipe)
	library.seen_root = Episode.root
	choose_tip = String(_said["choose"])
	own_button = [String(_said["own"]), String(_said["own_tip"])]
	lacking = String(_said["lacking"])


## The recipes the formats lay a top from, each once.
static func recipes() -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in Format.REGISTRY:
		var of := String(Format.part_settings(key, "laid_top").get("recipe", ""))
		if not of.is_empty() and not out.has(of):
			out.append(of)
	return out


## Every role its top stands ([method LaidTop.roles_of]); with no note, every recipe's.
func _all_roles() -> Dictionary:
	if not _recipe.is_empty():
		return LaidTop.roles_of(_recipe)
	var out := {}
	for of in recipes():
		out.merge(LaidTop.roles_of(of))
	return out


## The roles standing on it: what was taken off is not ([method offers]).
func things() -> Array:
	return _roles().filter(func(r: String) -> bool: return not make_of(r).has("aside"))


func thing_of(key: String) -> String:
	return key.substr(5) if key.begins_with("role:") and _all_roles().has(key.substr(5)) else ""


func make_of(thing := "") -> Dictionary:
	var c: Variant = _rows.things().get(thing, {}) if _rows != null else {}
	return c if PropMakes.valid(c) else {}


func choose(thing: String, choice: Dictionary) -> String:
	return _rows.choose(thing, choice) if _rows != null else "nothing here takes it"


func seed_of(thing: String) -> int:
	var role: Dictionary = _all_roles().get(thing, {})
	return hash([_top_seed(), String(role.get("salt", thing))])


func groups() -> Array:
	return [{"key": "top", "label": String(_said["group"]), "tip": String(_said["group_tip"])}]


## What the top keeps ([constant LaidTop.KEEP] rows by name).
func _keeps() -> Dictionary:
	return LaidTop.keeps_of(_recipe) if not _recipe.is_empty() else {}


## What the top keeps of role [param role] beside its make, said on that role's entry, "" for nothing.
func _told_with(role: String) -> String:
	var keeps := _keeps()
	for name: String in keeps:
		if not role.is_empty() and String((keeps[name] as Dictionary).get("role", "")) == role:
			return name
	return ""


func _spare(role: String) -> bool:
	return _all_roles().has(role) and bool(_all_roles()[role]["spare"])


## Its name in a sentence, or begun with one.
func _it(begins := false) -> String:
	var it := String(_said["it"])
	return it.left(1).to_upper() + it.substr(1) if begins else it


func rows() -> Array:
	if _rows == null:
		return []
	var out: Array = _part_rows()
	var kept := library.kept_by_hash()
	for role: String in things():
		var row := role_row(role, "top")
		out.append(row)
		# kept from its 3D view (the picture opens it): the row says where it is
		var as_kept := String(kept.get(String(spec_of(role, make_of(role))[0]), ""))
		if not as_kept.is_empty():
			row["line"] += " - in your library as %s" % as_kept
		var part := _told_with(role)
		if not part.is_empty():
			var spec := _rows.part(part)
			row["fields"] = Roll.shown_for(_rows.parts()[part], spec)
			row["values"] = _set_of(spec)
			var verbs: Array = row["verbs"]
			verbs.insert(1, {"key": "roll", "label": "Roll", "tip": "Every property you have not set drawn again."})
			if make_of(role).is_empty() and not spec.is_empty():
				verbs.insert(2,
					{"key": "own", "label": own_button[0], "tip": own_button[1].trim_suffix(".") + ", every property and all."})
		if not _spare(role):
			row["remove_off"] = "%s works it: Choose… another make to play it." % _it(true)
		elif _rows.works().has(role):
			row["remove_off"] = "The script works it: it stays while the script does."
		else:
			row["remove_tip"] = "Take it off %s. \"+ Add a prop\" sets it out again." % _it()
	return out


func remove(key: String) -> String:
	var role := thing_of(key)
	if _rows == null or not _spare(role):
		return "%s works it: it cannot be taken off" % _it()
	if _rows.works().has(role):
		return "the script works it: it stays while the script does"
	return _rows.choose(role, {"aside": true})


func adds() -> Dictionary:
	if _rows == null or things().size() == _roles().size():
		return {}
	return {"label": "+ Add a prop", "verb": "Use", "tip": "Set it out again."}


func add(key: String) -> String:
	var role := thing_of(key)
	if _rows == null or role.is_empty():
		return "nothing here takes it"
	return _rows.choose(role, {})


func offers() -> Array:
	var out: Array = []
	# what was taken off, each as its own make; with no note, all there is
	var gone := _roles() if _rows == null else _roles().filter(func(r: String) -> bool: return make_of(r).has("aside"))
	for role: String in gone:
		var row: Dictionary = PropMakes.ROLES[role]
		var h := String(spec_of(role, {})[0])
		out.append({"key": "role:" + role, "name": String(row["label"]), "line": library.pictures.size_of(h),
			"shelf": "tops" if _rows == null else "taken_off", "tip": String(row["blurb"]),
			"picture": library.pictures.image(h)})
	return out


func act(key: String, verb: String) -> String:
	var role := thing_of(key)
	var part := _part_of(key) if role.is_empty() else _told_with(role)
	if _rows == null or part.is_empty():
		return super(key, verb)
	match verb:
		"roll":
			var spec := _rows.part(part)
			var was := int(spec.get("seed", -1))
			spec["seed"] = Roll.fresh()
			while int(spec["seed"]) == was:
				spec["seed"] = Roll.fresh()
			return _rows.set_part(part, spec)
		"own":
			var undone := _rows.set_part(part, {})
			return undone if role.is_empty() or not undone.is_empty() else choose(role, {})
	return "nothing here does that"


func set_field(key: String, field: String, value: Variant) -> String:
	var part := _part_of(key)
	if part.is_empty():
		part = _told_with(thing_of(key))
	if part.is_empty() or _rows == null:
		return "nothing here is tuned"
	var spec := _rows.part(part)
	if value == null:
		spec.erase(field)
	else:
		spec[field] = value
	return _rows.set_part(part, spec)


func choices(key: String) -> PropSection:
	if _part_of(key) == DESK and _rows != null:
		return DeskDraws.new(self)
	return super(key) if _rows != null else null


func model_of(key: String) -> Dictionary:
	if _part_of(key) == GROWN and _rows != null:
		var grown: Dictionary = await _roots_grown([_rows.labels(), _top_seed(), _rows.wants(), _makes()])
		return PropStudio.model_made(grown)
	if _part_of(key) == DESK and _rows != null:
		var spec := _rows.part(DESK)
		return PropStudio.model_made(await desk_away(_recipe, DescribedDesk.values(desk_row(_recipe), spec), _part_seed(spec)))
	return await super(key)


## The things that make a sound of their own: those whose share the Environment sets ([SynthPart]'s `shares`).
func heard() -> Array:
	var out: Array = []
	for role: String in Format.part_settings(_rows.key, "synth").get("shares", []) if _rows != null else []:
		if _all_roles().has(role):
			out.append({"key": role, "row": "role:" + role, "name": String((PropMakes.ROLES[role] as Dictionary)["label"])})
	return out


## What was grown for its picture freed as this goes; its library's workers are let go by the library ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _grown != null and is_instance_valid(_grown):
		_grown.free()


# --- what it keeps -------------------------------------------------------------------------------------------------------

## Recipe [param of]'s desk row ([method DescribedDesk.row_of]).
static func desk_row(of: String) -> Dictionary:
	return DescribedDesk.row_of(Layout.recipe(of)["desk"])


## An entry for each thing the top keeps that is no role's: the desk itself, what grows over it.
func _part_rows() -> Array:
	var out: Array = []
	var keeps := _keeps()
	for name: String in keeps:
		var row: Dictionary = keeps[name]
		if not String(row["role"]).is_empty():
			continue
		var spec := _rows.part(name)
		var verbs: Array = [{"key": "roll", "label": "Roll", "tip": String(row["roll"])}]
		if not spec.is_empty():
			verbs.append({"key": "own", "label": own_button[0], "tip": String(row["own"])})
		var line := ""
		var picture: Variant = null
		if name == DESK:
			verbs.push_front({"key": "choose", "label": "Choose…", "opens": true, "tip": String(row["choose"])})
			var v := DescribedDesk.values(desk_row(_recipe), spec)
			var seed := _part_seed(spec)
			line = DescribedDesk.line_of(desk_row(_recipe), v)
			picture = library.pictures.of_made(part_hash(_recipe, v, seed), func() -> Dictionary: return await desk_away(_recipe, v, seed))
		else:
			var grows: Dictionary = Layout.recipe(_recipe)[GROWN]
			var grow := [_rows.labels(), _top_seed(), _rows.wants(), _makes()]
			line = Growth.line_of(grows, Growth.told(grows, spec))
			picture = library.pictures.of_made(roots_hash(_recipe, grow), func() -> Dictionary: return await _roots_grown(grow))
		out.append({"key": "part:" + name, "name": String(row["name"]), "line": line, "group": "top", "tip": String(row["tip"]),
			"picture": picture, "verbs": verbs, "fields": Roll.shown_for(_rows.parts()[name], spec), "values": _set_of(spec),
			"remove_off": String(row["stays"])})
	return out


## What it keeps that row [param key] stands for (one with an entry of its own), "" for none.
func _part_of(key: String) -> String:
	return key.substr(5) if key.begins_with("part:") and _keeps().has(key.substr(5)) else ""


## The number what is kept as [param spec] is drawn from: its own where it was rolled, else the top's.
func _part_seed(spec: Dictionary) -> int:
	return int(spec["seed"]) if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT] else _top_seed()


## What part [param spec] sets of its fields: the spec without its number.
static func _set_of(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate()
	out.erase("seed")
	return out


## What recipe [param of]'s desk of [param v] drawn from [param seed] is, as a short hash: its picture's name.
static func part_hash(of: String, v: Dictionary, seed: int) -> String:
	return (of + " desk " + JSON.stringify([v, seed], "", true)).sha256_text().left(16)


## Recipe [param of]'s desk of [param v] drawn from [param seed] built alone on a worker ([method DescribedDesk.made]): `{node,
## size}`.
static func desk_away(of: String, v: Dictionary, seed: int) -> Dictionary:
	return await Workers.away(func() -> Dictionary: return DescribedDesk.made(desk_row(of), Layout.recipe(of)["top"], v, seed), "a desk pictured", {})


## What grows round a top of [param grow] ([method roots_away]), grown once for as long as nothing changes them: a copy each time
## asked (its picture, its 3D view), `{node, size}`.
func _roots_grown(grow: Array) -> Dictionary:
	var h := roots_hash(_recipe, grow)
	if h != _grown_hash or _grown == null or not is_instance_valid(_grown):
		var made: Dictionary = await roots_away(_recipe, grow[0], grow[1], grow[2], grow[3])
		if made.is_empty():
			return {}
		if _grown != null and is_instance_valid(_grown):
			_grown.free()
		_grown = made["node"]
		_grown_box = made["size"]
		_grown_hash = h
	return {"node": _grown.duplicate(), "size": _grown_box}


## The makes the note's top is built with, as its part reads them ([method LaidTop.makes_of]), but for what is only seen on a
## thing where it stands.
func _makes() -> Dictionary:
	var told := {"things": _rows.things()}
	var keeps := _keeps()
	for name: String in keeps:
		if String(keeps[name]["role"]).is_empty():
			told[name] = _rows.part(name)
	return LaidTop.makes_of(_recipe, told)


## What grows round recipe [param of]'s top of [param grow] (`[labels, seed, wants, makes]`, [method roots_away]), as a short
## hash: its picture's name.
static func roots_hash(of: String, grow: Array) -> String:
	return (of + " growth "
		+ JSON.stringify([Array(grow[0]), grow[1], (grow[2] as Dictionary).keys(), grow[3]], "", true)).sha256_text().left(16)


## What grows on recipe [param of]'s top built from [param labels] (its copies'), [param seed], [param wants] and [param makes],
## grown on a worker as the format grows them (round the set, which is then let go), the desk standing with them for scale:
## `{node, size}` (the box of what grew).
static func roots_away(of: String, labels: PackedStringArray, seed: int, wants: Dictionary, makes: Dictionary) -> Dictionary:
	return await Workers.away(func() -> Dictionary: return _roots_made(of, labels, seed, wants, makes), "the roots pictured", {})


static func _roots_made(of: String, labels: PackedStringArray, seed: int, wants: Dictionary, makes: Dictionary) -> Dictionary:
	var s := LaidTop.new(of, seed, makes)
	var set_node := s.build(labels, {}, wants)
	var grown := s.grown().node()
	set_node.free()
	var box := _bounds(grown, grown.transform, AABB())
	if not box.has_volume():
		grown.free()
		return {}
	var node := Node3D.new()
	node.add_child(grown)
	if Layout.recipe(of).has(DESK):
		var desk: Dictionary = makes.get(DESK, {})
		node.add_child(DescribedDesk.build(desk_row(of), Layout.recipe(of)["top"], DescribedDesk.values(desk_row(of), desk),
			LaidTop.own_seed(desk, seed)))
	return {"node": node, "size": box}


## The box every mesh under [param n] fills, [param xf] its place, merged into [param box].
static func _bounds(n: Node, xf: Transform3D, box: AABB) -> AABB:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		var b := xf * mi.mesh.get_aabb()
		box = b if not box.has_volume() else box.merge(b)
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			box = _bounds(c3, xf * c3.transform, box)
	return box


## Desks drawn from many numbers, on the Dex ([DescribedDesk]): the desk's own first, then [constant DRAWS] others, each pictured
## as it is built; Use keeps the one picked as the desk. The one in use says so.
class DeskDraws extends PropSection:
	const DRAWS := 23
	var owner: LaidTopProps

	func _init(o: LaidTopProps) -> void:
		owner = o

	func title() -> String:
		return String(owner._keeps()[DESK]["name"])

	func turns() -> bool:
		return true

	func file_kind() -> Dictionary:
		return {}

	func shelves() -> Array:
		return [{"key": "desks", "label": "Desks", "tip": "Its own, and desks drawn from other numbers."}]

	## Each offer's number: -1 the desk's own, else a draw.
	func _seeds() -> Array:
		var out: Array = [-1]
		for i in DRAWS:
			out.append(absi(hash([owner._top_seed(), "desk draw", i])) % 1000000)
		return out

	func offers() -> Array:
		var now := owner._rows.part(DESK) if owner._rows != null else {}
		var out: Array = []
		for sd: Variant in _seeds():
			var spec := {} if int(sd) < 0 else {"seed": int(sd)}
			var v := DescribedDesk.values(LaidTopProps.desk_row(owner._recipe), spec)
			var seed := owner._part_seed(spec)
			var in_use := now == spec
			out.append({"key": "desk:%d" % int(sd), "name": owner.own_button[0] if int(sd) < 0 else "Desk no. %d" % int(sd),
				"line": DescribedDesk.line_of(LaidTopProps.desk_row(owner._recipe), v), "shelf": "desks",
					"tip": DescribedDesk.line_of(LaidTopProps.desk_row(owner._recipe), v),
				"picture": owner.library.pictures.of_made(LaidTopProps.part_hash(owner._recipe, v, seed), func() -> Dictionary: return await LaidTopProps.desk_away(owner._recipe, v, seed)),
				"verbs": [{"key": "now", "label": "In use", "off": true, "tip": "The desk in use."}] if in_use else []})
		return out

	func picture(key: String) -> Variant:
		for o: Variant in offers():
			if String((o as Dictionary)["key"]) == key:
				return (o as Dictionary)["picture"]
		return null

	func model_of(key: String) -> Dictionary:
		var sd := int(key.substr(5)) if key.begins_with("desk:") else -1
		var spec := {} if sd < 0 else {"seed": sd}
		var made: Dictionary = await LaidTopProps.desk_away(owner._recipe,
			DescribedDesk.values(LaidTopProps.desk_row(owner._recipe), spec), owner._part_seed(spec))
		return PropStudio.model_made(made)

	func adds() -> Dictionary:
		return {"label": "Use", "verb": "Use", "tip": "Use it as the desk."}

	func add(key: String) -> String:
		if not key.begins_with("desk:") or owner._rows == null:
			return "there is no such desk"
		var sd := int(key.substr(5))
		return owner._rows.set_part(DESK, {} if sd < 0 else {"seed": sd})


# --- the roles -----------------------------------------------------------------------------------------------------------

## The roles shown: one that is there only where the script uses it (`asked`) only where it does, or on the shelf.
func _roles() -> Array:
	var out: Array = []
	var roles := _all_roles()
	for role: String in roles:
		if _rows != null and bool(roles[role]["asked"]) and not _rows.wants().has(role):
			continue
		out.append(role)
	return out


func _top_seed() -> int:
	return _rows.top_seed() if _rows != null else 1
