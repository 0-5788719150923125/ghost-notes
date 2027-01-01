extends FormatPart
class_name SmallAgentsPart

## SmallAgentsPart - the note's small agents flying over what stands now and then, as its Agents card lists them ([SmallAgent],
## the document's `agents` / `small`; none while it lists none): their flights a pure function of show time drawn from the
## episode's number and theirs ([Flights]), so a render, a scrub and the live show see the same. Each is one low-poly mesh its
## kind's maker built from its numbers and its kind's proportions ([constant SmallAgent.MAKERS], data/small_agents/), bent along
## its spine by its shader and rippling as its kind says: a frame sets a spine of [constant Flights.POINTS] points and a few
## numbers each, and builds nothing. They cast shadows on the city.
##
## Beside the note's own it flies the creatures the open episode keeps ([Creatures], its folder's `creatures.json`, watched): each
## a prop of the episode's that follows its spine ([PropBody]), built again as the set's makes change.
##
## Those that live on the ground ([method SmallAgent.flies]) are put about the ground what stands is on ([GroundLife], none where
## a part answers `what_stands` with nothing): told the clock each frame, and no part of any flight's plan.
##
## Over the box what stands fills (`stood_box`, [DistributedPart]); before anything stands, over a city [constant Flights.WIDTH]
## wide at the middle. Under the band a cloud deck fills where a part answers `cloud_deck` with one (an AABB, empty for no
## clouds): there they play up in it. Where the show's shots are known ahead (`shown_shots`), now and then one crosses the frame
## itself ([method Flights.before_eye]), every one listed at least once. An appearance that would not be gone before the show ends
## is never flown.
##
## Test: tests/world/small_agent_unit.gd, tests/world/flights_unit.gd, tests/world/small_life_check.gd (drawn).

## Who holds the show's clock while the ground's creatures are walked ([method ShowFeed.wait_for]): none comes in late.
const WAIT_FOR := "the ground's creatures"
## How far ahead the schedule is drawn while the show's length is not known, or shorter (s).
const HORIZON := 900.0


## A kind of creature of the ground as it is put about: its maker, its values with its number, its proportions.
class Grounded:
	var name := ""
	var body: GDScript = null
	var values := {}
	var proportions := {}

	func _init(spec: Dictionary, with: Dictionary) -> void:
		name = String(spec.get("name", "Creatures"))
		body = SmallAgent.maker_of(with)
		values = with.merged({"seed": int(spec.get("seed", 0))})
		proportions = SmallAgent.kind_of(with)["proportions"]


