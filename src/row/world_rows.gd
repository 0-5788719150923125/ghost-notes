extends VBoxContainer
class_name WorldRows

## WorldRows - the Studio's rows on the Format card (the studio (data/formats/studio.json), next/studio.md): a table show's
## episode played as raw footage from a creator's chair. A format of [FormatCard], shown where Table brings the Format card.
##
## THE STUDIO'S SOUNDS ARE THE PIPELINE'S ([method pipeline]): one row for each act of the episode up now (its script, written by
## Table's reader with the hands' act marks in it, [ActMarks]), made on the music host from the act's motion ([ContactSounds],
## hosts/music/contact.py) - planned from the episode's take as the playing studio plans them ([HandsWork]: the same acts, placed
## on the same words, made as long), so what an export plays is what was made here. Each is made on its own as soon as it is
## missing (after a restart, a refine, a take); a row's ⟳ makes ANOTHER TAKE of its act - the hands do it again, another
## performance, and its sound is made from that (`takes` in the Format card's block, [method ActMarks.with_takes]); the take
## before is kept. The playing studio takes a new take at once ([method _publish_live]). The episode's script and take are read
## when they change on the disk ([FileWatch]), never looked at on a clock.
##
## THE STUDIO'S THINGS ARE THE PIPELINE'S TOO: a row for each (the camera, its tripod, the ring light, the microphone, the blocks,
## the brush, the green screen), each a make an agent designs for this note ([RoleDesign]) and the library holds - Generate
## designs the ones not designed, a row's ⟳ designs another kind of it (the one before stays in the library). They stand on the
## Props card ([WorldProps]), refined and chosen there; the choice is kept in the Format card's block (`makes`) and the playing
## studio stands again with it ([method _publish_live]). Where a hand or a refine moves one is the thing's own, its place
## ([constant SetPlaces.FACET]) in the store the Format card's rows keep it in ([method _store]), laid as the set's `places` by
## name ([constant Things.MAPS]); an older note's places are handed to it once as it opens ([method _hand_places]).
##
## What the acts are made on - where the microphone is, its windscreen, the camera - is the format's own set ([SetPart],
## [HandsPart]) as its makes are, stood on a worker for this card again whenever a make changes.
##
## EACH EPISODE KEEPS ITS OWN THINGS (the studio's `episode_own`, [EpisodeOwn]): a new episode begins with the things of the one
## before, and each one unlocked on the Props card is designed anew by Generate (another kind of it), the rest kept.

## Its keys in the Format card's block: each act made again, its own number (as text) -> its take; each thing's make, its role ->
## its choice ([PropMakes]); each act's words as a Refine changed them; and how loud each act is heard.
const KNOBS := {"takes": {}, "makes": {}, "marks": {}, "levels": {}}
## The block each thing's place is laid in by name ([constant Things.MAPS]), its `places` the row an older note kept them on.
const PLACES_IN := "parts/set"
## How many of a thing's place changes can be undone.
const PLACE_UNDO := 40
## The episode's files that what the acts are planned from is read from, in its folder.
const WATCHED := ["script.md", "take.wav", "take.json"]

var _knobs := KNOBS.duplicate(true)
var _parts_rows: PartRows = null  # the Format card's generic rows the note's choices are kept on, null for none
var _key := ""                          # the format these rows are of ([Format.REGISTRY]): its set, hands and head
var _reader: ActMarks = null
var _place_undo := {}                   # role -> its places before each change, the latest last ([method undo_place])
var _places_read := {}                  # the places as this card last held them when the block was read
var _things: Things = null              # where each thing's place is kept ([method _store])
var _panel: ReadingPanel = null
var _section: Section
var _maker := ContactSounds.new()
var _geo := {}
var _geo_task := -1
var _geo_box := {}
var _plan_task := -1
var _plan_box := {}
var _plan_v := 0                        # how many times what the acts are planned from has changed
var _planned_v := -1                    # ...as the rows were last planned
var _script := ""                       # the episode's script, as last read
var _take := {}                         # the episode's take kept, as last read: `{words, intro, outro}`, {} for none
var _watched := "-"                     # the episode folder whose script and take are watched ([FileWatch])
var _changed := true                    # the script or the take changed on the disk since they were last read
var _acts: Array = []                   # its acts, with their takes
var _folder := ""                       # the note's folder, where each act's Refine conversation is kept
var _keys: Array = []                   # each act's sound's windows' keys ([method ContactSounds.make_all])
var _ask_after_plan := false            # a take asked for: its sound asked as soon as its motion is made
var _show := ""                         # the show its things are designed for: the note's title and the format
var _geo_for := "-"                     # the makes the set's geometry was stood with, as JSON
var _restand := true                    # the makes or the places changed since the set was last stood
var _design_errors := {}                # a thing whose design failed -> why
var _head_key := ""                     # the show the head's phrases are kept by ([HeadBank])
var _props: WorldProps = null          # its things on the Props card: their library and its versions
var _head_error := ""                   # why the head's phrases could not be designed, the last time


