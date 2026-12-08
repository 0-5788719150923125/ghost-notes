extends RefCounted
class_name SoundClasses

## SoundClasses - the Studio's sounds as CLASSES, each a generator of one kind of sound that every act calls with its own motion:
## a verb done to a thing (`tap piece`, `scratch fur`), or what a thing makes on its own whatever moves it (`slosh piece`: a
## kind the hands' set marks `own`, data/sounds/hands.json). An act's sound is split by class ([method split]) - its hits and the
## contacts its hand or tool makes its verb's class, each contact of an `own` kind its thing's class - and each part is made as
## windows of its own ([method keyed]), laid over one another as they play: a tap and the slosh it stirs are two sounds heard at
## once, each tuned alone.
##
## A CLASS IS ITS WORDS AND ITS SEED, the same for every call: its words are knob pieces (`LAYER KNOB NUMBER [UNIT]`, [ActTune]),
## so one change is heard in every act that calls it, and another seed is another performance of every call at once. An act's
## own words (its mark's) tune its call alone, over its class's.
##
## KEPT BY VERSION ([member shelf], [KeptVersions]): an entry in the library by the class's name, each value a version. An episode
## keeps `{class: {kept, v}}` (the hands' row `sounds`, each episode's own: a new episode begins with the last's), `{off: true}`
## for one taken off it, and the value itself where the library cannot be written. A class no row names is as made: no words, the
## seed its name gives ([method seed_of]). Taken off an episode, a class stays in the library and in every episode that keeps it,
## and the Dex brings it back ([SoundClassShelf]).
##
## Pure but for the library it reads, held ([method KeptVersions.entry]). Test: tests/legacy/bespoke/sound_classes_unit.gd.

## The library's shelf the classes are kept on.
const SHELF := "act_sounds"
## The lock an episode keeps a class under ([EpisodeOwn]): this and its name.
const LOCK := "sound:"

## The classes kept, by name: each a folder of versions.
static var shelf := Library.versioned(SHELF)
## What a version keeps: `{words, seed}`.
static var kept := KeptVersions.new("sound", "by hand", func(v: Dictionary) -> Dictionary: return clean(v))


## Value [param v] as a class keeps it: `{words, seed}` - its words trimmed, its seed a whole number - {} where it is none.
static func clean(v: Dictionary) -> Dictionary:
	if not (v.get("words", "") is String) or not (v.get("seed") is int or v.get("seed") is float):
		return {}
	return {"words": String(v.get("words", "")).strip_edges(), "seed": absi(int(v["seed"])) % 1000000}


## The seed class [param cls] has as made, from its name.
static func seed_of(cls: String) -> int:
	return absi(hash(["sound class", cls])) % 1000000


## Class [param cls] as made: no words, its own seed.
static func made(cls: String) -> Dictionary:
	return {"words": "", "seed": seed_of(cls)}


## The class contact [param c] of an act is heard in: its own kind's on the act's [param thing] where the set marks that kind
## `own` (what the thing makes whatever moves it), else the act's [param verb] on [param thing].
static func of_contact(c: Dictionary, verb: String, thing: String) -> String:
	var row: Variant = ActTune.layers().get(String(c.get("kind", "")))
	if row is Dictionary and bool((row as Dictionary).get("own", false)):
		return "%s %s" % [String(c["kind"]), thing]
	return "%s %s" % [verb, thing]


## Sound [param sound] (an act's, [method HandsWork.made]) as its classes' parts: `{class: sound}`, the act's own class first,
## each part the sound with only its class's contacts and hits; a class with neither is left out.
static func split(sound: Dictionary, verb: String, thing: String) -> Dictionary:
	var own := "%s %s" % [verb, thing]
	var parts := {}
	var contacts := {}
	for c: Variant in sound.get("contacts", []):
		var k := of_contact(c as Dictionary, verb, thing)
		if not contacts.has(k):
			contacts[k] = []
		(contacts[k] as Array).append(c)
	var hits: Array = sound.get("hits", [])
	var order: Array = [own]
	for k: Variant in contacts:
		if not order.has(k):
			order.append(k)
	for k: Variant in order:
		var cs: Array = contacts.get(k, [])
		var hs: Array = hits if k == own else []
		if cs.is_empty() and hs.is_empty():
			continue
		var part := sound.duplicate()
		part["contacts"] = cs
		part["hits"] = hs
		parts[k] = part
	return parts


## What class words [param words] tune: `{tune: {layer: {knob: number}}, why: [pieces that tune nothing, each saying why]}`.
static func tune_of(words: String) -> Dictionary:
	var tune := {}
	var why: Array = []
	for piece: String in words.split(",", false):
		var p := piece.strip_edges()
		if p.is_empty():
			continue
		var got := ActTune.take(p.to_lower())
		if got.has("layer"):
			if not tune.has(got["layer"]):
				tune[got["layer"]] = {}
			tune[got["layer"]][got["knob"]] = got["value"]
		else:
			why.append(String(got.get("why", "%s (no layer's knob)" % p)))
	return {"tune": tune, "why": why}


