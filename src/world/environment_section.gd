extends PropSection
class_name EnvironmentSection

## EnvironmentSection - what is round a note's scene as a list ([Surroundings]), drawn by the Environment card's list
## ([EnvironmentCard], a [PropsCard]): an entry an element - its picture, its name, a line saying what it is and its × (taken
## away); opened, Used, Roll (every property not set drawn again, [Roll]) and its properties - each element in use kept in the
## library under its name, the newest of it ([method EnvironmentLibrary.keep_all]) - and an entry, always open, for each thing on
## the Props card that throws light or makes a sound of its own, its share. "+ Add to the environment" opens the Dex on its
## shelves: every light preset, light shafts and their looks, what drifts and what is heard, built in, and yours (every element
## used before, by its name). With no card (the Dex opened on its own) it is those shelves alone.
##
## A HEARD ELEMENT IS REFINED: Refine… opens a conversation with a designer who hears it and
## changes it ([EnvironmentSoundDesign], [TextRefine]), each change a version ([KeptVersions]) - and once it has versions, its
## Version picker makes any of them the element again. Both are kept in a folder of the element's own under the section's home
## ([method home]), named by its kind and its count among its kind ([method sound_key]), so a sound keeps its history however the
## list round it changes. A list with another home or another way of hearing and changing its elements (an episode's) says so in
## [method home], [method elements], [method heard_of], [method put_at] and [method window_host].

const GROUPS := [
	{"key": "here", "label": "Round the scene", "tip": "What is round the scene: its light, shafts of light, what drifts in its air, what is heard. Roll draws another of one; a property you set stays."},
	{"key": "air", "label": "In the place's air",
		"tip": "What this episode's place has in its air by itself: its motes, its mist. How many, how large, how bright; unticked, none of it."},
	{"key": "place", "label": "Heard from the place",
		"tip": "What this episode's place sounds by itself: the field of sounds it was given, and the bells its routines ring."},
	{"key": "props", "label": "Its props' lights and sounds", "tip": "How strongly each thing on the Props card that throws light throws it, and how loud each that makes a sound of its own is."},
]
## The facet each kind of thing on the Props card has its row by ([method EnvironmentCard.things]): what throws light, what is
## heard.
const FACET_OF := {"lit": "light", "heard": "heard"}
## How the key of a sound of the place's own begins ([method EnvironmentCard.sounds_here]), and what is set on one.
const PLACE := "place:"
## ...and of what is in its air ([method EnvironmentCard.air_here]).
const AIR := "air:"
const LEVEL := {"level": {"type": "level", "label": "Level", "min": -30.0, "default": 0.0,
	"blurb": "How loud it is over how it was made (dB). It is laid into the voice's take, so a change makes the take again."}}
const KEPT_SHELF := {"key": "kept", "label": "Yours",
	"tip": "Every element your notes and episodes used, by its name: the newest of each, to use on any note."}
## The most pictures held.
const PICTURES_HELD := 96


## The kept elements on the Dex's shelf ([KeptShelf], [EnvironmentLibrary]): each one's offer drawn under the light its
## section's card chooses, its name changed in place.
class Kept extends KeptShelf:
	var section: EnvironmentSection
	## The light the offers are drawn under, set by the section as it lists them.
	var spec := {}
	var under := ""

	func _init(s: EnvironmentSection) -> void:
		super(EnvironmentLibrary.shelf)
		section = s

	func offer(e: Dictionary) -> Dictionary:
		var el: Dictionary = e["element"]
		var k := String(el["kind"])
		return {"line": "%s - %s" % [Registry.label(Surroundings.KINDS, k), Surroundings.line_of(el)],
			"tip": Registry.blurb(Surroundings.KINDS, k), "picture": section.picture_under(el, spec, under)}

	func renames() -> bool:
		return true

	func renamed(name: String, to: String) -> String:
		return EnvironmentLibrary.rename(name, to)


## The card whose note it lists, null on the Dex alone.
var card: EnvironmentCard = null
var _kept := Kept.new(self)
var _pictures := {}               # what an element is, under the light it is drawn in -> its picture
var _refines := {}                # a sound's folder -> its Refine… window
var _prop_locks := {}             # a thing's row -> [its Props section, its row there]: whose padlock it shows


