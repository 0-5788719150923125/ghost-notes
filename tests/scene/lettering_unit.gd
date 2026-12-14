extends "res://tests/unit_ok_case.gd"

## The `lettering` layer (src/scene/lettering.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=lettering_unit`)
##
## - The pen writes at the beat's pace and stops in silence, mid-stroke. Control: the music back, it goes on from there.
## - The music decides the text: the same chords write the same signs. Control: other chords others.
## - A line stays inside its measure and a centered one about the middle, the sheet scrolls and holds a bounded number; the camera
##   never leaves what is written on. Control: not centered, a line starts at the left.
## - A coil is wound outward, drawn to stay in the frame. Control: a sheet has no such scale.
## - Fresh ink is wet and dries to the color told.
## - A SECOND THING AS DATA: an inscription across a night sky, one centered line at a time, is a declaration alone.

const DT := 1.0 / 30.0
const Lettering := preload("res://src/scene/lettering.gd")

const INSCRIPTION := {"label": "Inscription", "blurb": "A unit's scene.", "framing": "subject",
	"steps": [
		{"layer": "bed", "set": {"hue": 0.68, "val": 0.12, "pools": 1}},
		{"layer": "stars", "set": {"count": 60}},
		{"layer": "lettering", "live": {"tonal": {"signal": "key"}},
			"set": {"signs": 12, "advance": 0.07, "centered": true, "measure": 0.6,
			"margin": 0.3, "zoom": 1.0, "opening": 0.0, "line_spacing": 2.0, "ink": [0.12, 0.35, 1.0], "wet_hue": 0.05,
				"dry": 5.0}}]}


## A show that plays one chord.
class Feed:
	extends ShowFeed
	var note := 0

	func signature() -> PackedFloat32Array:
		var out := PackedFloat32Array()
		out.resize(16)
		out[note] = 1.0
		out[(note + 4) % 12] = 0.5
		return out


var _scenes: Array[GhostScene] = []
var _feed := Feed.new()


