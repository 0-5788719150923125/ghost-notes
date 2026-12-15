extends FormatPart
class_name AirPart

## AirPart - the air over a set (next/formats_as_data.md): the set dresser's staging in it - its bursts and what the wind carries
## ([Effects]), built for the eye and laid out round what stands - and its lasting air and sound handed to what is round the world
## as the Environment's elements ([method environment_inputs], [EnvironmentPart]: its fog and motes in the set's own places for
## the air), with the stage's volumetric fog on only while there is fog to draw. Its bursts are planned on the moments the show
## hands it, again whenever the schedule moves, and the air is a function of show time ([method tick]).
##
## What holds the show's plan has it dressed ([method fill_air]: the set, the stage it is laid out in, its places) and the light
## told whether the air is foggy.
##
## Test: tests/world/effects_check.gd, tests/world/table_work_live_check.gd (the motes handed to the
## Environment).

## The set dresser's staging, built (Effects.Air), or null for none.
var effects: Effects.Air = null
## What the air is laid out in, as the set was built: its places, the eye, what stands in it, the wind, the lens.
var stage := {}
## Its own air and sound as the Environment's elements, as the set was built.
var elements: Array = []

var _regions := {}                    # the places the Environment's air may stand in, by its names and the set's
var _camera := Transform3D.IDENTITY   # the eye's base it is seen through
var _seed := 0                        # the number its air is varied by
var _fx: Array = []                   # the set's effects as they were last written
var _key := ""                        # the schedule its bursts were last planned on
# what is asked of what lies on the set, thousands of times as the air is made - who answers is found once: how high what lies at
# a point is, and the moments a burst can mark
var _cover := Callable()
var _moments := Callable()


func took_parts() -> void:
	var lies := format.answerer("covered")
	var marks := format.answerer("dealt_moments")
	_cover = Callable(lies, &"covered") if lies != null else func(_p: Vector2, _t: float, _r: float) -> float: return -INF
	_moments = Callable(marks, &"dealt_moments") if marks != null else func() -> Dictionary: return {}


## Where the air may be ([param places]: [member NamedPlaces.air]), the eye [param camera] it is seen through, and what stands in
## it - the ground [param ground] (its top made safe, [param top]) and the boxes [param standing] on it, which motes are homed in
## front of and fly over; the wind, where what drifts can lie, and what covers it at a time. And the lens: sharp over the ground
## (its nearest corner to its farthest, along the eye's axis), blurring past it as the room beside it is ([method
## RoomPart.defocus]) - and the air ending just short of the room's picture.
func staged(places: NamedPlaces, camera: Transform3D, ground: AABB, standing: Array, top: Dictionary,
	wind: Dictionary) -> Dictionary:
	var fwd := -camera.basis.z
	var near := INF
	var far := 0.0
	for i in 8:
		var d := (ground.get_endpoint(i) - camera.origin).dot(fwd)
		near = minf(near, d)
		far = maxf(far, d)
	var room := format.part_by("room") as Object
	return {"regions": places.air, "camera": camera, "fov": format.world_camera.fov,
		"aspect": float(format.asked("aspect", [], ShotReach.ASPECT)), "occluders": [ground] + standing,
		"wind": wind, "on_top": func(p: Vector2) -> bool: return BuiltTop.inside(top, p, 0.01), "cover": _cover,
		"sharp": Vector2(near, far), "defocus": room.call(&"defocus", far), "deep": float(room.call(&"reach", false)) * 0.9}


## The staging in set [param spec] (its `effects`): what a set dresser writes of the air.
static func _effects_of(spec: Dictionary) -> Array:
	return (spec["effects"] as Array).filter(func(e: Variant) -> bool: return e is Dictionary) if spec.get("effects") is Array else []


## Whether a burst of set [param spec] marks moment [param on].
func marks(spec: Dictionary, on: String) -> bool:
	return _effects_of(spec).any(func(e: Dictionary) -> bool:
		return String(e.get("kind", "")) == "burst" and String(e.get("on", "")) == on)


