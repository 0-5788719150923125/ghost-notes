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
## performance, and its sound is made from that (the hands' `act_takes`, [method ActMarks.with_takes]); the take before is kept.
## The playing studio takes a new take at once. The episode's script and take are read when they change on the disk
## ([FileWatch]), never looked at on a clock: watched again as another episode comes up ([signal PartRows.episode_taken]).
##
## WHAT THE NOTE KEEPS OF THE STUDIO IS ITS PARTS' ROWS on the Format card's generic rows ([PartRows]; rows built alone, a test's,
## keep their own): the set's makes, the hands' takes, words and levels ([constant KEPT_ON]). A change is set there, which hands
## it the playing show, and taken back as it is set ([method _hold]).
##
## THE STUDIO'S THINGS ARE THE PIPELINE'S TOO: a row for each (the camera, its tripod, the ring light, the microphone, the blocks,
## the brush, the green screen), each a make an agent designs for this note ([RoleDesign]) and the library holds - Generate
## designs the ones not designed, a row's ⟳ designs another kind of it (the one before stays in the library). They stand on the
## Props card ([WorldProps]), refined and chosen there; the choice is the set's `makes` and the playing studio stands again with
## it. Where a hand or a refine moves one is the thing's own, its place
## ([constant SetPlaces.FACET]) in the store the Format card's rows keep it in ([method _store]), laid as the set's `places` by
## name ([constant Things.MAPS]); an older note's places are handed to it once as it opens ([method _hand_places]).
##
## EACH EPISODE'S LAST PLAN IS KEPT ([method _keep_plan]): its acts' windows' keys, by what it was planned from (the script, its
## take, the acts' words and takes, the makes and places, the head's phrases, the host). An episode opened again takes them at
## once ([method _take_kept_plan]), so what is made shows made before the set stands, and the plan made again replaces them.
##
## What the acts are made on - where the microphone is, its windscreen, the camera - is the format's own set ([SetPart],
## [HandsPart]) as its makes and places are, stood on a worker for this card again whenever one changes. A thing the set slides
## aside from what it would stand through has its place follow it there ([method _take_slid]; a prop whose place `stays` is never
## slid). The acts and their sounds are made again on a thing moved only once the show plays or Generate is pressed: moved while
## the show stands still, it shows where it is at once, and nothing made on where it stands is made until then
## ([method _place_waits]).
##
## EACH EPISODE KEEPS ITS OWN THINGS (the studio's `episode_own`, [EpisodeOwn]): a new episode begins with the things of the one
## before, and each one unlocked on the Props card is designed anew by Generate (another kind of it), the rest kept.
##
## WHAT THE EPISODE'S PLAN ADDS IS BROUGHT ONTO THE SET (its `adds`, written by its producer from the direction: a thing on the
## set only once someone describes it, [method SetPart.adds_of]): Generate designs each one the set does not play yet from the
## plan's words ([method RoleDesign.role_row]), under the key it is to stand by ([method SetPart.free_key]: a room's things are
## many), then looks at it where it stands and places it as asked; its make keeps those words (`asked`), so it is brought once.

## The block each thing's place is laid in by name ([constant Things.MAPS]), its `places` the row an older note kept them on.
## Its steps on the note's Pipeline card ([MadeSteps]): the studio's things, the head's phrases, and each act's sound, made from
## its motion once the things it is done on are designed.
const STEPS := {
	"thing:K": {"label": "Thing", "blurb": "A thing of the set, designed by an agent for the show.", "group": "Things",
		"each": "set_roles", "rules": "table/prop_designer", "again": true, "by": "prop designer"},
	"head": {"label": "The head's phrases", "blurb": "How the creator's head moves: designed by an agent for the show.",
		"group": "Things", "rules": "table/head_designer", "again": true, "asks": "asks", "by": "head designer"},
	"act:K": {"label": "Act", "blurb": "An act's sound, heard from the hands' motion as they do it.", "group": "Sounds",
		"each": "act_numbers", "needs": ["thing:*"], "rules": "table/hands", "again": true, "local": true},
}
const PLACES_IN := "parts/set"
## How many of a thing's place changes can be undone.
const PLACE_UNDO := 40
## The step a slid thing's place is kept to (cm): the Props card's own, so a set stood again stands it the same.
const SLID_STEP := 0.1
## The episode's files that what the acts are planned from is read from, in its folder.
const WATCHED := ["script.md", "take.wav", "take.json", "plan.json"]

