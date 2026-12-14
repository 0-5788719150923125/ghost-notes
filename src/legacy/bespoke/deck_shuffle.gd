extends RefCounted
class_name DeckShuffle

## DeckShuffle - every move the deck makes between readings, and where each of its cards is during one:
## the riffle, the overhand, the cut, the wash that spreads the whole deck over the cloth and gathers it
## again. A part of [CardsPart].
##
## A pure function of the time into the shuffle, like everything the table shows: [method shuffle_xf] is
## deck slot i at u seconds, [method deck_turns] the way round each card lies, and nothing here is
## advanced frame by frame, so a scrub and an export land in the middle of a wash and find every card
## where a live session has it.
##
## Every `format.` below is something the shuffle reads of the table it is part of (where the deck
## stands, how much room the cloth leaves, what stands on it, the seed), and none of it is written here.
## Its own state is the chain of moves ([member moves], made on first ask from its own seeded stream,
## [method plan_moves]), the room the schedule leaves it ([method fit_room]), and what it works out and
## keeps: each move's tables, the way each card began.
##
## The table asks ten things of it, the names without an underscore: [method plan_moves], [method
## fit_room], [method shuffle_xf], [method move_at], [method deck_turns], [method cut_off], [method
## finish_xf], [method riffle], [method riffle_top], [method sweeps].
## Everything else is how those are answered.

## The [CardsPart] this is a part of: everything read through it is something this part
## is handed, and the list of them is what it depends on.
var format: CardsPart

## The chain: every move laid down so far, `{kind, t0, dur, pause, seed}` and what each works out and
## keeps on itself - made as far as it is asked ([method move_at]) from its own seeded stream, made
## again from the start whenever the table changes ([method plan_moves]).
var moves: Array = []
var _move_rng := RandomNumberGenerator.new()
## The room the schedule leaves the shuffle, as the table last posed it ([method fit_room]): how long
## it has from its start to the first card (INF: the voice has not got there yet)...
var shuffle_room := INF
## ...and how long the words' times say it will have, as the chain is made (INF: no card is taken after it).
var reckoned := INF
## The law a kind of move is played by, by its kind (`overhand`, `wash`): its file in data/laws/ where this names none.
var laws := {}

const CLOTH := Vector2(1.2, 0.72)
## How a reader shuffles: in runs - several riffles, a string of cuts, a few overhand passes, one at a
## tempo - and then nothing for a while, the deck squared under their hands while they talk. A run per
## kind: how likely it is chosen, how many moves, each move's length and the gap inside the run. The
## wash (the deck spread and swirled across the cloth) is its own event: rare, long, and once at most.
const RUNS := {
	"riffle": {"weight": 3.0, "n": [2, 4], "dur": [1.7, 2.1], "gap": [0.2, 0.55]},
	"overhand": {"weight": 2.0, "n": [2, 5], "dur": [2.1, 2.6], "gap": [0.05, 0.3]},
	"cut": {"weight": 2.0, "n": [2, 5], "dur": [1.15, 1.5], "gap": [0.05, 0.25]},
	"wash": {"weight": 0.9, "n": [1, 1], "dur": [26.0, 32.0], "gap": [0.0, 0.0]},
}
## The share of the deck that lies the other way round, face down (the share CardDeck.shuffled turns up
## reversed). Shuffles carry each card's way with it; the one that ends on top is the way the next card
## drawn comes up.
const DECK_TURNED := 0.32
## The pause after a run: mostly a few seconds, now and then a long linger - median ~3 s.
const IDLE_LOG := Vector2(1.1, 0.55)
const IDLE_RANGE := Vector2(1.6, 18.0)
## The chance a run is followed by a long linger instead.
const LINGER_CHANCE := 0.15
## The least time a wash needs to spread, mix a little and gather (seconds): with less before the first card, the deck is not
## washed at all. One the first card leaves less than its length hurries through this much at its end ([method _hurried]).
const WASH_ROOM := 9.0
## How long a wash is over before the first card is taken (seconds).
const WASH_OVER := 0.25
## ...and before the card is reckoned to be, as the chain is made.
const WASH_SPARE := 2.0
## A big deck spreads wider: the spread as drawn holds about WASH_ROOMY cards; a deck of more goes out
## wider by the square root of how many more, so it lies about as thick (a tarot's 78: 1.27 times).
const WASH_ROOMY := 48.0
## How many times a second the air is told where a wash's cards are, how far a card is from its slot once it is out of the deck
## (meters), and how far it has gone back to one (0 to 1) when it is in it again ([method sweeps]).
const SWEEP_HZ := 20.0
const SWEEP_OUT := 0.015
const SWEEP_IN := 0.95
var _sweep_key := ""                # what [member _sweeps] were made for ([method sweeps])...
var _sweeps: Array = []             # ...and the washes' cards on the cloth, as the air reads them
# per card, as the deck lies at the shuffle's start: the other way round ([method _deck_flip0])
var _flip0 := PackedByteArray()
var _flip_key := ""                  # what [member _flip0] was made for...
var _flip_moves: Array = []          # ...and the chain of moves it was made on
var _riffles := {}                   # "seed|dur|n" -> a riffle asked outside the chain ([method riffle])
var _rests_at: Array[Transform3D] = []   # the deck's slots at rest ([method _rests])...
var _rests_base := Vector3.INF           # ...where it stood when they were taken

