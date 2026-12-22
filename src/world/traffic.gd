extends RefCounted
class_name Traffic

## Traffic - what goes down the ways of a row among others going there, each minding the rest as a driver does: a pace of its own
## that wanders, a little weaving in its lane, slowing behind whoever is slower, waiting there a while, and - where the lane it
## would pull out into is clear far enough, of those coming the other way too - passing them and pulling back in.
##
## Worked whole before it is shown, step after step over [constant LASTS] seconds, from a seed and the numbers alone, and kept as
## a picture ([method picture]: a line each, a place every [constant EVERY] seconds) its shader reads by the show's clock
## (shaders/mover.gdshaderinc): a render, a scrub and the live show see one moment. Past the end each goes on at its last pace.
##
## ONE THAT STEERS ([member Goer.steers], what a routine that steers says, [constant STEER]) goes by points: it picks the next one
## a way ahead and goes to it in one long arc. Each is a PREDICTION, on as it is going, and a CORRECTION of it: how far off its
## line it is as a share of the room it has there, some of that taken back, and a little chance. Reckoned in shares of the room,
## so it never leaves it, however long it goes and however wide the road; over the middle only while nobody comes.
##
## One coming the other way that is too wide to pass in its lane (a walker over the middle) is let by: each keeps to its own side
## as far as its lane lets it, and stops short where that is not room enough. Every row on the same streets is worked together
## ([method Movers.among_all]).
##
## A way that is no ring is gone down again from its other end. Lengths are cm, seconds and cm a second.
##
##   var all: Array[Traffic.Goer] = ...          # each on its way, where it begins, how fast it would go, how wide and long it is
##   Traffic.work(all, lengths, seed)            # each one's `told` filled
##   var image := Traffic.picture(all)
##
## Pure. Test: tests/world/traffic_unit.gd.

const LASTS := 200.0
const EVERY := 0.5
const STEP := 0.25
## The most that are worked: past them the rest go at one pace, as [Movers] has them.
const MOST := 900
## A driver's: how fast it picks up and slows (a second, a second), the gap it leaves standing and for each second of its pace,
## how much faster it goes as it passes, and how far it leaves to either side of what it passes.
const PICKS_UP := 1.3
const SLOWS := 1.9
const STANDS_OFF := 1.1
const MINDS := 1.0
const PASSING := 1.45
const BESIDE := 0.25
## The least and the most seconds one waits behind another before it looks to pass.
const WAITS := Vector2(1.5, 6.0)
## How quickly it goes over from one side to the other (a second).
const SLIDES := 1.5
## How far ahead one coming the other way is minded by one not passing, beyond their lengths and closing speed (cm).
const ONCOMING := 8.0


## How what goes about is steered: a routine's numbers ([constant Routines.DOES]).
const STEER := {"type": "record", "fields": {
	"ahead": {"type": "vec2", "length": true, "label": "Next point", "default": [18.0, 45.0],
		"blurb": "How far ahead it picks the next point it goes to, the least and the most (m): far ones make long, lazy arcs."},
	"drifts": {"type": "centimeters", "label": "Drifts", "max": 20.0, "default": 0.5,
		"blurb": "How far to either side of its line it may come (m), where its road has the room."},
	"corrects": {"type": "fraction", "label": "Corrects", "default": 0.45,
		"blurb": "How much of how far off it is gets taken back at each point: 0.1 drifts one way for a long time, 1 begins afresh at each."},
	"surges": {"type": "fraction", "label": "Surges", "default": 0.12,
		"blurb": "How much its pace comes and goes from one point to the next, a share of it."}}}


class Goer:
	extends RefCounted
	var way := 0
	var dir := 1.0
	## Where it begins along its way (cm), the pace it would go at, half its width and how long it is.
	var from := 0.0
	var pace := 3.0
	var half := 0.5
	var long := 2.0
	## How far to its right of the middle of the way it keeps.
	var keeps := 0.6
	## Whether it passes others at all.
	var passes := true
	var seed := 0
	## A place each [constant EVERY] seconds: how far it has gone from where it began, its pace, how far to its right it is, and
	## how fast that changes.
	var told := PackedVector4Array()
	var gone := 0.0
	var v := 0.0
	var right := 0.0
	var slide := 0.0
	var past: Goer = null
	var aims := 0.0
	var waited := 0.0
	var patience := 3.0
	## How it is steered ([constant STEER], its lengths cm; {} goes straight down its line), whether it minds the others, and the
	## most to its right its road has room for.
	var steers := {}
	var minds := true
	var outer := INF
	## The points it goes between: how far along each is, how far off its line there and how much quicker, as shares (-1..1).
	var from_at := 0.0
	var next_at := 0.0
	var point := Vector2.ZERO
	var next := Vector2.ZERO
	var picked := 0

	func along() -> float:
		return dir * from + gone


