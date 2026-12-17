class_name Chorus

## Chorus - when a voice of a corpus speaks, on the show's clock, for as long as the show runs. Pure and seeded: the same lines,
## the same way of speaking ([constant ACT]) and seed give the same lines at the same moments, and any window of the clock is
## drawn alone (a moment is worked out from its own slot, never by walking from the start), so windows side by side join exactly.
##
## The clock is cut into slots `every` seconds long. Each slot may begin a TURN at a moment drawn within its middle ([constant
## SWAY] of a slot either side): it does as often as the voice is ACTIVE there - its drive (a slow wander of its own, -1 to 1,
## swinging over `mood` seconds) through its activation ([constant ACTS]), so a voice may talk steadily, in spells, or once in a
## long while. A turn is a few lines one after another (`burst` on the whole, `gap` seconds between them), ending before the
## voice's next slot; a slot a turn before it runs into keeps quiet (as drawn, whether or not that one spoke), so a voice never
## talks over itself. The lines are said in shuffled rounds: every line once before any comes again, and never the same line twice
## running across a round's turn (exactly so for a voice that speaks at every slot, a line at a time). Each line said also draws
## `who`, for whoever plays it to choose where it is heard.
##
## Use: [method turns] for a window; [method drive] and [method active] are a voice's activity; [method round_of] is a round's
## order. Test: tests/audio/chorus_unit.gd.

## How far a turn's moment strays from its slot's middle, a share of the slot either side.
const SWAY := 0.4
## The most lines one turn says.
const BURST_MOST := 6
## How a voice's drive becomes how often it speaks, each with what it does with `sharp` and `thresh`.
const ACTS := {
	"steady": "speaks at every slot, whatever its drive",
	"sigmoid": "a smooth switch: mostly quiet below `thresh` and mostly speaking above it, `sharp` how sudden the change",
	"relu": "quiet below `thresh`, then more and more often above it, `sharp` how fast it climbs",
	"step": "speaks at every slot while its drive is above `thresh`, and not at all below it: talk in spells",
	"spike": "only near the very peaks of its drive, `sharp` how narrow: a rare remark",
}
## How a voice speaks: each field, its least, its most and what it is where left out.
const ACT := {
	"every": [1.0, 600.0, 8.0], "burst": [1.0, 6.0, 1.0], "gap": [0.0, 6.0, 0.6],
	"sharp": [0.25, 24.0, 4.0], "thresh": [-1.0, 1.0, 0.0], "mood": [4.0, 1200.0, 60.0],
}


## A line said: when (seconds on the show's clock), which (an index into the voice's lines) and a draw for where.
class Said:
	extends RefCounted
	var at := 0.0
	var line := 0
	var who := 0

	func _init(p_at: float, p_line: int, p_who: int) -> void:
		at = p_at
		line = p_line
		who = p_who


## [param act] with every field of [constant ACT] held to its range, the ones left out at their defaults, and `act` one of
## [constant ACTS] ("steady" where it names none).
static func act_of(act: Dictionary) -> Dictionary:
	var out := {"act": String(act.get("act", "steady")) if ACTS.has(String(act.get("act", "steady"))) else "steady"}
	for k: String in ACT:
		var span: Array = ACT[k]
		var v: Variant = act.get(k)
		out[k] = clampf(float(v), float(span[0]), float(span[1])) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else float(span[2])
	return out


## The lines a voice of lines [param lengths] long (seconds each) says from [param from] up to (not at) [param to] seconds,
## speaking as [param act] says ([method act_of]), drawn with [param seed]: in the order they are said. None for no lines.
static func turns(act: Dictionary, lengths: PackedFloat32Array, seed: int, from: float, to: float) -> Array[Said]:
	var out: Array[Said] = []
	var lines := lengths.size()
	if lines <= 0 or to <= from:
		return out
	var a := act_of(act)
	var every := float(a["every"])
	var longest := 0.0
	for x in lengths:
		longest = maxf(longest, x)
	# A turn ends by its first line or by the next slot's moment, so one begun `back` slots before a slot is over by then: the
	# turns before a slot that may still be talking are a few, the same whichever window asks.
	var back := ceili((longest + every * (1.0 + 2.0 * SWAY)) / every + 2.0 * SWAY)
	var first := maxi(0, floori((from - longest) / every) - back)
	var last := ceili(to / every) + 1
	var rounds := {}
	var drawn := {}
	for k in range(first, last + 1):
		var turn := _drawn_turn(a, lengths, seed, k, rounds, drawn)
		if turn.is_empty():
			continue
		# a turn before it still talking where this one would begin: this one keeps quiet
		var quiet := false
		for j in range(maxi(0, k - back), k):
			var was := _drawn_turn(a, lengths, seed, j, rounds, drawn)
			if not was.is_empty() and _end_of(was, lengths) > (turn[0] as Said).at:
				quiet = true
				break
		if quiet:
			continue
		for s: Said in turn:
			if s.at >= from and s.at < to:
				out.append(s)
	return out