static func for_note(ctx: Dictionary) -> WorldRows:
	var card := WorldRows.new()
	card._key = String(ctx.get("format", "studio"))
	# (what the note keeps of the studio is the Format card's generic rows': the set's makes, the hands' takes, words and levels;
	# each thing's place its own, in their store for it)
	card._parts_rows = ctx.get("parts_rows") as PartRows
	if card._parts_rows != null:
		# (each episode's things its own: read again as another episode comes up)
		card._parts_rows.episode_taken.connect(func() -> void:
			card._design_errors.clear()
			card.apply({}))
	card._panel = ctx.get("workspace") as ReadingPanel
	card._folder = String(ctx.get("folder", ""))
	card._maker.reads = false
	# every sound missing is made as soon as it is: after a restart, a refine, a take or a script written again, never waiting for
	# a press
	card._maker.auto = true
	card._section = Section.new(card)
	var title := FrontMatter.field_of(FileAccess.get_file_as_string(String(ctx.get("path", ""))), "title") \
		if not String(ctx.get("path", "")).is_empty() else ""
	card._head_key = HeadBank.key_of(ctx.get("blocks", {}) if ctx.get("blocks") is Dictionary else {},
		String(ctx.get("path", "")))
	card._show = "%s%s" % [(title + ": ") if not title.is_empty() else "", Registry.blurb(Format.REGISTRY, card._key)]
	# the studio's things, on the Props card ([WorldProps])
	card._props = WorldProps.new(card)
	if card._panel != null:
		card._panel.prop_sections.append(card._props)
		# its sounds, on the Sound card ([MadeSounds])
		card._panel.sound_sections.append(Heard.new(card))
	var about := Label.new()
	about.text = String(Registry.field(Format.REGISTRY, card._key, "about", ""))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(240, 0)
	if not about.text.is_empty():
		card.add_child(about)
	return card


## The studio's own set as its makes are, stood off the app's thread for what the acts are made on - again where a make changed.
func _stand() -> void:
	if not _restand or _geo_task >= 0:
		return
	_restand = false
	var places := places_all()
	var key := JSON.stringify([_knobs["makes"], places])
	if key == _geo_for:
		return
	_geo_for = key
	_geo_box = {}
	var box := _geo_box
	var makes: Dictionary = (_knobs["makes"] as Dictionary).duplicate(true)
	var fmt := _key
	_geo_task = WorkerThreadPool.add_task(func() -> void:
		var built := SetPart.build_of(fmt, makes, places)
		box["geo"] = built.get("geo", {})
		var root: Node = built.get("root")
		if root != null:
			root.free())


func _exit_tree() -> void:
	FileWatch.unwatch("", self)
	for task: Variant in [_geo_task, _plan_task]:
		if int(task) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(task))
	_geo_task = -1
	_plan_task = -1
	_maker.stop()


func _process(_delta: float) -> void:
	if _geo_task >= 0 and WorkerThreadPool.is_task_completed(_geo_task):
		WorkerThreadPool.wait_for_task_completion(_geo_task)
		_geo_task = -1
		_geo = _geo_box.get("geo", {})
		# the acts made again on the set as it now stands
		_plan_v += 1
	_stand()
	if _plan_task >= 0 and WorkerThreadPool.is_task_completed(_plan_task):
		WorkerThreadPool.wait_for_task_completion(_plan_task)
		_plan_task = -1
		_keys = _plan_box.get("keys", [])
		_maker.want(_plan_box.get("specs", {}))
	_maker.pump()
	_watch()
	if _changed:
		_changed = false
		_read_script()
		_read_take()
	if not _geo.is_empty() and _plan_task < 0 and _planned_v != _plan_v:
		_plan()


## The acts and their sounds planned on a worker as the playing studio plans them ([method HandsWork.of_take], [method
## HandsWork.made_of]): from the episode's script, the block's words and takes, the set as it stands, the episode's take (its
## words and bookend) and the head performed on it (the show's phrases and the Camera card's head camera, read as it is planned) -
## each sound made where what its act holds is drawn, pushed clear - so every window an export plays is made here.
func _plan() -> void:
	_planned_v = _plan_v
	var marks: Dictionary = (_knobs["marks"] as Dictionary).duplicate(true)
	var takes: Dictionary = (_knobs["takes"] as Dictionary).duplicate(true)
	_acts = HandsWork.acts_of(_marks_reader(), _script, marks, takes)["acts"]
	_plan_box = {}
	var box := _plan_box
	var script := _script
	var geo := _geo
	var take := _take.duplicate(true)
	var live := _panel != null and is_instance_valid(_panel)
	var bank: Array = _panel.head_bank() if live else []
	var feel: Dictionary = _panel.head_feel() if live else HeadPlan.feel_of([])
	_plan_task = WorkerThreadPool.add_task(func() -> void:
		var words: Array = take.get("words", [])
		var plan := HandsWork.of_take(_marks_reader(), script, marks, takes, words,
			float(take.get("intro", ShowFeed.INTRO_DEFAULT)),
			float(take.get("outro", ShowFeed.OUTRO_DEFAULT)))
		box.merge(HandsWork.made_of(plan, geo, HeadPart.head_of(script, words, bank, geo, feel)), true))


