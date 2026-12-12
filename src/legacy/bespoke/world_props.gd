extends PropSection
class_name WorldProps

## WorldProps - the studio's things on a note's Props card ([WorldRows], next/studio.md): an entry for each thing the studio works
## - the camera, its tripod, the ring light, the microphone, the blocks, the brush, the green screen - each a role ([PropMakes])
## whose makes an agent designs ([RoleDesign], from the Pipeline card's rows). Choose… opens the Dex on the makes that can play it
## ([MakeShelf]: every prop kept or seen with what the studio works on it); its picture opens it in 3D, where it is refined into
## versions the studio follows ([method refined]) and kept - or placed: a refine is handed the studio it stands in ([method
## scene_of], [SetScene]) and may move, turn and size it there, which is no version. Its entry's fields move, turn and size it by
## hand ([constant SetPlaces.FACET]). The choice and the place are the episode's own ([EpisodeOwn]), and each thing's lock
## says whether the next episode keeps it (locked) or Generate designs another for it (unlocked). A thing on the set only once
## someone describes it (a piece, a thing in the room: the plan's adds, or this card's "+ Add") has an entry once a make plays it,
## and a × that takes it off this episode.


## Where kept and seen props, and every picture, come from.
var library := LibraryProps.seeing(TableEpisode.root)
var _rows: WorldRows
var _lit: Array = []             # [method lit] as worked out for the makes in [member _lit_key]
var _lit_key := "-"
var _adding := {}                # role -> the Dex's shelf of its makes its add button opens ([method adds])


## The studio's things for the Studio format [param rows] (its note's Props card).
func _init(rows: WorldRows = null) -> void:
	_rows = rows


## The group its rows stand under: the format's things.
func groups() -> Array:
	var where := _rows.place() if _rows != null else "the set"
	return [{"key": _rows._key if _rows != null else "set", "label": _rows.place_title() if _rows != null else "The set",
		"tip": "What %s works: each designed by an agent, refined and kept like any prop." % where}]


func rows() -> Array:
	if _rows == null:
		return []
	var out: Array = []
	for k: Variant in SetPart.keys_of(_rows._key, _rows.make_of_all()):
		var role := String(k)
		var row: Dictionary = PropMakes.ROLES[PropMakes.role_of_key(role)]
		var choice := _rows.make_of(role)
		var sp := _spec(role, choice)
		var h := String(sp[0])
		var asked := SetPart.asked(_rows._key, PropMakes.role_of_key(role))
		# (a thing on the set only once someone describes it is listed once one plays it: "+ Add" describes one, [method adds])
		if h.is_empty() and asked:
			continue
		var line := PackedStringArray([String(row["label"])])
		if h.is_empty():
			line.append("not designed yet: Generate on the Pipeline card designs it")
		elif not library.pictures.size_of(h).is_empty():
			line.append(library.pictures.size_of(h))
		if _rows.to_replace(role):
			line.append("unlocked from episode #%s: Generate designs another" % _rows.carried_from())
		elif _rows.to_drop(role):
			line.append("unlocked from episode #%s: Generate takes it off" % _rows.carried_from())
		if not _rows.asked_words(role).is_empty():
			line.append("asked for: %s" % _rows.asked_words(role))
		out.append({"key": "role:" + role, "name": PropMakes.name_of(PropMakes.role_of_key(role), choice) if not h.is_empty()
			else String(row["label"]),
			"line": " - ".join(line), "tip": String(row["blurb"]), "group": _rows._key,
			"picture": library.pictures.of(h, sp[1], sp[2]) if not h.is_empty() else null,
			"verbs": _verbs(role),
			"fields": SetPlaces.fields(), "values": _rows.place_of(role)})
		if asked:
			out[-1]["remove_tip"] = "Take it off this episode's set (its prop stays in your library). While the plan asks for it, Generate brings it again."
		else:
			out[-1]["remove_off"] = "%s works it: Choose… another to play it, or design another on the Pipeline card." \
				% _rows.place_title()
		# (its lock, where each episode keeps its own things)
		if _rows.keeps_own() and not h.is_empty():
			var on := _rows.locked(role)
			out[-1]["locked"] = on
			out[-1]["lock_tip"] = PropSection.lock_tip(on, _rows.to_replace(role) or _rows.to_drop(role), _anew(role))
	return out


func lock_of(key: String) -> Dictionary:
	var role := _role_of(key)
	if role.is_empty() or _rows == null or not _rows.keeps_own():
		return {}
	var on := _rows.locked(role)
	return {"locked": on, "lock_tip": PropSection.lock_tip(on, _rows.to_replace(role) or _rows.to_drop(role), _anew(role))}


## What a new episode does in place of role [param role]'s make, unlocked: designs another, or - one on the set only once someone
## describes it - leaves it off.
func _anew(role: String) -> String:
	return "leaves it off" if SetPart.asked(_rows._key, PropMakes.role_of_key(role)) else "designs another"


## Row [param key]'s thing taken off this episode's set: one on it only once someone describes it. "" done, else why not.
func remove(key: String) -> String:
	var role := _role_of(key)
	if role.is_empty() or _rows == null:
		return "nothing here takes it off"
	return _rows.take_off(role)


