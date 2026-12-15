extends RefCounted
class_name HandDrift

## HandDrift - how a hand's writing wanders off its lines, as a smooth field over the sheet rather than a jitter a word: letters
## rise gradually toward a line's end (a hand drifts up going right) by a slope that changes slowly from line to line; a slow wave
## rides along each line; the slant wanders down the page; and each letter differs by a hair in size and slant and sits a fraction
## off (the pen's tremor). How much of each is a row ([constant SCHEMA]). Every term is a function of the place and the seed, so
## what is written once is written the same again, whatever order it is asked in.
##
## Pure and worker-safe. Test: tests/geometry/hand_drift_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"slope": {"type": "number", "min": -0.5, "max": 0.5, "default": -0.005,
		"blurb": "Rise per pixel along a line (negative climbs)..."},
	"slope_vary": {"type": "number", "min": 0.0, "max": 0.5, "default": 0.0045,
		"blurb": "...how far a cluster of lines strays from it..."},
	"cluster": {"type": "number", "min": 0.1, "max": 100.0, "default": 5.0,
		"blurb": "...and over how many lines the slope changes."},
	"wave": {"type": "number", "min": 0.0, "max": 100.0, "default": 1.1, "blurb": "The slow wave along a line (px)..."},
	"wave_long": {"type": "number", "min": 1.0, "max": 5000.0, "default": 170.0, "blurb": "...and how long it is (px a radian)."},
	"slant": {"type": "number", "min": -1.0, "max": 1.0, "default": 0.08,
		"blurb": "The slant, as skew (radians; positive leans right)..."},
	"slant_vary": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.06, "blurb": "...how far it wanders either way..."},
	"slant_cluster": {"type": "number", "min": 0.1, "max": 100.0, "default": 7.0, "blurb": "...and over how many lines."},
	"size": {"type": "number", "min": 0.0, "max": 0.9, "default": 0.035,
		"blurb": "A letter's size varies by this share either way."},
	"lean": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.03,
		"blurb": "A letter's own slant varies by this either way (radians)."},
	"tremor": {"type": "number", "min": 0.0, "max": 20.0, "default": 0.45, "blurb": "How far off a letter sits (px)."},
	"bar": {"type": "number", "min": 0.0, "max": 20.0, "default": 0.6,
		"blurb": "How far a drawn line strays from straight (px)."},
	"bar_falls": {"type": "number", "min": -20.0, "max": 20.0, "default": 0.8, "blurb": "...and how far down it ends (px)."}}}
## The points a drawn line is made of.
const BAR_POINTS := 7

var seed := 0
var _rule := 46.0
var _left := 0.0
var _is := PackedFloat64Array()     # the row's numbers, in [enum Is]' order

enum Is {SLOPE, SLOPE_VARY, CLUSTER, WAVE, WAVE_LONG, SLANT, SLANT_VARY, SLANT_CLUSTER, SIZE, LEAN, TREMOR, BAR, BAR_FALLS}


## The hand seeded [param of_seed] by [param row], on lines [param rule] apart that begin at [param left] (px).
func _init(row: Dictionary, of_seed: int, rule: float, left: float) -> void:
	var filled: Dictionary = Schema.filled(row, SCHEMA)
	for key: String in Is.keys():
		_is.append(float(filled[key.to_lower()]))
	seed = of_seed
	_rule = maxf(rule, 0.001)
	_left = left


## A smooth value, 0 to 1, at [param t]: a draw each whole number, eased between.
func _smooth(t: float, salt: int) -> float:
	var i := floori(t)
	var f := t - float(i)
	var a := float(hash([seed, salt, i]) & 0xFFFF) / 65535.0
	var b := float(hash([seed, salt, i + 1]) & 0xFFFF) / 65535.0
	return lerpf(a, b, f * f * (3.0 - 2.0 * f))


## How far the writing sits off the line at ([param x], [param y]) on page [param page] (px, down).
func off(page: int, x: float, y: float) -> float:
	var line := y / _rule
	var slope := _is[Is.SLOPE] + _is[Is.SLOPE_VARY] * (_smooth(line / _is[Is.CLUSTER], page * 17 + 1) - 0.5) * 2.0
	var phase := TAU * _smooth(line / 3.0, page * 17 + 2)
	return slope * maxf(0.0, x - _left) + _is[Is.WAVE] * sin(x / _is[Is.WAVE_LONG] + phase)


## The slant it writes at [param y] down page [param page] (skew, radians).
func slant(page: int, y: float) -> float:
	return _is[Is.SLANT] + _is[Is.SLANT_VARY] \
		* (_smooth(y / _rule / _is[Is.SLANT_CLUSTER], page * 17 + 3) - 0.5) * 2.0


## Where letter [param k] of word [param i] is written on page [param page], set at [param at]: its own size, slant and place.
func letter(i: int, k: int, at: Vector2, page: int) -> Transform2D:
	var h := hash([seed, i, k])
	var u1 := float(h & 0xFF) / 255.0 - 0.5
	var u2 := float((h >> 8) & 0xFF) / 255.0 - 0.5
	var u3 := float((h >> 16) & 0xFF) / 255.0 - 0.5
	var s := 1.0 + _is[Is.SIZE] * u1 * 2.0
	return Transform2D(0.0, Vector2(s, s), slant(page, at.y) + _is[Is.LEAN] * u2 * 2.0,
		at + Vector2(0.0, off(page, at.x, at.y) + _is[Is.TREMOR] * u3 * 2.0))


## A line drawn by hand from [param from] to [param wide] past it: not quite straight, riding the drift of the writing at [param
## along] down page [param page]. Another [param salt] is another line.
func bar(from: Vector2, wide: float, page: int, along: float, salt: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in BAR_POINTS:
		var f := float(j) / float(BAR_POINTS - 1)
		var x := from.x + wide * f
		var strays := (float(hash([seed] + salt + [j]) & 0xFF) / 255.0 - 0.5) * 2.0 * _is[Is.BAR]
		out.append(Vector2(x, from.y + off(page, x, along) + strays + f * _is[Is.BAR_FALLS]))
	return out
