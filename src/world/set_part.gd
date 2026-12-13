extends FormatPart
class_name SetPart

## SetPart - a set: things by role, each a make ([PropMakes]) worked through its rig ([PropRig]), placed by data
## (next/formats_as_data.md). What a format's definition writes (its `set`, [method stand]):
##
##   things  in order, each `{key, role, salt, copies, at, by, by_else, turn, lies, layer, light_round, placed_as, ground, asked,
##           many}`:
##           `key` the thing's name in the set (its role's, where `role` is not written), drawn with `salt` and the set's seed;
##           `copies` more things of the same make (a pair of blocks); `at` where it stands - a point `[x, y, z]` (meters, the
##           set's space) or another thing's anchor, `{"of": "camera", "point": "foot"}` - with its own point `by` brought there
##           (`by_else` where its make has no such point; none: its origin); `turn` degrees about its upright; `lies` a resting
##           place `[[x, y, z], [deg x, y, z]]` (a thing laid out of shot until an act takes it up); `layer` the one render layer
##           all of it is drawn on (what a camera of the set's own leaves out), `light_round` its lights shining past that layer;
##           `placed_as` the name a note places it by (both blocks a "block"); `ground` where it is what the set stands in (a
##           room): never rested, never rested on; `asked` it is on the set only once someone describes it (the plan's `adds`, the
##           Props card's "+ Add"), `many` any number of it, each under its own key (`dressing`, `dressing_2`, [method keys_of])
##           and its own salt, and each set down on what is under where it stands unless its place hangs it ([constant
##           SetPlaces.FACET] `hung`).
##   floor   how high the floor is (m): the ground of a set written by hand ([Resting]), what nothing stands below.
##   lights  the set's own lights, each `{kind: spot | directional, name, color, energy, at, aim, range, angle, attenuation,
##           shadow_blur, rotation}` ([constant LIGHT]).
##   generator  where the things are drawn and placed rather than written: a row of [constant GENERATORS] by its key, told its
##           `generated` settings and what the format hands it ([method generate]: a writing desk's look and number). Its script's
##           static `generate(inputs, told) -> {root, things: [{key, role, made | rig}], ...}` stands them off the tree,
##           each `made` a [method Props.build] result already placed under `root` (or the [PropRig] it made of one, `rig`);
##           the rest of what it hands back is the stood set's `generated`, but its `ground` (the tops it stood its things on,
##           [Resting]), its `floor` (how high the floor under them is, else the set's), its `fixtures` (`{name: PropRig}`: what it
##           stood that is no thing of the set and may burn or shine, the desk itself) and each thing's `settle` (set down by a
##           hand wherever it was put).
##           Its things are rigs, anchored, audited and published as any set's are.
##           The things a definition writes beside a generator stand with its own (a tablet lying on a drawn desk), played by
##           the note's makes and moved by its places as any set's are (the things an episode brings to a drawn desk).
##
## Each thing publishes its anchors as the set stands it - its points, and its `foot` (its drawn lowest, under where it stands) -
## before the note's places move anything, so a thing placed on another's anchor stays put when the other is moved: each place
## moves its own thing ([constant SetPlaces.FACET]). THEN THE SET RESTS ([method Resting.rest_set]): each thing a place moves, or
## a hand set down, stands on the highest surface under its foot - the set's ground, or another's top that holds it, climbing
## onto it or sliding aside - its Up a lift over it; what stood on it goes with it; and in a set written by hand nothing stands
## in the ground. Built off the tree (a worker builds it).
##
## WHATEVER BURNS ON A SET IS LIT, whoever brought it ([method burning_of], the stood set's `burning`: every thing whose make has
## a wick, its generator's, its definition's and its episode's alike): here ([SetFlames]), tuned by the format's Environment - fitted to the
## work it lights where the set's generator says what that is (its `work`, [method SetFlames.fit]), else eased onto what it stands
## on - unless the format has a light of its own for its set (its generator's row says `lights_flames`). A set read for what burns is
## asked for `burning`, never a list of its generator's.
##
## MOUNTED in a format (its definition's part, these its settings), it stands the set the note's Format block chooses - its
## `makes` (each a make its role can take, [method makes_of]) and `places` - whenever they change (a generated set whenever its
## format hands it other inputs), on a worker with the show held till it lands ([method ShowFeed.wait_for]; at once where pictures
## wait for what is built, [method ShowFeed.render_waits]: a render or a test), and puts it in the format's world in place of the
## one before ([member Format.world_root]): the format's [member Format.world_rigs] and [member Format.world_set] are it, `geo`
## what the format or one of its parts works out of where its things stand (by answering `measure_set(rigs, places)`, asked on the
## same worker: it touches no tree; [method HandsPart.measure_set]), and a format answering `set_stood(stood)` is told. Every set
## is stood with its `seed`, never the session's: what is made for it (a sound on its windscreen) is the same on a card, in a
## render and in an agent's look.
##
## Test: tests/studio/studio_script_check.gd (the studio's set, from its definition), studio_live_check (stood again as a note
## chooses another make).

const FIELDS := {
	"things": {"label": "Things", "type": "list", "default": [], "of": THING,
		"blurb": "Its things, in the order they stand ([constant THING])."},
	"lights": {"label": "Lights", "type": "list", "default": [], "of": LIGHT, "blurb": "Its own lights ([constant LIGHT])."},
	"seed": {"label": "Seed", "type": "seed", "default": 1,
		"blurb": "The number every make of the set is drawn with, wherever it is stood."},
	"floor": {"label": "Floor", "type": "meters", "default": 0.0,
		"blurb": "How high the floor is: what a set written by hand stands its things on, nothing below it."},
	"generator": {"label": "Generator", "type": "ref", "to": "generators", "default": "",
		"blurb": "What draws and places its things, by its key ([constant SetPart.GENERATORS]); none: its things stand where they are written."},
	"generated": {"label": "Told its generator", "type": "map", "default": {}, "of": {"type": "data"},
		"blurb": "The generator's own settings (each generator's rows say)."},
	"makes": {"was": "makes", "label": "Played by", "type": "map", "default": {}, "note": true, "of": {"type": "map"},
		"blurb": "The props that play the set's things, `{role: its make}` - designed and chosen on the Props card; a role left out stands nothing of its own."},
	"places": {"was": "places", "label": "Moved", "type": "map", "default": {}, "note": true, "of": {"type": "map"},
		"blurb": "Where each thing is moved from where the set stands it, `{name: its place}` - placed by hand on the Props card, each thing's own (its `moved`, laid here by name), resting on what is under it there."},
}