## The add button under the rows: for the first thing on the set only once someone describes it that it can take another of (a
## piece while none plays it; a thing in the room, any number) - it opens the Dex on that thing's makes, where "New…" describes
## one for an agent to design ([MakeShelf]), and what is picked stands under a key of its own. {} while there is none.
func adds() -> Dictionary:
	if _rows == null:
		return {}
	for role: Variant in SetPart.roles_of(_rows._key):
		var r := String(role)
		if not SetPart.asked(_rows._key, r) or (not SetPart.many(_rows._key, r) and _rows.designed(r)):
			continue
		var k := SetPart.free_key(_rows._key, r, _rows.make_of_all())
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
	var role := _role_of(key)
	if role.is_empty() or _rows == null:
		return "nothing here takes that"
	return _rows.set_locked(role, on)


## A thing's buttons: Choose… another make, and - where it is moved - put back where the studio stands it.
func _verbs(role: String) -> Array:
	var out: Array = [{"key": "choose", "label": "Choose…", "opens": true,
		"tip": "Pick another to play this part, from your library. Whichever it is, %s works it the same way." % _rows.place()}]
	if _rows.can_undo_place(role):
		out.append({"key": "undo", "label": "Undo move", "tip": "Its last move, turn or size taken back, one at a time."})
	if not _rows.place_of(role).is_empty():
		out.append({"key": "home", "label": "Its own place", "tip": "Back where %s stands it: its move, turn and size undone."
			% _rows.place()})
	return out


func act(key: String, verb: String) -> String:
	var role := _role_of(key)
	if role.is_empty() or _rows == null:
		return "nothing here does that"
	if verb == "home":
		return _rows.set_place(role, {}, "put back where %s stands it" % _rows.place())
	if verb == "undo":
		return _rows.undo_place(role)
	return "nothing here does that"


## A thing moved, turned or sized here by hand: its place in this note, never a version of its prop.
func set_field(key: String, field: String, value: Variant) -> String:
	var role := _role_of(key)
	if role.is_empty() or _rows == null or not SetPlaces.fields().has(field):
		return "nothing here is placed"
	var place := _rows.place_of(role)
	if value == null:
		place.erase(field)
	else:
		place[field] = value
	return _rows.set_place(role, place, "its %s set on the Props card" % field)


## The set a thing stands in, for a refine that may place it ([method PropSection.scene_of]): where it is, how to place it and
## the set's other things with it (by their roles), and how it looks now - measured and pictured from the note's makes and
## places ([method WorldRows.look]: `cameras` where it is the studio's, told through its cameras).
func scene_of(key: String) -> Dictionary:
	var role := _role_of(key)
	if role.is_empty() or _rows == null:
		return {}
	var fmt := _rows
	var plays := PropMakes.role_of_key(role)
	return {"role": role, "fields": SetPlaces.fields(),
		"now": func() -> Dictionary: return fmt.place_of(role),
		"roles": func() -> Array: return (fmt._names() as Array).map(func(r: Variant) -> Dictionary:
			return {"role": String(r), "label": String((PropMakes.ROLES.get(PropMakes.role_of_key(String(r)),
				{"label": r}) as Dictionary)["label"]).to_lower(), "now": fmt.place_of(String(r))}),
		"needs": RoleDesign.needs_text(plays), "cameras": not HandsPart.of(fmt._key).is_empty(),
		"lacks": func(thing: Dictionary) -> PackedStringArray: return PropMakes.missing(plays, thing, true),
		"place": func(place: Dictionary) -> String: return fmt.set_place(role, place, "by a refine of the %s" % role),
		"place_role": func(other: String, place: Dictionary) -> String: return fmt.set_place(other, place, "by a refine of the %s" % role),
		"look": func(dir: String, draft: Dictionary) -> Dictionary:
			# (a draft that lacks what the set works would not be played: the set is looked at as it stands)
			var plays_draft := not draft.is_empty() and PropMakes.fits(plays, draft["thing"])
			var seen := await fmt.look(role, dir, -1.0, draft if plays_draft else {})
			return seen.merged({"drafted": plays_draft})}


## The whole set, for the card's Refine… ([method PropSection.refines_all], [SceneTools]): a conversation kept with the note in
## which the note's Designer looks at the set, places any of its things, asks for more in words and takes things off.
func refines_all() -> Dictionary:
	if _rows == null or _rows._folder.is_empty():
		return {}
	var where := _rows.place()
	return {"chat": SceneTools.chat(TextRefine.folder_for(_rows._folder, "scene-" + _rows._key), _scene,
		_rows._show.get_slice(":", 0)),
		"what": where,
		"tip": "Have an agent rework all of %s as you say: where its things stand, more of them, fewer. It looks at the whole of it as it works; every move is a step you can undo on the thing's own entry." % where}


