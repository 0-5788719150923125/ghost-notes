extends RefCounted
class_name EnvironmentRig

## EnvironmentRig - what is round a scene, dressed into it and kept there ([Surroundings]): the whole life of
## the Environment card's elements in a host. How bright the scene is, its shafts and colored beams ([method Surroundings.rays]),
## its volumetric fog ([method Surroundings.fog_for]), what drifts in its air ([method Surroundings.effects_of], [Effects]), each
## lit prop's share of its light, the room's own light ([method Surroundings.room_of]: its sky's fill, a sun or the moon, lamps
## out of the shot, a [Lights] rig) and the host's own lights and sounds the block tunes - applied, ticked and released here,
## never by the host calling the pieces, so a new kind of element reaches every host at once.
##
## A host hands it its inputs once (the members below: its [Environment] and the node to build under, the air's regions and
## camera, the shafts' geometry, its exposure, its own fog and light), then [method apply] with the block whenever it may have
## changed, [method tick] each frame and [method release] as it leaves. [method apply] dresses only the parts whose inputs
## changed, found once a call: the light (the exposure), the room's light, the host's own (`tune_own`), the wind on its flames
## (its own again), the lit props' shares, the shafts, the fog, the air, and what is heard ([method sound], for a host that plays
## it: the reading's bed plays a note's).
##
## A host's own light where the block chooses none is its own: [member own_preset] the row it is nearest to, [member own_key] and
## [member own_fog] colors of its own over that row's, [member fog_albedo] its fog's, and [member tune_own] the host's lamp,
## candles, a crack's shaft or a receiver, read through [method row], [method own], [method lamp_share], [method share_of] and
## [method heard_of].
##
## A WORLD BUILT SMALL has one weather where its host names a recipe ([member weather_key]) and the block has a Wind ([Weather]):
## its fog in layers follows it ([method FogLayers.follow]) and the host answers its format's `wind_carried` from it ([method
## wind_carried]).
##
## THE ROOM'S LIGHT IS THE BLOCK'S WHERE IT HAS ANY ENTRY OF IT, in every host: its sky the world's ambient while it stands (the
## host's own given back as it goes), laid out on the host's [member room_stage] (else its camera and its air's `near`), its sun
## through the host's [member window]; and where it has none, the room's light its host's look draws ([member own_room]: a
## desk's), lit the same way. A host that lights its room itself stands that down while [method lights_room] (a table's,
## [SetLight]).

## The host's world: the environment it is seen through, and the node shafts and air are built under.
var env: Environment
var root: Node3D
## The regions what drifts keeps to ([method Effects.build]'s `regions`): `near` round the work, `far` past it, `room` all round.
var regions := {}
## How many more motes round the work than the element's own count, for a host whose `near` is larger.
var near_more := 1.0
## The camera the air is laid out for (the host's wide view or chair, never wherever its camera happens to be), its lens (degrees,
## the frame's short side), its frame, and whether its camera turns round the scene ([method Effects.build]'s `around`).
var camera := Transform3D.IDENTITY
var fov := 50.0
var aspect := 16.0 / 9.0
var around := false
## What varies all the air samples: the host's number and its own word, hashed.
var air_seed := 0
## What the host's air is laid out in beside its regions and camera ([method Effects.build]'s stage: what stands in it, the wind,
## where what drifts may lie, the lens's sharp depths), its own where it hands one ({} none).
var stage_more := {}
## The shafts' geometry: the way to their light, the boxes they land on (each one's top), how far they fall (m).
var toward := Vector3.UP
var onto: Array = []
var reach := 1.0
## The exposure the light's brightness multiplies.
var exposure := 1.0
## Where the room's light is laid out ([method Lights.build]'s stage, data alone: `camera`, `fov`, `aspect`, `middle`, `bounds`,
## `seen`), {} for the camera above and the air's `near`; what its sun falls through (a [Lights] `through` entry, {} the open
## sky); and the lightness (linear) of the palest thing it falls on, which it is fitted to ([method Lights.Rig.fit]).
var room_stage := {}
var window := {}
var room_hot := 0.8
## The host's own room light where the block has no entry of one, made safe ([method Lights.sanitize]), {} for none.
var own_room := {}
## The host's own volumetric fog: its density (0: none, so on only where fog lies), how far from the lens it is worked out (m; 0
## leaves the host's own), and its albedo where the block chooses no light (null: as [method Surroundings.fog_for] has it).
var fog_density := 0.0
var fog_length := 0.0
var fog_albedo: Variant = null
## The host's own light where the block chooses none: the preset row it is nearest to, and colors of its own over that row's for
## its shafts (`own_key`) and its air's fog (`own_fog`), null for the row's.
var own_preset := "lamplight"
var own_key: Variant = null
var own_fog: Variant = null
## The host's own lights and sounds the block tunes (a lamp, candles, a crack's shaft, a receiver): called with no arguments
## whenever the light, the shafts' presence, a light's share or a heard share changed.
var tune_own := Callable()
## The recipe of a world's weather (a file of `data/draws/`, [Weather]), "" for none: where the block has a Wind, one wind at the
## world's scale that its fog in layers follows and its format is asked ([method wind_carried]).
var weather_key := ""

