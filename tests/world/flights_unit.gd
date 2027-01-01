extends "res://tests/unit_ok_case.gd"

## Small agents flying their routines over a city (src/world/flights.gd): a unit of tests/world/cities_units_check.gd
## (`-- --only=flights_unit`)
##
## - THE THREE DRAGONS FLY AS THEY DID: a note's three (their numbers and colors as it keeps them) fly the same routines from
##   the same moments, their heads in the same places at pinned moments, with a cloud deck and without (control: one of them
##   coming a second more often, they do not).
## - A routine is a file (data/routines/): one written beside the tests, chaining tracks there are, is flown as its chain says
##   with no code (control: one naming a track there is not is a problem the loader says).
## - Pure: the same number, agents and box give the same spines at the same moments, a later horizon only adding to the end
##   (control: another number gives others).
## - Every kind of routine is flown across a long show under a cloud deck by three agents, the first a formation; up in the deck,
##   the lead weaves in and out of its floor, and now and then a routine marked high is flown at its height (control: with no
##   deck, none of it).
## - Every spine point is finite, within reach of the city and never in the ground; over the city's box, never down among what
##   stands (control: against a box a meter taller, they are).
## - Each flight arrives from outside the city's box and leaves it (control: a visit's hover point is inside it).
## - A formation keeps its spacing (control: a swirl's agents' distances from one another swing widely).
## - The body follows the head's path, as long as the agent (control: a spine from later lies off the path flown so far).
## - A hover stays near its point a while (control: on its way in, it is far from it).
## - A chain hands over where each track ends: position, speed and heading go on without a jump at every track's start
##   (control: two ways flown apart and switched at a moment jump there).
## - Every kind's chain names tracks there are, a keep and a start there are (control: an unknown track lays nothing and says so).
## - An agent that flies no routine never comes (control: the same agent flying them comes).
## - Each agent wanders off its track, smoothly, no further than its wander says (control: with no wander, none).
## - Where the shots are known ahead, one crosses the frame in a shot of its own at least once: in at one side and out at the
##   other, the sky its own meanwhile (control: the plan alone is never in a frame that looks elsewhere, and where what stands is
##   in the way there is no crossing).
## - On the very moment of a cut each flies what the next shot has of it (control: just before, what the last one had).
##
## ## script errors: 1
##
## Group: cities

const BOX := AABB(Vector3(-1.2, 0.0, -1.2), Vector3(2.4, 0.3, 2.4))
## A cloud deck as one answers `cloud_deck`: a band over the city, a little past its box.
const DECK := AABB(Vector3(-1.5, 1.1, -1.5), Vector3(3.0, 0.7, 3.0))
const SEED := 671212
const LONG := 3600.0
## A note's three dragons, as it keeps them, their lengths and speeds said (cm: a place drawn as its things are).
const DRAGONS := [{"name": "Dragon", "seed": 638567, "length": 31.0, "speed": 35.0, "height": 41.0, "color": "#f2b631",
	"mane_color": "#d8322b"},
	{"name": "Dragon 2", "seed": 893527, "length": 31.5, "speed": 37.5, "height": 43.0, "color": "#d8322b",
		"mane_color": "#1fae7c"},
	{"name": "Dragon 3", "seed": 819242, "length": 30.0, "speed": 42.5, "height": 45.0, "color": "#1fae7c",
		"mane_color": "#f2b631"}]
## The dragons' first appearances in an episode numbered [constant SEED], with no deck and under [constant DECK]: each routine and
## when it starts (s).
const FIRST := {false: ["formation", 14.6025, "visit", 61.4830, "helix", 128.1849, "visit", 185.9233, "twine", 245.3318, "swirl",
	288.8649, "helix", 335.6715, "swirl", 391.7750],
	true: ["formation", 14.6025, "visit", 61.4830, "helix", 128.1849, "visit", 185.9233, "chase", 245.3318, "clouds", 292.9065,
		"chase", 357.4098, "twine", 399.5880]}
## Where each dragon's head is at moments of those: [show time (s), the dragon, where (m)].
const HEADS := {false: [[27.4, 0, Vector3(-0.007175, 0.563427, 0.242478)], [27.4, 1, Vector3(-0.274809, 0.613305, 0.43387)],
	[27.4, 2, Vector3(-0.012355, 0.560243, 0.707072)], [74.28, 0, Vector3(0.682425, 0.564181, 0.211112)],
	[74.28, 1, Vector3(-0.605861, 0.49582, -0.049091)], [140.98, 1, Vector3(-0.329597, 0.562221, -0.74751)],
	[140.98, 2, Vector3(-0.216961, 0.582125, -0.686701)], [198.72, 0, Vector3(-0.2519, 0.69322, 0.092346)],
	[198.72, 2, Vector3(-0.377139, 0.497696, 0.385084)], [258.13, 0, Vector3(-0.440228, 0.58677, 0.755764)],
	[258.13, 1, Vector3(-0.430316, 0.498587, 0.895581)], [258.13, 2, Vector3(-0.416577, 0.629861, 0.895988)],
	[301.66, 1, Vector3(-0.131906, 0.50601, 0.214334)], [301.66, 2, Vector3(-0.416054, 0.527527, -0.306689)]],
	true: [[27.4, 0, Vector3(-0.007175, 0.563427, 0.242478)], [27.4, 1, Vector3(-0.274809, 0.613305, 0.43387)],
		[27.4, 2, Vector3(-0.012355, 0.560243, 0.707072)], [74.28, 0, Vector3(0.682425, 1.388181, 0.211112)],
		[74.28, 1, Vector3(-0.605861, 1.31682, -0.049091)], [140.98, 1, Vector3(-0.329597, 0.562221, -0.74751)],
		[140.98, 2, Vector3(-0.216961, 0.582125, -0.686701)], [198.72, 0, Vector3(-0.2519, 0.69322, 0.092346)],
		[198.72, 2, Vector3(-0.377139, 0.497696, 0.385084)], [258.13, 0, Vector3(-0.138654, 1.407262, 0.100739)],
		[258.13, 1, Vector3(0.280816, 1.383718, 0.302968)], [258.13, 2, Vector3(-0.524053, 1.409406, 0.299655)],
		[305.71, 1, Vector3(0.45717, 1.126612, -0.512174)], [305.71, 2, Vector3(0.039003, 1.12298, -0.319582)]]}
