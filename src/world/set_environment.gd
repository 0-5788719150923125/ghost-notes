extends EnvironmentSection
class_name SetEnvironment

## SetEnvironment - what an episode's set is heard with and what lasts in its air, on the Environment card ([EnvironmentCard]):
## each part of the set as it is written ([SetWritten]) an entry as any note's element is ([SetSurroundings]) - Test, its
## properties as the set has them, Used and its × - each in use kept in the library by its name ([method
## EnvironmentLibrary.keep_all]). A change is a hand's version of the set (kept, passed by Generate), heard and seen as soon as it
## is made; "+ Add to the environment" puts what is heard or drifts in the air from the Dex on it. Its light stays its maker's,
## and a burst or what the wind carries its maker's staging.
##
## The card of a show hands it to the panel ([member ReadingPanel.environment]) while its episode is shown at its set ([method
## owns]); elsewhere the Environment card lists the note's own.
##
## A sound's Refine… and its versions are kept in the episode's folder ([method home]); it is heard as the set hears it, and a
## version made or picked is a hand's version of the set, as any change here is.
##
## Test: tests/world/episode_environment_check.gd; tests/world/set_written_unit.gd (a show unlike it).

var of_set: SetWritten
## What a Test plays, and the element it plays (its number, -1 none).
var tester := SoundTest.new()
var _test_seed := -1
var _key := ""                    # the set as last read ([member SetWritten.key])
var _els: Array = []


func _init(written: SetWritten) -> void:
	super(null)
	of_set = written
	if of_set.hand.host != null:
		of_set.hand.host.add_child(tester)


## The one of card [param by].
static func of(by: EpisodesCard) -> SetEnvironment:
	return SetEnvironment.new(SetWritten.new(by.hand, by.made_by))


## Whether the open episode's environment is the card's: it is shown at its set (one not set yet lists nothing - the note's own
## would never be heard there).
func owns() -> bool:
	return of_set.holds("keeps")


# Whether the open episode's set is made, to be added to.
func _is_set() -> bool:
	return owns() and of_set.stands()


func groups() -> Array:
	var it := of_set.called
	return [{"key": "here", "label": "This episode's", "tip": "What this episode's %s is heard with and what lasts in its air. Change one and the %s is yours: kept as your version, passed by Generate." % [it, it]},
		{"key": "aside", "label": "Set aside",
			"tip": "Taken off this episode's environment and kept here: tick one to use it again."}]


static func _group_of(el: Dictionary) -> String:
	return String((Surroundings.KINDS.get(String(el.get("kind", "")), {}) as Dictionary).get("group", ""))


## The Dex's shelves for a set: what is heard and what drifts, built in and kept - its light is its maker's.
func shelves() -> Array:
	return super().filter(func(s: Dictionary) -> bool: return String(s["key"]) != "light")


func offers() -> Array:
	var lit := {}
	for e: Dictionary in EnvironmentLibrary.shelf.entries():
		if _group_of(e["element"]) == "light":
			lit["kept:" + String(e["name"])] = true
	return super().filter(func(o: Dictionary) -> bool: return String(o["shelf"]) != "light" and not lit.has(String(o["key"])))


# --- what stands ---------------------------------------------------------------------------------------------------------

func rows() -> Array:
	_read()
	var out: Array = []
	var plain := Surroundings.sanitize({})
	var under := Surroundings.preset_of(plain)
	var it := of_set.called
	for i in _els.size():
		var el: Dictionary = _els[i]
		var verbs: Array = []
		if _group_of(el) == "sound":
			verbs.append({"key": "test", "label": "Test ■" if testing(i) else "Test",
				"tip": "Hear it alone, as the %s hears it under the voice; it follows what you change. Press again to stop."
					% it})
			verbs.append_array(refine_verbs(_els, i))
		out.append({"key": "el:%d" % i, "name": name_of(el), "line": refining_line(_els, i, Surroundings.line_of(el)),
			"group": "aside" if el.get("off") == true else "here",
			"tip": Registry.blurb(Surroundings.KINDS, String(el["kind"])), "picture": picture_under(el, plain, under),
				"on": el.get("off") != true,
			"on_tip": "Ticked, this episode's %s has it; unticked, it is set aside and kept here." % it,
			"remove_tip": "Take it off this episode's %s for good: the %s is then yours." % [it, it],
			"verbs": verbs, "fields": Surroundings.shown_of(el), "values": Surroundings.set_of(el)})
	return out