var _held := {}                         # what the generic rows keep of the studio, as they read, made safe ([method _hold])
var _parts_rows: PartRows               # the Format card's generic rows the note's choices are kept on (built alone: its own)
var _key := ""                          # the format these rows are of ([Format.REGISTRY]): its set, hands and head
var _reader: ActMarks = null
var _place_undo := {}                   # role -> its places before each change, the latest last ([method undo_place])
var _places_read := {}                  # the places as this card last held them when the block was read
var _things: Things = null              # where each thing's place is kept ([method _store])
var _panel: ReadingPanel = null
var _section: MadeSteps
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
var _plan_for := ""                     # what the plan being made is made from ([method _plan_inputs])
var _kept_tried := ""                   # what a kept plan was last looked for by
var _ask_after_plan := false            # a take asked for: its sound asked as soon as its motion is made
var _show := ""                         # the show its things are designed for: the note's title and the format
var _geo_for := "-"                     # the makes the set's geometry was stood with, as JSON
var _restand := true                    # the makes or the places changed since the set was last stood
var _place_due := false                 # a place changed while the show stood still: the acts made on it once it plays
var _design_errors := {}                # a thing whose design failed -> why
var _plan_adds: Array = []              # what the episode's plan adds to the set, as read: `{thing, words}` each
var _adds := {}                         # ...those not on the set yet, by the key each is to stand by: `{role, words}`
var _head_key := ""                     # the show the head's phrases are kept by ([HeadBank])
var _props: WorldProps = null          # its things on the Props card: their library and its versions
var _heard := Heard.new(self)          # its sounds on the Sound card ([MadeSounds])
var _head_error := ""                   # why the head's phrases could not be designed, the last time


static func for_note(ctx: Dictionary) -> WorldRows:
	var card := WorldRows.new()
	card._key = String(ctx.get("format", "studio"))
	card._panel = ctx.get("workspace") as ReadingPanel
	# (each thing's place its own, in the generic rows' store for it; each episode's things its own: taken again as another
	# episode comes up)
	card._parts_rows = PartRows.or_own(ctx.get("parts_rows") as PartRows, card._key, card)
	card._parts_rows.episode_taken.connect(func() -> void:
		card._design_errors.clear()
		card._retake())
	card._parts_rows.value_changed.connect(func(part: String, _field: String, _was: Variant) -> void:
		if part in ["set", "hands"]:
			card._hold())
	card._hold()
	card._folder = String(ctx.get("folder", ""))
	card._maker.reads = false
	# every sound missing is made as soon as it is: after a restart, a refine, a take or a script written again, never waiting for
	# a press
	card._maker.auto = true
	card._section = MadeSteps.of(card.place_title(), STEPS, card)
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
		card._panel.sound_sections.append(card._heard)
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
	var key := JSON.stringify([_held["makes"], places])
	if key == _geo_for:
		return
	_geo_for = key
	_geo_box = {}
	var box := _geo_box
	var makes: Dictionary = (_held["makes"] as Dictionary).duplicate(true)
	var fmt := _key
	_geo_task = WorkerThreadPool.add_task(func() -> void:
		var built := SetPart.build_of(fmt, makes, places)
		box["geo"] = built.get("geo", {})
		box["slid"] = SetPart.slid_of(built)
		box["places"] = places
		var root: Node = built.get("root")
		if root != null:
			root.free())


func _exit_tree() -> void:
	FileWatch.unwatch("", self)
	# (let go, never waited for as the card goes: each writes only into its own box)
	for task: Variant in [_geo_task, _plan_task]:
		if int(task) >= 0:
			Workers.release(int(task))
	_geo_task = -1
	_plan_task = -1
	_maker.stop()


func _process(_delta: float) -> void:
	if _geo_task >= 0 and WorkerThreadPool.is_task_completed(_geo_task):
		WorkerThreadPool.wait_for_task_completion(_geo_task)
		_geo_task = -1
		_geo = _geo_box.get("geo", {})
		_take_slid(_geo_box.get("slid", {}), _geo_box.get("places", {}))
		# the acts made again on the set as it now stands
		_plan_v += 1
	_stand()
	if _plan_task >= 0 and WorkerThreadPool.is_task_completed(_plan_task):
		WorkerThreadPool.wait_for_task_completion(_plan_task)
		_plan_task = -1
		_keys = _plan_box.get("keys", [])
		_maker.want(_plan_box.get("specs", {}))
		_keep_plan()
		_heard.changed.emit()
	_maker.pump()
	if _changed:
		_changed = false
		_read_script()
		_read_take()
		_read_adds()
		_take_kept_plan()
	if not _geo.is_empty() and _plan_task < 0 and _planned_v != _plan_v and not _place_waits():
		_plan()