# --- the shuffle ------------------------------------------------------------------------------

## Deck slot [param i] at [param u] seconds into the shuffle, posed about where the deck is
## ([member DealtPile.base]). The shuffle is a chain of runs (see [constant RUNS], [method move_at]).
##
## The deck's meshes are interchangeable: every move ends with slot i's mesh in some other slot j, and
## the next move starts it in slot i again. They are identical cards, and a slot's small offset belongs
## to the slot, so the hand-over is invisible.
func shuffle_xf(i: int, u: float) -> Transform3D:
	var m := move_at(u)
	if m.is_empty():
		return format.dealt.pile.rest(i)
	return _move_xf(i, u - float(m["t0"]), m)


## Deck slot [param i] [param v] seconds into move [param m], by its kind's law.
func _move_xf(i: int, v: float, m: Dictionary) -> Transform3D:
	return GroupLaws.pose(_tracks(m), i, _hurried(v, m), _rests())


## How long move [param m] goes on in the room the shuffle has: all of it, or - a wash the first card would come before the end
## of - until just before that card; 0 for a wash with too little room to be one: the deck waits, squared.
func _lasts(m: Dictionary) -> float:
	var dur := float(m["dur"])
	if String(m["kind"]) != "wash":
		return dur
	var most := minf(dur, shuffle_room - float(m["t0"]) - WASH_OVER)
	return most if most >= WASH_ROOM - WASH_OVER else 0.0


## Move [param m]'s own time [param v] seconds into it. A wash with less room than its length ([method _lasts]) plays as it is
## until [constant WASH_ROOM] before its end, then goes through what is left of it in that, eased in and out: one set of tables
## whenever the first card comes, so what is heard late costs nothing.
func _hurried(v: float, m: Dictionary) -> float:
	var dur := float(m["dur"])
	var most := _lasts(m)
	if most >= dur or most <= 0.0:
		return v
	return minf(v, most) + (dur - most) * smoothstep(maxf(most - WASH_ROOM, 0.0), most, v)


## The move the first card cuts off: the riffle, overhand or cut still under way when the shuffle that
## began at [param ts] ends at [param te] - or empty, in a pause (a wash is over by then, [method _lasts]).
func cut_off(ts: float, te: float) -> Dictionary:
	if ts == INF or te == INF or te <= ts:
		return {}
	return move_at(te - ts - 0.001)


