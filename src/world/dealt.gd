extends RefCounted
class_name Dealt

## Dealt - flat things taken one after another from where they wait and shown, laid and turned, as a row of `data/dealt/` ([constant
## SCHEMA]) times it: cards off a deck, prints out of a box. Each thing ([class Thing]) has its place and its own line of events ([class
## Event]), read off the acts as they fell ([method read]), and where it is at any moment follows from that alone ([method pose]):
##
##   taken     drawn off the top of the pile ([DealtPile]) and turned over, or pulled up out of the hollow it is kept in ([DrawnOut]) -
##             then held up (`drawn`) or put straight down (`dealt`)
##   swept     off the pile and along the top to its place, low, turning face up on the way, each a beat behind the last
##   flown     out of the pile on its own, from where it rides there ([member rides]) or thrown out of a mixing ([member thrown]): it
##             lands, lies a moment, and is picked up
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
	"drawn": {"type": "record", "default": {}, "blurb": "Taken to be held up: when each part of it is done (seconds).", "fields": {
		"finds": {"type": "seconds", "default": 0.45, "blurb": "The pile is squared, or the hand finds it."},
		"off": {"type": "seconds", "default": 1.0, "blurb": "It is slid off the top..."},
		"slide": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.004, 0.05], "blurb": "...this far up and toward the viewer (meters)."},
		"over": {"type": "seconds", "default": 1.9, "blurb": "It is turned over..."},
		"lift": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.085, 0.035], "blurb": "...this far up and toward the viewer (meters)."},
		"up": {"type": "seconds", "default": 2.8, "blurb": "It is up."},
		"beside": {"type": "pair", "min": 0.0, "max": 60.0, "default": [2.6, 3.4], "blurb": "What goes beside it comes in between these."}}},
	"dealt": {"type": "seconds", "default": 1.9, "blurb": "Taken and put straight down: how long."},
	"swept": {"type": "record", "default": {}, "blurb": "Along the top to its place.", "fields": {
		"secs": {"type": "seconds", "default": 1.45, "blurb": "How long each is."},
		"flat": {"type": "fraction", "default": 0.25, "blurb": "It turns over only past this much of its way, or it would cross the one behind it."},
		"high": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.018, "blurb": "How high it arcs (meters)."}}},
	"flown": {"type": "record", "default": {}, "blurb": "Out of the pile on its own: when each part of it is done (seconds).", "fields": {
		"mixed": {"type": "seconds", "default": 2.4, "blurb": "The pile is done being mixed."},
		"eased": {"type": "seconds", "default": 0.35, "blurb": "It rides there, from the top of the pile."},
		"fly": {"type": "pair", "min": 0.0, "max": 60.0, "default": [1.15, 2.25], "blurb": "It springs, and lands."},
		"high": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.13, "blurb": "How high it flies (meters)."},
		"round": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.3, "blurb": "How many half turns it goes round in the air..."},
		"tumbles": {"type": "number", "min": 0.0, "max": 20.0, "default": 3.0, "blurb": "...and end over end."},
		"lies": {"type": "number", "min": -3.2, "max": 3.2, "default": 0.6, "blurb": "How it lies there (radians)."},
		"slips": {"type": "pair", "min": -1.0, "max": 1.0, "default": [0.006, 0.004], "blurb": "How far it slips as it lands (meters)..."},
		"slipping": {"type": "seconds", "default": 0.4, "blurb": "...and how long."},
		"rests": {"type": "seconds", "default": 3.3, "blurb": "It is picked up after this."},
		"up": {"type": "seconds", "default": 4.3, "blurb": "It is up."},
		"arc": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.03, "blurb": "How high it arcs on its way up (meters)."},
		"beside": {"type": "pair", "min": 0.0, "max": 60.0, "default": [4.2, 5.0], "blurb": "What goes beside it comes in between these."}}},
	"shown": {"type": "record", "default": {}, "blurb": "Picked up from where it lies: when each part of it is done (seconds).", "fields": {
		"slid": {"type": "seconds", "default": 0.45, "blurb": "It is out from under what lies on it."},
		"up": {"type": "seconds", "default": 1.1, "blurb": "It is up."},
		"arc": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.025, "blurb": "How high it arcs on its way (meters)."},
		"beside": {"type": "pair", "min": 0.0, "max": 60.0, "default": [0.9, 1.6], "blurb": "What goes beside it comes in between these."}}},
	"laid": {"type": "record", "default": {}, "blurb": "Down into its place.", "fields": {
		"secs": {"type": "seconds", "default": 1.7, "blurb": "How long it takes."},
		"moves": {"type": "pair", "min": 0.0, "max": 60.0, "default": [0.15, 1.45], "blurb": "It is on its way between these..."},
		"settles": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.002, "blurb": "...and let down the last of it (meters)."},
		"beside": {"type": "seconds", "default": 0.5, "blurb": "What was beside it is gone."}}},
	"turned": {"type": "record", "default": {}, "blurb": "Where it lies.", "fields": {
		"secs": {"type": "seconds", "default": 0.8, "blurb": "How long a quarter turn takes."},
		"high": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.003, "blurb": "...and how high it is lifted (meters)."},
		"over_secs": {"type": "seconds", "default": 1.1, "blurb": "How long one is turned over for."},
		"over_high": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.03, "blurb": "...and how high it is lifted (meters)."}}},
	"pile": {"type": "record", "default": {}, "blurb": "The pile they are taken off.", "fields": DealtPile.FIELDS},
	"twirl_room": {"type": "seconds", "default": 12.0, "blurb": "One twirled on purpose is one held at least this long, or else the longest held."}}}

