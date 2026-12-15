extends PropSection
class_name SetProps

## SetProps - the things of an episode's set on the Props card ([PropsCard]), over the set as it is written ([SetWritten]): for
## any show whose pipeline says it has one (its `card`'s `set`).
##
##   Its top     the top and what is laid on it ([SetTop])
##   Used the things on its list, each ticked: unticked, one goes to its `aside` list, which nothing stands and no agent reads -
##               the set is a hand's version then (kept, passed by Generate) and the work done on it goes stale. Its properties
##               are where it is moved ([constant SetPlaces.FACET]): the episode's own ([EpisodeOwn]), never a version of the set,
##               shown where it plays at once and rested where it is next built ([method SetPlaces.of_pay])
##   Set aside   the `aside` list, each unticked: ticked, it is used again
##   Made what other steps modeled or painted for it, each kept in the library as it is made: the lists of the pipeline's `set`
##               (`made`, things; `painted`, pictures), each under a group of its own
##   Worn        the kept ornaments and textures its things wear ([SurfacesWorn])
##
## An entry's × takes the thing off for good, from either list, as a hand's version too.
##
## EACH THING ON IT HAS A PADLOCK ([EpisodeOwn]), open until a hand locks it: locked, the next episode's set has it standing where
## it stood ([method CarriedProps.carried]); unlocked, its maker sets the next without it. A new episode not yet set lists the
## things of the one it was begun from, each locked or not, until Generate sets it, after the show's own, each ticked unless a
## hand leaves it out ([method CarriedProps.show_rows]): a carried thing's × takes it off this episode (unlocked, listed no more),
## and "+ Add a prop" puts a library prop on it, listed under Used and placed when Generate sets it.
##
## Its shelves on the Dex are the library's ([LibraryProps]: kept and seen props), each offered to Use here. A prop's picture is
## taken once and kept by its hash ([PropStudio]); a row's when it first shows.
##
## Test: tests/app/episode_props_check.gd; tests/world/set_written_unit.gd (a show unlike it).

## The lists of things a set keeps -> the group each stands under.
const LISTS := {"things": "used", "aside": "aside"}
## What a row's key begins with -> the list it is on.
const LIST_OF := {"thing": "things", "aside": "aside"}

## The set it lists, the open episode's.
var of_set: SetWritten
var top: SetTop
## The library's shelves, which this section offers to Use, and whose pictures its rows share.
var library := LibraryProps.seeing(Episode.root)

var _hashes := {}                 # a thing's name -> its hash ([method ThingLibrary.hash_of]), for the set as last read
var _hashed := "-"
var _lit: Array = []              # [method lit] as worked out for the set and the models in [member _lit_key]
var _lit_key := "-"
var _models_key := ""
var _models := {}                 # a made list's key -> name -> {thing, materials, hash}, as last read
var _thumbs := StickerThumbs.new()
var _before_key := ""             # the episode and the one it was begun from, as last read
var _before := {}                 # ...that one's set
var _fixed_in := ""               # the show's brief, as last read, and the props it stands on every episode's table
var _fixed_now := {}


func _init(written: SetWritten) -> void:
	of_set = written
	top = SetTop.new(written, library)


## The one of card [param card].
static func of(card: EpisodesCard) -> SetProps:
	return SetProps.new(SetWritten.new(card.hand, card.made_by))


# --- what stands -----------------------------------------------------------------------------------

func groups() -> Array:
	var it := of_set.called
	var out: Array = [top.group(),
		{"key": "used", "label": "Used", "tip": "What this episode's %s uses. Untick one to set it aside: the %s is then yours, and the work done on it is blocked again on Generate." % [it, it]},
		{"key": "aside", "label": "Set aside", "tip": "Taken off this episode's %s and kept here: tick one to use it again."
			% it}]
	return out + (of_set.of.get("groups", []) as Array) + [SurfacesWorn.GROUP]