## Every one of [param all] worked among the others on its way, [param lengths] how long each way is.
static func work(all: Array[Goer], lengths: PackedFloat32Array, seed: int) -> void:
	var by_way := {}
	for g in all:
		g.patience = lerpf(WAITS.x, WAITS.y, _draw(seed, g.seed, 1))
		g.v = g.pace
		g.right = g.keeps
		g.aims = g.keeps
		g.gone = 0.0
		g.told.clear()
		var on: Array = by_way.get_or_add(g.way, [[], []])
		if g.minds:
			(on[0 if g.dir > 0.0 else 1] as Array).append(g)
		else:
			_way([[g], []], maxf(lengths[g.way], 1.0), seed)
	for way: int in by_way:
		var two: Array[Array] = [[], []]
		for k in 2:
			two[k] = by_way[way][k]
		_way(two, maxf(lengths[way], 1.0), seed)


# One way [param long] cm long, those going each way of it apart.
static func _way(two: Array[Array], long: float, seed: int) -> void:
	var steps := int(LASTS / STEP)
	for n in steps + 1:
		var t := float(n) * STEP
		for side in two:
			# (nearly in order already: those that passed another are put after it)
			for i in range(1, side.size()):
				var g: Goer = side[i]
				var at := fposmod(g.along(), long)
				var k := i - 1
				while k >= 0 and fposmod((side[k] as Goer).along(), long) > at:
					side[k + 1] = side[k]
					k -= 1
				side[k + 1] = g
		if n % int(EVERY / STEP) == 0:
			for side in two:
				for g: Goer in side:
					g.told.append(Vector4(g.gone, g.v, g.right, g.slide))
		for k in 2:
			for i in two[k].size():
				_mind(two[k][i], i, two[k], two[1 - k], long, t, n, seed)
		for side in two:
			for g: Goer in side:
				g.gone += g.v * STEP
				g.right += g.slide * STEP


