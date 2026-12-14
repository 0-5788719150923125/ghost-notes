extends "res://tests/unit_ok_case.gd"

## The `ridges` layer (src/scene/ridges.gd): a unit of tests/scene/scene_units_check.gd (`-- --only=ridges_unit`)
##
## - an edge: a row told of nothing is flat; each law has its own shape (a ridge's flanks are straight, a terrace has few
##   heights); waves travel with the flow, the near row by its own share.
## - hills: round, highest over their own place, as tall as their band is loud.
## - hearing: the nearest row hears the bass and the farthest the treble, or the other way where told. Control: told no place,
##   every row hears alike.
## - dice: hills are drawn as the layer is made, and what is told after draws nothing.
## - things of other kinds, told as rows alone and played as a scene: the spectrum drawn as one line, a sea running under a fog,
##   a curtain hanging from over the frame.

const Ridges := preload("res://src/scene/ridges.gd")
const DT := 1.0 / 30.0
const HALF := Vector2(0.9, 0.5)

## Things no scene ships, each the layers of a declaration.
const OTHERS := {
	"the spectrum as one line": [{"rows": 1, "cols": 64, "over": 0.9, "down": [0.25, 0.25], "foot": 0.27, "relief": 0.5,
		"heard": 1.0, "line": [3.0, 3.0], "line_alpha": 1.0, "alpha": 0.25, "hue": 0.45}],
	"a sea under fog": [{"rows": 14, "cols": 90, "down": [0.0, 0.55], "relief": 0.03, "law": "ridge",
		"waves": [[9.0, 0.6, 0.3, 1.0, 0.37], [4.0, 0.8, -0.2, -0.5, 0.21]],
			"flow": {"signal": "energy", "times": 0.4, "sum": true},
		"grow": [0.4, 1.0], "level": {"signal": "band", "at": "place"}, "hue": 0.58, "hue_near": -0.08, "val": 0.8, "dark": 0.7,
		"light_by": [["near", -0.5], ["crest", 0.4]], "line": [0.5, 2.0]},
		{"rows": 5, "down": [-0.05, 0.1], "relief": 0.04, "waves": [[2.0, 1.0, 1.0, 2.0, 0.31]], "flow": {"signal": "time",
		"times": 0.05}, "sat": 0.05, "alpha": 0.08}],
	"a curtain hanging": [{"rows": 6, "cols": 120, "down": [0.28, -0.1], "foot": -0.6, "relief": 0.08, "bands": [0.0, 1.0],
		"waves": [[3.0, 0.7, 1.0, 1.0, 0.13], [11.0, 0.3, 1.0, 1.0, 0.4]], "flow": {"signal": "beat", "sum": true}, "hue": 0.97,
		"sat": 0.8, "dark": 0.35, "light_by": [["near", 0.4], ["level", 0.3]]}],
}