var _root: Node3D = null
var _bodies: Array[MeshInstance3D] = []
## What is drawn over each of them, in the order of [member _bodies] (none: a body is all of it).
var _coats: Array[Array] = []
var _stood := Callable()
var _sky := Callable()            # () -> Skyline: what stands, its tops smoothed (null before it stands)
var _deck := Callable()
var _water := Callable()          # the water they are in ([Ebb]), none for air
var _shots := Callable()
var _seed := 0
var _read := false
var _listed: Array = []        # the agents in use, and the scale their world is drawn at (0: it names none)
var _scale := 0.0
var _of_episode := 0           # the episode its agents were read for
var _dir := ""                 # its folder, and the agents of the note and the creatures it keeps ([Creatures])
var _noted: Array = []
var _creatures: Array = []
var _makes := {}               # the set's makes a creature's body is built from
var _follows: Array[Node3D] = []   # what follows each body's spine ([PropBody]), null where its maker draws it all
## The agents that fly: each `[spec, values]`, in the card's order.
var _agents: Array = []
var _fliers: Array[Flights.Flier] = []
# each agent's ripple as its kind and values say (rate, height, waves, side) and the specs its plan is drawn from, made as the
# list changes: a frame reads these, never a row by its key
var _ripples := PackedVector4Array()
var _specs: Array = []
var _stiff := PackedFloat32Array()    # how little each one's body bends (its kind's `stiff`)
# each agent's aura ([Aura], null for none), its motes, how long it is head to tail in seconds of flight, and its number
var _auras: Array[Aura.Look] = []
var _motes: Array[MultiMeshInstance3D] = []
var _lags := PackedFloat32Array()
var _numbers := PackedInt32Array()
const AURA_SHADER := preload("res://shaders/aura.gdshader")
# those that live on the ground, what is drawn of them, and the ground and the stood world they were put about
var _grounded_of: Array = []
var _grounded: Array[Grounded] = []
var _put: Array[MultiMeshInstance3D] = []
var _ground: GroundLife.Ground = null
var _ground_on := NOTHING
# ...the shots their ways were walked for, the walks being made, a worker to each kind, and what they are made into: [creatures,
# ways] each
var _ground_for := []
var _walking: Array[int] = []
var _walked: Array = []
## The last ways walked and what they were walked over (`[stands, shots, length, rows]`): a show stopped and played again over
## the same place puts them back at once, never walks them again.
var _kept: Array = []
var _stands := Callable()
var _moved := Callable()          # how what stands moves over the show ([WorldMoves]): its agents move with it
const NOTHING := {}
var _plan: Array[Flights.Appearance] = []
var _plan_of: Array = []
var _task := -1                 # the plan being made on a worker, and what it is made into
var _planning: Array[Flights.Appearance] = []


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var skies: Object = format.answerer("skyline")
	_sky = Callable(skies, "skyline") if skies != null else Callable()
	var wet: Object = format.answerer("stood_ebb")
	_water = Callable(wet, "stood_ebb") if wet != null else Callable()
	var clouds: Object = format.answerer("cloud_deck")
	_deck = Callable(clouds, "cloud_deck") if clouds != null else Callable()
	var shots: Object = format.answerer("shown_shots")
	_shots = Callable(shots, "shown_shots") if shots != null else Callable()
	var stands: Object = format.answerer("what_stands")
	_stands = Callable(stands, "what_stands") if stands != null else Callable()
	var moves: Object = format.answerer("world_moved")
	_moved = Callable(moves, "world_moved") if moves != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := DataPath.record(doc.get("table"))
	if told.has("seed"):
		_seed = int(told["seed"])
	if told.has("seed") and int(told["seed"]) != _of_episode:
		_of_episode = int(told["seed"])
		_read = false
	var dir := String(told.get("dir", _dir)) if told.has("dir") else _dir
	if dir != _dir:
		FileWatch.unwatch("", self)
		_dir = dir
		_creatures = Creatures.of(dir)
		if not dir.is_empty():
			FileWatch.watch(dir.path_join(Creatures.FILE), self, func(_path: String) -> void:
				var now := Creatures.of(_dir)
				# (one that stands is the place's to draw: one moved walks nothing here again)
				var walks := func(list: Array) -> Array: return list.filter(func(a: Variant) -> bool:
					return not (a is Dictionary and StandingBody.stands(a)))
				var same: bool = walks.call(now) == walks.call(_creatures)
				_creatures = now
				if not same:
					_list())
		_read = false
	var set_part := format.part_by("set") if format != null else null
	var makes: Variant = set_part.setting("makes") if set_part != null else {}
	if makes is Dictionary and makes != _makes:
		_makes = (makes as Dictionary).duplicate(true)
		# (a creature's body is the make playing it: built again as it changes)
		if _agents.any(func(a: Array) -> bool: return SmallAgent.kind_key(a[1]) == Creatures.KIND):
			_agents = []
			_read = false
	if changed.has(SmallAgent.BLOCK) or changed.has("distributions") or not _read:
		_read = true
		# how many of each: the Distributions card's
		var many := int(DataPath.at(doc, ["distributions", "agents", "many"], 1))
		_noted = SmallAgent.flock(SmallAgent.in_use(SmallAgent.list_of(doc), _seed), many)
		_list()


# The note's agents and the episode's creatures, flown.
func _list() -> void:
	_listed = _noted + SmallAgent.in_use(_creatures)
	_say()


## The scale the episode standing is drawn at, taken as the world is dressed: every agent as large as it is there.
func dressed(_rig: EnvironmentRig) -> void:
	var stands: Dictionary = _stands.call() if _stands.is_valid() else NOTHING
	var scale := float(stands.get("scale", 0.0))
	if scale != _scale:
		_scale = scale
		_say()