## The episode up now's folder watched for its script and its take changing ([FileWatch]): looked at again once it is another
## episode.
func _watch() -> void:
	var feed: EpisodeFeed = _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	var dir := feed.folder() if feed != null else ""
	if dir == _watched:
		return
	FileWatch.unwatch("", self)
	_watched = dir
	_changed = true
	if dir.is_empty():
		return
	for f: Variant in WATCHED:
		FileWatch.watch(dir.path_join(String(f)), self, func(_path: String) -> void: _changed = true)


## The episode up now's script (its folder's `script.md`), "" while there is none.
func _read_script() -> void:
	var path := _watched.path_join("script.md") if not _watched.is_empty() and _watched != "-" else ""
	var now := FileAccess.get_file_as_string(path) if not path.is_empty() and FileAccess.file_exists(path) else ""
	if now != _script:
		_script = now
		_plan_v += 1


## The episode's take kept, as the playing studio will hear it: its words and its bookend (its sidecar), {} for none
## ([method EpisodeFeed.take]: one said from the script as it stands).
func _read_take() -> void:
	var feed: EpisodeFeed = _panel.episode_feed() if _panel != null and is_instance_valid(_panel) else null
	var path := feed.take() if feed != null else ""
	var now := {}
	if not path.is_empty() and FileAccess.file_exists(path.get_basename() + ".json"):
		var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.get_basename() + ".json"))
		if side is Dictionary and (side as Dictionary).get("words") is Array:
			var ends: Dictionary = (side as Dictionary).get("bookend", {}) if (side as Dictionary).get("bookend") is Dictionary \
				else {}
			now = {"words": (side as Dictionary)["words"], "intro": float(ends.get("in", ShowFeed.INTRO_DEFAULT)),
				"outro": float(ends.get("out", ShowFeed.OUTRO_DEFAULT))}
	if now != _take:
		_take = now
		_plan_v += 1


# --- the block ---------------------------------------------------------------------------------------------------------

## Each of the block's keys, the generic row it is kept on: `[part, field]`.
const KEPT_ON := {"takes": ["hands", "act_takes"], "makes": ["set", "makes"], "marks": ["hands", "marks"],
	"levels": ["hands", "levels"]}


func capture() -> Dictionary:
	var out := {}
	if _parts_rows != null:
		return out
	for k: Variant in ["takes", "makes", "marks", "levels"]:
		if not (_knobs[k] as Dictionary).is_empty():
			out[k] = (_knobs[k] as Dictionary).duplicate(true)
	return out


func apply(cfg_in: Dictionary) -> void:
	# (with generic rows, what they keep: taken from the block the first time by each row's `was`, [method PartRows.apply])
	var cfg := cfg_in
	if _parts_rows != null:
		cfg = {}
		for k: Variant in KEPT_ON:
			cfg[k] = _parts_rows.value(String(KEPT_ON[k][0]), String(KEPT_ON[k][1]))
	_knobs = KNOBS.duplicate(true)
	if cfg.get("takes") is Dictionary:
		for k: Variant in (cfg["takes"] as Dictionary):
			var n := int((cfg["takes"] as Dictionary)[k])
			if n > 0:
				_knobs["takes"][String(k)] = n
	_knobs["makes"] = SetPart.makes_of(cfg)
	var was: Dictionary = _places_read
	_hand_places(cfg)
	_places_read = places_all()
	# (a place the note's file says otherwise than this card held, said in the log: what a re-read changed)
	for role: Variant in SetPart.roles_of(_key):
		if not was.is_empty() and JSON.stringify(was.get(role, {})) != JSON.stringify(_places_read.get(role, {})):
			print("ghost: %s: " % _key + "%s placed %s, read again (it was %s)"
				% [role, JSON.stringify(_places_read.get(role, {})),
				JSON.stringify(was.get(role, {}))])
	_knobs["marks"] = HandsPart.marks_of(cfg)
	_knobs["levels"] = HandsPart.levels_of(cfg)
	_restand = true
	_plan_v += 1


# --- the studio's things ---------------------------------------------------------------------------------------------