## A move cut off by the first card is finished, not undone: deck slot [param i] at [param t], from the
## shuffle's end [param te] for [method CardsPart.finds] seconds, goes on through the rest of move
## [param m] along the move's own path, played that much faster, to the slot the move was taking its card
## to. Eased straight back to where it began instead, a card the move had carried down into the deck
## would rise back up through the cards above it to the top.
func finish_xf(i: int, t: float, ts: float, te: float, m: Dictionary) -> Transform3D:
	var dur := float(m["dur"])
	var v := lerpf(te - ts - float(m["t0"]), dur, smoothstep(0.0, 1.0, clampf((t - te) / format.finds(), 0.0, 1.0)))
	return _move_xf(i, minf(v, dur), m)


# --- the deck's way round ---------------------------------------------------------------------

# The deck's cards lie the way they lie. The deck's meshes are interchangeable ([method shuffle_xf]), so
# a card's way round is not a thing of its own mesh: every card has its way ([constant DECK_TURNED] of
# them lie turned about), a move carries it from slot to slot ([method _move_goes]: where each slot
# goes, and which cards the move leaves turned about, a wash's), and the card that comes to the top by the
# shuffle's end is the way the next card drawn comes up - made so by the way the deck began ([method
# _deck_flip0]), the one card chosen back to its start. [method _chain_at] is the deck between moves:
# where each slot's card began, and how often it has been turned about since.

## Where each slot of the deck goes in [param m], and which of its cards the move turned about:
## `{to: slot -> slot, turned}`.
func _move_goes(m: Dictionary) -> Dictionary:
	var tracks := _tracks(m)
	var turned := PackedByteArray()
	turned.resize(format._plan.deck_n)
	var yaws: Array = tracks.chans[GroupLaws.READ.find("yaw")]
	for i in yaws.size():
		turned[i] = posmod(roundi((yaws[i] as PackedFloat32Array)[-1] / 180.0), 2)
	return {"to": tracks.to, "turned": turned}


## The deck at the start of move [param idx] (and so in the pause before it): `{src, turn}` - for each
## slot, which card of the deck's start lies there, and whether it has been turned about an odd number
## of times since. Kept on each move, for the frames after.
func _chain_at(idx: int) -> Dictionary:
	var n := mini(idx, moves.size())
	var src0 := PackedInt32Array()
	var turn0 := PackedByteArray()
	src0.resize(format._plan.deck_n)
	turn0.resize(format._plan.deck_n)
	for i in format._plan.deck_n:
		src0[i] = i
	var state := {"src": src0, "turn": turn0}
	var from := 0
	for j in range(n, 0, -1):
		var d: Dictionary = moves[j - 1]
		if float(d.get("after_room", -1.0)) == shuffle_room:
			state = d["after"]
			from = j
			break
	for j in range(from, n):
		var m: Dictionary = moves[j]
		if _lasts(m) <= 0.0:
			m["after"] = state
			m["after_room"] = shuffle_room
			continue
		var go := _move_goes(m)
		var to: PackedInt32Array = go["to"]
		var turned: PackedByteArray = go["turned"]
		var was_src: PackedInt32Array = state["src"]
		var was_turn: PackedByteArray = state["turn"]
		var src := PackedInt32Array()
		var turn := PackedByteArray()
		src.resize(format._plan.deck_n)
		turn.resize(format._plan.deck_n)
		for i in format._plan.deck_n:
			src[to[i]] = was_src[i]
			turn[to[i]] = was_turn[i] ^ turned[i]
		state = {"src": src, "turn": turn}
		m["after"] = state
		m["after_room"] = shuffle_room
	return state


## The first move that has not ended by [param u] seconds into the shuffle - the one under way, or
## the next - and so the state of the deck then ([method _chain_at]).
func _move_index_at(u: float) -> int:
	move_at(u)
	for i in moves.size():
		var d: Dictionary = moves[i]
		if float(d["t0"]) + _lasts(d) > u:
			return i
	return moves.size()