## A thing of the set, as the header says: where `at` is a point or another thing's anchor and a copy a row or a name alone,
## the value is either.
const THING := {"type": "record", "fields": {
	"key": {"type": "key"}, "role": {"type": "ref", "to": "roles"}, "salt": {"type": "text"},
	"copies": {"type": "list", "of": {"type": "data"}, "blurb": "Each `{key, lies}` over the thing's own, or a key alone."},
	"at": {"type": "data",
		"blurb": "A point `[x, y, z]` (meters) or another thing's anchor, `{of, point}` (its `foot` or a point)."},
	"by": {"type": "key"}, "by_else": {"type": "vec3"}, "turn": {"type": "degrees"},
	"lies": {"type": "list", "of": {"type": "vec3"},
		"blurb": "Where it rests and how it is turned: `[[x, y, z], [deg x, y, z]]`."},
	"layer": {"type": "whole"}, "light_round": {"type": "toggle"}, "placed_as": {"type": "key"}, "ground": {"type": "toggle"},
	"asked": {"type": "toggle"}, "many": {"type": "toggle"},
	"apart": {"type": "meters", "blurb": "How far apart the things of `many` stand (none: 0.45 m)."},
	"fold": {"type": "meters",
		"blurb": "How far to each side the row of `many` runs before it turns toward the viewer (0: never)."},
	"spread": {"type": "data",
		"blurb": "The things of `many` each stood by its own size over a stretch of the top, clear of the others ([Spread]): `over` and `clear` as `[x0, z0, x1, z1]` (m), `gap` between two, `low` how tall a thing may be in front of what is kept clear, `room` how far apart is far enough, `pull` how much each prefers the middle, `turns` the most degrees each is turned."},
	"expected": {"type": "toggle",
		"blurb": "The set has none of its own: a plan is told to list every one its brief describes."}}}

## A light of the set's own, as the header says (a directional light reads only its name, energy, color and rotation).
const LIGHT := {"type": "record", "fields": {
	"kind": {"type": "choice", "options": ["spot", "directional"], "default": "spot"}, "name": {"type": "text"},
	"color": {"type": "color"}, "energy": {"type": "number"}, "at": {"type": "vec3"}, "aim": {"type": "vec3"},
	"range": {"type": "meters"}, "angle": {"type": "degrees"}, "attenuation": {"type": "number"},
	"shadow_blur": {"type": "number"}, "rotation": {"type": "vec3"}}}

## What may draw and place a set's things ([method generate]): each a script whose static `generate(inputs, told)` stands them;
## `lights_flames` where the formats it stands for light what burns on it themselves.
const GENERATORS := {
	"dispatch": {"label": "The Dispatch desk", "script": "res://src/legacy/bespoke/dispatch_set.gd",
		"blurb": "The Dispatch desk in its hollow of roots: every thing on it its role's make, packed by its own outline and laid with its cables, the roots round it ([DispatchSet], [Growth]), from the screens' labels, the night's number, what the script uses and the note's makes."},
	"table": {"label": "A card table's things", "script": "res://src/legacy/bespoke/table_set.gd", "lights_flames": true,
		"blurb": "The set dresser's things stood round a card table's cards, the deck box first ([TableSet]): each written where it stands, else in its zone with its group, resting on another where it says; handed the table's plan, top, lens and the cloth's heat."},
	"desk": {"label": "A writing desk", "script": "res://src/legacy/bespoke/desk_look.gd",
		"blurb": "A desk's top and what lies on it round the pad, drawn from the desk's number and what was chosen for it ([DeskLook]); told `clear` `[x, z]`, the half-size of a stretch round the middle where nothing lies (a book open on it)."},
}

## Who holds the show while a set is stood ([method ShowFeed.wait_for]).
const WAIT_FOR := "set"

## The flames of what burns on the set, where its format lights none of them.
var _flames := SetFlames.new()

## The set as it last stood here (`{root, rigs, anchors, geo}`), {} before.
var stood := {}:
	set(x):
		stood = x
		_over_time.clear()
		for step: Variant in (x.get("generated", {}) as Dictionary).get("over_time", []) if x.get("generated") is Dictionary \
			else []:
			if step is Callable:
				_over_time.append(step)
var _over_time: Array[Callable] = []   # what its generator made that changes over show time ([method pose])
## A test's: every set stood on a worker even where pictures wait for what is built ([method ShowFeed.render_waits]).
static var away_in_tests := false
var _task := -1
var _box := {}
static var _drop_lock := Mutex.new()   # a set's box between its worker and a part letting it go ([method _let_go])
var _for := ""
var _subs: Object = null
var _seen := -2
var _want: Array = []                  # the set last asked for: [makes, places, inputs], stood once what stands now lands
var _waiting := false
var _asked: Array = []                 # what the set standing was stood with: [makes, places, inputs]
var _rested := {}                      # each node a preview moved -> where its set rested it