func _init(c: EnvironmentCard = null) -> void:
	card = c


func title() -> String:
	return "Environment"


func category() -> String:
	return "Environment"


func turns() -> bool:
	return false


func file_kind() -> Dictionary:
	return {}


func groups() -> Array:
	return GROUPS


func shelves() -> Array:
	var out: Array = []
	for g: Variant in Surroundings.GROUPS:
		out.append({"key": g, "label": Registry.label(Surroundings.GROUPS, g), "tip": Registry.blurb(Surroundings.GROUPS, g)})
	out.append(KEPT_SHELF)
	return out


# --- the note's environment ---------------------------------------------------------------------------------------------

func rows() -> Array:
	if card == null:
		return []
	var spec := card.shown()
	var under := Surroundings.preset_of(spec)
	var key_color := "#" \
		+ Color.html(String((Surroundings.LIGHTS.get(under, Surroundings.LIGHTS["lamplight"]) as Dictionary)["key_color"])) \
		.to_html(false)
	var out: Array = []
	var els: Array = spec["elements"]
	for i in els.size():
		var el: Dictionary = els[i]
		var kind := String(el["kind"])
		var set := Surroundings.set_of(el)
		var heard := String((Surroundings.KINDS.get(kind, {}) as Dictionary).get("group", "")) == "sound"
		out.append({"key": "el:%d" % i, "name": name_of(el), "line": refining_line(els, i, Surroundings.line_of(el)),
			"group": "here",
			"tip": Registry.blurb(Surroundings.KINDS, kind), "picture": picture_under(el, spec, under), "on": el.get("off")
				!= true,
			"on_tip": "Ticked, it is round the scene; unticked, it is set aside, with everything set on it.",
			"remove_tip": "Take it away from round the scene, with everything set on it.",
			"verbs": ([{"key": "test", "label": "Test ■" if card.testing(i) else "Test",
					"tip": "Hear it alone, as it sounds under the voice; it follows what you change. Press again to stop."}]
					if heard else [])
				+ ([] if el.has("own")
					else [{"key": "roll", "label": "Roll",
					"tip": "Another of it: every property you have not set drawn again, inside its bounds."}])
				+ ([] if bool((Surroundings.KINDS.get(kind, {}) as Dictionary).get("one", true))
					else [{"key": "duplicate", "label": "Duplicate",
					"tip": "Another of it beside this one, as it is set: give it another scale, or another distance."}])
				+ (refine_verbs(els, i) if heard else []),
			"fields": Surroundings.shown_of(el, key_color), "values": set})
		# (its padlock, where each episode keeps its own environment)
		var on: Variant = card.locked(i)
		if on is bool:
			out[-1]["locked"] = on
			out[-1]["lock_tip"] = PropSection.lock_tip(bool(on), false, "draws it again")
	var here := card.sounds_here()
	for i in here.size():
		out.append({"key": PLACE + str(i), "name": here[i]["name"], "line": here[i]["line"], "group": "place",
			"on": here[i]["on"],
			"on_tip": "Ticked, it is heard; unticked, it is not.", "fields": LEVEL,
			"values": {"level": here[i]["level"]} if here[i]["level"] != null else {},
			"remove_off": "The episode was laid out with it: untick Used and it is not heard."})
	for a in card.air_here():
		out.append({"key": AIR + String(a["key"]), "name": a["name"], "line": a["line"], "tip": a["tip"], "group": "air",
			"on": a["on"],
			"on_tip": "Ticked, it is in the air; unticked, it is not.", "fields": a["fields"], "values": a["values"],
			"remove_off": "The episode was laid out with it: untick Used and it is not seen."})
	_prop_locks = {}
	for kind: String in FACET_OF:
		for t: Dictionary in card.things(kind):
			out.append(facet_row(FACET_OF[kind], t, card.store()))
			# (a thing's padlock as the Props card has it: one lock, wherever it is shown)
			var from: PropSection = t.get("from")
			var lock := from.lock_of(String(t.get("row", ""))) if from != null and t.has("row") else {}
			if lock.get("locked") is bool:
				out[-1]["locked"] = lock["locked"]
				out[-1]["lock_tip"] = String(lock.get("lock_tip", ""))
				_prop_locks[String(out[-1]["key"])] = [from, String(t["row"])]
	return out


