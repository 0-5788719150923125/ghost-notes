class_name Harmonograph
extends RefCounted

## Harmonograph - the pens of a harmonograph, each a damped sum of sines in x and y, as the elements layer's `harmonograph`
## shape reads them ([Layer]: `f`, `ph`, `w`, `lead`, `span`, `damp`, `amp`, `width`, `hue`, `alpha`). A scene makes them with
## `{"make": "pens", ...}` ([member ScenePlay.MAKES]), handed a figure row of its own table.
##
## A figure row says how the pens move: `ratio` how the frequencies relate - "free" (four drawn terms, never closing),
## "integer" (whole ratios, a braid that closes), "epicycle" (a carrier and a fast loop round it) or "detune" (a near pair
## that precesses as it dies) - and the ranges each pen draws its numbers in: `w2` the second term's weight, `span` how long
## it runs, `amp`, `damp`, `width`.
##
## EVERY DRAW IS MADE IN THE ORDER [method pens] WRITES IT, pen by pen: the same seed draws the same pens.
##
## Test: tests/scene/harmonograph_unit.gd.

## The ratios a figure row's `ratio` may name.
const RATIOS := ["free", "integer", "epicycle", "detune"]


## [param count] pens drawn from [param rng] as [param figure] says, each line [param alpha] solid and its hue the [param
## scheme]'s, from its base to its accent across them.
static func pens(rng: RandomNumberGenerator, figure: Dictionary, count: int, alpha: float, scheme: Scheme) -> Array:
	var ratio := String(figure.get("ratio", "free"))
	var out: Array = []
	for i in count:
		out.append(_pen(rng, figure, ratio, i, count, alpha, scheme))
	return out


static func _pen(rng: RandomNumberGenerator, figure: Dictionary, ratio: String, i: int, count: int, alpha: float,
		scheme: Scheme) -> Dictionary:
	var w2 := _draw(rng, figure, "w2")
	var run := _draw(rng, figure, "span")
	var pen := {}
	match ratio:
		"integer":
			var p := rng.randi_range(2, 5)
			var q := rng.randi_range(1, 4) + p
			var ph: Array = [_turn(rng), _turn(rng), _turn(rng)]
			pen["f"] = [p, p * 2.0, q, q * 2.0]
			pen["ph"] = [ph[0], ph[1], 0, ph[2]]
			pen["lead"] = PI / 2.0
			pen["span"] = run * TAU
		"epicycle":
			var k := rng.randi_range(3, 9)
			var ph: Array = [_turn(rng), _turn(rng)]
			pen["f"] = [1, k, 1, k]
			pen["ph"] = [ph[0], ph[1], float(ph[0]) + PI / 2.0, float(ph[1]) + PI / 2.0]
			pen["span"] = run * TAU
		"detune":
			var b := rng.randf_range(1.6, 3.4)
			var tune := rng.randf_range(0.97, 1.03) * b
			pen["ph"] = [_turn(rng), _turn(rng), _turn(rng), _turn(rng)]
			pen["f"] = [b, b * 2.0, tune, b * 2.0]
			pen["span"] = run
		_:
			var f: Array = []
			var ph: Array = []
			for t in 4:
				f.append(rng.randf_range(1.0, 5.0))
				ph.append(_turn(rng))
			pen["f"] = f
			pen["ph"] = ph
			pen["span"] = run
	pen["w"] = [1, w2, 1, w2]
	pen["amp"] = _draw(rng, figure, "amp")
	pen["damp"] = _draw(rng, figure, "damp")
	pen["width"] = _draw(rng, figure, "width")
	var hue := scheme.hue_at(i, maxi(count, 2)) if scheme != null else 0.0
	pen["hue"] = fposmod(hue + rng.randf_range(-0.02, 0.02), 1.0)
	pen["alpha"] = alpha
	return pen


## A number drawn in the figure's range under [param key].
static func _draw(rng: RandomNumberGenerator, figure: Dictionary, key: String) -> float:
	var span: Array = figure.get(key, [0.0, 0.0])
	return rng.randf_range(float(span[0]), float(span[1]))


## A phase drawn round the whole turn.
static func _turn(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(0.0, 1.0) * TAU
