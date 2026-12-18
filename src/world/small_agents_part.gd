extends FormatPart
class_name SmallAgentsPart

## SmallAgentsPart - the note's small agents flying over what stands now and then, as its Agents card lists them ([SmallAgent],
## the document's `agents` / `small`; none while it lists none): their flights a pure function of show time drawn from the
## episode's number and theirs ([Routines]), so a render, a scrub and the live show see the same. Each is one low-poly mesh its
## kind's maker built from its numbers and its kind's proportions ([constant SmallAgent.MAKERS], data/small_agents/), bent along
## its spine by its shader and rippling as its kind says: a frame sets a spine of [constant Routines.POINTS] points and a few
## numbers each, and builds nothing. They cast shadows on the city.
##
## Over the box what stands fills (`stood_box`, [DistributedPart]); before anything stands, over a city [constant
## Routines.WIDTH] wide at the middle. Under the band a cloud deck fills where a part answers `cloud_deck` with one (an AABB,
## empty for no clouds): there they play up in it. An appearance that would not be gone before the show ends is never flown.
##
## Test: tests/world/small_agent_unit.gd, tests/world/routines_unit.gd.

## How far ahead the schedule is drawn while the show's length is not known, or shorter (s).
const HORIZON := 900.0

var _root: Node3D = null
var _bodies: Array[MeshInstance3D] = []
var _stood := Callable()
var _sky := Callable()            # () -> Skyline: what stands, its tops smoothed (null before it stands)
var _deck := Callable()
var _seed := 0
var _read := false
## The agents that fly: each `[spec, values]`, in the card's order.
var _agents: Array = []
var _fliers: Array[Routines.Flier] = []
# each agent's ripple as its kind and values say (rate, height, waves, side) and the specs its plan is drawn from, made as the
# list changes: a frame reads these, never a row by its key
var _ripples := PackedVector4Array()
var _specs: Array = []
# each agent's aura ([Aura], null for none), its motes, how long it is head to tail in seconds of flight, and its number
var _auras: Array[Aura.Look] = []
var _motes: Array[MultiMeshInstance3D] = []
var _lags := PackedFloat32Array()
var _numbers := PackedInt32Array()
const AURA_SHADER := preload("res://shaders/aura.gdshader")
var _plan: Array[Routines.Appearance] = []
var _plan_of: Array = []


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var skies: Object = format.answerer("skyline")
	_sky = Callable(skies, "skyline") if skies != null else Callable()
	var clouds: Object = format.answerer("cloud_deck")
	_deck = Callable(clouds, "cloud_deck") if clouds != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := EpisodePlan.handed(doc, "table")
	if told.has("seed"):
		_seed = int(told["seed"])
	if changed.has(SmallAgent.BLOCK) or changed.has("distributions") or not _read:
		_read = true
		# how many of each: the Distributions card's
		var many := int(DataPath.at(doc, ["distributions", "agents", "many"], 1))
		var listed := SmallAgent.flock(SmallAgent.in_use(SmallAgent.list_of(doc)), many)
		var now: Array = []
		for spec: Dictionary in listed:
			now.append([spec, SmallAgent.values_of(spec)])
		if now != _agents:
			_agents = now
			_fliers.clear()
			_ripples.clear()
			_specs.clear()
			_auras.clear()
			_lags.clear()
			_numbers.clear()
			for a: Array in _agents:
				var values: Dictionary = a[1]
				var ripple: Dictionary = SmallAgent.kind_of(values)["ripple"]
				_fliers.append(SmallAgent.flier(values))
				_ripples.append(Vector4(float(ripple["rate"]), float(ripple["height"]) * float(values["wave"]),
					float(ripple["waves"]), float(ripple["side"])))
				_specs.append(a[0])
				_auras.append(Aura.of(String(values.get("aura", Aura.NONE))))
				var flier: Routines.Flier = _fliers.back()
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
		var values: Dictionary = _agents[k][1]
		var kind := SmallAgent.kind_of(values)
		var script := load(String(Registry.field(SmallAgent.MAKERS, String(kind["maker"]), "script", ""))) as GDScript
		if script == null:
			push_error("SmallAgentsPart: \"%s\" is no maker" % String(kind["maker"]))
			continue
		var body := MeshInstance3D.new()
		body.name = String((_agents[k][0] as Dictionary).get("name", "Agent %d" % (k + 1)))
		body.mesh = script.call(&"mesh", values, kind["proportions"])
		body.material_override = script.call(&"material", values, kind["proportions"])
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		body.visible = false
		body.set_meta(&"agent", k)
		_root.add_child(body)
		_bodies.append(body)
	_plan_of = []


func after_advance(_delta: float) -> void:
	# a show stopped lets go of what it drew ([method release]) and the format lives on to play again: drawn again here
	if _root == null:
		if format.stage == null:
			return
		mount(format.stage)
	if _root.get_parent() == null and format.world_root != null:
		format.world_root.add_child(_root)
	if _bodies.is_empty():
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var deck: AABB = _deck.call() if _deck.is_valid() else AABB()
	var length := format.feed.show_length() if format.feed != null else 0.0
	var until := maxf(length, HORIZON)
	var of := [box, deck, _seed, _agents, until]
	if of != _plan_of:
		_plan_of = of
		_plan = Routines.plan(SmallAgent.plan_seed(_seed, _specs), _fliers, box, until, deck)
		Routines.kept_clear(_plan, _fliers, _sky.call() as Skyline if _sky.is_valid() else null)
	var t := format.now()
	for body in _bodies:
		var k := int(body.get_meta(&"agent"))
		var f := Routines.flying(_plan, k, t, length)
		var motes: MultiMeshInstance3D = _motes[k] if k < _motes.size() else null
		if f == null:
			body.visible = false
			if motes != null:
				motes.visible = false
			continue
		if motes != null:
			_shed(motes, _auras[k], f, t, k)
		var ripple := _ripples[k]
		var size := _fliers[k].length
		var spine := Routines.spine(f, t, size)
		var mat := body.material_override as ShaderMaterial
		mat.set_shader_parameter("spine", spine)
		mat.set_shader_parameter("size", size)
		mat.set_shader_parameter("wave", Vector4(t * ripple.x + float(k) * 2.1, size * ripple.y, ripple.z, ripple.w))
		mat.set_shader_parameter("clock", t)
		body.custom_aabb = Routines.bounds(spine, size)
		body.visible = true


## Aura [param l]'s motes off agent [param k] flying [param f] at show time [param t] ([method Aura.mote]), into [param motes].
func _shed(motes: MultiMeshInstance3D, l: Aura.Look, f: Routines.Flight, t: float, k: int) -> void:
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
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_bodies.clear()
	_motes.clear()
	_plan.clear()
	_plan_of = []