## How long, fast and high three agents of a unit's own are (cm).
const THREE := [{"length": 35.0, "speed": 44.5, "height": 49.0}, {"length": 29.0, "speed": 38.5, "height": 42.0},
	{"length": 32.0, "speed": 40.0, "height": 43.0}]
const FIXTURES := "res://tests/fixtures/routines/"


func _init() -> void:
	_dragons()
	_written()
	var fliers := _three()
	var over := Flights.over_of(fliers[0], BOX)
	var plain := Flights.plan(SEED, fliers, BOX, LONG)
	var decked := Flights.over_of(fliers[0], BOX, DECK)
	var plan := Flights.plan(SEED, fliers, BOX, LONG, DECK)
	_pure(fliers, plain, over)
	_routines(plan)
	_clouds(plan, plain)
	_bounds(plain, over)
	_bounds(plan, decked)
	_ends(plan, decked)
	_formation(plan, decked)
	_follows(plan, decked)
	_hover(plan)
	_chains(plan)
	_rows()
	_idle(fliers)
	_wander(plan, fliers)
	_bend(plan)
	_before_eye()
	_slow()
	_at_cuts()
	quit(1 if _fails > 0 else 0)


## Three agents as a note keeps them at their defaults, each its own number.
func _three() -> Array[Flights.Flier]:
	var out: Array[Flights.Flier] = []
	for k in 3:
		out.append(SmallAgent.flier(SmallAgent.values_of({"name": "Dragon %d" % k, "seed": 11 + k}.merged(THREE[k]))))
	return out


## The plan of the note's three dragons ([param specs], [constant DRAGONS] where none are handed) in an episode numbered [constant
## SEED], under [constant DECK] where [param decked]; how it is not as [constant FIRST] and [constant HEADS] pin it, a line each.
func _unpinned(decked: bool, specs: Array = DRAGONS) -> Array:
	var fliers: Array[Flights.Flier] = []
	var kept := SmallAgent.clean_list(specs)
	for spec: Dictionary in kept:
		fliers.append(SmallAgent.flier(SmallAgent.values_of(spec)))
	var plan := Flights.plan(SmallAgent.plan_seed(SEED, kept), fliers, BOX, LONG, DECK if decked else AABB())
	var bad: Array = []
	var first: Array = FIRST[decked]
	for i in first.size() / 2:
		if i >= plan.size() or plan[i].routine != first[2 * i] or absf(plan[i].start - float(first[2 * i + 1])) > 1e-4:
			bad.append("appearance %d: %s" % [i, ("%s@%.4f" % [plan[i].routine, plan[i].start]) if i < plan.size() else "none"])
	for h: Array in HEADS[decked]:
		var f := Flights.flying(plan, int(h[1]), float(h[0]))
		if f == null or f.at(float(h[0])).distance_to(h[2]) > 1e-5:
			bad.append("dragon %d at %.2f: %s" % [int(h[1]), float(h[0]), str(f.at(float(h[0]))) if f != null else "not up"])
	return bad


func _dragons() -> void:
	var plain := _unpinned(false)
	var decked := _unpinned(true)
	_ok(plain.is_empty() and decked.is_empty(),
		"the note's three dragons fly as they did: the same routines from the same moments, their heads where they were, with a deck and without (%s)"
		% str((plain + decked).slice(0, 3)))
	var sooner: Array = DRAGONS.duplicate(true)
	sooner[1]["often"] = float(SmallAgent.values_of(sooner[1])["often"]) - 1.0
	_ok(not _unpinned(false, sooner).is_empty(), "the control: one of them coming a second more often, they do not")


func _written() -> void:
	var path := FIXTURES + "rounds.json"
	var f := SmallAgent.flier(SmallAgent.values_of({"name": "Rounder", "seed": 9, "length": 31.5, "speed": 38.0, "height": 55.0}))
	f.weights = {path: 1.0}
	var one: Array[Flights.Flier] = [f]
	var plan := Flights.plan(SEED, one, BOX, 900.0)
	var chain: Array = Flights.row(path)["chain"]
	var flown := not plan.is_empty() and plan.all(func(a: Flights.Appearance) -> bool:
		return a.routine == path and (a.flights[0] as Flights.Flight).tracks == PackedStringArray(chain))
	_ok(flown,
		"a routine written in a file beside the tests is flown as its chain says, with no code (%d appearances)" % plan.size())
	var astray := FIXTURES + "astray.json"
	var said := Schema.problems(Data.parsed(astray, Routines.SCHEMA), Routines.SCHEMA, astray, Data.catalogs(true))
	_ok(said.size() == 1 and said[0].contains("somersault"),
		"the control: one naming a track there is not is a problem the loader says (%s)" % ", ".join(said))


## The first appearance of [param routine] in [param plan], null for none.
func _first(plan: Array[Flights.Appearance], routine: String) -> Flights.Appearance:
	for a in plan:
		if a.routine == routine:
			return a
	return null