## The things the show audit samples ([RigSamples], [ShowAudit]): every thing of the set by its name - its node, its role (copies
## of one role are one kind), whether a hand holds it now (its rig held, or a part that holds it says so: its `holds(key)`) and
## whether it is the ground itself (never sunk in it); {} until the set stands.
func audit_things() -> Dictionary:
	var out := {}
	var rigs: Dictionary = stood.get("rigs", {})
	var roles: Dictionary = stood.get("roles", {})
	var grounds: Dictionary = stood.get("grounds", {})
	for k: Variant in rigs:
		var rig: PropRig = rigs[k]
		out[String(k)] = {"node": rig.node, "kind": String(roles.get(k, k)), "held": rig.held or _held_by_part(String(k)),
			"ground": grounds.has(k)}
	return out


## The surfaces the show audit finds a thing sunk in ([RigSamples], [ShowAudit]): the set's ground ([Resting]) where its root
## stands, each `{y, outline, thick, node}` - `node` the set's root, whose place the audit lays them in; [] until the set stands.
func audit_surfaces() -> Array:
	var out: Array = []
	var root: Variant = stood.get("root")
	if not (root is Node3D) or not is_instance_valid(root):
		return out
	for s: Variant in stood.get("ground", []):
		var d: Dictionary = (s as Dictionary).duplicate()
		d["node"] = root
		out.append(d)
	return out


## Where the thing playing [param role] stands, as its generator says (its `stands_at`), ZERO where it says nothing ([method
## Format.where] asks the rig's place then).
func stands_at(role: String) -> Variant:
	var at: Variant = (stood.get("generated", {}) as Dictionary).get("stands_at")
	return (at as Callable).call(role) if at is Callable else null


## What the set's generator made that changes over show time, at [param t] (its `over_time`: each `(t) -> void`, the roots that
## grow).
func pose(t: float) -> void:
	for step in _over_time:
		if step.is_valid():
			step.call(t)


func _held_by_part(key: String) -> bool:
	for p in format.parts:
		if p != self and p.has_method("holds") and bool(p.call("holds", key)):
			return true
	return false


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_seen = -2
	return false


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_by_generator = not String(setting("generator")).is_empty()


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _by_generator := false


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_land()
	_burn()
	# (a generated set is stood as its format hands it inputs, [method generate])
	if not _settings_taken:
		_take_settings()
		# (the note chose another make or place for a thing its definition writes beside the generator's)
		if _by_generator and _handed:
			_stand_generated()
	if _by_generator:
		return
	# (no note bound: the set its definition says, with no note's choices - a note bound later stands it again only where it
	# chooses)
	if (_subs == null or not is_instance_valid(_subs)) and _for.is_empty():
		restand({}, {})
	if _subs != null and is_instance_valid(_subs):
		var v := LiveDocument.version(_subs)
		if v < 0 or v != _seen:
			_seen = v
			# (the note's choices are this part's rows, laid over its settings by the format: [method Format.take_note])
			var block := {"makes": setting("makes"), "places": setting("places")}
			var makes := makes_of(block)
			var places := SetPlaces.places_of(block, SetPlaces.place_names(settings, makes))
			_preview(makes, places)
			restand(makes, places)


func release() -> void:
	_subs = null
	_seen = -2
	_let_go()


func _exit_tree() -> void:
	_let_go()


## A set being stood let go, never waited for ([Workers.release]): the worker frees what it stood once nobody is left to take it.
func _let_go() -> void:
	if _task >= 0:
		var root: Variant = null
		_drop_lock.lock()
		_box["dropped"] = true
		if _box.has("set"):
			root = (_box["set"] as Dictionary).get("root")
		_drop_lock.unlock()
		if root is Node and is_instance_valid(root):
			(root as Node).free()
		Workers.release(_task)
	_task = -1
	_hold(false)


## A generated set its format stands itself, inside its own build (a card table's, on its worker with the whole format out of the
## tree, [TableSet]): its generator run now with [param inputs], under the root the inputs hand it (the format's own, never moved
## or named), its things made rigs and anchored as any set's, and it the format's set from now on ([member Format.world_rigs],
## [member Format.world_set], each part told as it is), each thing moved by its place in [param places] (`{name: place}`,
## [constant SetPlaces.FACET]) and rested ([method Resting.rest_set]). The stood set.
func stand_now(inputs: Dictionary, places := {}) -> Dictionary:
	var spec := {"generator": setting("generator"), "generated": setting("generated"), "things": setting("things"),
		"floor": setting("floor")}
	var got := _generated(String(setting("generator")), spec, inputs, places, true, int(setting("seed")))
	got["geo"] = {}
	stood = got
	_asked = [{}, places.duplicate(true), {}]
	_rested.clear()
	format.world_rigs = stood["rigs"]
	format.world_set = stood
	for p in format.parts:
		if p != self and p.has_method("stood"):
			p.call("stood", stood)
	return stood


## A generated set ([constant GENERATORS]) stood as its format hands it [param inputs] - whatever its generator draws from (a
## desk's look, its number and its top's height) - with [param places] and the note's own makes and places for the things its
## definition writes ([method _stand_generated]); again only where they changed.
func generate(inputs: Dictionary, places := {}) -> void:
	_inputs = inputs
	_places = places
	_handed = true
	_stand_generated()


## What a generated set was last handed to stand from ([method generate]), {} before it was: what stands the same set off the
## tree ([method build_of]). Read, never changed.
func handed() -> Dictionary:
	return _inputs if _handed else {}


var _handed := false    # a generated set was handed what it stands from ([method generate])
var _inputs := {}       # ...what
var _places := {}       # ...and the places handed with it


## The generated set stood from what it was last handed, the things its definition writes beside the generator's played by the
## note's makes and moved by the note's places as any set's are.
func _stand_generated() -> void:
	var block := {"makes": setting("makes"), "places": setting("places")}
	var makes := makes_of(block)
	restand(makes, _places.merged(SetPlaces.places_of(block, SetPlaces.place_names(settings, makes)), true), _inputs)