static func _mind(g: Goer, i: int, same: Array, other: Array, long: float, t: float, n: int, seed: int) -> void:
	var own := _draw(seed, g.seed, 2) * TAU
	var would := g.pace * (1.0 + 0.1 * sin(t * 0.31 + own) + 0.06 * sin(t * 0.83 + own * 2.3))
	var at := Vector2.ZERO
	if not g.steers.is_empty():
		at = _steered(g, seed)
		would = g.pace * (1.0 + float(g.steers["surges"]) * at.y)
	if g.past != null:
		would *= PASSING
	# whoever is next ahead where it is, or is going to be
	var ahead: Goer = null
	var gap := INF
	for k in range(1, mini(same.size(), 7)):
		var o: Goer = same[(i + k) % same.size()]
		var to := fposmod(o.along() - g.along(), long) - (o.long + g.long) * 0.5
		if to > long * 0.5:
			break
		var wide := o.half + g.half + 0.08
		if o == g.past and absf(g.right - o.right) > wide * 0.45:
			continue
		if absf(g.right - o.right) < wide or g.past == null and absf(g.aims - o.right) < wide:
			ahead = o
			gap = to
			break
	var push := 1.0 - pow(g.v / maxf(would, 0.01), 4.0)
	if ahead != null:
		var leaves := STANDS_OFF + maxf(0.0, g.v * MINDS + g.v * (g.v - ahead.v) / (2.0 * sqrt(PICKS_UP * SLOWS)))
		push -= pow(leaves / maxf(gap, 0.15), 2.0)
	# (one coming at it in its own way: both stop short)
	if g.past != null:
		for o: Goer in other:
			var to := fposmod((o.along() * -1.0 - g.along()), long)
			if to < 9.0 + g.long and absf(g.right + o.right) < g.half + o.half:
				push = minf(push, -1.5)
	g.v = maxf(g.v + clampf(push * PICKS_UP, -SLOWS * 2.5, PICKS_UP) * STEP, 0.0)
	# its mind made up now and then, not at every step
	if (n + g.seed) % 3 == 0:
		if g.past == null:
			var stuck := ahead != null and ahead.pace < g.pace * 0.85 and gap < 5.0 + g.v * 2.2
			g.waited = g.waited + STEP * 3.0 if stuck else maxf(g.waited - STEP * 3.0, 0.0)
			if stuck and g.passes and g.waited > g.patience:
				var aside := ahead.right - ahead.half - g.half - BESIDE
				if _clear(g, ahead, aside, gap, same, other, long):
					g.past = ahead
					g.aims = aside
		else:
			var by := fposmod(g.along() - g.past.along() + long * 0.5, long) - long * 0.5
			if by > (g.long + g.past.long) * 0.5 + 0.8 + g.v * 0.25 or by < -12.0 - g.long:
				var free := true
				for o: Goer in same:
					if o != g and absf(o.right - g.keeps) < o.half + g.half + 0.05:
						var off := fposmod(o.along() - g.along() + long * 0.5, long) - long * 0.5
						free = free and (off > (o.long + g.long) * 0.5 + 1.0 or off < -(o.long + g.long) * 0.5 - 0.6)
				if free:
					g.past = null
					g.waited = 0.0
					g.aims = g.keeps
	var weaves := 0.07 * sin(t * 0.47 + own * 3.1) + 0.04 * sin(t * 1.13 + own * 5.7)
	var held := g.aims + weaves * minf(g.half, 0.8)
	if not g.steers.is_empty():
		held = g.aims if g.past != null else _within(g, at.x, same, other, long)
	# (one coming the other way too wide to pass it in its lane - a walker's legs over the middle: each keeps to its own side as
	# far as its lane lets it, and where that is not room enough, it stops short and waits)
	if g.past == null and g.minds:
		var room := _lane_edge(g)
		for o: Goer in other:
			var to := fposmod(-o.along() - g.along(), long)
			if to > ONCOMING + g.long + o.long + (g.v + o.v) * 3.0:
				continue
			var needs := g.half + o.half + 0.08 - o.right
			if needs <= g.right and needs <= held:
				continue
			held = maxf(held, minf(needs, room))
			if needs > room + maxf(_lane_edge(o) - o.right, 0.0) and to < 6.0 + (g.long + o.long) * 0.5 + g.v * 2.0:
				g.v = maxf(g.v - SLOWS * 2.5 * STEP, 0.0)
	var turns := SLIDES * SLIDES * (held - g.right) - 2.0 * SLIDES * g.slide
	# (it goes aside only as it goes on)
	g.slide = clampf(g.slide + turns * STEP, -0.45 * g.v, 0.45 * g.v)


# How far to its right [param g] can go to let one coming the other way by: its lane's edge, where its road has room.
static func _lane_edge(g: Goer) -> float:
	return minf(g.outer, maxf(g.keeps, 2.0 * g.keeps - g.half))


# Where [param g] is between the two points it goes by, as shares: how far off its line, how much quicker. Come to one, the next
# is picked: on as it is, less some of how far off it is, and a chance as large as keeps it as much about as before.
static func _steered(g: Goer, seed: int) -> Vector2:
	while g.gone >= g.next_at:
		var ahead: Vector2 = g.steers["ahead"]
		var back := clampf(float(g.steers["corrects"]), 0.0, 1.0)
		g.from_at = g.next_at
		g.point = g.next
		g.picked += 1
		g.next_at += maxf(lerpf(ahead.x, ahead.y, _draw(seed, g.seed, 10 + g.picked * 3)), 0.5)
		var chance := Vector2(_draw(seed, g.seed, 11 + g.picked * 3), _draw(seed, g.seed, 12 + g.picked * 3)) * 2.0 - Vector2.ONE
		g.next = (g.point * (1.0 - back) + chance * sqrt(back * (2.0 - back))).clamp(-Vector2.ONE, Vector2.ONE)
	var u := clampf((g.gone - g.from_at) / (g.next_at - g.from_at), 0.0, 1.0)
	return g.point.lerp(g.next, u * u * u * (u * (u * 6.0 - 15.0) + 10.0))


