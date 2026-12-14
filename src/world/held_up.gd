extends RefCounted
class_name HeldUp

## HeldUp - a flat thing held up to a camera by an unseen hand, as a row of `data/holds/` ([constant SCHEMA]) says: where it
## floats in the camera's frame and how it sways there ([method held]); when it is turned over to look at its back and how far it
## is turned then ([method looks], [method turned]: over and held, then back the way it came, or once in a while on round in a
## twirl that winds down on its face); and, for one that came up upside down, when the hand turns it the right way up ([method
## righted]).
##
## What is drawn of a thing - its looks, its righting, its own lean - follows from the show's number and which thing it is, so a
## pose is the same whenever it is asked. A thing's face is on its under side (-y), its width along x and its top at -z; held, its
## face is to the camera.
##
## Pure, any thread. Test: tests/world/held_up_unit.gd.

const WAVES := {"type": "record", "default": {}, "fields": {
	"lean": {"type": "pair", "default": [0.0, 0.0], "blurb": "Where it rests, between these by its own number..."},
	"own": {"type": "number", "min": 0.0, "max": 100.0, "default": 1.0, "blurb": "...taken this many times round."},
	"waves": {"type": "list", "default": [], "blurb": "How it drifts about that.", "of": {"type": "record", "fields": {
		"by": {"type": "number", "min": -90.0, "max": 90.0, "required": true, "blurb": "How far."},
		"rate": {"type": "number", "min": 0.0, "max": 60.0, "required": true, "blurb": "How fast (radians a second)."},
		"own": {"type": "number", "min": 0.0, "max": 100.0, "default": 0.0,
			"blurb": "Where in it each begins, by its own number (radians)."},
		"from": {"type": "number", "min": -100.0, "max": 100.0, "default": 0.0, "blurb": "Where all begin (radians)."}}}}}}
const SECS := {"type": "pair", "min": 0.0, "max": 600.0, "default": [1.0, 1.0]}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is held."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"at": {"type": "pair", "default": [0.0, 0.0],
		"blurb": "Where it floats, right and up of the middle of the picture (meters)."},
	"off": {"type": "number", "min": 0.01, "max": 10.0, "required": true, "blurb": "How far from the camera (meters)."},
	"alone": {"type": "record", "default": {}, "blurb": "Held with nothing beside it.", "fields": {
		"at": {"type": "pair", "default": [0.0, 0.0], "blurb": "Where it floats then (meters)."},
		"off": {"type": "number", "min": 0.01, "max": 10.0, "default": 0.2, "blurb": "How far from the camera (meters)."},
		"yaw": {"type": "fraction", "default": 1.0, "blurb": "How much of its turning is left: squarer to the lens."}}},
	"sway": {"type": "record", "default": {},
		"blurb": "How it moves in the hand: yaw, roll and tilt in degrees, aside and up in meters.", "fields": {
		"yaw": WAVES, "roll": WAVES, "tilt": WAVES, "aside": WAVES, "up": WAVES}},
	"looks": {"type": "record", "default": {},
		"blurb": "Turned over to its back, now and then: how long it takes to go over, and how long it is held, mostly briefly.",
		"fields": {
		"chance": {"type": "fraction", "default": 0.0, "blurb": "How often one is at all."},
		"again": {"type": "fraction", "default": 0.0, "blurb": "How often another look follows one."},
		"first": {"type": "pair", "min": 0.0, "max": 600.0, "default": [5.0, 9.0],
			"blurb": "The first, after it is up (seconds)."},
		"gap": {"type": "pair", "min": 0.0, "max": 600.0, "default": [25.0, 45.0], "blurb": "Between two (seconds)."},
		"turn": SECS, "hold": SECS,
		"clear": {"type": "number", "min": 0.0, "max": 60.0, "default": 1.0,
			"blurb": "Done this long before it goes down (seconds)."}}},
	"twirl": {"type": "record", "default": {}, "blurb": "A look that ends on round, once a thing at most.", "fields": {
		"chance": {"type": "fraction", "default": 0.0, "blurb": "How many looks do."},
		"hold": SECS, "secs": SECS,
		"round": {"type": "count", "default": 5, "blurb": "How many half turns on from its back: odd, so it ends on its face."},
		"winds_down": {"type": "number", "min": 0.1, "max": 4.0, "default": 1.0,
			"blurb": "Under 1 it starts quick and winds down."}}},
	"read": {"type": "record", "default": {}, "blurb": "One with words on its back, turned over to be read every time.",
		"fields": {
		"after": SECS, "hold": SECS,
		"soon": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.4,
			"blurb": "After this when it is held only briefly (seconds)."},
		"least": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.5, "blurb": "Never for less than this (seconds)."}}},
	"righted": {"type": "record", "default": {}, "blurb": "Turned the right way up in its own plane.", "fields": {
		"after": SECS, "turn": SECS,
		"clear": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.3,
			"blurb": "Done this long before it goes down (seconds)."}}}}}