## The set stood again with [param makes] and [param places] (a generated one with [param inputs]), unless that is the set
## standing or being stood: on a worker, the show held till it lands, or at once where pictures wait for what is built. Asked
## while one is being stood, it is stood once that one lands.
func restand(makes: Dictionary, places := {}, inputs := {}) -> void:
	var key := str([makes, places, inputs])
	_want = [makes, places, inputs]
	if key == _for or _task >= 0:
		return
	_for = key
	_box = {}
	var box := _box
	var spec := {"things": setting("things"), "lights": setting("lights"), "generator": setting("generator"),
		"generated": setting("generated"), "floor": setting("floor")}
	var seed := int(setting("seed"))
	var who: Object = format.answerer("measure_set")
	if who == null:
		for p in format.parts:
			if p.has_method("measure_set"):
				who = p
				break
	# (what the worker calls holds nothing of the part, which may go meanwhile: its `measurer`)
	var by := Callable()
	if who != null:
		by = who.call("measurer") if who.has_method("measurer") else Callable(who, "measure_set")
	var m := makes.duplicate(true)
	var pl := places.duplicate(true)
	var made := func() -> void:
		var s := stand(spec, seed, m, pl, inputs)
		s["geo"] = by.call(s["rigs"], pl) if by.is_valid() else {}
		(s["geo"] as Dictionary)["ground"] = s.get("ground", [])
		box["asked"] = [m, pl, inputs]
		_drop_lock.lock()
		box["set"] = s
		var gone := box.has("dropped")
		_drop_lock.unlock()
		if gone and s.get("root") is Node:
			(s["root"] as Node).free()
	if (ShowFeed.render_waits() and not away_in_tests) or not format.is_inside_tree():
		made.call()
		_task = -2
		_land()
		return
	_waiting = true
	format.feed.wait_for(WAIT_FOR, true)
	# (what is seen as it is set goes before what is made for later)
	_task = WorkerThreadPool.add_task(made, true, "a set")


## The set, once the worker has stood it: put in the format's world in place of the one before, and the format told; then the set
## asked for meanwhile, if another.
func _land() -> void:
	if _task == -1 or (_task >= 0 and not WorkerThreadPool.is_task_completed(_task)):
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_hold(false)
	var got: Dictionary = _box.get("set", {})
	if got.is_empty() or format.world_root == null:
		return
	if not stood.is_empty() and is_instance_valid(stood["root"]):
		(stood["root"] as Node).queue_free()
	stood = got
	_asked = _box.get("asked", [])
	_rested.clear()
	format.world_root.add_child(stood["root"])
	format.world_rigs = stood["rigs"]
	format.world_set = stood
	# every part that binds itself to what stood (a screen its glass, a thing's ways), then the format
	for p in format.parts:
		if p != self and p.has_method("stood"):
			p.call("stood", stood)
	format.asked("set_stood", [stood])
	_light_flames()
	if not _want.is_empty() and str(_want) != _for:
		_preview(_want[0], _want[1], _want[2])
		restand(_want[0], _want[1], _want[2])


## What burns on the set just stood lit here, unless its format lights it: fitted to the work the set's generator says it lights, else
## each eased onto what it stands on - the world's glow with it ([method WorldPart.burns]), and what casts their shadows cut fine
## enough for them ([ShadowCasters]).
func _light_flames() -> void:
	if bool((GENERATORS.get(String(setting("generator")), {}) as Dictionary).get("lights_flames", false)):
		return
	_flames.build(stood["burning"], stood["root"], int(setting("seed")), "set")
	var world := format.part_by("world")
	if world != null:
		world.call(&"burns", not _flames.things.is_empty())
	var work: Dictionary = (stood.get("generated", {}) as Dictionary).get("work", {})
	if not work.is_empty():
		# (whatever the work is, what is worked there casts on it too)
		_flames.fit(work)
		ShadowCasters.cut_under(format.world_root)
	elif not _flames.things.is_empty():
		_flames.ease()
		ShadowCasters.cut_under(stood["root"])


## The flames lit here as they burn now, tuned by the format's Environment where it changed.
func _burn() -> void:
	if _flames.things.is_empty():
		return
	_flames.heed(format)
	_flames.tick(maxf(format.feed.show_time(), 0.0))


## Every thing of stood set [param set] that burns, as [SetFlames] lights it: each of its rigs with a wick, then what its
## generator stood beside them (`fixtures`), by the name the Environment card keeps its light by - its own where its role is one
## of many, else its role's (a pair of blocks a "block").
static func burning_of(set: Dictionary) -> Array:
	var out: Array = []
	var roles: Dictionary = set.get("roles", {})
	for k: Variant in set["rigs"]:
		var role := String(roles.get(k, k))
		SetFlames.add(out, String(k) if PropMakes.role_of_key(String(k)) == role else role, (set["rigs"][k] as PropRig).built)
	var fixtures: Dictionary = set.get("fixtures", {})
	for k: Variant in fixtures:
		SetFlames.add(out, String(k), (fixtures[k] as PropRig).built)
	return out


## The metadata a thing's node carries while it is shown moved before its set stands again ([method _preview]): how far it is
## moved, in its parent's space, laid over where the work poses it ([method Work.tick]).
const NUDGED := &"set_nudged"


## A set its format stands itself ([method stand_now]) shown at once with [param places] (`{name: place}`): each thing whose place
## changed moved there from where the set rested it ([method _preview]), until the format stands it again.
func move_to(places: Dictionary) -> void:
	_preview({}, places, {})


