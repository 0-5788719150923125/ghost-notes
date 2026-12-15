extends "res://tests/unit_case.gd"

## The test of the synth kit the one synthesizer rings its sounds with ([SynthVoices]; [Synth], playing the table's and the desk's
## sound sets), with no renderer.
##
##   a unit of tests/audio/audio_units_check.gd (`-- --only=synth_voices_unit`)
##
## - Each set plays what it played before the kit and the recipes, sample for sample: fixed inputs - the table's thuds, rings,
##   plastic, a hit, a crunch and bubbles; its scrape and a boil's hiss under bubbles; thirty things set down at once, past its
##   caps - and the desk's one-shots and bell, its storms and a stretch unpowered, the jet, fifty one-shots at once past
##   its caps, and a show begun at 2.5 s (its noise seeded there) - hash (SHA-256 of the float32 frames) to [constant
##   GOLDEN], taken from the renderers before the kit (the scrape's since each bed draws its own noise, a step at a time).
##   The controls: the crowded inputs rung with the other renderer's caps, and the scrape with another seed, hash otherwise.
## - The kit holds its caps: past them a sine or a burst is not begun (the control: under larger caps it is).
## - A seed is a sound: two kits of one seed make the same noise and the same burst, sample for sample (the control: another
##   seed, another sound); [method SynthVoices.reset] silences it and leaves the noise where it is.
## - Where a sound is heard is the renderer's pan law: a kit's ears are its callable's, and the equal-power law is even in
##   the middle, louder to the side a thing is on, and never further than its most (the control: the other side).

## Each fixed input's hash (the first 16 hex digits of the SHA-256 of its frames), and its RMS and peak - what a mismatch
## is told against.
const GOLDEN := {
	"work_struck": ["ce8054dd223baa1b", 0.005623262, 0.052909635],
	"work_scrape": ["ca8bb78e0ccf4719", 0.005594239, 0.034051046],
	"work_crowded": ["8dfd34e7eacb07f9", 0.013859384, 0.119999997],
	"desk_shots": ["576b30eb1483f216", 0.009265781, 0.061769269],
	"desk_storms": ["86b076270c426617", 0.004718727, 0.053189296],
	"desk_jet": ["1879b92251102fad", 0.021179882, 0.101355836],
	"desk_crowded": ["fecdc88ece4bda12", 0.054291292, 0.170000002],
	"desk_restarted": ["3e9e9e99b5737703", 0.008962000, 0.035140261],
}

var _fails := 0


## A desk with nothing but a sound plan.
class Plan extends RefCounted:
	var plan: Array = []

	func sound_plan() -> Array:
		return plan

	func sound_rev() -> int:
		return 1