# [param els] with the ones in use of [param el]'s kind set aside, where a scene has one of it: what is used now gives way to it.
static func _give_way(els: Array, el: Dictionary) -> void:
	if bool((Surroundings.KINDS[String(el["kind"])] as Dictionary)["one"]):
		for other: Dictionary in els:
			if not is_same(other, el) and String(other["kind"]) == String(el["kind"]) and other.get("off") != true:
				other["off"] = true


func set_on(key: String, on: bool) -> String:
	var i := _at(key)
	if i < 0:
		return "nothing here sets that aside"
	var els := _els.duplicate(true)
	if on:
		(els[i] as Dictionary).erase("off")
		_give_way(els, els[i])
	else:
		els[i]["off"] = true
	return _write(els)


func remove(key: String) -> String:
	var i := _at(key)
	if i < 0:
		return "nothing here takes that away"
	var els := _els.duplicate(true)
	if (els[i] as Dictionary).get("seed") == _test_seed:
		_stop_test()
	els.remove_at(i)
	return _write(els)


func set_field(key: String, field: String, value: Variant) -> String:
	var i := _at(key)
	if i < 0:
		return "nothing here is tuned"
	if field in Surroundings.OWN_KEYS:
		return "%s is no property of it" % field
	return _put(i, RoleProps.told(_els[i], field, value), "that would make it nothing")


# Element [param i] made [param el], or [param wrong] where that is nothing it can be.
func _put(i: int, el: Dictionary, wrong: String) -> String:
	var made := Surroundings.element(el)
	if made.is_empty() or String(made["kind"]) != String((_els[i] as Dictionary)["kind"]):
		return wrong
	var els := _els.duplicate(true)
	els[i] = made
	return _write(els)


func act(key: String, verb: String) -> String:
	if verb == "forget" and key.begins_with("kept:"):
		return super(key, verb)
	var i := _at(key)
	if i < 0:
		return "nothing here does that"
	if verb == "refine" or verb.begins_with("version:"):
		return refine_act(i, verb)
	return test(i) if verb == "test" else "nothing here does that"


func adds() -> Dictionary:
	var it := of_set.called
	return {"label": "+ Add to the environment", "verb": "Use",
		"tip": "Put it on this episode's %s - the %s is then yours. A sound it already has gives way to it." % [it, it]} \
			if _is_set() else {}


func add(key: String) -> String:
	var el := {}
	if key.begins_with("kept:"):
		el = (EnvironmentLibrary.shelf.find(key.substr(5)).get("element", {}) as Dictionary).duplicate(true)
	else:
		el = Surroundings.element((Surroundings.offers().get(key, {}) as Dictionary).get("element"))
		if not el.is_empty():
			el["seed"] = Roll.fresh()
	if el.is_empty():
		return "there is no such thing to add"
	if _group_of(el) == "light":
		return "a %s's light is its %s's" % [of_set.called, of_set.pipeline.by_of(of_set.step)]
	if not _is_set():
		return "this episode has no %s yet" % of_set.called
	_read()
	var els := _els.duplicate(true)
	_give_way(els, el)
	els.append(el)
	return _write(els)


# --- refining a sound: where its set is ------------------------------------------------------------------------------------

# Whether whoever shows the episode is still there: a designer's answer may come after it has gone.
func _is_here() -> bool:
	return is_instance_valid(of_set.hand.host) and of_set.episode() != null


func home() -> String:
	return of_set.episode().dir if _is_here() else ""