## One look at its back, beginning `at` (show time): over in `turn`, held `hold`, then back in `back` or on round in `twirl`.
class Look extends RefCounted:
	var at := 0.0
	var way := 1.0
	var turn := 0.0
	var hold := 0.0
	var twirl := 0.0
	var back := 0.0
	var half_turns := 0
	var winds := 1.0

	func secs() -> float:
		return turn + hold + twirl + back

	## How far it is turned (radians) [param v] seconds in: half a turn shows its back.
	func angle(v: float) -> float:
		if v < turn:
			return way * PI * smoothstep(0.0, 1.0, v / turn)
		if v < turn + hold:
			return way * PI
		if twirl > 0.0:
			return way * (PI + float(half_turns) * PI
				* smoothstep(0.0, 1.0, pow(clampf((v - turn - hold) / twirl, 0.0, 1.0), winds)))
		return way * PI * (1.0 - smoothstep(0.0, 1.0, (v - turn - hold) / back))


## A half turn in its own plane, beginning `at`, `way` 1 or -1.
class Righting extends RefCounted:
	var at := 0.0
	var turn := 1.0
	var way := 1.0

	func done() -> float:
		return at + turn

	## How far it is from the way it is read (radians): half a turn until it begins, a whole one as it ends.
	func spin(t: float) -> float:
		return PI + way * PI * smoothstep(0.0, 1.0, clampf((t - at) / turn, 0.0, 1.0))


## One way it moves in the hand, its numbers typed.
class Sway extends RefCounted:
	var lean := Vector2.ZERO
	var own := 1.0
	var waves: Array[PackedFloat64Array] = []

	static func of(row: Dictionary, scale: float) -> Sway:
		var out := Sway.new()
		out.lean = Vector2(float(row["lean"][0]), float(row["lean"][1])) * scale
		out.own = float(row["own"])
		for w: Dictionary in row["waves"]:
			out.waves.append(PackedFloat64Array([float(w["by"]) * scale, float(w["rate"]), float(w["own"]), float(w["from"])]))
		return out

	func now(t: float, mine: float) -> float:
		var at := lerpf(lean.x, lean.y, fmod(mine * own, 1.0) if own != 1.0 else mine)
		for w in waves:
			at += sin(t * w[1] + mine * w[2] + w[3]) * w[0]
		return at


var row := {}
var _at := Vector3.ZERO
var _alone := Vector3.ZERO
var _alone_yaw := 1.0
var _yaw: Sway
var _roll: Sway
var _tilt: Sway
var _aside: Sway
var _up: Sway

static var _made := {}


func _init(of_row: Dictionary) -> void:
	row = Schema.whole(of_row, SCHEMA)
	_at = Vector3(float(row["at"][0]), float(row["at"][1]), -float(row["off"]))
	var alone: Dictionary = row["alone"]
	_alone = Vector3(float(alone["at"][0]), float(alone["at"][1]), -float(alone["off"]))
	_alone_yaw = float(alone["yaw"])
	var sway: Dictionary = row["sway"]
	_yaw = Sway.of(sway["yaw"], PI / 180.0)
	_roll = Sway.of(sway["roll"], PI / 180.0)
	_tilt = Sway.of(sway["tilt"], PI / 180.0)
	_aside = Sway.of(sway["aside"], 1.0)
	_up = Sway.of(sway["up"], 1.0)


static func of(key: String) -> HeldUp:
	if not _made.has(key):
		_made[key] = HeldUp.new(Data.read("holds", key))
	return _made[key]


## Held up to the camera at [param eye] at [param t]: thing [param k] of the show numbered [param seed], [param turned] over
## ([method turned]) and [param spun] in its own plane ([method Righting.spin]); [param alone]: with nothing beside it.
func held(eye: Transform3D, seed: int, k: int, t: float, alone := false, turned := 0.0, spun := 0.0) -> Transform3D:
	var c := eye.basis
	var mine := float(hash([seed, k]) & 0xFF) / 255.0
	var b := Basis(-c.x, -c.z, -c.y)
	b = Basis(c.y, _yaw.now(t, mine) * (_alone_yaw if alone else 1.0) + turned) * Basis(c.x, _tilt.now(t, mine)) \
		* Basis(c.z, _roll.now(t, mine)) * b
	if spun != 0.0:
		b = Basis(c.z, spun) * b
	return Transform3D(b, eye * ((_alone if alone else _at) + Vector3(_aside.now(t, mine), _up.now(t, mine), 0.0)))


