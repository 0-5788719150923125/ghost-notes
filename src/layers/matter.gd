extends Layer.Base

## matter - a space of small cells, each holding one thing that moves by local rules ([constant Layer.REGISTRY] names it by
## path).
##
## What is poured in falls, heaps, runs along what it lands on and leaves by its edge; a liquid finds its level, a light one
## floats, and what burns is eaten by the embers that drop into it. None of it is drawn: [Grains] holds the cells and the rules,
## and [constant Grains.MATTER] what each matter is. Here are the space it falls through, the spouts that pour, and what the music
## does.
##
## `matter` says what may be poured, and the rest follows: what can burn brings the embers it burns to and their ash, a thin spout
## of sparks, and steam where water may meet them. The space is the walls (`wall`, `open` at the sides), a `waist`, `posts` and
## `ledges`, every one optional.
##
## Each spout hears its own part of the spectrum, so they pour against one another, and runs dry and back on the matter's own
## clock. A beat opens one hatch in the floor, at most every `hatch_gap`. A change in the music leans the way down aside for a
## while. The key drags every hue a little, and loudness only brightens what glows: nothing changes its size.
##
## It opens as it would be found after `age` seconds: the spouts wherever they would be, and what they would have left heaped up
## to `fill`, laid down and not played through.
##
## The cells are one job's, off the app's thread ([FrameForge]): the app's thread says how many ticks have gone by and never reads
## a cell.
##
## It is made of the scene's own dice, and told in turn (`tell`) by a declaration whose other draws come between: `matter`, then
## what stands in the space, the `strata`, the `spouts`, the `hatches`, the `lean`, the air, and last the `fill`. Told at once, it
## takes them in that order.
##
## Test: tests/layers/matter_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"glows_by": {"label": "Glows by", "type": "data", "moves": true,
		"default": {"mix": [{"signal": "energy", "times": 1.7}, {"signal": "beat", "times": 0.35}], "min": 0.0, "max": 1.0},
		"blurb": "What lights it."},
	"strikes": {"label": "Strikes", "type": "data", "moves": true, "default": {"signal": "beat"},
		"blurb": "What strikes it: each time it rises past `strikes_at`."},
	"strikes_at": {"label": "Strikes at", "type": "number", "default": 0.55, "blurb": "How loud a strike is."},
	"leans_on": {"label": "Leans on", "type": "data", "moves": true, "default": {"signal": "movement"},
		"blurb": "What leans it over, past its mark."},
	"catches_by": {"label": "Catches by", "type": "data", "moves": true,
		"default": {"signal": "flux", "times": 8.0, "plus": 0.35},
		"blurb": "What makes its grains catch the light."},
	"cells": {"label": "Cells", "type": "list", "default": [240, 138],
		"blurb": "How many cells the space is, [across, down]. Every one is worked through each tick: over 45000 it falls behind."},
	"rate": {"label": "Ticks", "type": "number", "min": 4.0, "max": 60.0, "default": 25.0, "suffix": " /s",
		"blurb": "How many times a second the matter moves one cell."},
	"patch": {"label": "Patch", "type": "whole", "min": 1, "max": 64, "default": 8,
		"blurb": "How many like cells in a row are painted as one: the grain of a settled heap."},
	"depth": {"label": "Darkens", "type": "fraction", "default": 0.28,
		"blurb": "How much darker it is at the bottom than at the top."},
	"mood": {"label": "Mood", "type": "data", "default": null,
		"blurb": "The mood whose hue the matter's are set round, as a declaration's `scheme` gives it. Unset, one is drawn."},
	"tint": {"label": "Tint", "type": "fraction", "default": 0.25,
		"blurb": "How far the music's key drags the matter's hues, as far again as the moment is tonal; the air goes twice as far."},
	"wall": {"label": "Wall", "type": "whole", "min": 0, "max": 20, "default": 1,
		"blurb": "How many cells thick the floor, the sides and the ceiling are."},
	"open": {"label": "Open sides", "type": "toggle", "default": false,
		"blurb": "No sides: what walks off them is gone."},
	"matter": {"label": "Matter", "type": "list", "default": null,
		"blurb": "What may be poured, names of Grains.MATTER. Unset, sand."},
	"usual": {"label": "The usual", "type": "list", "default": [],
		"blurb": "One that is nearly always among them, and how often it comes first: [name, 0 to 1]."},
	"sorts": {"label": "Sorts", "type": "list", "default": [1, 1],
		"blurb": "How many of them are poured, fewest and most."},
	"waist": {"label": "Waist", "type": "list", "default": [],
		"blurb": "Where the space narrows: [how far down, how wide the gap is, how far above and below it begins], each a share of the space."},
	"posts": {"label": "Posts", "type": "count", "default": 0,
		"blurb": "How many short uprights stand in the middle of it."},
	"ledges": {"label": "Ledges", "type": "count", "default": 0,
		"blurb": "How many sloping ledges run in from the sides, one side and then the other."},
	"ledge": {"label": "Ledge length", "type": "list", "default": [0.20, 0.46],
		"blurb": "How far they run in, shortest and longest, as a share of the width."},
	"strata": {"label": "Strata", "type": "text", "default": "",
		"blurb": "The ramp that colors the walls by height (a Palette's name); unset, they are plain stone."},
	"strata_light": {"label": "Strata brightness", "type": "fraction", "default": 0.46,
		"blurb": "How bright the colored walls are."},
	"spouts": {"label": "Spouts", "type": "count", "default": 0,
		"blurb": "How many spouts pour in from above."},
	"mouth": {"label": "Mouth", "type": "list", "default": [0, 2],
		"blurb": "How many cells a spout is wide to either side of its middle, fewest and most."},
	"pour": {"label": "Pour", "type": "list", "default": [70.0, 240.0],
		"blurb": "How many cells a second a spout pours at its loudest, least and most."},
	"spell": {"label": "Spell", "type": "list", "default": [5.0, 16.0],
		"blurb": "How many seconds it takes a spout to run, dry up and begin again, shortest and longest."},
	"running": {"label": "Running", "type": "list", "default": [0.40, 0.92],
		"blurb": "How much of that it runs, least and most."},
	"hatches": {"label": "Hatches", "type": "count", "default": 0,
		"blurb": "How many places in the floor a beat may open."},
	"hatch_width": {"label": "Hatch width", "type": "list", "default": [0.08, 0.20],
		"blurb": "How wide they are, narrowest and widest, as a share of the width."},
	"hatch_gap": {"label": "Hatch gap", "type": "seconds", "default": 6.0,
		"blurb": "The fewest seconds between one opening and the next."},
	"hatch_open": {"label": "Hatch open", "type": "seconds", "default": 0.8,
		"blurb": "How long one stays open."},
	"lean": {"label": "Lean", "type": "number", "min": 0.0, "max": 44.0, "default": null, "suffix": " deg",
		"blurb": "How far a change in the music leans the way down, one side or the other. Unset, none."},
	"lean_at": {"label": "Leans at", "type": "fraction", "default": 0.5,
		"blurb": "How much the music must change for that."},
	"lean_hold": {"label": "Lean hold", "type": "seconds", "default": 3.0,
		"blurb": "How long it stays leaning."},
	"lean_ease": {"label": "Lean ease", "type": "number", "min": 0.05, "max": 20.0, "default": 1.2, "suffix": " s",
		"blurb": "How long it takes to lean over, and to come back."},
	"draft": {"label": "Draft", "type": "signed", "default": 0.0,
		"blurb": "How hard the air blows over what lies open to it, to the right or, under 0, to the left."},
	"catches": {"label": "Catches", "type": "fraction", "default": 0.5,
		"blurb": "How readily what can burn catches from an ember, the more on an onset."},
	"air": {"label": "Air", "type": "toggle", "default": false,
		"blurb": "Whether it paints its own air: one even color, as far in brightness from the matter as tells them apart."},
	"air_lit": {"label": "Air lit", "type": "fraction", "default": null,
		"blurb": "How often the air is brighter than the matter where it could be either. Unset, 0.18."},
	"air_sat": {"label": "Air saturation", "type": "fraction", "default": null,
		"blurb": "How strong the air's color is, the mood's opposite. Unset, 0.1."},
	"age": {"label": "Age", "type": "number", "min": 0.0, "max": 3600.0, "default": 60.0, "suffix": " s",
		"blurb": "How long it has been pouring when it is first seen."},
	"fill": {"label": "Opening fill", "type": "fraction", "default": 0.0,
		"blurb": "How high the deepest heap stands by then, as a share of the space."},
}