## The make playing role [param role] (`{}`: none chosen, [PropMakes]).
func make_of(role: String) -> Dictionary:
	return ((_knobs["makes"] as Dictionary).get(role, {}) as Dictionary).duplicate(true)


## Role [param role] played by [param choice] from now: kept in the block, the playing studio stood again with it. "" done, else
## why not.
func choose(role: String, choice: Dictionary) -> String:
	if not PropMakes.valid_for(role, choice) or not SetPart.roles_of(_key).has(role):
		return "nothing here takes that"
	if choice.is_empty():
		(_knobs["makes"] as Dictionary).erase(role)
	else:
		_knobs["makes"][role] = PropMakes.chosen(choice)
	_design_errors.erase(role)
	if _parts_rows != null:
		_parts_rows.made_anew(role)
	_restand = true
	if _panel != null:
		_panel.touch()
	_publish_live()
	return ""


## Whether the acts are about to be made again or are being made: the script or the set changed since they were last planned.
func planning() -> bool:
	return _plan_task >= 0 or (not _script.is_empty() and not _geo.is_empty() and _planned_v != _plan_v)


## Whether the show's head has its phrases ([HeadBank]).
func head_designed() -> bool:
	return not HeadBank.read(_head_key).is_empty()


## The show's head phrases designed again by an agent ([HeadDesign]): kept for the show, the ones before a version back; the takes
## placed by them said again.
func design_head() -> void:
	if HeadDesign.running.has(_head_key) or _head_key.is_empty():
		return
	_head_error = ""
	var pick := AgentPick.last_for("refine_prop")
	if String(pick.get("agent", "")).is_empty():
		pick = {"agent": "claude"}
	var got: Dictionary = await HeadDesign.design(_head_key, _show, pick)
	if not is_instance_valid(self):
		return
	if got.has("error"):
		_head_error = String(got["error"])
	elif _panel != null:
		_panel.touch()


## Every thing's make, as the block keeps them.
func make_of_all() -> Dictionary:
	return (_knobs["makes"] as Dictionary).duplicate(true)


## Every thing's place, as each keeps its own: `{role: place}`.
func places_all() -> Dictionary:
	return SetPlaces.places_of({"places": _store().blocks_by_name(SetPlaces.FACET)}, SetPart.roles_of(_key))


## Where role [param role]'s thing is moved from where the studio stands it ({} for nowhere, [constant SetPlaces.FACET]).
func place_of(role: String) -> Dictionary:
	return SetPlaces.place_of(_store().facet_block(role, SetPlaces.FACET))


## Where each thing's place is kept ([constant SetPlaces.FACET]): the store the Format card's rows keep it in (the episode up
## now's, [method PartRows.things_for]), else the note's, else a plain one of its own.
func _store() -> Things:
	if _things == null and _parts_rows != null:
		_things = _parts_rows.things_for(SetPlaces.FACET)
	if _things == null:
		_things = _panel.things if _panel != null else Things.new()
	return _things


## The places an older note kept on the set's row (with no generic rows, [param cfg]'s `places`) handed to each role's own
## where it sets none ([method Things.take_maps]); the row keeps none of them after ([method PartRows.let_go]).
func _hand_places(cfg: Dictionary) -> void:
	var old: Variant = _parts_rows.value("set", "places") if _parts_rows != null else cfg.get("places")
	if _parts_rows != null:
		_parts_rows.let_go("set", "places")
	_store().take_maps(PLACES_IN, {"places": SetPlaces.places_of({"places": old}, SetPart.roles_of(_key))})


## Role [param role]'s thing placed at [param place] from now (no version of its prop: the place is this note's, or the episode
## up now's): kept as the thing's own, the playing studio stood again with it. "" done, else why not.
func set_place(role: String, place: Dictionary, why := "by hand") -> String:
	if not SetPart.roles_of(_key).has(role):
		return "nothing here takes that"
	var p := SetPlaces.place_of(place)
	var was := place_of(role)
	if JSON.stringify(p) == JSON.stringify(was):
		return ""
	# (each change kept to be undone, a thing at a time, and said in the log with what made it)
	var back: Array = _place_undo.get(role, [])
	back.append(was)
	if back.size() > PLACE_UNDO:
		back.pop_front()
	_place_undo[role] = back
	print("ghost: %s: " % _key + "%s placed %s, %s (it was %s)"
		% [role, JSON.stringify(p) if not p.is_empty() else "where %s stands it" % place(), why,
		JSON.stringify(was) if not was.is_empty() else "where %s stands it" % place()])
	_store().take_facet(role, SetPlaces.FACET, p)
	_places_read = places_all()
	_restand = true
	if _panel != null:
		_panel.touch()
	return ""


## Whether role [param role]'s last place change can be undone.
func can_undo_place(role: String) -> bool:
	return not (_place_undo.get(role, []) as Array).is_empty()