## The block as last applied, made safe, its handed-in elements with it.
var spec := Surroundings.sanitize({})
## What is dressed: the shafts and beams (null for none), the air (null for none) and the room's light (a [Lights] rig, null for
## none).
var rays: Effects.Air = null
var air: Effects.Air = null
var room: Lights.Rig = null
## The world's weather ([method Weather.of]), null with no recipe or no Wind.
var weather: Weather.Plan = null

var _given: Variant = null              # the block, the elements and the inputs as last handed to apply
var _preset := ""                       # the light preset [member spec] chooses, "" for the host's own
var _sigs := {}                         # each part -> what it was dressed from
var _lit := {}                          # the props shining at their share: name -> PropRig
var _role_of := Callable()              # ...a prop's name -> the role its share is kept under
var _ambient: Array = []                # the world's ambient as the host had it, while the room's light stands


func _init(host_env: Environment = null, host_root: Node3D = null) -> void:
	env = host_env
	root = host_root


## The block [param block] (a note's `environment:`, made safe here) with [param extra] elements of the host's own beside its own
## (a table show's episode's, [SetSurroundings]), dressed where it changed: each part whose inputs differ from what it was
## dressed from. What was dressed again, part -> true ({} where nothing changed).
func apply(block: Variant, extra: Array = []) -> Dictionary:
	var given := [block, extra, _inputs()]
	if given == _given:
		return {}
	_given = given.duplicate(true)
	var raw: Dictionary = (block as Dictionary).duplicate(true) if block is Dictionary else {}
	if not extra.is_empty():
		var els: Array = (raw["elements"] as Array) if raw.get("elements") is Array else []
		els.append_array(extra.duplicate(true))
		raw["elements"] = els
	spec = Surroundings.sanitize(raw)
	_preset = Surroundings.preset_of(spec)
	var done := {}
	var sigs := _signatures()
	for part: Variant in ["light", "room", "own", "wind", "lit", "rays", "fog", "air", "sound"]:
		if _sigs.has(part) and _sigs[part] == sigs[part]:
			continue
		_sigs[part] = sigs[part]
		done[part] = true
		match part:
			"light": _dress_light()
			"room": _dress_room(sigs["room"][0])
			"own": _dress_own()
			"wind":
				if not done.has("own"):
					_dress_own()
				if air != null:
					air.take_draft(_air_draft())
			"lit": _dress_lit()
			"rays": _dress_rays()
			"fog": _dress_fog()
			"air": _dress_air()
	weather = Weather.of(spec, hash([air_seed, "weather"]), weather_key)
	if air != null:
		FogLayers.follow(air.layers, weather)
	return done


## The world's wind at show time [param t] ([method Weather.blowing]): `{carried, velocity, strength}`, {} with no weather.
func wind_carried(t: float) -> Dictionary:
	return Weather.blowing(weather, t)


## The props [param lit] (name -> [PropRig]) shining at their share from now on ([method share_of]), each under the role
## [param role_of] gives its name (its name where none is given).
func shine(lit: Dictionary, role_of := Callable()) -> void:
	_lit = lit
	_role_of = role_of
	_dress_lit()


## Everything dressed as it is at show time [param t]: the air, and the shafts and beams each at its share of itself in [param
## levels] (its place in [member spec]'s `elements` -> 0 to 1; one not there whole, [method Effects.Air.tick]).
func tick(t: float, levels := {}) -> void:
	if air != null:
		air.tick(t)
	if rays != null:
		rays.tick(t, levels)
	if room != null:
		room.tick(t)


## Everything dressed taken down; the next [method apply] dresses it all again.
func release() -> void:
	if rays != null:
		rays.release()
	rays = null
	if air != null:
		air.release()
	air = null
	weather = null
	_unroom()
	_given = null
	_preset = ""
	_sigs = {}
	_lit = {}
	_role_of = Callable()


# --- what a host reads ---------------------------------------------------------------------------------------------------

## Whether the room is lit here ([member room]): a light a host lights it with itself stands down.
func lights_room() -> bool:
	return room != null


