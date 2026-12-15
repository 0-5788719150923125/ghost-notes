extends RefCounted
class_name SetTop

## SetTop - the top of an episode's set and each cloth laid on it as rows of a Props section ([SetProps]): the top's picture opens
## it whole in 3D ([method model]); its properties - size, shape, edge, base, what it is made of and its finish; a cloth's fabric,
## pattern, colors, size and lie - are its forms' ([Described]: data/forms/table_top.json, cloth.json), each change a hand's
## version of the set ([method SetWritten.change]), and one unset is its maker's again. Refine… has an agent rewrite the top and
## cloths as a person says ([method StepAsker.reworked]), in the background, its progress on the row. A cloth's × takes it off.
##
## Test: tests/world/table_prop_unit.gd (its values), tests/app/episode_props_check.gd.

## What the rows' keys begin with, the top's own, and a cloth's (then its place in the list).
const KEY := "top:"
const TOP := "top:itself"
const CLOTH := "top:cloth:"

var of_set: SetWritten
var library: LibraryProps

var _refine: PropRefine = null    # its Refine window, while it has been opened
var _theirs_key := ""             # its maker's last version, made safe, while a hand's stands
var _theirs := {}


func _init(written: SetWritten, from: LibraryProps) -> void:
	of_set = written
	library = from


func group() -> Dictionary:
	var it := of_set.called
	return {"key": "top", "label": "The " + it, "tip": "The %s everything stands on and the cloths laid on it. Open one to change what it is made of, its size and shape, or have an agent refine it; open its picture to turn it in 3D." % it}


static func _top_form() -> Dictionary:
	return Data.read("forms", "table_top")


static func _cloth_form() -> Dictionary:
	return Data.read("forms", "cloth")


# What made-safe top [param top] is, by its rows.
static func _top_values(top: Dictionary) -> Dictionary:
	return Described.values(_top_form(), BuiltTop.written(top))


# What a made-safe cloth is, in a line: what its maker said it is, or its fabric and pattern.
static func _cloth_line(layer: Dictionary) -> String:
	var what := String(layer.get("what", "")).strip_edges()
	return what if not what.is_empty() \
		else Described.said(_cloth_form(), Described.values(_cloth_form(), layer), ["fabric", "pattern"])


func _cloths() -> Array:
	return of_set.made["layers"] if of_set.made.get("layers") is Array else []


func _cloth_at(i: int) -> Dictionary:
	return _cloths()[i] if i >= 0 and i < _cloths().size() else {}


# What it is painted with, "" for nothing: its file, and that file's digest.
func _painted() -> PackedStringArray:
	var ep := of_set.episode()
	var step := String(of_set.of.get("paint", ""))
	return PackedStringArray([ep.file_of(step), ep.digest(step)] if not step.is_empty() and ep.has(step) else ["", ""])


func _spec() -> Dictionary:
	return {"top": of_set.made["top"], "layers": _cloths()}


# What an agent's change of it is known by ([PropRefining]).
func _changing() -> String:
	return ShowProducer.changing_key(of_set.episode(), of_set.step)


func rows() -> Array:
	if not (of_set.made.get("top") is Dictionary):
		return []
	var top: Dictionary = of_set.made["top"]
	var seed := of_set.episode().seed
	var spec := _spec()
	var paint := _painted()
	var busy := PropRefining.busy(_changing())
	var it := of_set.called
	var by := of_set.pipeline.by_of(of_set.step)
	var verbs: Array = [{"key": "refine", "label": "Refine…", "asks": "steps", "off": busy, "pressed": _is_open(),
		"tip": "An agent is refining it now." if busy else "Have an agent change the %s as you say - its top, what holds it up, the cloths on it. It runs while you work on; the %s before is kept a version back." % [it, it]}]
	if not theirs().is_empty() and not _same(theirs(), of_set.made):
		verbs.append({"key": "own", "label": by.left(1).to_upper() + by.substr(1) + "'s",
			"tip": "The %s and its cloths back as the %s laid them, the things on it as they are; the one you changed is kept a version back." % [it, by]})
	var why := String(top.get("why", ""))
	var out: Array = [{"key": TOP, "name": "The " + it, "line": BuiltTop.summary({"top": top}), "group": "top",
		"tip": why if not why.is_empty() else "The %s everything stands on." % it,
		"picture": library.pictures.of_made(BuiltTop.alone_hash(spec, seed, paint[1]), func() -> Dictionary: return await BuiltTop.alone_away(spec, seed, paint[0])),
		"verbs": verbs, "fields": Described.shown(_top_form(), BuiltTop.written(top)), "refining_as": _changing(),
		"values": _yours(_top_values(top), _top_values(theirs().get("top", top))),
		"remove_off": "The %s stays: everything stands on it." % it}]
	for i in _cloths().size():
		var l := _cloth_at(i)
		out.append({"key": CLOTH + str(i), "name": String(l.get("name", "a cloth")), "line": _cloth_line(l), "group": "top",
			"tip": String(l.get("what", "")), "verbs": [], "fields": Described.shown(_cloth_form(), l),
			"values": _yours(Described.values(_cloth_form(), l),
				Described.values(_cloth_form(), _their_cloth(String(l.get("name", "")), l))),
			"remove_tip": "Take this cloth off the %s: the %s is then yours, kept as a version." % [it, it]})
	return out