func _init() -> void:
	_writes()
	_hears()
	_sheet()
	_coils()
	_dries()
	_second()
	for s in _scenes:
		s.free()
	_feed.free()
	print("lettering_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _layer(told: Dictionary, sv := 5) -> Lettering:
	var scene := GhostScene.new()
	scene.size = Vector2(960, 540)
	scene.feed = _feed
	_scenes.append(scene)
	var r := RandomNumberGenerator.new()
	r.seed = sv
	var l := Lettering.new(r, told)
	l.scene = scene
	l.tonal = Vector2(0.3, 0.8)
	return l


func _play(l: Lettering, secs: float, loud := 0.5, each := Callable()) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.energy = loud
		f.beat_period = 0.5
		f.movement = 0.6 if i % 40 == 39 else 0.0
		l.update(f, DT, Vector2(0.9, 0.5))
		if each.is_valid():
			each.call()


func _text(l: Lettering) -> Array:
	return l._placed.map(func(s: Variant) -> int: return s.glyph)


func _writes() -> void:
	var l := _layer({"opening": 0.0, "pace": 0.5, "rest": 0.0, "word_rest": 0.0, "line_rest": 0.0})
	_play(l, 10.0)
	var n := l._written
	_ok(n > 25 and n < 60, "half a beat a sign, it writes about four a second (%d in ten)" % n)
	_play(l, 0.1)
	var at := l._reveal
	_play(l, 5.0, 0.0)
	_ok(l._written <= n + 1 and l._reveal == at and at > 0.0, "silence stops the pen mid-stroke (%.2f)" % at)
	_play(l, 2.0)
	_ok(l._written > n + 3, "control: the music back, it goes on")


func _hears() -> void:
	var texts: Array = []
	for notes: Array in [[0, 7], [0, 7], [2, 9]]:
		var l := _layer({"opening": 0.0})
		for note: int in notes:
			_feed.note = note
			_play(l, 6.0)
		texts.append(_text(l))
	_ok((texts[0] as Array).size() > 8 and texts[0] == texts[1], "the same chords write the same signs (%d)"
		% (texts[0] as Array).size())
	_ok(texts[0] != texts[2], "control: other chords others")


func _sheet() -> void:
	var l := _layer({"centered": true, "measure": 0.5, "zoom": 3.0, "pace": 0.1, "advance": 0.03, "signs": 20})
	var inside := [true, 0, true]
	_play(l, 40.0, 0.5, func() -> void:
		var h := l._frame / l._zoom
		inside[0] = bool(inside[0]) and absf(l._cam.x) <= maxf(0.0, l._right - h.x) + 0.0001 and absf(l._cam.y) <= l._bottom \
			- h.y + 0.0001
		inside[1] = maxi(int(inside[1]), l._placed.size()))
	for s in l._placed:
		inside[2] = bool(inside[2]) and s.at.x >= l._left and s.at.x + l._adv <= l._right + 0.0001
	_ok(inside[0], "the camera never leaves the sheet")
	_ok(inside[2], "no line runs past its measure")
	_ok(l._scroll_to > 0.0 and int(inside[1]) <= Lettering.MOST * 2, "the sheet scrolls and holds %d signs at most" % inside[1])
	_ok(_lopsided(l) < l._adv, "centered, each finished line stands about the middle (%.4f off)" % _lopsided(l))
	var left := _layer({"measure": 0.5, "pace": 0.1, "advance": 0.03, "signs": 20})
	_play(left, 5.0)
	_ok(left._placed.all(func(s: Variant) -> bool: return s.line.shift == 0.0), "control: not centered, a line starts at the left")


## The most any finished line's middle is off the sheet's.
func _lopsided(l: Lettering) -> float:
	var spans := {}
	for s in l._placed:
		if s.line == l._line:
			continue
		var was: Vector2 = spans.get(s.line, Vector2(INF, -INF))
		spans[s.line] = Vector2(minf(was.x, s.at.x + s.line.shift), maxf(was.y, s.at.x + s.line.shift + l._adv))
	var off := 0.0
	for k: Variant in spans:
		var span: Vector2 = spans[k]
		off = maxf(off, absf(span.x + span.y) * 0.5)
	return off


func _coils() -> void:
	var l := _layer({"coil": true, "zoom": 1.1, "pace": 0.05, "rest": 0.0, "opening": 0.2})
	_play(l, 40.0)
	var out := true
	var far := 0.0
	var was := -INF
	for s in l._placed:
		out = out and s.along > was
		was = s.along
		if l._placing(s, 1.0):
			far = maxf(far, l._pose.origin.length())
	_ok(out and l._placed.size() > 100, "a coil is wound outward (%d signs)" % l._placed.size())
	_ok(l._shrink < 0.95 and far < 0.5, "...drawn smaller to stay in the frame (%.2f, %.2f out)" % [l._shrink, far])
	var page := _layer({"pace": 0.05})
	_play(page, 5.0)
	_ok(page._shrink == 1.0, "control: a sheet is not")


func _dries() -> void:
	var l := _layer({"ink": [0.6, 0.5, 0.5], "wet_hue": 0.7, "wet_val": -0.4, "dry": 1.0, "ink_alpha": 1.0})
	var fresh := l._ink_color(0.0)
	var dry := l._ink_color(60.0)
	_ok(absf(dry.h - 0.6) < 0.01 and absf(dry.v - 0.5) < 0.01, "ink dries to the color told")
	_ok(fresh.h > 0.67 and fresh.v < 0.31, "...and is wet before it has (%.2f, %.2f)" % [fresh.h, fresh.v])


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.feed = _feed
	scene.declaration = INSCRIPTION
	scene.scene_name = "inscription"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	for i in 300:
		var f := AudioFeatures.new()
		f.energy = 0.5
		f.beat_period = 0.5
		scene.update(f, DT)
	var l: Lettering = scene.layers[2]
	_ok((scene._play as ScenePlay).error.is_empty(), "an inscription is a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	_ok(l._placed.size() > 5 and l._placed.size() < 40 and not l._ruled, "...written as it plays (%d signs)" % l._placed.size())