## Role [param role]'s last place change undone: back where it was before it. "" done, else why not.
func undo_place(role: String) -> String:
	var back: Array = _place_undo.get(role, [])
	if back.is_empty():
		return "nothing to undo"
	var p: Dictionary = back.pop_back()
	var err := set_place(role, p, "undone")
	# (the undo is no change to be undone itself)
	(_place_undo[role] as Array).pop_back()
	return err


## Whether each episode keeps its own things here (an episode is up): only then does a thing have a lock.
func keeps_own() -> bool:
	return _parts_rows != null and _parts_rows.keeps_own()


## Whether the next episode keeps role [param role]'s make ([EpisodeOwn]).
func locked(role: String) -> bool:
	return _parts_rows == null or _parts_rows.locked(role)


## Role [param role]'s make locked ([param on]: the next episode keeps it) or unlocked (a new episode designs another). "" done,
## else why not.
func set_locked(role: String, on: bool) -> String:
	return _parts_rows.set_locked(role, on) if _parts_rows != null else "no episode keeps its own things here"


## Whether role [param role]'s make came from the episode before, unlocked: Generate designs another for this one.
func to_replace(role: String) -> bool:
	return _parts_rows != null and _parts_rows.to_replace(role) and designed(role)


## The episode this one was begun from (its number), "" for none.
func carried_from() -> String:
	return _parts_rows.carried_from() if _parts_rows != null else ""


## Whether role [param role] has a make that can play it now.
func designed(role: String) -> bool:
	var c := make_of(role)
	return not PropMakes.spec(role, c, 1).is_empty()


## The key [method design] runs role [param role]'s design under ([member RoleDesign.running]).
func _design_key(role: String) -> String:
	return "%s|%s" % [_show.get_slice(":", 0), role]


## Role [param role] designed by an agent and played by what it makes; [param another] asks for another kind of the make playing
## it now (which stays in the library).
func design(role: String, another := false) -> void:
	if RoleDesign.running.has(_design_key(role)):
		return
	_design_errors.erase(role)
	var others: Array = []
	for r: Variant in SetPart.roles_of(_key):
		var e := ThingLibrary.read(String(make_of(String(r)).get("kept", "")))
		if String(r) != role and not e.is_empty():
			others.append({"name": String(e["name"]), "line": String(e.get("line", ""))})
	var was := {}
	if another:
		var e := ThingLibrary.read(String(make_of(role).get("kept", "")))
		if not e.is_empty():
			was = {"name": String(e["name"]), "line": String(e.get("line", ""))}
	var pick := AgentPick.last_for("refine_prop")
	if String(pick.get("agent", "")).is_empty():
		pick = {"agent": "claude"}
	var got: Dictionary = await RoleDesign.design(_design_key(role), role, _show, pick, others, was)
	if not is_instance_valid(self):
		return
	if not got.has("name"):
		_design_errors[role] = String(got.get("error", "it could not be designed"))
		return
	var name := String(got["name"])
	choose(role, {"kept": name})
	await _check_design(role, name, pick)


## What an agent designed for role [param role] (kept as [param name]) looked at where the studio stands it, by [param pick]:
## shown the prop and the studio round it ([SetScene]), it puts right what is wrong - a point, a size, how it rests - as a refine
## does: a corrected version used, a place kept.
func _check_design(role: String, name: String, pick: Dictionary) -> void:
	if _props == null:
		return
	var versions := _props.library.versions_of()
	var e := ThingLibrary.read(name)
	if e.is_empty() or versions == null:
		return
	RoleDesign.running[_design_key(role)] = {"line": "looking at it in %s" % place()}
	# what a make an agent designed is asked once it is looked at in the studio
	var ask := Rules.say("table/prop_refiner.check", {"place": place()})
	var got: Dictionary = await versions.refine(name, int(e.get("used", 0)), ask, pick,
		func(line: String) -> void: RoleDesign.running[_design_key(role)] = {"line": "looking at it in %s: %s" % [place(), line]},
		_props.scene_of("role:" + role))
	RoleDesign.running.erase(_design_key(role))
	if not is_instance_valid(self):
		return
	if int(got.get("index", -1)) >= 0:
		ThingLibrary.use_version(name, int(got["index"]))
		_props.library.refresh()
		choose(role, {"kept": String(ThingLibrary.read(name).get("name", name))})


## Where act [param i]'s sound stands, all its windows together ([constant PipelineRow.STATES]): made once every one is, failed
## where one could not be, running while one is being made.
func state_of_act(i: int) -> String:
	var ks: PackedStringArray = _keys[i] if i < _keys.size() and _keys[i] != null else PackedStringArray()
	if ks.is_empty():
		return "queued"
	var states := {}
	for k in ks:
		states[_maker.state_of(k)] = true
	for st: Variant in ["failed", "running", "queued", "missing"]:
		if states.has(st):
			return st
	return "made"


