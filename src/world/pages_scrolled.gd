extends RefCounted
class_name PagesScrolled

## PagesScrolled - the pages of a browsed screen kept in view of whoever reads them: each page's scroll as a hand's moves in time
## order ([Scrolled]), worked out from when each word is heard and where the acts fell ([BrowseActs]) - each word read, a
## paragraph a little ahead of its first; a link about to be tapped; a skim past the pictures to the next words read; a turn - and
## read at any moment ([method at]), so a replay lands where the reading is. How the hand scrolls is a row ([constant SCHEMA]).
##
## Pure, the pages laid out by [ScreenBrowsing]. Test: tests/format/browsing_unit.gd, tests/format/tablet_camera_check.gd.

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
	var hand := Scrolled.new(band, float(_hand["least"]), float(_hand["margin"]))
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