func _init() -> void:
	_golden()
	_caps()
	_seeded()
	_panned()
	print("synth_voices_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


# --- what each renderer makes ------------------------------------------------------------------------------------------

func _golden() -> void:
	var made := {
		"work_struck": _work_struck(_table()),
		"work_scrape": _work_scrape(_table()),
		"work_crowded": _work_crowded(_table()),
		"desk_shots": _desk(_desk_shots(), 4.0),
		"desk_storms": _desk(_desk_storms(), 7.5),
		"desk_jet": _desk([{"t": 0.0, "t1": 19.0, "kind": "jet"}], 8.0),
		"desk_crowded": _desk(_desk_crowded(), 1.0),
		"desk_restarted": _desk(_desk_shots(), 1.5, 2.5),
	}
	for key: Variant in GOLDEN:
		var buf: PackedVector2Array = made[key]
		var want: Array = GOLDEN[key]
		var got := _hash(buf)
		var near := absf(_rms(buf) - float(want[1])) < 1e-8 and absf(_peak(buf) - float(want[2])) < 1e-8
		_ok(got == String(want[0]), "%s hashes to %s, not %s (RMS %.9f, peak %.9f: %s)"
			% [key, got, String(want[0]), _rms(buf), _peak(buf),
			"the same level - this build's float math?" if near else "another sound"])
	# ...the controls: the crowded inputs rung with the other renderer's caps, the scrape with another seed
	var ws := _table()
	ws.kit = SynthVoices.new(22050, _n("dispatch", "voices"), _n("dispatch", "bursts"), _n("table", "seed"), _table_ears)
	_ok(_hash(_work_crowded(ws)) != String(GOLDEN["work_crowded"][0]),
		"the control: the table's crowded input rung with the desk's caps hashes alike")
	ws = _table()
	ws.kit = SynthVoices.new(22050, _n("table", "voices"), _n("table", "bursts"), _n("table", "seed") + 1, _table_ears)
	_ok(_hash(_work_scrape(ws)) != String(GOLDEN["work_scrape"][0]), "the control: the scrape with another seed hashes alike")
	_ok(_hash(_desk(_desk_crowded(), 1.0, 0.0, _n("table", "voices"), _n("table", "bursts")))
		!= String(GOLDEN["desk_crowded"][0]),
		"the control: the desk's crowded input rung with the table's caps hashes alike")


## The table's sound set on the synthesizer, with nothing to look at.
static func _table() -> Synth:
	return Synth.new("table", null, BuiltTop.ORIGIN.x)


## A sound set's number, whole.
static func _n(set_key: String, name: String) -> int:
	return int(Synth.number(set_key, name))


## The table's pan law, as a renderer hands it.
static func _table_ears(at: Vector3) -> Vector2:
	return WorkSounds._ears(at)


static func _hash(buf: PackedVector2Array) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(buf.to_byte_array())
	return h.finish().hex_encode().left(16)


static func _rms(buf: PackedVector2Array) -> float:
	var e := 0.0
	for v in buf:
		e += v.x * v.x + v.y * v.y
	return sqrt(e / maxf(2.0 * buf.size(), 1.0))


static func _peak(buf: PackedVector2Array) -> float:
	var m := 0.0
	for v in buf:
		m = maxf(m, maxf(absf(v.x), absf(v.y)))
	return m


## A place [param x_cm] across the table from its middle.
static func _at(x_cm: float) -> Vector3:
	return Vector3(BuiltTop.ORIGIN.x + x_cm * 0.01, 0.0, BuiltTop.ORIGIN.y)


## [param ws]'s next [param n] samples from what goes on and [param spawns] (`[[sample, recipe, fields]]`, in order), a step at
## a time as [method Synth.render] makes them.
static func _work_render(ws: Synth, n: int, spawns: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	var i := 0
	var si := 0
	while i < n:
		var m := mini(256, n - i)
		var step: Array = []
		while si < spawns.size() and int(spawns[si][0]) < i + m:
			step.append([int(spawns[si][0]) - i, spawns[si][1], spawns[si][2]])
			si += 1
		ws._run(out, i, m, 0.0, step)
		i += m
	return out


static func _work_struck(ws: Synth) -> PackedVector2Array:
	return _work_render(ws, 22050, [
		[0, "set_down", {"mass": 0.4, "size": 0.08, "kind": "glass", "at": _at(20)}],
		[2500, "set_down", {"mass": 2.5, "size": 0.2, "kind": "metal", "at": _at(-30)}],
		[5000, "set_down", {"mass": 0.6, "size": 0.1, "kind": "wood", "at": _at(0)}],
		[7000, "click", {"kind": "click", "strength": 1.0, "size": 0.02, "at": _at(10)}],
		[8000, "scuff", {"kind": "scuff", "strength": 0.7, "size": 0.03, "at": _at(-10)}],
		[9000, "hit", {"kind": "hit", "strength": 0.9, "weight": 1.2, "against": "metal", "size": 0.02, "at": _at(5)}],
		[11000, "crunch", {"big": 0.8, "ears": WorkSounds._ears(_at(-5)), "f": 1200.0}],
		[13000, "bubble", {"f": 1500.0, "amp": 0.006, "ears": WorkSounds._ears(_at(15)), "life": 0.02}],
		[14000, "bubble", {"f": 900.0, "amp": 0.004, "ears": WorkSounds._ears(_at(-15))}]])


static func _work_scrape(ws: Synth) -> PackedVector2Array:
	ws.hold("scrape", {"kind": "stone", "size": 0.12, "want": WorkSounds.GRIND, "speed": 0.1, "ears": WorkSounds._ears(_at(-8))})
	ws.hold("hiss", {"want": WorkSounds.SIMMER * 2.0, "ears": WorkSounds._ears(_at(12))})
	var spawns: Array = []
	for k in 14:
		spawns.append([700 + k * 1500, "bubble", {"f": 1100.0 + 90.0 * k, "amp": 0.004, "ears": WorkSounds._ears(_at(12))}])
	return _work_render(ws, 22050, spawns)


static func _work_crowded(ws: Synth) -> PackedVector2Array:
	var spawns: Array = []
	for k in 15:
		spawns.append([64, "set_down", {"mass": 0.5, "size": 0.06 + 0.01 * k, "kind": "glass", "at": _at(-20 + 3 * k)}])
	for k in 15:
		spawns.append([128, "set_down", {"mass": 1.5, "size": 0.1 + 0.01 * k, "kind": "metal", "at": _at(20 - 3 * k)}])
	return _work_render(ws, 11025, spawns)


## [param plan] played from [param from] for [param secs] - rung with [param voices] and [param bursts] at most where they are
## given.
static func _desk(plan: Array, secs: float, from := 0.0, voices := -1, bursts := -1) -> PackedVector2Array:
	var p := Plan.new()
	p.plan = plan
	var s := Synth.new("dispatch", p)
	if voices > 0:
		s.kit = SynthVoices.new(22050, voices, bursts, _n("dispatch", "seed"), s.ears)
	s.restart(from)
	var out := PackedVector2Array()
	var n := int(secs * 22050)
	while out.size() < n:
		out.append_array(s.render(mini(4096, n - out.size())))
	return out


static func _desk_shots() -> Array:
	var plan: Array = []
	var k := 0.1
	var i := 0
	for what: Variant in ["flip", "snap", "lay", "key", "space", "enter", "dtmf", "chime", "pad", "sent", "ping", "echo", "tick",
		"alarm",
		"alarm_hi",
			"toggle", "thud", "lift", "crt", "breaker", "power_on", "click", "detent", "lamp", "tear", "key", "key"]:
		plan.append({"t": k, "what": what, "digit": i % 10, "at": Vector3(-0.6 + 0.1 * float(i % 12), 0.76, 0.0)})
		k += 0.12
		i += 1
	plan.append({"t": k, "t1": k + 0.2, "kind": "bell", "ears": Vector2(0.6, 0.8)})
	return plan


static func _desk_storms() -> Array:
	return [{"t": 0.0, "t1": 3.0, "kind": "static", "storm": "popcorn", "seed": 11},
		{"t": 3.0, "t1": 6.0, "kind": "static", "storm": "surf", "seed": 5, "under": [[1.0, 2.0]]},
		{"t": 6.0, "t1": 7.0, "kind": "unpowered"}]


static func _desk_crowded() -> Array:
	var plan: Array = []
	for k in 20:
		plan.append({"t": 0.05, "what": "flip", "at": Vector3(-0.5 + 0.05 * k, 0.76, 0.0)})
	for k in 30:
		plan.append({"t": 0.05, "what": "chime", "at": Vector3(0.5 - 0.03 * k, 0.76, 0.0)})
	return plan


# --- the kit -----------------------------------------------------------------------------------------------------------

static func _middle(_where: Vector3) -> Vector2:
	return Vector2(0.7071, 0.7071)


func _caps() -> void:
	var kept := {}
	for caps: Variant in [Vector2i(2, 1), Vector2i(3, 2)]:
		var kit := SynthVoices.new(22050, caps.x, caps.y, 5, _middle)
		for k in 3:
			kit.sine(440.0 * (k + 1), 0.5, 0.1, Vector2(0.7, 0.7))
		for k in 2:
			kit.burst(1000.0 * (k + 1), 1.0, 0.5, 0.1, Vector2(0.7, 0.7))
		kept[caps] = Vector2i(kit.nv, kit.nb)
	_ok(kept[Vector2i(2, 1)] == Vector2i(2, 1), "under caps of 2 sines and 1 burst, %s are sounding (3 sines and 2 bursts begun)"
		% str(kept[Vector2i(2, 1)]))
	_ok(kept[Vector2i(3, 2)] == Vector2i(3, 2), "the control: under caps of 3 and 2, %s are sounding" % str(kept[Vector2i(3, 2)]))


## [param n] samples of a kit seeded [param seed_value] ringing one burst and one sine: `[the left ear, its noise after]`.
func _rung(seed_value: int, n: int) -> Array:
	var kit := SynthVoices.new(22050, 4, 4, seed_value, _middle)
	kit.burst(1800.0, 0.9, 0.05, 0.05, Vector2(0.6, 0.8))
	kit.sine(660.0, 0.05, 0.02, Vector2(0.8, 0.6))
	var out := PackedFloat32Array()
	for k in n:
		kit.mix()
		out.append(kit.left)
	return [out, kit.noise()]


func _seeded() -> void:
	var a := _rung(7, 2000)
	var b := _rung(7, 2000)
	var c := _rung(8, 2000)
	_ok(a[0] == b[0] and float(a[1]) == float(b[1]), "two kits of one seed rang otherwise")
	_ok(a[0] != c[0] and float(a[1]) != float(c[1]), "the control: a kit of another seed rang the same")
	# ...silenced, the noise goes on where it was
	var kit := SynthVoices.new(22050, 4, 4, 7, _middle)
	var fresh := SynthVoices.new(22050, 4, 4, 7, _middle)
	kit.burst(1800.0, 0.9, 0.05, 0.05, Vector2(0.6, 0.8))
	kit.mix()
	kit.reset()
	kit.mix()
	fresh.noise()
	_ok(kit.nv == 0 and kit.nb == 0 and kit.left == 0.0 and kit.noise() == fresh.noise(),
		"reset left something sounding, or moved the noise")


func _panned() -> void:
	var kit := SynthVoices.new(22050, 1, 1, 1, func(at: Vector3) -> Vector2: return Vector2(at.x, at.z))
	_ok(kit.ears(Vector3(0.25, 9.0, 0.5)) == Vector2(0.25, 0.5), "a kit's ears are not its pan law's")
	var mid := SynthVoices.equal_power(0.0, 1.0, 0.7)
	var right := SynthVoices.equal_power(5.0, 1.0, 0.7)
	var left := SynthVoices.equal_power(-0.5, 1.0, 0.7)
	_ok(is_equal_approx(mid.x, mid.y) and is_equal_approx(mid.length(), 1.0), "the middle is not heard evenly at equal power: %s"
		% str(mid))
	_ok(right.y > right.x and right.is_equal_approx(Vector2(cos(1.7 * PI * 0.25), sin(1.7 * PI * 0.25))),
		"far to the right is not heard 0.7 of the way right: %s" % str(right))
	_ok(left.x > left.y, "the control: to the left is heard louder on the right: %s" % str(left))
	_ok(WorkSounds._ears(_at(0)).is_equal_approx(mid) and Synth.ears_in("dispatch", Vector3.ZERO).is_equal_approx(mid),
		"the table's middle or the chair's straight ahead is not heard evenly")