func rows() -> Array:
	of_set.read()
	var out: Array = top.rows()
	var mats := of_set.materials()
	var pics := library.pictures
	var moved := _moved()
	var keeps := of_set.holds("keeps")
	var own := _own()
	var fixed := _fixed() if keeps else {}
	var mine := CarriedProps.names(fixed)
	for list: String in LISTS:
		for th: Variant in of_set.listed(list):
			if not (th is Dictionary) or String((th as Dictionary).get("name", "")).is_empty():
				continue
			var thing: Dictionary = th
			var name := String(thing["name"])
			var used := list == "things"
			var h := _hash_of(name)
			var row := {"key": ("thing:" if used else "aside:") + name, "name": name, "line": pics.size_of(h),
				"tip": String(thing.get("why", name)), "group": LISTS[list], "picture": pics.of(h, thing, mats), "on": used,
				"on_tip": "Ticked, this episode's %s uses it; unticked, it is set aside and kept here." % of_set.called,
				"verbs": [{"key": "select", "label": "On the plan",
					"tip": "Open it in the timeline's inspector: the %s seen from above, where a drag moves it." % of_set.called}]
						if used else [],
				"remove_tip": "Take it off this episode's %s for good: the %s is then yours, as unticking it makes it."
					% [of_set.called, of_set.called]}
			out.append(row)
			# (a format that sets out its own things stands them where its work puts them)
			if used and keeps:
				row["fields"] = SetPlaces.fields()
				row["values"] = moved.get(name, {})
				row["locked"] = EpisodeOwn.locked(own, name, mine.has(name.to_lower()))
				row["lock_tip"] = PropSection.lock_tip(row["locked"], false,
					CarriedProps.WITHOUT if mine.has(name.to_lower()) else CarriedProps.ANEW)
	out.append_array(_made_rows())
	out.append_array(_painted_rows())
	out.append_array(SurfacesWorn.rows(of_set.raw, library.pictures))
	if of_set.raw.is_empty() and keeps:
		out.append_array(CarriedProps.show_rows(own, fixed, pics))
		out.append_array(CarriedProps.rows(own, _carried(), pics, mine))
	return out


# The show's own props, as its brief stands them ([method CarriedProps.fixed_of]), read again only when the brief changes.
func _fixed() -> Dictionary:
	var now: String = of_set.hand.brief.call()
	if now != _fixed_in:
		_fixed_in = now
		_fixed_now = CarriedProps.fixed_of(now)
	return _fixed_now


func _hash_of(name: String) -> String:
	if _hashed != of_set.key:
		_hashed = of_set.key
		_hashes = {}
		for list: String in LISTS:
			for th: Variant in of_set.listed(list):
				if th is Dictionary:
					_hashes[String((th as Dictionary).get("name", ""))] = ThingLibrary.hash_of(th, of_set.materials())
	return String(_hashes.get(name, ""))


# What the open episode keeps of its own ([EpisodeOwn]), {} for none open.
func _own() -> Dictionary:
	return EpisodeOwn.read(of_set.episode().dir) if of_set.episode() != null else {}


# The set of the episode the open one was begun from, read again only when that changes; {} for none.
func _carried() -> Dictionary:
	var from := String(_own().get("from", ""))
	var now := "%s|%s" % [of_set.episode().dir, from]
	if now != _before_key:
		_before_key = now
		var got: Variant = Episode.at_dir(of_set.episode().dir.get_base_dir().path_join(from)).read_json(of_set.step) \
			if not from.is_empty() else null
		_before = got if got is Dictionary else {}
	return _before


func set_locked(key: String, on: bool) -> String:
	if not of_set.holds("keeps") or not (key.begins_with("thing:") or key.begins_with("carried:")):
		return "nothing here takes that"
	return EpisodeOwn.set_lock(of_set.episode().dir, key.substr(key.find(":") + 1), on)


# --- what other steps made for it ------------------------------------------------------------------------------------------