## How far the space runs past the frame, so a drifting camera shows no edge.
const OVER := 1.12
## The most ticks one build runs: what gathers while a scene is warmed.
const MOST_TICKS := 8
## How far in brightness the air keeps from the matter's mean: a third of the way from black to white leaves room on both sides.
const APART := 0.34
## How wide a waist's funnel is where it begins, to either side, as a share of the width.
const FUNNEL := 0.42
## What falls from the spout of sparks, an order of magnitude under a pour, in cells a second.
const SPARKS := Vector2(4.0, 18.0)
## What is drawn over the cells, which are made first where the `matter` itself was never told.
const IN_IT := ["waist", "posts", "ledges", "strata", "spouts", "hatches", "air_lit", "air_sat", "fill"]
## What the walls are.
const WALL := "stone"


## One spout: where it stands, what it pours, and when.
class Spout:
	extends RefCounted
	var from := 0
	var to := 0
	var matter := 0
	var sparks := false
	var band := 0.5                         # the part of the spectrum it hears, 0..1
	var pour := 100.0
	var period := 8.0
	var phase := 0.0
	var share := 0.6                        # how much of its spell it runs
	var owed := 0.0

	func running(at: float) -> bool:
		return fposmod(at / maxf(0.5, period) + phase, 1.0) < share