func _say() -> void:
	var now: Array = []
	var grounded: Array = []
	for spec: Dictionary in _listed:
		# (one that stands in one spot is the place's to draw: [StandingBody])
		if StandingBody.stands(spec):
			continue
		(now if SmallAgent.flies(spec) else grounded).append([spec, SmallAgent.staged(SmallAgent.values_of(spec), _scale)])
	if grounded != _grounded_of:
		_grounded_of = grounded
		_grounded.clear()
		for a: Array in grounded:
			_grounded.append(Grounded.new(a[0], a[1]))
		_kept = []
		_unground()
	if now != _agents:
		_agents = now
		_fliers.clear()
		_ripples.clear()
		_specs.clear()
		_stiff.clear()
		_auras.clear()
		_lags.clear()
		_numbers.clear()
		for a: Array in _agents:
			var values: Dictionary = a[1]
			var ripple: Dictionary = SmallAgent.kind_of(values)["ripple"]
			_fliers.append(SmallAgent.flier(values))
			(_fliers.back() as Flights.Flier).names = PackedStringArray([String((a[0] as Dictionary).get("name", "")),
				String((a[0] as Dictionary).get("thing", ""))])
			_ripples.append(Vector4(float(ripple["rate"]), float(ripple["height"]) * float(values["wave"]),
				float(ripple["waves"]), float(ripple["side"])))
			_specs.append(a[0])
			_stiff.append(float(SmallAgent.kind_of(values).get("stiff", 0.0)))
			_auras.append(Aura.of(String(values.get("aura", Aura.NONE))))
			var flier: Flights.Flier = _fliers.back()
			_lags.append(flier.length / maxf(flier.speed, 0.01))
			_numbers.append(int((a[0] as Dictionary).get("seed", 0)))
		_build()


func mount(_st: SubViewport) -> void:
	_root = Node3D.new()
	_root.name = "Small agents"
	if format.world_root != null:
		format.world_root.add_child(_root)
	_build()


## A body for each agent that flies, its maker's mesh and material, hidden until it is up.
func _build() -> void:
	if _root == null:
		return
	for body in _bodies:
		body.queue_free()
	_bodies.clear()
	_coats.clear()
	_follows.clear()
	for m in _motes:
		if m != null:
			m.queue_free()
	_motes.clear()
	var quad := QuadMesh.new()
	var glow := ShaderMaterial.new()
	glow.shader = AURA_SHADER
	for k in _auras.size():
		var l := _auras[k]
		if l == null:
			_motes.append(null)
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = l.count
		var shown := MultiMeshInstance3D.new()
		shown.name = "Aura %d" % (k + 1)
		shown.multimesh = mm
		shown.material_override = glow
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visible = false
		_root.add_child(shown)
		_motes.append(shown)
	for k in _agents.size():
		_embody(k)
	_plan_of = []


# A body for agent `k`, hidden until it is up; `away`, the one it has in the shot a dissolve fades away, seen there alone.
func _embody(k: int, away := false) -> void:
	var values: Dictionary = _agents[k][1]
	var kind := SmallAgent.kind_of(values)
	var script := load(String(Registry.field(SmallAgent.MAKERS, String(kind["maker"]), "script", ""))) as GDScript
	if script == null:
		push_error("SmallAgentsPart: \"%s\" is no maker" % String(kind["maker"]))
		return
	var body := MeshInstance3D.new()
	body.name = String((_agents[k][0] as Dictionary).get("name", "Agent %d" % (k + 1)))
	body.mesh = script.call(&"mesh", values, kind["proportions"])
	body.material_override = script.call(&"material", values, kind["proportions"])
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.visible = false
	body.set_meta(&"agent", k)
	body.set_meta(&"away", away)
	if away:
		body.layers = CirclingPart.AWAY_LAYER
	_root.add_child(body)
	_bodies.append(body)
	# what follows its spine, where its maker draws it so ([PropBody])
	var follows: Node3D = null
	if script.has_method(&"follows"):
		follows = script.call(&"follows", values.merged({"seed": _numbers[k]}), kind["proportions"], _fliers[k].length,
			{"dir": _dir, "makes": _makes, "seed": _seed})
		if away and follows is PropBody.Follower:
			(follows as PropBody.Follower).only_on(CirclingPart.AWAY_LAYER)
		body.add_child(follows)
	_follows.append(follows)
	# what its maker draws over it (a bird's feathers), told each frame what the body is
	var over: Array[GeometryInstance3D] = []
	if script.has_method(&"coat"):
		over = script.call(&"coat", values.merged({"seed": _numbers[k]}), kind["proportions"], _fliers[k].length)
	for g in over:
		if away:
			g.layers = CirclingPart.AWAY_LAYER
		body.add_child(g)
	_coats.append(over)


