extends "res://tests/unit_ok_case.gd"

## The `woven` layer (src/scene/woven.gd): a unit of tests/scene/scene_units_check.gd (`-- --only=woven_unit`)
##
## - pins are told as where the first is, how far on each next is, and whether the far end is one.
## - a beat sends a gust, and a beat held sends no more. Control: with no gusts drawn a beat sends nothing.
## - a change in the music raises the wind; the level of it makes nothing larger: the sheet's own size is as it was told.
## - the picture has every cell that is whole and no other.
## - high notes lift the sheen; the side turned away has its own hue.
## - a fine sheet has fewer passes, so that a step goes over no more ties than a frame can pay for. Control: a coarse one has all.
## - told by later steps the lights and gusts come from the scene's dice, and the sheet stays as it was woven.
## - things of other kinds, told as rows alone and played as a scene: a flag on a pole, a banner of paper.

const DT := 1.0 / 30.0
const Sheet3 := preload("res://src/scene/woven.gd")

const OTHERS := {
	"a flag on a pole": {"columns": 20, "rows": 12, "width": 0.9, "length": 0.55, "top": -0.35, "pin_by": [0, 2],
		"pin_end": false, "gather": 0.0, "cord": false,
		"gravity": 0.2, "tears": false, "blows": [0.6, 0.5], "from": 0.1, "steady": 5.0, "opacity": 1.0, "sways": 0.0},
	"a paper banner": {"columns": 30, "rows": 4, "width": 1.5, "length": 0.15, "top": -0.1, "pin_by": [29, 0],
		"stiff": [1.0, 0.7, 0.5], "holds": [0.02, 0.2], "mass": 0.3,
		"opacity": 0.95, "gusts": [3, 3]},
}