## Why act [param i]'s sound could not be made: its first window's reason.
func why_act(i: int) -> String:
	for k: Variant in (_keys[i] if i < _keys.size() and _keys[i] != null else PackedStringArray()):
		if not _maker.why(k).is_empty():
			return _maker.why(k)
	return ""


## Act [param i] named as a row says it: its number, what the hand does, which hand, and its take.
func act_name(i: int) -> String:
	var a: Dictionary = _acts[i]
	return "%d. %s %s, %s, %s hand%s%s" \
		% [i + 1, String(a["verb"]), String(a["thing"]), String(a["side"]), String(a.get("hand", "right")),
		"s" if String(a.get("hand", "")) == "both" else "", (" (take %d)" % (int(a.get("take", 0)) + 1)) if int(a.get("take", 0))
			> 0 else ""]


## How long act [param i] runs, in words: its seconds, or until what ends it.
func length_line(i: int) -> String:
	var a: Dictionary = _acts[i]
	var n := (_keys[i] as PackedStringArray).size() if i < _keys.size() and _keys[i] != null else 0
	var windows := " in %d windows" % n if n > 1 else ""
	match String(a.get("ends", "")):
		"mark":
			return "goes on under the words to its closing mark" + windows
		"hand":
			return "goes on under the words until the hand turns to the next act" + windows
		"end":
			return "goes on under the words to the end" + windows
	return "%d s%s%s" % [roundi(float(a["secs"])), ", alone" if bool(a.get("alone", false)) else "", windows]


## The conversation about act [param i]'s sound ([TextRefine], [WriterChat]): a writer who changes the act's words - what the
## hands do, from which its sound is made - kept in the block by the act's own number, and played at once; the script stays as
## written.
func chat_for(i: int) -> WriterChat:
	if i < 0 or i >= _acts.size():
		return null
	var own := str(int((_acts[i] as Dictionary).get("own", (_acts[i] as Dictionary)["seed"])))
	var chat := WriterChat.at(TextRefine.folder_for(_folder, "act-" + own))
	var verb := String((_acts[i] as Dictionary)["verb"])
	chat.read_text = func() -> String: return _words_of(own)
	chat.apply = func(at: int, gone: int, put: String) -> void:
		var was := _words_of(own)
		set_words(own, was.substr(0, at) + put + was.substr(at + gone))
	chat.about = func() -> Dictionary:
		return {"what": "the sound of act %d (%s)" % [i + 1, verb], "title": "", "act": true, "verb": verb,
			"vocabulary": VerbLaws.vocabulary(HandsPart.of(_key)), "parts": [], "marks": [], "has_parts": false,
				"has_marks": false}
	return chat


## Act (by its own number [param own]) words as they stand: as a Refine changed them, else as the script has them.
func _words_of(own: String) -> String:
	if (_knobs["marks"] as Dictionary).has(own):
		return String(_knobs["marks"][own])
	for a: Variant in _acts:
		if str(int((a as Dictionary).get("own", (a as Dictionary)["seed"]))) == own:
			return String((a as Dictionary)["words"])
	return ""


## Act [param own]'s words set to [param words] (its verb kept): kept in the block, the act made again from them and played at
## once.
func set_words(own: String, words: String) -> void:
	_knobs["marks"][own] = words.strip_edges()
	_plan_v += 1
	if _panel != null:
		_panel.touch()
	_publish_live()
	_ask_after_plan = true


## How loud and how muffled act [param i]'s sound is heard (-1: every act's): `{db, muffle}` ([method HandsPart.levels_of]).
func level_of(i: int) -> Dictionary:
	var d: Dictionary = (_knobs["levels"] as Dictionary).get(_level_key(i), {})
	return {"db": float(d.get("db", 0.0)), "muffle": float(d.get("muffle", 0.0))}


## Act [param i]'s sound (-1: every act's) heard [param db] louder and [param muffle] muffled from now: kept in the block, heard
## at once, nothing made again.
func set_level(i: int, db: float, muffle: float) -> void:
	var k := _level_key(i)
	if k.is_empty():
		return
	var levels: Dictionary = _knobs["levels"]
	levels[k] = {"db": db, "muffle": muffle}
	_knobs["levels"] = HandsPart.levels_of({"levels": levels})
	if _panel != null:
		_panel.touch()
	_publish_live()


## The key act [param i]'s level is kept under: its own number, "all" for -1, "" for none.
func _level_key(i: int) -> String:
	if i < 0:
		return "all"
	if i >= _acts.size():
		return ""
	return str(int((_acts[i] as Dictionary).get("own", (_acts[i] as Dictionary)["seed"])))