## Whether the block chooses no light: the host's own.
func own() -> bool:
	return _preset.is_empty()


## The light's row: the preset chosen, or the one the host's own is nearest to ([member own_preset]; [method
## Surroundings.light_of]).
func row() -> Dictionary:
	return _row(own_preset)


func _row(nearest: String) -> Dictionary:
	return Surroundings.LIGHTS[_preset] if Surroundings.LIGHTS.has(_preset) \
		else Surroundings.LIGHTS.get(nearest, Surroundings.LIGHTS["lamplight"])


## How much of the host's lamp is on: [param share] as its light has it, unless the light switches the lamp on or off.
func lamp_share(share: float) -> float:
	return Surroundings.lamp_of(spec, share)


## How strongly the thing the host calls [param name] throws its light.
func share_of(name: String) -> float:
	return Surroundings.share_of(spec, name)


## How loud the thing the host calls [param name] is in what it makes of its own.
func heard_of(name: String) -> float:
	return Surroundings.heard_of(spec, name)


## How strongly each thing that throws light throws it, by the name its host gives it.
func lights() -> Dictionary:
	return spec["lights"]


## What is heard round the scene, as a [Soundscape]'s `sound` ({} for silence; [method Surroundings.sound_of]).
func sound() -> Dictionary:
	return (_sigs["sound"] as Array)[0] if _sigs.has("sound") else Surroundings.sound_of(spec)


## The way to a scene's light through its window ([param sun], a look's `sun`: `from` degrees round and `height` up) or, where it
## says none, [param fallback] (degrees round, and up): a direction for [member toward].
static func toward_window(sun: Variant, fallback: Vector2) -> Vector3:
	var s: Dictionary = sun if sun is Dictionary else {}
	var from := float(s.get("from", fallback.x)) if s.get("from") is float or s.get("from") is int else fallback.x
	return Surroundings.toward(from, float(s.get("height", fallback.y)))


## Where the room's light is laid out round a place seen from over it ([member room_stage]): the top of [param over] (meters)
## looked down on at its middle [param at] from [param dist] off, [param pitch] degrees up, through a lens of [param lens] degrees
## - the widest it is ever framed, so a lamp out of that shot is out of every one.
static func stage_over(over: AABB, at: Vector3, dist: float, pitch: float, lens: float) -> Dictionary:
	var p := deg_to_rad(pitch)
	var eye := at + Vector3(0.0, sin(p), cos(p)) * dist
	var cam := Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)
	var seen := PackedVector3Array()
	for gz in 12:
		for gx in 16:
			var q := Vector3(over.position.x + (gx + 0.5) * over.size.x / 16.0, at.y,
				over.position.z + (gz + 0.5) * over.size.z / 12.0)
			if Cameras.in_shot(cam, lens, q):
				seen.append(q)
	return {"camera": cam, "fov": lens, "aspect": 16.0 / 9.0, "middle": at, "bounds": over, "seen": seen}


# --- the parts ------------------------------------------------------------------------------------------------------------

func _inputs() -> Array:
	return [env, root, regions, near_more, camera, fov, aspect, around, air_seed, stage_more, toward, onto, reach, exposure,
		room_stage, window, room_hot, own_room, fog_density, fog_length, fog_albedo, own_preset, own_key, own_fog, weather_key]


## What each part is dressed from, worked out once a call.
func _signatures() -> Dictionary:
	var all: Array = spec["elements"]
	var ways: Array = []
	for el: Variant in Surroundings.in_use(spec, "light"):
		if String((el as Dictionary)["kind"]) in ["shafts", "beams"]:
			ways.append([all.find(el), el])
	# (the host's own is made safe already, and is not again: none of a thing as that writes it, `"sun": {}`, asks for one)
	var lit_room := Lights.sanitize(Surroundings.room_of(spec, window))
	if lit_room.is_empty():
		lit_room = own_room
	var sound := Surroundings.sound_of(spec)
	return {
		"light": [exposure * Surroundings.brightness(spec)],
		"room": [lit_room, _room_stage_data(), room_hot, air_seed] if not lit_room.is_empty() else [{}],
		"own": [Surroundings.light_element(spec), Surroundings.has_shafts(spec), spec["lights"], spec["heard"], own_preset,
			lit_room.is_empty(), spec.get("flicker", {})],
		"wind": [Surroundings.draft_of(spec), Surroundings.wind_words(sound), (sound.get("wind", {}) as Dictionary).get("lulls")],
		"lit": [spec["lights"]],
		"rays": [ways, _key_color(), toward, onto, reach] if not ways.is_empty() else [],
		"fog": [Surroundings.hazy(spec), _row("lamplight")["fog"], own() and fog_albedo is Color, fog_density, fog_length,
			fog_albedo],
		"air": [_effects(), regions, camera, fov, aspect, around, air_seed, stage_more],
		"sound": [sound],
	}


