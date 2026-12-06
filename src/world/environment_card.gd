extends VBoxContainer
class_name EnvironmentCard

## EnvironmentCard - the Environment: what is round the scene a note is shown in, as a list (next/environment.md; [Surroundings]).
## Each element is a row of the card's list ([EnvironmentSection], drawn as the Props card draws props, [PropsCard]): the light,
## shafts of light, what drifts in the air, what is heard - each with its properties, Roll for another of it, Keep, Remove, and
## Used to set it aside. "+ Add to the environment" opens the Dex on what can be round a scene. Below them, a row for each thing
## on the Props card that throws light or makes a sound of its own ([method PropSection.lit], [method PropSection.heard]): its
## `light` or `heard` facet, the thing's own values ([member ReadingPanel.things], [Things]) that its Props entry shows too.
##
## Its block in a document is `environment:` ([constant Surroundings.KNOBS]), its elements and Level. It hands the reading its
## part of the document a format is drawn from ([member ReadingPanel.document_parts]: `environment`, [method scene_block]: the
## block with each thing's light and loudness by name, as a scene reads them), and the sound it chose as the bed under the voice
## where no other card hands one, or where the one handed has no place of its own ([member ReadingPanel.bed], [member
## ReadingBed.under]). Changed while the note plays, the playing scene takes it at once (the live document's `environment`). A
## scene that hosts no environment reads none of it.
##
## Where a component's show makes what is round the scene ([member ReadingPanel.environment]: a table show's episode at its table,
## [EpisodeEnvironment]), the list is that show's, in place of the note's own.
##
## Each element that is heard has a Test: it alone, at the level it has under the voice, following what is changed on it until
## pressed again ([method test], [SoundTest]); and Refine…, a conversation with a designer who hears it and changes it, each
## change a version kept in the note's folder ([EnvironmentSoundDesign], [KeptVersions]). A note's scene hears its sounds as a
## table with no wind of its own does ([method heard]): a wind is planned for what is heard, or a wind element would be silent.

## The block this card keeps under a document's `ghost:` key.
const KEY := "environment"
## Its Level over everything heard round the scene (dB), kept in the block. The sound is part of the voice's take, so a change
## makes the take again.
const ROWS := {
	"level": {"type": "level", "label": "Level", "min": Surroundings.LEVEL_LEAST, "max": Surroundings.LEVEL_MOST,
		"blurb": "How loud everything heard round the scene is, in decibels: 0 as made, -6 about half, +6 about twice. It is laid into the voice's take, so a change makes the take again (the voice itself is not said again)."},
}

## The list's rows, and the list drawing them.
var section: EnvironmentSection
var list: PropsCard
var _panel: ReadingPanel = null
var _spec := Surroundings.sanitize({})
## The note's folder (where a sound's Refine… and its versions are kept, "" for none) and its file.
var folder := ""
var note_path := ""
## What a Test plays, and the element it plays (-1 none).
var tester := SoundTest.new()
var _test_i := -1
## Its Level ([constant ROWS]), shown while anything is heard round the scene ([method _follow_heard]), and the note's own
## elements heard as it last looked.
var _level: SchemaForm
var _heard_own: Array = []


## This card for a note's panel, from what the panel says of itself ([method NoteCards.make]): its workspace, which is handed the
## environment's part of the document and, where nothing else hands one, its sound as the bed.
static func for_note(ctx: Dictionary) -> EnvironmentCard:
	var card := EnvironmentCard.new()
	card._panel = ctx.get("workspace") as ReadingPanel
	card.folder = String(ctx.get("folder", ""))
	card.note_path = String(ctx.get("path", ""))
	if card._panel != null:
		card._panel.document_parts[KEY] = func() -> Dictionary: return {KEY: card.scene_block()}
		if card._panel.bed.get_script() == ReadingBed:
			card._panel.bed = Bed.new(card)
		else:
			card._panel.bed.under = Bed.new(card)
		card._panel.episode_changed.connect(card._follow_heard)
		if card._panel.doc_source() != null:
			card._panel.doc_source().written.connect(card._follow_heard)
	return card


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_level = SchemaForm.bound(ROWS, func(_k: String) -> Variant: return Surroundings.level_of(_spec), func(_k: String,
		v: Variant) -> void: _set_level(float(v)))
	_level.visible = false
	add_child(_level)
	section = EnvironmentSection.new(self)
	list = PropsCard.new(sections)
	add_child(list)
	add_child(tester)


func _ready() -> void:
	_follow_heard()


## What the list shows: the show's own where a component's show makes what is round the scene, else the note's.
func sections() -> Array:
	var shown: PropSection = _panel.environment.call() if _panel != null and is_instance_valid(_panel) else null
	return [shown if shown != null else section]