static func _drawn_turn(a: Dictionary, lengths: PackedFloat32Array, seed: int, k: int, rounds: Dictionary,
	drawn: Dictionary) -> Array:
	if not drawn.has(k):
		drawn[k] = _turn(a, lengths, seed, k, rounds)
	return drawn[k]


static func _end_of(turn: Array, lengths: PackedFloat32Array) -> float:
	var s: Said = turn[turn.size() - 1]
	return s.at + lengths[s.line]


## Slot [param k]'s turn as [param a] speaks: its lines, [] where it says none. [param rounds] keeps each round's order drawn.
static func _turn(a: Dictionary, lengths: PackedFloat32Array, seed: int, k: int, rounds: Dictionary) -> Array:
	var every := float(a["every"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "chorus", k])
	var at := (float(k) + 0.5 + rng.randf_range(-SWAY, SWAY)) * every
	var who := rng.randi()
	if rng.randf() >= active(a, drive(seed, float(a["mood"]), at)):
		return []
	# how many lines: a geometric draw round `burst`, cut to what ends before the next slot's moment
	var burst := float(a["burst"])
	var n := 1
	var go_on := 1.0 - 1.0 / burst
	while n < BURST_MOST and rng.randf() < go_on:
		n += 1
	var next := RandomNumberGenerator.new()
	next.seed = hash([seed, "chorus", k + 1])
	var next_at := (float(k + 1) + 0.5 + next.randf_range(-SWAY, SWAY)) * every
	var lines := lengths.size()
	var per := BURST_MOST if burst > 1.0 else 1
	var out: Array = []
	var t := at
	for j in n:
		var c := k * per + j
		var r := c / lines
		if not rounds.has(r):
			rounds[r] = round_of(lines, seed, r)
		var line: int = (rounds[r] as PackedInt32Array)[c % lines]
		if j > 0 and t + lengths[line] > next_at:
			break
		out.append(Said.new(t, line, who if j == 0 else rng.randi()))
		t += lengths[line] + float(a["gap"]) * rng.randf_range(0.5, 1.5)
	return out


## How eager a voice is at [param t] seconds, -1 to 1: a slow wander of its own ([param seed]), swinging over about [param mood]
## seconds - two layers of smoothed draws, the second three times quicker and a third as deep.
static func drive(seed: int, mood: float, t: float) -> float:
	var slow := _wander(seed, "drive", t / maxf(mood, 0.001))
	var quick := _wander(seed, "drive quick", t * 3.0 / maxf(mood, 0.001))
	return clampf(0.78 * slow + 0.32 * quick, -1.0, 1.0)


static func _wander(seed: int, salt: String, x: float) -> float:
	var i := floori(x)
	var f := x - float(i)
	var u := f * f * (3.0 - 2.0 * f)
	return lerpf(_point(seed, salt, i), _point(seed, salt, i + 1), u)


static func _point(seed: int, salt: String, i: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, salt, i])
	return rng.randf_range(-1.0, 1.0)


## How likely a voice speaking as [param a] ([method act_of]) is to begin a turn at a slot where its drive is [param d], 0 to 1.
static func active(a: Dictionary, d: float) -> float:
	var sharp := float(a["sharp"])
	var thresh := float(a["thresh"])
	match String(a["act"]):
		"sigmoid":
			return 1.0 / (1.0 + exp(-sharp * (d - thresh)))
		"relu":
			return clampf(sharp * 0.25 * (d - thresh), 0.0, 1.0)
		"step":
			return 1.0 if d > thresh else 0.0
		"spike":
			return exp(-sharp * maxf(0.0, 1.0 - d))
	return 1.0


## The order round [param r] says a corpus of [param lines] lines in: each line once, shuffled with [param seed], its first
## never the line the round before ended on.
static func round_of(lines: int, seed: int, r: int) -> PackedInt32Array:
	var order := _shuffled(lines, seed, r)
	if r > 0 and lines > 1:
		var before := _shuffled(lines, seed, r - 1)
		if order[0] == before[lines - 1]:
			var held := order[0]
			order[0] = order[1]
			order[1] = held
	return order


static func _shuffled(lines: int, seed: int, r: int) -> PackedInt32Array:
	var order := PackedInt32Array()
	order.resize(lines)
	for i in lines:
		order[i] = i
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "round", r])
	for i in range(lines - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	return order