# What of [param now] a hand changed from [param was] (its maker's): those properties alone, so the rest stand at its, unset.
static func _yours(now: Dictionary, was: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in now:
		var a: Variant = now[k]
		var b: Variant = was.get(k)
		var same := is_equal_approx(float(a), float(b)) if typeof(a) == TYPE_FLOAT and typeof(b) in [TYPE_FLOAT, TYPE_INT] \
			else str(a) == str(b)
		if not same:
			out[k] = a
	return out


# Whether two sets made safe have the same top and cloths.
static func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify([a.get("top"), a.get("layers")], "", true) == JSON.stringify([b.get("top"), b.get("layers")], "", true)


# The top and cloths of [param doc] as its maker laid them, [param of] ([method Episode.first_of]).
static func _as_first(doc: Dictionary, of: Dictionary) -> void:
	for k: String in ["top", "layers"]:
		if of.get(k) == null:
			doc.erase(k)
		else:
			doc[k] = of[k]


## The set with the top and cloths its maker laid, made safe, while a hand's version of it stands; {} where it stands as it was
## made.
func theirs() -> Dictionary:
	var ep := of_set.episode()
	var first := ep.first_of(of_set.step) if ep != null else {}
	if first.is_empty():
		_theirs_key = ""
		_theirs = {}
		return _theirs
	var now := "%s|%s" % [of_set.key, JSON.stringify(first)]
	if now != _theirs_key:
		_theirs_key = now
		var doc := of_set.raw.duplicate(true)
		_as_first(doc, first)
		_theirs = of_set.safe(doc)
	return _theirs


# Its maker's cloth named [param name] (made safe), or [param fallback] where it laid none of that name.
func _their_cloth(name: String, fallback: Dictionary) -> Dictionary:
	for l: Variant in theirs().get("layers", []):
		if l is Dictionary and String((l as Dictionary).get("name", "")) == name:
			return l
	return fallback


## Row [param key]'s property [param field] set to [param value], as a hand's version - unset (null), back to its maker's. ""
## written, else why not.
func set_field(key: String, field: String, value: Variant) -> String:
	of_set.read()
	var i := int(key.get_slice(":", 2)) if key.begins_with(CLOTH) else -1
	if value == null and not theirs().is_empty():
		var l := _cloth_at(i)
		value = (_top_values(theirs().get("top", {})) if i < 0
			else Described.values(_cloth_form(), _their_cloth(String(l.get("name", "")), l))).get(field)
	if value == null:
		return ""
	return of_set.change(func(doc: Dictionary) -> String:
		if i < 0:
			doc["top"] = told_top(doc.get("top"), of_set.made["top"], field, value)
		else:
			doc["layers"] = told_cloth(doc.get("layers"), _cloths(), i, field, value)
		return "", true)


## The top as written ([param raw], a set's `top`; anything else: the default) with property [param field] at [param value], read
## against what it is made safe now ([param made]).
static func told_top(raw: Variant, made: Dictionary, field: String, value: Variant) -> Dictionary:
	var t: Dictionary = raw if raw is Dictionary and not (raw as Dictionary).is_empty() else BuiltTop.DEFAULT_TOP
	return Described.put(_top_form(), t, BuiltTop.written(made), field, value)


## The cloths as written ([param raw], a set's `layers`; null for the default cloth) with cloth [param i]'s property [param field]
## at [param value], read against the cloths made safe now ([param made]).
static func told_cloth(raw: Variant, made: Array, i: int, field: String, value: Variant) -> Array:
	var ls: Array = (raw as Array).duplicate(true) if raw is Array else made.duplicate(true)
	if i >= 0 and i < mini(ls.size(), made.size()) and ls[i] is Dictionary:
		ls[i] = Described.put(_cloth_form(), ls[i], made[i], field, value)
	return ls


## The cloth of row [param key] taken off, as a hand's version; the top stays. "" written, else why not.
func remove(key: String) -> String:
	if not key.begins_with(CLOTH):
		return "the %s stays: everything stands on it" % of_set.called
	of_set.read()
	var i := int(key.get_slice(":", 2))
	return of_set.change(func(doc: Dictionary) -> String:
		var ls: Array = doc["layers"] if doc.get("layers") is Array else _cloths().duplicate(true)
		if i < 0 or i >= ls.size():
			return "that cloth is not on the %s" % of_set.called
		ls.remove_at(i)
		doc["layers"] = ls
		return "", true)


## The top's verbs: its Refine docked or folded, and it back as its maker laid it.
func act(verb: String) -> String:
	match verb:
		"refine":
			return _open_refine()
		"own":
			var ep := of_set.episode()
			var first := ep.first_of(of_set.step) if ep != null else {}
			if first.is_empty():
				return "the %s stands as the %s made it" % [of_set.called, of_set.pipeline.by_of(of_set.step)]
			return of_set.change(func(doc: Dictionary) -> String:
				_as_first(doc, first)
				return "")
	return "nothing here does that"


## It as it is built alone, with its cloths and its painting, to be turned.
func model() -> Dictionary:
	of_set.read()
	if not (of_set.made.get("top") is Dictionary):
		return {}
	var made: Dictionary = await BuiltTop.alone_away(_spec(), of_set.episode().seed, _painted()[0])
	return PropStudio.model_made(made) if not made.is_empty() else {}


# --- an agent's change of it -----------------------------------------------------------------------------------------------

func _is_open() -> bool:
	return _refine != null and is_instance_valid(_refine) and RefineDock.is_open(_refine)


# Its Refine docked beside the Props card in its panel ([RefineDock]), or folded away where it stands open (its verb is a toggle):
# what is asked of it handed to an agent, which works on whether or not it stays open.
func _open_refine() -> String:
	if _is_open():
		_refine.fold()
		return ""
	if not of_set.stands():
		return "this episode has no %s yet" % of_set.called
	if _refine == null or not is_instance_valid(_refine):
		_refine = PropRefine.new("table")
		of_set.hand.host.add_child(_refine)
		_refine.asked.connect(_refine_asked)
		_refine.stopped.connect(func() -> void:
			if of_set.episode() != null:
				Asking.jobs().give_up(_changing()))
	var busy := PropRefining.busy(_changing())
	_refine.working(busy)
	if not busy and String(PropRefining.of(_changing()).get("state", "")) == "failed":
		_refine.say("Not refined: %s." % String(PropRefining.of(_changing())["error"]))
		PropRefining.seen(_changing())
	_refine.open_for("The " + of_set.called, of_set.hand.host)
	return ""


func _refine_asked(direction: String, pick: Dictionary) -> void:
	if of_set.episode() == null:
		_refine.say("No episode is open.")
		return
	var err := "say what to change first" if direction.strip_edges().is_empty() else "this episode has no %s yet" \
		% of_set.called if not of_set.stands() \
		else PropRefining.start(_changing())
	if not err.is_empty():
		_refine.say("Not refined: %s." % err)
		return
	_refine.working(true)
	_refine.say("An agent is refining the %s: starting." % of_set.called)
	_rework(of_set.episode(), of_set.step, of_set.called, direction.strip_edges(), pick, _refine)


# The [param step] of [param ep] changed by an agent, to its end whether or not [param win] or this section stays: the row says
# what it is doing ([PropRefining]), and the window while it is open.
static func _rework(ep: Episode, step: String, called: String, words: String, pick: Dictionary, win: PropRefine) -> void:
	var key := ShowProducer.changing_key(ep, step)
	# (held while it is asked: its asker only looks to it)
	var maker := ShowProducer.of(ep)
	var err := await maker.asker.reworked(step, words, pick, func(line: String, _id: String) -> void:
		PropRefining.say(key, line)
		if is_instance_valid(win) and not line.is_empty():
			win.say("An agent is refining the %s: %s" % [called, line]))
	if err.is_empty():
		PropRefining.done(key)
	else:
		PropRefining.finish(key, {"error": err})
	if is_instance_valid(win):
		win.working(false)
		win.say("Refined: the %s stands as the agent wrote it. The one before is kept a version back." % called if err.is_empty()
			else "Not refined: %s." % err)