## What an event does with its thing: a move's `way` ([Moves]), and `laid`, which the next act does to the one held up.
const WAYS: PackedStringArray = ["", "drawn", "flown", "dealt", "swept", "shown", "laid", "sideways", "upright", "over"]


## One thing done with a thing: begun at `t0` at the pace `s`, its own phases after `off` seconds (what goes first: the one held up
## before it laid, the pile pushed aside) and, where it is one of a run, `wait` more.
class Event extends RefCounted:
	var way := ""
	var t0 := 0.0
	var s := 1.0
	var off := 0.0
	var wait := 0.0

	func _init(of_way := "", from := 0.0, pace := 1.0, after := 0.0, run := 0.0) -> void:
		way = of_way
		t0 = from
		s = maxf(pace, 0.05)
		off = after
		wait = run

	## When its own second [param u] is (show time).
	func at(u: float) -> float:
		return t0 + (off + u) * s

	## Its own seconds at show time [param t].
	func now(t: float) -> float:
		return (t - t0) / s - off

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


## A thing thrown out of a mixing of the whole pile: which of its slots it was, when it leaves and lands, when the mixing is gathered,
## and where that slot is at a show time (`pose`: `(t: float) -> Transform3D`).
class Thrown extends RefCounted:
	var slot := -1
	var leaves := 0.0
	var lands := 0.0
	var gathered := 0.0
	var pose: Callable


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
var thrown: Thrown = null
# The acts as they fell ([method read]): when the source is opened, the pile begins to be mixed, the first is taken, and all lie there.
var opening := INF
var mixes := INF
var ends := INF
var first: Event = null
var searches: Array[Event] = []
var _moves: Moves
var _twirled := -2
var _finds := 0.45
var _off := 1.0
var _slide := Vector3.ZERO
var _over := 1.9
var _lift := Vector3.ZERO
var _drawn_up := 2.8
var _dealt := 1.9
var _swept := 1.45
var _swept_flat := 0.25
var _swept_high := 0.0
var _fly := Vector2.ZERO
var _rests := 0.0
var _flown_up := 0.0
var _shown_slid := 0.0
var _shown_up := 0.0
var _laid := 0.0
var _laid_moves := Vector2.ZERO
static var _rows := {}