func _pure(fliers: Array[Flights.Flier], plan: Array[Flights.Appearance], over: Flights.Over) -> void:
	var again := Flights.plan(SEED, fliers, BOX, 600.0)
	var other := Flights.plan(SEED + 1, fliers, BOX, 600.0)
	var same := true
	var differs := false
	var t := 0.0
	while t < 600.0:
		for k in fliers.size():
			var a := Flights.flying(plan, k, t)
			var b := Flights.flying(again, k, t)
			var c := Flights.flying(other, k, t)
			if (a == null) != (b == null):
				same = false
			elif a != null:
				same = same and Flights.spine(a, t, over.size) == Flights.spine(b, t, over.size)
			if (a == null) != (c == null) or (a != null and c != null and not Flights.spine(a, t, over.size)[0].is_equal_approx(
				Flights.spine(c, t, over.size)[0])):
				differs = true
		t += 0.37
	_ok(same, "the same number, agents and box fly the same, a later horizon only adding to the end")
	_ok(differs, "the control: another number flies otherwise")


func _routines(plan: Array[Flights.Appearance]) -> void:
	var seen := {}
	for a in plan:
		seen[a.routine] = true
	_ok(seen.size() == Flights.kinds().size() and plan[0].routine == "formation",
		"every kind is flown across a long show under a deck, the first a formation (%d appearances: %s)"
		% [plan.size(), str(seen.keys())])
	var apart := true
	for i in range(1, plan.size()):
		apart = apart and plan[i].start >= plan[i - 1].end
	_ok(apart and plan[0].start >= Flights.SOONEST, "one appearance at a time, the first after the show's name")


func _lead(a: Flights.Appearance) -> Flights.Flight:
	for k: int in a.flights:
		if (a.flights[k] as Flights.Flight).lead == null:
			return a.flights[k]
	return null


func _clouds(plan: Array[Flights.Appearance], plain: Array[Flights.Appearance]) -> void:
	var dips := 0
	var weaves := 0
	var n := 0
	for a in plan:
		if a.routine != "clouds":
			continue
		n += 1
		var lead := _lead(a)
		var was_in := false
		var entered := false
		var t := lead.begins()
		while t <= lead.ends():
			var y := lead.at(t).y
			var now_in := y > DECK.position.y and y < DECK.end.y
			if now_in and not was_in:
				if entered:
					dips += 1
				entered = true
			was_in = now_in
			t += 0.1
		weaves += 1 if entered else 0
	var high := 0
	var high_ok := true
	for a in plan:
		if a.high:
			high += 1
			high_ok = high_ok and bool(Flights.row(a.routine)["high"])
			if a.routine == "visit":
				for k: int in a.flights:
					var y := (a.flights[k] as Flights.Flight).held_at.y
					high_ok = high_ok and y > DECK.position.y and y < DECK.end.y
	_ok(n > 0 and weaves == n and dips >= n,
		"up in the deck the lead weaves in and out of its floor (%d times in, %d dips back in)"
		% [n, dips])
	_ok(high > 0 and high_ok, "now and then a routine marked high is flown at the deck's height (%d)" % high)
	_ok(plain.all(func(a: Flights.Appearance) -> bool: return a.routine != "clouds" and not a.high),
		"the control: with no deck, none of it")


## Every spine point of the first appearances, every quarter second: finite, within reach, never in the ground, and over [param
## box] never lower than its top; how many points are lower than [param box]'s top over it.
func _lows(plan: Array[Flights.Appearance], over: Flights.Over, box: AABB, bad: Array) -> int:
	var low := 0
	# (a leaving ends past its turn away, and the head goes on straight till the body is out after it)
	var reach := over.out * 2.0 + over.half * 2.0
	var top := maxf(over.mid.y, over.deck.end.y) + over.half * 2.0
	for a: Flights.Appearance in plan.slice(0, 24):
		var t := a.start
		while t <= a.end:
			for k: int in a.flights:
				var f: Flights.Flight = a.flights[k]
				if t > f.gone:
					continue
				for p: Vector4 in Flights.spine(f, t, over.size):
					var q := Vector3(p.x, p.y, p.z)
					if not q.is_finite() or not is_finite(p.w):
						bad.append("not finite at %.2f" % t)
					elif Vector2(q.x - over.mid.x, q.z - over.mid.z).length() > reach or q.y < box.position.y \
						or q.y > top:
						bad.append("%s out of reach at %.2f (%s)" % [a.routine, t, str(q)])
					elif q.x > box.position.x and q.x < box.end.x and q.z > box.position.z and q.z < box.end.z \
						and q.y < box.end.y:
						low += 1
			t += 0.25
	return low


func _bounds(plan: Array[Flights.Appearance], over: Flights.Over) -> void:
	var bad: Array = []
	var low := _lows(plan, over, BOX, bad)
	_ok(bad.is_empty() and low == 0, "every spine point finite, within reach and over what stands (%d low; %s)"
		% [low, str(bad.slice(0, 3))])
	var taller := AABB(BOX.position, BOX.size + Vector3(0.0, 1.0, 0.0))
	_ok(_lows(plan, over, taller, []) > 0, "the control: against a box a meter taller, they fly down among it")


func _outside(p: Vector3, over: Flights.Over) -> bool:
	var b := BOX.grow(over.size * 0.5)
	return p.x < b.position.x or p.x > b.end.x or p.z < b.position.z or p.z > b.end.z


