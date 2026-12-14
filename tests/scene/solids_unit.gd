extends "res://tests/unit_ok_case.gd"

## The `solids` layer (src/scene/solids.gd) and its three kinds of thing: a unit of tests/scene/scene_units_check.gd
## (`-- --only=solids_unit`)
##
## - one sort: a ring of panels round a body has some drawn before it and some after, every piece once, the farthest first.
## - dice: what is told after the making draws only what is newly told. Control: a range told then draws.
## - bodies: told `apart`, none stands nearer than it may (control: told nothing, some do); one that another presses is dented
##   and one alone is not; a burst holds and falls back; one that crumbles ends the scene, and a ring of them does not (control).
## - panels: the ring closes (a panel and its mirror hear alike) and slides by its band; a twist turns the slide outward.
## - shards: the pieces make up the sheet; a beat throws them and they come home; strained, it cracks into as many as it may and
##   no more; in silence it keeps its pieces (control); one that ends is finished once it has burst and rests.
## - things of other kinds, told as rows alone and played as a scene: a heap of dice, a level meter of posts in a circle, a
##   window cracking before a turning lamp.

const Solids := preload("res://src/scene/solids.gd")
const Bodies := preload("res://src/scene/solid_bodies.gd")
const Panels := preload("res://src/scene/solid_panels.gd")
const Shards := preload("res://src/scene/solid_shards.gd")
const DT := 1.0 / 30.0
const HALF := Vector2(0.9, 0.5)
const CUBE := ["make", {"base": "cube"}]
const BAND := {"signal": "band", "at": "place"}

## Things no scene ships, each a `solids` layer's settings.
const MAKES := {"makes": {"blurb": "What the bodies are.",
	"rows": {"cube": {"base": "cube"}, "lamp": {"cuts": 1, "round": true}}}}
const OTHERS := {
	"a heap of dice": {"distance": 5.0, "pitch": [0.5, 0.0, 0.0],
		"things": [[["kind", "bodies"], ["count", 7], ["make", {"of": "makes.cube"}],
		["spread", [0.0, 0.8]], ["turned", [[0.0, 1.0], [0.0, 1.0], [0.0, 1.0]]], ["size", 0.3], ["apart", 1.0],
			["hue_walk", 0.4],
		["level", {"signal": "beat"}], ["spin", [0.0, 0.4, 0.0]], ["spin_by", [0.0, 1.0]], ["edge", "dark"], ["gloss", 0.6]]]},
	"a level meter of posts": {"distance": 6.0, "pitch": [0.7, 0.0, 0.0], "things": [[["kind", "panels"], ["count", 24],
		["radius", 1.4], ["wide", 0.06], ["tall", 0.15], ["slide", 1.2], ["level", BAND], ["hue", 0.33], ["hue_by", [-0.33, 0.0]],
		["rim", 0.0]]]},
	"a window before a lamp": {"distance": 4.0, "orbit": {"signal": "time", "times": 0.05}, "things": [
		[["kind", "shards"], ["half", [0.6, 1.0]], ["cuts", [4, 6]], ["grows", 5.0], ["burst", 0.1], ["strain", [0.5, 1.0]]],
		[["kind", "bodies"], ["at", [0.0, 0.0, -1.5]], ["make", {"of": "makes.lamp"}], ["size", 0.3],
			["spin", [0.0, 0.5, 0.0]], ["glow", {"signal": "energy"}]]]},
}


