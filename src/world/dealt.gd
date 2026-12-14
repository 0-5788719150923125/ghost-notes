extends RefCounted
class_name Dealt

## Dealt - flat things taken one after another from where they wait and shown, laid and turned, as a row of `data/dealt/` ([constant
## SCHEMA]) says: cards off a deck, prints out of a box. Each thing ([class Thing]) has its place and its own line of events ([class
## Event]), read off the acts as they fell ([method read]), and where it is at any moment follows from that alone ([method pose]). What
## is done with one goes by a way written down (`data/ways/`, [constant GOES]), between where it waits, where it is held and where it lies:
##
##   taken     drawn off the top of the pile ([DealtPile]) and turned over, or pulled up out of the hollow it is kept in ([DrawnOut]) -
##             then held up (`drawn`) or put straight down (`dealt`)
##   swept     off the pile and along the top to its place, low, turning face up on the way, each a beat behind the last
##   flown     out of the pile on its own, from where it rides there ([member rides]): it lands, lies a moment, and is picked up
##   shown     picked up from where it lies, slid out from under whatever lies on it first ([method FlatLay.slid_out])
##   held      to the eye, turned to its back now and then, righted where it came up upside down ([HeldUp])
##   laid      down into its place, or let down into its hollow
##   turned    where it lies: a quarter turn (`sideways`), that back (`upright`), or over (`over`)
##
## One put back on the others lies on top of them, whatever order the places were made in ([method FlatLay.risen]). A thing's face is on
## its under side, its width along x and its top at -z. A pose is the same whenever it is asked.
##
## Test: tests/world/dealt_unit.gd.

const PAIR := {"type": "pair", "min": 0.0, "max": 60.0, "required": true}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is dealt."},
	"blurb": {"type": "text", "required": true, "blurb": "How, in a sentence."},
	"holds": {"type": "key", "required": true, "blurb": "How one is held up (data/holds/)."},
	"moves": {"type": "key", "required": true, "blurb": "What is done with them between the words (data/moves/): each move's `way`."},
	"ways": {"type": "map", "of": {"type": "ref", "to": "ways"}, "default": {},
		"blurb": "What is done with one -> the way it goes, where it is another than [constant GOES] says."},
	"secs": {"type": "map", "of": {"type": "seconds"}, "default": {},
		"blurb": "What is done with one -> how long it takes, where that is not its way's own length."},
	"beside": {"type": "map", "of": {"type": "pair", "min": 0.0, "max": 60.0}, "default": {"drawn": [2.6, 3.4], "flown": [4.2, 5.0], "shown": [0.9, 1.6]},
		"blurb": "One `drawn`, `flown` or `shown` -> between which of its seconds what goes beside it comes in."},
	"put_away": {"type": "seconds", "default": 0.5, "blurb": "...and it is gone this long into laying it down."},
	"flown": {"type": "record", "default": {}, "blurb": "Out of the pile on its own: when each part of it is done (seconds).", "fields": {
		"mixed": {"type": "seconds", "default": 2.4, "blurb": "The pile is done being mixed."},
		"eased": {"type": "seconds", "default": 0.35, "blurb": "It rides there, from the top of the pile."},
		"fly": {"type": "pair", "min": 0.0, "max": 60.0, "default": [1.15, 2.25], "blurb": "It springs, and lands."},
		"high": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.13, "blurb": "How high it flies (meters)."},
		"round": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.3, "blurb": "How many half turns it goes round in the air..."},
		"tumbles": {"type": "number", "min": 0.0, "max": 20.0, "default": 3.0, "blurb": "...and end over end."},
		"lies": {"type": "number", "min": -3.2, "max": 3.2, "default": 0.6, "blurb": "How it lies there (radians)."},
		"slips": {"type": "pair", "min": -1.0, "max": 1.0, "default": [0.006, 0.004], "blurb": "How far it slips as it lands (meters)..."},
		"slipping": {"type": "seconds", "default": 0.4, "blurb": "...and how long."}}},
	"pile": {"type": "record", "default": {}, "blurb": "The pile they are taken off.", "fields": DealtPile.FIELDS},
	"twirl_room": {"type": "seconds", "default": 12.0, "blurb": "One twirled on purpose is one held at least this long, or else the longest held."}}}