func _ends(plan: Array[Flights.Appearance], over: Flights.Over) -> void:
	var bad: Array = []
	for a in plan:
		for k: int in a.flights:
			var f: Flights.Flight = a.flights[k]
			if not _outside(f.at(f.begins()), over) or not _outside(f.at(f.ends()), over):
				bad.append("%s agent %d" % [a.routine, k])
	_ok(bad.is_empty(), "every flight arrives from outside the city's box and leaves it (%s)" % str(bad.slice(0, 4)))
	var visit := _first(plan, "visit")
	var held := (visit.flights.values()[0] as Flights.Flight).held_at if visit != null else Vector3(9.0, 0.0, 9.0)
	_ok(not _outside(held, over), "the control: a visit's hover point is inside it")


## How far [param a]'s flights' heads are from one another's between [param t0] and [param t1]: for each pair (or each follower
## and its leader), its nearest and farthest.
func _spacings(a: Flights.Appearance, t0: float, t1: float, lead_only: bool) -> Array[Vector2]:
	var fs: Array[Flights.Flight] = []
	for k: int in a.flights:
		fs.append(a.flights[k] as Flights.Flight)
	var out: Array[Vector2] = []
	for i in fs.size():
		for j in range(i + 1, fs.size()):
			if lead_only and fs[i].lead != fs[j] and fs[j].lead != fs[i]:
				continue
			var near := INF
			var far := 0.0
			var t := t0
			while t <= t1:
				var d := fs[i].at(t).distance_to(fs[j].at(t))
				near = minf(near, d)
				far = maxf(far, d)
				t += 0.1
			out.append(Vector2(near, far))
	return out


func _formation(plan: Array[Flights.Appearance], over: Flights.Over) -> void:
	var a := _first(plan, "formation")
	var lead := _lead(a)
	var held := lead != null and a.flights.size() >= 2
	var said := PackedStringArray()
	if held:
		for s in _spacings(a, lead.begins(), lead.ends(), true):
			said.append("%.2f-%.2f m" % [s.x, s.y])
			held = held and s.x >= over.size * 0.5 and s.y <= s.x * 1.6
	_ok(held, "a formation keeps its spacing, never nearer than half a length (%s)" % ", ".join(said))
	var swirl := _first(plan, "swirl")
	var wide := false
	if swirl != null:
		var t0 := -INF
		var t1 := INF
		for k: int in swirl.flights:
			t0 = maxf(t0, (swirl.flights[k] as Flights.Flight).begins())
			t1 = minf(t1, (swirl.flights[k] as Flights.Flight).ends())
		for s in _spacings(swirl, t0, t1, false):
			wide = wide or s.y > s.x * 2.0
	_ok(wide, "the control: a swirl's agents' distances swing widely")


## The most any of [param spine]'s points is from the path [param f]'s head flew over the [param span] seconds before [param t].
func _off_path(spine: PackedVector4Array, f: Flights.Flight, t: float, span: float) -> float:
	var path := PackedVector3Array()
	var tau := t - span
	while tau <= t + 0.0001:
		path.append(f.at(tau))
		tau += 0.002
	var worst := 0.0
	for p: Vector4 in spine:
		var best := INF
		var q := Vector3(p.x, p.y, p.z)
		for h in path:
			best = minf(best, q.distance_to(h))
		worst = maxf(worst, best)
	return worst


func _follows(plan: Array[Flights.Appearance], over: Flights.Over) -> void:
	var worst := 0.0
	var lengths := Vector2(INF, 0.0)
	var later := INF
	var checked := 0
	for routine: String in Flights.kinds():
		var a := _first(plan, routine)
		if a == null:
			continue
		for k: int in a.flights:
			var f: Flights.Flight = a.flights[k]
			var t := lerpf(f.begins(), f.ends(), 0.5)
			var spine := Flights.spine(f, t, over.size)
			worst = maxf(worst, _off_path(spine, f, t, over.size / over.speed * 4.0))
			var along := 0.0
			for i in range(1, spine.size()):
				along += Vector3(spine[i].x, spine[i].y,
					spine[i].z).distance_to(Vector3(spine[i - 1].x, spine[i - 1].y, spine[i - 1].z))
			lengths = Vector2(minf(lengths.x, along), maxf(lengths.y, along))
			later = minf(later, _off_path(Flights.spine(f, t + 2.0, over.size), f, t, over.size / over.speed * 4.0))
			checked += 1
	_ok(checked >= Flights.kinds().size() and worst < 0.002 and lengths.x > over.size * 0.9 and lengths.y < over.size * 1.1,
		"the body follows the head's path (%d bodies, at most %.4f m off it), as long as the agent (%.3f-%.3f m of %.2f)"
		% [checked, worst, lengths.x, lengths.y, over.size])
	_ok(later > 0.05, "the control: a spine from later lies off the path flown so far (%.3f m)" % later)


func _hover(plan: Array[Flights.Appearance]) -> void:
	var near := true
	var long := true
	var far := true
	var n := 0
	for a in plan:
		if a.routine != "visit":
			continue
		for k: int in a.flights:
			var f: Flights.Flight = a.flights[k]
			var t := f.held.x
			while t <= f.held.y:
				near = near and f.at(t).distance_to(f.held_at) <= f.held_reach
				t += 0.1
			long = long and f.held.y - f.held.x >= 4.0
			far = far and f.at(f.begins()).distance_to(f.held_at) > f.held_reach * 2.0
			n += 1
	_ok(n > 0 and near and long, "a hover stays near its point a while (%d hovers)" % n)
	_ok(far, "the control: on its way in, each is far from it")