# The agents that lead a shot into a dissolve given their body in it, once the shots are known: an agent is in two places then.
func _embody_away(shots: ShownShots) -> void:
	for lead in shots.led if shots != null else ([] as Array[ShownShots.Lead]):
		for k in _agents.size():
			if _fliers[k].names.has(lead.by) and shots.led_away(_fliers[k].names, lead.span.y + 0.001) != null \
					and not _bodies.any(func(b: MeshInstance3D) -> bool:
						return int(b.get_meta(&"agent")) == k and bool(b.get_meta(&"away"))):
				_embody(k, true)


## When each comes and goes as planned now: `[routine, from, to]` (s).
func comings() -> Array:
	return _plan.map(func(a: Flights.Appearance) -> Array: return [a.routine, snappedf(a.start, 0.1), snappedf(a.end, 0.1)])


func after_advance(_delta: float) -> void:
	# a show stopped lets go of what it drew ([method release]) and the format lives on to play again: drawn again here
	if _root == null:
		if format.stage == null:
			return
		mount(format.stage)
	if _root.get_parent() == null and format.world_root != null:
		format.world_root.add_child(_root)
	var moved := _moved.call() as WorldMoves.Moved if _moved.is_valid() else null
	_root.transform = moved.at(format.whole_now(), format.feed.whole_length() if format.feed != null else 0.0) \
		if moved != null else Transform3D.IDENTITY
	_on_ground()
	if _bodies.is_empty():
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var deck: AABB = _deck.call() if _deck.is_valid() else AABB()
	var length := format.feed.whole_length() if format.feed != null else 0.0
	var until := maxf(length, HORIZON)
	var shots := _shots.call() as ShownShots if _shots.is_valid() else null
	var of := [box, deck, _seed, _agents, until, shots]
	# (one plan made at a time: what moves meanwhile is planned for once it is in)
	if _task < 0 and of != _plan_of:
		_plan_of = of
		_embody_away(shots)
		var sky := _sky.call() as Skyline if _sky.is_valid() else null
		var drawn := SmallAgent.plan_seed(_seed, _specs)
		var fliers := _fliers.duplicate()
		if ShowFeed.render_waits() or not format.is_inside_tree():
			_plan = flights_of(drawn, fliers, box, until, deck, sky, shots, length)
		else:
			var left := _planning
			_task = WorkerThreadPool.add_task(func() -> void:
				left.append_array(flights_of(drawn, fliers, box, until, deck, sky, shots,
					length)), true, "the small agents' flights")
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_plan = _planning
		_planning = []
	var t := format.whole_now()
	var water := _water.call() as Ebb if _water.is_valid() else null
	for at in _bodies.size():
		var body := _bodies[at]
		var k := int(body.get_meta(&"agent"))
		var away := bool(body.get_meta(&"away"))
		var lead: ShownShots.Lead = null
		if shots != null:
			lead = shots.led_away(_fliers[k].names, t) if away else shots.led_by(_fliers[k].names, t)
		var f := Flights.flying(_plan, k, t, length) if not away else \
			Flights.left(_plan, k, lead.span.y) if lead != null else null
		var motes: MultiMeshInstance3D = _motes[k] if k < _motes.size() and not away else null
		if f == null:
			body.visible = false
			if motes != null:
				motes.visible = false
			continue
		if motes != null:
			_shed(motes, _auras[k], f, t, k)
		var ripple := _ripples[k]
		var size := _fliers[k].length
		var spine := Flights.spine(f, t, size, _stiff[k])
		var wave := Vector4(t * ripple.x + float(k) * 2.1, size * ripple.y, ripple.z, ripple.w)
		var effort := Flights.effort(f, t, size, float(_numbers[k] % 97))
		var bounds := Flights.bounds(spine, size)
		_told(body.material_override as ShaderMaterial, spine, size, wave, t, effort)
		if _follows[at] != null:
			if _follows[at].has_method(&"led"):
				_follows[at].call(&"led", lead.track if lead != null else null, t - lead.span.x if lead != null else 0.0)
			if _follows[at] is PropBody.Follower:
				(_follows[at] as PropBody.Follower).water = water
			_follows[at].call(&"follow", spine, size, t)
		body.custom_aabb = bounds
		var over: Array[GeometryInstance3D] = _coats[at]
		for g in over:
			g.custom_aabb = bounds
		if not over.is_empty():
			_told(over[0].material_override as ShaderMaterial, spine, size, wave, t, effort)
		body.visible = true