## The set standing shown at once with [param places] where only places changed (the same [param makes] and [param inputs]): each
## thing whose place changed moved from where its set rested it (slid aside or not) to it, turned and sized as much; its rest
## left to the set stood again, which lands in its place.
func _preview(makes: Dictionary, places: Dictionary, inputs := {}) -> void:
	if stood.is_empty() or not stood.has("rest") or _asked.size() != 3 or str(_asked[0]) != str(makes) \
			or str(_asked[2]) != str(inputs):
		return
	for d: Dictionary in stood["rest"]:
		var node: Node3D = d["node"]
		if not is_instance_valid(node):
			continue
		var was := SetPlaces.place_of(d.get("place", {}))
		var now: Dictionary = places.get(String(d.get("as", "")), {})
		if str(was) == str(now) and not _rested.has(node):
			continue
		# (from where it rested: slid aside from where it was moved, [Resting])
		var slid: Vector2 = d.get("slid", Vector2.ZERO)
		was["x"] = float(was.get("x", 0.0)) + slid.x * 100.0
		was["z"] = float(was.get("z", 0.0)) + slid.y * 100.0
		# (a thing not hung is lowered no further than onto what is under it, as [Resting] stood it: `raised` over what its Up
		# asked, `low` how far lower it may go)
		if not bool(now.get("hung", false)):
			was["y"] = float(was.get("y", 0.0)) + float(d.get("raised", 0.0))
			now = now.duplicate()
			now["y"] = maxf(float(now.get("y", 0.0)), float(was["y"]) - float(d.get("low", INF)))
		if not _rested.has(node):
			_rested[node] = node.transform
		var rested: Transform3D = _rested[node]
		node.transform = moved_by(rested, was, now)
		# (what the work poses each frame is moved as far, [method Work.tick])
		node.set_meta(NUDGED, node.transform * rested.affine_inverse())


## Transform [param rested] (a thing as its set rested it with place [param was]) moved to place [param now] ([SetPlaces]): as
## far across, up and toward the viewer as the places differ, turned and sized about its own origin as [Resting] turns it.
static func moved_by(rested: Transform3D, was: Dictionary, now: Dictionary) -> Transform3D:
	var k0 := float(was.get("scale", 1.0))
	var k1 := float(now.get("scale", 1.0))
	var turned := _turn_of(now) * _turn_of(was).inverse() * rested.basis.scaled(Vector3.ONE * (k1 / k0))
	var by := Vector3(float(now.get("x", 0.0)) - float(was.get("x", 0.0)), float(now.get("y", 0.0)) - float(was.get("y", 0.0)),
		float(now.get("z", 0.0)) - float(was.get("z", 0.0))) * 0.01
	return Transform3D(turned, rested.origin + by)


## The turn place [param p] gives a thing, as [Resting] turns it.
static func _turn_of(p: Dictionary) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(float(p.get("tilt", 0.0))), deg_to_rad(float(p.get("turn", 0.0))),
		deg_to_rad(float(p.get("roll", 0.0)))))


func _hold(on: bool) -> void:
	if _waiting == on:
		return
	_waiting = on
	if format != null and format.feed != null:
		format.feed.wait_for(WAIT_FOR, on)


## The makes a Format block [param block] chooses: `{key: choice}` ([PropMakes]), each one the role its key plays can take
## ([method PropMakes.role_of_key]).
static func makes_of(block: Dictionary) -> Dictionary:
	var out := {}
	var m: Dictionary = block.get("makes", {}) if block.get("makes") is Dictionary else {}
	for role: Variant in m:
		if PropMakes.valid_for(PropMakes.role_of_key(String(role)), m[role]) and not (m[role] as Dictionary).is_empty():
			out[String(role)] = (m[role] as Dictionary).duplicate(true)
	return out


## The set [param spec] describes (its `things` and `lights`, above) stood off the tree with [param seed], the makes a note chose
## ([param makes], `{role: choice}`) and its places ([param places], `{name: place}`), then rested ([method Resting.rest_set]):
## `{root, rigs: {key: PropRig}, anchors: {key: {point: Vector3, "foot": Vector3}}, roles, grounds, ground, burning}` - `grounds`
## the things that are the ground itself, `ground` the surfaces it stands on ([Resting]), `burning` what burns on it ([method
## burning_of]). A role with no make stands nothing. Where it
## names a `generator`, that stands its things from [param inputs] ([constant GENERATORS]), and what else it hands back is the
## set's `generated`. Touches no tree.
static func stand(spec: Dictionary, seed: int, makes := {}, places := {}, inputs := {}) -> Dictionary:
	var gen := String(spec.get("generator", ""))
	if not gen.is_empty():
		return _generated(gen, spec, inputs, places, false, seed, makes)
	var root := Node3D.new()
	root.name = "Set"
	var out := {"root": root, "rigs": {}, "anchors": {}, "roles": {}, "grounds": {},
		"ground": [Resting.floor_at(float(spec.get("floor", 0.0)))]}
	var rest: Array = []
	_stand_things(spec, seed, makes, places, out, rest)
	Resting.rest_set(rest, root, out["ground"], true)
	out["rest"] = rest
	out["burning"] = burning_of(out)
	for l: Variant in spec.get("lights", []):
		_light(root, l as Dictionary)
	return out


