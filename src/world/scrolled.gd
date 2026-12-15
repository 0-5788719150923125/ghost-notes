extends RefCounted
class_name Scrolled

## Scrolled - long sheets moved under a window by whoever reads them: each page's scroll as a hand's moves in time order
## ([OnePage]), worked out from when each word is heard and where the acts fell ([BrowseActs]) - each word read, a paragraph a
## little ahead of its first; a link about to be tapped; a skim past the pictures to the next words read; a turn - and read at any
## moment ([method at]), so a replay lands where the reading is. How the hand scrolls is a row ([constant SCHEMA]).
##
## Pure, the pages laid out by [ScreenBrowsing]. Test: tests/world/scrolled_unit.gd (one page under its window),
## tests/format/browsing_unit.gd, tests/format/tablet_camera_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"from": {"type": "fraction", "default": 0.25, "blurb": "The line being read is kept from here down the view..."},
	"to": {"type": "fraction", "default": 0.7, "blurb": "...to here: past it a drag brings it to the head."},
	"least": {"type": "fraction", "default": 0.15,
		"blurb": "A swipe that would move the page less than this much of the view is not made: text in a good place stays."},
	"margin": {"type": "fraction", "default": 0.06,
		"blurb": "A link this close to the top or bottom of the view is scrolled into it before it is tapped."},
	"ahead": {"type": "seconds", "default": 1.8,
		"blurb": "A paragraph is brought up this long before its first word, in the rest after the one before where that is long enough..."},
	"line": {"type": "seconds", "default": 0.9, "blurb": "...and a line this long before it is read."}}}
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

## One page under the window, told of each thing read, looked at and reached for as it comes, in order of time ([method read],
## [method begin], [method look], [method reach], [method turned]): what is read kept inside a [member band] of the view, a
## paragraph about to be read brought to the band's head before its first word, pictures stopped on, what is about to be touched
## fetched into view, and text already in a good place left where it is. It answers with [member moves], each [method
## ScreenBrowsing.move]'s with the layout it is in (`o`): drags for reading, flicks for a reach. Lines and paragraphs are spans
## down the page, in its pixels.
class OnePage:
	## Where what is read is kept, from and to, shares of the view; the least a swipe to a paragraph is worth making, where that
	## is on screen already; how near the view's edges a thing is fetched before it is touched.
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

	## Where the page goes for a paragraph [param span] about to be read, from [param at]: where it is, if it is inside the band;
	## else its top to the band's head, unless that is less than [member least] and it is on screen.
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

	## The page looked down from [param t] for [param secs]: to each of [param pictures] (the middle of each, to the band's),
	## dragged for [param drag] seconds and [param dwell] from one to the next, then to the paragraph [param next] read after
	## them, for what is left; with no [param next] (nothing), [param on] views further down.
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

	## What stands at [param span] (top, bottom) about to be touched: flicked into view over [param secs] from [param t], where it
	## is not on screen or too near its edge.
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


## Where what is read is kept, from and to, shares of the view.
var band := Vector2(0.25, 0.7)

var _hand: Dictionary
var _doc := {}
var _screen: ScreenBrowsing
var _acts: BrowseActs
var _moves := {}                 # page -> its scroll's moves ([method ScreenBrowsing.move])...
var _time := {}                  # ...each move's time...
var _laid := {}                  # ...and the layout it is in (-1 for none said)
var _spans := {}                 # "page|orient|block" -> Vector2(top, bottom), see _block_span
var _block_words := {}           # "page|block" -> the words in it


func _init(row: Dictionary) -> void:
	_hand = Schema.filled(row, SCHEMA)
	band = Vector2(float(_hand["from"]), float(_hand["to"]))


## The pages of [param doc] on [param screen], the hand's acts [param acts]: none moved yet.
func begin(doc: Dictionary, screen: ScreenBrowsing, acts: BrowseActs) -> void:
	_doc = doc
	_screen = screen
	_acts = acts
	_spans = {}
	_block_words = {}
	still()


## No page moved: before its words are heard.
func still() -> void:
	_moves = {}
	_time = {}
	_laid = {}


## Every page's moves, for spoken words heard from [param st0] to [param st1] ([constant ReadingFollower.NO_TIME] where one is
## not yet) and the acts where they fell.
func plan(st0: PackedFloat32Array, st1: PackedFloat32Array) -> void:
	still()
	for p in (_doc["pages"] as Array).size():
		var shown := _acts.shown_at(p)
		if shown == INF:
			continue
		var list := _page_moves(p, shown, st0, st1)
		_moves[p] = list
		var times := PackedFloat64Array()
		var layouts := PackedInt32Array()
		for f: Dictionary in list:
			times.append(float(f["t"]))
			layouts.append(int(f.get("o", -1)))
		_time[p] = times
		_laid[p] = layouts