## Row [param key] locked ([param on]: the next episode keeps it) or unlocked: an element's padlock ([method
## EnvironmentCard.set_locked]), or a thing's, as its Props section keeps it. "" done, else why not.
func set_locked(key: String, on: bool) -> String:
	var i := _index(key)
	if i >= 0:
		return card.set_locked(i, on)
	var at: Variant = _prop_locks.get(key)
	if at is Array:
		return ((at as Array)[0] as PropSection).set_locked(String((at as Array)[1]), on)
	return "nothing here is kept from one episode to the next"


## The row of a thing on the Props card that throws light or makes a sound of its own ([param t], an entry of [method
## PropSection.lit] or [method PropSection.heard]): always open, its fields facet [param facet]'s ([Facets]), its values the
## thing's own in [param store] ([Things]) - the Props card's entry for it shows the same ([PropsCard]).
static func facet_row(facet: String, t: Dictionary, store: Things) -> Dictionary:
	var name := String(t["key"])
	return {"key": "%s:%s" % [facet, name], "name": String(t["name"]), "line": "", "group": "props", "open": true,
		"fields": Facets.fields(facet, t), "values": store.values(name, facet) if store != null else {}}


func set_on(key: String, on: bool) -> String:
	if key.begins_with(PLACE):
		return card.set_sound_here(int(key.trim_prefix(PLACE)), "on", on)
	if key.begins_with(AIR):
		return card.set_air_here(key.trim_prefix(AIR), "on", on)
	var i := _index(key)
	return card.set_off(i, not on) if i >= 0 else "nothing here sets that aside"


func remove(key: String) -> String:
	var i := _index(key)
	return card.remove(i) if i >= 0 else "nothing here takes that away"


func set_field(key: String, field: String, value: Variant) -> String:
	if card == null:
		return "nothing here is tuned"
	if key.begins_with(PLACE):
		return card.set_sound_here(int(key.trim_prefix(PLACE)), field, value)
	if key.begins_with(AIR):
		return card.set_air_here(key.trim_prefix(AIR), field, value)
	var i := _index(key)
	if i >= 0:
		return card.set_field(i, field, value)
	var colon := key.find(":")
	if colon > 0 and Facets.all().has(key.left(colon)) and card.store() != null:
		return card.store().set_field(key.substr(colon + 1), field, value)
	return "nothing here is tuned"


func act(key: String, verb: String) -> String:
	if key.begins_with(KeptShelf.KEPT):
		return _kept.act(key, verb)
	var i := _index(key)
	if i < 0:
		return "nothing here does that"
	if verb == "refine" or verb.begins_with("version:"):
		return refine_act(i, verb)
	match verb:
		"test":
			return card.test(i)
		"roll":
			return card.roll(i)
		"duplicate":
			return card.duplicate_of(i)
	return "nothing here does that"


# --- refining a sound ----------------------------------------------------------------------------------------------------

## Where its sounds' conversations and versions are kept: the note's folder ("" none: [member TextRefine.root]).
func home() -> String:
	return card.folder if card != null and is_instance_valid(card) else ""


## Its elements as they stand, in the list's order.
func elements() -> Array:
	return (card.shown()["elements"] as Array) if card != null and is_instance_valid(card) else []


## How element [param el] is heard where it is: `{sound, wind, ride, seed}` ([method EnvironmentCard.heard]).
func heard_of(el: Dictionary) -> Dictionary:
	var one := el.duplicate(true)
	one.erase("off")
	return EnvironmentCard.heard({"elements": [one]})


## Element [param i] replaced by [param el]. "" done, else why not.
func put_at(i: int, el: Dictionary) -> String:
	return card.replace(i, el) if card != null and is_instance_valid(card) else "the note was left"


## The node a Refine… window stands under, null where none can.
func window_host() -> Node:
	return card if card != null and is_instance_valid(card) and card.is_inside_tree() else null


