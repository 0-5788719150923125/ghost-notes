extends RefCounted
class_name DeskLight

## DeskLight - the desk's light beyond its lamp: the room's where the Environment gives it none of its own, a [Lights] rig built
## from the light the desk's look draws ([method DeskLook.of]'s `light`: the sky's fill, the sun or moon through a window, lamps
## out of the shot), fitted to the palest thing it falls on (the page) - where its entries give it (`given`), the format's
## [EnvironmentRig] lights the room, laid out on [method room_stage]; and how brightly everything burning on the desk lights it
## ([member flames]). Where the desk's mood says the candles light the page ([constant DeskLook.MOODS] `leads`),
## the one that lights it most is the key; any other burns as a fill.
##
## A candle is held to what the paper can take where its light falls hardest ([constant PAGE_HEAT], as the table's rule
## for its cloth, [constant SetLight.HEAT]), so no page burns out.
##
## THE FLAMES ARE THE SET'S ([SetFlames]): everything that burns on the desk - its own candles, what an episode or a note brought
## - burns by them; only how bright each is belongs here.
##
## A part of the desk ([DeskPart], or a book set on the desk, [PopupPart]): reads the environment through [member format] and
## builds in [member root]; a function of show time ([method tick]).

## The part it lights for: anything with the desk's environment (`_env`) - a [DeskPart]; and the world it builds in, set by
## that part.
var format: Variant
var root: Node3D
## The widest framing the light stands for (`{dist, pitch}`: a lamp out of the shot is out of every shot) and its lens (degrees,
## vertical): the desk's, as its owner hands them.
var widest := {"dist": 1.45, "pitch": 74.0}
var vfov := 20.0

## The candles' light: a key's and a fill's energy at most, and the most a page may be lit (the paper's linear
## lightness times the light on it; the lamp's is about 1).
const KEY_ENERGY := 1.5
const FILL_ENERGY := 0.2
const PAGE_HEAT := 1.15
## The flames' bloom (the table's, [TablePart]): only what is brighter than this glows - past a page in any light here.
const GLOW_THRESHOLD := 1.6

## The flames of everything that burns on the desk, their lights, and the wind and shares the Environment tunes them by.
var flames := SetFlames.new()
var _rig: Lights.Rig = null                       # the room's light (Lights.Rig), or null
var _given := false                   # the room lit by the Environment's entries ([EnvironmentRig]), never here


## The desk's light for [param look] ([method DeskLook.of]) and what burns on its set ([param lit], [method
## SetPart.burning_of]), on the desk of [param seed]; what was built before is taken down.
func build(look: Dictionary, lit: Array, seed: int) -> void:
	release()
	flames.build(lit, root, seed, "desk")
	var paper := paper_lum(look)
	var light: Dictionary = look.get("light", {}) if look.get("light") is Dictionary else {}
	_given = bool(look.get("given", false)) and not light.is_empty()
	if not light.is_empty() and not _given:
		_rig = Lights.build(light, _stage(), hash([seed, "desk light"]))
		root.add_child(_rig.root)
		_rig.fit(paper)
	var leads := bool((Surroundings.LIGHTS.get(String(look.get("mood", "lamplight")), {}) as Dictionary).get("leads", false))
	var key := -1
	var best := 0.0
	var fields: Array = []
	for i in flames.things.size():
		var th := flames.things[i]
		var field := page_field(th.middle + Vector3(0.0, Flame.QUAD * 0.5 * th.tall + 0.001, 0.0))
		fields.append(field)
		if field.x > best:
			best = field.x
			key = i
	if not flames.things.is_empty():
		_glow(format._env, true)
	for i in flames.things.size():
		# (a taller flame is a brighter light, [method Flame.bright_of] - and still never more than the page can take)
		var most := (KEY_ENERGY if leads and i == key else FILL_ENERGY) * Flame.bright_of(flames.things[i].tall)
		flames.throw(i, minf(most, PAGE_HEAT / maxf(paper * float((fields[i] as Vector2).y), 1e-4)))


## The light at show time [param t]: the room's and the flames' ([method SetFlames.tick]).
func tick(t: float) -> void:
	if _rig != null:
		_rig.tick(t)
	flames.tick(t)


## Whether the room is lit (here, or by the Environment's entries); the desk's own flat fill stands down for it.
func lights_room() -> bool:
	return _rig != null or _given


## How many things burn, each of one flame or several.
func candles() -> int:
	return flames.things.size()


## How many lights they throw: one to a flame, at most [constant SetFlames.LIGHTS_MOST] to a thing.
func lights() -> int:
	return flames.candles.size()


## Where burning thing [param i]'s light stands: the middle of its lights.
func middle(i: int) -> Vector3:
	var own := flames.things[i].candles
	var at := Vector3.ZERO
	for cd in own:
		at += cd.light_base
	return at / float(own.size())


## Each burning thing's energy, the key's the highest where the candles lead.
func energies() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for th in flames.things:
		var e := 0.0
		for cd in th.candles:
			e += cd.energy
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
	flames.release()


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
