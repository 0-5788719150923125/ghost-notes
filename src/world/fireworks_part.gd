extends FormatPart
class_name FireworksPart

## FireworksPart - fireworks sent up over what stands now and then, as the Environment card's Fireworks say ([constant
## Surroundings.FIREWORK_FIELDS]; none while it has none): a shell or two every so often and now and then a volley of many, each
## sent up from a street in the middle of the city and burst above it, all of it a pure function of show time drawn from the
## episode's number and the element's ([Fireworks]), so a render, a scrub and the live show see the same sky.
##
## Every sprite is one MultiMesh of quads built once and posed by its shader (shaders/fireworks.gdshader): its show's kinds of
## shell are told it as the element is read ([method told]), and a frame hands it the shells live now, a few numbers each, and
## draws only their slots. Where the element says so, the brightest few bursts each light what stands beneath them for a moment
## ([constant LIGHTS] lights at most, reaching the ground), as its show's `light` says.
##
## Over the box what stands fills (`stood_box`, [DistributedPart]), sent up from its `streets`; before anything stands, over a
## city [constant Fireworks.WIDTH] wide at the middle. Under a cloud deck where a part answers `cloud_deck` with one. A shell
## that would not be gone before the show ends is never sent up.
##
## Test: tests/world/fireworks_unit.gd.

## The Environment card's kind of element it shows ([method Surroundings.hosted]).
const KIND := "fireworks"
const SHADER := preload("res://shaders/fireworks.gdshader")
## The most bursts lighting what stands at once, and the least a light reaches (m): a small light is dropped by the renderer's
## clusters.
const LIGHTS := 3
const LIGHT_LEAST := 0.8
## The Brightness a light's energy is set for.
const GLOW := 1.8
## Drawn after a miniature's sheet ([MiniatureSheet]: the picture it redraws is the one taken before anything transparent) and the
## fog lying in layers ([constant FogLayers.PRIORITY]), under the clouds over them ([CumulusPart]).
const PRIORITY := 61

var _root: Node3D = null
var _sprites: MultiMeshInstance3D = null
var _mat: ShaderMaterial = null
var _lights: Array[OmniLight3D] = []
var _stood := Callable()
var _deck := Callable()
var _streets := Callable()
var _seed := 0
var _read := false
var _block := {}
var _stands := Callable()
var _said := {}                 # what the episode standing says of them, and its place's scale
var _scale := 0.0
## The element's values with its number (`seed`), {} while the Environment has none; the show they name.
var _values := {}
var _show := {}
# what the element and its show say, read as the document comes: a frame reads these, never a row by its key
var _own_seed := 0
var _lights_city := true
var _glow_scale := 1.0
var _white := 0.0
var _energy := 0.0
var _reach := 0.0
var _plan: Array[Fireworks.Rocket] = []
var _plan_of: Array = []
var _span := Fireworks.MAX_SPAN


## The sprites of every slot: one MultiMesh of quads, each placed by the shader from its INSTANCE_ID. Built once; none drawn
## until its material is [method told] a show and [method set_sprites] its shells.
static func sprites() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = Fireworks.SLOTS * Fireworks.PER
	# (every sprite's transform is the same, its node's)
	var buf := PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0])
	while buf.size() < mm.instance_count * 12:
		buf.append_array(buf)
	buf.resize(mm.instance_count * 12)
	mm.buffer = buf
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = "Sprites"
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = PRIORITY
	node.material_override = mat
	node.visible = false
	return node


## [param mat] (the sprites', [method sprites]) told [param show]'s kinds of shell ([method Fireworks.shell_rows]) and how much
## its stars' lives vary.
static func told(mat: ShaderMaterial, show: Dictionary) -> void:
	var rows := Fireworks.shell_rows(show)
	mat.set_shader_parameter("shape_flight", rows[0])
	mat.set_shader_parameter("shape_stars", rows[1])
	mat.set_shader_parameter("shape_look", rows[2])
	mat.set_shader_parameter("life_spread", float(show["bursts"]["spread"]))


## [param node]'s sprites ([method sprites]) as the shells [param live] are at show time [param t]: each a slot, only theirs
## drawn.
static func set_sprites(node: MultiMeshInstance3D, live: Array[Fireworks.Rocket], t: float) -> void:
	node.visible = not live.is_empty()
	node.multimesh.visible_instance_count = live.size() * Fireworks.PER
	if live.is_empty():
		return
	var site := PackedVector4Array()
	var at := PackedVector4Array()
	var form := PackedVector4Array()
	var color := PackedVector4Array()
	var color_2 := PackedVector4Array()
	site.resize(Fireworks.SLOTS)
	at.resize(Fireworks.SLOTS)
	form.resize(Fireworks.SLOTS)
	color.resize(Fireworks.SLOTS)
	color_2.resize(Fireworks.SLOTS)
	for k in live.size():
		var s := live[k]
		var c1 := s.color.srgb_to_linear()
		var c2 := s.color_2.srgb_to_linear()
		site[k] = Vector4(s.site.x, s.site.y, s.site.z, s.launch)
		at[k] = Vector4(s.at.x, s.at.y, s.at.z, s.burst)
		form[k] = Vector4(float(s.form), s.number, s.radius, s.life)
		color[k] = Vector4(c1.r, c1.g, c1.b, 1.0)
		color_2[k] = Vector4(c2.r, c2.g, c2.b, 1.0)
	var mat := node.material_override as ShaderMaterial
	mat.set_shader_parameter("show_time", t)
	mat.set_shader_parameter("shell_site", site)
	mat.set_shader_parameter("shell_at", at)
	mat.set_shader_parameter("shell_form", form)
	mat.set_shader_parameter("shell_color", color)
	mat.set_shader_parameter("shell_color_2", color_2)


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var ways: Object = format.answerer("streets")
	_streets = Callable(ways, "streets") if ways != null else Callable()
	var stands: Object = format.answerer("what_stands")
	_stands = Callable(stands, "what_stands") if stands != null else Callable()
	# (asked once the format has the question: a format with no cloud deck has no row for it)
	var clouds: Object = format.answerer("cloud_deck") if Format.QUESTIONS.has("cloud_deck") else null
	_deck = Callable(clouds, "cloud_deck") if clouds != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := DataPath.record(doc.get("table"))
	if told.has("seed"):
		_seed = int(told["seed"])
	if changed.has("environment") or not _read:
		_read = true
		_block = Surroundings.sanitize(doc.get("environment", {}))
		_say()