## Act [param i] made again: its next take, kept in the block and played at once.
func _another_take(i: int) -> void:
	if i < 0 or i >= _acts.size():
		return
	var own := str(int((_acts[i] as Dictionary).get("own", (_acts[i] as Dictionary)["seed"])))
	_knobs["takes"][own] = int((_knobs["takes"] as Dictionary).get(own, 0)) + 1
	_plan_v += 1
	if _panel != null:
		_panel.touch()
	_publish_live()
	# its sound asked for as soon as its new motion is made
	_section.tell("Another take of act %d: the hands do it again, and its sound is made from that." % (i + 1))
	_ask_after_plan = true


## The block's takes, makes, words and levels handed to the playing show as they stand ([method ReadingPanel.publish_live]), so
## the playing studio takes them at once (each thing's place is handed by its store, [method _store]).
func _publish_live() -> void:
	if _parts_rows != null:
		# kept on the generic rows, which hand the playing studio what changed ([method PartRows.put])
		for k: Variant in KEPT_ON:
			var now: Dictionary = (_knobs[k] as Dictionary).duplicate(true)
			if JSON.stringify(_parts_rows.value(String(KEPT_ON[k][0]), String(KEPT_ON[k][1]))) != JSON.stringify(now):
				_parts_rows.put(String(KEPT_ON[k][0]), String(KEPT_ON[k][1]), now)
		return
	if _panel != null and is_instance_valid(_panel):
		_panel.publish_live("format", (_knobs as Dictionary).duplicate(true))


# --- the Pipeline's ----------------------------------------------------------------------------------------------------

## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


## The studio's things, a row each, and its sounds, a row an act.
## The studio's sounds as the Sound card lists them: each act's, in the order they are heard, made from its motion ([ShowSounds]).
class Heard extends ShowSounds:
	var card: WorldRows

	func _init(c: WorldRows) -> void:
		card = c

	func heading() -> String:
		return "Made from the hands' acts"

	func chat_of(key: String) -> WriterChat:
		return card.chat_for(int(key.trim_prefix("act:")) - 1) if key.begins_with("act:") else null

	func level_of(key: String) -> Dictionary:
		return card.level_of(int(key.trim_prefix("act:")) - 1 if key.begins_with("act:") else -1)

	func set_level(key: String, db: float, muffle: float) -> void:
		card.set_level(int(key.trim_prefix("act:")) - 1 if key.begins_with("act:") else -1, db, muffle)

	func sounds() -> Array:
		var out: Array = []
		for i in card._acts.size():
			var a: Dictionary = card._acts[i]
			var ks: PackedStringArray = card._keys[i] if i < card._keys.size() else PackedStringArray()
			var state := card.state_of_act(i)
			var line: String = {"made": card.length_line(i), "running": "being made", "failed": card.why_act(i)}.get(state,
				"not made yet")
			out.append({"key": "act:%d" % (i + 1), "name": card.act_name(i), "line": line, "tip": String(a["words"]),
				"path": ProjectSettings.globalize_path(ContactSounds.wav_of(ks[0])) if state == "made" and not ks.is_empty()
					else ""})
		return out