## How far it is turned over at [param t], in one of [param looks]: 0 face on, half a turn showing its back.
static func turned(looks: Array[Look], t: float) -> float:
	for l in looks:
		if t < l.at:
			return 0.0
		if t - l.at < l.secs():
			return l.angle(t - l.at)
	return 0.0


## Every look at thing [param k]'s back while it is held, from [param up_at] to [param until] (INF: never put down), in order:
## none for most. [param reads]: there are words on its back. [param twirled]: it twirls this time, somewhere while it is held, or
## not at all where no twirl fits.
func looks(seed: int, k: int, up_at: float, until: float, reads := false, twirled := false) -> Array[Look]:
	var out: Array[Look] = []
	if up_at == INF:
		return out
	var of: Dictionary = row["looks"]
	var clear := float(of["clear"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, k, "turn"])
	var at := 0.0
	if reads:
		var first := _read_look(seed, k, up_at, until - clear)
		if first == null:
			return out
		out.append(first)
		if rng.randf() > float(of["again"]) and not twirled:
			return out
		at = first.at + first.secs() + _between(rng, of["gap"])
	else:
		if rng.randf() > float(of["chance"]) and not twirled:
			return out
		at = up_at + _between(rng, of["first"])
	var spun := false
	for i in 64:
		var look := look_of(rng, not spun, twirled)
		spun = spun or look.twirl > 0.0
		if twirled and look.twirl > 0.0 and at + look.secs() > until - clear:
			at = maxf(up_at + 1.5, until - clear - look.secs())
		if at + look.secs() > until - clear:
			return out
		look.at = at
		out.append(look)
		if rng.randf() > float(of["again"]):
			return out
		at += look.secs() + _between(rng, of["gap"])
	return out


## The look at a back with words on it, done by [param by]: a while after it is up, or at once where it is not held long enough
## for that; null where there is no time to read any.
func _read_look(seed: int, k: int, up_at: float, by: float) -> Look:
	var read: Dictionary = row["read"]
	var turns: Array = row["looks"]["turn"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, k, "back"])
	var out := Look.new()
	out.turn = _between(rng, turns)
	out.way = 1.0 if rng.randf() < 0.5 else -1.0
	out.hold = _between(rng, read["hold"])
	out.back = _between(rng, turns)
	out.at = up_at + _between(rng, read["after"])
	if out.at + out.secs() > by:
		out.at = up_at + float(read["soon"])
		out.hold = maxf(by - out.at - out.turn - out.back, 0.0)
		if out.hold <= float(read["least"]):
			return null
	return out


## One look drawn: [param may_twirl] says whether it may end in a twirl, [param must] that it does.
func look_of(rng: RandomNumberGenerator, may_twirl := true, must := false) -> Look:
	var of: Dictionary = row["looks"]
	var twirl: Dictionary = row["twirl"]
	var out := Look.new()
	out.way = 1.0 if rng.randf() < 0.5 else -1.0
	out.turn = _between(rng, of["turn"])
	if (rng.randf() < float(twirl["chance"]) or must) and may_twirl:
		out.hold = _between(rng, twirl["hold"])
		out.twirl = _between(rng, twirl["secs"])
		out.half_turns = int(twirl["round"])
		out.winds = float(twirl["winds_down"])
	else:
		out.hold = exp(rng.randf_range(log(float(of["hold"][0])), log(float(of["hold"][1]))))
		out.back = _between(rng, of["turn"])
	return out


## The least time a thing must be held for a twirl to fit in (seconds).
func twirl_room() -> float:
	return float(row["looks"]["clear"]) + float(row["twirl"]["hold"][0]) + float(row["looks"]["turn"][0]) \
		+ float(row["twirl"]["secs"][1])


## When thing [param k], coming up upside down from [param start], up at [param up_at] and put down at [param until], is turned
## the right way up: a moment after it is up - sooner where it is held briefly - or as it comes up ([param at_once]).
func righted(seed: int, k: int, start: float, up_at: float, until: float, at_once := false) -> Righting:
	var of: Dictionary = row["righted"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, k, "righted"])
	var out := Righting.new()
	out.turn = _between(rng, of["turn"])
	var after := _between(rng, of["after"])
	out.way = 1.0 if rng.randf() < 0.5 else -1.0
	var rising := up_at - out.turn
	out.at = maxf(minf(rising if at_once else up_at + after, maxf(until - out.turn - float(of["clear"]), rising)), start)
	return out


static func _between(rng: RandomNumberGenerator, pair: Array) -> float:
	return rng.randf_range(float(pair[0]), float(pair[1]))
