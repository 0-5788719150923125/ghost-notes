extends RefCounted
class_name PanAcross

## PanAcross - a camera's one pan over what is read in two halves side by side: a book's spread, a diptych and its caption, two
## boards of a menu. Four looks are fitted at its corners ([member looks]: its left end with the reading at the top and at the
## foot, then its right end's two) and the look at any moment is mixed from them by how far across the reading has come ([method
## at]) and how far down ([method mix]). The looks are the owner's to fit; the mix is a pure function of the reading, so a render
## frames what the live reading framed and a seek lands where the show was. How it starts and eases is a row ([constant SCHEMA]).
##
## Test: tests/format/pan_across_unit.gd, tests/format/popup_check.gd and popup_camera_check.gd (on a book).

const SCHEMA := {"type": "record", "fields": {
	"enter": {"type": "fraction", "default": 0.2,
		"blurb": "How far across it already stands before the first word: it arrives short of the left end and goes on to the right, never spending its arrival moving left."},
	"ease": {"type": "number", "min": 0.001, "max": 0.5, "default": 0.08,
		"blurb": "The share of the pan spent easing in, and again easing out: one speed between."}}}

## The four looks: the left end with the reading at the top of its words and at their foot, then the right end's two.
var looks: Array[BookKit.View] = []
## The look mixed last ([method mix]), filled in place.
var now := BookKit.View.new()
var _enter := 0.0
var _ease := 0.0


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	_enter = float(r["enter"])
	_ease = float(r["ease"])


## The look [param across] of the way from the left end to the right and [param down] of the way down the words: each end's
## two looks mixed by [param down], then the ends by [param across]; held in [member now].
func mix(across: float, down: float) -> BookKit.View:
	if looks.size() < 4:
		return now
	var l0 := looks[0]
	var l1 := looks[1]
	var r0 := looks[2]
	var r1 := looks[3]
	now.aim = l0.aim.lerp(l1.aim, down).lerp(r0.aim.lerp(r1.aim, down), across)
	now.dist = lerpf(lerpf(l0.dist, l1.dist, down), lerpf(r0.dist, r1.dist, down), across)
	now.pitch = lerpf(lerpf(l0.pitch, l1.pitch, down), lerpf(r0.pitch, r1.pitch, down), across)
	return now


## How far across the pan is at word [param word] (the word the camera looks for, as far ahead of the voice as it looks): from its
## `enter` before the first word ([param first]) to the right end at the last ([param last]), at one speed through the words
## ([method steady]) - counted in words, known as soon as they are laid out, never in the voice's times, which a streaming voice
## knows only as it speaks. Mixed with the step the reading takes onto the right half's first word ([param right]) by [param firm]
## (1: wholly that step), and with that step alone by [param drift] (0: the half read held, crossing as the reading does). A right
## half with no words ([param right] -1) holds the left end; a left with none ([param first] at or past [param right]) the right.
func at(word: int, first: int, last: int, right: int, firm: float, drift: float) -> float:
	if right < 0:
		return 0.0
	if first < 0 or first >= right:
		return 1.0
	var step := 1.0 if word >= right else 0.0
	var ramp := _enter + (1.0 - _enter) * steady(float(word - first) / maxf(float(last - first), 1.0))
	return lerpf(step, lerpf(ramp, step, firm), drift)


## How far along a steady move is at [param t] (0 to 1 of its time): eased in over its first `ease` and out over its last, one
## constant speed between, never the slow ends and quick middle of a smoothstep.
func steady(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	var top := 1.0 / (1.0 - _ease)
	if x < _ease:
		return top * x * x / (2.0 * _ease)
	if x > 1.0 - _ease:
		return 1.0 - top * (1.0 - x) * (1.0 - x) / (2.0 * _ease)
	return top * (x - _ease * 0.5)
