extends RefCounted
class_name DeskLight

## DeskLight - the desk's light beyond its lamp: the room's where the Environment gives it none of its own, a [Lights] rig built
## from the light the desk's look draws ([method DeskLook.of]'s `light`: the sky's fill, the sun or moon through a window, lamps
## out of the shot), fitted to the palest thing it falls on (the page) - where its entries give it (`given`), the format's
## [EnvironmentRig] lights the room, laid out on [method room_stage]; and the candles burning on the desk, each flame a [Flame]
## (flickering in its own time, as the card table's) with a light throwing shadows soft by a filter, never by its size ([method
## Flame.shadow]). Where the desk's mood says the candles light the page ([constant DeskLook.MOODS] `leads`),
## the one that lights it most is the key; any other burns as a fill.
##
## A candle is held to what the paper can take where its light falls hardest ([constant PAGE_HEAT], as the table's rule
## for its cloth, [constant SetLight.HEAT]), so no page burns out.
##
## A FLAME STANDS IN THE WORLD, never toward the lens: the desk is looked down on, and round from any side, so each flame is a
## body ([constant Flame.SOLID]) upright on its wick, leaning the way its air leans it. EACH FLAME THROWS ITS OWN LIGHT, at most
## [constant LIGHTS_MOST] to a thing (more flames share them): the shadows round a candle of several wicks are each flame's,
## moving apart as the flames do.
##
## A part of the desk ([DeskPart], or a book set on the desk, [PopupPart]): reads the scene, camera and environment
## through [member format]; a function of show time ([method tick]).

## The format this is a part of: anything with the desk's world (`_root3`), its camera (`_cam`), its environment (`_env`), and
## its widest framing (`WIDE`: `dist` and `pitch`) and field of view (`VFOV`) the room's light is placed out of - a [DeskPart].
var format: Variant
## The widest framing the light stands for (`{dist, pitch}`: a lamp out of the shot is out of every shot) and its lens (degrees,
## vertical): the desk's, as its owner hands them.
var widest := {"dist": 1.45, "pitch": 74.0}
var vfov := 20.0

## The candles' light: a key's and a fill's energy at most, and the most a page may be lit (the paper's linear
## lightness times the light on it; the lamp's is about 1).
const KEY_ENERGY := 1.5
const FILL_ENERGY := 0.2
const PAGE_HEAT := 1.15
## The most lights a thing's flames throw: each flame its own up to this many, more flames sharing them in turn.
const LIGHTS_MOST := 3
## The flames' bloom (the card table's, [CardsPart]): only what is brighter than this glows - past a page in any light here.
const GLOW_THRESHOLD := 1.6

## How strongly each kind of candle throws its light ([method Surroundings.share_of], the Environment card's): a kind -> its
## share.
var shares := {}
## How much each kind of candle's light and shadows flicker and stray with its flames ([method Surroundings.flicker_of]): a kind
## -> its share.
var flickers := {}
## The wind on the desk's flames ([method Winds.plan], the Environment's as it is heard; {} still air) and the share of it that
## reaches them ([method blow]).
var wind := {}
var draft := 0.0
var _wind_key := ""                   # what [member wind] was planned from
var _rig: Lights.Rig = null                       # the room's light (Lights.Rig), or null
var _given := false                   # the room lit by the Environment's entries ([EnvironmentRig]), never here
# [SetLight.Candle], a light each, with its thing's kind and its flames' [SetLight.CandleFlame]
var _candles: Array = []
var _things: Array = []               # each thing that burns: (its first light in [member _candles], how many)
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
	((format as Object).get(&"_root3") as Node).add_child(_root)
	var paper := paper_lum(look)
	var light: Dictionary = look.get("light", {}) if look.get("light") is Dictionary else {}
	_given = bool(look.get("given", false)) and not light.is_empty()
	if not light.is_empty() and not _given:
		_rig = Lights.build(light, _stage(), hash([seed, "desk light"]))
		((format as Object).get(&"_root3") as Node).add_child(_rig.root)
		_rig.fit(paper)
	var leads := bool((Surroundings.LIGHTS.get(String(look.get("mood", "lamplight")), {}) as Dictionary).get("leads", false))
	var key := -1
	var best := 0.0
	var fields: Array = []
	var talls: Array = []
	for i in lit.size():
		var t: Dictionary = lit[i]
		var node: Node3D = t["node"]
		var own := Flame.LAYER << i
		var wicks: Array = t["wicks"]
		var sizes: Array = t.get("flames", [])
		for m: Variant in t["meshes"]:
			if Flame.near_wick(m as MeshInstance3D, wicks):
				(m as MeshInstance3D).layers = own
			elif Flame.under(m as MeshInstance3D, wicks, sizes):
				(m as MeshInstance3D).layers = Flame.UNDER
		var flames: Array = []
		var at := Vector3.ZERO
		var tall := 0.0
		for k in wicks.size():
			var wick: Vector3 = node.transform * (wicks[k] as Vector3)
			# (as tall as its part says, and as much larger as the thing was made)
			var size := (float(sizes[k]) if k < sizes.size() else 1.0) * absf(node.scale.y)
			tall += size
			var made := Flame.nodes(wick, own, true, size)
			for n: Variant in made:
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
			f.size = size
			flames.append(f)
			at += flame.position
		at /= float(maxi(flames.size(), 1))
		tall /= float(maxi(flames.size(), 1))
		talls.append(tall)
		var field := page_field(at + Vector3(0.0, Flame.QUAD * 0.5 * tall + 0.001, 0.0))
		fields.append(field)
		if field.x > best:
			best = field.x
			key = _things.size()
		var count := clampi(flames.size(), 1, LIGHTS_MOST)
		_things.append(Vector2i(_candles.size(), count))
		for g in count:
			var mine: Array = []
			var mid := Vector3.ZERO
			for k in flames.size():
				if k % count == g:
					mine.append(flames[k])
					mid += (flames[k] as SetLight.CandleFlame).base
			var l := Flame.light(mid / float(mine.size()) if not mine.is_empty() else at, own, tall)
			_root.add_child(l)
			var cd := SetLight.Candle.new()
			cd.light = l
			cd.light_base = l.position
			cd.flames = mine
			cd.kind = String(node.get_meta("kind", ""))
			_candles.append(cd)
	if not _candles.is_empty():
		_glow(format._env, true)
	for i in _things.size():
		# (a taller flame is a brighter light, [method Flame.bright_of] - and still never more than the page can take)
		var most := (KEY_ENERGY if leads and i == key else FILL_ENERGY) * Flame.bright_of(float(talls[i]))
		var own_lights: Vector2i = _things[i]
		var energy := minf(most, PAGE_HEAT / maxf(paper * float((fields[i] as Vector2).y), 1e-4))
		for j in own_lights.y:
			(_candles[own_lights.x + j] as SetLight.Candle).energy = energy / float(own_lights.y)