## What an event does with its thing: a move's `way` ([Moves]), and `laid`, which the next act does to the one held up.
const WAYS: PackedStringArray = ["", "drawn", "flown", "dealt", "swept", "shown", "laid", "sideways", "upright", "over"]


## The way each goes (`data/ways/`), and one kept in a hollow out of it and back.
const GOES := {"drawn": "drawn", "dealt": "drawn", "swept": "swept", "flown": "gathered", "shown": "shown", "laid": "laid",
	"sideways": "turned", "upright": "turned", "over": "turned_over", "pulled": "pulled", "let_in": "let_in"}


## One thing done with a thing, a move of it ([Handled.Move]): its act begun at `begun` at the pace `s`, the move itself after `off` of its
## seconds (what goes first: the one held up before it laid, the pile pushed aside) and, where it is one of a run, `behind` more.
class Event extends Handled.Move:
	var way := ""
	var begun := 0.0
	var s := 1.0
	var off := 0.0
	var behind := 0.0

	func _init(of_way := "", from := 0.0, pace := 1.0, after := 0.0, run := 0.0, secs := 0.0) -> void:
		way = of_way
		begun = from
		s = maxf(pace, 0.05)
		sp = 1.0 / s
		off = after
		behind = run
		t0 = begun + (off + behind) * s
		dur = secs * s

	## It brings the thing from where it waited.
	func takes() -> bool:
		return way in ["drawn", "flown", "dealt", "swept"]

	## It is taken off the pile's top (one that flies out of it is not).
	func off_the_top() -> bool:
		return way in ["drawn", "dealt", "swept"]

	func turns() -> bool:
		return way in ["sideways", "upright", "over"]


## One thing: the place it lies in and how it comes, set by whoever deals it; its events by [method read].
class Thing extends RefCounted:
	var events: Array[Event] = []
	var pos := Vector3.ZERO
	var yaw := 0.0
	## It lies face down in its place, and it was laid there sideways (turned upright, it goes a quarter back).
	var down := false
	var sideways := false
	## How the hand laid it: off true by x and z, and turned.
	var hand := Vector3.ZERO
	## It is read upside down; it came out upside down and the hand turns it the right way up.
	var reversed := false
	var righted := false
	## It waits where it is seen, in the hollow it is kept in ([member Dealt.out]), here...
	var kept := false
	var kept_at := Transform3D.IDENTITY
	## ...and is put back there, so.
	var back := false
	var back_at := Transform3D.IDENTITY
	## The things its place overlaps ([method Dealt.placed]).
	var laps: Array[int] = []

	## How it lies on the top, [param quarter] quarter turns round and turned [param over].
	func lies(thick: float, quarter := 0, over := false) -> Transform3D:
		if back:
			return back_at
		var round := yaw + hand.z + (PI if reversed else 0.0) + LaidFlat.SIDEWAYS * float(quarter)
		return Transform3D(Basis(Vector3.UP, round) * (Dealt.FACE_UP if down == over else Basis.IDENTITY),
			pos + Vector3(hand.x, thick * 0.5, hand.y))

	func upside() -> bool:
		return reversed or righted

	## What brings it, null where nothing does yet.
	func taken() -> Event:
		for e in events:
			if e.takes():
				return e
		return null


## Where a thing is ([method pose]), typed: kept by whoever poses and filled again for each. `beside`: how far in what goes beside it is;
## `since`: when it was last taken up.
class Posed extends RefCounted:
	var xf := Transform3D.IDENTITY
	var visible := false
	var up := false
	var beside := 0.0
	var since := 0.0


## Turned face up about its long side, a hair short of the half turn: which way round a thing eased between the two goes is settled by it.
static var FACE_UP := Basis(Vector3.BACK, PI)