## The flights of [param fliers] over a whole show of [param length] seconds ([Flights]), drawn by [param seed]: clear of what
## stands ([param sky]), some of them before the eye ([param shots], null for a show whose shots are not known). Pure: a worker's
## while a show plays, seconds of a wide world's being too long for a frame.
static func flights_of(seed: int, fliers: Array[Flights.Flier], box: AABB, until: float, deck: AABB, sky: Skyline,
		shots: ShownShots, length: float) -> Array[Flights.Appearance]:
	# (one that comes once is planned apart, as the show's length is known, and one the camera goes with is seen there alone: the
	# rest by their routines)
	var leads := {}
	for k in fliers.size():
		var ways := Flights.led(shots, fliers[k], k, length)
		if not ways.is_empty():
			leads[k] = ways
	var rest: Array[Flights.Flier] = []
	var index: Array[int] = []
	for k in fliers.size():
		if fliers[k].once <= 0.0 and not leads.has(k):
			rest.append(fliers[k])
			index.append(k)
	var out := Flights.plan(seed, rest, box, until, deck)
	Flights.kept_clear(out, rest, sky)
	if shots != null:
		out = Flights.before_eye(out, rest, shots, seed, length, sky)
	if index.size() == fliers.size():
		return out
	for a in out:
		var by := {}
		for k: int in a.flights:
			by[index[k]] = a.flights[k]
		a.flights = by
	for k in fliers.size():
		if leads.has(k):
			out.append_array(leads[k])
		elif fliers[k].once > 0.0 and length > 0.0:
			out.append(Flights.once(fliers[k], k, box, length, seed))
	out.sort_custom(func(a: Flights.Appearance, b: Flights.Appearance) -> bool: return a.start < b.start)
	return out


## Flights still being planned let go, never waited for.
func _let_go() -> void:
	Workers.release(_task)
	_task = -1
	_planning = []


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_task)
		_let_walk()


## Those that live on the ground, put about what stands as a world comes to stand and its shots are known - their ways walked
## first on a worker, where they are few enough ([method GroundLife.trip]) - and told the clock.
func _on_ground() -> void:
	if _grounded.is_empty():
		return
	var stands: Dictionary = _stands.call() if _stands.is_valid() else NOTHING
	if not is_same(stands, _ground_on):
		_unground()
		_ground_on = stands
		_ground = GroundLife.ground_of(stands) if not stands.is_empty() else null
		if _ground != null:
			_root.add_child(_ground.holds)
	if _ground != null and _walking.is_empty():
		var shots := _shots.call() as ShownShots if _shots.is_valid() else null
		var length := format.feed.whole_length() if format.feed != null else 0.0
		if _ground_for.is_empty() or not is_same(_ground_for[0], shots) or _ground_for[1] != length:
			_ground_for = [shots, length]
			_walk(stands, shots, length)
	if not _walking.is_empty() and _walking.all(WorkerThreadPool.is_task_completed):
		for task in _walking:
			WorkerThreadPool.wait_for_task_completion(task)
		_walking.clear()
		_put_walked()
	_hold(not _walking.is_empty())
	var t := format.whole_now()
	for node in _put:
		(node.material_override as ShaderMaterial).set_shader_parameter(&"clock", t)