# --- the block ---------------------------------------------------------------------------------------------------------

## What the block holds where it says nothing ([Defaults]): no elements, as [method Surroundings.sanitize] writes it.
static func note_defaults() -> Dictionary:
	return {"elements": []}


func capture() -> Dictionary:
	var out := _spec.duplicate(true)
	for k: String in Things.MAPS[KEY]:
		out.erase(k)
	return out


## The block as a scene reads it ([method Surroundings.sanitize]): with each thing's light, flicker and loudness by its name
## ([method Things.laid]).
func scene_block() -> Dictionary:
	var s := store()
	return (s.laid({KEY: capture()})[KEY] as Dictionary) if s != null else capture()


## The note's store of what is set on its things ([member ReadingPanel.things]), null without a panel.
func store() -> Things:
	return _panel.things if _panel != null and is_instance_valid(_panel) else null


## What a block names by its things' names (its `lights`, `flicker` and `heard`) handed to each thing it names, where the thing
## has none of its own ([method Things.take_maps]): the note is then kept with them on its things, and the block without.
func _hand_shares(block: Dictionary) -> void:
	var s := store()
	if s != null:
		s.take_maps(KEY, block)


## The block shown, its format's starting entries placed in it once ([method Format.environment_start], [method
## Surroundings.placed]) and the scene's own light set out as entries ([member ReadingPanel.own_lights]): the lights a note opens
## in, listed to change or take away.
func apply(block: Dictionary) -> void:
	var shown := String((_panel.block_now("format") as Dictionary).get("use", "")) if _panel != null \
		and is_instance_valid(_panel) and _panel.block_now("format") is Dictionary else ""
	var placed := Surroundings.placed(block, Format.environment_start(shown)) if not shown.is_empty() else block
	# (the scene's own light set out as the entries it is made of, where its show says what they are)
	if _panel != null and is_instance_valid(_panel) and _panel.own_lights.is_valid():
		placed = _panel.own_lights.call(placed)
	_spec = Surroundings.sanitize(placed)
	_hand_shares(_spec)
	for k: String in Things.MAPS[KEY]:
		_spec.erase(k)
	_level.refresh()
	_follow_heard()
	list.refresh(true)


# --- its Level ---------------------------------------------------------------------------------------------------------

## Everything heard round the scene [param db] louder from now: kept in the block.
func _set_level(db: float) -> void:
	_spec["level"] = db
	_spec = Surroundings.sanitize(_spec)
	_changed()


## Its Level shown while anything is heard round the scene - an element of the note's, or a show's own (the bed it hands the
## reading): looked at again as the elements heard change, as the episode a show makes moves ([signal
## ReadingPanel.episode_changed]: its table's sound) and as any card's change reaches the note (a song laid under the voice,
## [signal DocSource.written]).
func _follow_heard() -> void:
	_heard_own = Surroundings.in_use(_spec, "sound")
	_level.visible = not _heard_own.is_empty() \
		or (_panel != null and is_instance_valid(_panel) and _panel.bed.of().make.is_valid())


# --- what the list does ------------------------------------------------------------------------------------------------

## Element [param el] put round the scene: one of a kind a scene has once takes the place of the one there. "" done, else why not.
func add(el: Dictionary) -> String:
	var safe := Surroundings.element(el)
	if safe.is_empty():
		return "there is no such thing to add"
	var els: Array = _spec["elements"]
	if bool((Surroundings.KINDS[String(safe["kind"])] as Dictionary)["one"]):
		for i in els.size():
			if String((els[i] as Dictionary)["kind"]) == String(safe["kind"]):
				els[i] = safe
				return _changed()
	if els.size() >= Surroundings.MOST:
		return "a scene has at most %d things round it" % Surroundings.MOST
	els.append(safe)
	return _changed()


## Element [param i] taken away.
func remove(i: int) -> String:
	(_spec["elements"] as Array).remove_at(i)
	if i == _test_i:
		_test_i = -1
		tester.stop()
	elif i < _test_i:
		_test_i -= 1
	return _changed()


## Whether element [param i] is heard alone now ([method test]).
func testing(i: int) -> bool:
	return tester.playing() and _test_i == i


## Element [param i] heard alone, at the level it has under the voice, following what is changed on it; pressed again, stopped.
## "" done, else why not.
func test(i: int) -> String:
	if testing(i):
		_test_i = -1
		tester.stop()
		return ""
	var els: Array = _spec["elements"]
	if i < 0 or i >= els.size() \
		or String((Surroundings.KINDS.get(String((els[i] as Dictionary)["kind"]), {}) as Dictionary).get("group", "")) != "sound":
		return "it makes no sound to hear"
	_test_i = i
	_keep_testing()
	return ""