var row := {}
var hold: HeldUp
var pile: DealtPile
var things: Array[Thing] = []
## How one kept in a hollow comes out of it and is put back.
var out := DrawnOut.new(Schema.whole({}, {"type": "record", "fields": DrawnOut.FIELDS}))
## What they are dealt for: the eye they are held up to, the show's number, whether one is held with nothing beside it, whether there are
## words on their backs to be read, and whether one is twirled on purpose ([method twirled]).
var eye := Transform3D.IDENTITY
var seed := 0
var alone := false
var reads := false
var twirls := false
## One thing's thickness and size, what keeps clear of them on the top (x, z) and the top itself.
var thick := 0.0007
var size := Vector2(0.07, 0.12)
var keep := Rect2()
var within := Rect2(-10.0, -10.0, 20.0, 20.0)
## Where one that flies out on its own rides in the pile before it springs (`(v: float) -> Transform3D`, its own seconds), and where it
## lands.
var rides: Callable
var lands := Vector3.ZERO
# The acts as they fell ([method read]): when the source is opened, the pile begins to be mixed, the first is taken, and all lie there.
var opening := INF
var mixes := INF
var ends := INF
var first: Event = null
var searches: Array[Event] = []
var _moves: Moves
var _twirled := -2
var _ways := {}                       # what is done -> its way, and how long it takes
var _secs := {}
var _fly := Vector2.ZERO
var _rests := 0.0
var _slid := 0.0
static var _rows := {}


func _init(of_row: Dictionary) -> void:
	row = of_row
	hold = HeldUp.of(String(row["holds"]))
	_moves = Moves.of(String(row["moves"]))
	pile = DealtPile.new(row["pile"])
	for done: String in GOES:
		var w := CarryWays.way(String((row["ways"] as Dictionary).get(done, GOES[done])))
		_ways[done] = w
		_secs[done] = maxf(float((row["secs"] as Dictionary).get(done, w.secs)), 0.05)
	var flown: Dictionary = row["flown"]
	_fly = Vector2(float(flown["fly"][0]), float(flown["fly"][1]))
	_rests = reached("flown", "from")
	_slid = reached("shown", "clear")


## Things dealt as row [param key] of `data/dealt/` says.
static func of(key: String) -> Dealt:
	if not _rows.has(key):
		_rows[key] = Data.read("dealt", key)
	return Dealt.new(_rows[key])


## How long [param done] takes ([constant GOES]; its own seconds).
func secs_of(done: String) -> float:
	return _secs[done]


## When a thing [param done] with is at its way's last key on [param place] (its own seconds).
func reached(done: String, place: String) -> float:
	var w: CarryWays.Way = _ways[done]
	return w.when(place) * secs_of(done) / w.secs


## How long the hand finds the pile, or the one it takes, before that moves (its own seconds).
func finds() -> float:
	var w: CarryWays.Way = _ways["drawn"]
	return w.at[0] * secs_of("drawn") / w.secs


# --- the acts --------------------------------------------------------------------------------------

## Each thing's events, and when the source opens, the pile is mixed and all lie there, from the acts as they fell ([param sched]: `{a:
## {kind, card, last}, t0, s}` each, t0 INF where the voice has not reached it). [param source]: where they come from ([Moves]).
func read(sched: Array, source: String) -> void:
	for th in things:
		th.events = []
	opening = INF
	mixes = INF
	ends = INF
	first = null
	searches = []
	_twirled = -2
	var pushes := _moves.source_of(source if _moves.sources().has(source) else _moves.source).pushes
	var n := things.size()
	var up := -1
	var moved := false
	for e: Dictionary in sched:
		var a: Dictionary = e["a"]
		var t0 := float(e["t0"])
		var s := float(e["s"])
		var kind := String(a["kind"])
		var move := _moves.move(kind)
		if not move.source.is_empty():
			opening = minf(opening, t0)
			if _moves.source_of(move.source).shuffles:
				mixes = t0
			continue
		var showing := up >= 0
		if showing and move.lays:
			things[up].events.append(Event.new("laid", t0, s, 0.0, 0.0, secs_of("laid")))
			up = -1
		var off := _moves.lead_of(kind, move.takes and not moved, showing, pushes)
		if move.takes and first == null:
			first = Event.new(move.way, t0, s, off)
		moved = moved or move.takes
		var k := int(a.get(_moves.thing, 0)) - 1
		if move.way == "searched":
			searches.append(Event.new("searched", t0, s, off))
		elif not move.way.is_empty():
			var last := clampi(int(a.get("last", k + 1)) - 1, k, n - 1) if move.run else k
			for j in range(maxi(k, 0) if move.run else k, last + 1):
				if j >= 0 and j < n:
					things[j].events.append(Event.new(move.way, t0, s, off, move.each * float(j - k), secs_of(move.way)))
					if move.shows:
						up = j
		elif move.ends:
			ends = t0