## One way out through the floor.
class Hatch:
	extends RefCounted
	var from := 0
	var to := 0


## What a build reads of its frame.
class Now:
	extends RefCounted
	var rates := PackedFloat32Array()       # what each spout pours, in cells a second
	var lean := 0.0                         # the share of steps down that go one aside
	var draft := 0.0
	var catches := 0.0
	var glow := 0.0
	var hue := 0.0
	var open_from := 0                      # the hatch that is open; none where it ends before it begins
	var open_to := -1
	var corner := Vector2.ZERO
	var cell := 1.0


## The cells, stepped and painted by whichever thread builds.
class Space:
	extends RefCounted
	var grains: Grains
	var spouts: Array[Spout] = []
	var at := 0.0                           # the matter's own clock, in seconds
	var dt := 0.04
	var patch := 8
	var depth := 0.28
	var _lock := Mutex.new()
	var _owed := 0


	## [param ticks] have gone by on the app's thread.
	func owe(ticks: int) -> void:
		_lock.lock()
		_owed = mini(_owed + ticks, MOST_TICKS)
		_lock.unlock()


	func run(s: Dictionary) -> Array:
		var now: Now = s["now"]
		_lock.lock()
		var ticks := _owed
		_owed = 0
		_lock.unlock()
		grains.tilt = now.lean
		grains.wind = absf(now.draft)
		grains.wind_dir = 1 if now.draft >= 0.0 else -1
		grains.ignite = now.catches
		grains.set_drain(now.open_from, now.open_to)
		for _k in ticks:
			at += dt
			_pour(now.rates)
			grains.step()
		var tb := TriBatch.new()
		grains.paint(tb, now.corner, now.cell, patch, now.hue, now.glow, depth)
		return tb.take_chunks()


	func _pour(rates: PackedFloat32Array) -> void:
		for i in mini(spouts.size(), rates.size()):
			var s := spouts[i]
			if not s.running(at):
				continue
			s.owed += rates[i] * dt
			var n := int(s.owed)
			if n > 0:
				s.owed -= float(n)
				grains.emit(s.from, s.to, 0, s.matter, mini(n, 32), i)


## The music's key now, its hue and how tonal, where a declaration sets it.
var tonal := Vector2.ZERO

var _dice: RandomNumberGenerator            # the scene's own, which what it is told is drawn from
var _clock := SimClock.new(25.0, 2)
var _forge := FrameForge.new()
var _space := Space.new()
var _mood: Scheme
var _poured := PackedStringArray()          # what is poured, the spouts taking them in turn
var _held := PackedStringArray()            # all there is in it, the embers and their ash too
var _burns := false
var _filled := false

var _across := 240                          # what it is told, read for a frame
var _down := 138
var _wall := 1
var _tint := 0.25
var _ramp: Palette                          # what colors the walls by height, null for plain ones
var _hatches: Array[Hatch] = []
var _hatch_gap := 6.0
var _hatch_open := 0.8
var _lean_by := 0.0
var _lean_at := 0.5
var _lean_hold := 3.0
var _lean_ease := 1.2
var _ways := PackedInt32Array()
var _draft := 0.0
var _catches := 0.5
var _aired := false
var _air_lit := false
var _air := Vector3(0.5, 0.1, 0.1)          # its hue, saturation and brightness

