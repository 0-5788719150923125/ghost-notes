extends RoleProps
class_name SetRoles

## SetRoles - the things of a format's set on a note's Props card: an entry for each role the set works, played by a make an agent
## designs ([RoleDesign], from the Pipeline card's rows) or one picked - Choose… opens the Dex on the makes that can play it
## ([MakeShelf]). Its picture opens it in 3D, where it is refined into versions the set follows ([method refined]) or placed: a
## refine is handed the set it stands in ([method scene_of], [SetSeen]) and may move, turn and size it there, which is no version.
## Its fields move it by hand ([constant SetPlaces.FACET]).
##
## The choice and the place are the episode's own ([EpisodeOwn]), and each thing's lock says whether the next keeps it or Generate
## designs another. A thing on the set only once someone describes it (the plan's adds, or "+ Add" here) has an entry once a make
## plays it, and a × that takes it off this episode. One an agent designed is placed where it was asked for, then looked at where
## it stands and put right ([method _check]).
##
## The everyday things a place laid out in rows is made with are listed too, to be looked at ([method shipped_rows]).
##
## Over what plays each thing ([SetMakes]) and where each is moved ([SetMoves]). Test: tests/studio/role_choice_check.gd.

## How the key of an everyday thing's entry begins ([method shipped_rows]).
const SHIPPED := "shipped:"

var makes: SetMakes
var moves: SetMoves
var seen: SetSeen
var _folder := ""                # the note's, where the whole set's Refine conversation is kept
var _adding := {}                # role -> the Dex's shelf of its makes its add button opens ([method adds])
var _used := {}                  # the everyday things its place copies ([method shipped_in]), as last looked up...
var _used_in := {}               # ...of which place
var _used_with := 0              # ...beside which makes
var _places_due := {}            # a thing asked for with a place -> the place, kept once a make plays it
var _version := 0                   # what number its rows are at: every change to what they are read from moves it on


func _init(of: SetMakes, at: SetMoves, folder := "") -> void:
	makes = of
	moves = at
	seen = SetSeen.new(of, at)
	_folder = folder
	library.seen_root = Episode.root
	choose_tip = "Pick another to play this part, from your library. Whichever it is, %s works it the same way." % makes.place()
	lacking = "%s cannot work it" % makes.place()
	makes.designed_now.connect(_designed)


func things() -> Array:
	return SetPart.keys_of(makes.key, makes.make_of_all())


func make_of(thing := "") -> Dictionary:
	return makes.make_of(thing)


func choose(thing: String, choice: Dictionary) -> String:
	_version += 1
	return makes.choose(thing, choice)


## Its rows changed under it: read again on the next look.
func bump() -> void:
	_version += 1


## What number its rows are at: a change of anything they are read from ([member _version], [member moves]), and what designing
## them says now ([Designing]).
func version() -> int:
	var lines: Array = []
	for k: Variant in Designing.running:
		lines.append([String(k), String((Designing.running[k] as Dictionary).get("line", ""))])
	lines.sort()
	return hash([_version, moves.version, lines])


## The group its rows stand under: the format's things.
func groups() -> Array:
	var where := makes.place()
	return [{"key": makes.key, "label": makes.place_title(),
		"tip": "What %s works: each designed by an agent, refined and kept like any prop." % where}]


func busy() -> bool:
	return not Designing.running.is_empty()


func rows() -> Array:
	var out: Array = []
	for role: String in things():
		var asked := SetPart.asked(makes.key, PropMakes.role_of_key(role))
		var designed := not String(spec_of(role, makes.make_of(role))[0]).is_empty()
		# (a thing on the set only once someone describes it is listed once one plays it: "+ Add" describes one, [method adds])
		if not designed and asked:
			continue
		var row := role_row(role, makes.key)
		out.append(row)
		if not designed:
			row["name"] = String((PropMakes.ROLES[PropMakes.role_of_key(role)] as Dictionary)["label"])
			row["line"] += " - not designed yet: Generate on the Pipeline card designs it"
		if makes.to_replace(role):
			row["line"] += " - unlocked from %s: Generate designs another" % makes.carried_from()
		elif makes.to_drop(role):
			row["line"] += " - unlocked from %s: Generate takes it off" % makes.carried_from()
		if not makes.asked_words(role).is_empty():
			row["line"] += " - asked for: %s" % makes.asked_words(role)
		(row["verbs"] as Array).append_array(_verbs(role))
		row.merge({"fields": SetPlaces.fields(), "values": moves.place_of(role)})
		if asked:
			row["remove_tip"] = "Take it off this episode's set (its prop stays in your library). While the plan asks for it, Generate brings it again."
		else:
			row["remove_off"] = "%s works it: Choose… another to play it, or design another on the Pipeline card." \
				% makes.place_title()
		# (its lock, where each episode keeps its own things)
		if designed:
			row.merge(lock_of("role:" + role))
	var at := makes.panel.episode_feed() if makes.panel != null and is_instance_valid(makes.panel) else null
	out.append_array(shipped_rows(PlacedRows.file_in(at.folder() if at != null else "")))
	return out