## The air of set [param spec], on [param stage_now] ([method staged]) and numbered by [param seed]: its bursts and what its wind
## carries built here; its fog and motes the Environment's, as the set's own elements ([SetSurroundings], colored of [param
## palette]) in [param places]. Whether it is foggy, for the light.
func fill_air(spec: Dictionary, stage_now: Dictionary, places: NamedPlaces, palette: Array, seed: int) -> bool:
	var all := _effects_of(spec)
	_fx = all
	var foggy := all.any(func(e: Dictionary) -> bool: return String(e.get("kind", "")) == "fog")
	var regions := places.air.duplicate()
	for k: Variant in SetSurroundings.PLACES:
		regions[k] = places.air[SetSurroundings.PLACES[k]]
	build(all.filter(func(e: Dictionary) -> bool: return String(e.get("kind", "")) in ["burst", "drift"]), stage_now, foggy,
		SetSurroundings.elements_of(spec, seed, palette, places), regions, stage_now["camera"], seed)
	return foggy


## The air built from the set's effects [param fx] (its bursts and what the wind carries) on [param stage_now], numbered by
## [param seed] and seen through [param camera]; [param foggy] where the set has fog, the stage's volumetric fog on; its elements
## [param els] in its [param regions] handed to the Environment, dressed again at the next frame.
func build(fx: Array, stage_now: Dictionary, foggy: bool, els: Array, regions: Dictionary, camera: Transform3D,
	seed: int) -> void:
	if effects != null:
		effects.release()
		effects = null
	stage = stage_now
	_seed = seed
	_camera = camera
	_regions = regions
	if not fx.is_empty():
		effects = Effects.build(fx, stage, hash([seed, "air"]))
		format.world_root.add_child(effects.root)
	Effects.fog_environment(format.world_env, foggy)
	_key = ""
	elements = els
	format.asked("redress")


## What the set's air hands what is round its world ([EnvironmentPart]): its own air and sound as elements of the Environment,
## laid out in its own places for the air through its eye and its stage, varied by its number. Not ready before the set is built.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	if stage.is_empty():
		return {"ready": false}
	return {"elements": elements, "regions": _regions, "stage": stage, "camera": _camera, "fov": format.world_camera.fov,
		"air_seed": hash([_seed, "air"])}


## The air at show time [param t] - its bursts planned again on the moments what is dealt marks (`dealt_moments`: `{name: [{t,
## dur, path, from, card}]}`, [method Effects.Air.plan]) whenever [param schedule] (each placed act's `t0` and `s`) moved, and
## only then: tracing what a burst rides is not free.
func tick(t: float, schedule: Array) -> void:
	if effects == null:
		return
	var key := str(hash(schedule.map(func(e: Dictionary) -> Vector2: return Vector2(float(e["t0"]), float(e["s"])))))
	if key != _key:
		_key = key
		effects.plan(_moments.call())
	effects.tick(t)


## When effect [param name] of the set is seen in motion, from [param from] on ([StoodAside]): a burst through the moment it
## marks, anything else a few seconds apart - what drifts, through the strongest gust to come; {} where it is none of these.
func moment_aside(name: String, from: float) -> Dictionary:
	var found := _fx.filter(func(e: Dictionary) -> bool: return String(e.get("name", "")) == name)
	if found.is_empty():
		return {}
	var fx: Dictionary = found[-1]
	var kind := String(fx["kind"])
	if effects == null and kind in ["burst", "drift"]:
		return {"error": Rules.say("table/table_preview.fault_no_effect", {"name": name})}
	var steps: Array = [0.0, 3.0, 6.0, 9.0]
	var out := {}
	if kind == "burst":
		steps = [0.08, 0.3, 0.6, 1.0]
		var on := String(fx.get("on", ""))
		var dealt := format.part_by("dealt")
		var moment: Dictionary = dealt.call(&"staged", on, from)
		effects.plan({on: moment["moments"]})
		out["pose"] = func(t: float) -> void: dealt.call(&"pose_staged", on, moment, t)
	elif kind == "drift":
		var g := Winds.strongest(stage["wind"], from, from + 120.0)
		steps = [0.0, 0.8, 1.6, 2.4] if g.x < 0.0 else [g.x - 1.0 - from, g.z - from, g.z + 1.0 - from, g.x + g.y - from]
	out["times"] = steps.map(func(s: float) -> float: return from + s)
	out["said"] = {"frames": steps, "burst": kind == "burst"}
	return out
