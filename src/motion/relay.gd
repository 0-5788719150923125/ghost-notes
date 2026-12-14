extends RefCounted
class_name Relay

## Relay - sheets of cells that fire the next: each cell is linked to a few near it on the sheet after, and what one sheet fires
## is what drives the one it leads to. A packet walks a route of links, and every cell it comes to fires outright.
##
## WHO FIRES IS THE HARMONY'S, HOW HARD THE LEVEL'S. The first sheet hears the spectrum across its width, and each cell has a
## pitch class of its own: as the chord changes other cells fire, though no louder. An [Activation] to a sheet says which may at
## all, slow and drawn once; [member level] is the quick part, what each fires now.
##
## THE LEVEL IS JUDGED AGAINST THE MATERIAL'S OWN, as it has been of late: a mastered song and a voice alone both fill it. A pause
## teaches it nothing.
##
## Each sheet is driven by the share of its own drive the one before fired, weighed by who fired (the mean would go to nothing
## over a few sheets where most cells are still), and a little less at each ([method gate]).
##
## Made in order from dice it is handed, everything that chance decides drawn then: the sheets, their links ([method link]), their
## gates and the routes ([method route]). Nothing is drawn as it plays, or a show and its export would part.
##
## Test: tests/motion/relay_unit.gd


class Packet:
	extends RefCounted
	var along: PackedInt32Array      # the cells of its route
	var at := 0.0                    # how many it has passed
	var takes := 0.5                 # seconds from one to the next


## The level under which music is a pause.
const SILENCE := 0.03
## Where a passage as loud as the material has been of late stands, of 0 to 1: there is room over it.
const ORDINARY := 0.5
const PACKETS_MOST := 20
const PITCHES := 12

# The cells, sheet by sheet.
var places := PackedVector3Array()
var sheet_of := PackedInt32Array()
var across := PackedFloat32Array()        # where across its sheet each stands, 0 to 1: the part of the spectrum it hears
var pitch_of := PackedInt32Array()
var stray := PackedFloat32Array()         # a number from -1 to 1 of each one's own, for its owner
var first := PackedInt32Array()           # each sheet's first cell, and how many it has
var count := PackedInt32Array()

# The links, in the order of the cells they leave.
var link_from := PackedInt32Array()
var link_to := PackedInt32Array()
var weight := PackedFloat32Array()        # 0 to 1; under 0 for one that holds back
var links_first := PackedInt32Array()     # each cell's first, and how many it has
var links_count := PackedInt32Array()
var routes: Array[PackedInt32Array] = []

## How hard each cell fires, 0 to 1.
var level := PackedFloat32Array()
var packets: Array[Packet] = []

## How much the spectrum and the harmony each drive the first sheet, and how much a cell that is not let through still fires.
var by_band := 0.8
var by_pitch := 0.8
var leak := 0.1
## How quickly a cell comes up and goes down, as shares of the way there in one step, and how many seconds the level is judged
## over.
var rise := 0.3
var fall := 0.05
var remembers := 25.0

var _gates: Array[Activation] = []
var _passes := PackedFloat32Array()       # what each sheet takes on of what the one before fired
var _usual := 0.0                         # the material's level of late, and its loudest band's
var _usual_band := 0.0
var _heard := false
var _next := 0


## Add a sheet of [param rows] and [param columns] at the depth [param z], half as wide as [param reach] on each side: every cell
## in the middle of its own patch, strayed by as much as [param strays] of a patch [param patch] across.
func sheet(dice: RandomNumberGenerator, rows: int, columns: int, reach: Vector2, z: float, strays: float, patch: float) -> void:
	first.append(places.size())
	count.append(rows * columns)
	for r in rows:
		for c in columns:
			var x := (float(c) + 0.5) / float(columns)
			var y := (float(r) + 0.5) / float(rows)
			places.append(Vector3((x * 2.0 - 1.0) * reach.x + dice.randf_range(-strays, strays) * patch,
				(y * 2.0 - 1.0) * reach.y + dice.randf_range(-strays, strays) * patch, z))
			sheet_of.append(first.size() - 1)
			across.append(x)
			# in order across the sheet, a step off at most, so that a chord lights a part of it and never clean stripes
			pitch_of.append(posmod(int(x * float(PITCHES)) + dice.randi_range(-1, 1), PITCHES))
			stray.append(dice.randf_range(-1.0, 1.0))
	level.resize(places.size())


## Stand the whole within a distance of 1 of the middle; how many times as large it is now.
func fit() -> float:
	var out := 0.001
	for p in places:
		out = maxf(out, p.length())
	for i in places.size():
		places[i] = places[i] * (1.0 / out)
	return 1.0 / out


## Link every cell to [param many] of the next sheet, each the nearest to it of [param among] drawn and not yet taken, so that a
## fan stays about its own place and a route can be followed. A link's weight falls off as [param even] grows, and [param against]
## of them hold back.
func link(dice: RandomNumberGenerator, many: int, among: int, even: float, against: float) -> void:
	links_first.resize(places.size())
	links_count.resize(places.size())
	for i in places.size():
		links_first[i] = link_from.size()
		var next := sheet_of[i] + 1
		if next == first.size():
			continue
		for _k in many:
			var to := _near(dice, i, next, among)
			if to < 0:
				continue
			link_from.append(i)
			link_to.append(to)
			links_count[i] += 1
			var w := pow(dice.randf(), even)
			weight.append(-w if dice.randf() < against else w)


