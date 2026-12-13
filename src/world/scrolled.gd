extends RefCounted
class_name Scrolled

## Scrolled - a long page moved under a window by whoever reads it: what is read kept inside a [member band] of the view, a
## paragraph about to be read brought to the band's head before its first word, pictures stopped on, and what is about to be
## touched fetched into view. Text already in a good place stays where it is. Told of each as it comes, in order of time ([method
## read], [method begin], [method look], [method reach], [method turned]), it answers with [member moves], each [method
## ScreenBrowsing.move]'s with the layout it is in (`o`): drags for reading, flicks for a reach.
##
## What is read and when, and where it stands on the page, is its owner's: lines and paragraphs are given as spans down the page,
## all in the page's pixels. Pure. Test: tests/world/scrolled_unit.gd.

## Less than this to go is not worth a hand's move: to a picture, to what is reached for (px).
const NEAR := 6.0
const NEAR_REACH := 8.0
## What stands within this of the view's top is as good as off it, a paragraph opening past this far down it is not on it yet, and
## a picture within this of where it is wanted is there (shares of the view).
const EDGE := 0.02
const FOOT := 0.9
const AS_GOOD := 0.06
## What is reached for is brought this far down the view, by flicks of at most this many views.
const REACH_TO := 0.45
const FLICK := 1.1

## Where what is read is kept, from and to, shares of the view; the least a swipe to a paragraph is worth making, where that is on
## screen already; how near the view's edges a thing is fetched before it is touched.
var band := Vector2(0.25, 0.7)
var least := 0.15
var margin := 0.06
var moves: Array = []
var view := 1.0                  # how tall the window is, how far down the page goes, and the layout it is in
var most := 0.0
var layout := 0
var _at := 0.0                   # where the page is bound
var _busy := -INF                # a hand at something until then: what is read meanwhile moves nothing


func _init(in_band: Vector2, least_swipe: float, touch_margin: float) -> void:
	band = in_band
	least = least_swipe
	margin = touch_margin


## A page [param tall] under a window [param of_view] tall, in layout [param of_layout], from its top.
func open(of_view: float, tall: float, of_layout: int) -> void:
	moves = []
	_at = 0.0
	_busy = -INF
	_laid(of_view, tall, of_layout)


func _laid(of_view: float, tall: float, of_layout: int) -> void:
	view = of_view
	most = maxf(0.0, tall - of_view)
	layout = of_layout


## The page laid out anew at [param t] (a screen turned): at the same share of its length.
func turned(t: float, of_view: float, tall: float, of_layout: int) -> void:
	var share := ScreenBrowsing.scroll_at(moves, t) / maxf(1.0, most)
	_laid(of_view, tall, of_layout)
	_at = clampf(share * most, 0.0, most)
	ScreenBrowsing.jump(moves, t, _at)["o"] = layout


func _move(t: float, to: float, dur: float, law := "drag") -> void:
	ScreenBrowsing.move(moves, t, to, dur, law)["o"] = layout


func _drag(t: float, to: float) -> void:
	if to == _at:
		return
	_at = to
	var dur := ScreenBrowsing.drag_time(absf(_at - ScreenBrowsing.scroll_at(moves, t)))
	_move(t, _at, dur)
	_busy = t + dur


## The line [param line] (top, bottom) read at [param t]: past the band's foot or off the top, dragged to its head.
func read(t: float, line: Vector2) -> void:
	if t >= _busy and (line.y > _at + view * band.y or line.x < _at + view * EDGE):
		_drag(t, clampf(line.x - view * band.x, 0.0, most))


## The paragraph [param span] (top, bottom) about to be read, at [param t].
func begin(t: float, span: Vector2) -> void:
	if t >= _busy:
		_drag(t, placed(span, _at))


## Where the page goes for a paragraph [param span] about to be read, from [param at]: where it is, if it is inside the band; else
## its top to the band's head, unless that is less than [member least] and it is on screen.
func placed(span: Vector2, at: float) -> float:
	if span.y <= span.x:
		return at
	var on_screen := span.x >= at + view * EDGE and span.x < at + view * FOOT
	if on_screen and span.y <= at + view * band.y:
		return at
	var to := clampf(span.x - view * band.x, 0.0, most)
	if on_screen and absf(to - at) < view * least:
		return at
	return to


## The page looked down from [param t] for [param secs]: to each of [param pictures] (the middle of each, to the band's), dragged
## for [param drag] seconds and [param dwell] from one to the next, then to the paragraph [param next] read after them, for what
## is left; with no [param next] (nothing), [param on] views further down.
func look(t: float, secs: float, pictures: PackedFloat32Array, next: Variant, on: float, drag: float, dwell: float) -> void:
	var stops := PackedFloat64Array()
	var at := _at
	for mid in pictures:
		var to := clampf(mid - view * (band.x + band.y) * 0.5, 0.0, most)
		at = at if absf(to - at) < view * AS_GOOD else to
		stops.append(at)
	stops.append(placed(next, at) if next is Vector2 else clampf(ScreenBrowsing.scroll_at(moves, t) + view * on, 0.0, most))
	var when := t
	for k in stops.size():
		if absf(stops[k] - ScreenBrowsing.scroll_at(moves, when)) >= NEAR:
			_move(when, stops[k], maxf(1.0, t + secs - when) if k == stops.size() - 1 else drag)
		when += dwell
	_at = stops[stops.size() - 1]
	_busy = t + secs


## What stands at [param span] (top, bottom) about to be touched: flicked into view over [param secs] from [param t], where it is
## not on screen or too near its edge.
func reach(t: float, secs: float, span: Vector2) -> void:
	var from := ScreenBrowsing.scroll_at(moves, t)
	if span.x >= from + view * margin and span.y <= from + view * (1.0 - margin):
		return
	var want := clampf(span.x - view * REACH_TO, 0.0, most)
	if absf(want - from) < NEAR_REACH:
		return
	var flicks := maxi(1, ceili(absf(want - from) / (view * FLICK)))
	for f in flicks:
		var to := lerpf(from, want, float(f + 1) / float(flicks))
		_move(t + secs * float(f) / float(flicks), to,
			minf(ScreenBrowsing.fling_time(absf(to - from) / float(flicks)), secs / float(flicks) * 1.5), "fling")
	_at = want
	_busy = t + secs