func _init() -> void:
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true          # a build still on a worker as the test ends takes the engine down with it
	_pins()
	_gusts()
	_wind()
	_draws()
	_shades()
	_passes()
	_told_after()
	_others()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	print("woven_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(told: Dictionary, dice: RandomNumberGenerator = null) -> Sheet3:
	if dice == null:
		dice = RandomNumberGenerator.new()
		dice.seed = 4
	var base := {"columns": 12, "rows": 8}
	base.merge(told, true)
	return Layer.make("woven", dice, base) as Sheet3


func _music(loud := 0.4, beat := 0.0, movement := 0.0, high := 0.0) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.energy = loud
	f.beat = beat
	f.movement = movement
	f.treble = high
	return f


func _run(l: Sheet3, seconds: float, f: AudioFeatures) -> void:
	for i in roundi(seconds / DT):
		l.update(f, DT, Vector2(0.9, 0.5))


func _pins() -> void:
	_ok(_made({"pin_by": [4, 0]})._sheet.pins == PackedInt32Array([0, 4, 8, 11]), "pegs along the top, and one at the end")
	_ok(_made({"pin_by": [0, 0]})._sheet.pins == PackedInt32Array([0, 11]), "two corners")
	_ok(_made({"pin_by": [2, 2], "pin_end": false})._sheet.pins == PackedInt32Array([0, 26, 52, 78]), "down a diagonal")
	_ok(_made({"pin_by": [0, 3], "pin_end": false})._sheet.pins == PackedInt32Array([0, 36, 72]), "down an edge")
	_ok(_made({"pin_from": [0.5, 0.0], "pin_by": [0, 0], "pin_end": false})._sheet.pins == PackedInt32Array([6]),
		"one peg in the middle")


func _gusts() -> void:
	var l := _made({})
	l.tell({"gusts": [3, 3]})
	_run(l, 0.5, _music(0.4, 1.0))
	_ok(l._vocabulary.size() == 3 and l._air.gusts.size() == 1, "a beat sends a gust, and held no more")
	_run(l, DT, _music())
	_run(l, DT, _music(0.4, 1.0))
	_ok(l._air.gusts.size() == 2 and l._air.gusts[1].wide == l._vocabulary[1].wide, "the next beat sends the next")
	_ok(_made({"gusts": [3, 3]})._vocabulary.size() == 3, "told at its making, they are drawn then")
	var none := _made({"gusts": [0, 0]})
	_run(none, 0.5, _music(0.4, 1.0))
	_ok(none._air.gusts.is_empty(), "control: with none drawn a beat sends nothing")


func _wind() -> void:
	var still := _made({"tears": false})
	var loud := _made({"tears": false})
	var moved := _made({"tears": false})
	_run(still, 3.0, _music(0.0))
	_run(loud, 3.0, _music(1.0))
	_run(moved, 3.0, _music(0.0, 0.0, 0.8))
	_ok(moved._air.blows > still._air.blows * 3.0 and moved._air.blows > loud._air.blows,
		"a change in the music raises the wind, more than its level does (%.2f, %.2f, %.2f)"
		% [still._air.blows, loud._air.blows, moved._air.blows])
	_ok(loud._sheet._length == still._sheet._length and loud._sheet.longest == still._sheet.longest,
		"...and neither makes the sheet larger")


## The picture's sheet, which comes last of its chunks.
func _cloth(job: Sheet3.Build) -> Dictionary:
	var out := job.run({})
	return out[out.size() - 1]


func _draws() -> void:
	var l := _made({"tears": false})
	_run(l, 0.5, _music())
	var whole := _cloth(l._job(540.0))
	_ok((whole["idx"] as PackedInt32Array).size() == 11 * 7 * 4 * 6 and (whole["pts"] as PackedVector2Array).size() == 23 * 15,
		"every cell is drawn, as four (%d corners)" % (whole["pts"] as PackedVector2Array).size())
	var job := l._job(540.0)
	job.run({})
	var off := 0.0
	for i in l._sheet.places.size():
		off = maxf(off, job._pts[i / 12 * 2 * 23 + i % 12 * 2].distance_to(job._seen[i]))
	_ok(off < 0.01, "the finer sheet goes through every point of the sheet's own (%.4f)" % off)
	l._sheet.part(l._sheet.across(3, 4))
	l._sheet._find_cells()
	_ok((_cloth(l._job(540.0))["idx"] as PackedInt32Array).size() == (11 * 7 - 2) * 4 * 6,
		"a torn thread opens the cells on both sides of it")


func _light_of(job: Sheet3.Build) -> Color:
	job.run({})
	return job._lit[40]


func _shades() -> void:
	var flat := {"ripple": [0.0, 1, 0.0], "gather": 0.0, "light": [0.0, 0.0], "sheen": [0.0, 0.5, 8.0], "hue": 0.3, "sat": 0.6,
		"val": 0.5, "lights": 0, "tears": false}
	var l := _made(flat)
	var dull := _light_of(l._job(540.0))
	l._high = 1.0
	var bright := _light_of(l._job(540.0))
	_ok(bright.v > dull.v + 0.2, "high notes lift the sheen (%.2f, %.2f)" % [dull.v, bright.v])
	l._high = 0.0
	var turned := l._job(540.0)
	for i in turned.places.size():
		turned.places[i].x *= -1.0
	var away := _light_of(turned)
	_ok(absf(dull.h - 0.3) < 0.01 and absf(away.h - 0.44) < 0.01, "the side turned away has a hue of its own (%.2f, %.2f)"
		% [dull.h, away.h])


func _passes() -> void:
	var fine := _made({"columns": 30, "rows": 20, "passes": 9})
	_ok(fine._sheet.passes * fine._sheet.ties() <= Sheet3.TIES_MOST and fine._sheet.passes >= Sheet3.PASSES_LEAST,
		"a fine sheet has the passes a frame can pay for (%d)" % fine._sheet.passes)
	_ok(_made({"passes": 9})._sheet.passes == 9, "control: a coarse one has all that were told")


func _told_after() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var l := _made({}, dice)
	var state := dice.state
	var places := l._sheet.places.duplicate()
	l.tell({"opacity": 0.9, "floor": [0.4, 0.5], "from": 3.0})
	_ok(dice.state == state and l._build.opacity == 0.9 and l._sheet.floor_at == 0.4 and l._air.way.x < -0.9,
		"what is told after its making is heard, and draws nothing")
	l.tell({"lights": 2, "gusts": [4, 9]})
	_ok(dice.state != state and l._vocabulary.size() >= 4 and l._sheet.places == places,
		"the lights and the gusts are drawn as they are told, and the sheet stays")


func _others() -> void:
	for name: String in OTHERS:
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "plane", "view": false, "steps": [{"layer": "woven", "set": OTHERS[name]}]}
		scene.init_with_seed(3)
		var l := scene.layers[0] as Sheet3
		var was := l._sheet.places.duplicate()
		for i in 60:
			scene.update(_music(0.4, 1.0 if i % 15 == 0 else 0.0, 0.3), DT)
		var far := 0.0
		for i in was.size():
			far = maxf(far, was[i].distance_to(l._sheet.places[i]))
		var held := true
		for node in l._sheet.pins:
			held = held and was[node].distance_to(l._sheet.places[node]) < 0.05
		_ok((_cloth(l._job(540.0))["idx"] as PackedInt32Array).size() > 1000 and far > 0.03 and held
			and (scene.get("_play") as ScenePlay).error.is_empty(),
			"%s, told as rows alone, moves in the air and is held (as far as %.2f)" % [name, far])
		if name == "a flag on a pole":
			_ok(l._sheet.places[l._sheet.columns * 6 - 1].x > 0.2, "...and stands out downwind (its free edge at %.2f)"
				% l._sheet.places[l._sheet.columns * 6 - 1].x)
		scene.free()