func _init() -> void:
	_edges()
	_hills()
	_hearing()
	_dice()
	_others()
	print("ridges_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


## The spectrum falling evenly from [param low] at the bass to [param high] at the top.
func _music(low: float, high: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	var bands := PackedFloat32Array()
	for b in AudioFeatures.BAND_COUNT:
		bands.append(lerpf(low, high, float(b) / float(AudioFeatures.BAND_COUNT - 1)))
	f.bands = bands
	f.energy = 0.5
	return f


func _made(told: Dictionary, f: AudioFeatures = null) -> Ridges:
	var l := Ridges.new(_rng(5), told)
	l.update(f if f != null else _music(0.5, 0.5), DT, HALF)
	return l


func _edges() -> void:
	var flat := _made({"rows": 3})
	_ok(_span(flat.edge(1)) == 0.0, "control: a row told of nothing is flat")
	var wave := {"rows": 2, "cols": 201, "waves": [[2.0, 1.0, 1.0, 1.0, 0.0]]}
	var smooth := _made(wave).edge(0)
	var ridge := _made(wave.merged({"law": "ridge"})).edge(0)
	var terrace := _made(wave.merged({"law": "terrace", "steps": 4})).edge(0)
	_ok(absf(_span(smooth) - 2.0) < 0.01 and absf(_span(ridge) - 2.0) < 0.01 and absf(_span(terrace) - 2.0) < 0.01,
		"each law swings from -1 to 1")
	_ok(_bend(ridge) < _bend(smooth), "a ridge's flanks are straight and a swell's are not (%.4f, %.4f)"
		% [_bend(ridge), _bend(smooth)])
	_ok(_heights(terrace) == 9 and _heights(smooth) > 40, "a terrace of 4 treads either way has 9 heights (%d), a swell many (%d)"
		% [_heights(terrace), _heights(smooth)])
	var flowing := _made({"rows": 2, "cols": 201, "waves": [[2.0, 1.0, 0.5, 1.0, 0.0]], "flow": 0.25})
	var still := _made({"rows": 2, "cols": 201, "waves": [[2.0, 1.0, 0.5, 1.0, 0.0]]})
	_ok(is_equal_approx(flowing.edge(1)[0], 1.0) and is_equal_approx(flowing.edge(0)[0], sin(TAU / 8.0)),
		"the waves travel with the flow, the far row by its own share")
	_ok(is_equal_approx(still.edge(1)[0], 0.0), "control: with none they stand")


func _hills() -> void:
	var told := {"rows": 21, "cols": 101, "hills": 1, "hill_width": [0.1, 0.1]}
	var loud := _made(told, _music(1.0, 1.0))
	var at := [0, 0]
	var most := 0.0
	for r in 21:
		var e := loud.edge(r)
		for c in 101:
			if e[c] > most:
				most = e[c]
				at = [r, c]
	_ok(absf(at[0] / 20.0 - loud._hill_near[0]) <= 0.03 and absf(at[1] / 100.0 - 0.5 - loud._hill_x[0]) <= 0.006,
		"a hill is highest over its own place (row %d, column %d)" % at)
	_ok(absf(most - loud._hill_high[0] * 1.35) < 0.05, "...as tall as its band is loud (%.2f)" % most)
	var quiet := _made(told, _music(0.0, 0.0))
	_ok(absf(_highest(quiet.edge(at[0])) / most - 0.35 / 1.35) < 0.001, "control: in silence it keeps its least height")


func _hearing() -> void:
	var told := {"rows": 5, "level": {"signal": "band", "at": "place"}}
	var f := _music(1.0, 0.0)
	var l := _made(told, f)
	_ok(l._levels[4] > 0.95 and l._levels[0] < 0.05, "the nearest row hears the bass and the farthest the treble")
	var other := _made(told.merged({"bands": [0.0, 1.0]}), f)
	_ok(other._levels[0] > 0.95 and other._levels[4] < 0.05, "...or the other way, where told")
	var alike := _made({"rows": 5, "level": {"signal": "energy"}}, f)
	_ok(alike._levels[0] == 0.5 and alike._levels[4] == 0.5, "control: told no place, every row hears alike")


func _dice() -> void:
	var dice := _rng(9)
	var l := Ridges.new(dice, {})
	l.tell({"rows": 4, "waves": [[1.0, 1.0, 0.0, 0.0, 0.0]], "hue": 0.3})
	l.update(_music(0.5, 0.5), DT, HALF)
	_ok(dice.state == _rng(9).state and l._rows == 4, "what is told after the making is heard, and draws nothing")
	Ridges.new(dice, {"hills": 3})
	_ok(dice.state != _rng(9).state, "control: hills do")


func _others() -> void:
	for name: String in OTHERS:
		var steps := []
		for set: Dictionary in OTHERS[name]:
			steps.append({"layer": "ridges", "set": set})
		var scene := GhostScene.new()
		scene.scene_name = "other"
		scene.declaration = {"label": name, "framing": "field", "steps": steps}
		scene.init_with_seed(3)
		scene.size = Vector2(960, 540)
		for i in 30:
			scene.update(_music(0.8, 0.2), DT)
		var moved := 0.0
		for l: Ridges in scene.layers:
			for r in l._rows:
				moved = maxf(moved, _span(l.edge(r)))
		_ok(scene.layers.size() == steps.size() and moved > 0.1, "%s, told as rows alone, stands and plays" % name)
		scene.free()


func _span(of: PackedFloat64Array) -> float:
	var least := of[0]
	for v in of:
		least = minf(least, v)
	return _highest(of) - least


func _highest(of: PackedFloat64Array) -> float:
	var most := of[0]
	for v in of:
		most = maxf(most, v)
	return most


## How far the edge turns from one column to the next, but at its few hard corners: the middling turn.
func _bend(of: PackedFloat64Array) -> float:
	var turns := []
	for i in range(1, of.size() - 1):
		turns.append(absf(of[i + 1] - 2.0 * of[i] + of[i - 1]))
	turns.sort()
	return turns[turns.size() / 2]


func _heights(of: PackedFloat64Array) -> int:
	var seen := {}
	for v in of:
		seen[snappedf(v, 0.001)] = true
	return seen.size()