# The things of each `made` list of the pipeline's `set` (`{key, group, steps, rows}`: the steps that model them, and a read of
# them, each `{name, thing, materials}`), read again only when a file of those changes.
func _read_made() -> Dictionary:
	var ep := of_set.episode()
	if ep == null:
		return {}
	var lists: Array = of_set.of.get("made", [])
	var now := ep.dir
	for one: Dictionary in lists:
		for step: String in one["steps"]:
			now += "|" + (ep.digest(step) if ep.has(step) else "")
	if now == _models_key:
		return _models
	_models_key = now
	_models = {}
	for one: Dictionary in lists:
		var by := {}
		var got: Variant = ep.read_with({"rows": one["rows"]}, {})["rows"] if (one["steps"] as Array).any(ep.has) else null
		for m: Variant in got if got is Array else []:
			if m is Dictionary and (m as Dictionary).get("thing") is Dictionary:
				var mats: Dictionary = m["materials"] if (m as Dictionary).get("materials") is Dictionary else {}
				by[str(m["name"])] = {"thing": m["thing"], "materials": mats, "hash": ThingLibrary.hash_of(m["thing"], mats)}
		_models[one["key"]] = by
	return _models


func _made_rows() -> Array:
	var out: Array = []
	var by := _read_made()
	for one: Dictionary in of_set.of.get("made", []):
		for name: String in by.get(one["key"], {}):
			var m: Dictionary = by[one["key"]][name]
			out.append({"key": "%s:%s" % [one["key"], name], "name": name, "line": "", "tip": name, "group": one["group"],
				"picture": library.pictures.of(String(m["hash"]), m["thing"], m["materials"]), "verbs": [],
					"remove_off": one["again"]})
	return out


# The pictures of each `painted` list (`{key, group, step, named, tip, line}`: the `:K` step that paints one, and reads of it),
# each once made.
func _painted_rows() -> Array:
	var out: Array = []
	var ep := of_set.episode()
	var steps: Array = ep.steps() if ep != null else []
	for one: Dictionary in of_set.of.get("painted", []):
		for step: String in steps:
			if StepPlan.row_of(step, ep.pipeline.rows) != String(one["step"]) or not ep.has(step):
				continue
			var said := ep.read_with({"name": one["named"], "tip": one["tip"], "line": one.get("line", "")}, {},
				StepPlan.k_of(step))
			out.append({"key": "%s:%s" % [one["key"], said["name"]], "name": str(said["name"]), "line": str(said["line"]),
				"tip": str(said["tip"]),
				"group": one["group"], "picture": _thumbs.of(ep.file_of(step)), "remove_off": one["again"]})
	return out


# --- changed by a hand -----------------------------------------------------------------------------------------------------

func refines(key: String) -> bool:
	return key == SetTop.TOP


func set_field(key: String, field: String, value: Variant) -> String:
	if key.begins_with(SetTop.KEY):
		return top.set_field(key, field, value)
	if key.begins_with("thing:") and SetPlaces.fields().has(field) and of_set.holds("keeps"):
		return _set_moved(key.substr(key.find(":") + 1), field, value)
	return "nothing here is tuned"


# Where the open episode's things are moved (`{name: place}`, [constant SetPlaces.FACET]), kept in its folder ([EpisodeOwn]).
func _moved() -> Dictionary:
	return SetPlaces.of_episode(of_set.episode().dir) if of_set.episode() != null else {}


# Thing [param name]'s place with [param field] set to [param value] (null: back to where the set stands it), shown where it plays
# at once ([method SetInspector.move]). "" done, else why not.
func _set_moved(name: String, field: String, value: Variant) -> String:
	return SetInspector.move(of_set.hand, name, RoleProps.told(_moved().get(name, {}), field, value))


func set_on(key: String, on: bool) -> String:
	if key.begins_with("show:"):
		return EpisodeOwn.set_lock(of_set.episode().dir, key.substr(5), on)
	var name := key.substr(key.find(":") + 1)
	var err := move_thing(name, "aside" if on else "things", "things" if on else "aside")
	return _left_out([name], not on) if err.is_empty() else err


# Those of [param gone] that are the show's own left out of this episode however often Generate sets it, and of those begun from
# it ([method CarriedProps.standing]) - or ([param out] off) standing again. "" done, else why not.
func _left_out(gone: Array, out := true) -> String:
	if not of_set.holds("keeps"):
		return ""
	var mine := CarriedProps.names(_fixed())
	var own := _own()
	var now := own
	for name: String in gone:
		if mine.has(name.to_lower()) and EpisodeOwn.locked(own, name) == out:
			now = EpisodeOwn.with_lock(now, name, not out)
	return "" if now == own else EpisodeOwn.write(of_set.episode().dir, now)