class Section extends PipelineSection:
	var card: WorldRows

	func _init(c: WorldRows) -> void:
		card = c
		owner = c
		title = c.place_title()

	func shown() -> bool:
		return true

	func tick() -> void:
		# a take asked for: made once its new motion is
		if card._ask_after_plan and card._plan_task < 0 and card._planned_v == card._plan_v:
			card._ask_after_plan = false
			card._maker.ask_missing()

	func rows() -> Array:
		var out: Array = _thing_rows()
		out.append(_head_row())
		for i in card._acts.size():
			var a: Dictionary = card._acts[i]
			var r := PipelineRow.new()
			r.key = "act:%d" % (i + 1)
			r.group = "Sounds"
			r.label = card.act_name(i)
			var key := "act" if i < card._keys.size() else ""
			r.state = card.state_of_act(i)
			r.said = card.why_act(i) if r.state == "failed" else "%s - %s" % [card.length_line(i), String(a["words"])]
			r.again = Rules.job("table/hands")
			r.open = not key.is_empty()
			var at := i
			r.redo = func() -> void: card._another_take(at)
			out.append(r)
		return out

	## The head's phrases: designed, being designed, failed, or not designed yet.
	func _head_row() -> PipelineRow:
		var r := PipelineRow.new()
		r.key = "head"
		r.group = "Things"
		r.label = "The head's phrases"
		var running: Dictionary = HeadDesign.running.get(card._head_key, {})
		var bank := HeadBank.read(card._head_key)
		if not running.is_empty():
			r.state = "running"
			r.said = String(running.get("line", ""))
		elif not card._head_error.is_empty():
			r.state = "failed"
			r.said = card._head_error
		else:
			r.state = "made" if not bank.is_empty() else "missing"
			r.said = "%d habits: %s" % [bank.size(), ", ".join(PackedStringArray(bank.map(func(p: Dictionary) -> String: return String(p["name"]))))] \
				if not bank.is_empty() \
					else "How the creator's head moves: designed by an agent for the show, measured and put right."
		r.again = Rules.job("table/head_designer", "again", {"made": not bank.is_empty()})
		r.asks = Rules.job("table/head_designer", "asks") if not bank.is_empty() else ""
		r.open = running.is_empty()
		r.redo = func() -> void: card.design_head()
		return r

	## A row for each of the studio's things: designed, being designed, failed, or not designed yet.
	func _thing_rows() -> Array:
		var out: Array = []
		for role: Variant in SetPart.roles_of(card._key):
			var rl := String(role)
			var r := PipelineRow.new()
			r.key = "thing:" + rl
			r.group = "Things"
			var made := card.designed(rl)
			var replace := card.to_replace(rl)
			r.label = PropMakes.name_of(rl, card.make_of(rl)) if made else String((PropMakes.ROLES[rl] as Dictionary)["label"])
			var running: Dictionary = RoleDesign.running.get(card._design_key(rl), {})
			if not running.is_empty():
				r.state = "running"
				r.said = String(running.get("line", ""))
			elif card._design_errors.has(rl):
				r.state = "failed"
				r.said = String(card._design_errors[rl])
			elif replace:
				r.state = "missing"
				r.said = "from episode #%s, unlocked: Generate designs another for this episode (lock it on the Props card to keep it)" \
					% card.carried_from()
			else:
				r.state = "made" if made else "missing"
				r.said = String((PropMakes.ROLES[rl] as Dictionary)["blurb"]) if not made \
					else "refine it or choose another on the Props card"
			r.again = Rules.job("table/prop_designer", "again", {"made": made, "place": card.place()})
			r.open = running.is_empty()
			r.redo = func() -> void: card.design(rl, made)
			out.append(r)
		return out

	func line() -> String:
		var things := 0
		for role: Variant in SetPart.roles_of(card._key):
			if card.designed(String(role)) and not card.to_replace(String(role)):
				things += 1
		var made := 0
		for i in card._keys.size():
			if card.state_of_act(i) == "made":
				made += 1
		var out := "%d of %d things designed" % [things, SetPart.roles_of(card._key).size()]
		return out if card._keys.is_empty() else "%s, %d of %d sounds made" % [out, made, card._keys.size()]

	func make() -> void:
		# the script as it is now, and its acts planned at once: a script written since is made into sounds in this same press
		card._read_script()
		card._read_take()
		if not card.head_designed():
			card.design_head()
		# the things first: the sounds are made on the set as they stand
		var wanting := false
		for role: Variant in SetPart.roles_of(card._key):
			var replace := card.to_replace(String(role))
			if (replace or not card.designed(String(role))) and not RoleDesign.running.has(card._design_key(String(role))):
				wanting = true
				card.design(String(role), replace)
		if not wanting:
			card._maker.ask_missing()

	func make_tip() -> String:
		return "Design %s's things and the head's phrases not designed yet, and another of each thing unlocked from the episode before, each by an agent; then make the sounds not made, each from its act's motion." % card.place()

	func busy() -> bool:
		if HeadDesign.running.has(card._head_key) or card.planning():
			return true
		for role: Variant in SetPart.roles_of(card._key):
			if RoleDesign.running.has(card._design_key(String(role))):
				return true
		return card._maker.busy()

	func export_blocked() -> String:
		var waiting := 0
		for i in card._keys.size():
			if card.state_of_act(i) != "made":
				waiting += 1
		if waiting > 0 or card._maker.busy() or card.planning():
			return "%s's sounds are still being made (%d act%s waiting): an export plays only what is made - wait for the Pipeline's rows for them, or press Generate" % [card.place(), waiting, "" if waiting == 1 else "s"]
		return ""

	func missing() -> bool:
		if not card.head_designed():
			return true
		for role: Variant in SetPart.roles_of(card._key):
			if not card.designed(String(role)) or card.to_replace(String(role)):
				return true
		for i in card._keys.size():
			if card.state_of_act(i) != "made":
				return true
		return card._keys.is_empty() and not card._script.is_empty()

	func stop() -> void:
		card._maker.stop()


## The marks reader for this format's hands ([ActMarks]), made once.
func _marks_reader() -> ActMarks:
	if _reader == null:
		_reader = ActMarks.new(HandsPart.of(_key))
	return _reader


## The place this format is, said in words as a title starts it: "The studio".
func place_title() -> String:
	var p := place()
	return p.substr(0, 1).to_upper() + p.substr(1)


## The place this format is, said in words: "the studio".
func place() -> String:
	return "the " + Registry.label(Format.REGISTRY, _key).to_lower() if Format.REGISTRY.has(_key) else "the set"