## The things [param spec] writes (its `things`, above) stood under [param out]'s `root` with [param seed] and [param makes], each
## a rig of [param out] anchored where it stands (`rigs`, `anchors`, `roles`, `grounds`), and added to [param rest] with its
## place in [param places] for the set to rest ([method Resting.rest_set]).
static func _stand_things(spec: Dictionary, seed: int, makes: Dictionary, places: Dictionary, out: Dictionary,
		rest: Array) -> void:
	var root: Node3D = out["root"]
	var rigs: Dictionary = out["rigs"]
	var anchors: Dictionary = out["anchors"]
	var roles: Dictionary = out["roles"]
	var grounds: Dictionary = out["grounds"]
	# (the footprints a spread thing keeps clear of: what stands as this begins, then each thing spread)
	var taken: Array = []
	for k: Variant in rigs:
		taken.append(_footprint(SetPlaces.box_of((rigs[k] as PropRig).node)))
	for th: Dictionary in _each_of(spec.get("things", []), makes):
		var key := String(th.get("key", th.get("role", "")))
		var role := String(th.get("role", key))
		var b := PropMakes.made(role, makes.get(key, {}) if makes.get(key) is Dictionary else {},
			hash([seed, String(th.get("salt", key))])) if bool(th.get("many", false)) \
			else PropMakes.made(role, makes.get(role, {}) if makes.get(role) is Dictionary else {},
				hash([seed, String(th.get("salt", key))]))
		if b.is_empty():
			continue
		var rig := PropRig.new(b)
		# ...and its copies, each a thing of its own that may stand or lie elsewhere (`{key, lies}`, or a name alone)
		var each: Array = [th]
		for c: Variant in th.get("copies", []):
			var own := th.duplicate()
			own.erase("copies")
			own.merge(c if c is Dictionary else {"key": String(c)}, true)
			each.append(own)
		for k in each.size():
			var one: Dictionary = each[k]
			var r: PropRig = rig if k == 0 else rig.copy()
			var name := String(one.get("key", key))
			rigs[name] = r
			roles[name] = role
			root.add_child(r.node)
			_place(r, one, anchors)
			if one.get("spread") is Dictionary:
				_spread(r, one, out, taken, hash([seed, String(one.get("salt", name))]))
			anchors[name] = {"rig": r, "xf": r.node.transform, "foot": _foot_of(r)}
			if bool(one.get("ground", false)):
				grounds[name] = true
			rest.append({"node": r.node, "place": places.get(String(one.get("placed_as", name)), {}),
				"ground": grounds.has(name), "settle": bool(one.get("many", false)), "as": String(one.get("placed_as", name))})
			if one.has("layer"):
				_layer(r.node, int(one["layer"]))
				if bool(one.get("light_round", false)):
					_light_round(r.node, int(one["layer"]))


## Rig [param rig] of thing [param th] stood where its `spread` puts it ([Spread]) by [param number], turned by it first, clear
## of the footprints [param taken], which its own joins: on one of [param out]'s tops, at the height it was placed at.
static func _spread(rig: PropRig, th: Dictionary, out: Dictionary, taken: Array, number: int) -> void:
	var told: Dictionary = th["spread"]
	var most := float(told.get("turns", 0.0))
	if most > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([number, "turn"])
		rig.node.basis = Basis(Vector3.UP, deg_to_rad(rng.randf_range(-most, most))) * rig.node.basis
	var box := SetPlaces.box_of(rig.node)
	var at := rig.node.position
	var foot := Rect2(box.position.x - at.x, box.position.z - at.z, box.size.x, box.size.z)
	var p := Spread.spot(foot, box.size.y, Spread.rule_of(told, out.get("ground", [])), taken, number)
	rig.node.position = Vector3(p.x, at.y, p.y)
	taken.append(Rect2(foot.position + p, foot.size))


## Box [param b] as the footprint it stands on: across and toward the viewer.
static func _footprint(b: AABB) -> Rect2:
	return Rect2(b.position.x, b.position.z, b.size.x, b.size.z)


## How far apart the things of many stand where their set stands them (m; a thing's own `apart` in place of it): each after the
## first that far beside the one before, across, on alternate sides, until it is placed.
const MANY_APART := 0.45


## Things [param things] as a set stands them: a thing of many (`many`) once for each key [param makes] plays it under, in their
## order ([method keys_of]), its key that one, its salt that key's, and where it stands [constant MANY_APART] beside the others.
static func _each_of(things: Array, makes: Dictionary) -> Array:
	var out: Array = []
	for th: Dictionary in things:
		if not bool(th.get("many", false)):
			out.append(th)
			continue
		var role := String(th.get("role", th.get("key", "")))
		var keys := _many_keys(role, makes)
		for i in keys.size():
			var k := String(keys[i])
			var one := th.duplicate()
			one["key"] = k
			one["role"] = role
			one["placed_as"] = k
			one["salt"] = "%s %s" % [String(th.get("salt", role)), k] if k != role else String(th.get("salt", role))
			if th.get("at") is Array and i > 0:
				one["at"] = many_at(th["at"], i, float(th.get("apart", MANY_APART)), float(th.get("fold", 0.0)))
			out.append(one)
	return out


## The keys [param makes] plays role [param role] under, the role's own first, then by number.
## Where thing [param i] of many stands, the first at [param at]: each after it [param apart] beside the one before, on alternate
## sides - and, past [param fold] to a side (0: never), on toward the viewer from there, so a long row stands round three sides
## of what lies at its middle.
static func many_at(at: Array, i: int, apart: float, fold: float) -> Array:
	var off := apart * ceilf(i * 0.5)
	var side := 1.0 if i % 2 == 1 else -1.0
	var over := maxf(off - fold, 0.0) if fold > 0.0 else 0.0
	return [float(at[0]) + (off - over) * side, float(at[1]), float(at[2]) + over]