## The acts and their sounds planned on a worker as the playing studio plans them ([method HandsWork.of_take], [method
## HandsWork.made_of]): from the episode's script, the block's words and takes, the set as it stands, the episode's take (its
## words and bookend) and the head performed on it (the show's phrases and the Camera card's head camera, read as it is planned) -
## each sound made where what its act holds is drawn, pushed clear - so every window an export plays is made here.
func _plan() -> void:
	_planned_v = _plan_v
	_place_due = false
	_plan_for = _plan_inputs()
	var marks: Dictionary = (_held["marks"] as Dictionary).duplicate(true)
	var takes: Dictionary = (_held["takes"] as Dictionary).duplicate(true)
	_acts = HandsWork.acts_of(_marks_reader(), _script, marks, takes)["acts"]
	_heard.changed.emit()
	_plan_box = {}
	var box := _plan_box
	var script := _script
	var geo := _geo
	var take := _take.duplicate(true)
	var live := _panel != null and is_instance_valid(_panel)
	var bank: Array = _panel.head_bank() if live else []
	var feel: Dictionary = _panel.head_feel() if live else HeadPlan.feel_of([])
	var reader := _marks_reader()
	_plan_task = WorkerThreadPool.add_task(func() -> void:
		var words: Array = take.get("words", [])
		var plan := HandsWork.of_take(reader, script, marks, takes, words,
			float(take.get("intro", ShowFeed.INTRO_DEFAULT)),
			float(take.get("outro", ShowFeed.OUTRO_DEFAULT)))
		box.merge(HandsWork.made_of(plan, geo, HeadPart.head_of(script, words, bank, geo, feel)), true))


## The episode up now's folder watched for its script and its take changing ([FileWatch]), another episode's once it is up.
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


## What the episode up now's plan adds to the set (its `adds`, [method SetPart.adds_of]), read again, and those not on it yet.
func _read_adds() -> void:
	var path := _watched.path_join("plan.json") if not _watched.is_empty() and _watched != "-" else ""
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) \
		if not path.is_empty() and FileAccess.file_exists(path) else null
	_plan_adds = Array((plan as Dictionary).get("adds", [])) if plan is Dictionary and (plan as Dictionary).get("adds") is Array \
		else []
	_take_adds()


## The plan's adds not on the set yet ([member _adds]): each a thing the set takes once someone describes it, unless a make there
## was brought for the same words, or - a role of one - the role is played already; keyed by where each would stand.
func _take_adds() -> void:
	var makes := make_of_all()
	var out := {}
	var words_on := {}
	for c: Variant in makes.values():
		words_on[String((c as Dictionary).get("asked", ""))] = true
	for a: Variant in _plan_adds:
		if not (a is Dictionary):
			continue
		var role := String((a as Dictionary).get("thing", ""))
		var words := String((a as Dictionary).get("words", "")).strip_edges()
		if words.is_empty() or words_on.has(words) or not SetPart.asked(_key, role):
			continue
		var taken := makes.merged(out)
		if not SetPart.many(_key, role) and taken.has(role):
			continue
		out[SetPart.free_key(_key, role, taken)] = {"role": role, "words": words}
	_adds = out


## The words thing [param k] was asked for in (the plan's, or a make brought for them), "" for none.
func asked_words(k: String) -> String:
	if _adds.has(k):
		return String((_adds[k] as Dictionary)["words"])
	return String(make_of(k).get("asked", ""))


## The names the set's things are placed by: each role's, each of many by its own key ([method SetPlaces.place_names]).
func _names() -> Array:
	return SetPlaces.place_names(Format.part_settings(_key, "set"), make_of_all())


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


## What it keeps in the Format card's block: nothing - the generic rows keep it (built alone, its own rows').
func capture() -> Dictionary:
	return _parts_rows.capture() if _parts_rows.get_parent() == self else {}


## ...and back (built alone, taken by its own rows, [method PartRows.apply]).
func apply(cfg: Dictionary) -> void:
	if _parts_rows.get_parent() == self:
		_parts_rows.apply(cfg)
	_retake()


## The rows taken again (the block read, another episode up): an older note's places handed to each thing, a place the file
## says otherwise than this card held said in the log, the episode up now's script and take watched, the studio stood and planned
## again.
func _retake() -> void:
	var was: Dictionary = _places_read
	_hand_places()
	_places_read = places_all()
	for role: Variant in _names():
		if not was.is_empty() and JSON.stringify(was.get(role, {})) != JSON.stringify(_places_read.get(role, {})):
			print("ghost: %s: " % _key + "%s placed %s, read again (it was %s)"
				% [role, JSON.stringify(_places_read.get(role, {})),
				JSON.stringify(was.get(role, {}))])
	_watch()
	_hold()
	_restand = true
	_plan_v += 1