## The first of them was flown, at the pace it was (0 where it was not).
func flown_pace() -> float:
	return first.s if first != null and first.way == "flown" else 0.0


## How long a search lasts (its own seconds).
func search_secs() -> float:
	for k in _moves.keys():
		if _moves.move(k).way == "searched":
			return _moves.move(k).rest
	return 0.0


## When [param e] has its thing up, held to the eye: INF for one that does not.
func up_at(e: Event) -> float:
	return e.ends() if e.way in ["drawn", "flown", "shown"] else INF


## When [param e] has its thing down, in its place: INF for one that does not.
func down_at(e: Event) -> float:
	return e.ends() if e.way in ["dealt", "swept", "laid"] else INF


## When what [param e] does with a thing lying there is done.
func turned_at(e: Event) -> float:
	return e.ends()


## When thing [param k] held up by its event [param i] goes down again: the next one's beginning where it lays it, else INF.
func until(k: int, i: int) -> float:
	var ev := things[k].events
	return ev[i + 1].begun if i + 1 < ev.size() and ev[i + 1].way == "laid" else INF


## From when one is first up to when it goes down again: both INF for one never held up.
func held_span(k: int) -> Vector2:
	if k >= 0 and k < things.size():
		var ev := things[k].events
		for i in ev.size():
			var up := up_at(ev[i]) if ev[i].t0 < INF else INF
			if up < INF:
				return Vector2(up, until(k, i))
	return Vector2(INF, INF)


# --- the pile --------------------------------------------------------------------------------------

## When thing [param k] leaves the pile's top, or INF: one that does not come off it, or is not reached.
func leaves(k: int) -> float:
	var e := things[k].taken()
	return e.t0 if e != null and e.off_the_top() and e.t0 < INF else INF


## How many have been taken off the pile's top by [param t].
func taken_by(t: float) -> int:
	var n := 0
	for k in things.size():
		if leaves(k) <= t:
			n += 1
	return n


## How many are taken off it before thing [param k].
func taken_before(k: int) -> int:
	var n := 0
	for j in mini(k, things.size()):
		if leaves(j) < INF:
			n += 1
	return n


## Whether the next taken at [param t] waits upside down: the pile's top one lies as the thing it is comes up.
func next_upside(t: float) -> bool:
	for k in things.size():
		var e := things[k].taken()
		if e == null or t < (e.t0 if e.off_the_top() else e.begun):
			return things[k].upside()
	return not things.is_empty() and things[-1].upside()


## Where the pile is at [param t]: pushed aside once it is squared - or, for one flown out of it, once it is mixed.
func pile_at(t: float) -> Vector3:
	if first == null:
		return pile.middle
	var from := first.begun + (float(row["flown"]["mixed"]) if first.way == "flown" else finds()) * first.s
	var crowded := INF
	if pile.aside_for >= 0 and pile.aside_for < things.size():
		var e := things[pile.aside_for].taken()
		crowded = e.at(-e.behind) if e != null else INF
	return pile.at(t, from, first.s, crowded)


## Thing [param k] on top of the pile, the way it will come up.
func on_pile(k: int) -> Transform3D:
	var e := things[k].taken() if k < things.size() else null
	var upside := k < things.size() and things[k].upside()
	return pile.top(taken_before(k), thick, PI if upside else 0.0, e == null or not e.off_the_top())


## Where thing [param k] waits: in its hollow, or on top of the pile.
func waits(k: int) -> Transform3D:
	return things[k].kept_at if things[k].kept else on_pile(k)


# --- where they lie --------------------------------------------------------------------------------