static func _many_keys(role: String, makes: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in makes:
		if PropMakes.role_of_key(String(k)) == role:
			out.append(String(k))
	out.sort_custom(func(a: String, b: String) -> bool:
		return (0 if a == role else int(a.substr(role.length() + 1))) < (0 if b == role else int(b.substr(role.length() + 1))))
	return out


## The set generator [param gen] stands from [param inputs] ([constant GENERATORS]; an unknown one is an error and stands
## nothing), told its `generated`: its things made rigs, anchored where it placed them; then the things [param spec] writes
## beside them (a tablet lying on a drawn desk), drawn with [param seed] and [param makes]; then every thing its place in [param
## places] moves, or its generator says a hand set down (`settle`), rested on the ground it hands (`ground`; none, the set's
## floor) and what stands there ([method Resting.rest_set]).
static func _generated(gen: String, spec: Dictionary, inputs: Dictionary, places: Dictionary, own_root := false, seed := 1,
		makes := {}) -> Dictionary:
	var row: Dictionary = GENERATORS.get(gen, {})
	var script: GDScript = load(String(row["script"])) as GDScript if row.has("script") else null
	if script == null or not script.has_method("generate"):
		push_error("SetPart: no set generator '%s'" % gen)
		var none := Node3D.new()
		none.name = "Set"
		return {"root": none, "rigs": {}, "anchors": {}, "roles": {}, "grounds": {}, "ground": [], "generated": {},
			"fixtures": {},
			"burning": []}
	var told: Dictionary = spec.get("generated", {}) if spec.get("generated") is Dictionary else {}
	var got: Dictionary = script.call("generate", inputs, told)
	var root: Node3D = got["root"]
	if not own_root:
		root.name = "Set"
	var rigs := {}
	var anchors := {}
	var roles := {}
	var rest: Array = []
	for th: Dictionary in got.get("things", []):
		var name := String(th["key"])
		var r: PropRig = th["rig"] if th.get("rig") is PropRig else PropRig.new(th["made"])
		rigs[name] = r
		roles[name] = String(th.get("role", name))
		anchors[name] = {"rig": r, "xf": r.node.transform, "foot": _foot_of(r)}
		rest.append({"node": r.node, "place": places.get(name, {}), "settle": bool(th.get("settle", false)), "as": name})
	var generated := got.duplicate()
	generated.erase("root")
	generated.erase("things")
	generated.erase("ground")
	generated.erase("floor")
	generated.erase("fixtures")
	var ground: Array = (got["ground"] as Array).duplicate() if got.get("ground") is Array else []
	ground.append(Resting.floor_at(float(got.get("floor", spec.get("floor", 0.0)))))
	var out := {"root": root, "rigs": rigs, "anchors": anchors, "roles": roles, "grounds": {}, "ground": ground,
		"generated": generated, "fixtures": got.get("fixtures", {})}
	_stand_things(spec, seed, makes, places, out, rest)
	Resting.rest_set(rest, root, ground)
	out["rest"] = rest
	out["burning"] = burning_of(out)
	return out


## Rig [param rig] put where [param th] says, by its own point brought to where it stands; [param anchors] what stood before it.
static func _place(rig: PropRig, th: Dictionary, anchors: Dictionary) -> void:
	if th.get("lies") is Array:
		var r: Array = th["lies"]
		var at: Vector3 = _vec3(r[0])
		var deg: Vector3 = _vec3(r[1])
		rig.node.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z))), at)
		return
	if th.has("turn"):
		rig.node.basis = Basis(Vector3.UP, deg_to_rad(float(th["turn"]))) * rig.node.basis
	if not th.has("at"):
		return
	var at := anchor(anchors, th["at"]) if th["at"] is Dictionary else _vec3(th["at"])
	if th.has("by"):
		var p: Variant = rig.point_in_thing(String(th["by"]))
		var by: Vector3 = p if p is Vector3 else _vec3(th.get("by_else", [0.0, 0.0, 0.0]))
		rig.node.position = at - rig.node.basis * by
	else:
		rig.node.position = at


## Anchor [param at] (`{of, point}`: a thing and its point) of what stood before, as its set stood it (before any note's place
## moved it): the thing's `foot`, or one of its own points (where its make has none, its place).
static func anchor(anchors: Dictionary, at: Dictionary) -> Vector3:
	var a: Dictionary = anchors.get(String(at.get("of", "")), {})
	if a.is_empty():
		return Vector3.ZERO
	var point := String(at.get("point", ""))
	if point == "foot":
		return a["foot"]
	var p: Variant = (a["rig"] as PropRig).point_in_thing(point)
	return (a["xf"] as Transform3D) * (p as Vector3) if p is Vector3 else (a["xf"] as Transform3D).origin


## Where [param rig] stands at its foot: its drawn lowest under where it stands (where it stands, for one with nothing drawn).
static func _foot_of(rig: PropRig) -> Vector3:
	var box := SetPlaces.box_of(rig.node)
	var pos := rig.node.position
	return Vector3(pos.x, box.position.y if box.size.length() > 0.0 else pos.y, pos.z)


## Every mesh under [param n] drawn on render layer [param layer] alone.
static func _layer(n: Node, layer: int) -> void:
	for mi in n.find_children("*", "VisualInstance3D", true, false):
		(mi as VisualInstance3D).layers = 1 << (layer - 1)


## The lights under [param n] shining past render layer [param layer], as a ring of lamps round a lens shines: none of it lit from
## inside, none of it shading the light.
static func _light_round(n: Node, layer: int) -> void:
	var own := 1 << (layer - 1)
	for l in n.find_children("*", "Light3D", true, false):
		(l as Light3D).light_cull_mask &= ~own
		(l as Light3D).shadow_caster_mask &= ~own


## A light of the set ([param l], above) under [param root].
static func _light(root: Node3D, l: Dictionary) -> void:
	if String(l.get("kind", "spot")) == "directional":
		var d := DirectionalLight3D.new()
		d.name = String(l.get("name", "Light"))
		d.light_energy = float(l.get("energy", 1.0))
		d.light_color = FormatPart.as_color(l.get("color", "#ffffff"))
		root.add_child(d)
		d.rotation_degrees = _vec3(l.get("rotation", [0.0, 0.0, 0.0]))
		return
	var s := SpotLight3D.new()
	s.name = String(l.get("name", "Light"))
	s.light_color = FormatPart.as_color(l.get("color", "#ffffff"))
	s.light_energy = float(l.get("energy", 1.0))
	s.spot_range = float(l.get("range", 4.0))
	s.spot_angle = float(l.get("angle", 38.0))
	s.spot_angle_attenuation = float(l.get("attenuation", 1.0))
	s.shadow_enabled = l.has("shadow_blur")
	if l.has("shadow_blur"):
		s.shadow_blur = ShadowFilter.blur(float(l["shadow_blur"]))
	root.add_child(s)
	var at := _vec3(l.get("at", [0.0, 0.0, 0.0]))
	s.transform = Transform3D(Basis.looking_at(_vec3(l.get("aim", [0.0, 0.0, -1.0])) - at, Vector3.UP), at)