## What the generic rows keep of the studio ([constant KEPT_ON]) taken as they read, made safe: the studio stood again where its
## makes changed, the acts planned again where their takes or words did (their levels are heard as they are).
func _hold() -> void:
	var cfg := {}
	for k: Variant in KEPT_ON:
		cfg[k] = _parts_rows.value(String(KEPT_ON[k][0]), String(KEPT_ON[k][1]))
	var told: Dictionary = cfg["takes"] if cfg["takes"] is Dictionary else {}
	var takes := {}
	for k: Variant in told:
		if int(told[k]) > 0:
			takes[String(k)] = int(told[k])
	var now := {"takes": takes, "makes": SetPart.makes_of(cfg), "marks": HandsPart.marks_of(cfg),
		"levels": HandsPart.levels_of(cfg)}
	_restand = _restand or now["makes"] != _held.get("makes")
	if now["takes"] != _held.get("takes") or now["marks"] != _held.get("marks"):
		_plan_v += 1
	_held = now
	_take_kept_plan()


## What a plan of the episode up now is made from, as a word that changes where any of it does: its script and take, the acts'
## words and takes, the makes and where things are placed, the head's phrases and feel, and the host that makes the sounds.
func _plan_inputs() -> String:
	var live := _panel != null and is_instance_valid(_panel)
	return "%08x" % (hash(JSON.stringify([_script, _take, _held.get("marks", {}), _held.get("takes", {}), _held.get("makes", {}),
		places_all(), _panel.head_bank() if live else [], _panel.head_feel() if live else {},
		ContactSounds.key_of({})])) & 0xffffffff)


## Where the episode up now's last plan is kept: beside the sounds, by its folder.
func _plan_path() -> String:
	return ContactSounds.root.path_join("plans").path_join("%08x.json" % (_watched.hash() & 0xffffffff))


## The plan just made kept for the episode up now ([method _take_kept_plan]), where sounds may be kept.
func _keep_plan() -> void:
	if _watched.is_empty() or _watched == "-" or _plan_for.is_empty() or not ContactSounds.writable():
		return
	var keys: Array = []
	for ks: Variant in _keys:
		keys.append(Array(ks) if ks is PackedStringArray else [])
	Files.write_json(_plan_path(), {"for": _plan_for, "keys": keys})


## The episode up now's kept plan taken while nothing is planned yet, where it was made from what the episode is now: its acts
## read and their windows' keys, so a sound already made shows made at once. The plan made on the set as it stands replaces it.
func _take_kept_plan() -> void:
	if not _keys.is_empty() or _watched.is_empty() or _watched == "-" or _script.is_empty() or _held.is_empty():
		return
	var now := _plan_inputs()
	if now == _kept_tried:
		return
	_kept_tried = now
	var kept: Variant = Files.held(_plan_path(), func(p: String) -> Variant:
		return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null)
	if not (kept is Dictionary) or String((kept as Dictionary).get("for", "")) != now:
		return
	var acts: Array = HandsWork.acts_of(_marks_reader(), _script, (_held["marks"] as Dictionary).duplicate(true),
		(_held["takes"] as Dictionary).duplicate(true))["acts"]
	var keys: Array = (kept as Dictionary).get("keys", [])
	if keys.size() != acts.size():
		return
	_acts = acts
	_keys = []
	for ks: Variant in keys:
		_keys.append(PackedStringArray(ks as Array) if ks is Array else PackedStringArray())
	_heard.changed.emit()


## [param v] kept as the block's [param k] ([constant KEPT_ON]) on the generic rows where it changes, which hand it the playing
## show.
func _keep(k: String, v: Dictionary) -> void:
	if v != _parts_rows.value(String(KEPT_ON[k][0]), String(KEPT_ON[k][1])):
		_parts_rows.put(String(KEPT_ON[k][0]), String(KEPT_ON[k][1]), v)


# --- the studio's things ---------------------------------------------------------------------------------------------

## The make playing thing [param role] (a role, or a key one of many stands by: `{}`, none chosen, [PropMakes]).
func make_of(role: String) -> Dictionary:
	return ((_held["makes"] as Dictionary).get(role, {}) as Dictionary).duplicate(true)


## Thing [param role] (a role, or a key one of many stands by) played by [param choice] from now: kept in the block, the playing
## studio stood again with it - the words it was asked for in carried to whatever plays it after. "" done, else why not.
func choose(role: String, choice: Dictionary) -> String:
	var r := PropMakes.role_of_key(role)
	if not PropMakes.valid_for(r, choice) or not SetPart.roles_of(_key).has(r) or (role != r and not SetPart.many(_key, r)):
		return "nothing here takes that"
	var words := asked_words(role)
	var makes := make_of_all()
	if choice.is_empty():
		makes.erase(role)
	else:
		makes[role] = PropMakes.chosen(choice)
		if not words.is_empty():
			(makes[role] as Dictionary)["asked"] = words
	_design_errors.erase(role)
	_parts_rows.made_anew(role)
	_keep("makes", makes)
	_adds.erase(role)
	return ""