## Their places are set: which overlap ([member Thing.laps]), as things [param foot] in size.
func placed(foot: Vector2) -> void:
	for th in things:
		th.laps = []
	for i in things.size():
		for j in range(i + 1, things.size()):
			if not things[i].back and not things[j].back and FlatLay.overlaps(_as_laid(i), _as_laid(j), foot):
				things[i].laps.append(j)
				things[j].laps.append(i)


func _as_laid(k: int) -> Dictionary:
	var th := things[k]
	return {"pos": th.pos + Vector3(th.hand.x, 0.0, th.hand.y), "yaw": th.yaw + th.hand.z}


## When thing [param k] was last set down, as of [param t]: the moment it lands, counted from the start of its way down, so what it comes
## to rest on is settled before it arrives; INF while it waits or is in a hand. One picked up still lies until it has slid out: what lies
## on it stays up until then.
func _set_down(k: int, t: float) -> float:
	var down := INF
	for e in things[k].events:
		if e.begun == INF or t < e.begun:
			break
		if e.way == "shown":
			if t >= e.at(_slid):
				down = INF
		elif not e.turns():
			down = down_at(e)
	return down


## How much higher thing [param k] lies at [param t] than its place says ([method FlatLay.risen]).
func _risen(k: int, t: float) -> float:
	if things[k].laps.is_empty():
		return 0.0
	var downs := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var laps: Array = []
	for j in things.size():
		downs.append(_set_down(j, t))
		heights.append(things[j].pos.y)
		laps.append(things[j].laps)
	return FlatLay.risen(k, downs, heights, laps, thick)


## Thing [param k], lying [param lying], slid out from under those on it at [param t] ([method FlatLay.slid_out]).
func _slid_out(k: int, lying: Transform3D, t: float) -> Transform3D:
	var th := things[k]
	if th.laps.is_empty():
		return lying
	var mine := _set_down(k, t)
	var over: Array[Dictionary] = []
	var beside: Array[Dictionary] = []
	for j in things.size():
		var down := _set_down(j, t)
		if j == k or down == INF:
			continue
		var place := {"pos": things[j].pos, "yaw": things[j].yaw}
		if not th.laps.has(j):
			beside.append(place)
		elif down > mine:
			over.append(place)
	if over.is_empty() or mine == INF:
		return lying
	var way := FlatLay.slid_out(Vector2(lying.origin.x, lying.origin.z), th.yaw, size, over, beside, keep, within)
	return Transform3D(lying.basis, lying.origin + Vector3(way.x, 0.0, way.y))


# --- where one is ----------------------------------------------------------------------------------

## Thing [param k] at [param t] into [param to]: how the events before the one under way left it - lying, so many quarter turns round,
## turned over or not, or held up - and the one under way posed from it. One no event has reached waits: unseen on the pile, in its place
## in a hollow.
func pose(to: Posed, k: int, t: float) -> void:
	to.xf = Transform3D.IDENTITY
	to.visible = false
	to.up = false
	to.beside = 0.0
	to.since = 0.0
	var th := things[k]
	var ev := th.events
	var cur := -1
	for i in ev.size():
		if t >= ev[i].begun and ev[i].begun < INF:
			cur = i
	if cur < 0:
		if th.kept:
			to.visible = true
			to.xf = th.kept_at
		return
	to.visible = true
	# one laid sideways can be turned upright
	var least := -1 if th.sideways else 0
	var quarter := 0
	var over := false
	var was_up := INF
	var was_taken := -1
	for i in cur:
		var up := up_at(ev[i])
		if up < INF:
			was_up = up
			was_taken = i
		match ev[i].way:
			"sideways":
				quarter += 1
			"upright":
				quarter = maxi(quarter - 1, least)
			"over":
				over = not over
	var e := ev[cur]
	var u := e.now(t)
	to.since = e.begun
	var lying := th.lies(thick, quarter, over)
	lying.origin.y += _risen(k, minf(t, e.t0) if e.way == "shown" else t)
	var presented := Transform3D.IDENTITY
	if e.way in ["drawn", "flown", "shown"]:
		presented = held(k, t, up_at(e), until(k, cur))
	if u < 0.0 and e.takes():
		# the one before is still going down, or ahead of it in its run: this one waits
		to.xf = waits(k)
		to.visible = th.kept or e.way == "flown"
		return
	match e.way:
		"drawn":
			to.xf = _gone(k, e, t, waits(k), presented)
			to.up = true
		"flown":
			to.xf = _flown(k, u, t, e, presented)
			to.up = true
		"dealt", "swept":
			to.xf = _gone(k, e, t, waits(k), lying)
		"shown":
			to.xf = _gone(k, e, t, lying, presented) if u >= 0.0 else lying
			to.up = u >= 0.0
		"laid":
			to.xf = _gone(k, e, t, held(k, e.begun, was_up, e.begun), lying)
			var gone := float(row["put_away"])
			if u < gone:
				to.beside = 1.0 - smoothstep(0.0, 1.0, u / gone)
			if was_taken >= 0:
				to.since = ev[was_taken].begun
		_:
			to.xf = _gone(k, e, t, lying, _turned(th, e, quarter, over, least, _risen(k, t))) if u > 0.0 else lying
	if to.up:
		to.beside = _in(u, (row["beside"] as Dictionary).get(e.way, [0.0, 0.0]))


