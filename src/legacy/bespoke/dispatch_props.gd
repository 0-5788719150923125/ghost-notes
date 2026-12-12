extends RoleProps
class_name DispatchProps

## DispatchProps - the Dispatch desk's things as props ([DispatchSet]): on a note's Props card, an entry for every thing the desk
## works - the terminal, the phones, the radar, the mug... - each a role any make can play ([PropMakes]): Choose… opens the Dex on
## its makes ([MakeShelf]), Desk's own puts the desk's back, and its picture opens it in 3D, where it is refined into versions the
## desk follows ([method refined]). A spare thing's × takes it off the desk ([constant DispatchSet.SPARE], unless the script works
## it); "+ Add a prop" opens the Dex on what was taken off, Use setting it out again. Every other thing's × stands grayed: the
## desk works it. Opened with no note (the Dex on its own), it is a shelf of them all as the first desk draws them, to look at in
## 3D and keep.
##
## Above them stand the desk itself ([DispatchDesk]) and the hollow's roots ([Growth]): each a prop of properties a person
## sets or Roll draws from a number of its own, kept in the block's `desk` and `roots` (Desk's own: back to how the desk's number
## has it). Each is pictured and turned in 3D as it is built - the roots grown round the note's own desk, which stands with them
## for scale - and the desk's Choose… opens the Dex on desks drawn from many numbers ([DeskDraws]). The phones' entry carries
## their colors the same way ([constant ROLE_PARTS], [constant DispatchSet.PHONE_FIELDS]): each its own from a palette, or all the
## make's; the terminal's and the radar's carry the color their glass glows in, and the receiver's its oscilloscope's and its dial
## lamp's, any color picked ([constant DispatchSet.TERMINAL_FIELDS], [constant DispatchSet.RADAR_FIELDS], [constant
## DispatchSet.RECEIVER_FIELDS]); the security monitor's how much static shows over its picture ([constant
## DispatchSet.FEED_FIELDS]).
##
## A row's make is pictured from what it is written as ([PropPictures], [ThingLibrary.hash_of]), on a worker, as every prop is:
## its faces show their own materials and words, never the program the desk runs on them.

const GROUPS := [
	{"key": "desk", "label": "In the scene", "tip": "The desk, the roots and everything the desk works. Choose… another make to play a part - the desk works it the same way - or open its picture to turn it and refine it."},
]
## A role whose entry also carries properties of its own, kept as a part ([constant DispatchRows.PARTS]): the phones' colors, the
## terminal's and the radar's glass, the receiver's glows, the security monitor's static.
const ROLE_PARTS := {"phone": "phones", "terminal": "terminal_screen", "radar": "radar_screen", "receiver": "receiver_glow",
	"feed": "feed_screen"}

var _rows: DispatchRows
var _grown_hash := ""            # the roots last grown ([method _roots_grown]), kept to hand out copies of
var _grown: Node3D = null
var _grown_box := AABB()


## The desk's things for the Dispatch format [param rows] (its note's Props card), or with none, the shelf of them all.
func _init(rows: DispatchRows = null) -> void:
	_rows = rows
	library.seen_root = TableEpisode.root
	choose_tip = "Pick another to play this part, from your library or the desk's own. Whichever it is, the desk works it the same way."
	own_button = ["Desk's own", "Back to the desk's own."]
	lacking = "the desk's own plays it"


## The desk's roles standing on it: what was taken off it is not ([method offers]).
func things() -> Array:
	return _roles().filter(func(r: String) -> bool: return not make_of(r).has("aside"))


func thing_of(key: String) -> String:
	return key.substr(5) if key.begins_with("role:") and DispatchSet.MAKE_SALTS.has(key.substr(5)) else ""


func make_of(thing := "") -> Dictionary:
	var c: Variant = _rows.things().get(thing, {}) if _rows != null else {}
	return c if PropMakes.valid(c) else {}


func choose(thing: String, choice: Dictionary) -> String:
	return _rows.choose(thing, choice) if _rows != null else "nothing here takes it"


func seed_of(thing: String) -> int:
	return DispatchSet.own_seed(thing, _desk_seed())


func groups() -> Array:
	return GROUPS



