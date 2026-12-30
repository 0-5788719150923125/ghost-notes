class_name Doubled
extends RefCounted

## Doubled - a take there is only one performance of, an actor's recording or a line said in their voice, heard as two: the Voice
## card's Double where the reader cannot be asked for a second reading (hosts/voice/twin.py makes those).
##
## Two copies of the take, one a few cents up and one as far down, each some milliseconds late, are laid between the ears: what is
## up in one ear is down in the other. Both ears hear the take itself first and alike, so it stays where it is placed, and the
## ears' mean is the take to the sample: one speaker plays the recording untouched. The dial is twin.py's, exponential: a little
## is the voice made wider, the top two of them. Pure: called on a worker.
##
## Test: tests/voice/doubled_unit.gd.

## How sharply the dial bends (twin.py `CURVE`).
const CURVE := 3.0
## The difference between the ears at the top of the dial, as a share of the take.
const WIDTH := 0.62
## How far each copy is moved in pitch at the bottom of the dial and at its top (cents).
const CENTS := Vector2(5.0, 13.0)
## How far behind the take the copies wander (seconds): under what is heard as an echo.
const LATE := Vector2(0.009, 0.034)
## Where in its wander each copy begins, so they are never together.
const BEGINS := Vector2(0.2, 0.63)
## Under this the ears are left alike (Hz): a low voice's bottom swaying between them is heard as the voice moving.
const BASS := 170.0


## Dial [param amount] (0 to 1) as it is heard: 0 at 0, 1 at 1, exponential between.
static func curve(amount: float) -> float:
	return (exp(CURVE * clampf(amount, 0.0, 1.0)) - 1.0) / (exp(CURVE) - 1.0)


## Take [param got] (`[middle, spread, ...]`, [method Splice.decode_take]) at [param rate] samples a second doubled by [param
## amount], in place: laid on a spread it has.
static func onto(got: Array, rate: int, amount: float) -> void:
	var mid := got[0] as PackedFloat32Array
	if amount <= 0.0 or mid.is_empty() or rate <= 0:
		return
	var made := spread(mid, rate, amount)
	var had := got[1] as PackedFloat32Array
	for i in mini(had.size(), made.size()):
		made[i] += had[i]
	got[1] = made


## What the ears of take [param mid] differ by, doubled by [param amount]: the left hears the take with it, the right the take
## less it.
static func spread(mid: PackedFloat32Array, rate: int, amount: float) -> PackedFloat32Array:
	var n := mid.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var step := pow(2.0, lerpf(CENTS.x, CENTS.y, clampf(amount, 0.0, 1.0)) / 1200.0) - 1.0
	var first := LATE.x * rate
	var span := (LATE.y - LATE.x) * rate
	var by := WIDTH * curve(amount) * 0.7071
	var keep := exp(-TAU * BASS / float(rate))
	var was := 0.0
	var high := 0.0
	# (a copy moved in pitch is one read later and later, or less and less late: two readers half a wander apart, each silent as
	# it starts over)
	var up := BEGINS.x * span
	var down := BEGINS.y * span
	for i in n:
		up -= step
		if up < 0.0:
			up += span
		down += step
		if down >= span:
			down -= span
		var d := (_read(mid, i, up, first, span) - _read(mid, i, down, first, span)) * by
		high = keep * (high + d - was)
		was = d
		out[i] = high
	return out


# The take as it was `first` + `at` samples before sample `i`, crossed with the reader half a wander from it.
static func _read(mid: PackedFloat32Array, i: int, at: float, first: float, span: float) -> float:
	var half := at + span * 0.5
	if half >= span:
		half -= span
	var s := sin(PI * at / span)
	var out := 0.0
	var a := i - first - at
	if a >= 0.0:
		var k := int(a)
		out = lerpf(mid[k], mid[k + 1], a - k) * s * s
	var b := i - first - half
	if b >= 0.0:
		var k := int(b)
		out += lerpf(mid[k], mid[k + 1], b - k) * (1.0 - s * s)
	return out