## The most a path [param at] (`(t) -> Vector3`) jumps across [param t]: how far it moves in 2 ms beside how far it moves at its
## speed then, the most its speed changes (a share), and the most its heading turns (degrees).
func _handover(at: Callable, t: float) -> Vector3:
	var e := 0.001
	var before: Vector3 = (at.call(t - e) - at.call(t - 3.0 * e)) / (2.0 * e)
	var after: Vector3 = (at.call(t + 3.0 * e) - at.call(t + e)) / (2.0 * e)
	var step: Vector3 = at.call(t + e) - at.call(t - e)
	var speed := maxf((before.length() + after.length()) * 0.5, 1e-4)
	return Vector3(step.length() / (speed * 2.0 * e), absf(after.length() - before.length()) / speed,
		rad_to_deg(before.angle_to(after)) if before.length() > 1e-5 and after.length() > 1e-5 else 0.0)


func _chains(plan: Array[Flights.Appearance]) -> void:
	var worst := Vector3.ZERO
	var handovers := 0
	var kinds := {}
	for a in plan.slice(0, 40):
		for k: int in a.flights:
			var f: Flights.Flight = a.flights[k]
			if f.lead != null:
				continue
			var chain: Array = Flights.row(a.routine)["chain"]
			if f.tracks != PackedStringArray(chain):
				kinds[a.routine + " (its tracks are not its chain)"] = true
			for i in range(1, f.track_times.size()):
				var h := _handover(f.on_track, f.track_times[i])
				worst = Vector3(maxf(worst.x, h.x), maxf(worst.y, h.y), maxf(worst.z, h.z))
				handovers += 1
			kinds[a.routine] = true
	var known := kinds.keys().all(func(k: String) -> bool: return Flights.kinds().has(k))
	_ok(handovers > 20 and worst.x < 1.2 and worst.y < 0.08 and worst.z < 5.0 and known,
		"a chain hands over where each track ends: %d handovers, a step at most %.2f of its speed's, its speed changing at most %.3f, its heading turning at most %.2f degrees (%s)"
		% [handovers, worst.x, worst.y, worst.z, str(kinds.keys())])
	# the control: a way flown to where a sweep begins, and another flown from elsewhere, switched at the moment it gets there
	var o := Flights.over_of(_three()[0], BOX)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var leg := Flights.Leg.new()
	leg.over = o
	leg.r = r
	leg.start = o.mid + Vector3(0.4, 0.0, 0.0)
	leg.heading = Vector3.FORWARD
	leg.radius = 0.5
	var one := Flights.flown(Flights.coming(o, leg.start, leg.heading, 1.0), 0.0, o.speed)
	var two := Flights.flown(Flights.coming(o, o.mid - Vector3(0.4, 0.0, 0.0), Vector3.BACK, 1.0), 0.0, o.speed)
	var at := one.ends()
	var stitched := func(t: float) -> Vector3: return one.at(t) if t < at else two.at(t)
	var jump := _handover(stitched, at)
	_ok(jump.x > 2.0 or jump.z > 30.0,
		"the control: two ways switched at a moment jump there (a step %.1f times its speed's, a turn of %.0f degrees)"
		% [jump.x, jump.z])


func _rows() -> void:
	var bad: Array = []
	for k: String in Flights.kinds():
		var row := Flights.row(k)
		for t: Variant in (row["chain"] as Array):
			if not Flights.TRACKS.has(String(t)):
				bad.append("%s: %s" % [k, t])
		if not Flights.KEEPS.has(String(row["keep"])) or not Flights.FROM.has(String(row["from"])):
			bad.append(k)
		if (row["chain"] as Array).front() != "arrive" or (row["chain"] as Array).back() != "leave":
			bad.append("%s neither arrives nor leaves" % k)
	_ok(bad.is_empty(),
		"every kind's chain names tracks there are, arrives first and leaves last, with a keep and a start there are (%s)"
		% str(bad))
	var w := Flights.coming(Flights.over_of(_three()[0], BOX), Vector3.ZERO, Vector3.FORWARD, 1.0)
	var n := w.pts.size()
	var leg := Flights.Leg.new()
	leg.over = Flights.over_of(_three()[0], BOX)
	leg.r = RandomNumberGenerator.new()
	Flights.track("no such track", w, leg)
	_ok(w.pts.size() == n, "the control: an unknown track lays nothing (and says so, the one script error this unit makes)")


func _idle(fliers: Array[Flights.Flier]) -> void:
	var still := SmallAgent.flier(SmallAgent.values_of({"name": "Still", "seed": 3, "visit": 0.0, "pass": 0.0,
		"formation": 0.0, "swirl": 0.0, "twine": 0.0, "chase": 0.0, "clouds": 0.0, "helix": 0.0, "hang": 0.0, "scatter": 0.0,
		"mirror": 0.0}))
	var alone: Array[Flights.Flier] = [still]
	_ok(Flights.plan(SEED, alone, BOX, LONG, DECK).is_empty(), "an agent that flies no routine never comes")
	var one: Array[Flights.Flier] = [fliers[0]]
	_ok(not Flights.plan(SEED, one, BOX, LONG, DECK).is_empty(), "the control: the same agent flying them comes")


func _wander(plan: Array[Flights.Appearance], fliers: Array[Flights.Flier]) -> void:
	var most := 0.0
	var smooth := true
	var within := true
	for a in plan.slice(0, 12):
		for k: int in a.flights:
			var f: Flights.Flight = a.flights[k]
			within = within and f.drift <= fliers[k].wander * Flights.DRIFT_MOST * fliers[k].length + 1e-6
			if f.drift <= 0.0:
				continue
			var t := f.begins()
			var was := f.wandered(t)
			while t < f.ends():
				var w := f.wandered(t)
				most = maxf(most, w.length() / f.drift)
				smooth = smooth and w.distance_to(was) < fliers[k].length * 0.02
				was = w
				t += 0.05
	_ok(most > 0.2 and most <= 1.0 and smooth and within,
		"each wanders off its track smoothly, never further than its wander says (at most %.2f of it)" % most)
	var calm := SmallAgent.flier(SmallAgent.values_of({"name": "Calm", "seed": 11, "wander": 0.0}.merged(THREE[0])))
	var only: Array[Flights.Flier] = [calm]
	var p := Flights.plan(SEED, only, BOX, 600.0)
	var none := p.all(func(a: Flights.Appearance) -> bool:
		return a.flights.values().all(func(f: Flights.Flight) -> bool: return f.wandered(a.start + 5.0) == Vector3.ZERO))
	_ok(not p.is_empty() and none, "the control: with no wander, none")