func rows() -> Array:
	if _rows == null:
		return []
	var out: Array = _part_rows()
	var kept := library.kept_by_hash()
	for role: String in things():
		var row := role_row(role, "desk")
		out.append(row)
		# kept from its 3D view (the picture opens it): the row says where it is
		var as_kept := String(kept.get(String(spec_of(role, make_of(role))[0]), ""))
		if not as_kept.is_empty():
			row["line"] += " - in your library as %s" % as_kept
		if ROLE_PARTS.has(role):
			var part := String(ROLE_PARTS[role])
			var spec := _rows.part(part)
			row["fields"] = Roll.shown_for(DispatchRows.PARTS[part], spec)
			row["values"] = _set_of(spec)
			var verbs: Array = row["verbs"]
			verbs.insert(1, {"key": "roll", "label": "Roll", "tip": "Every property you have not set drawn again."})
			if make_of(role).is_empty() and not spec.is_empty():
				verbs.insert(2, {"key": "own", "label": "Desk's own", "tip": "Back to the desk's own, every property and all."})
		if not role in DispatchSet.SPARE:
			row["remove_off"] = "The desk works it: Choose… another make to play it."
		elif _rows.works().has(role):
			row["remove_off"] = "The script works it: it stays on the desk while the script does."
		else:
			row["remove_tip"] = "Take it off the desk. \"+ Add a prop\" sets it out again."
	return out


func remove(key: String) -> String:
	var role := thing_of(key)
	if _rows == null or not role in DispatchSet.SPARE:
		return "the desk works it: it cannot be taken off"
	if _rows.works().has(role):
		return "the script works it: it stays on the desk while the script does"
	return _rows.choose(role, {"aside": true})


func adds() -> Dictionary:
	if _rows == null or things().size() == _roles().size():
		return {}
	return {"label": "+ Add a prop", "verb": "Use", "tip": "Set it out on the desk again."}


func add(key: String) -> String:
	var role := thing_of(key)
	if _rows == null or role.is_empty():
		return "nothing here takes it"
	return _rows.choose(role, {})


func offers() -> Array:
	var out: Array = []
	# what was taken off this desk, each as its own make; with no desk, all it has
	var gone := _roles() if _rows == null else _roles().filter(func(r: String) -> bool: return make_of(r).has("aside"))
	for role: String in gone:
		var row: Dictionary = PropMakes.ROLES[role]
		var h := String(spec_of(role, {})[0])
		out.append({"key": "role:" + role, "name": String(row["label"]), "line": library.pictures.size_of(h),
			"shelf": "dispatch" if _rows == null else "taken_off", "tip": String(row["blurb"]),
			"picture": library.pictures.image(h)})
	return out


func act(key: String, verb: String) -> String:
	var role := thing_of(key)
	var part := _part_of(key) if role.is_empty() else String(ROLE_PARTS.get(role, ""))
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
		part = String(ROLE_PARTS.get(thing_of(key), ""))
	if part.is_empty() or _rows == null:
		return "nothing here is tuned"
	var spec := _rows.part(part)
	if value == null:
		spec.erase(field)
	else:
		spec[field] = value
	return _rows.set_part(part, spec)


func choices(key: String) -> PropSection:
	if key == "part:desk" and _rows != null:
		return DeskDraws.new(self)
	return super(key) if _rows != null else null


func model_of(key: String) -> Dictionary:
	if key == "part:roots" and _rows != null:
		var grown: Dictionary = await _roots_grown([_rows.phones(), _desk_seed(), _rows.wants(), _makes()])
		return PropStudio.model_made(grown)
	if key == "part:desk" and _rows != null:
		var spec := _rows.part("desk")
		return PropStudio.model_made(await desk_away(DeskMake.values_of(spec), _part_seed(spec)))
	return await super(key)


## The desk's things that make a sound of their own: the receiver, its hiss and storms ([Synth], data/sounds/dispatch.json).
func heard() -> Array:
	return [{"key": "receiver", "row": "role:receiver", "name": String((PropMakes.ROLES["receiver"] as Dictionary)["label"])}] \
		if _rows != null else []


## The desk grown for a role's picture freed as this goes; its library's workers are let go by the library ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _grown != null and is_instance_valid(_grown):
		_grown.free()


# --- the desk and its roots ------------------------------------------------------------------------------------------------