## The classes an episode's row [param row] names (the hands' `sounds`): `{class: {words, seed, tune, off}}` - each read from the
## library by its version, else as the row keeps it; one whose version the library has lost is as made, saying so in
## [param why].
static func resolve(row: Dictionary, why: Array = []) -> Dictionary:
	var out := {}
	for k: Variant in row:
		var v: Variant = row[k]
		var cls := String(k)
		if v is Dictionary and bool((v as Dictionary).get("off", false)):
			out[cls] = {"words": "", "seed": seed_of(cls), "tune": {}, "off": true}
			continue
		var value := {}
		if Library.is_ref(v):
			value = shelf.referred(v as Dictionary, kept, why)
		elif v is Dictionary:
			value = clean(v as Dictionary)
		if value.is_empty():
			value = made(cls)
		out[cls] = {"words": String(value["words"]), "seed": int(value["seed"]), "tune": tune_of(String(value["words"]))["tune"],
			"off": false}
	return out


## The classes of row [param row] heard otherwise than as made ([method resolve]): what a plan of their calls is made from, so a
## class put on the row as made changes nothing heard.
static func heard_of(row: Dictionary) -> Dictionary:
	var out := resolve(row)
	for k: Variant in out.keys():
		var v: Dictionary = out[k]
		if not bool(v["off"]) and String(v["words"]).is_empty() and int(v["seed"]) == seed_of(String(k)):
			out.erase(k)
	return out


## Whether row [param row] has class [param cls] taken off.
static func is_off(row: Dictionary, cls: String) -> bool:
	return row.get(cls) is Dictionary and bool((row[cls] as Dictionary).get("off", false))


## Class [param cls] as [param classes] ([method resolve]) has it, else as made.
static func value_of(classes: Dictionary, cls: String) -> Dictionary:
	if classes.get(cls) is Dictionary:
		return classes[cls]
	var m := made(cls)
	m["tune"] = {}
	m["off"] = false
	return m


## What an episode's row keeps for class [param cls] as [param value] (`{words, seed}`): a version kept in the library, `{kept,
## v}`, or the value itself where the library cannot be written.
static func refer(cls: String, value: Dictionary, note := "", by := "") -> Dictionary:
	var safe := clean(value)
	if safe.is_empty():
		return {}
	var at := shelf.path_of(cls)
	var h := KeptVersions.hash_of(safe)
	if not kept.by_hash(at, h).is_empty():
		return {"kept": cls, "v": h}
	if not Library.writable() or kept.add(at, safe, note, by) < 0:
		return safe
	if String(KeptVersions.entry(at).get("name", "")) != cls:
		KeptVersions.put(at, {"name": cls})
	shelf.changed()
	return {"kept": cls, "v": h}


## Class [param cls] kept in the library as made where it has no version yet: what the Dex brings back once it is taken off.
static func keep_made(cls: String) -> void:
	if Library.writable() and KeptVersions.versions(shelf.path_of(cls)).is_empty():
		refer(cls, made(cls), "as made")


## Sound [param sound] (an act's, [param open] where it goes on) as its classes' windows ([method split],
## [method ContactSounds.windows_of]): `{keys, starts, specs, classes}` - each window's key, where it begins in the act, what it
## is asked and its class. Each class's part is made with its class's knobs, its act's own over them, and its seed ([param
## classes], [method resolve]; one taken off is not made).
static func keyed(sound: Dictionary, open: bool, verb: String, thing: String, classes: Dictionary) -> Dictionary:
	var ks := PackedStringArray()
	var st := PackedFloat32Array()
	var cl := PackedStringArray()
	var specs := {}
	var parts := split(sound, verb, thing)
	for cls: Variant in parts:
		var v := value_of(classes, String(cls))
		if bool(v["off"]):
			continue
		var part: Dictionary = parts[cls]
		var tune: Dictionary = (v["tune"] as Dictionary).duplicate(true)
		var own: Dictionary = sound.get("tune", {}) if sound.get("tune") is Dictionary else {}
		for layer: Variant in own:
			var t: Dictionary = tune.get(layer, {})
			t.merge(own[layer] as Dictionary, true)
			tune[layer] = t
		if tune.is_empty():
			part.erase("tune")
		else:
			part["tune"] = tune
		for w: Variant in ContactSounds.windows_of(part, open):
			var spec := ContactSounds.spec_of(w["sound"])
			spec["voice"] = int(v["seed"])
			var k := ContactSounds.key_of(spec)
			ks.append(k)
			st.append(float(w["at"]))
			cl.append(String(cls))
			specs[k] = spec
	return {"keys": ks, "starts": st, "specs": specs, "classes": cl}
