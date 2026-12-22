extends RefCounted
class_name SetMakes

## SetMakes - what plays each thing of a format's set on a note: its makes by role ([PropMakes]), kept on the Format card's
## generic rows ([PartRows], the part `set`) - chosen from the library, or designed by an agent for this note ([RoleDesign]),
## another kind of one when asked (the one before stays in the library).
##
## WHAT THE EPISODE'S PLAN ADDS IS BROUGHT ONTO THE SET (its `adds`, [method SetPart.adds_of]; [method read_adds]): each one no
## make plays yet is designed from the plan's words ([method Designing.role_row]), under the key it is to stand by ([method
## SetPart.free_key]: a room's things are many); its make keeps those words (`asked`), so it is brought once. More may be asked
## for here, in words ([method ask_for]).
##
## EACH EPISODE KEEPS ITS OWN ([EpisodeOwn], where the format's `episode_own` says): one unlocked is designed anew by Generate, or
## - on the set only because someone described it - taken off it ([method drop_unasked]).
##
## Where each is moved is [SetMoves]; its rows are [SetRoles]'. Test: tests/world/episode_locks_check.gd,
## tests/studio/role_choice_check.gd.

## The makes changed: the set stands again with them.
signal changed
## An agent designed what plays [param role], kept as [param name]: to be placed and looked at where it stands ([param pick]: who
## designed it).
signal designed_now(role: String, name: String, pick: Dictionary)

## The format whose set it is ([constant Format.REGISTRY]), and the note's panel, null in a test.
var key := ""
var panel: ReadingPanel = null
## The rows the choices are kept on.
var kept: PartRows
## What its things are designed for: the note's title and the format.
var show := ""
## Role -> the make that plays it, as the rows keep them, made safe.
var makes := {}
## A thing whose design failed -> why.
var errors := {}
## What is asked for and not on the set yet, by the key each is to stand by: `{role, words}`.
var adds := {}

var _plan_adds: Array = []              # what the episode's plan adds, as read: `{thing, words}` each
var _left_out := PackedStringArray()   # the words of what the plan adds and its place has none of
var _own_adds: Array = []               # what was asked for here beyond the plan, as the plan's are


func _init(format: String, rows: PartRows, with: ReadingPanel = null, made_for := "") -> void:
	key = format
	kept = rows
	panel = with
	show = made_for


## The place it is, said in words: "the studio".
func place() -> String:
	return "the " + Registry.label(Format.REGISTRY, key).to_lower() if Format.REGISTRY.has(key) else "the set"


## ...and as a title starts it: "The studio".
func place_title() -> String:
	var p := place()
	return p.substr(0, 1).to_upper() + p.substr(1)


## The makes taken as the rows have them.
func hold() -> void:
	var now: Dictionary = SetPart.makes_of({"makes": kept.value("set", "makes")})
	if now != makes:
		makes = now
		changed.emit()


func _keep(now: Dictionary) -> void:
	if now != kept.value("set", "makes"):
		kept.put("set", "makes", now)
		hold()


## The plan in [param dir] read again for what it adds to the set (its `adds`), and those not on it yet.
func read_adds(dir: String) -> void:
	var path := dir.path_join("plan.json") if not dir.is_empty() else ""
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if not path.is_empty() \
		and FileAccess.file_exists(path) else null
	_left_out = DistributedPart.left_out(dir)
	_plan_adds = Array((plan as Dictionary)["adds"]) if plan is Dictionary and (plan as Dictionary).get("adds") is Array else []
	_take_adds()


## The plan's adds not on the set yet, and those asked for here ([method ask_for]) after them ([member adds]): each a thing the
## set takes once someone describes it, unless a make there
## was brought for the same words, or - a role of one - the role is played already; keyed by where each would stand.
func _take_adds() -> void:
	var now := make_of_all()
	var out := {}
	var words_on := {}
	for c: Variant in now.values():
		words_on[String((c as Dictionary).get("asked", ""))] = true
	_own_adds = _own_adds.filter(func(a: Dictionary) -> bool: return not words_on.has(String(a["words"])))
	for a: Variant in _plan_adds + _own_adds:
		if not (a is Dictionary):
			continue
		var role := String((a as Dictionary).get("thing", ""))
		var words := String((a as Dictionary).get("words", "")).strip_edges()
		if words.is_empty() or words_on.has(words) or not SetPart.asked(key, role):
			continue
		var taken := now.merged(out)
		if not SetPart.many(key, role) and taken.has(role):
			continue
		out[SetPart.free_key(key, role, taken)] = {"role": role, "words": words}
	adds = out


## The words thing [param k] was asked for in (the plan's, or a make brought for them), "" for none.
func asked_words(k: String) -> String:
	if adds.has(k):
		return String((adds[k] as Dictionary)["words"])
	return String(make_of(k).get("asked", ""))