## The wind of [param env] (the Environment's block, made safe) on the desk's flames from now on: as much of it as its Draft lets
## in, planned again only where what plans it changed ([method Surroundings.wind_words]).
func blow(env: Dictionary) -> void:
	draft = Surroundings.draft_of(env)
	var key := str(Surroundings.wind_words(Surroundings.sound_of(env))) if draft > 0.0 else ""
	if key == _wind_key:
		return
	_wind_key = key
	wind = Surroundings.heard(env)["wind"] if draft > 0.0 else {}


## The light at show time [param t]: the room's, and each candle's flames, flickering in their own time - leaning downwind,
## fanned and guttering in the wind that reaches them ([method Winds.flame]) - each light as bright as its flames are together
## and straying with them, so its shadows move ([method Flame.lit], [method Flame.strayed]), as much as its kind's flicker says.
func tick(t: float) -> void:
	if _rig != null:
		_rig.tick(t)
	if _candles.is_empty():
		return
	var blows := draft > 0.0 and Winds.blows(wind)
	for c: Variant in _candles:
		var cd: SetLight.Candle = c
		var k := float(flickers.get(cd.kind, 1.0))
		var bright := 0.0
		var strays := Vector3.ZERO
		for fv: Variant in cd.flames:
			var f: SetLight.CandleFlame = fv
			var fl := Flame.burn(_noise, f.flicker, t, not blows)
			var fast := _noise.get_noise_2d(t * 9.0 * f.rate, f.seed + 91.0)
			# a body upright on its wick, turned the way it leans (each its own way in still air, downwind in a wind) and bent
			# that way, foot upright and tip leaned
			var way := Vector3(cos(f.seed), 0.0, sin(f.seed))
			var bend := fl.z * 0.0015
			var tall := 1.0
			var fanned := 0.0
			var stray := Flame.strayed(f.flicker, fl, k, f.size)
			if blows:
				var w := f.air
				Winds.flame_in(w, wind, t, f.base, Flame.H * f.size, f.open * draft)
				var flat := Vector3(w.axis.x, 0.0, w.axis.z)
				if flat.length() > 1e-4:
					way = flat.normalized()
					bend = flat.length() * Flame.H * w.tall
				tall = w.tall * w.axis.y
				fanned = w.draft
				fl.x *= w.bright
				stray += w.mid * k
			var mesh := f.mesh
			var wide := (1.0 + 0.06 * fast) * f.size
			var b := Basis(way, Vector3.UP, way.cross(Vector3.UP)) * Basis.from_scale(Vector3(wide, fl.y * tall * f.size, wide))
			var foot := f.base - Vector3(0.0, Flame.QUAD * 0.5 * f.size, 0.0)
			mesh.transform = Transform3D(b, foot + b * Vector3(0.0, Flame.QUAD * 0.5, 0.0))
			Flame.lick(mesh.material_override as ShaderMaterial, _noise, f.rate, f.seed, t, bend, fanned)
			if f.glow != null:
				f.glow.set_shader_parameter("flame", fl.x)
			bright += Flame.lit(fl, k)
			strays += stray
		var n := maxf(float(cd.flames.size()), 1.0)
		cd.light.light_energy = cd.energy * bright / n * float(shares.get(cd.kind, 1.0))
		cd.light.position = cd.light_base + strays / n


## Whether the room is lit (here, or by the Environment's entries); the desk's own flat fill stands down for it.
func lights_room() -> bool:
	return _rig != null or _given


## How many candles burn: the things, each of one flame or several.
func candles() -> int:
	return _things.size()


## How many lights the candles throw: one to a flame, at most [constant LIGHTS_MOST] to a thing.
func lights() -> int:
	return _candles.size()


## Where candle [param i]'s light stands: the middle of its lights.
func middle(i: int) -> Vector3:
	var own_lights: Vector2i = _things[i]
	var at := Vector3.ZERO
	for j in own_lights.y:
		at += (_candles[own_lights.x + j] as SetLight.Candle).light_base
	return at / float(own_lights.y)


## Each candle's energy, the key's the highest where the candles lead.
func energies() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for th: Variant in _things:
		var e := 0.0
		for j in (th as Vector2i).y:
			e += (_candles[(th as Vector2i).x + j] as SetLight.Candle).energy
		out.append(e)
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
	_things = []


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