# Everyone of the ground on their way: those walked ahead on a worker, in place once it is done.
func _walk(stands: Dictionary, shots: ShownShots, length: float) -> void:
	if not _kept.is_empty() and is_same(_kept[0], stands) and is_same(_kept[1], shots) and _kept[2] == length:
		_walked = _kept[3]
		_put_walked()
		return
	var trips: Array = []
	for a in _grounded:
		var trip := GroundLife.trip(stands, a.body, a.values, shots, length)
		if trip != null:
			trip.ask.stride = float(a.proportions.get("stride", 1.0))
		trips.append([a, trip, null])
	_walked = trips
	var keeps := KeptStages.writable()
	# (each kind by itself, side by side)
	for row: Array in trips:
		if row[1] == null:
			continue
		var trip := row[1] as GroundLife.Trip
		var who := (row[0] as Grounded).name
		_walking.append(WorkerThreadPool.add_task(func() -> void:
			var began := Time.get_ticks_msec()
			if trip.crowded:
				row[2] = trip.room()
				print("ghost: room on the ground pictured: %s, in %.1f s" % [who, (Time.get_ticks_msec() - began) * 0.001])
				return
			row[2] = trip.walked(keeps)
			if row[2] != null:
				var ways := row[2] as Foraging.Ways
				print("ghost: %s over the ground: %s, %d for %.0f s, in %.1f s%s"
					% ["opened, as walked" if trip.opened else "walked", who, ways.many, trip.ask.to - trip.ask.from,
						(Time.get_ticks_msec() - began) * 0.001,
					"" if ways.came.is_empty() else ", close by the camera at %s"
						% ways.came]), false, "the ground's creatures walked"))
	if ShowFeed.render_waits() or not format.is_inside_tree() or _walking.is_empty():
		for task in _walking:
			Workers.wait(task)
		_walking.clear()
		_put_walked()


func _let_walk() -> void:
	for task in _walking:
		Workers.release(task)
	_walking.clear()
	_hold(false)


# The show's clock held, or let go, for the walks under way.
func _hold(on: bool) -> void:
	if format != null and format.feed != null:
		format.feed.wait_for(WAIT_FOR, on)


func _put_walked() -> void:
	for node in _put:
		node.queue_free()
	_put.clear()
	for row: Array in _walked:
		var a := row[0] as Grounded
		# (one nobody ever sees is not there)
		if row[1] != null and not (row[1] as GroundLife.Trip).crowded and row[2] == null:
			continue
		for node in GroundLife.put(_ground, a.body, a.values, a.proportions, row[2] as Foraging.Ways,
				row[2] as GroundLife.Room):
			node.name = a.name
			_put.append(node)
	if not _ground_for.is_empty():
		_kept = [_ground_on, _ground_for[0], _ground_for[1], _walked]
	_walked = []


## What is drawn of them let go, to be put about again.
func _unground() -> void:
	if _ground != null and is_instance_valid(_ground.holds):
		_ground.holds.queue_free()
	_put.clear()
	_ground = null
	_ground_on = NOTHING
	_ground_for = []
	_let_walk()
	_walked = []


## An agent's material [param mat] told where it is and how it goes this frame.
static func _told(mat: ShaderMaterial, spine: PackedVector4Array, size: float, wave: Vector4, t: float, effort: float) -> void:
	mat.set_shader_parameter("spine", spine)
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("wave", wave)
	mat.set_shader_parameter("clock", t)
	mat.set_shader_parameter("effort", effort)


## Aura [param l]'s motes off agent [param k] flying [param f] at show time [param t] ([method Aura.mote]), into [param motes].
func _shed(motes: MultiMeshInstance3D, l: Aura.Look, f: Flights.Flight, t: float, k: int) -> void:
	var mm := motes.multimesh
	var any := false
	for i in l.count:
		var m := Aura.mote(l, f, t, _lags[k], _numbers[k], i)
		var w := Aura.width(l, t, _numbers[k], i) if m.w > 0.0 else 0.0
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(w, 0.00001)), Vector3(m.x, m.y, m.z)))
		mm.set_instance_color(i, Color(l.color.r, l.color.g, l.color.b, m.w))
		any = any or m.w > 0.0
	motes.visible = any


func release() -> void:
	_unground()
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_bodies.clear()
	_follows.clear()
	_motes.clear()
	_let_go()
	_plan = []
	_plan_of = []