func _near(dice: RandomNumberGenerator, of: int, on: int, among: int) -> int:
	if links_count[of] >= count[on]:
		return -1
	var at := places[of]
	var best := -1
	var least := INF
	for _k in among:
		var c := first[on] + dice.randi() % count[on]
		if link_to.find(c, links_first[of]) >= 0:
			continue
		var off := (places[c].x - at.x) * (places[c].x - at.x) + (places[c].y - at.y) * (places[c].y - at.y)
		if off < least:
			least = off
			best = c
	return best


## Give every sheet its gate ([Activation], as still as [param sparsity] says, rising and falling at so many a second) and how
## much of what the one before fired it takes on, drawn in [param passes].
func gate(dice: RandomNumberGenerator, sparsity: float, attack: float, decay: float, passes: Vector2) -> void:
	for n in count:
		_gates.append(Activation.new(n, dice, sparsity, attack, decay))
		_passes.append(dice.randf_range(passes.x, passes.y))


## Lay [param many] routes from the first sheet on, each by links alone.
func route(dice: RandomNumberGenerator, many: int) -> void:
	for _k in many:
		var at := first[0] + dice.randi() % count[0]
		var along := PackedInt32Array([at])
		while along.size() < first.size() and links_count[at] > 0:
			at = link_to[links_first[at] + dice.randi() % links_count[at]]
			along.append(at)
		if along.size() >= 2:
			routes.append(along)


## Send [param many] packets down the next routes, in turn, each taking [param takes] seconds from a sheet to the next.
func launch(many: int, takes: float) -> void:
	if routes.is_empty():
		return
	for _k in many:
		if packets.size() >= PACKETS_MOST:
			packets.remove_at(0)
		var p := Packet.new()
		p.along = routes[_next % routes.size()]
		p.takes = maxf(0.05, takes)
		packets.append(p)
		level[p.along[0]] = 1.0
		_next += 1


## Where each packet is.
func marks() -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in packets:
		var at := clampf(p.at, 0.0, float(p.along.size() - 1))
		var i := mini(int(at), p.along.size() - 2)
		out.append(places[p.along[i]].lerp(places[p.along[i + 1]], at - float(i)))
	return out


## One step of [param dt] seconds, always as long ([SimClock]): the sheets in order, then the packets. [param tones] is the
## music's twelve pitches now; without them every cell hears the spectrum alone.
func step(f: AudioFeatures, tones: PackedFloat32Array, dt: float) -> void:
	var loudest := 0.0
	for v in f.bands:
		loudest = maxf(loudest, v)
	if not _heard:
		_heard = true
		_usual = f.energy
		_usual_band = loudest
	elif f.energy > SILENCE:
		var k := 1.0 - exp(-dt / remembers)
		_usual = lerpf(_usual, f.energy, k)
		_usual_band = lerpf(_usual_band, loudest, k)
	var drive := clampf(1.8 * clampf(f.energy / maxf(_usual, SILENCE) * ORDINARY, 0.0, 1.0) + 0.6 * f.beat, 0.0, 1.0)
	var louder := 1.0 / maxf(_usual_band, SILENCE)
	var fired := 0.0
	var fired_first := 0.0
	for s in first.size():
		var by := drive if s == 0 else clampf(drive * (fired / maxf(fired_first, 1e-3)) * _passes[s], 0.0, 1.0)
		_gates[s].update(by, dt)
		fired = _fire(s, by, f, louder, tones)
		if s == 0:
			fired_first = fired
	for i in range(packets.size() - 1, -1, -1):
		_walk(packets[i], dt)
		if packets[i].at >= float(packets[i].along.size() - 1):
			packets.remove_at(i)


## Bring the cells of sheet [param s] toward what drives each; how hard those that fire do: their mean, each weighed by itself, so
## that one alone in a still sheet counts for what it is.
func _fire(s: int, by: float, f: AudioFeatures, louder: float, tones: PackedFloat32Array) -> float:
	var gates := _gates[s]
	var sum := 0.0
	var squares := 0.0
	var harmony := tones.size() >= PITCHES
	for j in count[s]:
		var i := first[s] + j
		var raw := by
		if s == 0:
			raw = clampf(f.sample(across[i]) * louder, 0.0, 1.0) * by_band
			if harmony:
				raw += tones[pitch_of[i]] * by_pitch
		elif harmony:
			raw *= 0.40 + 1.1 * tones[pitch_of[i]] * by_pitch
		var to := clampf(raw * (leak + (1.0 - leak) * gates.level(j)), 0.0, 1.0)
		var now := level[i] + (to - level[i]) * (rise if to > level[i] else fall)
		level[i] = now
		sum += now
		squares += now * now
	return squares / maxf(sum, 1e-6)


func _walk(p: Packet, dt: float) -> void:
	var was := int(p.at)
	p.at += dt / p.takes
	if int(p.at) > was and int(p.at) < p.along.size():
		level[p.along[int(p.at)]] = 1.0