## How each card of the deck lies at the shuffle's start: [constant DECK_TURNED] of them the other way
## round, seeded - and the one card that is on top when the shuffle ends chosen back to its start, so
## its way is the way the next card drawn comes up.
func _deck_flip0(te: float, ts: float) -> PackedByteArray:
	var key := "%s|%s|%s" % [te, ts, shuffle_room]
	if key == _flip_key and is_same(_flip_moves, moves) and _flip0.size() == format._plan.deck_n:
		return _flip0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([format._plan.seed_value, "deck-turned"])
	var f0 := PackedByteArray()
	f0.resize(format._plan.deck_n)
	for c in format._plan.deck_n:
		f0[c] = 1 if rng.randf() < DECK_TURNED else 0
	if te < INF and not format._cards.is_empty():
		var at := te - ts - 0.001
		var idx := _move_index_at(at)
		var st := _chain_at(idx)
		var slot := format._plan.deck_n - 1
		var want := format.dealt.next_upside(te - 0.001)
		if not cut_off(ts, te).is_empty():
			# a move the first card cuts off is finished ([method finish_xf]): the top is the card
			# it brings there
			st = _chain_at(idx + 1)
		var lies := int((st["turn"] as PackedByteArray)[slot])
		f0[(st["src"] as PackedInt32Array)[slot]] = (1 if want else 0) ^ lies
	_flip0 = f0
	_flip_key = key
	_flip_moves = moves
	return f0