## Thing [param role] taken off this episode's set: only one on it once someone describes it (a piece, a thing in the room) -
## while the plan asks for it, Generate brings it again. "" done, else why not.
func take_off(role: String) -> String:
	if not SetPart.asked(_key, PropMakes.role_of_key(role)) or make_of(role).is_empty():
		return "%s works it: choose another to play it" % place()
	return choose(role, {})


## Whether a place changed while the show stands still (paused or stopped), its acts and their sounds made again on it only once
## the show plays or Generate is pressed: a thing moved shows at once ([SetPart]), and nothing made on where it stands is made
## while it is still being placed. A card with no panel (a test's) waits for nothing.
func _place_waits() -> bool:
	return _place_due and _panel != null and is_instance_valid(_panel) and not (_panel.reading_live() and not Spectrum.paused)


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
	return (_held["makes"] as Dictionary).duplicate(true)


## Every thing's place, as each keeps its own: `{name: place}`.
func places_all() -> Dictionary:
	return SetPlaces.places_of({"places": _store().blocks_by_name(SetPlaces.FACET)}, _names())


## Where role [param role]'s thing is moved from where the studio stands it ({} for nowhere, [constant SetPlaces.FACET]).
func place_of(role: String) -> Dictionary:
	return SetPlaces.place_of(_store().facet_block(role, SetPlaces.FACET))


## Where each thing's place is kept ([constant SetPlaces.FACET]): the store the Format card's rows keep it in (the episode up
## now's, [method PartRows.things_for]), else the note's, else a plain one of its own.
func _store() -> Things:
	if _things == null:
		_things = _parts_rows.things_for(SetPlaces.FACET)
	if _things == null:
		_things = _panel.things if _panel != null else Things.new()
	return _things


## The places an older note kept on the set's row handed to each role's own where it sets none ([method Things.take_maps]); the
## row keeps none of them after ([method PartRows.let_go]).
func _hand_places() -> void:
	var old: Variant = _parts_rows.value("set", "places")
	_parts_rows.let_go("set", "places")
	_store().take_maps(PLACES_IN, {"places": SetPlaces.places_of({"places": old}, _names())})


## Role [param role]'s thing placed at [param place] from now (no version of its prop: the place is this note's, or the episode
## up now's): kept as the thing's own, the playing studio stood again with it. "" done, else why not.
func set_place(role: String, place: Dictionary, why := "by hand") -> String:
	if not _names().has(role):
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
	_place_due = true
	if _panel != null:
		_panel.touch()
	return ""


## Each thing the set slid aside from where its place moved it ([param slid], `{role: Vector2}` cm, [method SetPart.slid_of]) kept
## where it stands: its place across and toward the viewer moved by as far, to the field's step, so the card shows where it is and
## the set stands it there again. Taken only while the places are those it was stood with ([param stood_with]), never for one
## that stays put, and never a step Undo takes back.
func _take_slid(slid: Dictionary, stood_with: Dictionary) -> void:
	if slid.is_empty() or JSON.stringify(stood_with) != JSON.stringify(places_all()):
		return
	for role: Variant in slid:
		var was := place_of(String(role))
		if was.is_empty() or bool(was.get("stays", false)):
			continue
		var by: Vector2 = slid[role]
		var p := was.duplicate()
		p["x"] = snappedf(float(was.get("x", 0.0)) + by.x, SLID_STEP)
		p["z"] = snappedf(float(was.get("z", 0.0)) + by.y, SLID_STEP)
		p = SetPlaces.place_of(p)
		if JSON.stringify(p) == JSON.stringify(was):
			continue
		print("ghost: %s: " % _key + "%s placed %s, slid clear of what it would stand through (it was %s)"
			% [role, JSON.stringify(p), JSON.stringify(was)])
		_store().take_facet(String(role), SetPlaces.FACET, p)
		_places_read = places_all()
		_restand = true
		if _panel != null:
			_panel.touch()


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
	return _parts_rows.keeps_own()


## Whether the next episode keeps role [param role]'s make ([EpisodeOwn]).
func locked(role: String) -> bool:
	return _parts_rows.locked(role)


## Role [param role]'s make locked ([param on]: the next episode keeps it) or unlocked (a new episode designs another). "" done,
## else why not.
func set_locked(role: String, on: bool) -> String:
	return _parts_rows.set_locked(role, on)


## Whether role [param role]'s make came from the episode before, unlocked: Generate designs another for this one (never one on
## the set only once someone describes it: [method _drop_unasked]).
func to_replace(role: String) -> bool:
	return _parts_rows.to_replace(role) and designed(role) and not SetPart.asked(_key, PropMakes.role_of_key(role))


