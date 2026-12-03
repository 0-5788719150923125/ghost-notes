extends RefCounted
class_name DeskLight

## DeskLight - the desk's light beyond its lamp: the room's where the Environment gives it none of its own, a [Lights] rig built
## from the light the desk's look draws ([method DeskLook.of]'s `light`: the sky's fill, the sun or moon through a window, lamps
## out of the shot), fitted to the palest thing it falls on (the page) - where its entries give it (`given`), the format's
## [EnvironmentRig] lights the room, laid out on [method room_stage]; and the candles burning on the desk, each flame a [Flame]
## (as the card table's: a quad on its wick, flickering in its own time) with one light throwing shadows soft by a filter, never
## by its size ([method Flame.shadow]). Where the desk's mood says the candles light the page ([constant DeskLook.MOODS] `leads`),
## the one that lights it most is the key; any other burns as a fill.
##
## A candle is held to what the paper can take where its light falls hardest ([constant PAGE_HEAT], as the table's rule
## for its cloth, [constant SetLight.HEAT]), so no page burns out.
##
## The desk's camera looks nearly straight down, where a standing flame quad would be seen edge on; here it faces the
## camera, foreshortened only to [constant FLAME_SQUAT].
##
## A part of the desk ([DeskPart], or a book set on the desk, [PopupPart]): reads the scene, camera and environment
## through [member format]; a function of show time ([method tick]).

## The format this is a part of: anything with the desk's world (`_root3`), its camera (`_cam`), its environment (`_env`), and
## its widest framing (`WIDE`: `dist` and `pitch`) and field of view (`VFOV`) the room's light is placed out of - a [DeskPart].
var format
## The widest framing the light stands for (`{dist, pitch}`: a lamp out of the shot is out of every shot) and its lens (degrees,
## vertical): the desk's, as its owner hands them.
var widest := {"dist": 1.45, "pitch": 74.0}
var vfov := 20.0

## The candles' light: a key's and a fill's energy at most, and the most a page may be lit (the paper's linear
## lightness times the light on it; the lamp's is about 1).
const KEY_ENERGY := 1.5
const FILL_ENERGY := 0.2
const PAGE_HEAT := 1.15
## A flame's quad stands at least this much of its height, however steeply it is looked down on.
const FLAME_SQUAT := 0.65
## The flames' bloom (the card table's, [CardsPart]): only what is brighter than this glows - past a page in any light here.
const GLOW_THRESHOLD := 1.6

## How strongly each kind of candle throws its light ([method Surroundings.share_of], the Environment card's): a kind -> its
## share.
var shares := {}
var _rig = null                       # the room's light (Lights.Rig), or null
var _given := false                   # the room lit by the Environment's entries ([EnvironmentRig]), never here
var _candles: Array = []              # [SetLight.Candle], each with its kind and its flames' [SetLight.CandleFlame]
var _root: Node3D = null
var _noise := FastNoiseLite.new()


## The desk's light for [param look] ([method DeskLook.of]) and the things of it that burn ([param lit], [method
## DeskLook.dress]'s), on the desk of [param seed]; what was built before is taken down.
func build(look: Dictionary, lit: Array, seed: int) -> void:
	release()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_root = Node3D.new()
	_root.name = "Candles"
	format._root3.add_child(_root)
	var paper := paper_lum(look)
	var light: Dictionary = look.get("light", {}) if look.get("light") is Dictionary else {}
	_given = bool(look.get("given", false)) and not light.is_empty()
	if not light.is_empty() and not _given:
		_rig = Lights.build(light, _stage(), hash([seed, "desk light"]))
		format._root3.add_child(_rig.root)
		_rig.fit(paper)
	var leads := bool((Surroundings.LIGHTS.get(String(look.get("mood", "lamplight")), {}) as Dictionary).get("leads", false))
	var key := -1
	var best := 0.0
	var fields: Array = []
	for i in lit.size():
		var t: Dictionary = lit[i]
		var node: Node3D = t["node"]
		var own := Flame.LAYER << i
		var wicks: Array = t["wicks"]
		for m in t["meshes"]:
			if Flame.near_wick(m as MeshInstance3D, wicks):
				(m as MeshInstance3D).layers = own
		var flames: Array = []
		var at := Vector3.ZERO
		for k in wicks.size():
			var wick: Vector3 = node.transform * (wicks[k] as Vector3)
			var made := Flame.nodes(wick, own)
			for n in made:
				_root.add_child(n)
			var flame: MeshInstance3D = made[1]
			var glows: Array = t["glows"]
			var f := SetLight.CandleFlame.new()
			f.mesh = flame
			f.base = flame.position
			f.flicker = Flame.flicker(seed, "desk %d %d" % [i, k])
			f.rate = float(f.flicker["rate"])
			f.seed = float(f.flicker["seed"])
			f.glow = glows[k] if k < glows.size() and glows[k] is ShaderMaterial else null
			flames.append(f)
			at += flame.position
		at /= float(maxi(flames.size(), 1))
		var l := Flame.light(at, own)
		_root.add_child(l)
		var field := page_field(l.position)
		fields.append(field)
		if field.x > best:
			best = field.x
			key = i
		var cd := SetLight.Candle.new()
		cd.light = l
		cd.flames = flames
		cd.kind = String(node.get_meta("kind", ""))
		_candles.append(cd)
	if not _candles.is_empty():
		_glow(format._env, true)
	for i in _candles.size():
		var most := (KEY_ENERGY if leads and i == key else FILL_ENERGY)
		(_candles[i] as SetLight.Candle).energy = minf(most, PAGE_HEAT / maxf(paper * float((fields[i] as Vector2).y), 1e-4))