func remove(key: String) -> String:
	if key.begins_with(SetTop.KEY):
		return top.remove(key)
	if (key.begins_with("carried:") or key.begins_with("added:")) and of_set.holds("keeps"):
		return EpisodeOwn.write(of_set.episode().dir, CarriedProps.without(_own(), key))
	var name := key.substr(key.find(":") + 1)
	var err := move_thing(name, "aside" if key.begins_with("aside:") else "things", "")
	return _left_out([name]) if err.is_empty() else err


## Thing [param name] moved from the set's [param from] list to its [param to] list (none: off it for good; "things" stands,
## "aside" does not), as a hand writes it. "" written, else why not.
func move_thing(name: String, from: String, to: String) -> String:
	return of_set.change(func(doc: Dictionary) -> String:
		var src: Array = doc[from] if doc.get(from) is Array else []
		for i in src.size():
			if src[i] is Dictionary and String((src[i] as Dictionary).get("name", "")) == name:
				var it: Dictionary = src.pop_at(i)
				doc[from] = src
				if not to.is_empty():
					doc[to] = (doc[to] if doc.get(to) is Array else []) + [it]
				if doc.get("aside") is Array and (doc["aside"] as Array).is_empty():
					doc.erase("aside")
				return ""
		return "%s is not %s" % [name, "set aside" if from == "aside" else "on the %s" % of_set.called])


func act(key: String, verb: String) -> String:
	var kind := key.get_slice(":", 0)
	var name := key.substr(kind.length() + 1)
	if kind == SurfacesWorn.KEY:
		return SurfacesWorn.act(name, verb, of_set.hand.host)
	if key == SetTop.TOP:
		return top.act(verb)
	if verb == "select":
		if kind != "thing":
			return "only what is used can be selected"
		of_set.hand.picked.emit({"thing": name})
		return ""
	return library.act(key, verb)


func prop_of(key: String) -> Dictionary:
	var kind := key.get_slice(":", 0)
	var name := key.substr(kind.length() + 1)
	if LIST_OF.has(kind):
		of_set.read()
		var th := of_set.thing(LIST_OF[kind], name)
		return {"name": name, "thing": th, "materials": of_set.materials(), "hash": _hash_of(name)} if not th.is_empty() else {}
	if kind in ["show", "carried", "added"] and of_set.holds("keeps"):
		return CarriedProps.prop_of(key, _own(), _carried(), _fixed())
	if _read_made().has(kind):
		var m: Dictionary = (_models[kind] as Dictionary).get(name, {})
		return m.merged({"name": name}) if not m.is_empty() else {}
	return library.prop_of(key)


func model_of(key: String) -> Dictionary:
	if key == SetTop.TOP:
		return await top.model()
	var p := prop_of(key)
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"])) if not p.is_empty() else {}


## What this episode's set throws light by ([method Props.lights_of]): each thing on it as it is built - one past the most a set
## lights stands unlit ([method SetPart.described]) and is not listed - and each thing modeled for it, by its name.
func lit() -> Array:
	if of_set.episode() == null:
		return []
	of_set.read()
	var models := _read_made()
	var now := "%s|%s" % [of_set.key, _models_key]
	if now == _lit_key:
		return _lit
	_lit_key = now
	_lit = []
	for th: Dictionary in of_set.made.get("things", []):
		_throws(th, String(th.get("name", "")), "thing")
	for kind: String in models:
		for name: String in models[kind]:
			_throws(models[kind][name]["thing"], name, kind)
	return _lit


func _throws(thing: Dictionary, name: String, kind: String) -> void:
	var throws := Props.lights_of(thing)
	if not throws.is_empty():
		_lit.append({"key": name, "row": "%s:%s" % [kind, name], "burns": throws["burns"], "name": name})


# --- the library's shelves, each offered to Use here -----------------------------------------------------------------------

func shelves() -> Array:
	return library.shelves()


func offers() -> Array:
	return library.offers()


func versions_of() -> PropVersions:
	return library.versions_of()