var _open := -1                             # the hatch that is open, -1 for none
var _open_left := 0.0
var _next_hatch := 0
var _since := 0.0
var _lean := 0.0
var _lean_to := 0.0
var _lean_left := 0.0
var _next_way := 0
var _glow := 0.0


## What it hears ([method Layer.Base.listen]).
var _glows_by: Layer.Heard
var _strikes: Layer.Heard
var _leans_on: Layer.Heard
var _catches_by: Layer.Heard
var _strikes_at := 0.55


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	# Its own stream is seeded off the scene's without moving it: what it is told is the next draw.
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	_dice = seed_rng
	_settle(c)


## More settings, after its making: what each asks to be drawn is drawn now.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle(more)


func _settle(more: Dictionary) -> void:
	_glows_by = listen("glows_by")
	_strikes = listen("strikes")
	_leans_on = listen("leans_on")
	_catches_by = listen("catches_by")
	_strikes_at = num("strikes_at", 0.55)
	_read()
	if more.get("matter") != null:
		_make(_dice)
	elif _space.grains == null and IN_IT.any(func(k: String) -> bool: return more.has(k)):
		_make(rng)
	if more.has("waist"):
		_narrow()
	if more.has("posts"):
		_stand_posts(_dice)
	if more.has("ledges"):
		_hang_ledges(_dice)
	if more.has("strata"):
		_color_walls(_dice)
	if more.has("strata_light"):
		_light_walls()
	if more.has("spouts"):
		_set_spouts(_dice)
	if more.has("hatches"):
		_cut_hatches(_dice)
	if more.get("lean") != null:
		_ways.clear()
		for i in 6:
			_ways.append(1 if _dice.randf() < 0.5 else -1)
	if more.get("air_lit") != null:
		_choose_side(_dice)
	if more.get("air_sat") != null:
		_choose_air(_dice)
	if more.has("fill"):
		_lay(_dice)


func _read() -> void:
	var mood: Variant = cfg.get("mood", null)
	if mood is Scheme:
		_mood = mood
	elif _mood == null:
		_mood = Scheme.pick(rng)
	var rate := num("rate", 25.0)
	if not is_equal_approx(rate, _clock.rate):
		_clock = SimClock.new(rate, 2)
	_space.dt = _clock.dt
	_space.patch = int(num("patch", 8))
	_space.depth = num("depth", 0.28)
	_tint = num("tint", 0.25)
	_hatch_gap = num("hatch_gap", 6.0)
	_hatch_open = num("hatch_open", 0.8)
	# A cell has no slant to fall along: what it has is how many steps in a hundred go one aside, the lean's tangent.
	_lean_by = tan(deg_to_rad(_or(cfg.get("lean", null), 0.0)))
	_lean_at = num("lean_at", 0.5)
	_lean_hold = num("lean_hold", 3.0)
	_lean_ease = maxf(0.05, num("lean_ease", 1.2))
	_draft = num("draft", 0.0)
	_catches = num("catches", 0.5)
	_aired = flag("air", false)


## [param v], or [param unset] where nothing was told.
static func _or(v: Variant, unset: Variant) -> Variant:
	return unset if v == null else v


static func _rand(v: Array, dice: RandomNumberGenerator) -> float:
	return dice.randf_range(float(v[0]), float(v[1]))


static func _rand_whole(v: Array, dice: RandomNumberGenerator) -> int:
	return dice.randi_range(int(v[0]), int(v[1]))


# ---------------------------------------------------------------------------
# What is in it, and what it falls through
# ---------------------------------------------------------------------------