## The Test made again from the element as it is now (left as it is where nothing it plays changed).
func _keep_testing() -> void:
	var els: Array = _spec["elements"]
	if _test_i < 0 or _test_i >= els.size():
		_test_i = -1
		tester.stop()
		return
	var el: Dictionary = (els[_test_i] as Dictionary).duplicate(true)
	el.erase("off")
	var made := heard({"elements": [el]})
	if (made["sound"] as Dictionary).is_empty():
		_test_i = -1
		tester.stop()
		return
	tester.play(String(made["key"]), func(rate: int, t0: float) -> SoundBed: return made_bed(made, rate, t0), Surroundings.BED_LEVEL)


## What the elements of [param spec] in use are heard as round a note's scene: `{sound, wind, ride, seed, key}` - the sound, a
## wind planned for it as a table with no wind of its own plans one (its own, or a breath: [method Soundscape.of_table]), its seed
## the sound's own, and `key` the sound as one value to tell a change by.
static func heard(spec: Dictionary) -> Dictionary:
	return Surroundings.heard(spec)


## What [method heard] gave, made into sound at [param rate] from show time [param t0].
static func made_bed(made: Dictionary, rate: int, t0: float) -> SoundBed:
	return Soundscape.new(made["sound"], made["wind"], int(made["seed"]), rate, t0, made["ride"])


## Element [param i] put in place of the one there ([param el], of the same kind: a version picked, a refinement landed). "" done,
## else why not.
func replace(i: int, el: Dictionary) -> String:
	var els: Array = _spec["elements"]
	if i < 0 or i >= els.size():
		return "it is no longer round the scene"
	var made := Surroundings.element(el)
	if made.is_empty() or String(made["kind"]) != String((els[i] as Dictionary)["kind"]):
		return "that would make it something else"
	els[i] = made
	return _changed()


## Element [param i] drawn again: a new number, every property not set drawn from it ([Roll]).
func roll(i: int) -> String:
	var el: Dictionary = (_spec["elements"] as Array)[i]
	var was := int(el["seed"])
	while int(el["seed"]) == was:
		el["seed"] = Roll.fresh()
	return _changed()


## Element [param i] set aside ([param off]) or used again.
func set_off(i: int, off: bool) -> String:
	var el: Dictionary = (_spec["elements"] as Array)[i]
	if off:
		el["off"] = true
	else:
		el.erase("off")
	return _changed()


## Property [param field] of element [param i] set to [param value], or unset (null): drawn by its number again.
func set_field(i: int, field: String, value: Variant) -> String:
	if field in Surroundings.OWN_KEYS:
		return "%s is no property of it" % field
	var el: Dictionary = ((_spec["elements"] as Array)[i] as Dictionary).duplicate(true)
	if value == null:
		el.erase(field)
	else:
		el[field] = value
	var made := Surroundings.element(el)
	if made.is_empty():
		return "that would make it nothing"
	(_spec["elements"] as Array)[i] = made
	return _changed()


## Every thing on the panel's Props card's sections that throws light ([param kind] "lit") or makes a sound of its own ("heard"):
## `[{key, name}]`, each once.
func things(kind: String) -> Array:
	var out: Array = []
	var seen := {}
	if _panel == null:
		return out
	for sec: Variant in _panel.prop_sections:
		if not (sec is PropSection):
			continue
		for t: Variant in ((sec as PropSection).lit() if kind == "lit" else (sec as PropSection).heard()):
			var k := String((t as Dictionary).get("key", ""))
			if not k.is_empty() and not seen.has(k):
				seen[k] = true
				out.append(t)
	return out


# --- what it hands the reading -----------------------------------------------------------------------------------------

## The sound it chose, as the bed under the voice ([Soundscape]): none while nothing is heard.
class Bed extends ReadingBed:
	var card: EnvironmentCard

	func _init(c: EnvironmentCard) -> void:
		card = c

	func of(_export := false) -> ReadingBed.Place:
		var made := EnvironmentCard.heard(card._spec)
		if (made["sound"] as Dictionary).is_empty():
			return ReadingBed.Place.new(String(made["key"]))
		return ReadingBed.Place.new(String(made["key"]),
			func(rate: int, t0: float) -> SoundBed: return EnvironmentCard.made_bed(made, rate, t0))

	func level() -> float:
		return Surroundings.BED_LEVEL

	func gain_db() -> float:
		return Surroundings.level_of(card._spec)


## The note touched, and a playing scene given the environment at once. "" (nothing went wrong), for the list to say.
func _changed() -> String:
	if Surroundings.in_use(_spec, "sound") != _heard_own:
		_follow_heard()
	if _test_i >= 0:
		_keep_testing()
	if _panel == null:
		return ""
	_panel.touch()
	if is_instance_valid(_panel):
		_panel.publish_live_block(KEY, scene_block())
	return ""