## What the episode standing says of its fireworks, and the scale it is drawn at, taken as the world is dressed.
func dressed(_rig: EnvironmentRig) -> void:
	var stood: Dictionary = _stands.call() if _stands.is_valid() else {}
	var said: Dictionary = stood.get("fireworks", {})
	var scale := float(stood.get("scale", 0.0))
	if said != _said or scale != _scale:
		_said = said
		_scale = scale
		_say()


func _say() -> void:
	_values = Fireworks.fireworks_of(_block, _said, _scale)
	_show = Fireworks.show_of(_values) if not _values.is_empty() else {}
	_own_seed = int(_values.get("seed", 0))
	_lights_city = bool(_values.get("lights_city", true))
	_glow_scale = float(_values.get("glow", GLOW)) / GLOW
	var light: Dictionary = _show.get("light", {})
	_white = float(light.get("white", 0.0))
	_energy = float(light.get("energy", 0.0))
	_reach = float(light.get("reach", 0.0))
	_paint()


func mount(_st: SubViewport) -> void:
	_root = Node3D.new()
	_root.name = "Fireworks"
	_sprites = sprites()
	_mat = _sprites.material_override as ShaderMaterial
	_root.add_child(_sprites)
	for k in LIGHTS:
		var light := OmniLight3D.new()
		light.name = "Burst light %d" % (k + 1)
		light.shadow_enabled = false
		light.visible = false
		_root.add_child(light)
		_lights.append(light)
	if format.world_root != null:
		format.world_root.add_child(_root)
	_paint()


## How bright they are as the element says, their kinds of shell and their lights as its show says.
func _paint() -> void:
	if _mat == null or _values.is_empty():
		return
	_mat.set_shader_parameter("glow", float(_values.get("glow", GLOW)))
	told(_mat, _show)
	var light: Dictionary = _show["light"]
	for l in _lights:
		l.light_volumetric_fog_energy = float(light["fog"])
		l.light_specular = float(light["specular"])


func after_advance(_delta: float) -> void:
	# a show stopped lets go of what it drew ([method release]) and the format lives on to play again: drawn again here
	if _root == null:
		if format.stage == null:
			return
		mount(format.stage)
	if _root.get_parent() == null and format.world_root != null:
		format.world_root.add_child(_root)
	if _values.is_empty():
		var none: Array[Fireworks.Rocket] = []
		_shown(none, 0.0, 0.0)
		return
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var deck: AABB = _deck.call() if _deck.is_valid() else AABB()
	var streets: Array = _streets.call() if _streets.is_valid() else []
	var length := format.feed.whole_length() if format.feed != null else 0.0
	var until := maxf(length, Fireworks.HORIZON)
	var of := [box, deck, streets.size(), _seed, _values, until]
	if of != _plan_of:
		_plan_of = of
		_plan = Fireworks.plan(hash([_seed, _own_seed]), _values, box, until, streets, deck)
		_span = Fireworks.span_of(_plan)
	var t := format.whole_now()
	_shown(Fireworks.live(_plan, t, length, _span), t, Fireworks.box_of(box).position.y)


## The shells [param live] at show time [param t] posed ([method set_sprites]), and the brightest bursts' lights over the ground
## at [param ground] (m).
func _shown(live: Array[Fireworks.Rocket], t: float, ground: float) -> void:
	set_sprites(_sprites, live, t)
	# the brightest few bursts light what stands beneath them, kept brightest first as they are found
	var bright := PackedFloat32Array()
	var lit: Array[Fireworks.Rocket] = []
	if _lights_city:
		for s in live:
			var v := Fireworks.light_of(s, t)
			if v <= 0.0:
				continue
			var at := bright.size()
			while at > 0 and bright[at - 1] < v:
				at -= 1
			if at >= _lights.size():
				continue
			bright.insert(at, v)
			lit.insert(at, s)
			if lit.size() > _lights.size():
				bright.resize(_lights.size())
				lit.resize(_lights.size())
	for k in _lights.size():
		var light := _lights[k]
		if k >= lit.size():
			light.visible = false
			continue
		var s := lit[k]
		light.position = s.at
		light.light_color = s.color.lerp(Color.WHITE, _white)
		light.light_energy = _energy * _glow_scale * bright[k]
		light.omni_range = maxf((s.at.y - ground) * _reach, LIGHT_LEAST)
		light.visible = true


func release() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_sprites = null
	_mat = null
	_lights.clear()
	_plan.clear()
	_plan_of = []
	_span = Fireworks.MAX_SPAN
