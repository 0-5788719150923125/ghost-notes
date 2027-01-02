extends RefCounted
class_name SetMoves

## SetMoves - where each thing of a format's set is moved from where the set stands it: the thing's own place ([constant
## SetPlaces.FACET]), kept in the store the Format card's rows keep it in (the episode's or the note's, [method
## PartRows.things_for]) and laid as the set's `places` by name ([constant Things.MAPS]). An older note's, on the set's row, are
## handed to it once as it opens ([method hand_places]).
##
## Each change is kept to be undone, a thing at a time, and said in the log with what made it. A thing the set slides aside from
## what it would stand through has its place follow it ([method take_slid]; one whose place `stays` is never slid).
##
## What plays each is [SetMakes]. Test: tests/world/own_undo_check.gd, tests/world/set_moved_check.gd.

## A thing is moved: the set stands again. [param by_hand], and not slid by the set itself.
signal moved(by_hand: bool)

## The part each thing's place is laid in by name ([constant Things.MAPS]), its `places` the row an older note kept them on.
const PLACES_IN := "parts/set"
## How many of a thing's changes can be undone.
const UNDO_MOST := 40
## The step a slid thing's place is kept to (cm): the Props card's own, so a set stood again stands it the same.
const SLID_STEP := 0.1

var makes: SetMakes
var version := 0                        # what number its places are at: every change moves it on
var _undo := {}                         # role -> its places before each change, the latest last
var _read := {}                         # the places as last held when the rows were read
var _things: Things = null              # where each thing's place is kept ([method _store])


func _init(of: SetMakes) -> void:
	makes = of


## The rows taken again (the block read, another episode up): an older note's places handed to each thing, and one the file says
## otherwise than it was held said in the log.
func read_again() -> void:
	var was := _read
	hand_places()
	_read = places_all()
	for role: Variant in makes.names():
		if not was.is_empty() and JSON.stringify(was.get(role, {})) != JSON.stringify(_read.get(role, {})):
			print("ghost: %s: " % makes.key + "%s placed %s, read again (it was %s)"
				% [role, JSON.stringify(_read.get(role, {})), JSON.stringify(was.get(role, {}))])


## Every thing's place, as each keeps its own: `{name: place}`.
func places_all() -> Dictionary:
	return SetPlaces.places_of({"places": _store().blocks_by_name(SetPlaces.FACET)}, makes.names())


## Where role [param role]'s thing is moved from where the set stands it ({} for nowhere, [constant SetPlaces.FACET]).
func place_of(role: String) -> Dictionary:
	return SetPlaces.place_of(_store().facet_block(role, SetPlaces.FACET))


## Where each thing's place is kept ([constant SetPlaces.FACET]): the store the Format card's rows keep it in (the episode up
## now's, [method PartRows.things_for]), else the note's, else a plain one of its own.
func _store() -> Things:
	if _things == null:
		_things = makes.kept.things_for(SetPlaces.FACET)
	if _things == null:
		_things = makes.panel.things if makes.panel != null else Things.new()
	return _things


## The places an older note kept on the set's row handed to each role's own where it sets none ([method Things.take_maps]); the
## row keeps none of them after ([method PartRows.let_go]).
func hand_places() -> void:
	var old: Variant = makes.kept.value("set", "places")
	makes.kept.let_go("set", "places")
	_store().take_maps(PLACES_IN, {"places": SetPlaces.places_of({"places": old}, makes.names())})


## Role [param role]'s thing placed at [param place] from now (no version of its prop: the place is this note's, or the episode
## up now's): kept as the thing's own, the playing set stood again with it. "" done, else why not.
func set_place(role: String, place: Dictionary, why := "by hand") -> String:
	if not makes.names().has(role):
		return "nothing here takes that"
	var p := SetPlaces.place_of(place)
	var was := place_of(role)
	if JSON.stringify(p) == JSON.stringify(was):
		return ""
	# (each change kept to be undone, a thing at a time, and said in the log with what made it)
	var back: Array = _undo.get(role, [])
	back.append(was)
	if back.size() > UNDO_MOST:
		back.pop_front()
	_undo[role] = back
	print("ghost: %s: " % makes.key + "%s placed %s, %s (it was %s)"
		% [role, JSON.stringify(p) if not p.is_empty() else "where %s stands it" % makes.place(), why,
		JSON.stringify(was) if not was.is_empty() else "where %s stands it" % makes.place()])
	_store().take_facet(role, SetPlaces.FACET, p)
	_read = places_all()
	version += 1
	moved.emit(true)
	if makes.panel != null:
		makes.panel.touch()
	return ""


## Each thing the set slid aside from where its place moved it ([param slid], `{role: Vector2}` cm, [method SetPart.slid_of]) kept
## where it stands: its place across and toward the viewer moved by as far, to the field's step, so the card shows where it is and
## the set stands it there again. Taken only while the places are those it was stood with ([param stood_with]), never for one
## that stays put, and never a step Undo takes back.
func take_slid(slid: Dictionary, stood_with: Dictionary) -> void:
	if slid.is_empty() or JSON.stringify(stood_with) != JSON.stringify(places_all()):
		return
	for role: Variant in slid:
		var was := place_of(String(role))
		if was.is_empty() or bool(was.get("stays", false)):
			continue
		var by: Vector2 = slid[role]
		var p := was.duplicate()
		p["x"] = snappedf(float(was.get("x", 0.0)) + by.x, SLID_STEP)
		p["z"] = snappedf(float(was.get("z", 0.0)) + by.y, SLID_STEP)
		p = SetPlaces.place_of(p)
		if JSON.stringify(p) == JSON.stringify(was):
			continue
		print("ghost: %s: " % makes.key + "%s placed %s, slid clear of what it would stand through (it was %s)"
			% [role, JSON.stringify(p), JSON.stringify(was)])
		_store().take_facet(String(role), SetPlaces.FACET, p)
		_read = places_all()
		version += 1
		moved.emit(false)
		if makes.panel != null:
			makes.panel.touch()


## Whether role [param role]'s last place change can be undone.
func can_undo_place(role: String) -> bool:
	return not (_undo.get(role, []) as Array).is_empty()


## Role [param role]'s last place change undone: back where it was before it. "" done, else why not.
func undo_place(role: String) -> String:
	var back: Array = _undo.get(role, [])
	if back.is_empty():
		return "nothing to undo"
	var p: Dictionary = back.pop_back()
	var err := set_place(role, p, "undone")
	# (the undo is no change to be undone itself)
	(_undo[role] as Array).pop_back()
	return err