## Across every waypoint of a flight of its own, how sharply it turns runs on (its path's second derivative either side agrees),
## so no turn and no bank snaps there; the control: velocities taken as the mean of the chords either side, as a plain curve
## takes them, snap.
func _bend(plan: Array[Flights.Appearance]) -> void:
	var worst := 0.0
	var plain := 0.0
	var seen := 0
	for a in plan.slice(0, 6):
		for k: int in a.flights:
			var f: Flights.Flight = a.flights[k]
			if f.lead != null or f.times.size() < 3:
				continue
			worst = maxf(worst, _snap(f))
			var g := Flights.Flight.new()
			g.times = f.times
			g.points = f.points
			g.vels = f.vels.duplicate()
			for j in range(1, f.times.size() - 1):
				var h0 := f.times[j] - f.times[j - 1]
				var h1 := f.times[j + 1] - f.times[j]
				g.vels[j] = ((f.points[j] - f.points[j - 1]) / h0 * h1 + (f.points[j + 1] - f.points[j]) / h1 * h0) / (h0 + h1)
			plain = maxf(plain, _snap(g))
			seen += 1
	_ok(seen > 0 and worst < 0.02 * maxf(plain, 1e-6) + 1e-3,
		"its turn runs on across every waypoint (at most %.4f m/s^2 apart, %d flights)"
		% [worst, seen])
	_ok(plain > 0.05, "the control: velocities as the mean of the chords snap at waypoints (%.3f m/s^2)" % plain)


## How far the second derivative of [param f]'s track jumps across its waypoints at most (m/s^2), from its segments' own cubics.
func _snap(f: Flights.Flight) -> float:
	var most := 0.0
	for j in range(1, f.times.size() - 1):
		var h0 := f.times[j] - f.times[j - 1]
		var h1 := f.times[j + 1] - f.times[j]
		var before := -6.0 * (f.points[j] - f.points[j - 1]) / (h0 * h0) + (2.0 * f.vels[j - 1] + 4.0 * f.vels[j]) / h0
		var after := 6.0 * (f.points[j + 1] - f.points[j]) / (h1 * h1) - (4.0 * f.vels[j] + 2.0 * f.vels[j + 1]) / h1
		most = maxf(most, before.distance_to(after))
	return most


# One too slow to cross the frame in a shot drifts through its part of it at its own speed, there from the shot's first moment
# (control: a quick one of the same length crosses, and faster than that).
func _at_cuts() -> void:
	var plan: Array[Flights.Appearance] = []
	for span: Vector2 in [Vector2(0.0, 5.0), Vector2(5.0, 9.0)]:
		var a := Flights.Appearance.new()
		a.start = span.x
		a.end = span.y
		var f := Flights.Flight.new()
		f.gone = span.y + 2.0
		a.flights[0] = f
		plan.append(a)
	var first := plan[0].flights[0] as Flights.Flight
	var next := plan[1].flights[0] as Flights.Flight
	_ok(Flights.flying(plan, 0, 5.0, 9.0) == next and Flights.flying(plan, 0, 4.99, 9.0) == first,
		"on a cut it flies the next shot's way; CONTROL: just before it, the last one's")
	_ok(Flights.flying(plan, 0, 9.0, 9.0) == next and Flights.flying(plan, 0, 9.0, 12.0) == null,
		"at the show's last moment it is still there; CONTROL: on a cut to a shot without it, gone")


func _slow() -> void:
	var eye := func(_t: float) -> EyeShot: return EyeShot.of(Vector3(60.0, 3.0, 0.0), Vector3(60.0, 2.6, 1.0), 38.0)
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 40.0), Vector2(40.0, 60.0), Vector2(60.0, 170.0)]), eye,
		9.0 / 16.0)
	var none: Array[Flights.Appearance] = []
	for speed: float in [0.002, 0.4]:
		var f := Flights.Flier.new()
		f.speed = speed
		f.weights = {"visit": 1.0}
		var fastest := 0.0
		var there := 0
		var shown := Flights.before_eye(none, [f] as Array[Flights.Flier], shots, SEED, 170.0)
		for a in shown:
			var fl: Flights.Flight = a.flights[0]
			there += int(a.there and shots.spans.has(Vector2(a.start, a.end)))
			for i in 20:
				fastest = maxf(fastest, fl.velocity(lerpf(fl.begins(), fl.ends(), i / 19.0)).length())
		if speed < 0.1:
			_ok(not shown.is_empty() and there == shown.size() and fastest < speed * 1.01 and _seen_for(shown, eye) > 10.0,
				"a slow one drifts by at its own %.4f m a second, there as its shot begins" % fastest)
		else:
			_ok(not shown.is_empty() and there == 0 and fastest > 0.05, "CONTROL: a quick one crosses at %.2f" % fastest)