## An entry for each everyday thing ([method PropMakes.common]) the rows of [param file] copy, saying which: looked at in 3D like
## any other, its rows tuned on the cards they are on ([PlacedRows]).
func shipped_rows(file: Dictionary) -> Array:
	# (a place is one object until its file changes: what it copies is looked up once)
	var played := hash(makes.makes.keys())
	if not Files.same_held(file, _used_in) or played != _used_with:
		_used_in = file
		_used_with = played
		_used = shipped_in(file, makes.makes)
	var used := _used
	var out: Array = []
	for thing: String in used:
		var sp := _shipped(thing)
		if (sp[1] as Dictionary).is_empty():
			continue
		out.append({"key": SHIPPED + thing, "name": thing.capitalize(), "group": makes.key,
			"line": said_of(", ".join(used[thing] as PackedStringArray), String(sp[0])), "tip": String(PropMakes.common()[thing]),
			"picture": library.pictures.of(String(sp[0]), sp[1], sp[2]),
			"remove_off": "It comes with Ghost Notes, and the place is laid out with it."})
	return out


func make_of_all() -> Dictionary:
	return makes.make_of_all()


## The everyday things the rows of [param file] copy that no make of [param played] stands in for: each with the names of those
## rows. A row of living figures copies none: its figures are its own.
static func shipped_in(file: Dictionary, played: Dictionary) -> Dictionary:
	var out := {}
	for row: Dictionary in Distribution.rows_of(file):
		if not String(DataPath.record(row.get("acts")).get("figure", "")).is_empty():
			continue
		for m: Dictionary in row["members"]:
			var thing := String(m["thing"])
			if not PropMakes.common().has(thing) or played.has(thing):
				continue
			var names: PackedStringArray = out.get(thing, PackedStringArray())
			var named := String(row["label"]) if not String(row["label"]).is_empty() else String(row["key"])
			if not names.has(named):
				names.append(named)
			out[thing] = names
	return out


func _shipped(thing: String) -> Array:
	return PropMakes.shipped_written(thing)


func prop_of(key: String) -> Dictionary:
	if not key.begins_with(SHIPPED):
		return super(key)
	var thing := key.trim_prefix(SHIPPED)
	var sp := _shipped(thing)
	return {"name": thing.capitalize(), "thing": sp[1], "materials": sp[2], "hash": String(sp[0])} \
		if not (sp[1] as Dictionary).is_empty() else {}


func lock_of(key: String) -> Dictionary:
	var role := thing_of(key)
	if role.is_empty() or not makes.keeps_own():
		return {}
	var on := makes.locked(role)
	return {"locked": on, "lock_tip": PropSection.lock_tip(on, makes.to_replace(role) or makes.to_drop(role), _anew(role))}


## What a new episode does in place of role [param role]'s make, unlocked: designs another, or - one on the set only once someone
## describes it - leaves it off.
func _anew(role: String) -> String:
	return "leaves it off" if SetPart.asked(makes.key, PropMakes.role_of_key(role)) else "designs another"


## Row [param key]'s thing taken off this episode's set: one on it only once someone describes it. "" done, else why not.
func remove(key: String) -> String:
	var role := thing_of(key)
	if role.is_empty():
		return "nothing here takes it off"
	_version += 1
	return makes.take_off(role)


## The add button under the rows: for the first thing on the set only once someone describes it that it can take another of (a
## piece while none plays it; a thing in the room, any number) - it opens the Dex on that thing's makes, where "New…" describes
## one for an agent to design ([MakeShelf]), and what is picked stands under a key of its own. {} while there is none.
func adds() -> Dictionary:
	for role: Variant in SetPart.roles_of(makes.key):
		var r := String(role)
		if not SetPart.asked(makes.key, r) or (not SetPart.many(makes.key, r) and makes.designed(r)):
			continue
		var k := SetPart.free_key(makes.key, r, makes.make_of_all())
		var label := String((PropMakes.ROLES[r] as Dictionary)["label"]).to_lower().trim_prefix("the ").trim_prefix("a ")
		if not _adding.has(k):
			_adding.clear()
			_adding[k] = choices("role:" + k)
		return {"label": "+ Add a %s" % label, "shelf": _adding[k],
			"tip": "Bring a %s into this episode: pick one from your library, or describe one with New… and an agent designs it."
				% label}
	return {}