## The names the set's things are placed by: each role's, each of many by its own key ([method SetPlaces.place_names]).
func names() -> Array:
	return SetPlaces.place_names(Format.part_settings(key, "set"), make_of_all())


## The make playing thing [param role] (a role, or a key one of many stands by: `{}`, none chosen, [PropMakes]).
func make_of(role: String) -> Dictionary:
	return (makes.get(role, {}) as Dictionary).duplicate(true)


## Every thing's make, as the block keeps them.
func make_of_all() -> Dictionary:
	return makes.duplicate(true)


## Thing [param role] (a role, or a key one of many stands by) played by [param choice] from now: kept in the block, the playing
## set stood again with it - the words it was asked for in carried to whatever plays it after. "" done, else why not.
func choose(role: String, choice: Dictionary) -> String:
	var r := PropMakes.role_of_key(role)
	if not PropMakes.valid_for(r, choice) or not SetPart.roles_of(key).has(r) or (role != r and not SetPart.many(key, r)):
		return "nothing here takes that"
	var words := asked_words(role)
	var now := make_of_all()
	if choice.is_empty():
		now.erase(role)
	else:
		now[role] = PropMakes.chosen(choice)
		if not words.is_empty():
			(now[role] as Dictionary)["asked"] = words
	errors.erase(role)
	kept.made_anew(role)
	_keep(now)
	adds.erase(role)
	return ""


## Thing [param role] taken off this episode's set: only one on it once someone describes it (a piece, a thing in the room) -
## while the plan asks for it, Generate brings it again. "" done, else why not.
func take_off(role: String) -> String:
	if not SetPart.asked(key, PropMakes.role_of_key(role)) or make_of(role).is_empty():
		return "%s works it: choose another to play it" % place()
	return choose(role, {})


## Whether thing [param role] has a make that can play it now.
func designed(role: String) -> bool:
	return bool(Glance.once([self, "designed", role], _designed.bind(role)))


func _designed(role: String) -> bool:
	var c := make_of(role)
	return not PropMakes.spec(PropMakes.role_of_key(role), c, 1).is_empty()


## The set's things, by key: one on the set only once someone describes it (its set row's `asked`) only once a make plays it or
## the plan adds it ([member adds]) - Generate never designs one nobody asked for.
func set_roles() -> Array:
	return (Glance.once([self, "roles"], _set_roles) as Array).duplicate()


func _set_roles() -> Array:
	var out: Array = SetPart.keys_of(key, make_of_all()).filter(func(r: Variant) -> bool:
		return not SetPart.asked(key, PropMakes.role_of_key(String(r))) or designed(String(r)))
	for k: Variant in adds:
		if not out.has(k):
			out.append(k)
	return out


## Whether each episode keeps its own things here (an episode is up): only then does a thing have a lock.
func keeps_own() -> bool:
	return kept.keeps_own()


## Whether the next episode keeps role [param role]'s make ([EpisodeOwn]).
func locked(role: String) -> bool:
	return kept.locked(role)


## Role [param role]'s make locked ([param on]: the next episode keeps it) or unlocked (a new episode designs another). "" done,
## else why not.
func set_locked(role: String, on: bool) -> String:
	return kept.set_locked(role, on)


## Whether role [param role]'s make came from the episode before, unlocked: Generate designs another for this one (never one on
## the set only once someone describes it: [method drop_unasked]).
func to_replace(role: String) -> bool:
	return kept.to_replace(role) and designed(role) and not SetPart.asked(key, PropMakes.role_of_key(role))


## Whether role [param role] is on the set only once someone describes it and its make came from the episode before, unlocked:
## Generate takes it off this one. One made for the very words this episode's plan has is this episode's, wherever it came from.
## An episode with a plan of its own drops one its plan never asked for wherever it came from, unless a hand locked it.
func to_drop(role: String) -> bool:
	return SetPart.asked(key, PropMakes.role_of_key(role)) and not planned(role) and designed(role) \
		and (kept.to_replace(role) or (not _plan_adds.is_empty() and kept.keeps_own() and not kept.locked(role)))


## Whether what the thing [param role] was made from is what this episode's plan, or someone here, asks for.
func planned(role: String) -> bool:
	var words := asked_words(role)
	return not words.is_empty() and (_plan_adds + _own_adds).any(func(a: Variant) -> bool:
		return a is Dictionary and String((a as Dictionary).get("words", "")).strip_edges() == words.strip_edges())


## Whether the plan asks for the thing [param role], it is made, and the place laid out since has none of it ([method
## DistributedPart.left_out]).
func unplaced(role: String) -> bool:
	return designed(role) and planned(role) and _left_out.has(asked_words(role).strip_edges())