# An eye far from the city, turning slowly: what a world too wide to meet anything in by chance is seen by.
func _before_eye() -> void:
	var eye := func(t: float) -> EyeShot:
		return EyeShot.of(Vector3(60.0, 3.0, 0.0), Vector3(60.0 + sin(t * 0.02), 2.6, cos(t * 0.02)), 38.0)
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 40.0), Vector2(40.0, 43.0), Vector2(43.0, 170.0)]), eye, 9.0
		/ 16.0)
	var f := Flights.Flier.new()
	f.often = 45.0
	f.weights = {"visit": 1.0, "pass": 1.0}
	var fliers: Array[Flights.Flier] = [f]
	var alone := Flights.plan(SEED, fliers, BOX, 170.0)
	var shown := Flights.before_eye(alone, fliers, shots, SEED, 170.0)
	var crossings := shown.filter(func(a: Flights.Appearance) -> bool: return a.routine == "cross")
	_ok(crossings.size() == 2 and _seen_for(alone, eye) == 0.0 and _seen_for(shown, eye) > 5.0,
		"it crosses the frame twice, seen %.1f s (control: the plan alone, %.1f s)"
			% [_seen_for(shown, eye), _seen_for(alone, eye)])
	var apart := true
	for i in range(1, shown.size()):
		apart = apart and shown[i].start >= shown[i - 1].end
	for a: Flights.Appearance in crossings:
		var fl: Flights.Flight = a.flights[0]
		var x0 := _in_frame(fl.at(fl.begins()), eye.call(fl.begins()) as EyeShot)
		var x1 := _in_frame(fl.at(fl.ends()), eye.call(fl.ends()) as EyeShot)
		apart = apart and x0.x * x1.x < 0.0 and absf(x0.x) > 1.0 and absf(x1.x) > 1.0
	_ok(apart, "in at one side and out at the other, the sky its own meanwhile")
	var walls := Skyline.of(PackedVector3Array([Vector3(40, 0, -20)]), PackedVector3Array([Vector3(80, 30, 20)]),
		AABB(Vector3(40, 0, -20), Vector3(40, 30, 40)), 0.0)
	_ok(Flights.before_eye(alone, fliers, shots, SEED, 170.0, walls).size() == alone.size(), "never through what stands")
	# an eye just over a city's roofs looking down into it: every crossing as drawn dips under them
	var roofs := Skyline.of(PackedVector3Array([Vector3(0, 0, 0)]), PackedVector3Array([Vector3(200, 10, 200)]),
		AABB(Vector3(0, 0, 0), Vector3(200, 10, 200)), 0.0)
	var low := func(_t: float) -> EyeShot: return EyeShot.of(Vector3(100.0, 10.5, 100.0), Vector3(100.0, 9.5, 101.0), 38.0)
	var over_roofs := ShownShots.new(PackedVector2Array([Vector2(0.0, 170.0)]), low, 9.0 / 16.0)
	var r := RandomNumberGenerator.new()
	r.seed = SEED
	var any := false
	for _n in Flights.SHOWN_TRIES:
		any = any or Flights._crossing(over_roofs, Vector2(Flights.SOONEST, 170.0), f, 0, r, roofs) != null
	var seen_once := Flights.before_eye([] as Array[Flights.Appearance], fliers, over_roofs, SEED, 170.0, roofs)
	_ok(not any and seen_once.any(func(a: Flights.Appearance) -> bool: return a.routine == "cross"),
		"every flier listed crosses the frame once at least, lifted over the roofs where it would dip under them (control: "
		+ "no crossing as drawn is clear of them)")
	# a world bent onto a band: the same crossings, none of them through it
	var band := Ribbon.of({"width": 440.0, "thick": 14.0, "wall": 54.0,
		"ahead": [{"length": 2600.0, "bend": 330.0, "aside": 500.0}],
		"behind": [{"length": 2600.0, "bend": 330.0, "aside": -500.0}]})
	var along := Skyline.along(band, 0.3)
	var over := func(t: float) -> EyeShot:
		return EyeShot.of(Vector3(sin(t * 0.02), 1.6, 3.0), Vector3(0.0, 2.6, 0.0), 60.0)
	var there := ShownShots.new(PackedVector2Array([Vector2(0.0, 170.0)]), over, 9.0 / 16.0)
	var met := func(plan: Array[Flights.Appearance]) -> int:
		return plan.filter(func(a: Flights.Appearance) -> bool: return Flights._through(a, fliers, along)).size()
	f.seen = 0.14
	var was := f.length
	f.length = 0.8
	var none: Array[Flights.Appearance] = []
	var blind := 0
	var lost := 0
	var flown := 0
	for s in 6:
		blind += int(met.call(Flights.before_eye(none, fliers, there, SEED + s, 170.0)))
		var kept_out := Flights.before_eye(none, fliers, there, SEED + s, 170.0, along)
		lost += int(met.call(kept_out))
		flown += kept_out.size()
	f.seen = 0.0
	f.length = was
	_ok(lost == 0 and flown >= 6 and blind > 0,
		"over a band none goes through it (%d of %d; control: %d with nothing told)" % [lost, flown, blind])


	f.seen = 0.14
	var far := Flights.before_eye(alone, fliers, shots, SEED, 170.0)
	_ok(_largest(far, eye) <= 0.14 and _largest(far, eye) > 0.08 and _seen_for(far, eye) > 10.0 and _largest(shown, eye) > 0.4,
		"one kept far off is never larger than its %.2f, and seen %.1f s (control: %.2f without)"
			% [_largest(far, eye), _seen_for(far, eye), _largest(shown, eye)])
	var close := func(t: float) -> EyeShot:
		return EyeShot.of(Vector3(0.0, 0.5, 3.0), Vector3(sin(t * 0.02), 0.5, 0.0), 60.0)
	var by := ShownShots.new(PackedVector2Array([Vector2(0.0, 170.0)]), close, 9.0 / 16.0)
	var kept := Flights.before_eye(alone, fliers, by, SEED, 170.0)
	_ok(_largest(kept, close) <= 0.14 and _largest(alone, close) > 0.14, "...nor by its own routines, before an eye they pass")
	# one asked to fly beside the eye: whole in the frame on its own side a while, as large as it is asked to be, then away
	var row := {"span": Vector2(50.0, 66.0), "settled": 52.0, "side": 1.0, "to": Vector3(0, 8, -60), "size": 0.4}
	var by_it := Flights.beside(shots, row, f, 0, null)
	var fl: Flights.Flight = by_it.flights[0]
	var held := 0.0
	var right := true
	for i in 64:
		var t := 50.0 + i * 0.25
		var q := _in_frame(fl.at(t), eye.call(t) as EyeShot)
		if absf(q.x) < 1.0 and absf(q.y) < 1.0 and t < 59.0:
			held += 0.25
			right = right and q.x > 0.0
	var size := Flights.size_seen(fl.at(56.5), f.length, eye.call(56.5) as EyeShot, 9.0 / 16.0)
	_ok(held > 3.0 and right and absf(size - 0.4) < 0.12, "beside the eye it is held %.1f s at its side, %.2f of the frame"
		% [held, size])
	_ok(fl.at(66.0).distance_to(row["to"]) < fl.at(56.0).distance_to(row["to"]), "...and goes on to its place")
	_settled(f)


