extends "res://tests/unit_ok_case.gd"

## The `tiling` layer (src/scene/tiling.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=tiling_unit`)
##
## - A symmetry of many copies takes fewer shapes, and the cells across the frame stay within their bounds whatever it is told.
## - A chord re-inks the shapes, each by its own note's rank. Control: nothing heard, each rests in its own ink.
## - A beat slides it one whole cell and it lands where it was, every so many beats. Control: told no ways it never moves.
## - Bent, a shape keeps its corners' ways from its middle, and a band its two sides together. Control: told no bend, none moves.
## - What is told in turn is drawn as it is when told at once; what is never told, from its own stream: the scene's dice do not
##   move.
## - A SECOND THING AS DATA: a net of hoops before the stars, outlines alone, is a declaration alone.

const DT := 1.0 / 30.0
const Tiling := preload("res://src/scene/tiling.gd")

const NET := {"label": "Net", "blurb": "A unit's scene.", "framing": "field",
	"steps": [
		{"layer": "bed", "set": {"hue": 0.6, "val": 0.1, "pools": 1}},
		{"layer": "stars", "set": {"count": 60}},
		{"layer": "tiling",
			"set": {"group": "p6m", "shapes": [2, 2], "inks": 1, "at": [0.2, 0.2], "cluster": 0.02, "kinds": ["arc"],
			"corners": [12, 12], "size": [0.3, 0.45], "bend": 0.0, "ink_alpha": 0.0, "outline": [0.5, 0.3, 1.0],
				"outline_width": 2.0,
			"ways": [0, 0], "copies": 400}}]}


## A show that plays the notes it is given.
class Feed:
	extends ShowFeed
	var notes := PackedFloat32Array()

	func signature() -> PackedFloat32Array:
		return notes


var _scenes: Array[GhostScene] = []
var _feed := Feed.new()