## Row [param key]'s thing locked ([param on]: the next episode keeps it) or unlocked. "" done, else why not.
func set_locked(key: String, on: bool) -> String:
	var role := thing_of(key)
	if role.is_empty():
		return "nothing here takes that"
	_version += 1
	return makes.set_locked(role, on)


## A moved thing's buttons: its last move taken back, and put back where the set stands it.
func _verbs(role: String) -> Array:
	var out: Array = []
	if moves.can_undo_place(role):
		out.append({"key": "undo", "label": "Undo move", "tip": "Its last move, turn or size taken back, one at a time."})
	if not moves.place_of(role).is_empty():
		out.append({"key": "home", "label": "Its own place", "tip": "Back where %s stands it: its move, turn and size undone."
			% makes.place()})
	return out


func act(key: String, verb: String) -> String:
	var role := thing_of(key)
	if role.is_empty():
		return "nothing here does that"
	if verb == "home":
		return moves.set_place(role, {}, "put back where %s stands it" % makes.place())
	if verb == "undo":
		return moves.undo_place(role)
	return "nothing here does that"


## A thing moved, turned or sized here by hand: its place in this note, never a version of its prop.
func set_field(key: String, field: String, value: Variant) -> String:
	var role := thing_of(key)
	if role.is_empty() or not SetPlaces.fields().has(field):
		return "nothing here is placed"
	var place := moves.place_of(role)
	if value == null:
		place.erase(field)
	else:
		place[field] = value
	return moves.set_place(role, place, "its %s set on the Props card" % field)


## The set a thing stands in, for a refine that may place it ([method PropSection.scene_of]): where it is, how to place it and
## the set's other things with it (by their roles), and how it looks now - measured and pictured from the note's makes and
## places ([method SetSeen.look]: `cameras` where it is the set's, told through its cameras). A thing the set never stands
## ([method SetPart.stands_it]) has only what the scene works on it: there is nowhere to look at it or to place it.
func scene_of(key: String) -> Dictionary:
	var role := thing_of(key)
	if role.is_empty():
		return {}
	var plays := PropMakes.role_of_key(role)
	if not SetPart.stands_it(makes.key, role):
		return {"role": role, "needs": Designing.needs_text(plays),
			"lacks": func(thing: Dictionary) -> PackedStringArray: return PropMakes.missing(plays, thing, true)}
	return {"role": role, "fields": SetPlaces.fields(),
		"now": func() -> Dictionary: return moves.place_of(role),
		"roles": func() -> Array: return (makes.names() as Array).map(func(r: Variant) -> Dictionary:
			return {"role": String(r), "label": String((PropMakes.ROLES.get(PropMakes.role_of_key(String(r)),
				{"label": r}) as Dictionary)["label"]).to_lower(), "now": moves.place_of(String(r))}),
		"needs": Designing.needs_text(plays), "cameras": not HandsPart.of(makes.key).is_empty(),
		"lacks": func(thing: Dictionary) -> PackedStringArray: return PropMakes.missing(plays, thing, true),
		"place": func(place: Dictionary) -> String: return moves.set_place(role, place, "by a refine of the %s" % role),
		"place_role": func(other: String, place: Dictionary) -> String: return moves.set_place(other, place, "by a refine of the %s" % role),
		"look": func(dir: String, draft: Dictionary) -> Dictionary:
			# (a draft that lacks what the set works would not be played: the set is looked at as it stands)
			var plays_draft := not draft.is_empty() and PropMakes.fits(plays, draft["thing"])
			var got := await seen.look(role, dir, -1.0, draft if plays_draft else {})
			return got.merged({"drafted": plays_draft})}


## The whole set, for the card's Refine… ([method PropSection.refines_all], [SceneTools]): a conversation kept with the note in
## which the note's Designer looks at the set, places any of its things, asks for more in words and takes things off.
func refines_all() -> Dictionary:
	if _folder.is_empty() or not Asking.offers("scene_talk"):
		return {}
	var where := makes.place()
	return {"chat": Asking.ask("scene_talk", [TextRefine.folder_for(_folder, "scene-" + makes.key), _scene,
		makes.show.get_slice(":", 0)]),
		"what": where,
		"tip": "Have an agent rework all of %s as you say: where its things stand, more of them, fewer. It looks at the whole of it as it works; every move is a step you can undo on the thing's own entry." % where}