## Whether role [param role] is on the set only once someone describes it and its make came from the episode before, unlocked:
## Generate takes it off this one.
func to_drop(role: String) -> bool:
	return SetPart.asked(_key, PropMakes.role_of_key(role)) and _parts_rows.to_replace(role) and designed(role)


## Each thing on the set only once someone describes it (a set row's `asked`) that came from the episode before unlocked, taken
## off this one on Generate ([method made_generate]): nothing designed in its place nobody asked for.
func _drop_unasked() -> void:
	var makes := make_of_all()
	var dropped := false
	for role: Variant in makes.keys():
		if to_drop(String(role)):
			makes.erase(role)
			_parts_rows.made_anew(String(role))
			dropped = true
	if dropped:
		_keep("makes", makes)


## The episode this one was begun from (its number), "" for none.
func carried_from() -> String:
	return _parts_rows.carried_from()


## Whether thing [param role] has a make that can play it now.
func designed(role: String) -> bool:
	var c := make_of(role)
	return not PropMakes.spec(PropMakes.role_of_key(role), c, 1).is_empty()


## The key [method design] runs role [param role]'s design under ([member RoleDesign.running]).
func _design_key(role: String) -> String:
	return "%s|%s" % [_show.get_slice(":", 0), role]


## Thing [param role] (a role, or a key one of many stands by) designed by an agent and played by what it makes - one asked for in
## words (the plan's, [method asked_words]) designed from them; [param another] asks for another kind of the make playing it now
## (which stays in the library).
func design(role: String, another := false) -> void:
	if RoleDesign.running.has(_design_key(role)):
		return
	_design_errors.erase(role)
	var others: Array = []
	for r: Variant in SetPart.keys_of(_key, make_of_all()):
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
	var words := asked_words(role)
	var r := PropMakes.role_of_key(role)
	var got: Dictionary = await RoleDesign.design(_design_key(role), r, _show, pick, others, was,
		RoleDesign.role_row(r, words) if not words.is_empty() else {})
	if not is_instance_valid(self):
		return
	if not got.has("name"):
		_design_errors[role] = String(got.get("error", "it could not be designed"))
		return
	var name := String(got["name"])
	if not words.is_empty() and asked_words(role).is_empty():
		_adds[role] = {"role": r, "words": words}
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
	# what a make an agent designed is asked once it is looked at in the studio - placed as the words it was asked in say
	var ask := Rules.say("table/prop_refiner.check", {"place": place(), "asked": asked_words(role),
		"has_asked": not asked_words(role).is_empty()})
	var got: Dictionary = await versions.refine(name, ThingLibrary.used_of(e), ask, pick,
		func(line: String) -> void: RoleDesign.running[_design_key(role)] = {"line": "looking at it in %s: %s" % [place(), line]},
		_props.scene_of("role:" + role), "Look at it where it stands in %s and put right whatever is wrong." % place())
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
			"vocabulary": VerbLaws.vocabulary(_things_here(String((_acts[i] as Dictionary).get("thing", "")))),
			"knobs": ActTune.told(), "layers": ActTune.layers_told(), "parts": [], "marks": [], "has_parts": false,
				"has_marks": false}
	# (its sound heard as it stands, knobs and all, before and after each change)
	chat.toolset = func(t: TextTools) -> Object:
		var tools := ActSoundTools.new()
		tools.text = t
		tools.heard_now = func(windows: int) -> Dictionary: return act_heard(own, windows)
		return tools
	return chat


## Act [param own]'s sound as it stands, for its Refine's listen ([ActSoundTools]): `{state}` - "planning" while the acts are
## planned again from their words as they stand, "making" while its first [param windows] windows are made (asked for, where
## nothing makes them yet), "made" once they are (`heard`: each one's heard numbers, [method ContactSounds.heard_of]; `windows`:
## how long the act's sound is in all, s), "failed" (`why`), or "gone" where the episode has no such act.
func act_heard(own: String, windows: int) -> Dictionary:
	if _plan_task >= 0 or _planned_v != _plan_v or _changed or _geo.is_empty():
		return {"state": "planning"}
	var i := -1
	for j in _acts.size():
		if str(int((_acts[j] as Dictionary).get("own", (_acts[j] as Dictionary)["seed"]))) == own:
			i = j
	if i < 0:
		return {"state": "gone"}
	if String((_acts[i] as Dictionary).get("words", "")).strip_edges() != _words_of(own).strip_edges():
		return {"state": "planning"}
	var ks: PackedStringArray = _keys[i] if i < _keys.size() and _keys[i] != null else PackedStringArray()
	if ks.is_empty():
		return {"state": "planning"}
	var heard: Array = []
	var total := 0.0
	for k in ks:
		total += _maker.length_of(k) - (ContactSounds.OVERLAP if total > 0.0 else 0.0)
	for k in ks.slice(0, windows):
		match _maker.state_of(k):
			"made":
				heard.append(ContactSounds.heard_of(k))
			"failed":
				return {"state": "failed", "why": _maker.why(k)}
			"missing":
				_maker.ask(k)
	if heard.size() < mini(windows, ks.size()):
		return {"state": "making"}
	return {"state": "made", "heard": heard, "windows": total}