## What moves page [param p], up from [param shown], as it comes: `{t, kind, wi...}` in time order.
func _events(p: int, st0: PackedFloat32Array, st1: PackedFloat32Array) -> Array:
	var spoken: PackedInt32Array = _doc["spoken"]
	var words: Array = _doc["words"]
	var out: Array = []
	var last_block := -1
	for si in spoken.size():
		var w: Dictionary = words[spoken[si]]
		if int(w["page"]) != p or st0[si] == ReadingFollower.NO_TIME:
			continue
		# a paragraph's first word is checked early, in the rest before it
		var lead := int(w["block"]) != last_block
		last_block = int(w["block"])
		var t := st0[si] - float(_hand["line"])
		if lead:
			t = st0[si] - float(_hand["ahead"])
			if si > 0 and st1[si - 1] != ReadingFollower.NO_TIME:
				t = maxf(t, st1[si - 1] + 0.1)
		out.append({"t": t, "kind": "read", "wi": spoken[si], "lead": lead, "block": int(w["block"])})
	for e: Dictionary in _acts.sched:
		var a: Dictionary = e["a"]
		var kind := String(a["kind"])
		var ph := BrowseActs.phases(a)
		var t0 := float(e["t0"])
		var s := float(e["s"])
		if (kind == "link" or kind == "skim") and int(a["from"]) == p and a.has("word"):
			out.append({"t": t0 + float(ph["scroll0"]) * s, "kind": kind, "wi": int(a["word"]), "pics": a.get("pics", []),
				"depth": float(a.get("depth", 1.1)), "w": (float(ph["scroll1"]) - float(ph["scroll0"])) * s})
		elif kind == "rotate":
			out.append({"t": t0 + (float(ph["fade0"]) + float(ph["fade1"])) * 0.5 * s + 0.001, "kind": "turn"})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	return out


func _page_moves(p: int, shown: float, st0: PackedFloat32Array, st1: PackedFloat32Array) -> Array:
	var words: Array = _doc["words"]
	var o := _acts.orient_at(shown)
	var hand := OnePage.new(band, float(_hand["least"]), float(_hand["margin"]))
	hand.open(ScreenBrowsing.view(o), _screen.page(p, o).height, o)
	for x: Dictionary in _events(p, st0, st1):
		var t := maxf(float(x["t"]), shown)
		if x["kind"] == "turn":
			var to := _acts.orient_at(t)
			if to != o:
				o = to
				hand.turned(t, ScreenBrowsing.view(o), _screen.page(p, o).height, o)
			continue
		var on := _screen.page(p, o)
		var r: Rect2 = on.word_rect.get(int(x["wi"]), Rect2())
		match String(x["kind"]):
			"read":
				if bool(x["lead"]):
					hand.begin(t, _block_span(p, o, int(x["block"])))
				else:
					hand.read(t, Vector2(r.position.y, r.end.y))
			"skim":
				# each picture held still for a real look, then the next words - or a glance before leaving: a screen for an
				# unread page, a third of one on a real page, whose top is the part worth looking at
				var pics := PackedFloat32Array()
				for bi: Variant in x["pics"]:
					var pr: Rect2 = on.block_rect.get(int(bi), Rect2())
					if pr.size.y > 0.0:
						pics.append(pr.get_center().y)
				var next: Variant = null
				if int(x["wi"]) >= 0:
					next = _block_span(p, o, int((words[int(x["wi"])] as Dictionary)["block"]))
				hand.look(t, float(x["w"]), pics, next, float(x["depth"]), WebScript.PICTURE_DRAG, WebScript.PICTURE_DWELL)
			"link":
				hand.reach(t, float(x["w"]), Vector2(r.position.y, r.end.y))
	return hand.moves


## The extent of block [param bi] of page [param p] in the layout for [param o], top to bottom, from its words' rects - a heading
## together with what follows it.
func _block_span(p: int, o: int, bi: int) -> Vector2:
	var key := "%d|%d|%d" % [p, o, bi]
	if _spans.has(key):
		return _spans[key]
	if _block_words.is_empty():
		var words: Array = _doc["words"]
		for wi in words.size():
			var w: Dictionary = words[wi]
			var in_block := "%d|%d" % [int(w["page"]), int(w["block"])]
			if not _block_words.has(in_block):
				_block_words[in_block] = []          # an Array: a packed array taken out of a dictionary is a copy
			(_block_words[in_block] as Array).append(wi)
	var on := _screen.page(p, o)
	var out := Vector2(INF, -INF)
	var blocks: Array = (_doc["pages"][p] as Dictionary)["blocks"]
	var take := [bi]
	if bi < blocks.size() and String((blocks[bi] as Dictionary)["kind"]) == "heading" and bi + 1 < blocks.size():
		take.append(bi + 1)
	for b: int in take:
		for wi: int in _block_words.get("%d|%d" % [p, b], []):
			var r: Rect2 = on.word_rect.get(wi, Rect2())
			if r.size.y > 0.0:
				out = Vector2(minf(out.x, r.position.y), maxf(out.y, r.end.y))
	if out.x == INF:
		out = Vector2.ZERO
	_spans[key] = out
	return out


## Page [param p]'s scroll at [param t], in the layout for orientation [param o]: during a dissolve both layouts are on screen,
## and the one not the page's own is given the same share of its length.
func at(p: int, t: float, o: int) -> float:
	var list: Array = _moves.get(p, [])
	var pos := ScreenBrowsing.scroll_at(list, t)
	var own := _acts.orient_at(_acts.shown_at(p))
	var times: PackedFloat64Array = _time.get(p, PackedFloat64Array())
	var layouts: PackedInt32Array = _laid.get(p, PackedInt32Array())
	for k in times.size():
		if times[k] > t:
			break
		if layouts[k] >= 0:
			own = layouts[k]
	if own == o:
		return pos
	var from := maxf(1.0, _screen.page(p, own).height - ScreenBrowsing.view(own))
	var to := maxf(0.0, _screen.page(p, o).height - ScreenBrowsing.view(o))
	return clampf(pos / from * to, 0.0, to)