## The set as the card's Refine… works on it ([SceneTools]'s `scene`).
func _scene() -> Dictionary:
	var takes := ""
	for r: Variant in SetPart.roles_of(makes.key):
		if SetPart.asked(makes.key, String(r)) and SetPart.many(makes.key, String(r)):
			takes = String((PropMakes.ROLES[String(r)] as Dictionary)["label"]).to_lower()
			break
	return {"place": makes.place(), "fields": SetPlaces.fields(), "takes": takes,
		"things": func() -> Array:
			var out: Array = []
			for n: Variant in makes.names():
				if not makes.designed(String(n)):
					continue
				out.append({"name": String(n),
					"what": PropMakes.name_of(PropMakes.role_of_key(String(n)), makes.make_of(String(n))),
					"asked": makes.asked_words(String(n)), "now": moves.place_of(String(n))})
			return out,
		"making": func() -> Array: return makes.making(),
		"look": func(thing: String, dir: String, at: float) -> Dictionary: return await seen.look(thing, dir, at),
		"place_all": func(places: Dictionary) -> Dictionary: return await seen.place_all(places, "by a refine of %s" % makes.place()),
		"add": func(words: String, at: Dictionary) -> Dictionary: return ask_for(words, at),
		"remove": func(name: String) -> String: return _took_off(name)}


func _took_off(name: String) -> String:
	_version += 1
	return makes.take_off(name)


func choices(key: String) -> PropSection:
	var role := thing_of(key)
	var shelf := super(key) as MakeShelf
	# (a thing on the set only once someone describes it is described here, and designed from those words)
	if shelf != null and SetPart.asked(makes.key, PropMakes.role_of_key(role)):
		shelf.show = makes.show
	return shelf


## The thing row [param key] stands for (a role, or a key one of many stands by), "" for none.
func thing_of(key: String) -> String:
	if not key.begins_with("role:"):
		return ""
	var k := key.substr(5)
	var r := PropMakes.role_of_key(k)
	return k if SetPart.roles_of(makes.key).has(r) and (k == r or SetPart.many(makes.key, r)) else ""


# --- one just designed -------------------------------------------------------------------------------------------------------

## A thing asked for in [param words], placed at [param at] (a place, [method SetSeen.place_all]'s) once a make plays it ([method
## SetMakes.ask_for]).
func ask_for(words: String, at := {}) -> Dictionary:
	_version += 1
	var got := makes.ask_for(words)
	if got.has("name") and not at.is_empty():
		_places_due[got["name"]] = at.duplicate(true)
	return got


# What an agent designed for [param role], kept as [param name]: placed where it was asked for, then looked at there.
func _designed(role: String, name: String, pick: Dictionary) -> void:
	_version += 1
	var placed := _places_due.has(role)
	if placed:
		var due: Dictionary = _places_due[role]
		_places_due.erase(role)
		await seen.place_all({role: due}, "where it was asked for")
	await _check(role, name, pick, placed)
	_version += 1


# It looked at where the set stands it, by [param pick]: shown the prop and the set round it ([SceneLook]), it puts right what is
# wrong - a point, a size, how it rests - as a refine does: a corrected version used, a place kept - but for one [param placed]
# where it was asked for. One the set never stands ([method SetPart.stands_it]) is looked at by itself.
func _check(role: String, name: String, pick: Dictionary, placed := false) -> void:
	var versions := library.versions_of()
	var e := ThingLibrary.read(name)
	if e.is_empty() or versions == null or not is_instance_valid(makes.kept):
		return
	var key := makes.design_key(role)
	var stood := SetPart.stands_it(makes.key, role)
	var looking := "looking at it in %s" % makes.place() if stood else "looking at it as built"
	Designing.running[key] = {"line": looking}
	var ask := Rules.say("table/prop_refiner.check", {"place": makes.place(), "asked": makes.asked_words(role),
		"has_asked": not makes.asked_words(role).is_empty() and not placed, "placed": placed}) if stood \
		else Rules.say("table/prop_refiner.check_alone", {"place": makes.place(), "asked": makes.asked_words(role),
			"has_asked": not makes.asked_words(role).is_empty()})
	var got: Dictionary = await versions.refine(name, ThingLibrary.used_of(e), ask, pick,
		func(line: String) -> void: Designing.running[key] = {"line": "%s: %s" % [looking, line]},
		scene_of("role:" + role), "Look at it where it stands in %s and put right whatever is wrong." % makes.place() if stood
			else "Look at it as built and put right whatever is wrong.")
	Designing.running.erase(key)
	if is_instance_valid(makes.kept) and int(got.get("index", -1)) >= 0:
		ThingLibrary.use_version(name, int(got["index"]))
		library.refresh()
		makes.choose(role, {"kept": String(ThingLibrary.read(name).get("name", name))})