func elements() -> Array:
	if not _is_here():
		return []
	_read()
	return _els


func heard_of(el: Dictionary) -> Dictionary:
	if not _is_here():
		return {"sound": {}}
	_read()
	var seed := of_set.episode().seed
	return SetSurroundings.heard_alone(of_set.raw, el, seed).merged({"seed": seed}, true)


func put_at(i: int, el: Dictionary) -> String:
	if not _is_here():
		return "the episode was left"
	_read()
	if i < 0 or i >= _els.size():
		return "it is no longer on this episode's %s" % of_set.called
	return _put(i, el, "that would make it something else")


func window_host() -> Node:
	return of_set.hand.host if _is_here() and of_set.hand.host.is_inside_tree() else null


# --- Test ------------------------------------------------------------------------------------------------------------------

## Whether element [param i] is heard alone now ([method test]).
func testing(i: int) -> bool:
	return tester.playing() and i >= 0 and i < _els.size() and int((_els[i] as Dictionary)["seed"]) == _test_seed


## Element [param i] heard alone, as the set hears it (its wind and ride planned as the set's are), at the level it has under the
## voice, following what is changed on it; pressed again, stopped. "" done, else why not.
func test(i: int) -> String:
	if testing(i):
		_stop_test()
		return ""
	if _group_of(_els[i]) != "sound":
		return "it makes no sound to hear"
	_test_seed = int((_els[i] as Dictionary)["seed"])
	return "" if _keep_testing() else "it makes no sound to hear"


func _stop_test() -> void:
	_test_seed = -1
	tester.stop()


# The Test made again from its element as it is now; false, and stopped, where it is gone or makes no sound.
func _keep_testing() -> bool:
	if _test_seed < 0 or of_set.episode() == null:
		return false
	var mine := _els.filter(func(e: Dictionary) -> bool: return int(e["seed"]) == _test_seed)
	var seed := of_set.episode().seed
	var made := SetSurroundings.heard_alone(of_set.raw, mine[-1], seed) if not mine.is_empty() else {"sound": {}}
	if (made["sound"] as Dictionary).is_empty():
		_stop_test()
		return false
	tester.play(JSON.stringify([made["sound"], seed]), func(rate: int, t0: float) -> SoundBed:
		return Soundscape.new(made["sound"], made["wind"], seed, rate, t0, made["ride"]), SoundBed.LEVEL)
	return true


# --- reading and writing the set -------------------------------------------------------------------------------------------

# The open episode's set and its elements, read again only when its file changed.
func _read() -> void:
	of_set.read()
	if of_set.key == _key:
		return
	_key = of_set.key
	_els = SetSurroundings.elements_of(of_set.raw, of_set.episode().seed, of_set.palette, NamedPlaces.of(of_set.places)) \
		if not _key.is_empty() else []
	_keep_testing()


# The element row [param key] stands for, by its place in the list; -1 for none.
func _at(key: String) -> int:
	_read()
	var i := int(key.substr(3)) if key.begins_with("el:") and key.substr(3).is_valid_int() else -1
	return i if i < _els.size() else -1


# The set written with [param els] as its environment, as a hand's version, and what is made from it told. "" done, else why not.
func _write(els: Array) -> String:
	var err := of_set.change(func(doc: Dictionary) -> String:
		var out := SetSurroundings.with_elements(doc, els, of_set.episode().seed, of_set.palette, NamedPlaces.of(of_set.places))
		doc.clear()
		doc.merge(out)
		return "")
	_read()
	if not err.is_empty():
		return err
	var why := EnvironmentLibrary.keep_all(els)
	if not why.is_empty():
		push_warning("ghost: environment - not kept in the library: %s" % why)
	# ...and the set playing it told at once: what drifts in its air redrawn as the dial moves, never waiting on the file's time
	if Director._format != null and Director._format.has_method(&"parts_do"):
		Director._format.call(&"parts_do", &"set_changed")
	return ""