static func _in(u: float, between: Array) -> float:
	var a := float(between[0])
	return smoothstep(0.0, 1.0, clampf((u - a) / (float(between[1]) - a), 0.0, 1.0)) if u >= a else 0.0


## Thing [param k] at [param t] as event [param e] takes it from [param from] to [param to] ([method CarryWays.keyed]): by its hollow's
## ways where it is kept in one, out from under what lies on it (`clear`) and over the rim (`over`) where its way goes there.
func _gone(k: int, e: Event, t: float, from: Transform3D, to: Transform3D) -> Transform3D:
	if t >= e.ends():
		return to
	var taking := e.takes()
	var w: CarryWays.Way = _ways[e.way]
	var lifts := Callable()
	if taking and e.way != "flown" and things[k].kept:
		w = _ways["pulled"]
		if absf(to.basis.y.normalized().y) > 0.9:
			lifts = out.cleared
	elif e.way == "laid":
		lifts = out.arced
		if things[k].back:
			w = _ways["let_in"]
	elif e.way == "swept":
		lifts = _on_edge
	var places := func(on: String) -> Transform3D:
		match on:
			"to":
				return to
			"over":
				return out.over(from if taking else to)
			"clear":
				return _slid_out(k, from, e.t0)
		return from
	return CarryWays.keyed(w, (t - e.t0) / e.dur * w.secs, places, lifts)


## Turning over, its lower edge keeps to the line it travels: at its middle's height, the tilted thing would cut into what it left and
## what it comes to lie on.
func _on_edge(_from: Transform3D, _to: Transform3D, _f: float, xf: Transform3D) -> float:
	return (size.x * absf(xf.basis.x.y) + size.y * absf(xf.basis.z.y)) * 0.5


## Out of the pile on its own, [param u] seconds in: riding there, springing off it, flying to land face up, lying there a moment, then
## picked up and [param to].
func _flown(k: int, u: float, t: float, e: Event, to: Transform3D) -> Transform3D:
	if u < _fly.x:
		return _riding(k, u)
	if u < _fly.y:
		return flying(k, (u - _fly.x) / (_fly.y - _fly.x))
	var lying := landed(things[k].upside() if k < things.size() else false)
	var slips: Array = row["flown"]["slips"]
	lying.origin += Vector3(float(slips[0]), 0.0, float(slips[1])) * clampf((u - _fly.y) / float(row["flown"]["slipping"]), 0.0, 1.0)
	return _gone(k, e, t, lying, to)


## How it lies where it lands, before it slips.
func landed(upside: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(row["flown"]["lies"]) + (PI if upside else 0.0)) * FACE_UP, lands + Vector3(0.0, thick * 0.5, 0.0))