## The cells, what is poured into them with what that leads to, and the walls round them.
func _make(dice: RandomNumberGenerator) -> void:
	var cells: Array = cfg.get("cells", [240, 138])
	_across = int(cells[0])
	_down = int(cells[1])
	_wall = int(num("wall", 1))
	var open := flag("open", false)
	var g := Grains.new(_across, _down, dice.randi())
	_space.grains = g
	g.wall_id = g.add(WALL, dice)
	g.floor_h = _wall
	g.spill = open
	_poured = _choose(dice)
	_held = _poured.duplicate()
	_burns = false
	for n in _poured:
		g.add(n, dice)
		_burns = _burns or (Grains.MATTER.get(n, {}) as Dictionary).has("fuel")
	if _burns:
		_follow(g, dice)
	g.finalize()
	if _wall > 0:
		g.fill_rect(0, 0, _across - 1, _wall - 1, g.wall_id)
		g.fill_rect(0, _down - _wall, _across - 1, _down - 1, g.wall_id)
		if not open:
			g.fill_rect(0, 0, _wall - 1, _down - 1, g.wall_id)
			g.fill_rect(_across - _wall, 0, _across - 1, _down - 1, g.wall_id)


## What is poured: some of the `matter`, shuffled, the usual one mostly first.
func _choose(dice: RandomNumberGenerator) -> PackedStringArray:
	var names := PackedStringArray()
	for n: Variant in _or(cfg.get("matter", null), ["sand"]):
		if Grains.MATTER.has(String(n)):
			names.append(String(n))
		else:
			push_error("ghost: matter - nothing named '%s' in Grains.MATTER" % n)
	for i in range(names.size() - 1, 0, -1):
		_swap(names, i, dice.randi_range(0, i))
	var usual: Array = cfg.get("usual", [])
	if usual.size() == 2 and dice.randf() < float(usual[1]):
		var k := names.find(String(usual[0]))
		if k > 0:
			_swap(names, 0, k)
	return names.slice(0, _rand_whole(cfg.get("sorts", [1, 1]), dice))


static func _swap(names: PackedStringArray, a: int, b: int) -> void:
	var held := names[a]
	names[a] = names[b]
	names[b] = held


## What burning leads to, after what is poured: what each burns to, what that decays to, and what it flashes a liquid into.
func _follow(g: Grains, dice: RandomNumberGenerator) -> void:
	for link: String in ["burns", "becomes", "boil"]:
		for i in _held.size():
			var next := String((Grains.MATTER[_held[i]] as Dictionary).get(link, ""))
			if not next.is_empty() and not _held.has(next):
				g.add(next, dice)
				_held.append(next)


func _narrow() -> void:
	var waist: Array = cfg.get("waist", [])
	if waist.size() < 3:
		return
	var g := _space.grains
	var at := int(float(_down) * float(waist[0]))
	var gap := int(float(_across) * float(waist[1]))
	var span := maxi(3, int(float(_down) * float(waist[2])))
	for y in range(maxi(_wall, at - span), mini(_down - _wall - 1, at + span) + 1):
		var off := float(absi(y - at)) / float(span)
		var wide := int(lerpf(float(gap) * 0.5, float(int(float(_across) * FUNNEL)), off * off))
		g.fill_rect(0, y, _across / 2 - wide, y, g.wall_id)
		g.fill_rect(_across / 2 + wide, y, _across - 1, y, g.wall_id)


func _stand_posts(dice: RandomNumberGenerator) -> void:
	var g := _space.grains
	for k in int(num("posts", 0)):
		var x := int(float(_across) * dice.randf_range(0.25, 0.75))
		var y := int(float(_down) * dice.randf_range(0.35, 0.72))
		g.fill_rect(x, y, x + 1, y + int(float(_down) * dice.randf_range(0.08, 0.20)), g.wall_id)


## Sloping, so what lands runs along and leaves by the one edge: a level ledge heaps up and spills from both ends. One cell down
## every few along, and each such step a lip that keeps the stream uneven.
func _hang_ledges(dice: RandomNumberGenerator) -> void:
	var g := _space.grains
	var length: Array = cfg.get("ledge", [0.20, 0.46])
	var n := int(num("ledges", 0))
	for k in n:
		# Never at the very top, nor so low that the heap below has no room.
		var top := int(float(_down) * (0.24 + 0.54 * (float(k) + 0.5) / float(n)))
		var long := maxi(6, int(float(_across) * _rand(length, dice)))
		var every := dice.randi_range(4, 9)
		var thick := dice.randi_range(1, 2)
		for i in long:
			var x := _wall + i if k % 2 == 0 else _across - 1 - _wall - i
			var y := top + i / every
			if y >= _down - _wall - 2:
				break
			if x >= _wall and x <= _across - 1 - _wall:
				g.fill_rect(x, y, x, y + thick, g.wall_id)


