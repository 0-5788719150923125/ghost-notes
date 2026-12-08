extends FormatPart
class_name AirPart

## AirPart - the air over a set (next/formats_as_data.md): the set dresser's staging in it - its bursts and what the wind carries
## ([Effects]), built for the eye and laid out round what stands - and its lasting air and sound handed to what is round the world
## as the Environment's elements ([method environment_inputs], [EnvironmentPart]: its fog and motes in the set's own places for
## the air), with the stage's volumetric fog on only while there is fog to draw. Its bursts are planned on the moments the show
## hands it, again whenever the schedule moves, and the air is a function of show time ([method tick]).
##
## What holds the show's plan builds it ([method build]: the set's effects, the stage it is laid out in, its places and elements)
## and has the light told whether the air is foggy.
##
## Test: tests/legacy/bespoke/effects_check.gd, tests/legacy/bespoke/table_work_live_check.gd (the motes handed to the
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
var _key := ""                        # the schedule its bursts were last planned on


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


## The air at show time [param t] - its bursts planned again on [param moments] (`moments.call()`: `{name: [{t, dur, path, from,
## card}]}`, [method Effects.Air.plan]) whenever [param schedule] (each placed act's `t0` and `s`) moved, and only then: tracing
## what a burst rides is not free.
func tick(t: float, schedule: Array, moments: Callable) -> void:
	if effects == null:
		return
	var key := str(hash(schedule.map(func(e: Dictionary) -> Vector2: return Vector2(float(e["t0"]), float(e["s"])))))
	if key != _key:
		_key = key
		effects.plan(moments.call())
	effects.tick(t)