func _key_color() -> Color:
	return own_key if own() and own_key is Color else Color.html(String(row()["key_color"]))


func _fog_color() -> Color:
	return own_fog if own() and own_fog is Color else Color.html(String(row()["fog"]))


func _effects() -> Array:
	return Surroundings.effects_of(spec, _fog_color(), near_more, regions.keys())


func _dress_light() -> void:
	if env != null:
		Tonemaps.dress(env, exposure * Surroundings.brightness(spec))


func _dress_own() -> void:
	if tune_own.is_valid():
		tune_own.call()


func _dress_lit() -> void:
	for k: Variant in _lit:
		var rig: PropRig = _lit[k]
		if rig != null:
			rig.set_light_scale(share_of(String(_role_of.call(String(k))) if _role_of.is_valid() else String(k)))


func _dress_rays() -> void:
	if rays != null:
		rays.release()
	rays = Surroundings.rays(spec, _key_color(), toward, onto, reach) if root != null else null
	if rays != null:
		root.add_child(rays.root)


func _dress_fog() -> void:
	if env == null:
		return
	Surroundings.fog_for(env, spec, fog_density)
	if room != null:
		room.set_fog(Surroundings.hazy(spec))
	if own() and fog_albedo is Color:
		env.volumetric_fog_albedo = fog_albedo
	if fog_length > 0.0:
		env.volumetric_fog_length = fog_length


func _dress_air() -> void:
	if air != null:
		air.release()
	air = null
	var fx := _effects()
	if fx.is_empty() or root == null:
		return
	var stage := {"regions": regions, "camera": camera, "fov": fov, "aspect": aspect, "around": around}
	stage["draft"] = _air_draft()
	stage.merge(stage_more, true)
	air = Effects.build(fx, stage, air_seed)
	root.add_child(air.root)


## The Environment's wind, as much of it as gets in: what carries the air's motes by their draft where the host has no wind
## ([method Effects.Air.take_draft]) - as steady between its gusts as it is heard to be (its Lulls). {} with no draft.
func _air_draft() -> Dictionary:
	var share := Surroundings.draft_of(spec)
	if share <= 0.0:
		return {}
	var blown: Dictionary = Surroundings.sound_of(spec).get("wind", {})
	return {"wind": Surroundings.heard(spec)["wind"], "share": share,
		"steady": 1.0 - clampf(float(blown.get("lulls", Soundscape.LULLS)), 0.0, 1.0)}


## The room's light [param light] (made safe, [method Lights.sanitize]) built, or none: the world's ambient its sky's while it
## stands, the host's own given back once it goes.
func _dress_room(light: Dictionary) -> void:
	if room != null:
		room.release()
	room = null
	if light.is_empty() or root == null:
		_unroom()
		return
	if _ambient.is_empty() and env != null:
		_ambient = [env.ambient_light_source, env.ambient_light_color, env.ambient_light_energy]
	room = Lights.build(light, _room_stage(), hash([air_seed, "room"]))
	root.add_child(room.root)
	room.fit(room_hot)
	room.set_fog(Surroundings.hazy(spec))


## The room's light taken down, the host's own ambient given back.
func _unroom() -> void:
	if room != null:
		room.release()
	room = null
	if not _ambient.is_empty() and env != null:
		env.ambient_light_source = _ambient[0]
		env.ambient_light_color = _ambient[1]
		env.ambient_light_energy = _ambient[2]
	_ambient = []


## Where the room's light is laid out, as data: [member room_stage] over the camera above and the middle of the air's `near`.
func _room_stage_data() -> Dictionary:
	var near: Variant = regions.get("near")
	var middle := Vector3.ZERO
	var bounds := AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 0.4, 2.0))
	if near is AABB:
		var c := (near as AABB).get_center()
		middle = Vector3(c.x, (near as AABB).position.y, c.z)
		bounds = near
	var out := {"camera": camera, "fov": fov, "aspect": aspect, "middle": middle, "bounds": bounds,
		"seen": PackedVector3Array()}
	out.merge(room_stage, true)
	return out


## [method _room_stage_data] with the world it lights: [method Lights.build]'s stage.
func _room_stage() -> Dictionary:
	var out := _room_stage_data()
	var cam: Transform3D = out["camera"]
	var lens := float(out["fov"])
	out.merge({"env": env, "room": null, "in_shot": func(at: Vector3) -> bool: return Cameras.in_shot(cam, lens, at),
		"wind": {}})
	return out