func _color_walls(dice: RandomNumberGenerator) -> void:
	var name := txt("strata", "")
	_ramp = Palette.named(name, dice) if not name.is_empty() else null
	_light_walls()


func _light_walls() -> void:
	if _space.grains == null:
		return
	var band := PackedColorArray()
	if _ramp != null:
		var light := num("strata_light", 0.46)
		band.resize(_down)
		for y in _down:
			var c := _ramp.at(1.0 - float(y) / float(_down))
			band[y] = Color.from_hsv(c.h, clampf(c.s * 0.75, 0.0, 1.0), clampf(c.v * light, 0.0, 1.0))
	_space.grains.wall_band = band


# ---------------------------------------------------------------------------
# What pours in, and what lets it out
# ---------------------------------------------------------------------------

## The spouts, their bands and their spells spread so no two pour on the same part of the spectrum nor all begin at once, and one
## of sparks where something can burn.
func _set_spouts(dice: RandomNumberGenerator) -> void:
	_space.spouts.clear()
	var n := int(num("spouts", 0))
	for i in n:
		var s := Spout.new()
		var x := int(float(_across) * dice.randf_range(0.12, 0.88))
		var wide := _rand_whole(cfg.get("mouth", [0, 2]), dice)
		s.matter = _space.grains.id_of(_poured[i % _poured.size()])
		s.band = clampf((float(i) + 0.5) / float(n) + dice.randf_range(-0.08, 0.08), 0.0, 1.0)
		s.pour = _rand(cfg.get("pour", [70.0, 240.0]), dice)
		s.period = _rand(cfg.get("spell", [5.0, 16.0]), dice)
		s.phase = fposmod((float(i) + 0.5) / float(n) + dice.randf_range(-0.12, 0.12), 1.0)
		s.share = _rand(cfg.get("running", [0.40, 0.92]), dice)
		_stand(s, x - wide, x + wide)
	if n > 0 and _burns:
		var s := Spout.new()
		var x := int(float(_across) * dice.randf_range(0.18, 0.82))
		s.matter = _space.grains.id_of(_igniter())
		s.sparks = true
		s.band = dice.randf_range(0.7, 0.97)
		s.pour = dice.randf_range(SPARKS.x, SPARKS.y)
		s.period = dice.randf_range(6.0, 18.0)
		s.phase = dice.randf()
		s.share = dice.randf_range(0.15, 0.45)
		_stand(s, x, x)


## Spout [param s] over the columns [param from] to [param to], through the ceiling.
func _stand(s: Spout, from: int, to: int) -> void:
	s.from = clampi(from, _wall, _across - 1 - _wall)
	s.to = clampi(to, _wall, _across - 1 - _wall)
	_space.spouts.append(s)
	if _wall > 0:
		_space.grains.fill_rect(s.from, 0, s.to, _wall - 1, 0)


func _igniter() -> String:
	for n in _held:
		if (Grains.MATTER[n] as Dictionary).has("ignite"):
			return n
	return ""


func _cut_hatches(dice: RandomNumberGenerator) -> void:
	_hatches.clear()
	for i in int(num("hatches", 0)):
		var wide := maxi(2, int(float(_across) * _rand(cfg.get("hatch_width", [0.08, 0.20]), dice)))
		var x := int(float(_across) * dice.randf_range(0.18, 0.82))
		var h := Hatch.new()
		h.from = maxi(1, x - wide / 2)
		h.to = mini(_across - 2, x + wide / 2)
		_hatches.append(h)


## What it has run for, and what that would have left: heaps under the spouts, and a stream in the air under those that run now.
func _lay(dice: RandomNumberGenerator) -> void:
	_filled = true
	_space.at = num("age", 60.0)
	var fill := num("fill", 0.0)
	if fill <= 0.0:
		return
	var sources: Array = []
	for s in _space.spouts:
		sources.append({"x": (s.from + s.to) / 2, "x0": s.from, "x1": s.to, "mat": s.matter, "live": s.running(_space.at),
			# How solid its stream is: what it pours a tick at a middling loudness, over its width.
			"flow": clampf(s.pour * 0.5 * _clock.dt / float(s.to - s.from + 1), 0.15, 1.0), "pile": not s.sparks})
	_space.grains.prefill(sources, fill, dice)


# ---------------------------------------------------------------------------
# The air
# ---------------------------------------------------------------------------