## The desk's and the roots' entries, as the block keeps them.
func _part_rows() -> Array:
	var desk := _rows.part("desk")
	var dv := DeskMake.values_of(desk)
	var dseed := _part_seed(desk)
	var h := part_hash(dv, dseed)
	var desk_verbs: Array = [{"key": "choose", "label": "Choose…", "opens": true,
		"tip": "Pick another desk from many drawn, each pictured."},
		{"key": "roll", "label": "Roll", "tip": "Another desk: every property you have not set drawn again."}]
	var roots := _rows.part("roots")
	var roots_row := DispatchSet.roots_row()
	var rv := Growth.told(roots_row, roots)
	var grow := [_rows.phones(), _desk_seed(), _rows.wants(), _makes()]
	var root_verbs: Array = [{"key": "roll", "label": "Roll",
		"tip": "Other roots: grown anew, every property you have not set drawn again."}]
	if not desk.is_empty():
		desk_verbs.append({"key": "own", "label": "Desk's own", "tip": "Back to the desk the hollow has always had."})
	if not roots.is_empty():
		root_verbs.append({"key": "own", "label": "Desk's own", "tip": "Back to the roots the desk's number grows."})
	return [
		{"key": "part:desk", "name": "The desk", "line": DeskMake.line_of(dv), "group": "desk",
			"tip": "The desk everything stands on: its wood, its top, its pad and what holds it up.",
			"picture": library.pictures.of_made(h, func() -> Dictionary: return await desk_away(dv, dseed)),
			"verbs": desk_verbs, "fields": Roll.shown_for(DeskMake.FIELDS, desk), "values": _set_of(desk),
			"remove_off": "The desk stays: everything stands on it."},
		{"key": "part:roots", "name": "The roots", "line": Growth.line_of(roots_row, rv), "group": "desk",
			"tip": "The roots crawling down from the hollow's ceiling, beside the desk and across it.",
			"picture": library.pictures.of_made(roots_hash(grow), func() -> Dictionary: return await _roots_grown(grow)),
			"verbs": root_verbs, "fields": Roll.shown_for(roots_row["told"], roots), "values": _set_of(roots),
			"remove_off": "Set how many hang, cross the desk and stand beside it to 0 for none."},
	]


## The part row [param key] stands for (`desk`, `roots`), "" for none.
static func _part_of(key: String) -> String:
	return key.substr(5) if key in ["part:desk", "part:roots"] else ""


## The number part [param spec] is drawn from: its own where it was rolled, else the desk's.
func _part_seed(spec: Dictionary) -> int:
	return int(spec["seed"]) if typeof(spec.get("seed")) in [TYPE_INT, TYPE_FLOAT] else _desk_seed()