## The light at show time [param t]: the room's, and each candle's flames, flickering in their own time and facing the
## camera, with its light as bright as they are together.
func tick(t: float) -> void:
	if _rig != null:
		_rig.tick(t)
	if _candles.is_empty():
		return
	var cb: Basis = (format._cam as Camera3D).transform.basis
	var squat := clampf(cb.y.dot(Vector3.UP), FLAME_SQUAT, 1.0)
	for c in _candles:
		var cd: SetLight.Candle = c
		var bright := 0.0
		for fv in cd.flames:
			var f: SetLight.CandleFlame = fv
			var fl := Flame.burn(_noise, f.flicker, t)
			var rate := f.rate
			var fast := _noise.get_noise_2d(t * 9.0 * rate, f.seed + 91.0)
			var mesh := f.mesh
			var b := cb * Basis.from_scale(Vector3(1.0 + 0.06 * fast, fl.y * squat, 1.0))
			var foot := f.base - Vector3(0.0, Flame.QUAD * 0.5, 0.0)
			mesh.transform = Transform3D(b, foot + b * Vector3(0.0, Flame.QUAD * 0.5, 0.0))
			var fm := mesh.material_override as ShaderMaterial
			fm.set_shader_parameter("bend", fl.z * 0.0015)
			fm.set_shader_parameter("lick", Flame.QUAD * Flame.LICK.x
				* clampf(0.8 + 0.7 * _noise.get_noise_2d(t * 2.1 * rate, f.seed + 143.0), 0.2, 1.5))
			fm.set_shader_parameter("phase", TAU * 3.2 * rate * t + 2.5
				* _noise.get_noise_2d(t * 0.9 * rate, f.seed + 211.0))
			if f.glow != null:
				f.glow.set_shader_parameter("flame", fl.x)
			bright += fl.x
		var n := maxf(float(cd.flames.size()), 1.0)
		cd.light.light_energy = cd.energy * bright / n * float(shares.get(cd.kind, 1.0))


## Whether the room is lit (here, or by the Environment's entries); the desk's own flat fill stands down for it.
func lights_room() -> bool:
	return _rig != null or _given


## How many candles burn.
func candles() -> int:
	return _candles.size()


## Each candle's energy, the key's the highest where the candles lead.
func energies() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for c in _candles:
		out.append((c as SetLight.Candle).energy)
	return out


## Everything built taken down, the stage's environment given back.
func release() -> void:
	if format != null and format._env != null:
		_glow(format._env, false)
	if _rig != null:
		_rig.release()
		_rig = null
	_given = false
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_candles = []


## The flames' bloom on [param env], or none.
static func _glow(env: Environment, on: bool) -> void:
	env.glow_enabled = on
	if not on:
		return
	env.glow_normalized = false
	env.glow_intensity = 0.75
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = GLOW_THRESHOLD
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(4, 0.4)


## How pale the paper is (linear luminance): what the light is fitted to.
static func paper_lum(look: Dictionary) -> float:
	var c: Color = (look.get("paper", Color(0.97, 0.95, 0.8)) as Color).srgb_to_linear()
	return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722


## How a light at [param at] falls on the page at energy 1, over the pad's face: (its mean, its most). The light on a
## point is its slant over its distance squared ([method SetLight.light_set]).
static func page_field(at: Vector3) -> Vector2:
	var sum := 0.0
	var most := 0.0
	var n := 0
	for gy in 7:
		for gx in 5:
			var p := Vector3((float(gx) / 4.0 - 0.5) * LegalPad.W, 0.0, (float(gy) / 6.0 - 0.5) * LegalPad.H)
			var d := at - p
			var h := maxf(d.y, 0.005)
			var f := h / maxf(d.length_squared(), 1e-4)
			sum += f
			most = maxf(most, f)
			n += 1
	return Vector2(sum / float(n), most)


## Where the light stands ([method Lights.build]): [method room_stage], the environment; no room picture.
func _stage() -> Dictionary:
	var out := room_stage()
	var cam: Transform3D = out["camera"]
	var fov: float = out["fov"]
	out.merge({"env": format._env, "room": null, "in_shot": func(at: Vector3) -> bool: return Cameras.in_shot(cam, fov, at),
		"wind": {}})
	return out


## Where the room's light stands, as data ([method Lights.build]'s stage, [member EnvironmentRig.room_stage]): the desk's widest
## framing (so a lamp out of the shot is out of every shot), the page's middle on the desk's top, the desk and what stands on it,
## and the desk the camera sees.
func room_stage() -> Dictionary:
	var middle := Vector3(0.0, LegalPad.DESK_Y, 0.0)
	var p := deg_to_rad(float(widest["pitch"]))
	var eye := middle + Vector3(0.0, sin(p), cos(p)) * float(widest["dist"])
	var cam := Transform3D(Basis.looking_at(middle - eye, Vector3.UP), eye)
	var fov := vfov
	var seen := PackedVector3Array()
	var reach := DeskLook.REACH.grow(0.2)
	for gy in 12:
		for gx in 16:
			var q := Vector3(reach.position.x + (gx + 0.5) * reach.size.x / 16.0, LegalPad.DESK_Y,
				reach.position.y + (gy + 0.5) * reach.size.y / 12.0)
			if Cameras.in_shot(cam, fov, q):
				seen.append(q)
	return {"camera": cam, "fov": fov, "aspect": 16.0 / 9.0, "middle": middle,
		"bounds": AABB(Vector3(reach.position.x, LegalPad.DESK_Y - 0.04, reach.position.y),
			Vector3(reach.size.x, 0.4, reach.size.y)),
		"seen": seen}