## The hands as an act's Refine is told them ([method HandsPart.present]): the things on this episode's set, each made of what its
## make is as the set measures it, and [param thing] (the act's own) among them.
func _things_here(thing: String) -> Dictionary:
	var dir := _watched if _watched != "-" else ""
	var asked := HandsPart.asked_of(_key, EpisodeOwn.read(dir), _plan_adds)
	if not thing.is_empty() and not asked.has(thing):
		asked[thing] = ""
	return HandsPart.present(_key, asked, _geo.get("held", {}) as Dictionary)


## Act (by its own number [param own]) words as they stand: as a Refine changed them, else as the script has them.
func _words_of(own: String) -> String:
	if (_held["marks"] as Dictionary).has(own):
		return String(_held["marks"][own])
	for a: Variant in _acts:
		if str(int((a as Dictionary).get("own", (a as Dictionary)["seed"]))) == own:
			return String((a as Dictionary)["words"])
	return ""


## Act [param own]'s words set to [param words] (its verb kept): kept in the block, the act made again from them and played at
## once.
func set_words(own: String, words: String) -> void:
	var marks: Dictionary = (_held["marks"] as Dictionary).duplicate(true)
	marks[own] = words.strip_edges()
	_keep("marks", marks)
	_ask_after_plan = true


## How loud and how muffled act [param i]'s sound is heard (-1: every act's): `{db, muffle}` ([method HandsPart.levels_of]).
func level_of(i: int) -> Dictionary:
	var d: Dictionary = (_held["levels"] as Dictionary).get(_level_key(i), {})
	return {"db": float(d.get("db", 0.0)), "muffle": float(d.get("muffle", 0.0))}


## Act [param i]'s sound (-1: every act's) heard [param db] louder and [param muffle] muffled from now: kept in the block, heard
## at once, nothing made again.
func set_level(i: int, db: float, muffle: float) -> void:
	var k := _level_key(i)
	if k.is_empty():
		return
	var levels: Dictionary = (_held["levels"] as Dictionary).duplicate(true)
	levels[k] = {"db": db, "muffle": muffle}
	_keep("levels", HandsPart.levels_of({"levels": levels}))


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
	var takes: Dictionary = (_held["takes"] as Dictionary).duplicate(true)
	takes[own] = int(takes.get(own, 0)) + 1
	_keep("takes", takes)
	# its sound asked for as soon as its new motion is made
	_section.tell("Another take of act %d: the hands do it again, and its sound is made from that." % (i + 1))
	_ask_after_plan = true


# --- the Pipeline's ----------------------------------------------------------------------------------------------------

## What it hands the note's Pipeline card.
func pipeline() -> PipelineSection:
	return _section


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


# --- the steps' maker: what [MadeSteps] asks -------------------------------------------------------------------------------

## The set's things, by key: one on the set only once someone describes it (its set row's `asked`) only once a make plays it or
## the plan adds it ([member _adds]) - Generate never designs one nobody asked for.
func set_roles() -> Array:
	var out: Array = SetPart.keys_of(_key, make_of_all()).filter(func(r: Variant) -> bool:
		return not SetPart.asked(_key, PropMakes.role_of_key(String(r))) or designed(String(r)))
	for k: Variant in _adds:
		if not out.has(k):
			out.append(k)
	return out


## The acts, by number from 1.
func act_numbers() -> Array:
	return range(1, _acts.size() + 1)


func made_tick() -> void:
	# a take asked for: made once its new motion is
	if _ask_after_plan and _plan_task < 0 and _planned_v == _plan_v:
		_ask_after_plan = false
		_maker.ask_missing()


func step_row(step: String, r: PipelineRow) -> void:
	if step == "head":
		_head_row(r)
	elif step.begins_with("thing:"):
		_thing_row(step.trim_prefix("thing:"), r)
	else:
		var i := int(step.trim_prefix("act:")) - 1
		r.label = act_name(i)
		r.state = state_of_act(i)
		r.said = why_act(i) if r.state == "failed" else "%s - %s" % [length_line(i), String((_acts[i] as Dictionary)["words"])]
		# (an act's sound is made where its words are said: none before the episode's voice is)
		if r.state == "queued" and _take.is_empty():
			r.said = "waits for the episode's voice: its sound is made where its words are said - %s" \
				% String((_acts[i] as Dictionary)["words"])
		r.open = i < _keys.size()