## The set as the card's Refine… works on it ([SceneTools]'s `scene`).
func _scene() -> Dictionary:
	if _rows == null:
		return {}
	var fmt := _rows
	var takes := ""
	for r: Variant in SetPart.roles_of(fmt._key):
		if SetPart.asked(fmt._key, String(r)) and SetPart.many(fmt._key, String(r)):
			takes = String((PropMakes.ROLES[String(r)] as Dictionary)["label"]).to_lower()
			break
	return {"place": fmt.place(), "fields": SetPlaces.fields(), "takes": takes,
		"things": func() -> Array:
			var out: Array = []
			for n: Variant in fmt._names():
				if not fmt.designed(String(n)):
					continue
				out.append({"name": String(n),
					"what": PropMakes.name_of(PropMakes.role_of_key(String(n)), fmt.make_of(String(n))),
					"asked": fmt.asked_words(String(n)), "now": fmt.place_of(String(n))})
			return out,
		"making": func() -> Array: return fmt.making(),
		"look": func(thing: String, dir: String, at: float) -> Dictionary: return await fmt.look(thing, dir, at),
		"place_all": func(places: Dictionary) -> Dictionary: return await fmt.place_all(places, "by a refine of %s" % fmt.place()),
		"add": func(words: String, at: Dictionary) -> Dictionary: return fmt.ask_for(words, at),
		"remove": func(name: String) -> String: return fmt.take_off(name)}


func choices(key: String) -> PropSection:
	var role := _role_of(key)
	if role.is_empty():
		return null
	var shelf := MakeShelf.of(role, 1, library, _rows, func() -> Dictionary: return _rows.make_of(role))
	# (a thing on the set only once someone describes it is described here, and designed from those words)
	if shelf != null and SetPart.asked(_rows._key, PropMakes.role_of_key(role)):
		shelf.show = _rows._show
	return shelf


func prop_of(key: String) -> Dictionary:
	var role := _role_of(key)
	if role.is_empty() or _rows == null:
		return {}
	var choice := _rows.make_of(role)
	var sp := _spec(role, choice)
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": PropMakes.name_of(PropMakes.role_of_key(role), choice), "thing": sp[1], "materials": sp[2],
		"hash": String(sp[0])}


func model_of(key: String) -> Dictionary:
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


## A thing's prop is said, kept, to be what the part is.
func keep_line(key: String) -> String:
	var role := PropMakes.role_of_key(_role_of(key))
	return String((PropMakes.ROLES[role] as Dictionary)["blurb"]) if PropMakes.ROLES.has(role) else ""


func versions_of() -> PropVersions:
	return library.versions_of()


## A thing refined is played by the prop kept from it, every version of which the studio then follows - where the version used
## still has what the studio works on it ([method PropMakes.choose_kept]); one that lacks it leaves the choice as it was, saying
## what.
func refined(key: String, name: String) -> String:
	var role := _role_of(key)
	if _rows == null or role.is_empty():
		return ""
	var r := PropMakes.choose_kept(PropMakes.role_of_key(role), name, _rows.make_of(role))
	if not String(r["why"]).is_empty():
		return "%s, so %s cannot work it" % [r["why"], _rows.place()]
	return _rows.choose(role, r["choice"]) if bool(r["changed"]) else ""


func pictures_from() -> Object:
	return library.pictures


## The set's things whose make throws light - the ring light's, a candle's, any other's ([method Props.lights_of]) - each tuned on
## the Environment card by its role ([method Surroundings.share_of], the studio (data/formats/studio.json)). Worked out again only
## when the makes change (the Environment card asks every second; a kept make carries its version, [method PropMakes.chosen]).
func lit() -> Array:
	if _rows == null:
		return []
	var key := str(_rows.make_of_all())
	if key == _lit_key:
		return _lit
	var out: Array = []
	for role: Variant in SetPart.keys_of(_rows._key, _rows.make_of_all()):
		var sp := _spec(String(role), _rows.make_of(String(role)))
		var throws := Props.lights_of(sp[1])
		if not throws.is_empty():
			# (named as its row on the Props card is: the make kept, else what the role is)
			out.append({"key": String(role), "row": "role:" + String(role), "burns": throws["burns"],
				"name": PropMakes.name_of(PropMakes.role_of_key(String(role)), _rows.make_of(String(role)))})
	_lit_key = key
	_lit = out
	return out


## The pictures being taken waited for: before what holds this section goes.
func settle() -> void:
	if library != null:
		library.settle()


## The thing row [param key] stands for (a role, or a key one of many stands by), "" for none.
func _role_of(key: String) -> String:
	if _rows == null or not key.begins_with("role:"):
		return ""
	var k := key.substr(5)
	var r := PropMakes.role_of_key(k)
	return k if SetPart.roles_of(_rows._key).has(r) and (k == r or SetPart.many(_rows._key, r)) else ""


## Role [param role]'s make for [param choice] as written, worked out once (a kept one again once its file changes, [method
## PropMakes.now_key]): `[hash, thing, materials]`.
func _spec(role: String, choice: Dictionary) -> Array:
	var plays := PropMakes.role_of_key(role)
	return made_once("%s|%s" % [plays, PropMakes.now_key(choice)], func() -> Array:
		return PropMakes.written(PropMakes.spec(plays, choice, 1)))