## The mean brightness of all there is in it.
func _matter_value() -> float:
	var sum := 0.0
	for n in _held:
		var v: Array = (Grains.MATTER[n] as Dictionary)["val"]
		sum += (float(v[0]) + float(v[1])) * 0.5
	return sum / maxf(1.0, float(_held.size()))


## Darker than the matter or brighter: whichever has the room, and where both have, mostly darker.
func _choose_side(dice: RandomNumberGenerator) -> void:
	var v := _matter_value()
	var dark := v - APART >= 0.03
	_air_lit = v + APART <= 0.98
	if dark and _air_lit:
		_air_lit = dice.randf() < _or(cfg.get("air_lit", null), 0.18)


func _choose_air(dice: RandomNumberGenerator) -> void:
	var sat: float = _or(cfg.get("air_sat", null), 0.1)
	var v := _matter_value()
	# A deep color weighs more than a gray one as bright, so the stronger it is the darker it may be at most.
	var val := dice.randf_range(clampf(v + APART, 0.55, 0.97), 0.99) if _air_lit \
		else dice.randf_range(0.02, maxf(0.03, minf(v - APART, 0.55) - 0.10 * sat))
	_air = Vector3(_mood.opposed(_mood.hue), sat, val)


# ---------------------------------------------------------------------------
# Playing
# ---------------------------------------------------------------------------

func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	if _space.grains == null:
		_make(rng)
	if not _filled:
		_lay(rng)
	hear(f, dt)
	_open_hatch(dt)
	_lean_over(dt)
	_glow = Nonlinear.flare(_glow, _glows_by.now(), dt, 7.0, 1.1)
	_space.owe(_clock.ticks(dt))
	if scene != null:
		_forge.kick(_space.run, {"now": _now(f)}, scene, _space)


## A beat opens the next hatch, once the last has been shut long enough: on the music, and never chattering.
func _open_hatch(dt: float) -> void:
	_since += dt
	var opens := _strikes.rises(_strikes_at)
	if _open >= 0:
		_open_left -= dt
		if _open_left <= 0.0:
			_open = -1
	elif opens and _since >= _hatch_gap and not _hatches.is_empty():
		# The next in turn and never a die: what a beat decides must not move the dice.
		_open = _next_hatch % _hatches.size()
		_next_hatch += 1
		_since = 0.0
		_open_left = _hatch_open


func _lean_over(dt: float) -> void:
	if _lean_left > 0.0:
		_lean_left -= dt
		if _lean_left <= 0.0:
			_lean_to = 0.0
	elif _leans_on.now() >= _lean_at and not _ways.is_empty():
		_lean_to = float(_ways[_next_way % _ways.size()]) * _lean_by
		_next_way += 1
		_lean_left = _lean_hold
	_lean = lerpf(_lean, _lean_to, 1.0 - exp(-dt / _lean_ease))


func _now(f: AudioFeatures) -> Now:
	var now := Now.new()
	now.rates.resize(_space.spouts.size())
	for i in _space.spouts.size():
		# Never quite shut: a band that is all but silent still lets a trickle through.
		now.rates[i] = _space.spouts[i].pour * (0.12 + 0.95 * f.sample(_space.spouts[i].band))
	now.lean = _lean
	now.draft = _draft * (0.7 + 0.45 * scene.mod.unit("draft"))
	now.catches = clampf(_catches * _catches_by.now(), 0.0, 1.0)
	now.glow = _glow
	# Round the wheel and never the shorter way: that one turns about where the two hues are opposite.
	now.hue = GhostScene.blend_hue(_mood.hue, tonal.x, _tint * tonal.y)
	if _open >= 0:
		now.open_from = _hatches[_open].from
		now.open_to = _hatches[_open].to
	now.cell = maxf(scene.size.x * OVER / float(_across), scene.size.y * OVER / float(_down))
	# The floor is a cell inside the frame's lower edge, so what leaves by a hatch is seen to; the rest runs off the frame.
	now.corner = Vector2(-float(_across) * now.cell * 0.5, scene.size.y * 0.5 - now.cell * float(_down + 1))
	return now


func draw(ci: CanvasItem, u: float) -> void:
	if _aired:
		Layer.ground(ci, scene.view_half_px() if scene != null else half * u, _air.x, _air.y, _air.z, 2.0 * _tint * tonal.y,
			tonal.x)
	_forge.submit(ci)