# A camera newly come to is seen by itself a while before anything flies into it: one asked for, a crossing, a routine's own.
func _settled(f: Flights.Flier) -> void:
	f.seen = 0.0
	var fliers: Array[Flights.Flier] = [f]
	var eye := func(t: float) -> EyeShot:
		var side := float(int(t / 17.5) % 3) * 2.1
		return EyeShot.of(Vector3(sin(side), 0.4, cos(side)) * 4.0, Vector3(sin(t * 0.02), 0.5, 0.0), 50.0)
	var spans := PackedVector2Array()
	for i in 10:
		spans.append(Vector2(i * 17.5, (i + 1) * 17.5))
	var shots := ShownShots.new(spans, eye, 9.0 / 16.0)
	for i in 10:
		shots.overs.append(2.5 if i > 0 else 0.0)
	_ok(is_equal_approx(shots.settled(2), 40.5), "a shot dissolved to is settled 3 s after (%.1f)" % shots.settled(2))
	_ok(ShownShots.new(PackedVector2Array([Vector2(0.0, 6.0)]), eye, 1.0).settled(0) == 1.5, "a short one sooner")
	var enters := func(settled: float) -> float:
		var a := Flights.beside(shots, {"span": spans[2], "settled": settled, "side": 1.0, "to": Vector3(0, 8, -60),
			"size": 0.24}, f, 0, null)
		var fl: Flights.Flight = a.flights[0]
		var t := maxf(spans[2].x, a.start)
		while t < spans[2].y:
			var s := eye.call(t) as EyeShot
			if absf(_in_frame(fl.at(t), s).x) - 2.0 * Flights.size_seen(fl.at(t), f.length, s, shots.aspect) * 0.5 < 1.0:
				return t
			t += 0.05
		return INF
	var asked := float(enters.call(shots.settled(2)))
	_ok(asked > 40.0 and asked < 42.0 and float(enters.call(37.0)) < 38.0,
		"one asked to fly beside the eye comes in %.1f s into the shot (control: %.1f not waiting)"
			% [asked - 35.0, float(enters.call(37.0)) - 35.0])
	var soon := func(plan: Array[Flights.Appearance]) -> int:
		return plan.filter(func(a: Flights.Appearance) -> bool: return Flights.too_soon(a, fliers, shots)).size()
	var without := 0
	var waiting := 0
	var flown := 0
	for s in 6:
		var alone := Flights.plan(SEED + s, fliers, BOX, 175.0)
		without += int(soon.call(alone))
		var shown := Flights.before_eye(alone, fliers, shots, SEED + s, 175.0)
		waiting += int(soon.call(shown))
		flown += shown.size()
	_ok(waiting == 0 and without > 0 and flown >= 6,
		"nothing comes into a new shot of itself (%d of %d; control: %d as planned)" % [waiting, flown, without])


func _largest(plan: Array[Flights.Appearance], eye: Callable) -> float:
	var out := 0.0
	for a in plan:
		var fl: Flights.Flight = a.flights[0]
		var t := fl.begins()
		while t <= fl.ends():
			out = maxf(out, Flights.size_seen(fl.at(t), 0.32, eye.call(t) as EyeShot, 9.0 / 16.0))
			t += 0.5
	return out


# Where [param p] is in the frame of [param s], its sides at -1 and 1 (x) and its top and bottom (y); far outside behind it.
func _in_frame(p: Vector3, s: EyeShot) -> Vector2:
	var q := s.transform().affine_inverse() * p
	if q.z >= 0.0:
		return Vector2(99.0, 99.0)
	var wide := tan(deg_to_rad(s.fov * 0.5))
	return Vector2(q.x / -q.z / wide, q.y / -q.z / (wide * 16.0 / 9.0))


func _seen_for(plan: Array[Flights.Appearance], eye: Callable) -> float:
	var out := 0.0
	var t := 0.0
	while t < 170.0:
		var f := Flights.flying(plan, 0, t, 170.0)
		if f != null:
			var q := _in_frame(f.at(t), eye.call(t) as EyeShot)
			out += 0.25 if absf(q.x) < 1.0 and absf(q.y) < 1.0 else 0.0
		t += 0.25
	return out
