extends "res://tests/unit_ok_case.gd"

## The `binned` layer (src/scene/binned.gd): a unit of tests/scene/scene_units_check.gd (`-- --only=binned_unit`)
##
## - every point that falls on the frame is counted once, and a point off the frame is counted nowhere: not in the cells at its
##   edge (control: a cloud half off it loses half).
## - the count of one frame leaves nothing of the last one's behind.
## - a cell keeps its size on a wider frame, which has more of them.
## - a beat throws it round, and only where it is told to.
## - the cloud is drawn when the clumps are told, at the making or after.
## - things of other kinds, told as rows alone and played as a scene: a globular cluster, a planet with its rings, a scatter of
##   shots.

const DT := 1.0 / 30.0
const FRAME := Vector2(960, 540)
const Binned := preload("res://src/scene/binned.gd")
const PIN := [[["kind", "ball"], ["size", 0.0]]]

## Things no scene ships, each the settings of one layer.
const OTHERS := {
	"a globular cluster": {"points": 3000, "cells": 140, "reach": 1.6, "spin": [0.0, 0.1, 0.0], "widen": 0.0,
		"clumps": [[["kind", "ball"], ["share", 0.6], ["size", 0.12]], [["kind", "ball"], ["size", 0.4]]]},
	"a planet and its rings": {"points": 4000, "cells": 90, "pose": [1.2, 0.0, 0.3],
		"clumps": [[["kind", "ball"], ["share", 0.35], ["size", 0.2]],
			[["kind", "ring"], ["radius", 1.1], ["width", 0.03], ["depth", 0.005], ["other", [0.4, 0.8]]]]},
	"shots on a target": {"points": 90, "cells": 32, "reach": 1.0, "spin": [0.0, 0.0, 0.0], "widen": 0.0, "dilate": 0.0,
		"clumps": [[["kind", "ball"], ["size", 0.2], ["at", [0.15, -0.1, 0.0]]]]},
}


func _init() -> void:
	_counted()
	_edges()
	_cells_keep_their_size()
	_snap()
	_told_after()
	_others()
	print("binned_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(told: Dictionary, dice: RandomNumberGenerator = null) -> Binned:
	if dice == null:
		dice = RandomNumberGenerator.new()
		dice.seed = 4
	return Layer.make("binned", dice, told) as Binned


func _sum(l: Binned) -> int:
	var n := 0
	for k in l._grid:
		n += k
	return n


func _counted() -> void:
	var l := _made({"points": 500, "clumps": [[["kind", "ball"], ["size", 0.1]]], "spin": [0.0, 0.0, 0.0]})
	var fullest := l.count(FRAME)
	_ok(_sum(l) == 500 and fullest > 1 and fullest < 500, "every point on the frame is counted once (%d, %d in the fullest cell)"
		% [_sum(l), fullest])
	l._pose = Vector3(0.0, 0.0, 1.3)
	l.count(FRAME)
	_ok(_sum(l) == 500, "the next frame's count holds nothing of the last one's (%d)" % _sum(l))


func _edges() -> void:
	# the frame reaches 2.4 down and up of the middle, and as many cells more to a side as it is wider
	var reach := 2.4 * FRAME.x / FRAME.y
	var l := _made({"points": 400, "clumps": [[["kind", "ball"], ["size", 0.2], ["at", [-reach, 0.0, 0.0]]]],
		"spin": [0.0, 0.0, 0.0]})
	l.count(FRAME)
	_ok(absi(_sum(l) - 200) < 60, "control: a cloud half off the frame loses half (%d of 400)" % _sum(l))
	var off := _made({"points": 400, "clumps": [[["kind", "ball"], ["size", 0.0], ["at", [-reach - 0.1, 0.0, 0.0]]]],
		"spin": [0.0, 0.0, 0.0]})
	_ok(off.count(FRAME) == 0 and _sum(off) == 0, "points just off it are counted in no cell")


func _cells_keep_their_size() -> void:
	var l := _made({"points": 1, "cells": 64, "clumps": PIN})
	l.count(FRAME)
	var wide := Vector2i(l._across, l._down)
	l.count(Vector2(540, 540))
	_ok(l._down == wide.y and l._down == 64 and l._across == 64 and wide.x > 64,
		"a wider frame has more cells, no larger ones (%s)" % wide)


func _snap() -> void:
	_ok(_turned([0.0, 0.0, 0.0]) < 1e-6, "control: told no snap, a beat turns nothing")
	_ok(_turned([0.5, 0.5, 0.5]) > 0.02, "told one, a beat throws it round")


func _turned(snap: Array) -> float:
	var l := _made({"points": 1, "clumps": PIN, "spin": [0.0, 0.0, 0.0], "snap": snap})
	var f := AudioFeatures.new()
	f.beat = 1.0
	f.energy = 1.0
	l.update(f, DT, Vector2.ONE)
	return l._pose.length()


func _told_after() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var l := _made({"points": 30}, dice)
	_ok(l._cloud.is_empty(), "told no clumps, there is no cloud yet")
	l.tell({"clumps": [[["kind", "ball"], ["size", 0.3]]]})
	var cloud := l._cloud.duplicate()
	var state := dice.state
	l.tell({"hue": 0.2})
	_ok(cloud.size() == 30 and l._cloud == cloud and dice.state == state,
		"told them after, it is drawn then, and another setting draws nothing")


func _others() -> void:
	for name: String in OTHERS:
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "field", "steps": [{"layer": "binned", "set": OTHERS[name]}]}
		scene.init_with_seed(3)
		var l := scene.layers[0] as Binned
		var f := AudioFeatures.new()
		f.energy = 0.4
		for i in 30:
			scene.update(f, DT)
		var fullest := l.count(FRAME)
		_ok(fullest > 0 and _sum(l) > int(num(name) * 0.9) and (scene.get("_play") as ScenePlay).error.is_empty(),
			"%s, told as rows alone, stands and plays (%d counted, %d in the fullest)" % [name, _sum(l), fullest])
		scene.free()


func num(name: String) -> float:
	return float((OTHERS[name] as Dictionary)["points"])