## A thing refined takes the version of the prop kept from it that is used: its parts, scale and materials, written as a hand's
## version of the set; where it stands, its name, group and why stay. A thing already that version is left alone.
func refined(key: String, name: String) -> String:
	var kind := key.get_slice(":", 0)
	if not LIST_OF.has(kind):
		return ""
	var e := ThingLibrary.read(name)
	if e.is_empty():
		return "%s is not in the library" % name
	of_set.read()
	var mine := key.substr(kind.length() + 1)
	var th := of_set.thing(LIST_OF[kind], mine)
	if th.is_empty() or ThingLibrary.hash_of(th, of_set.materials()) == String(e["hash"]):
		return ""
	return replace_thing(mine, LIST_OF[kind], e)


## Thing [param name] on the set's [param list] ("things", "aside") made the kept prop [param e] ([method ThingLibrary.read]): its
## parts and scale, and the materials they use added as [method ThingLibrary.put_on] adds them, renamed where the set has another
## of the name. "" written, else why not.
func replace_thing(name: String, list: String, e: Dictionary) -> String:
	return of_set.change(func(doc: Dictionary) -> String:
		for it: Variant in doc[list] if doc.get(list) is Array else []:
			if not (it is Dictionary) or String((it as Dictionary).get("name", "")) != name:
				continue
			var th: Dictionary = it
			var put := ThingLibrary.put_on({"things": [], "materials": doc["materials"] if doc.get("materials") is Dictionary
				else {}}, e, null)
			var new: Dictionary = (put["things"] as Array)[0]
			th["parts"] = new["parts"]
			th.erase("scale")
			if new.has("scale"):
				th["scale"] = new["scale"]
			doc["materials"] = put["materials"]
			return ""
		return "%s is not on this %s" % [name, of_set.called])


func want_pictures(keys: Array) -> void:
	library.want_pictures(keys)


func prepare_pictures(keys: Array) -> void:
	library.prepare_pictures(keys)


func picture(key: String) -> Variant:
	if key.begins_with(SurfacesWorn.KEY + ":"):
		return SurfacesWorn.picture(key.get_slice(":", 1), library.pictures)
	return library.picture(key)


func rename(key: String, name: String) -> String:
	return library.rename(key, name)


func exportable(key: String) -> bool:
	return library.exportable(key)


func export_to(key: String, path: String) -> String:
	return library.export_to(key, path)


func import_from(path: String) -> String:
	return library.import_from(path)


func adds() -> Dictionary:
	if of_set.stands():
		return CarriedProps.set_adds(of_set.episode().read_json(of_set.step))
	return CarriedProps.adds(_own(), _carried()) if of_set.holds("keeps") else {}


func clear() -> String:
	if of_set.stands():
		of_set.read()
		var stood := CarriedProps.names({"things": of_set.listed("things") + of_set.listed("aside")})
		var err := of_set.change(func(doc: Dictionary) -> String:
			var t := CarriedProps.emptied(doc)
			if t.is_empty():
				return "nothing is on the %s" % of_set.called
			doc.clear()
			doc.merge(t)
			return "")
		return _left_out((_fixed().get("things", []) as Array).map(func(t: Variant) -> String: return String(t["name"]))
			.filter(func(n: String) -> bool: return stood.has(n.to_lower()))) if err.is_empty() else err
	if not of_set.holds("keeps"):
		return "only an episode not yet set clears its unlocked props"
	return EpisodeOwn.write(of_set.episode().dir, CarriedProps.cleared(_own(), _carried()))


func add(key: String) -> String:
	var p := library.prop_of(key)
	var entry: Dictionary = {} if p.is_empty() else library.entry(key.substr(5)) if key.begins_with("kept:") \
		else ThingLibrary.entry_of(p["thing"], p["materials"])
	if entry.is_empty():
		return "that prop is gone"
	if not of_set.stands() and of_set.holds("keeps"):
		return EpisodeOwn.write(of_set.episode().dir, EpisodeOwn.with_added(_own(), entry))
	return of_set.change(func(doc: Dictionary) -> String:
		doc.merge(ThingLibrary.put_on(doc, entry), true)
		return "")