func _init(of_row: Dictionary) -> void:
	row = of_row
	hold = HeldUp.of(String(row["holds"]))
	_moves = Moves.of(String(row["moves"]))
	pile = DealtPile.new(row["pile"])
	var drawn: Dictionary = row["drawn"]
	_finds = float(drawn["finds"])
	_off = float(drawn["off"])
	_slide = Vector3(0.0, float(drawn["slide"][0]), float(drawn["slide"][1]))
	_over = float(drawn["over"])
	_lift = Vector3(0.0, float(drawn["lift"][0]), float(drawn["lift"][1]))
	_drawn_up = float(drawn["up"])
	_dealt = float(row["dealt"])
	var swept: Dictionary = row["swept"]
	_swept = float(swept["secs"])
	_swept_flat = float(swept["flat"])
	_swept_high = float(swept["high"])
	var flown: Dictionary = row["flown"]
	_fly = Vector2(float(flown["fly"][0]), float(flown["fly"][1]))
	_rests = float(flown["rests"])
	_flown_up = float(flown["up"])
	_shown_slid = float(row["shown"]["slid"])
	_shown_up = float(row["shown"]["up"])
	_laid = float(row["laid"]["secs"])
	_laid_moves = Vector2(float(row["laid"]["moves"][0]), float(row["laid"]["moves"][1]))


## Things dealt as row [param key] of `data/dealt/` says.
static func of(key: String) -> Dealt:
	if not _rows.has(key):
		_rows[key] = Data.read("dealt", key)
	return Dealt.new(_rows[key])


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
			things[up].events.append(Event.new("laid", t0, s))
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
					things[j].events.append(Event.new(move.way, t0, s, off, move.each * float(j - k)))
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
	match e.way:
		"drawn":
			return e.at(_drawn_up)
		"flown":
			return e.at(_flown_up)
		"shown":
			return e.at(_shown_up)
	return INF


## When [param e] has its thing down, in its place: INF for one that does not.
func down_at(e: Event) -> float:
	match e.way:
		"dealt":
			return e.at(_dealt)
		"swept":
			return e.at(e.wait + _swept)
		"laid":
			return e.at(_laid)
	return INF


## When what [param e] does with a thing lying there is done.
func turned_at(e: Event) -> float:
	return e.at(float(row["turned"]["over_secs" if e.way == "over" else "secs"]))


## When thing [param k] held up by its event [param i] goes down again: the next one's beginning where it lays it, else INF.
func until(k: int, i: int) -> float:
	var ev := things[k].events
	return ev[i + 1].t0 if i + 1 < ev.size() and ev[i + 1].way == "laid" else INF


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
	return e.at(e.wait) if e != null and e.off_the_top() and e.t0 < INF else INF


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
		if e == null or t < (e.at(e.wait) if e.off_the_top() else e.t0):
			return things[k].upside()
	return not things.is_empty() and things[-1].upside()


## Where the pile is at [param t]: pushed aside once it is squared - or, for one flown out of it, once it is mixed, [member thrown] out of
## a mixing once that is gathered.
func pile_at(t: float) -> Vector3:
	if first == null:
		return pile.middle
	var from := first.t0 + (float(row["flown"]["mixed"]) if first.way == "flown" else _finds) * first.s
	if thrown != null:
		from = thrown.gathered
	var crowded := INF
	if pile.aside_for >= 0 and pile.aside_for < things.size():
		var e := things[pile.aside_for].taken()
		crowded = e.at(0.0) if e != null else INF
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
		if e.t0 == INF or t < e.t0:
			break
		if e.way == "shown":
			if t >= e.at(_shown_slid):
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
		if t >= ev[i].t0 and ev[i].t0 < INF:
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
	to.since = e.t0
	var lying := th.lies(thick, quarter, over)
	lying.origin.y += _risen(k, minf(t, e.at(0.0)) if e.way == "shown" else t)
	var presented := Transform3D.IDENTITY
	if e.way in ["drawn", "flown", "shown"]:
		presented = held(k, t, up_at(e), until(k, cur))
	if u < 0.0 and e.takes() and e.way != "swept":
		# the one before is still going down: this one waits
		to.xf = waits(k)
		to.visible = th.kept or e.way == "flown"
		return
	match e.way:
		"drawn":
			to.xf = _taken(k, u, presented, _drawn_up)
			to.up = true
			to.beside = _in(u, row["drawn"]["beside"])
		"flown":
			var mixing := thrown != null and first != null and e.t0 == first.t0
			if mixing and t < thrown.leaves:
				to.visible = false      # one of the pile's own until then
				return
			to.xf = _thrown(u, t, e, presented) if mixing else _flown(k, u, presented)
			to.up = true
			to.beside = _in(u, row["flown"]["beside"])
		"dealt":
			to.xf = _taken(k, u, lying, _dealt)
		"swept":
			var v := u - e.wait
			to.xf = waits(k) if v < 0.0 else _swept_to(k, v, lying)
			to.visible = v >= 0.0 or th.kept
		"shown":
			to.xf = _picked_up(k, u, lying, presented, e)
			to.up = u >= 0.0
			to.beside = _in(u, row["shown"]["beside"])
		"laid":
			to.xf = _laid_down(th, u, held(k, e.t0, was_up, e.t0), lying)
			var gone := float(row["laid"]["beside"])
			if u < gone:
				to.beside = 1.0 - smoothstep(0.0, 1.0, u / gone)
			if was_taken >= 0:
				to.since = ev[was_taken].t0
		_:
			to.xf = _turned(th, u, e, lying, quarter, over, least, _risen(k, t))