## Thing [param k] in the air, [param f] of its way from where it springs off to where it lands.
func flying(k: int, f: float) -> Transform3D:
	var flown: Dictionary = row["flown"]
	var from := _riding(k, _fly.x)
	var upside := k < things.size() and things[k].upside()
	var down := landed(upside)
	var round := float(flown["lies"]) + float(flown["round"]) * PI
	var over := float(flown["tumbles"]) * PI
	# coming down as it lies: the tumble alone ends off the way it lands, and what is left over is taken up along the flight
	var end := Basis(Vector3.UP, round) * from.basis.orthonormalized() * Basis(Vector3.BACK, over)
	var left := Quaternion(down.basis * end.orthonormalized().inverse())
	return Transform3D(Basis(Quaternion.IDENTITY.slerp(left, f)) * (Basis(Vector3.UP, round * f) * from.basis * Basis(Vector3.BACK, over * f)),
		from.origin.lerp(down.origin, f) + Vector3(0.0, sin(PI * f) * float(flown["high"]), 0.0))


## Where thing [param k] rides before it springs ([member rides]), from the top of the pile as it begins to.
func _riding(k: int, v: float) -> Transform3D:
	if not rides.is_valid():
		return on_pile(k)
	var at: Transform3D = rides.call(v)
	at.origin += at.basis.y.normalized() * pile.thick
	at.basis = at.basis * Basis(Vector3.UP, PI if k < things.size() and things[k].upside() else 0.0)
	var eased := float(row["flown"]["eased"])
	return on_pile(k).interpolate_with(at, smoothstep(0.0, 1.0, v / eased)) if v < eased else at


## How thing [param th], lying [param quarter] quarter turns round and turned [param over], lies once [param e] has turned it.
func _turned(th: Thing, e: Event, quarter: int, over: bool, least: int, risen: float) -> Transform3D:
	var round := 1 if e.way == "sideways" else (-1 if e.way == "upright" and quarter > least else 0)
	var to := th.lies(thick, quarter + round, not over if e.way == "over" else over)
	to.origin.y += risen
	return to


# --- held up ---------------------------------------------------------------------------------------

## Thing [param k] held to the eye at [param t]: turned over now and then between [param up], when it is fully up, and [param down], when it
## goes down; upside down when it is read reversed, or until the hand rights it ([method righting]).
func held(k: int, t: float, up := INF, down := INF) -> Transform3D:
	var spun := PI if k < things.size() and things[k].reversed else 0.0
	var right := righting(k)
	if right != null and spun == 0.0:
		spun = right.spin(t)
	var turned := 0.0 if up == INF or t < up else HeldUp.turned(looks(k, up, down), t)
	return hold.held(eye, seed, k, t, alone, turned, spun)


## When thing [param k] is turned the right way up in the hand ([method HeldUp.righted]), or null: one that came out upside down and is held
## up as it is taken (one put straight down is turned on its way). One with words on its back is turned as it comes up: its hold is for
## reading those.
func righting(k: int) -> HeldUp.Righting:
	if k >= things.size() or not things[k].righted or things[k].events.is_empty():
		return null
	var e := things[k].events[0]
	if not e.way in ["drawn", "flown"] or e.begun == INF:
		return null
	return hold.righted(seed, k, e.t0, up_at(e), until(k, 0), reads)


## Every look at thing [param k]'s back while it is held, up at [param up] and going down at [param down] ([method HeldUp.looks]): one
## righted in the hand is turned over only once it is the right way up.
func looks(k: int, up: float, down: float) -> Array[HeldUp.Look]:
	var right := righting(k)
	if right != null:
		up = maxf(up, right.done())
	return hold.looks(seed, k, up, down, reads, k == twirled())


## The one twirled on purpose ([member twirls]), or -1: one of those held long enough, drawn - the longest held where none is.
func twirled() -> int:
	if not twirls:
		return -1
	if _twirled != -2:
		return _twirled
	_twirled = -1
	var order := range(things.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "spin"])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	var longest := 0.0
	for k: int in order:
		var span := held_span(k)
		var room := span.y - span.x
		if room >= float(row["twirl_room"]):
			_twirled = k
			return _twirled
		if room > longest and room > hold.twirl_room() + 2.5:
			longest = room
			_twirled = k
	return _twirled