## The turn (radians about the card's own vertical) each deck slot's mesh carries at [param t] on top of
## its move's pose: its card's way round. Past the end of the shuffle only the top slot's turn is the table's own ([method
## CardsPart._pose]). [param jump_s]: the first card's action scale when it is a jumper (0: it is not).
func deck_turns(t: float, ts: float, te: float, jump_s: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(format._plan.deck_n)
	var f0 := _deck_flip0(te, ts)
	# the deck from the shuffle's end on is the deck as the last move left it - and once a move the first card cuts off is
	# finished ([method finish_xf]), each slot holds the card that move brought to it
	var idx := _move_index_at(minf(t - ts, te - ts - 0.001))
	if jump_s == 0.0 and t >= te + format.finds() and not cut_off(ts, te).is_empty():
		idx += 1
	var st := _chain_at(idx)
	var src: PackedInt32Array = st["src"]
	var turn: PackedByteArray = st["turn"]
	for i in format._plan.deck_n:
		out[i] = PI * float(f0[src[i]] ^ turn[i])
	return out


# --- the chain of moves -----------------------------------------------------------------------

## The chain made again from its start on the episode's seed [param seed_value], two minutes of it - or past the first card as it
## is reckoned to come ([method TablePlan.mixing_room]) - laid down now rather than a frame at a time while it plays: the table
## calls this once the things on it stand (a wash keeps clear of them) and again whenever the table changes.
func plan_moves(seed_value: int) -> void:
	_move_rng.seed = hash([seed_value, "tarot-moves"])
	moves = []
	var table := format.format.part_by("table") if format.format != null else null
	var spoken: PackedStringArray = format._plan.parse.get("spoken", PackedStringArray())
	reckoned = format._plan.mixing_room(table.call(&"word_times", spoken)) if table != null else INF
	move_at(maxf(120.0, reckoned + 30.0) if reckoned < INF else 120.0)
	# ...and each move's tables with it where the table is built on a worker ([member TablePart.live_build]): seconds of
	# arithmetic for a wash, that the first frame to pose the deck would else spend on the app's thread
	if table != null and table.get("live_build") == true:
		for m: Dictionary in moves:
			_tracks(m)
		if String(format._plan.first_shown().get("kind", "")) == "jumper":
			_tracks(_riffle_move(hash([format._plan.seed_value, "jumper-riffle"]), format.mixed_secs()))


## The room, from the schedule the table poses: the shuffle runs from [param ts] to the first card at
## [param te] (INF: not reached yet).
func fit_room(ts: float, te: float) -> void:
	shuffle_room = te - ts if te < INF else INF


## How long a wash drawn [param dur] long that begins [param t0] seconds into the shuffle is planned to be: over before the first
## card is reckoned to come, and no longer than its law can be worked for this many cards ([method GroupLaws.most_secs]).
func _wash_secs(t0: float, dur: float) -> float:
	return minf(clampf(reckoned - t0 - WASH_SPARE, WASH_ROOM, dur), GroupLaws.most_secs(_law("wash"), format._plan.deck_n))


## The move under way at [param u], or empty in a pause. A reader does not pick a new shuffle for every
## move: a run is one kind at one tempo, and the pause after it is drawn from a long-tailed spread. A
## wash comes at most once, and never first. Moves are made as far as they are needed, in order, from
## their own seeded stream, so the chain is the same however a reading gets to a moment.
func move_at(u: float) -> Dictionary:
	while moves.is_empty() or float((moves[-1] as Dictionary)["t0"]) + float((moves[-1] as Dictionary)["dur"]) \
			+ float((moves[-1] as Dictionary)["pause"]) < u:
		var t0 := 0.15
		var last := ""
		var washed := false
		for m: Variant in moves:
			washed = washed or String((m as Dictionary)["kind"]) == "wash"
		if not moves.is_empty():
			var p: Dictionary = moves[-1]
			t0 = float(p["t0"]) + float(p["dur"]) + float(p["pause"])
			last = String(p["kind"])
		# the run's kind: weighted, never the same as the last run, no second wash, no wash first
		var total := 0.0
		var pool: Array = []
		for k: Variant in RUNS:
			if k == last or (k == "wash" and (washed or moves.is_empty())):
				continue
			pool.append(k)
			total += float((RUNS[k] as Dictionary)["weight"])
		var pick := _move_rng.randf() * total
		var kind := String(pool[0])
		for k: Variant in pool:
			pick -= float((RUNS[k] as Dictionary)["weight"])
			if pick <= 0.0:
				kind = String(k)
				break
		var run: Dictionary = RUNS[kind]
		var n := _move_rng.randi_range(int(run["n"][0]), int(run["n"][1]))
		var tempo := _move_rng.randf_range(float(run["dur"][0]), float(run["dur"][1]))
		for i in n:
			var gap := _move_rng.randf_range(float(run["gap"][0]), float(run["gap"][1]))
			if i == n - 1:
				# the pause after a run: a few seconds, or now and then a long linger
				gap = clampf(exp(_move_rng.randfn(IDLE_LOG.x, IDLE_LOG.y)), IDLE_RANGE.x, IDLE_RANGE.y)
				if _move_rng.randf() < LINGER_CHANCE:
					gap = _move_rng.randf_range(9.0, IDLE_RANGE.y)
			var move := {"kind": kind, "t0": t0, "dur": tempo * _move_rng.randf_range(0.95, 1.05),
				"pause": gap, "seed": _move_rng.randi()}
			if kind == "wash":
				move["dur"] = _wash_secs(t0, float(move["dur"]))
			moves.append(move)
			t0 += float(move["dur"]) + gap
		if moves.size() > 400:
			break
	for d: Dictionary in moves:
		if u >= float(d["t0"]) and u < float(d["t0"]) + _lasts(d):
			return d
	return {}


# --- the deck's moves, as laws (data/laws/, [method _tracks]) ---------------------------------

## Deck slot [param i] at [param v] seconds into a riffle of [param seed] [param dur] long asked outside the shuffle's chain (a
## jumper's): the riffle law played as a move of its own, kept by its seed.
func riffle(i: int, v: float, dur: float, seed: int) -> Transform3D:
	return GroupLaws.pose(_tracks(_riffle_move(seed, dur)), i, v, _rests())


## The deck slot that lands on top in the riffle of [param seed] [param dur] long: the last card to fall, the top of the half
## that lets go last - which a jumper rides until it springs.
func riffle_top(seed: int, dur: float) -> int:
	return _tracks(_riffle_move(seed, dur)).to.find(format._plan.deck_n - 1)


## A riffle outside the chain as a move ([method riffle]), the same one each time it is asked.
func _riffle_move(seed: int, dur: float) -> Dictionary:
	var key := "%d|%.3f|%d" % [seed, dur, format._plan.deck_n]
	if not _riffles.has(key):
		if _riffles.size() > 32:
			_riffles.clear()
		_riffles[key] = {"kind": "riffle", "dur": dur, "seed": seed}
	return _riffles[key]


## The deck's slots at rest, where it stands now: the rests a law's move blends between ([GroupLaws.pose]).
func _rests() -> Array[Transform3D]:
	if _rests_base != format.dealt.pile.base or _rests_at.size() != format._plan.deck_n:
		_rests_base = format.dealt.pile.base
		_rests_at.clear()
		for slot in format._plan.deck_n:
			_rests_at.append(format.dealt.pile.rest(slot))
	return _rests_at


## Move [param m]'s law (data/laws/, by its kind) worked for the deck into tables, the first time anything asks and kept on the
## move: a table built on a worker to be played has them made there ([method plan_moves]).
func _tracks(m: Dictionary) -> GroupLaws.Tracks:
	if not m.has("tracks"):
		var given := {"thick": CardsPart.DECK_T}
		if String(m["kind"]) == "wash":
			var room := _room()
			given.merge({"wide": CardsPart.CARD.x, "long": CardsPart.CARD.y, "room_x": room.x, "room_z": room.y,
				"lift": CardsPart.CLOTH_TOP})
		m["tracks"] = GroupLaws.baked(_law(String(m["kind"])), format._plan.deck_n, float(m["dur"]), int(m["seed"]), given)
	return m["tracks"]


func _law(kind: String) -> Dictionary:
	return laws[kind] if laws.has(kind) else Data.read("laws", kind)


## The room a wash keeps its cards' middles in, about the deck's place (half its width and depth): the
## spread as drawn ([constant WASH_ROOMY]), shrunk until nothing standing on the table comes within a card's reach of it.
func _room() -> Vector2:
	var roomy := sqrt(maxf(float(format._plan.deck_n) / WASH_ROOMY, 1.0))
	var r := Vector2(0.29, 0.15) * roomy
	var reach := Vector2(CardsPart.CARD.x, CardsPart.CARD.y).length() * 0.5 + 0.01
	var off := Vector2(format._plan.mid.x, format._plan.mid.z)
	var s := 1.0
	for i in format._things_part.standing.size():
		var c: Vector2 = format._things_part.standing_c[i] - off
		var gap := c.length() - format._things_part.standing_r[i] - reach
		var th := c.angle()
		var edge := r.x * r.y / sqrt(pow(r.y * cos(th), 2.0) + pow(r.x * sin(th), 2.0))
		s = minf(s, maxf(gap, 0.0) / edge)
	return Vector2(clampf(r.x * s, 0.08, 0.5), clampf(r.y * s, 0.05, 0.3))


# --- the washes' cards, as the air reads them -------------------------------------------------

## Where the wash's cards are on the cloth, for what lies there (a petal on the table is moved by the
## cards): for each wash between the shuffle's start [param ts] and the first card [param te], its cards
## every 1/[constant SWEEP_HZ] seconds - `[{t, hz, cards, frames, data, rest}]`, `t` the show time of the first frame and `data`
## five floats a card a frame: its middle (x, z, world - [param base_at] says where the deck is at a show time), its turn, 1 where
## it is out on the cloth and 0 in the deck, and how high it lies, which is the order the cards lie in; `rest` answers, for a
## frame, how high each card's face is at its middle and how it slopes (three floats a card). [param base_key] names what [param
## base_at] depends on. Made again only when the washes change (a live reading asks at every word).
func sweeps(ts: float, te: float, base_at: Callable, base_key: String) -> Array:
	if ts >= INF:
		return []
	var washes: Array[Dictionary] = []
	var key := [ts, te, base_key]
	for d: Dictionary in moves:
		if String(d["kind"]) != "wash" or ts + float(d["t0"]) >= te or _lasts(d) <= 0.0:
			continue
		washes.append(d)
		key.append([d["t0"], d["seed"], _lasts(d)])
	if str(key) != _sweep_key:
		_sweep_key = str(key)
		_sweeps = washes.map(func(m: Dictionary) -> Dictionary: return _swept(m, ts + float(m["t0"]), base_at))
	return _sweeps


## Wash [param m]'s cards as [method sweeps] tells them, begun at show time [param at].
func _swept(m: Dictionary, at: float, base_at: Callable) -> Dictionary:
	var tracks := _tracks(m)
	var rests: Array[Transform3D] = _rests().duplicate()
	var here := format.dealt.pile.base
	var n := tracks.many
	var frames := int(ceil(_lasts(m) * SWEEP_HZ)) + 1
	var chan := func(of: String) -> Array: return tracks.chans[GroupLaws.READ.find(of)]
	var mixes: Array = chan.call("mix")
	var xs: Array = chan.call("x")
	var ys: Array = chan.call("y")
	var zs: Array = chan.call("z")
	var yaws: Array = chan.call("yaw")
	# read off the tables card by card, each at its nearest moment
	var rows := PackedInt32Array()
	var bases := PackedVector3Array()
	for f in frames:
		var v := minf(float(f) / SWEEP_HZ, _lasts(m))
		rows.append(clampi(roundi(_hurried(v, m) / tracks.secs * float(tracks.frames - 1)), 0, tracks.frames - 1))
		bases.append(base_at.call(at + v))
	var data := PackedFloat32Array()
	data.resize(frames * n * 5)
	for i in n:
		var mix: PackedFloat32Array = mixes[i]
		var x: PackedFloat32Array = xs[i]
		var y: PackedFloat32Array = ys[i]
		var z: PackedFloat32Array = zs[i]
		var yaw: PackedFloat32Array = yaws[i]
		var own := rests[i]
		var to := rests[tracks.to[i]]
		var turns := Vector2(own.basis.get_euler().y, to.basis.get_euler().y)
		var out := false
		for f in frames:
			var k := rows[f]
			var place := own.origin.lerp(to.origin, mix[k]) - here
			var w := (f * n + i) * 5
			out = out or Vector2(x[k], z[k]).length() > SWEEP_OUT
			data[w] = bases[f].x + place.x + x[k]
			data[w + 1] = bases[f].z + place.z + z[k]
			data[w + 2] = lerp_angle(turns.x, turns.y, mix[k]) + deg_to_rad(yaw[k])
			data[w + 3] = 1.0 if out and mix[k] < SWEEP_IN else 0.0
			data[w + 4] = place.y + y[k]
	# How high each face is, asked as it is needed: most frames are never asked
	var rest := func(f: int) -> PackedFloat32Array:
		var v := float(rows[f]) / float(tracks.frames - 1) * tracks.secs
		var heights := PackedFloat32Array()
		heights.resize(n * 3)
		for i in n:
			var xf := GroupLaws.pose(tracks, i, v, rests)
			var up := xf.basis.y
			heights[i * 3] = xf.origin.y - here.y + CardsPart.DECK_T * 0.5 - CardsPart.CLOTH_TOP
			heights[i * 3 + 1] = -up.x / up.y
			heights[i * 3 + 2] = -up.z / up.y
		return heights
	return {"t": at, "hz": SWEEP_HZ, "cards": n, "frames": frames, "data": data, "rest": rest}