static func _in(u: float, between: Array) -> float:
	var a := float(between[0])
	return smoothstep(0.0, 1.0, clampf((u - a) / (float(between[1]) - a), 0.0, 1.0)) if u >= a else 0.0


## Taken from where it waits to [param to], [param u] seconds into a taking [param secs] long: off the pile and turned over, or pulled up
## out of its hollow.
func _taken(k: int, u: float, to: Transform3D, secs: float) -> Transform3D:
	var v := u * _drawn_up / maxf(secs, 0.05)
	return _pulled(k, v, to) if things[k].kept else _drawn(k, v, to)


func _drawn(k: int, v: float, to: Transform3D) -> Transform3D:
	var top := on_pile(k)
	if v < _finds:
		return top
	if v < _off:
		top.origin += _slide * smoothstep(0.0, 1.0, (v - _finds) / (_off - _finds))
		return top
	var slid := Transform3D(top.basis, top.origin + _slide)
	var lifted := slid.origin + _lift
	if v < _over:
		var f := smoothstep(0.0, 1.0, (v - _off) / (_over - _off))
		return Transform3D(slid.basis * Basis(Vector3.BACK, PI * f), slid.origin.lerp(lifted, f))
	if v < _drawn_up:
		return Transform3D(slid.basis * FACE_UP, lifted).interpolate_with(to, smoothstep(0.0, 1.0, (v - _over) / (_drawn_up - _over)))
	return to


## Out of its hollow: in its place while the hand finds it, then up and on to [param to] ([DrawnOut]).
func _pulled(k: int, v: float, to: Transform3D) -> Transform3D:
	var at := things[k].kept_at
	if v < _finds:
		return at
	if v < _over:
		return out.raised(at, (v - _finds) / (_over - _finds))
	if v < _drawn_up:
		return out.out_of(at, to, (v - _over) / (_drawn_up - _over), absf(to.basis.y.normalized().y) > 0.9)
	return to


## Along the top to [param to], [param v] seconds into its own slide - or pulled up out of its hollow first.
func _swept_to(k: int, v: float, to: Transform3D) -> Transform3D:
	if things[k].kept:
		return _pulled(k, v * _drawn_up / _swept, to)
	if v >= _swept:
		return to
	var from := on_pile(k)
	var f := smoothstep(0.0, 1.0, clampf(v / _swept, 0.0, 1.0))
	var b := Basis(from.basis.orthonormalized().slerp(to.basis.orthonormalized(), smoothstep(_swept_flat, 1.0, f)))
	# Turning over, its lower edge keeps to the line it travels: at its middle's height, the tilted thing would cut into what it left and
	# what it comes to lie on
	return Transform3D(b, from.origin.lerp(to.origin, f)
		+ Vector3(0.0, sin(PI * f) * _swept_high + (size.x * absf(b.x.y) + size.y * absf(b.z.y)) * 0.5, 0.0))


## Out of the pile on its own, [param u] seconds in: riding there, springing off it, flying to land face up, lying there a moment, then
## picked up and [param to].
func _flown(k: int, u: float, to: Transform3D) -> Transform3D:
	if u < _fly.x:
		return _riding(k, u)
	if u < _fly.y:
		return flying(k, (u - _fly.x) / (_fly.y - _fly.x))
	var lying := landed(things[k].upside() if k < things.size() else false)
	var slips: Array = row["flown"]["slips"]
	lying.origin += Vector3(float(slips[0]), 0.0, float(slips[1])) * clampf((u - _fly.y) / float(row["flown"]["slipping"]), 0.0, 1.0)
	return _up_from(lying, u, to)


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


