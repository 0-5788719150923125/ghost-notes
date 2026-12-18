extends RefCounted
class_name StruckBell

## StruckBell - one stroke of a bell, made once and heard at every stroke after: a cast bell's partials (hum, prime, a minor
## tierce, quint, nominal and those above), each dying at its own rate, the strongest of them split a hair apart so the bell beats
## as it hums, and the clapper's clang over them, gone in a moment. A bigger bell is lower and rings longer. From far off the air
## has taken the top: what is left is the hum.
##
## Pure, and slow (a tenth of a second and more): [method rung] is asked on a worker. A stroke is made at [constant RATE] and read
## between its samples. The last few made are held.
##
## Test: tests/audio/struck_bell_unit.gd.

## Samples a second of a stroke as it is made: a bell heard far off has nothing above half of it.
const RATE := 11025.0
## Where a partial stops being worked: this far under the loudest (linear).
const SILENT := 0.0012
## How many samples a partial's beating is held for.
const STEP := 32
## How many strokes are held.
const HELD := 12

static var _held := {}
static var _lock := Mutex.new()


## The stroke of a bell [param size] big (0 a handbell to 1 a great bell), its strike [param clang] loud (0 to 1), heard through
## air that takes what is over [param dull] Hz, its pitch moved [param tone] times, as recipe [param r] has it (the `bells` sound
## of data/sounds/environment.json): its loudest sample 1 before the air takes anything.
static func rung(size: float, clang: float, dull: float, tone: float, r: Dictionary) -> PackedFloat32Array:
	var key := [snappedf(size, 0.001), snappedf(clang, 0.001), snappedf(dull, 1.0), snappedf(tone, 0.001), r.hash()]
	_lock.lock()
	var had: Variant = _held.get(key)
	_lock.unlock()
	if had != null:
		return had
	var out := _made(size, clang, dull, tone, r)
	_lock.lock()
	if _held.size() >= HELD:
		_held.erase(_held.keys()[0])
	_held[key] = out
	_lock.unlock()
	return out


## The pitch a bell [param size] big is heard at (Hz): its prime, between recipe [param r]'s `prime` smallest and largest.
static func prime(size: float, r: Dictionary) -> float:
	return float(r["prime"][0]) * pow(float(r["prime"][1]) / float(r["prime"][0]), clampf(size, 0.0, 1.0))


static func _made(size: float, clang: float, dull: float, tone: float, r: Dictionary) -> PackedFloat32Array:
	var f0 := prime(size, r) * tone
	var ring := lerpf(float(r["ring"][0]), float(r["ring"][1]), size)
	var n := ceili(ring * 6.9 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var sum := 0.0
	for p: Dictionary in r["partials"]:
		sum += float(p["amp"]) * (clang if bool(p.get("struck", false)) else 1.0)
	var longest := 0
	var which := 0
	for p: Dictionary in r["partials"]:
		which += 1
		var f := f0 * float(p["ratio"])
		if f > RATE * 0.42:
			continue
		var amp := float(p["amp"]) / maxf(sum, 0.001) * (clang if bool(p.get("struck", false)) else 1.0)
		# (the air takes the top, the farther off the more)
		amp /= 1.0 + pow(f / dull, 2.0)
		if amp < SILENT:
			continue
		var decay := ring * float(p["decay"])
		var len := mini(n, ceili(decay * log(amp / SILENT) * RATE))
		longest = maxi(longest, len)
		var fall := exp(-1.0 / (decay * RATE))
		var w := TAU * f / RATE
		var cw := cos(w)
		var sw := sin(w)
		var ph := 2.399963 * float(which)
		var x := cos(ph)
		var y := sin(ph)
		var split := PI * float(p.get("beat", 0.0)) / RATE
		var a := amp
		var i := 0
		while i < len:
			var beat := 0.62 + 0.38 * cos(split * 2.0 * float(i)) if split > 0.0 else 1.0
			var next := 0.62 + 0.38 * cos(split * 2.0 * float(i + STEP)) if split > 0.0 else 1.0
			var db := (next - beat) / float(STEP)
			for _k in mini(STEP, len - i):
				out[i] += y * a * beat
				var nx := x * cw - y * sw
				y = x * sw + y * cw
				x = nx
				a *= fall
				beat += db
				i += 1
	out.resize(longest)
	# (a clapper's blow is quick and never a click)
	var rise := int(float(r["attack"]) * RATE)
	for i in mini(rise, longest):
		out[i] *= float(i) / float(rise)
	return out