static func _vec3(v: Variant) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2])) if v is Array and (v as Array).size() >= 3 else Vector3.ZERO


# --- format [param key]'s set, as its definition writes it (what its card and its agents read) ----------------------------------

## The roles format [param key]'s set stands, in its order (each once).
static func roles_of(key: String) -> Array:
	var out: Array = []
	for t: Variant in Format.part_settings(key, "set").get("things", []):
		var r := String((t as Dictionary).get("role", (t as Dictionary).get("key", "")))
		if not out.has(r):
			out.append(r)
	return out


## The things format [param key]'s set stands with [param makes] (`{key: choice}`), by key in its order: each role once, a role of
## many (`many`) once for each key [param makes] plays it under ([method PropMakes.role_of_key]: `dressing`, `dressing_2`).
static func keys_of(key: String, makes: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in Format.part_settings(key, "set").get("things", []):
		var r := String((t as Dictionary).get("role", (t as Dictionary).get("key", "")))
		for k: Variant in (_many_keys(r, makes) if bool((t as Dictionary).get("many", false)) else [r]):
			if not out.has(k):
				out.append(k)
	return out


## Whether role [param role] of format [param key]'s set stands any number of it, each under its own key (a thing's `many`).
static func many(key: String, role: String) -> bool:
	for t: Variant in Format.part_settings(key, "set").get("things", []):
		if String((t as Dictionary).get("role", (t as Dictionary).get("key", ""))) == role \
			and bool((t as Dictionary).get("many", false)):
			return true
	return false


## The key a new one of role [param role] is played under where [param makes] (`{key: choice}`) plays it already: the role's own
## while free, else the next number free (`dressing_2`) - a role of one, its own.
static func free_key(key: String, role: String, makes: Dictionary) -> String:
	if not many(key, role) or not makes.has(role):
		return role
	var n := 2
	while makes.has("%s_%d" % [role, n]):
		n += 1
	return "%s_%d" % [role, n]


## What an episode may bring onto format [param key]'s set ([method Format.answer] `adds_of`: what its producer is told, the
## plan's `adds`): each thing on it only once someone describes it, `{thing, label, blurb, many}` - [] where there is none.
static func adds_of(key: String) -> Array:
	var out: Array = []
	for th: Dictionary in Format.part_settings(key, "set").get("things", []):
		var r := String(th.get("role", th.get("key", "")))
		if bool(th.get("asked", false)) and PropMakes.ROLES.has(r) and not out.any(func(o: Dictionary) -> bool:
				return String(o["thing"]) == r):
			out.append({"thing": r, "label": String((PropMakes.ROLES[r] as Dictionary)["label"]),
				"blurb": String((PropMakes.ROLES[r] as Dictionary)["blurb"]), "many": bool(th.get("many", false)),
				"expected": bool(th.get("expected", false))})
	return out


## Whether role [param role] of format [param key]'s set is on it only once someone describes it (a thing's `asked`): Generate
## designs none for it, and it stands only once a make plays it.
static func asked(key: String, role: String) -> bool:
	for t: Variant in Format.part_settings(key, "set").get("things", []):
		if String((t as Dictionary).get("role", (t as Dictionary).get("key", ""))) == role \
			and bool((t as Dictionary).get("asked", false)):
			return true
	return false


## The number format [param key]'s set is always stood with: a make built with another comes out a hair otherwise.
static func seed_of(key: String) -> int:
	return int(Format.part_settings(key, "set").get("seed", 1))


## Format [param key]'s set stood off the tree with the makes [param makes] and places [param places] and measured by whichever of
## its parts measures it ([method Format.answer] `measure_of`), the ground it stands on among its measures: `{root, rigs, roles,
## geo}` - a generated set from [param inputs], what its format hands it ([method handed]). Touches no tree: a worker's.
static func build_of(key: String, makes := {}, places := {}, inputs := {}) -> Dictionary:
	var stood := stand(Format.part_settings(key, "set"), seed_of(key), makes, places, inputs)
	var geo: Variant = Format.answer(key, "measure_of", [stood["rigs"], places])
	stood["geo"] = geo if geo is Dictionary else {}
	(stood["geo"] as Dictionary)["ground"] = stood.get("ground", [])
	return stood


## How far each thing of stood set [param stood] was slid aside from where its place moved it ([Resting]), by the name it is
## placed by: `{name: Vector2}` in centimeters across and toward the viewer, those standing where they were moved left out.
static func slid_of(stood: Dictionary) -> Dictionary:
	var out := {}
	for e: Variant in stood.get("rest", []):
		var slid: Variant = (e as Dictionary).get("slid")
		if slid is Vector2:
			out[String((e as Dictionary).get("as", ""))] = (slid as Vector2) * 100.0
	return out


## How high format [param key]'s things that lie until used lie (m): the first such thing's height, zero where none lies.
static func shelf_of(key: String) -> float:
	for t: Variant in Format.part_settings(key, "set").get("things", []):
		if (t as Dictionary).get("lies") is Array:
			return _vec3((t as Dictionary)["lies"][0]).y
	return 0.0


## Where format [param key]'s set stands thing [param thing] (its `at`, a copy's own or its thing's), zero where it says nothing.
static func at_of(key: String, thing: String) -> Vector3:
	for t: Variant in SetPlaces.each_thing(Format.part_settings(key, "set").get("things", [])):
		if String((t as Dictionary).get("key", "")) == thing:
			return _vec3((t as Dictionary).get("at"))
	return Vector3.ZERO


## Each of format [param key]'s things that lies until used, by its name: `[place (m), degrees turned]`, as its set writes it.
static func lies_of(key: String) -> Dictionary:
	var out := {}
	for t: Variant in SetPlaces.each_thing(Format.part_settings(key, "set").get("things", [])):
		var l: Variant = (t as Dictionary).get("lies")
		if l is Array:
			out[String((t as Dictionary).get("key", ""))] = [_vec3(l[0]), _vec3(l[1])]
	return out