func _init() -> void:
	_sizes()
	_inks()
	_slides()
	_bends()
	_told()
	_second()
	for s in _scenes:
		s.free()
	_feed.free()
	print("tiling_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _layer(told: Dictionary, sv := 5) -> Tiling:
	var scene := GhostScene.new()
	scene.size = Vector2(960, 540)
	scene.feed = _feed
	_scenes.append(scene)
	var l := Tiling.new(_rng(sv), told)
	l.scene = scene
	return l


func _play(l: Tiling, secs: float, change := 0.0, each := Callable()) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.energy = 0.5
		f.beat_period = 0.5
		f.beat = 1.0 if i % 15 == 0 else 0.0
		f.movement = change
		l.update(f, DT, Vector2(0.9, 0.5))
		if each.is_valid():
			each.call()


func _sizes() -> void:
	var most := 0
	var across := Vector2(INF, 0.0)
	for sv in 12:
		var l := _layer({"group": "p6m", "shapes": [2, 5], "copies": [1, 1000, 100000][sv % 3]}, sv)
		_play(l, 0.1)
		most = maxi(most, l._shapes.size())
		var n := 540.0 * Tiling.OVER / l._cell
		across = Vector2(minf(across.x, n), maxf(across.y, n))
	_ok(most == 2, "twelve copies to a cell leave room for two shapes (%d)" % most)
	_ok(across.x >= 4.99 and across.y <= 18.01, "five to eighteen cells across, whatever it is told (%s)" % across)
	most = 0
	for sv in 12:
		most = maxi(most, _layer({"group": "p1", "shapes": [2, 5]}, sv)._many)
	_ok(most == 5, "control: a plain repeat takes as many as told (%d)" % most)


func _inks() -> void:
	var l := _layer({"group": "p1", "shapes": [5, 5], "inks": 3})
	_feed.notes = PackedFloat32Array()
	_play(l, 1.0)
	_ok(l._inks.size() == 4 and l._shapes.all(func(s: Variant) -> bool: return s.ink == s.rests), "control: nothing heard, each rests in its ink")
	var seen := {}
	for lead in 12:
		_feed.notes.resize(12)
		for k in 12:
			_feed.notes[(lead + k) % 12] = 1.0 - k / 12.0
		_play(l, 0.5)
		seen[l._shapes.map(func(s: Variant) -> int: return s.ink)] = true
	_ok(seen.size() > 3, "chords re-ink it (%d ways)" % seen.size())
	_feed.notes = PackedFloat32Array()


func _slides() -> void:
	var l := _layer({"slide_every": 2, "slide_beats": 0.5, "ways": [3, 3]})
	var slides := [0, false, 0.0]
	_play(l, 8.0, 0.0, func() -> void:
		slides[0] = int(slides[0]) + (1 if l._sliding and not bool(slides[1]) else 0)
		slides[1] = l._sliding
		slides[2] = maxf(float(slides[2]), l._slid))
	_ok(slides[0] == 8, "sixteen beats slide it eight times (%d)" % slides[0])
	_ok(float(slides[2]) < 1.0 and float(slides[2]) > 0.5 and l._ways.size() == 3, "...along a whole cell, where it begins again")
	var none := _layer({"ways": [0, 0]})
	var moved := [false]
	_play(none, 4.0, 0.0, func() -> void: moved[0] = bool(moved[0]) or none._sliding)
	_ok(not bool(moved[0]), "control: told no ways, it never moves")


func _bends() -> void:
	var l := _layer({"group": "p1", "shapes": [5, 5], "kinds": ["arc"], "bend": 0.5, "at": [0.5, 0.5]})
	var straight := true
	var together := true
	var moved := 0.0
	for s in l._shapes:
		var n := s.corners.size()
		for k in n:
			var a := s.corners[k] - s.middle
			var b := s.bent[k] - s.middle
			straight = straight and absf(a.cross(b)) < 0.0001 and a.dot(b) > 0.0
			moved = maxf(moved, a.distance_to(b))
			var c := n - 1 - k
			together = together \
				and absf(b.length() / a.length() - (s.bent[c] - s.middle).length() / (s.corners[c] - s.middle).length()) < 0.001
	_ok(straight and together and moved > 0.01, "bent, a band's corners move out or in, its two sides together")
	_ok(_layer({"bend": 0.0, "at": [0.5, 0.5]})._shapes.all(func(s: Variant) -> bool: return s.corners == s.bent), "control: told no bend, none moves")
	_play(l, 8.0, 0.8)
	_ok(l._bend > 0.9, "a change in the music bends them (%.2f)" % l._bend)


func _told() -> void:
	var mood := Scheme.of("teal", _rng(2))
	var all := {"group": "p4", "shapes": [2, 5], "mood": mood, "inks": 3, "at": [0.3, 0.6], "cluster": 0.1, "ways": [2, 4]}
	var once_dice := _rng(9)
	var once := Tiling.new(once_dice, all)
	var dice := _rng(9)
	var turns := Tiling.new(dice, {"group": "p4", "shapes": [2, 5]})
	turns.tell({"mood": mood, "inks": 3})
	turns.tell({"at": [0.3, 0.6], "cluster": 0.1})
	turns.tell({"ways": [2, 4]})
	_ok(once_dice.state == dice.state and once._inks == turns._inks and once._ways == turns._ways and _all(once) == _all(turns),
		"told in turn, it is drawn as when told at once")
	var plain := _rng(9)
	_play(_layer({}), 0.1)
	Tiling.new(plain)
	_ok(plain.state == _rng(9).state, "told nothing, it does not throw the scene's dice")


func _all(l: Tiling) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in l._shapes:
		out.append_array(s.corners)
		out.append_array(s.bent)
	return out


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.declaration = NET
	scene.scene_name = "net"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	for i in 30:
		scene.update(AudioFeatures.new(), DT)
	var l: Tiling = scene.layers[2]
	_ok((scene._play as ScenePlay).error.is_empty(), "a net of hoops is a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	l._build_cell()
	_ok(l._cells.size() > 20 and l._tb.pts.size() > 200 and l._tb.cols.count(Color(l._outline, 0.5)) > 0,
		"...of outlines and no fill")