func _init() -> void:
	_sort()
	_dice()
	_bodies()
	_panels()
	_shards()
	_others()
	print("solids_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


## The spectrum falling evenly from [param low] at the bass to [param high] at the top.
func _music(low: float, high: float, beat := 0.0) -> AudioFeatures:
	var f := AudioFeatures.new()
	var bands := PackedFloat32Array()
	for b in AudioFeatures.BAND_COUNT:
		bands.append(lerpf(low, high, float(b) / float(AudioFeatures.BAND_COUNT - 1)))
	f.bands = bands
	f.energy = (low + high) * 0.5
	f.beat = beat
	return f


func _made(things: Array, seed := 5) -> Solids:
	return Solids.new(_rng(seed), {"things": things})


func _play(l: Solids, secs: float, f: AudioFeatures) -> void:
	for i in roundi(secs / DT):
		l.update(f, DT, HALF)


func _sort() -> void:
	var l := _made([[["kind", "panels"], ["count", 12], ["radius", 2.0]], [["kind", "bodies"], CUBE]])
	l.update(_music(0.5, 0.5), DT, HALF)
	var order := l._far_to_near()
	var seen := {}
	var falling := true
	for i in order.size():
		seen[order[i]] = true
		falling = falling and (i == 0 or l._things[order[i].x].depth(order[i].y, l._lens)
			<= l._things[order[i - 1].x].depth(order[i - 1].y, l._lens) + 1e-5)
	var at := order.find(Vector2i(1, 0))
	_ok(seen.size() == 13 and falling, "every piece of every thing once, the farthest first")
	_ok(at >= 4 and at <= 8, "a ring passes behind a body and in front of it (%d panels behind)" % at)


func _dice() -> void:
	var dice := _rng(9)
	var l := Solids.new(dice, {"things": [[["kind", "bodies"], CUBE]]})
	l.tell({"more": [["size", 0.3], ["hue", 0.2], ["glow", {"signal": "energy"}]]})
	_ok(dice.state == _rng(9).state and (l._things[0] as Bodies)._bodies[0].size == 0.3,
		"what is told after is heard, and draws nothing")
	l.tell({"more": [["size", [0.3, 0.6]]]})
	_ok(dice.state != _rng(9).state, "control: a range does")


func _nearest(of: Bodies) -> float:
	var least := INF
	for i in of._bodies.size():
		for j in i:
			var a := of._bodies[i]
			var b := of._bodies[j]
			least = minf(least, a.at.distance_to(b.at) / (a.size + b.size))
	return least


func _bodies() -> void:
	var strewn := [["kind", "bodies"], ["count", 5], CUBE, ["spread", [0.0, 0.4]], ["size", 0.3]]
	var loose := _made([strewn])._things[0] as Bodies
	var settled := _made([strewn + [["apart", 0.8]]])._things[0] as Bodies
	_ok(_nearest(settled) > 0.78, "told apart, none stands nearer than it may (%.2f)" % _nearest(settled))
	_ok(_nearest(loose) < 0.6, "control: told nothing, some do (%.2f)" % _nearest(loose))

	var pressed := _made([strewn + [["apart", 0.8], ["dent", 0.45]]])
	var alone := _made([[["kind", "bodies"], CUBE, ["dent", 0.45]]])
	for l: Solids in [pressed, alone]:
		l.update(_music(0.5, 0.5), DT, HALF)
	var b := (pressed._things[0] as Bodies)._bodies[0]
	var one := (alone._things[0] as Bodies)._bodies[0]
	_ok(not b.pressed.is_empty() and b.mesh.verts != b.rest, "one that another presses is dented")
	_ok(one.mesh.verts == one.rest, "control: one alone is not")

	var open := _made([[["kind", "bodies"], CUBE, ["burst", {"signal": "beat"}], ["burst_back", 1.0]]])
	open.update(_music(0.5, 0.5, 1.0), DT, HALF)
	var body := (open._things[0] as Bodies)._bodies[0]
	var thrown := body.open
	_play(open, 0.5, _music(0.5, 0.5))
	var falling := body.open
	_play(open, 1.0, _music(0.5, 0.5))
	_ok(thrown > 0.9 and falling > 0.3 and falling < thrown and body.open == 0.0, "a burst holds, falls back and is over")

	var ends := _made([[["kind", "bodies"], CUBE, ["crumble", [0.2, 0.5, 1.0]]]])
	var stays := _made([[["kind", "bodies"], CUBE]])
	_play(ends, 0.5, _music(0.5, 0.5))
	var early := ends.finished()
	_play(ends, 1.0, _music(0.5, 0.5))
	_ok(ends.lifecycle == "oneshot" and not early and ends.finished(), "one that crumbles ends, in its time")
	_ok(stays.lifecycle == "loop", "control: one that does not, loops")


func _panels() -> void:
	var row := [["kind", "panels"], ["count", 16], ["radius", 2.0], ["slide", 1.0], ["level", BAND]]
	var l := _made([row])
	l.update(_music(1.0, 0.0), DT, HALF)
	var p := l._things[0] as Panels
	var level := true
	for i in range(1, 16):
		level = level and is_equal_approx(p._panels[i].center.y, p._panels[16 - i].center.y)
	_ok(level and p._panels[0].center.y > p._panels[8].center.y + 0.8,
		"the ring closes: up one half with the spectrum, down the other")
	var twisted := _made([row + [["twist", [PI * 0.5, 0.3]]]])
	twisted.update(_music(1.0, 0.0), DT, HALF)
	var t := twisted._things[0] as Panels
	_ok(absf(t._panels[0].center.y) < 0.01 and t._panels[0].center.x > 2.8, "where the twist is, a panel slides outward")
	_ok(t._panels[4].center.is_equal_approx(p._panels[4].center), "control: past it, as it did")


func _area(of: Shards) -> float:
	var sum := 0.0
	for s in of._shards:
		sum += Geo.area(s.poly)
	return sum


func _away(of: Shards) -> float:
	var far := 0.0
	for s in of._shards:
		far = maxf(far, s.at.distance_to(s.home))
	return far


func _shards() -> void:
	var row := [["kind", "shards"], ["size", 1.0], ["half", [0.5, 1.0]], ["cuts", [8, 12]], ["grows", 2.0],
		["strain", [0.4, 0.8]]]
	var l := _made([row])
	var s := l._things[0] as Shards
	var began := s._shards.size()
	_ok(absf(_area(s) - 2.0) < 0.01, "the pieces make up the sheet (%.3f of 2)" % _area(s))
	_play(l, 1.0, _music(0.0, 0.0))
	_ok(s._shards.size() == began and _away(s) < 1e-4, "control: in silence it keeps its pieces, at home")
	l.update(_music(0.5, 0.5, 1.0), DT, HALF)
	_play(l, 0.5, _music(0.0, 0.0))
	var thrown := _away(s)
	_play(l, 12.0, _music(0.0, 0.0))
	_ok(thrown > 0.1 and _away(s) < thrown * 0.2, "a beat throws them and they come home (%.2f, then %.3f)" % [thrown, _away(s)])
	_play(l, 40.0, _music(1.0, 1.0))
	_ok(s._shards.size() > began and s._shards.size() <= began * 2, "strained, it cracks into no more than it may (%d, then %d)"
		% [began, s._shards.size()])
	var ends := _made([row + [["ends", true]]])
	_play(ends, 1.0, _music(0.0, 0.0))
	var early := ends.finished()
	var secs := 1.0
	while not ends.finished() and secs < 30.0:
		ends.update(_music(0.0, 0.0), DT, HALF)
		secs += DT
	_ok(ends.lifecycle == "oneshot" and not early and secs > 2.0 and secs < 30.0,
		"one that ends is finished once it has burst and rests (%.1f s)" % secs)
	_ok(l.lifecycle == "loop", "control: one that gathers again loops")


func _others() -> void:
	for name: String in OTHERS:
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "field", "tables": MAKES,
			"steps": [{"layer": "solids", "set": OTHERS[name]}]}
		scene.init_with_seed(3)
		scene.size = Vector2(960, 540)
		for i in 360:
			scene.update(_music(0.8, 0.2, 1.0 if i % 15 == 0 else 0.0), DT)
		var l := scene.layers[0] as Solids
		var pieces := l._far_to_near().size()
		_ok(l._things.size() == (OTHERS[name]["things"] as Array).size() and pieces >= 7,
			"%s, told as rows alone, stands and plays (%d pieces)"
			% [name, pieces])
		scene.free()
