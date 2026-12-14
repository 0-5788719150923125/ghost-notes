extends "res://tests/unit_ok_case.gd"

## The `embers` layer ([code]Layer.Embers[/code], src/scene/layer.gd): a unit of tests/scene/scene_units_check.gd
## (`-- --only=embers_unit`)
##
## - a form is where the sparks are set: a ring stands at its radius, a plume is dense at its foot, a cloud keeps inside its
##   spread. Control: told none, they are strewn past all of it.
## - forces move a spark about its place: it stays near it. Control: on the current it does not.
## - a beat throws the few that hear a loud part of the spectrum. Controls: told no fling, none is thrown; in silence, none.
## - what is told after the making is heard and draws nothing.
## - things of other kinds, told as rows alone and played as a scene: lights going round on a wheel, hail on a floor.

const DT := 1.0 / 30.0
const HALF := Vector2(0.9, 0.5)
const AIR := {"wind": {"amp": 0.24, "freq": 0.3, "lift": -0.14}, "spring": {"k": 0.5}, "drag": {"k": 1.1}}

## Things no scene ships, each the settings of one layer.
const OTHERS := {
	"lights round a wheel": {"count": 24, "size": [0.02, 0.02], "form": "ring", "spread": 0.35, "ring_width": 0.0, "hue": 0.12,
		"forces": [["orbit", [["rate", 1.0]]]]},
	"hail on a floor": {"count": 60, "size": [0.004, 0.008], "hue": 0.6, "sat": 0.05, "swell": 0.5,
		"forces": [["gravity", [["g", 2.5], ["floor", 0.4], ["bounce", 0.5]]]]},
}


func _init() -> void:
	_forms()
	_forces()
	_fling()
	_told_after()
	_others()
	print("embers_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _made(told: Dictionary) -> Layer.Embers:
	return Layer.make("embers", _rng(4), told) as Layer.Embers


## The spectrum loud under [param upto], silent above it.
func _music(upto: float, beat := 0.0) -> AudioFeatures:
	var f := AudioFeatures.new()
	var bands := PackedFloat32Array()
	for b in AudioFeatures.BAND_COUNT:
		bands.append(1.0 if float(b) / float(AudioFeatures.BAND_COUNT) < upto else 0.0)
	f.bands = bands
	f.energy = upto
	f.beat = beat
	return f


func _forms() -> void:
	var ring := _made({"form": "ring", "spread": 0.3, "ring_width": 0.1})
	var off := 0.0
	for p in ring._at:
		off = maxf(off, absf(p.length() - 0.3))
	_ok(off > 0.0 and off <= 0.0301, "a ring stands at its radius, as thick as told (%.3f)" % off)
	var low := 0
	var plume := _made({"form": "plume", "count": 400})
	for p in plume._at:
		low += 1 if p.y > 0.45 - 0.475 else 0
	_ok(low > 260, "a plume is dense at its foot (%d of 400 in its lower half)" % low)
	_ok(_farthest(_made({"form": "cloud", "spread": 0.2})._at) <= 0.2001, "a cloud keeps inside its spread")
	_ok(_farthest(_made({"spread": 0.2})._at) > 0.5, "control: told no form, they are strewn over the frame")


func _forces() -> void:
	var held := _made({"form": "cloud", "spread": 0.1, "forces": AIR})
	var free := _made({"form": "cloud", "spread": 0.1, "speed": 0.4, "lift": -0.3})
	var from := [held._at.duplicate(), free._at.duplicate()]
	for i in 90:
		held.update(_music(0.2), DT, HALF)
		free.update(_music(0.2), DT, HALF)
	_ok(_moved(from[0], held._at) > 0.02 and _moved(from[0], held._at) < 0.3,
		"forces move a spark about its place (%.2f on the whole)" % _moved(from[0], held._at))
	_ok(_moved(from[1], free._at) > 0.5, "control: the current carries it off (%.2f)" % _moved(from[1], free._at))


func _fling() -> void:
	var told := {"form": "cloud", "spread": 0.1, "count": 200, "forces": {"drag": {"k": 1.1}}, "fling": 1.0}
	var thrown := _thrown(told, 0.5, 1.0)
	_ok(thrown > 10 and thrown < 190, "a beat throws those whose part of the spectrum is loud (%d of 200)" % thrown)
	_ok(_thrown(told.merged({"fling": 0.0}, true), 0.5, 1.0) == 0, "control: told no fling, none")
	_ok(_thrown(told, 0.5, 0.0) == 0, "control: with no beat, none")


func _thrown(told: Dictionary, upto: float, beat: float) -> int:
	var l := _made(told)
	for i in 30:
		l.update(_music(upto), DT, HALF)
	l.update(_music(upto, beat), DT, HALF)
	var n := 0
	for p in l._held.particles:
		n += 1 if p.vel.length() > 0.2 else 0
	return n


func _told_after() -> void:
	var dice := _rng(9)
	var l := Layer.make("embers", dice, {"forces": AIR}) as Layer.Embers
	var state := dice.state
	l.tell({"sat": 0.9, "heard": true})
	_ok(dice.state == state and l._told_sat == 0.9 and l._told_heard, "what is told after the making is heard, and draws nothing")


func _others() -> void:
	for name: String in OTHERS:
		# a setting's map is reached in a table's row: the language reads one written in `set` as a value
		var told: Dictionary = (OTHERS[name] as Dictionary).duplicate()
		var forces := {}
		for force: Array in told["forces"]:
			var row := {}
			for pair: Array in force[1]:
				row[pair[0]] = pair[1]
			forces[force[0]] = row
		told["forces"] = {"of": "air.forces"}
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "field",
			"tables": {"air": {"blurb": "What moves them.", "rows": {"forces": forces}}},
			"steps": [{"layer": "embers", "set": told}]}
		scene.init_with_seed(3)
		var l := scene.layers[0] as Layer.Embers
		var from := l._at.duplicate()
		for i in 45:
			scene.update(_music(0.6), DT)
		_ok(_moved(from, l._at) > 0.1 and (scene.get("_play") as ScenePlay).error.is_empty(),
			"%s, told as rows alone, stand and play (%.2f)" % [name, _moved(from, l._at)])
		if name == "hail on a floor":
			var lowest := 0.0
			for p in l._at:
				lowest = maxf(lowest, p.y)
			_ok(lowest <= 0.6 and lowest >= 0.39, "...and lies on it (%.2f)" % lowest)
		else:
			_ok(absf(_farthest(l._at) - 0.35) < 0.001, "...and keeps to its rim (%.3f)" % _farthest(l._at))
		scene.free()


func _farthest(of: PackedVector2Array) -> float:
	var most := 0.0
	for p in of:
		most = maxf(most, p.length())
	return most


func _moved(from: PackedVector2Array, to: PackedVector2Array) -> float:
	var sum := 0.0
	for i in to.size():
		sum += from[i].distance_to(to[i])
	return sum / float(to.size())