# How far to its right [param g] goes, [param off] its line as a share of the room it has to that side: to the edge, over the
# middle while nobody comes, and never into who is alongside.
static func _within(g: Goer, off: float, same: Array, other: Array, long: float) -> float:
	var drifts := float(g.steers["drifts"])
	var out := minf(g.keeps + drifts, g.outer)
	var into := g.keeps - drifts
	for o: Goer in other:
		if fposmod(-o.along() - g.along(), long) < 10.0 + g.long + o.long + (g.v + o.v) * 4.0:
			into = maxf(into, g.half + 0.06)
			break
	for o: Goer in same:
		if o == g:
			continue
		var by := fposmod(o.along() - g.along() + long * 0.5, long) - long * 0.5
		if absf(by) < (o.long + g.long) * 0.5 + 3.0 + absf(o.v - g.v) * 3.0 and absf(o.keeps - g.keeps) > 0.2:
			var between := (o.keeps + g.keeps) * 0.5
			if o.keeps > g.keeps:
				out = minf(out, between - g.half - 0.03)
			else:
				into = maxf(into, between + g.half + 0.03)
	into = minf(into, maxf(g.keeps, minf(g.half + 0.06, g.outer)))
	out = maxf(out, minf(g.keeps, into))
	return g.keeps + off * ((out - g.keeps) if off > 0.0 else (g.keeps - into)) if into <= g.keeps else into


# Whether [param g] may pass [param o], [param gap] ahead, [param aside] to its right of the middle: nobody there alongside it, or
# come up from behind, or coming the other way before it is back in.
static func _clear(g: Goer, o: Goer, aside: float, gap: float, same: Array, other: Array, long: float) -> bool:
	var fast := g.pace * PASSING
	var takes := (gap + o.long + g.long + 4.0) / maxf(fast - o.v, 0.4) + 1.5
	if takes > 16.0:
		return false
	for k: Goer in same:
		if k == g or k == o:
			continue
		var off := fposmod(k.along() - g.along() + long * 0.5, long) - long * 0.5
		if k.past != null and absf(off) < 14.0:
			return false
		if absf(k.right - aside) < k.half + g.half + 0.1 and off > -g.long - 3.0 - k.v and off < maxf(fast - k.v, 0.0) * takes \
			+ g.long + 2.0:
			return false
		# (and room for it in front of the one it passes)
		var past := fposmod(k.along() - o.along(), long)
		if past < o.long + g.long + 4.0 and absf(k.right - g.keeps) < k.half + g.half and k.v < o.v * 1.1 + 0.5:
			return false
	for k: Goer in other:
		if absf(aside + k.right) < k.half + g.half + 0.15:
			if fposmod(-k.along() - g.along(), long) < (fast + maxf(k.v, k.pace)) * takes + 4.0:
				return false
	return true


## What every one of [param all] was [member Goer.told], a line each (m).
static func picture(all: Array[Goer]) -> Image:
	var wide := int(LASTS / EVERY) + 1
	var data := PackedFloat32Array()
	data.resize(wide * maxi(all.size(), 1) * 4)
	for k in all.size():
		for i in mini(all[k].told.size(), wide):
			var p := all[k].told[i] * 0.01
			var at := (k * wide + i) * 4
			data[at] = p.x
			data[at + 1] = p.y
			data[at + 2] = p.z
			data[at + 3] = p.w
	return Image.create_from_data(wide, maxi(all.size(), 1), false, Image.FORMAT_RGBAF, data.to_byte_array())


## Where [param g] is at show time [param t]: how far it has gone, its pace, how far to its right and how fast that changes (cm):
## what the shader works.
static func at(g: Goer, t: float) -> Vector4:
	var last := g.told.size() - 1
	var f := clampf(t / EVERY, 0.0, float(last))
	var i := mini(int(f), last - 1)
	var u := f - float(i)
	var a := g.told[i]
	var b := g.told[i + 1]
	var past := maxf(t - float(last) * EVERY, 0.0)
	return Vector4(_between(a.x, a.y, b.x, b.y, u) + b.y * past, lerpf(a.y, b.y, u), _between(a.z, a.w, b.z, b.w, u),
		lerpf(a.w, b.w, u))


static func _between(a: float, va: float, b: float, vb: float, u: float) -> float:
	var u2 := u * u
	var u3 := u2 * u
	return a * (2.0 * u3 - 3.0 * u2 + 1.0) + va * EVERY * (u3 - 2.0 * u2 + u) + b * (3.0 * u2 - 2.0 * u3) + vb * EVERY * (u3 - u2)


static func _draw(seed: int, who: int, what: int) -> float:
	return float(absi(hash([seed, who, what])) % 9973) / 9973.0