## Each thing on the set only once someone describes it (a set row's `asked`) that came from the episode before unlocked, taken
## off this one on Generate ([method made_generate]): nothing designed in its place nobody asked for.
func drop_unasked() -> void:
	var now := make_of_all()
	var dropped := false
	for role: Variant in now.keys():
		if to_drop(String(role)):
			now.erase(role)
			kept.made_anew(String(role))
			dropped = true
	if dropped:
		_keep(now)


## The episode this one was begun from (its number), "" for none.
func carried_from() -> String:
	var from := kept.carried_from()
	return from if not from.is_empty() else "another episode"


## A thing asked for in [param words] beyond the plan's, by a hand or an agent arranging the scene: the first thing the set takes
## once someone describes it that can take another, designed by an agent now ([method design]). `{name}` the key it will stand by,
## else `{error}`.
func ask_for(words: String) -> Dictionary:
	var said := words.strip_edges()
	if said.is_empty():
		return {"error": "it is not described"}
	var role := ""
	for r: Variant in SetPart.roles_of(key):
		if SetPart.asked(key, String(r)) and (SetPart.many(key, String(r)) or (not designed(String(r)) and not adds.has(r))):
			role = String(r)
			break
	if role.is_empty():
		return {"error": "%s takes nothing more" % place()}
	if _name_asked(said).is_empty():
		_own_adds.append({"thing": role, "words": said})
		_take_adds()
	var named := _name_asked(said)
	if named.is_empty() or designed(named):
		return {"error": "one described so stands there already"}
	design(named)
	return {"name": named}


## The key the thing asked for in [param words] is to stand by ([member adds]), "" for none.
func _name_asked(words: String) -> String:
	for k: Variant in adds:
		if String((adds[k] as Dictionary)["words"]) == words:
			return String(k)
	return ""


## What is asked for and not standing yet: `[{name, words}]`, each being designed or waiting for Generate.
func making() -> Array:
	var out: Array = []
	for k: Variant in adds:
		out.append({"name": String(k), "words": String((adds[k] as Dictionary)["words"])})
	return out


## The key [method design] runs role [param role]'s design under ([member Designing.running]).
func design_key(role: String) -> String:
	return "%s|%s" % [show.get_slice(":", 0), role]


## Thing [param role] (a role, or a key one of many stands by) designed by an agent and played by what it makes - one asked for in
## words (the plan's, [method asked_words]) designed from them; [param another] asks for another kind of the make playing it now
## (which stays in the library).
func design(role: String, another := false) -> void:
	if Designing.running.has(design_key(role)):
		return
	errors.erase(role)
	var others: Array = []
	for r: Variant in SetPart.keys_of(key, make_of_all()):
		var e := ThingLibrary.read(String(make_of(String(r)).get("kept", "")))
		if String(r) != role and not e.is_empty():
			others.append({"name": String(e["name"]), "line": String(e.get("line", ""))})
	var was := {}
	if another:
		var e := ThingLibrary.read(String(make_of(role).get("kept", "")))
		if not e.is_empty():
			was = {"name": String(e["name"]), "line": String(e.get("line", ""))}
	var pick := Asking.who("designer")
	var words := asked_words(role)
	var r := PropMakes.role_of_key(role)
	var got: Dictionary = await Designing.design(design_key(role), r, show, pick, others, was,
		Designing.role_row(r, words) if not words.is_empty() else {})
	if not is_instance_valid(kept):
		return
	if not got.has("name"):
		if not Designing.STOPPED.has(got.get("error")):
			errors[role] = String(got.get("error", "it could not be designed"))
		return
	var name := String(got["name"])
	if not words.is_empty() and asked_words(role).is_empty():
		adds[role] = {"role": r, "words": words}
	choose(role, {"kept": name})
	designed_now.emit(role, name, pick)


## What the episode in [param dir] has made already of what its plan added: `{thing, words}` for each of the plan's adds whose
## words a make of its own was brought for ([constant EpisodeOwn.FILE]'s `set.makes`, their `asked`). Told to a plan made again,
## so a thing still wanted is asked for in the same words and is brought back as it was, never designed again ([method planned]).
static func made_here(dir: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not dir is String or (dir as String).is_empty():
		return out
	var plan := DataPath.record(JSON.parse_string(FileAccess.get_file_as_string((dir as String).path_join("plan.json")))
		if FileAccess.file_exists((dir as String).path_join("plan.json")) else null)
	var makes := DataPath.record(DataPath.record(EpisodeOwn.read(dir as String).get("rows")).get("set.makes"))
	var asked := {}
	for m: Variant in makes.values():
		if m is Dictionary:
			asked[String((m as Dictionary).get("asked", "")).strip_edges()] = true
	for a: Variant in (plan.get("adds", []) as Array) if plan.get("adds") is Array else []:
		var add := DataPath.record(a)
		if asked.has(String(add.get("words", "")).strip_edges()):
			out.append({"thing": String(add.get("thing", "")), "words": String(add["words"])})
	return out