## What part [param spec] sets of its fields: the spec without its number.
static func _set_of(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate()
	out.erase("seed")
	return out


## What a desk of [param v] drawn from [param seed] is, as a short hash: its picture's name.
static func part_hash(v: Dictionary, seed: int) -> String:
	return ("dispatch desk " + JSON.stringify([v, seed], "", true)).sha256_text().left(16)


## The desk of [param v] drawn from [param seed] built alone on a worker ([method DispatchDesk.made]): `{node, size}`.
static func desk_away(v: Dictionary, seed: int) -> Dictionary:
	return await DeskMake.away(func() -> Dictionary: return DispatchDesk.made(v, seed))


## The roots of a desk of [param grow] ([method roots_away]), grown once for as long as nothing changes them: a copy each time
## asked (its picture, its 3D view), `{node, size}`.
func _roots_grown(grow: Array) -> Dictionary:
	var h := roots_hash(grow)
	if h != _grown_hash or _grown == null or not is_instance_valid(_grown):
		var made: Dictionary = await roots_away(grow[0], grow[1], grow[2], grow[3])
		if made.is_empty():
			return {}
		if _grown != null and is_instance_valid(_grown):
			_grown.free()
		_grown = made["node"]
		_grown_box = made["size"]
		_grown_hash = h
	return {"node": _grown.duplicate(), "size": _grown_box}


## The makes the note's desk is built with, as the format reads them ([method DispatchScript.makes_of]).
func _makes() -> Dictionary:
	return DispatchScript.makes_of({"things": _rows.things(), "desk": _rows.part("desk"), "roots": _rows.part("roots"),
		"phones": _rows.part("phones")})


## What the roots grown round a desk of [param grow] (`[labels, seed, wants, makes]`, [method roots_away]) are, as a short hash:
## their picture's name.
static func roots_hash(grow: Array) -> String:
	return ("dispatch growth "
		+ JSON.stringify([Array(grow[0]), grow[1], (grow[2] as Dictionary).keys(), grow[3]], "", true)).sha256_text().left(16)


## The roots of the desk built from [param labels] (the phones), [param seed], [param wants] and [param makes], grown on a worker
## as the format grows them (round the set, which is then let go), the desk standing with them for scale: `{node, size}` (the
## roots' box).
static func roots_away(labels: PackedStringArray, seed: int, wants: Dictionary, makes: Dictionary) -> Dictionary:
	return await Workers.away(func() -> Dictionary: return _roots_made(labels, seed, wants, makes), "the roots pictured", {})


static func _roots_made(labels: PackedStringArray, seed: int, wants: Dictionary, makes: Dictionary) -> Dictionary:
	var s := DispatchSet.new()
	s.makes = makes
	s.desk = makes.get("desk", {})
	var set_node := s.build(labels, seed, {}, wants)
	var r := DispatchSet.roots(s.roots_feet(), s.clear)
	r.grow(seed, makes.get("roots", {}))
	var grown := r.node()
	set_node.free()
	var box := _bounds(grown, grown.transform, AABB())
	if not box.has_volume():
		grown.free()
		return {}
	var node := Node3D.new()
	node.add_child(grown)
	var desk: Dictionary = makes.get("desk", {})
	var own := typeof(desk.get("seed")) in [TYPE_INT, TYPE_FLOAT]
	node.add_child(DispatchDesk.build(DeskMake.values_of(desk), int(desk["seed"]) if own else seed))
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


## Desks drawn from many numbers, on the Dex ([DispatchDesk]): the desk's own first, then [constant DRAWS] others, each pictured
## as it is built; Use keeps the one picked as the desk. The one in use says so.
class DeskDraws extends PropSection:
	const DRAWS := 23
	var owner: DispatchProps

	func _init(o: DispatchProps) -> void:
		owner = o

	func title() -> String:
		return "The desk"

	func turns() -> bool:
		return true

	func file_kind() -> Dictionary:
		return {}

	func shelves() -> Array:
		return [{"key": "desks", "label": "Desks", "tip": "The desk's own, and desks drawn from other numbers."}]

	## Each offer's number: -1 the desk's own, else a draw.
	func _seeds() -> Array:
		var out: Array = [-1]
		for i in DRAWS:
			out.append(absi(hash([owner._desk_seed(), "desk draw", i])) % 1000000)
		return out

	func offers() -> Array:
		var now := owner._rows.part("desk") if owner._rows != null else {}
		var out: Array = []
		for sd: Variant in _seeds():
			var spec := {} if int(sd) < 0 else {"seed": int(sd)}
			var v := DeskMake.values_of(spec)
			var seed := owner._part_seed(spec)
			var in_use := now == spec
			out.append({"key": "desk:%d" % int(sd), "name": "The desk's own" if int(sd) < 0 else "Desk no. %d" % int(sd),
				"line": DeskMake.line_of(v), "shelf": "desks", "tip": DeskMake.line_of(v),
				"picture": owner.library.pictures.of_made(DispatchProps.part_hash(v, seed), func() -> Dictionary: return await DispatchProps.desk_away(v, seed)),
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
		var made: Dictionary = await DispatchProps.desk_away(DeskMake.values_of(spec), owner._part_seed(spec))
		return PropStudio.model_made(made)

	func adds() -> Dictionary:
		return {"label": "Use", "verb": "Use", "tip": "Use it as the desk."}

	func add(key: String) -> String:
		if not key.begins_with("desk:") or owner._rows == null:
			return "there is no such desk"
		var sd := int(key.substr(5))
		return owner._rows.set_part("desk", {} if sd < 0 else {"seed": sd})


# --- the roles -----------------------------------------------------------------------------------------------------------

## The desk's roles shown ([constant DispatchSet.MAKE_SALTS]): the clock and the tablet only where the note's script uses them, or
## on the shelf.
func _roles() -> Array:
	var out: Array = []
	var wants := _rows.wants() if _rows != null else {"clock": true, "tablet": true}
	for role: Variant in DispatchSet.MAKE_SALTS:
		if String(role) in ["clock", "tablet"] and not wants.has(role):
			continue
		out.append(role)
	return out


func _desk_seed() -> int:
	return _rows.desk_seed() if _rows != null else 1