## The note's title, for what a designer is told.
func note_title() -> String:
	var path := card.note_path if card != null and is_instance_valid(card) else ""
	if path.is_empty() or not FileAccess.file_exists(path):
		return ""
	var t := String(FrontMatter.field_of(FileAccess.get_file_as_string(path), "title")).strip_edges()
	return t if not t.is_empty() else path.get_file().get_basename()


## What element [param i] of [param els] is called where its history is kept: its kind and how many of its kind stand before it,
## counted from 1 ("wind-1", "creature-2").
static func sound_key(els: Array, i: int) -> String:
	var kind := String((els[i] as Dictionary).get("kind", ""))
	var n := 1
	for j in i:
		if String((els[j] as Dictionary).get("kind", "")) == kind:
			n += 1
	return "%s-%d" % [kind, n]


## The folder element [param i] of [param els] keeps its conversation and versions in.
func sound_folder(els: Array, i: int) -> String:
	return TextRefine.folder_for(home(), "environment-" + sound_key(els, i))


## The place in the list of the element called [param key] ([method sound_key]) now, -1 for none.
func _find(key: String) -> int:
	var els := elements()
	for i in els.size():
		if sound_key(els, i) == key:
			return i
	return -1


## Element [param i]'s line [param line], or what its designer is doing while it works on it.
func refining_line(els: Array, i: int, line: String) -> String:
	var d := EnvironmentSoundDesign.live(sound_folder(els, i))
	if d == null:
		return line
	_bind(d, sound_key(els, i))
	if d.busy():
		return "the designer is at work on it"
	return line if d.error.is_empty() else "%s - not refined: %s" % [line, d.error]


## Element [param i]'s Refine… and, once it has versions, its Version picker (each version, and the element as it is now where a
## hand changed it since).
func refine_verbs(els: Array, i: int) -> Array:
	var refining: TextRefine = _refines.get(sound_folder(els, i))
	var out: Array = [{"key": "refine", "label": "Refine…", "asks": "talk",
		"pressed": refining != null and is_instance_valid(refining) and RefineDock.is_open(refining),
		"tip": "Talk the sound over with a designer who hears it: say what to change (softer, further off, less hiss, slower), and each change is a version you can go back from."}]
	var dir := sound_folder(els, i)
	var n := KeptVersions.versions(dir).size()
	if n == 0:
		return out
	var now := EnvironmentLibrary.versions.of(dir, els[i])
	var choices: Array = []
	for v in n:
		choices.append({"key": str(v), "label": EnvironmentLibrary.versions.label_of(dir, v)})
	if now < 0:
		choices.append({"key": "", "label": "As it is now (changed since)"})
	out.append({"key": "version", "label": "Version", "choices": choices, "chosen": str(now) if now >= 0 else "",
		"tip": "Which version it is: every version a designer made, and how it was before, is kept. Pick one to make it that again."})
	return out


## Element [param i]'s Refine… opened ([param verb] `refine`), or version N made the element again (`version:N`). "" done, else
## why not.
func refine_act(i: int, verb: String) -> String:
	var els := elements()
	if i < 0 or i >= els.size():
		return "nothing here does that"
	var el: Dictionary = els[i]
	if String((Surroundings.KINDS.get(String(el.get("kind", "")), {}) as Dictionary).get("group", "")) != "sound":
		return "only what is heard is refined here"
	var dir := sound_folder(els, i)
	if verb.begins_with("version:"):
		var v := verb.substr(8)
		if not v.is_valid_int():
			return ""
		if not KeptVersions.writable(dir):
			return "this session cannot change its versions"
		var got := EnvironmentLibrary.versions.use(dir, int(v))
		if got.is_empty():
			return "there is no version %s to use" % v
		if el.get("off") == true:
			got["off"] = true
		if el.has("name"):
			got["name"] = el["name"]
		return put_at(i, got)
	var host := window_host()
	if host == null:
		return "nothing here can open it"
	var d := EnvironmentSoundDesign.at(dir)
	_bind(d, sound_key(els, i))
	var w: TextRefine = _refines.get(dir)
	if w == null or not is_instance_valid(w):
		w = TextRefine.new(d.chat, name_of(el))
		host.add_child(w)
		_refines[dir] = w
	# a toggle, docked beside the card in its panel
	w.toggle(host)
	return ""