func step_redo(step: String) -> void:
	if step == "head":
		design_head()
	elif step.begins_with("thing:"):
		var role := step.trim_prefix("thing:")
		design(role, designed(role))
	else:
		_another_take(int(step.trim_prefix("act:")) - 1)


## The head's phrases: designed, being designed, failed, or not designed yet.
func _head_row(r: PipelineRow) -> void:
	var running: Dictionary = HeadDesign.running.get(_head_key, {})
	var bank := HeadBank.read(_head_key)
	if not running.is_empty():
		r.state = "running"
		r.said = String(running.get("line", ""))
	elif not _head_error.is_empty():
		r.state = "failed"
		r.said = _head_error
	else:
		r.state = "made" if not bank.is_empty() else "missing"
		r.said = "%d habits: %s" % [bank.size(), ", ".join(PackedStringArray(bank.map(func(p: Dictionary) -> String:
			return String(p["name"]))))] if not bank.is_empty() \
				else "How the creator's head moves: designed by an agent for the show, measured and put right."
	r.vars = {"made": not bank.is_empty()}


## A thing of the set's: designed, being designed, failed, or not designed yet - or carried unlocked, to design again.
func _thing_row(role: String, r: PipelineRow) -> void:
	var made := designed(role)
	var row: Dictionary = PropMakes.ROLES[PropMakes.role_of_key(role)]
	r.label = PropMakes.name_of(PropMakes.role_of_key(role), make_of(role)) if made else String(row["label"])
	var running: Dictionary = RoleDesign.running.get(_design_key(role), {})
	if not running.is_empty():
		r.state = "running"
		r.said = String(running.get("line", ""))
	elif _design_errors.has(role):
		r.state = "failed"
		r.said = String(_design_errors[role])
	elif to_replace(role):
		r.state = "missing"
		r.said = "from episode #%s, unlocked: Generate designs another for this episode (lock it on the Props card to keep it)" \
			% carried_from()
	elif to_drop(role):
		r.state = "missing"
		r.said = "from episode #%s, unlocked: Generate takes it off this episode (lock it on the Props card to keep it)" \
			% carried_from()
	elif _adds.has(role):
		r.state = "missing"
		r.said = "the plan adds it: %s - Generate designs it" % asked_words(role)
	else:
		r.state = "made" if made else "missing"
		r.said = String(row["blurb"]) if not made else "refine it or choose another on the Props card"
	r.vars = {"made": made, "place": place()}


func made_line() -> String:
	var things := 0
	for role: Variant in set_roles():
		if designed(String(role)) and not to_replace(String(role)):
			things += 1
	var made := 0
	for i in _keys.size():
		if state_of_act(i) == "made":
			made += 1
	var out := "%d of %d things designed" % [things, set_roles().size()]
	return out if _keys.is_empty() else "%s, %d of %d sounds made" % [out, made, _keys.size()]


## Generate: the script as it is now, its acts planned at once (a script written since is made into sounds in this same press);
## the head's phrases and the things first, each by an agent, and once no thing is wanting, the sounds not made, each from its
## act's motion - made on the set as it stands.
func made_generate() -> void:
	_place_due = false
	_read_script()
	_read_take()
	_drop_unasked()
	_read_adds()
	if not head_designed():
		design_head()
	var wanting := false
	for role: Variant in set_roles():
		var replace := to_replace(String(role))
		if (replace or not designed(String(role))) and not RoleDesign.running.has(_design_key(String(role))):
			wanting = true
			design(String(role), replace)
	if not wanting:
		_maker.ask_missing()


func made_busy() -> bool:
	if HeadDesign.running.has(_head_key) or planning():
		return true
	for role: Variant in set_roles():
		if RoleDesign.running.has(_design_key(String(role))):
			return true
	return _maker.busy()


func made_blocked() -> String:
	if _place_waits():
		return "%s's things were moved: their sounds are made again on where they stand once the show plays - press Play or Generate" % place()
	var waiting := 0
	for i in _keys.size():
		if state_of_act(i) != "made":
			waiting += 1
	if waiting > 0 or _maker.busy() or planning():
		return "%s's sounds are still being made (%d act%s waiting): an export plays only what is made - wait for the Pipeline's rows for them, or press Generate" % [place(), waiting, "" if waiting == 1 else "s"]
	return ""


func made_missing() -> bool:
	if _place_waits() or not head_designed():
		return true
	for role: Variant in set_roles():
		if not designed(String(role)) or to_replace(String(role)):
			return true
	for i in _keys.size():
		if state_of_act(i) != "made":
			return true
	return _keys.is_empty() and not _script.is_empty()


func made_stop() -> void:
	_maker.stop()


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