func _up_from(lying: Transform3D, u: float, to: Transform3D) -> Transform3D:
	if u < _rests:
		return lying
	if u < _flown_up:
		var f := smoothstep(0.0, 1.0, (u - _rests) / (_flown_up - _rests))
		var xf := lying.interpolate_with(to, f)
		xf.origin.y += sin(PI * f) * float(row["flown"]["arc"])
		return xf
	return to


## Where thing [param k] rides before it springs ([member rides]), from the top of the pile as it begins to.
func _riding(k: int, v: float) -> Transform3D:
	if not rides.is_valid():
		return on_pile(k)
	var at: Transform3D = rides.call(v)
	at.origin += at.basis.y.normalized() * pile.thick
	at.basis = at.basis * Basis(Vector3.UP, PI if k < things.size() and things[k].upside() else 0.0)
	var eased := float(row["flown"]["eased"])
	return on_pile(k).interpolate_with(at, smoothstep(0.0, 1.0, v / eased)) if v < eased else at


## Out of a mixing of the whole pile ([member thrown]): the slot it was, lying where it fell until it is picked up.
func _thrown(u: float, t: float, e: Event, to: Transform3D) -> Transform3D:
	return _up_from(_as_one(thrown.pose.call(t if u < _rests else e.t0 + _rests * e.s)), u, to)


## A slot's pose for the thing itself: as thick as it is, not as it lies in the pile.
func _as_one(xf: Transform3D) -> Transform3D:
	xf.basis.y = xf.basis.y * (pile.thick / thick)
	return xf


## Picked up from where it lies: out from under whatever lies on it first, along the top; then up.
func _picked_up(k: int, u: float, lying: Transform3D, to: Transform3D, e: Event) -> Transform3D:
	if u < 0.0:
		return lying
	if u >= _shown_up:
		return to
	var clear := _slid_out(k, lying, e.at(0.0))
	var slid := 0.0 if clear.is_equal_approx(lying) else _shown_slid
	if u < slid:
		return lying.interpolate_with(clear, smoothstep(0.0, 1.0, u / slid))
	var f := smoothstep(0.0, 1.0, (u - slid) / (_shown_up - slid))
	var xf := clear.interpolate_with(to, f)
	xf.origin.y += sin(PI * f) * float(row["shown"]["arc"])
	return xf


func _laid_down(th: Thing, u: float, from: Transform3D, lying: Transform3D) -> Transform3D:
	if u >= _laid:
		return lying
	var way := clampf((u - _laid_moves.x) / (_laid_moves.y - _laid_moves.x), 0.0, 1.0)
	var f := smoothstep(0.0, 1.0, way)
	var xf := from.interpolate_with(lying, f)
	xf.origin.y += out.arc(from, lying, f)
	if th.back:
		xf = out.into(from, lying, way)
	if u > _laid_moves.y:
		xf.origin.y += (1.0 - clampf((u - _laid_moves.y) / (_laid - _laid_moves.y), 0.0, 1.0)) * float(row["laid"]["settles"])
	return xf


func _turned(th: Thing, u: float, e: Event, lying: Transform3D, quarter: int, over: bool, least: int, risen: float) -> Transform3D:
	if u <= 0.0:
		return lying
	var whole := e.way == "over"
	var round := 1 if e.way == "sideways" else (-1 if e.way == "upright" and quarter > least else 0)
	var to := th.lies(thick, quarter + round, not over if whole else over)
	to.origin.y += risen
	var f := smoothstep(0.0, 1.0, clampf(u / float(row["turned"]["over_secs" if whole else "secs"]), 0.0, 1.0))
	var xf := lying.interpolate_with(to, f)
	xf.origin.y += sin(PI * f) * float(row["turned"]["over_high" if whole else "high"])
	return xf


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
	if not e.way in ["drawn", "flown"] or e.t0 == INF:
		return null
	return hold.righted(seed, k, e.at(0.0), up_at(e), until(k, 0), reads)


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