## Design [param d] bound to the element called [param key] in this list: what it stands for, how it is heard and where it lands.
## The section is held weakly, so a list let go is never kept alive by a design.
func _bind(d: EnvironmentSoundDesign, key: String) -> void:
	var me: WeakRef = weakref(self)
	d.element_of = func() -> Dictionary:
		var s: EnvironmentSection = me.get_ref()
		var j := s._find(key) if s != null else -1
		return (s.elements()[j] as Dictionary).duplicate(true) if j >= 0 else {}
	d.heard_by = func(el: Dictionary) -> Dictionary:
		var s: EnvironmentSection = me.get_ref()
		return s.heard_of(el) if s != null else {"sound": {}}
	d.put = func(el: Dictionary) -> String:
		var s: EnvironmentSection = me.get_ref()
		var j := s._find(key) if s != null else -1
		return s.put_at(j, el) if j >= 0 else "it is no longer round the scene"
	if d.title.is_empty():
		d.title = note_title()


## The element row [param key] stands for, by its place in the list; -1 for none.
func _index(key: String) -> int:
	if card == null or not key.begins_with("el:") or not key.substr(3).is_valid_int():
		return -1
	var i := int(key.substr(3))
	return i if i >= 0 and i < (card.shown()["elements"] as Array).size() else -1


## What element [param el] is called: the name it was kept as, a light by its preset, a creature by its own name, else its kind.
static func name_of(el: Dictionary) -> String:
	return EnvironmentLibrary.name_of(el)


# --- the Dex's shelves --------------------------------------------------------------------------------------------------

func offers() -> Array:
	var spec := card.shown() if card != null else Surroundings.sanitize({})
	var under := Surroundings.preset_of(spec)
	var out: Array = []
	var built := Surroundings.offers()
	for k: Variant in built:
		var o: Dictionary = built[k]
		var el := Surroundings.element(o["element"])
		out.append({"key": k, "name": String(o["label"]), "line": Surroundings.line_of(el), "shelf": String(o["group"]),
			"tip": String(o["blurb"]), "picture": picture_under(el, spec, under)})
	_kept.spec = spec
	_kept.under = under
	out.append_array(_kept.offers())
	return out


func version() -> int:
	return _kept.version()


func picture(key: String) -> Variant:
	for o: Variant in offers():
		if String((o as Dictionary)["key"]) == key:
			return (o as Dictionary)["picture"]
	return null


func adds() -> Dictionary:
	if card == null:
		return {}
	return {"label": "+ Add to the environment", "verb": "Use",
		"tip": "Put it round the scene. A light takes the place of the one there; a sound already heard, of that sound."}


func add(key: String) -> String:
	if card == null:
		return "nothing here takes it"
	var el := {}
	if key.begins_with(KeptShelf.KEPT):
		el = (EnvironmentLibrary.shelf.find(key.substr(KeptShelf.KEPT.length())).get("element", {}) as Dictionary).duplicate(true)
	else:
		var o: Dictionary = Surroundings.offers().get(key, {})
		el = Surroundings.element(o.get("element"))
		# the one pictured, unless the scene has it already: then another of it
		for had: Variant in (card.shown()["elements"] as Array):
			if not el.is_empty() and String((had as Dictionary)["kind"]) == String(el["kind"]) \
				and int((had as Dictionary)["seed"]) == int(el["seed"]):
				el["seed"] = Roll.fresh()
	if el.is_empty():
		return "there is no such thing to add"
	return card.add(el)


func rename(key: String, name: String) -> String:
	if not key.begins_with(KeptShelf.KEPT):
		return "only what you kept can be renamed"
	return _kept.rename(key, name)


## Element [param el]'s picture under the light [param spec] chooses, [param under] ([method Surroundings.preset_of], worked out
## once for a list of them: it reads the whole block), drawn once ([method Surroundings.picture]).
func picture_under(el: Dictionary, spec: Dictionary, under: String) -> Image:
	var safe := el.duplicate()
	safe.erase("off")
	safe.erase("name")
	var key := JSON.stringify([safe, under], "", true)
	if not _pictures.has(key):
		if _pictures.size() >= PICTURES_HELD:
			_pictures.clear()
		_pictures[key] = Surroundings.picture(el, spec)
	return _pictures[key]
