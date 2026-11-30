extends FormatPart
class_name TabletPart

## TabletPart - a tablet over show time (next/formats_as_data.md): picked up and its screen woken (`tablet` acts, `up`), browsed
## as the tablet format browses - each `page` act a page of the tablet's pages ([TabletScript], [TabletPage]) reached by a link
## tapped, an address typed into the bar, a search into the page's own box, the back arrow or a new tab - loading, scrolled to
## what the room says off it (the sentences read whole lit as they are said) or eased down it, a reply typed into its message box
## (`post`) as it is said and sent, a live page's sound button tapped round what is heard through it; laid down lit until it locks
## itself, and playing live into its player once a `live` act on it has begun. A pure function of show time, the format's acts
## ([method Format.act_plan]) and the words heard ([method Format.words_followed]). The format hands it the tablet's pages and the
## words said ([method took]); what else it needs it asks through the format ([method Format.asked]: the clock's `minutes_at`, a
## page picture's `picture` and the `live_texture`, the eye's `arrival_at` the tablet, a moment `on_reading` after a mid-way
## start, when a reply is `sent_at`); it says what its screen shows ([method tablet_at]) and how far it is lifted ([method lift]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's tablet).

const FIELDS := {
	"glow": {"label": "Glow", "type": "num", "default": 0.6,
		"blurb": "How bright its screen glows lit (the tablet format's own is 1.15, in a lighter room): a page read in the dark keeps its words' color, never blown out."},
	"face": {"label": "Face", "type": "text", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"leave": {"label": "Leaving", "type": "num", "default": 1.0,
		"blurb": "How far into laying it down the eye leaves the tablet (seconds at speed 1)."},
	"role": {"label": "Role", "type": "text", "default": "tablet",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
	"held": {"label": "Held", "type": "point", "default": [0.0, -0.05, -0.24],
		"blurb": "Where the tablet in the hand is heard, in the eye's frame (meters)."},
}
## The screen (px).
const SIZE := Vector2i(1200, 1600)
## The tablet (seconds): picked up and its screen woken; laid back down; a key of an address typed, then the page loading; a link
## looked at before it is tapped; a page come up looked at before anything else, or one come back to (reloaded, or by the
## back arrow). A search typed into a page's own box: the box found and tapped, the hand over the keys, its words at the
## tablet format's pace ([method TabletScript.char_times]), then looked over before they are entered. A new tab: its plus
## tapped and the blank tab looked at. A reply typed into a page's message box: the box found and tapped before its words,
## and after them its Send pressed and the box seen empty (an action `sent`, nothing but the voice's rest for it).
const UP := 1.2
const DOWN := 1.8
const KEY := 0.11
const GO := 0.6
const TAP := 1.4
const LOOK := 2.5
const AGAIN := 1.0
const BOX := 1.2
const HAND := 0.4
const ENTER := 0.7
const POST := 1.8
## The tablet's screen once it is laid down: left lit this long (seconds), dimmed to this share for the last of them, then dark
## in a moment - a screen locking itself.
const LOCK := 30.0
const DIM := 5.0
const DIMMED := 0.35
const OFF := 0.4
## The tablet's page: eased to what is said over EASE seconds, what is said kept this far down the view; with nothing said on it,
## eased down the page over the time it is up (GLIDE_LEAST seconds or more: a page left sooner stays where it is), never faster
## than GLIDE pixels a second (a reader's skim, never past where its writing ends: the desk's pages have no padding), or DRIFT
## pixels a second while how long it is up is not known. A word said is followed where it is this long and the word said after it
## is the next one there (a phrase, never one stray word), or where it reads on from the last word followed; a run of READ_RUN
## words read on lights the sentences it reads whole as the tablet format lights what its voice reads; a word is looked for this
## many words on from the last. What the finger goes to is brought this far down the view (a link, a search box; a message box,
## which the keyboard rises under), unless it is in view already, this far from the view's edges. The keyboard rises and goes down
## over KEYBOARD seconds, a key under the finger shows for KEY_SHOWN seconds.
const PAGE_EASE := 0.9
const PAGE_GLIDE := 36.0
const PAGE_GLIDE_LEAST := 2.0
const TAP_KEEP := 0.4
const BOX_KEEP := 0.3
const TAP_MARGIN := 0.06
const KEYBOARD := 0.45
## How far above the keyboard a live page's message box stands while a reply is typed (px on the tablet's screen).
const KEYBOARD_CLEAR := 18.0
## A live page's sound is tapped on this long before a voice heard through the tablet begins, and off this long after it
## ends (s).
const SOUND_LEAD := 0.45
const SOUND_TAIL := 0.5
const KEY_SHOWN := 0.18
const PAGE_KEEP := 0.32
const PAGE_DRIFT := 18.0
const FOLLOW_LETTERS := 5
const READ_RUN := 3
const FOLLOW_WINDOW := 400

var _vp: SubViewport
var _face: _Screen
var _glass: ShaderMaterial = null
var _doc := {}                   # the tablet's pages as the tablet format reads them ([TabletScript])
var _pages := {}                 # ...a page's index -> its [TabletPage], set when first shown
var _follow := {}                # a page's act -> where it scrolls to as words on it are said ([method page_follow])
var _char0 := PackedInt32Array() # a page word -> its first letter's place in the pages' text (for the hues it is lit in)
var _hue0 := 0.0
var _spoken := PackedStringArray()
var _heard: Array = []
var _seed := 0
var _secs := Vector2.ZERO        # how long its slide takes and the least its carry takes
var _acts: Array = []
var _t0 := PackedFloat32Array()
var _sp := PackedFloat32Array()
var _chars := {}
var _said0 := PackedFloat32Array()
var _said1 := PackedFloat32Array()
var _spoken_n := 0


## The tablet's pages ([param doc], as [TabletScript] reads them), the words the script says ([param spoken]) and the runs of them
## heard through the tablet ([param heard]: `{band, from, to}`), for desk number [param seed]: every page made again as it is
## shown.
func begin(doc: Dictionary, spoken: PackedStringArray, heard: Array, seed: int) -> void:
	_doc = doc
	_spoken = spoken
	_heard = heard
	_seed = seed
	_pages = {}
	_follow = {}
	_char0 = PackedInt32Array()
	var letters := 0
	for w in _doc.get("words", []):
		_char0.append(letters)
		letters += String((w as Dictionary)["text"]).length() + 1
	_hue0 = float(hash([seed, "hue"]) & 0xFFFF) / 65535.0


## What it worked out of the words said let go: the acts were placed again.
func forget() -> void:
	_follow = {}


## How long its slide out takes and the least its carry takes ([param secs]: `(slide, carry)`).
func carry(secs: Vector2) -> void:
	_secs = secs


## The acts and the words as they stand now.
func _p() -> void:
	var plan := format.act_plan() if format != null else {}
	_acts = plan.get("acts", [])
	_t0 = plan.get("t0", PackedFloat32Array())
	_sp = plan.get("sp", PackedFloat32Array())
	_chars = plan.get("chars", {})
	var w := format.words_followed() if format != null else {}
	var f: ReadingFollower = w.get("follower")
	_said0 = f.said0 if f != null else PackedFloat32Array()
	_said1 = f.said1 if f != null else PackedFloat32Array()
	_spoken_n = int(w.get("spoken_n", 0))


func _sent_at(k: int) -> float:
	return float(format.asked("sent_at", [k], INF))


func _on_reading(i: int, x: float) -> float:
	return float(format.asked("on_reading", [i, x], x))


func _word_t0(si: int) -> float:
	return INF if si < 0 or si >= _said0.size() or _said0[si] == ReadingFollower.NO_TIME else _said0[si]


func _word_t1(si: int) -> float:
	return INF if si < 0 or si >= _said1.size() or _said1[si] == ReadingFollower.NO_TIME else _said1[si]


## Page [param pi] set for the tablet's screen, and its words in reading order with how far down each is: `{page, words:
## [[norm, y]], links: {url key: Rect2}, own: every word written on it, drawn or not, in order}` ({} for no such page).
func _tablet_page(pi: int) -> Dictionary:
	_p()
	if _pages.has(pi):
		return _pages[pi]
	var out := {}
	if pi >= 0 and pi < (_doc.get("pages", []) as Array).size():
		var tp := TabletPage.new()
		tp.placeholders = false
		var view := float(SIZE.y) - TabletChrome.TOP
		tp.build(_doc, pi, float(SIZE.x), view * 2.4, view)
		var words: Array = []
		var links := {}
		var all: Array = _doc["words"]
		var keys := tp.word_rect.keys()
		keys.sort()
		for wi in keys:
			var w: Dictionary = all[int(wi)]
			var r: Rect2 = tp.word_rect[wi]
			words.append([String(w["norm"]), r.position.y, int(wi)])
			var link := String(w.get("link", ""))
			if not link.is_empty() and not links.has(TabletScript.url_key(link)):
				links[TabletScript.url_key(link)] = r
		var own := PackedInt32Array()
		for wi in all.size():
			if int((all[wi] as Dictionary)["page"]) == pi:
				own.append(wi)
		out = {"page": tp, "words": words, "links": links, "own": own}
	_pages[pi] = out
	return out


## When page action [param i] does each thing, in show time: `{keys (each key typed, in the bar or the page's own box), tap
## (the finger down: on a link, a search box, the back arrow, the new tab's plus; INF for none), edit (the bar or box taken
## and the keyboard rising; INF where nothing is typed), load (what was typed entered, the page loading from), go (how long
## it loads), shown (up from)}`.
func page_times(i: int) -> Dictionary:
	_p()
	var a: Dictionary = _acts[i]
	var t := _t0[i]
	var sp := _sp[i]
	var keys := PackedFloat32Array()
	var tap := INF
	var edit := INF
	var load := t
	var go := TabletPart.GO / sp
	match String(a["how"]):
		"tap":
			tap = t + (TabletPart.TAP - 0.25) / sp
			load = t + TabletPart.TAP / sp
		"again":
			go = TabletPart.AGAIN * 0.7 / sp
		"back":
			tap = t + 0.3 / sp
			load = t + 0.45 / sp
			go = 0.1 / sp
		"tab":
			tap = t + 0.35 / sp
			load = t + 0.6 / sp
			go = 0.0
		_:
			var typed := String(a["text"])
			if bool(a["bar"]):
				edit = t
				for k in typed.length():
					keys.append(t + (0.3 + TabletPart.KEY * float(k)) / sp)
				load = t + (0.4 + TabletPart.KEY * float(typed.length())) / sp
			else:
				# into the page's own box: found and tapped, then typed as the tablet format types
				tap = t + (TabletPart.BOX - 0.3) / sp
				edit = t + TabletPart.BOX / sp
				var at := TabletScript.char_times(typed)
				for k in typed.length():
					keys.append(edit + (TabletPart.HAND + at[k]) / sp)
				load = edit + (TabletPart.box_typing(typed) + TabletPart.ENTER) / sp
	return {"keys": keys, "tap": tap, "edit": edit, "load": load, "go": go, "shown": load + go}


## The page action before [param i] (-1 for none): what is up on the tablet as it begins.
func _page_before(i: int) -> int:
	for k in range(i - 1, -1, -1):
		if String((_acts[k] as Dictionary)["kind"]) == "page":
			return k
	return -1


## The page of page action [param i] scrolled at [param t] (px down it): still while it is first looked at, where it came up
## ([method _page_base]), and never looked at before the camera is on the tablet ([method _tablet_seen]); then to each word said
## on it as it is said, and to its message box for a reply typed into it ([method page_follow]); with none, eased down the page
## over the time it is up ([constant PAGE_GLIDE]).
func _page_scroll(i: int, t: float) -> float:
	_p()
	var a: Dictionary = _acts[i]
	var pg := _tablet_page(int(a["page"]))
	if pg.is_empty() or _t0[i] == INF:
		return 0.0
	var view := float(SIZE.y) - TabletChrome.TOP
	var most := maxf((pg["page"] as TabletPage).height - view, 0.0)
	var base := minf(_page_base(i), most)
	var look := TabletPart.LOOK if String(a["how"]) in ["type", "tap", "search"] else TabletPart.AGAIN * 0.5
	var start := maxf(float(page_times(i)["shown"]), _tablet_seen(i)) + look / _sp[i]
	if t <= start:
		return base
	var marks: Array = page_follow(i, view, most)["marks"]
	if not marks.is_empty() or not (a.get("said", []) as Array).is_empty():
		var from := base
		var goal := base
		var since := start
		for m in marks:
			var at := maxf(float((m as Array)[0]), start)
			if at > t:
				break
			from = lerpf(from, goal, smoothstep(0.0, 1.0, (at - since) / PAGE_EASE))
			since = at
			# held to the page here: the marks are kept as first worked out, which may be for the words lit, unbounded
			goal = minf(float((m as Array)[1]), most)
		return lerpf(from, goal, smoothstep(0.0, 1.0, (t - since) / PAGE_EASE))
	var end := _page_end(i)
	if end < INF:
		if end - start < PAGE_GLIDE_LEAST:
			return base
		return lerpf(base, minf(most, base + PAGE_GLIDE * (end - start)), smoothstep(0.0, 1.0, (t - start) / (end - start)))
	return minf(base + (t - start) * PAGE_DRIFT, most)


## When the camera is on the tablet page action [param i] is on: as long after it was picked up as the camera takes to turn
## there (the format's `arrival`; -INF where it was not). A page is looked at from then,
## so the first page of a tablet just picked up stays where it came up until the camera has got to it.
func _tablet_seen(i: int) -> float:
	for k in range(i - 1, -1, -1):
		var b: Dictionary = _acts[k]
		if String(b["kind"]) == "tablet":
			if not bool(b["up"]) or _t0[k] == INF:
				return -INF
			return _t0[k] + float(format.asked("arrival_at", [_t0[k] - 0.01, String(setting("role"))], 0.0))
	return -INF


## Where the page of page action [param i] stands as it comes up: its top - or, come back to by the back arrow or loaded
## again, where it was left ([method _page_left]).
func _page_base(i: int) -> float:
	var a: Dictionary = _acts[i]
	match String(a["how"]):
		"back":
			var j := int(a.get("resume", -1))
			return _page_left(j) if j >= 0 else 0.0
		"again":
			var j := _page_before(i)
			return _page_left(j) if j >= 0 else 0.0
	return 0.0


## Where the page of page action [param j] is scrolled as it is left: as it stood, or brought to what the finger went to on
## it ([method _reach_scroll]).
func _page_left(j: int) -> float:
	_p()
	var k := -1
	for n in range(j + 1, _acts.size()):
		if String((_acts[n] as Dictionary)["kind"]) == "page":
			k = n
			break
	if k < 0 or _t0[k] == INF or _t0[j] == INF:
		return 0.0
	var reached := _reach_scroll(j, k)
	return reached if reached >= 0.0 else _page_scroll(j, _t0[k])


## What page action [param k] puts the finger to on the page of [param j], the one up before it: the link it taps, or the
## search box it types into - where that is on the page (a zero rect for neither).
func _reach_rect(j: int, k: int) -> Rect2:
	var a: Dictionary = _acts[k]
	var bp := _tablet_page(int((_acts[j] as Dictionary)["page"])) if j >= 0 else {}
	if bp.is_empty():
		return Rect2()
	match String(a["how"]):
		"tap":
			return (bp["links"] as Dictionary).get(TabletScript.url_key(String(a["url"])), Rect2())
		"search":
			return Rect2() if bool(a["bar"]) else (bp["page"] as TabletPage).search_rect
	return Rect2()


## Where the page of page action [param j] is brought to for what page action [param k] reaches on it ([method
## _reach_rect]; -1 for nothing): where it stands if that is in view, else that [constant TAP_KEEP] down the view.
func _reach_scroll(j: int, k: int) -> float:
	_p()
	var r := _reach_rect(j, k)
	if r.size == Vector2.ZERO:
		return -1.0
	var view := float(SIZE.y) - TabletChrome.TOP
	var most := maxf((_tablet_page(int((_acts[j] as Dictionary)["page"]))["page"] as TabletPage).height - view, 0.0)
	var at := _page_scroll(j, _t0[k])
	# a box is typed into over the keyboard: it is kept in the part of the view the keyboard leaves
	var foot := 1.0 - TAP_MARGIN if String((_acts[k] as Dictionary)["how"]) == "tap" else 1.0 - TabletChrome.KEYBOARD \
		- TAP_MARGIN
	if r.position.y >= at + view * TAP_MARGIN and r.end.y <= at + view * foot:
		return at
	return clampf(r.position.y - view * TAP_KEEP, 0.0, most)


## When page action [param i] is no longer up: the next page, or the tablet put down (INF until placed).
func _page_end(i: int) -> float:
	_p()
	for k in range(i + 1, _acts.size()):
		var b: Dictionary = _acts[k]
		if String(b["kind"]) == "page" or (String(b["kind"]) == "tablet" and not bool(b["up"])):
			return _t0[k]
	return INF


## How page action [param i] follows what is said while it is up: `{marks: [[when, to]], lit: [[page word, spoken word]]}`.
## A word said is found on the page reading on from the last one found (the next word there), or - one of
## [constant FOLLOW_LETTERS] letters or more, the word said after it the next word there - further on within
## [constant FOLLOW_WINDOW] words, its run starting back at the words said just before it that stand just before it there
## (the short words a phrase is never found by); each found is a mark the
## page scrolls to, kept [constant PAGE_KEEP] down the view ([param view] high, [param most] the furthest down), and a run of
## [constant READ_RUN] or more read on in a row is read off the page, the sentences it reads whole there lit as they are said
## ([method _read_whole]). A reply typed into the
## page is a mark too, its message box brought [constant BOX_KEEP] down the view, and its words are typed, never followed.
## A page with places marked for what is said (the script's `said` marks) goes to those alone, each as its words
## begin ([method _said_place]): no word is looked for on it, and none lit.
func page_follow(i: int, view: float, most: float) -> Dictionary:
	_p()
	if _follow.has(i):
		return _follow[i]
	var a: Dictionary = _acts[i]
	var pg := _tablet_page(int(a["page"]))
	var marks: Array = []
	var lit: Array = []
	var words: Array = pg.get("words", [])
	var spoken: PackedStringArray = _spoken
	var end := _spoken_n
	var posts: Array = []                 # the replies typed into it
	for k in range(i + 1, _acts.size()):
		var b: Dictionary = _acts[k]
		if String(b["kind"]) == "page" or (String(b["kind"]) == "tablet" and not bool(b["up"])):
			end = int(b["after"])
			break
		if String(b["kind"]) == "post":
			posts.append(k)
	var cursor := 0
	var used := int(a["after"]) - 1       # the last spoken word followed or typed: a run reaches back no further
	var run: Array = []                   # [page word, spoken word] read on in a row
	var complete := true
	var places: Array = a.get("said", []) if not pg.is_empty() else []
	for si in range(int(a["after"]), mini(end, spoken.size())):
		var typed := false
		for k in posts:
			var post: Dictionary = _acts[k]
			if si == int(post["from"]) and not pg.is_empty():
				if _t0[k] == INF:
					complete = false
				else:
					marks.append([_t0[k] + 0.1,
						clampf((pg["page"] as TabletPage).reply_rect.position.y - view * BOX_KEEP, 0.0, most)])
			typed = typed or (si >= int(post["from"]) and si < int(post["to"]))
		if not complete:
			break
		if typed:
			if run.size() >= READ_RUN:
				lit.append_array(_read_whole(run))
			run = []
			used = si
			continue
		var w := String(spoken[si])
		var t := _word_t0(si)
		if t == INF:
			complete = false
			break
		if not places.is_empty():
			continue
		var j := -1
		# a mark with no letters on the page (a dash, an arrow) is read past, never said
		while not run.is_empty() and cursor < words.size() and String((words[cursor] as Array)[0]).is_empty():
			cursor += 1
		if cursor < words.size() and String((words[cursor] as Array)[0]) == w and not run.is_empty() \
				and (not _ends_sentence(words[cursor - 1]) or si + 1 >= spoken.size() or cursor + 1 >= words.size()
				or String((words[cursor + 1] as Array)[0]) == String(spoken[si + 1])):
			# reading on past a sentence's end there takes a phrase, as finding one does ("me. I moved" is not "I have")
			j = cursor
		elif w.length() >= FOLLOW_LETTERS and si + 1 < spoken.size():
			# a phrase found further on: this word and the next said, one after the other there
			for k in range(cursor, mini(cursor + FOLLOW_WINDOW, words.size() - 1)):
				if String((words[k] as Array)[0]) == w and String((words[k + 1] as Array)[0]) == String(spoken[si + 1]):
					j = k
					break
		if j < 0:
			if run.size() >= READ_RUN:
				lit.append_array(_read_whole(run))
			run = []
			continue
		if not run.is_empty() and j != cursor:
			if run.size() >= READ_RUN:
				lit.append_array(_read_whole(run))
			run = []
		if run.is_empty():
			# a phrase found starts its run back at the words said just before it that stand just before it there (the
			# short ones a phrase is never found by: "A woman in", "Same here. This one sat across"), so it is read whole
			var back := 1
			var pj := j - 1
			while si - back > used and pj >= cursor:
				if String((words[pj] as Array)[0]).is_empty():
					pj -= 1
					continue
				if String((words[pj] as Array)[0]) != String(spoken[si - back]) or _word_t0(si - back) == INF:
					break
				run.push_front([int((words[pj] as Array)[2]), si - back])
				back += 1
				pj -= 1
			if not run.is_empty():
				t = _word_t0(int((run[0] as Array)[1]))
		run.append([int((words[j] as Array)[2]), si])
		marks.append([t, clampf(float((words[j] as Array)[1]) - view * PAGE_KEEP, 0.0, most)])
		cursor = j + 1
		used = si
	if run.size() >= READ_RUN:
		lit.append_array(_read_whole(run))
	if not places.is_empty():
		var from := int(a["after"])
		var said := spoken.slice(from, maxi(mini(end, spoken.size()), from))
		for p in places:
			var at := TabletScript.find_run(said, (p as Dictionary)["words"])
			if at >= 0 and _word_t0(from + at) < INF:
				marks.append([_word_t0(from + at), _said_place(pg, int(p["before"]), view, most)])
		marks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var out := {"marks": marks, "lit": lit}
	if complete:
		_follow[i] = out
	return out


## The pairs of [param run] (`[page word, spoken word]`, read on in a row) that read whole sentences off the page: each from
## where one begins there (a paragraph, heading, item or cell opening, or a sentence ended before it) to where one ends. A
## few words the room says in a sentence of its own that happen to stand on the page in a longer one are read off nothing.
func _read_whole(run: Array) -> Array:
	var out: Array = []
	var open := -1
	for k in run.size():
		var wi := int((run[k] as Array)[0])
		if _opens_sentence(wi):
			open = k
		if open >= 0 and _closes_sentence(wi):
			out.append_array(run.slice(open, k + 1))
			open = -1
	return out


## Whether page word [param wi] (of the whole tablet's words) begins a sentence as written: the first of its paragraph,
## heading, item or cell, after a line break, or after a sentence's end (a mark with no letters before it read past).
func _opens_sentence(wi: int) -> bool:
	var all: Array = _doc["words"]
	var w: Dictionary = all[wi]
	if bool(w.get("lead", false)) or bool(w.get("brk", false)):
		return true
	for k in range(wi - 1, -1, -1):
		var p: Dictionary = all[k]
		if int(p["page"]) != int(w["page"]) or _ends_sentence_text(String(p["text"])):
			return true
		if not String(p["norm"]).is_empty():
			return false
		if bool(p.get("lead", false)) or bool(p.get("brk", false)):
			return true
	return true


## Whether page word [param wi] ends a sentence as written: its own stop, or the last of its paragraph, heading, item or
## cell (a mark with no letters after it read past).
func _closes_sentence(wi: int) -> bool:
	var all: Array = _doc["words"]
	var w: Dictionary = all[wi]
	if _ends_sentence_text(String(w["text"])):
		return true
	for k in range(wi + 1, all.size()):
		var n: Dictionary = all[k]
		if int(n["page"]) != int(w["page"]) or bool(n.get("lead", false)) or bool(n.get("brk", false)):
			return true
		if not String(n["norm"]).is_empty():
			return false
		if _ends_sentence_text(String(n["text"])):
			return true
	return true


## Whether page word [param w] (`[norm, y, word]`, [method _tablet_page]) ends a sentence as written.
func _ends_sentence(w: Array) -> bool:
	return _ends_sentence_text(String((_doc["words"][int(w[2])] as Dictionary)["text"]))


## Whether [param text], a word as written, ends a sentence: a stop, then any closing quote, bracket or emphasis.
func _ends_sentence_text(text: String) -> bool:
	return TabletScript._rx("[.!?][\"')\\]”’*_]*$").search(text) != null


## Where the page [param pg] ([method _tablet_page]) is brought to for a `said` mark with [param before] of its words
## written above it: what stands under the mark kept [constant PAGE_KEEP] down the view, as a word followed is.
func _said_place(pg: Dictionary, before: int, view: float, most: float) -> float:
	var tp: TabletPage = pg["page"]
	var own: PackedInt32Array = pg["own"]
	var top := 0.0
	for k in range(mini(before, own.size()) - 1, -1, -1):
		if tp.word_rect.has(own[k]):
			top = (tp.word_rect[own[k]] as Rect2).end.y
			break
	return clampf(top - view * PAGE_KEEP, 0.0, most)


## The words of page action [param i] read off it by [param t], lit as the tablet format lights what its voice reads
## ([method TabletPage.draw]): `{times: {page word: Vector2(said from, to)}, cur, frac, now, char0, hue0}`.
func _page_lit(i: int, t: float) -> Dictionary:
	_p()
	var view := float(SIZE.y) - TabletChrome.TOP
	var times := {}
	var cur := -1
	var frac := 0.0
	for pair in page_follow(i, view, 1.0e9)["lit"]:
		var wi := int((pair as Array)[0])
		var si := int((pair as Array)[1])
		var t0 := _word_t0(si)
		var t1 := _word_t1(si)
		if t0 == INF or t0 > t or t - t1 > BookFormat.TRAIL_TAU * 4.0:
			continue
		times[wi] = Vector2(t0, t1)
		if t < t1:
			cur = wi
			frac = clampf((t - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
	if times.is_empty():
		return {}
	return {"times": times, "cur": cur, "frac": frac, "now": t, "char0": _char0, "hue0": _hue0}


## What a tab says of the page in it: the page's title; a blank tab's.
func _tab_title(p: int) -> String:
	var pg := _tablet_page(p)
	return (pg["page"] as TabletPage).title if not pg.is_empty() else "New Tab"


## What the address bar says of page [param p]: its host - or, a search's results, what was searched for, as a browser's
## bar does ("" for a blank tab).
func _bar_text(p: int) -> String:
	var pages: Array = _doc.get("pages", [])
	if p < 0 or p >= pages.size():
		return ""
	var pg: Dictionary = pages[p]
	if bool(pg.get("results", false)) and not String(pg.get("query", "")).is_empty():
		return String(pg["query"])
	return TabletScript.host_of(String(pg["url"]))


## The browser as page action [param i] leaves it, into [param face]: its page (none in a blank tab), what the bar says,
## its tabs by their titles, and whether a page is behind this one.
func _browser_after(face: Dictionary, i: int) -> void:
	var a: Dictionary = _acts[i]
	var titles: Array = []
	for p in a.get("tabs", [int(a["page"])]):
		titles.append(_tab_title(int(p)))
	face["tabs"] = titles
	face["tab"] = clampi(int(a.get("tab", 0)), 0, titles.size() - 1)
	face["can_back"] = int(a.get("behind", 0)) > 0
	face["page"] = _tablet_page(int(a["page"])).get("page")
	face["url"] = _bar_text(int(a["page"]))


## A finger's tap on the tablet at [param at], come down at [param when], into [param face].
static func _tap(face: Dictionary, at: Vector2, when: float, t: float) -> void:
	if when == INF or at == Vector2.ZERO:
		return
	face["tap"] = at
	face["tap_u"] = snappedf((t - when) / 0.5, 0.02) if t >= when else -1.0


## The tablet at [param t]: `{lift (0 on the desk, 1 held up), face}` - the face as the format's screens draw it: dark until it is
## woken, and laid down, lit as it was left until it locks itself ([method _locking]; picked up again before that, it is still
## lit); on the blank tab it wakes to; the page up, or the one before it while the hand reaches the next - a link or a search box
## brought into view and tapped, an address typed into the bar, a search into the page's own box, the back arrow or the new tab's
## plus tapped; the page loading; scrolled; the keyboard up while anything is typed; a reply typed into the page's message box as
## it is said, and sent.
func tablet_at(t: float) -> Dictionary:
	_p()
	var lift := 0.0
	var power := 0.0
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "tablet" or _t0[i] > t or _t0[i] == INF:
			continue
		var r := (t - _t0[i]) * _sp[i]
		var way := clampf((t - _t0[i]) / time_of(i), 0.0, 1.0)
		if bool(a["up"]):
			lift = way
			power = maxf(power, clampf((r - 0.5) / 0.4, 0.0, 1.0))
		else:
			lift = 1.0 - way
			power = _locking(t - _laid_at(i))
	if power <= 0.0:
		return {"lift": lift, "face": {"power": 0.0}}
	var face := {"power": snappedf(power, 0.02), "textures": page_texture, "url": "", "tabs": [_tab_title(-1)], "tab": 0,
		"seed": _seed,
		"minutes": int(format.asked("minutes_at", [t], 22 * 60)), "battery": 64.0 - t / 600.0, "now": snappedf(t, 0.05)}
	var cur := -1
	for i in _acts.size():
		if String((_acts[i] as Dictionary)["kind"]) == "page" and _t0[i] <= t and _t0[i] < INF:
			cur = i
	if cur < 0:
		return {"lift": lift, "face": face}
	var before := _page_before(cur)
	var a: Dictionary = _acts[cur]
	var pt := page_times(cur)
	var how := String(a["how"])
	var sp := _sp[cur]
	var load := float(pt["load"])
	if t >= float(pt["shown"]):
		_browser_after(face, cur)
		face["scroll"] = snappedf(_page_scroll(cur, t), 0.5)
		face["lit"] = _page_lit(cur, t)
		if how == "tab":
			# a blank tab takes an address: its bar ready, the keyboard up
			face["typing"] = true
			face["typed"] = ""
			face["kb"] = snappedf(smoothstep(0.0, 1.0, (t - float(pt["shown"])) * sp / KEYBOARD), 0.02)
		elif float(pt["edit"]) < INF:
			face["kb"] = snappedf(1.0 - smoothstep(0.0, 1.0, (t - load) * sp / KEYBOARD), 0.02)
		_post_at(face, cur, t)
		_sound_at(face, cur, t)
		_clear_keyboard(face)
		return {"lift": lift, "face": face}
	# what was up before it, while the hand reaches this one
	var blank := before >= 0 and String((_acts[before] as Dictionary)["how"]) == "tab"
	if before >= 0:
		_browser_after(face, before)
		face["scroll"] = snappedf(_page_scroll(before, _t0[cur]), 0.5)
	match how:
		"tap", "search":
			var want := _reach_scroll(before, cur)
			if want >= 0.0:
				var u := smoothstep(0.0, 1.0, (t - _t0[cur]) / maxf(float(pt["tap"]) - _t0[cur] - 0.2, 0.1))
				face["scroll"] = snappedf(lerpf(float(face["scroll"]), want, u), 0.5)
				_tap(face, _reach_rect(before, cur).get_center() + Vector2(0.0, TabletChrome.TOP - float(face["scroll"])),
					float(pt["tap"]), t)
		"back":
			_tap(face, TabletChrome.back_at(), float(pt["tap"]), t)
		"tab":
			_tap(face, TabletChrome.plus_rect(Vector2(SIZE)).get_center(), float(pt["tap"]), t)
	if blank:
		# a blank tab's bar is ready, its keyboard up
		face["typing"] = true
		face["typed"] = ""
		face["kb"] = 1.0
	var keys: PackedFloat32Array = pt["keys"]
	var edit := float(pt["edit"])
	if edit < INF and t >= edit:
		var typed := String(a["text"])
		var n := 0
		while n < keys.size() and keys[n] <= t:
			n += 1
		var in_box := not bool(a["bar"])
		if t < load:
			if in_box:
				face["box"] = typed.substr(0, n)
			else:
				face["typing"] = true
				face["typed"] = typed.substr(0, n)
			if not blank:
				face["kb"] = snappedf(smoothstep(0.0, 1.0, (t - edit) * sp / KEYBOARD), 0.02)
			if n > 0 and (t - keys[n - 1]) * sp < KEY_SHOWN:
				face["key"] = typed[n - 1]
				face["key_k"] = snappedf(1.0 - (t - keys[n - 1]) * sp / KEY_SHOWN, 0.05)
			elif (load - t) * sp < 0.25:
				face["key"] = "\n"
				face["key_k"] = 1.0
		else:
			if in_box:
				face["box"] = typed
			face["typing"] = false
			face["kb"] = snappedf(1.0 - smoothstep(0.0, 1.0, (t - load) * sp / KEYBOARD), 0.02)
	if t >= load and not how in ["back", "tab"]:
		face["url"] = _bar_text(int(a["page"]))
		face["load"] = snappedf(clampf((t - load) / maxf(float(pt["go"]), 0.01), 0.0, 1.0), 0.02)
	return {"lift": lift, "face": face}


## When the tablet put down by action [param i] lies on the desk again - where that falls on the reading, for one put down
## before a mid-way start (the format's `on_reading`).
func _laid_at(i: int) -> float:
	return _on_reading(i, _t0[i] + time_of(i))


## How long tablet action [param i] takes to pick the tablet up or lay it down (s): as the script times it, or the slide and the
## least the carry takes on this desk where that is longer (its generator's `tablet_secs`).
func time_of(i: int) -> float:
	_p()
	var base := TabletPart.UP if bool((_acts[i] as Dictionary)["up"]) else TabletPart.DOWN
	return maxf(base / _sp[i], _secs.x + _secs.y)


## How far the tablet is on its way at [param t]: `(lift, slide)` - 0 lying in its place to 1 in the hand, and the share of the
## way under way it spends slid out along the desk ([method work_acts]).
func lift(t: float) -> Vector2:
	_p()
	var out := Vector2.ZERO
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "tablet" or _t0[i] > t or _t0[i] == INF:
			continue
		var secs := time_of(i)
		var way := clampf((t - _t0[i]) / secs, 0.0, 1.0)
		out = Vector2(way if bool(a["up"]) else 1.0 - way, _secs.x / secs)
	return out


## How lit the tablet's screen is [param lain] seconds after it is laid down (0-1): left on for [constant LOCK], dimmed
## to [constant DIMMED] for the last [constant DIM] of them, then dark over [constant OFF].
static func _locking(lain: float) -> float:
	if lain >= LOCK:
		return DIMMED * (1.0 - clampf((lain - LOCK) / OFF, 0.0, 1.0))
	return lerpf(1.0, DIMMED, smoothstep(0.0, 1.0, (lain - (LOCK - DIM)) / 0.6))


## A reply typed into the message box of the page of page action [param i], at [param t], into [param face]: the box
## tapped, the keyboard up, its words so far (`post`), and its Send pressed - then the box empty again, and what was sent
## (`sent`: `{text, at}`) for a live page to show with its paid messages ([TabletPage]).
func _post_at(face: Dictionary, i: int, t: float) -> void:
	var page: TabletPage = face.get("page")
	if page == null or page.reply_rect.size == Vector2.ZERO:
		return
	for k in range(i + 1, _acts.size()):
		var b: Dictionary = _acts[k]
		if String(b["kind"]) == "page" or (String(b["kind"]) == "tablet" and not bool(b["up"])):
			return
		if String(b["kind"]) != "post" or _t0[k] == INF or _t0[k] > t:
			continue
		var sp := _sp[k]
		var tapped := _t0[k] + (TabletPart.POST - 0.6) / sp
		var sent := _sent_at(k)
		var down := Vector2(0.0, TabletChrome.TOP - float(face.get("scroll", 0.0)))
		if t >= tapped:
			face["posting"] = true
		if t >= sent:
			# sent: the box empty again, the keyboard going down; on a live page it stands with the paid messages
			face["kb"] = snappedf(1.0 - smoothstep(0.0, 1.0, (t - sent) * sp / KEYBOARD), 0.02)
			var was: Array = face.get("sent", [])
			face["sent"] = was + [{"text": String(b["text"]), "at": sent}]
			_tap(face, page.send_rect().get_center() + down, sent - 0.15, t)
			continue
		_tap(face, page.reply_rect.get_center() + down, tapped, t)
		if sent < INF and t >= sent - 0.15:
			_tap(face, page.send_rect().get_center() + down, sent - 0.15, t)
		if t < tapped:
			continue
		face["kb"] = snappedf(smoothstep(0.0, 1.0, (t - tapped) * sp / KEYBOARD), 0.02)
		var times: PackedFloat32Array = _chars.get(k, PackedFloat32Array())
		var n := 0
		while n < times.size() and times[n] <= t:
			n += 1
		var text := String(b["text"])
		face["post"] = text.substr(0, n)
		if n > 0 and (t - times[n - 1]) * sp < KEY_SHOWN:
			face["key"] = text[n - 1]
			face["key_k"] = snappedf(1.0 - (t - times[n - 1]) * sp / KEY_SHOWN, 0.05)


## A live page's sound button at [param t], into [param face] (page action [param i]'s page): muted, and tapped on
## [constant SOUND_LEAD] before each run of words heard through the tablet while the page is up, and off again
## [constant SOUND_TAIL] after it (`sound`, and the finger's `tap`).
func _sound_at(face: Dictionary, i: int, t: float) -> void:
	var page: TabletPage = face.get("page")
	if page == null or page.sound_rect.size == Vector2.ZERO:
		return
	var from := _t0[i]
	var to := _page_end(i)
	var at := page.sound_rect.get_center() + Vector2(0.0, TabletChrome.TOP - float(face.get("scroll", 0.0)))
	for run in (_heard as Array):
		var r: Dictionary = run
		if String(r["band"]) != "tablet":
			continue
		var on := _word_t0(int(r["from"])) - SOUND_LEAD
		var off := _word_t1(int(r["to"]) - 1) + SOUND_TAIL
		if on == INF or on < from or on >= to:
			continue
		if t >= on and t < off:
			face["sound"] = true
		if t >= on and t < on + 0.5:
			_tap(face, at, on, t)
		elif off < INF and t >= off and t < off + 0.5:
			_tap(face, at, off, t)


## A live page ([TabletPage], built to the screen) with a reply being typed into it pushed up by as much as the keyboard
## covers of its message box, and down again as the keyboard goes: the words typed stay in sight. The finger's tap goes with it.
func _clear_keyboard(face: Dictionary) -> void:
	var page: TabletPage = face.get("page")
	if page == null or not page.live or not bool(face.get("posting", false)):
		return
	var size := Vector2(SIZE)
	var keys_top := size.y - size.y * TabletChrome.KEYBOARD * float(face.get("kb", 0.0))
	var scroll := float(face.get("scroll", 0.0))
	var push := maxf(page.reply_rect.end.y + TabletChrome.TOP - scroll + KEYBOARD_CLEAR - keys_top, 0.0)
	if push <= 0.0:
		return
	face["scroll"] = snappedf(scroll + push, 0.5)
	if face.has("tap"):
		face["tap"] = (face["tap"] as Vector2) - Vector2(0.0, push)


## Is the desk playing live into the tablet's player at [param t]: a `live: tablet` begun, and the tablet's screen not gone dark
## since (laid down, it plays on until it locks, [method _locking]; picked up again before that, it never stopped)?
func live_at(t: float) -> bool:
	_p()
	var live := false
	var locks := INF                      # when the screen of the tablet laid down goes dark, unless it is picked up first
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if _t0[i] > t or _t0[i] == INF:
			continue
		if String(a["kind"]) == "live" and String(a["screen"]) == "tablet":
			live = true
		elif String(a["kind"]) == "tablet":
			if bool(a["up"]):
				if locks <= _on_reading(i, _t0[i]):
					live = false
				locks = INF
			else:
				locks = _laid_at(i) + LOCK + OFF
	return live and t < locks


## How long [param typed] takes to type into a page's own box: the hand over the keys, then each letter as the tablet
## format types it ([method TabletScript.char_times]).
static func box_typing(typed: String) -> float:
	return HAND + float(TabletScript.char_times(typed)[typed.length()])


## What the tablet is heard doing, as sounds of the format's plan: lifted as the hand takes it and heard on the desk as it is laid
## there (where its thing lies); a page's keys and taps, a reply's tap, keys and sending, in the hand (`held`).
func sounds() -> Array:
	_p()
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var near := format.before_eye(vec3("held")) if format != null else Vector3.ZERO
	var out: Array = []
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		var t := _t0[i]
		if t == INF:
			continue
		match String(a["kind"]):
			"tablet":
				out.append({"t": t + (0.15 if bool(a["up"]) else (DOWN - 0.1) / _sp[i]), "what": "lift" if bool(a["up"])
					else "thud",
					"at": at})
			"page":
				var st := page_times(i)
				for k in st["keys"]:
					out.append({"t": float(k), "what": "pad", "at": near})
				if float(st["tap"]) < INF:
					out.append({"t": float(st["tap"]), "what": "pad", "at": near})
			"post":
				var times: PackedFloat32Array = _chars.get(i, PackedFloat32Array())
				var text := String(a["text"])
				out.append({"t": t + (POST - 0.6) / _sp[i], "what": "pad", "at": near})
				for c in times.size():
					if times[c] == INF:
						break
					if text[c] != " ":
						out.append({"t": times[c], "what": "pad", "at": near})
				var sent := _sent_at(i)
				if sent < INF:
					out.append({"t": sent - 0.15, "what": "sent", "at": near})
	return out


## When the eye turns to the tablet for act [param i] ([method Format.part_looks]): picked up, it is read until it is being laid
## down (`leave` into that), nothing lingering after.
func looks_for(i: int, spot: Callable) -> Array:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	if i >= acts.size() or t0s[i] == INF:
		return []
	var a: Dictionary = acts[i]
	var t := t0s[i]
	var e := t + float(a["len"]) / sps[i]
	if String(a["kind"]) != "tablet" or not bool(a["up"]):
		return []
	var at: Dictionary = spot.call(String(setting("role")), -1.0)
	if at.is_empty():
		return []
	var down := INF
	for k in range(i + 1, acts.size()):
		var b: Dictionary = acts[k]
		if String(b["kind"]) == "tablet" and not bool(b["up"]):
			down = t0s[k] + float(setting("leave")) / sps[k] if t0s[k] < INF else INF
			break
	return [{"t0": t, "t1": down, "spot": at, "kind": "tablet", "linger": 0.0, "leaves": true}]


## Each reply typed into a page's message box, each key's moment: each word as it is said, a word's keys struck unevenly as a hand
## does ([method TerminalProgram.hand_times]), never before a beat into the act. INF for a word not heard yet.
func keys(_was: Dictionary) -> Dictionary:
	_p()
	var out := {}
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "post":
			continue
		var text := String(a["text"])
		var times := PackedFloat32Array()
		times.resize(text.length())
		times.fill(INF)
		out[i] = times
		if _t0[i] == INF:
			continue
		var spans: Array = a["spans"]
		var from := int(a["from"])
		var last := _t0[i] + TerminalProgram.TYPE_LEAD * 0.6
		for k in spans.size():
			var span: Dictionary = spans[k]
			var c0 := int(span["c0"])
			var c1 := int(span["c1"])
			var w0 := _word_t0(from + k)
			var w1 := _word_t1(from + k)
			if w0 == INF or w1 == INF:
				break
			var st := maxf(w0, last)
			var e := maxf(w1, st + 0.04 * float(c1 - c0))
			var hand := TerminalProgram.hand_times(text, c0, c1)
			for c in range(c0, c1):
				times[c] = st + hand[c - c0] * (e - st)
			last = e
	return out


func mount(_st: SubViewport) -> void:
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_face = _Screen.new(self)
	_vp.add_child(_face)


## Its screen (null before it is mounted).
func texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## The set stood: its screen bound to its thing's face, through the tablet format's own glass - its rounded corners, its glow, its
## size and corners the make's face's.
func stood(on: Dictionary) -> void:
	_glass = null
	var made: Dictionary = on.get("generated", {})
	_home = made.get("tablet_home", Transform3D())
	_drawn = made.get("tablet_drawn", _home)
	_route = made.get("tablet_route", Vector3.ZERO)
	_secs = made.get("tablet_secs", _secs)
	_desk_root = made.get("desk_root")
	_held_at = made.get("tablet_held", Callable())
	var rig: Variant = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	_stood = rig is Object
	var node: MeshInstance3D = (rig as Object).call("face", String(setting("face"))) if rig is Object else null
	if node == null:
		return
	var part: Dictionary = (rig as Object).call("face_part", String(setting("face")))
	_glass = ShaderMaterial.new()
	_glass.shader = _glass_shader()
	_glass.set_shader_parameter("screen_tex", texture())
	_glass.set_shader_parameter("size", (part.get("size", Vector2(15.0, 20.0)) as Vector2) * 0.01)
	_glass.set_shader_parameter("radius", float(part.get("round", 0.6)) * 0.01 if String(part.get("outline", "")) == "rounded"
		else 0.0)
	_glass.set_shader_parameter("glow", 0.0)
	node.material_override = _glass


## The tablet format's screen shader ([constant TabletFormat.SCREEN_SHADER]), made once.
static var _shader: Shader = null

static func _glass_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = TabletFormat.SCREEN_SHADER
	return _shader


## Its screen drawn as [param face] ([method tablet_at]'s) has it, only when that changed, its glass glowing as lit as it is.
func show(face: Dictionary) -> void:
	if _glass != null:
		_glass.set_shader_parameter("glow", float(setting("glow")) * float(face.get("power", 0.0)))
	if _face == null or face == _face.state:
		return
	_face.state = face
	_face.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The tablet ([TabletChrome]): dark when off; awake, the page set by the tablet format ([TabletPage]), scrolled, the
## words read off it lit as the tablet format lights them - a blank tab's page where there is none - under the browser: its
## tabs, back, the address bar (typed into while an address is typed, a line loading under it); a search typed into the
## page's own box, a reply into its message box; the status bar with the desk's time; the keyboard while anything is
## typed; a finger's tap a ring.
func _draw(c: CanvasItem, st: Dictionary) -> void:
	var size := Vector2(SIZE)
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0))
	var power := float(st.get("power", 0.0))
	if power <= 0.0:
		return
	c.draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var page: TabletPage = st.get("page", null)
	var top := TabletChrome.TOP
	var down := Vector2(0.0, top - float(st.get("scroll", 0.0)))
	if page != null:
		page.draw(c, top, float(st.get("scroll", 0.0)), top, size.y, st.get("lit", {}), float(st.get("now", 0.0)),
			st.get("textures", func(_k: String) -> Texture2D: return null),
			{"sent": st.get("sent", []), "sound": st.get("sound", false)})
		if st.has("box"):
			TabletChrome.draw_typed(c, Rect2(page.search_rect.position + down, page.search_rect.size), String(st["box"]))
		if st.has("post"):
			TabletChrome.draw_typed(c, Rect2(page.reply_rect.position + down, page.reply_rect.size - Vector2(160.0, 0.0)),
				String(st["post"]), 28.0)
	else:
		TabletChrome.draw_start(c, size, int(st.get("seed", 0)))
	var typing := bool(st.get("typing", false))
	TabletChrome.draw_browser(c, size,
		{"tabs": st.get("tabs", [""]), "tab": int(st.get("tab", 0)), "can_back": bool(st.get("can_back", false)),
		"url": String(st.get("url", "")), "editing": typing, "typed": String(st.get("typed", "")),
			"load": float(st.get("load", -1.0)),
		"now": float(st.get("now", 0.0))})
	TabletChrome.draw_status(c, size, true, int(st.get("minutes", 0)), float(st.get("battery", 70.0)))
	TabletChrome.draw_keyboard(c, size, float(st.get("kb", 0.0)), String(st.get("key", "")), float(st.get("key_k", 0.0)))
	var tap_u := float(st.get("tap_u", -1.0))
	if tap_u >= 0.0 and tap_u < 1.0:
		var at: Vector2 = st.get("tap", size * 0.5)
		c.draw_circle(at, lerpf(26.0, 56.0, tap_u), Color(0.16, 0.42, 1.0, 0.35 * (1.0 - tap_u)))
	if power < 1.0:
		c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 1.0 - power))


## Its screen, drawn by the tablet.
class _Screen extends Node2D:
	var tablet: TabletPart
	var state := {}

	func _init(t: TabletPart) -> void:
		tablet = t

	func _draw() -> void:
		tablet._draw(self, state)


## The spoken words read off a page as they are said, `{spoken word: true}` ([method SpinePart.captioned]): never captioned.
func shown_words() -> Dictionary:
	_p()
	var out := {}
	var view := float(SIZE.y) - TabletChrome.TOP
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "page" or int(a["page"]) < 0:
			continue
		for pair in page_follow(i, view, 1.0e9)["lit"]:
			out[int((pair as Array)[1])] = true
	return out


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The blocks of a script this part answers ([ScriptWalk]).
const BLOCKS := {"page": "on_page"}
## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"tablet": "mark_tablet", "/tablet": "mark_end_tablet", "back": "mark_back", "new tab": "mark_back",
	"replay": "mark_replay"}
## What a `replay:` can play the room's earlier words through: each a band of [constant VoiceFX.HEARD] of the same name.
const REPLAY_THROUGH := ["tablet", "tv"]
## `reply:`'s word for the tablet's page, and what the walk keeps for it (no phone's label: those are in capitals).
const TABLET_REPLY := "tablet"
const TABLET_SENT := 0.7 + 0.6
## The tablet: a new tab's plus tapped and the blank tab looked at; a reply's Send pressed and the box seen empty (the rest of its
## timings are its own, [TabletPart]).
const TABLET_TAB := 1.2
## A page fence's words: `{url, search, nav, text}` - its first line `url: address` (or `search: words`, the results page at
## a search engine's address), then any `nav: Forums | Members | Rules` (the site's menu, [TabletScript]'s `nav`), the rest
## the page in the tablet format's markdown.
static func page_of(text: String) -> Dictionary:
	var lines := text.strip_edges().split("\n")
	var head := String(lines[0]).strip_edges() if not lines.is_empty() else ""
	var from := 1
	var nav := ""
	while from < lines.size() and String(lines[from]).strip_edges().to_lower().begins_with("nav:"):
		nav = String(lines[from]).strip_edges().substr(4).strip_edges()
		from += 1
	var body := "\n".join(lines.slice(from)).strip_edges()
	var out := {"url": "", "search": "", "nav": nav, "text": body}
	if head.to_lower().begins_with("url:"):
		out["url"] = head.substr(4).strip_edges()
	elif head.to_lower().begins_with("search:"):
		out["search"] = head.substr(7).strip_edges()
		out["url"] = "search?q=" + String(out["search"]).uri_encode()
	return out
## How long the voice waits for a page reached [param how] (`type`, `tap`, `search`, `again`), [param typed] what is typed
## to reach it - into the address bar ([param bar]) a key each [constant TabletPart.KEY], into a page's own box at the tablet
## format's pace ([method box_typing]).
static func page_rest(how: String, typed: String, bar: bool) -> float:
	match how:
		"again":
			return TabletPart.AGAIN
		"tap":
			return TabletPart.TAP + TabletPart.GO + TabletPart.LOOK
	if bar:
		return TabletPart.GO + TabletPart.LOOK + TabletPart.KEY * float(typed.length())
	return TabletPart.BOX + TabletPart.box_typing(typed) + TabletPart.ENTER + TabletPart.GO + TabletPart.LOOK


## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var tablet_up: bool = false  # the tablet held up
	var pages: Array = []  # the tablet's pages, in order: {url, search, text}
	var on_page: int = -1  # the page up on the tablet (-1 a blank tab)
	var tabs: Array = [-1]  # the page up in each of the tablet's tabs
	var shown_by: Dictionary = {}  # a page -> the action that last had it up
	var posted: Dictionary = {}  # the addresses whose page takes a reply
	var tablet := {}  # the tablet's pages as the tablet format reads them, each block given its step
	var posting := false  # the paragraph said now is posted to the page up


static func walk_state(_c: ScriptWalk) -> Marks:
	return Marks.new()


## The room's words posted to the page up, after a `reply: tablet` ([method ScriptWalk.on_para]): typed as said.
static func before_said(c: ScriptWalk, who: String, _heard_as: String, text: String) -> void:
	var m := c.of("tablet") as Marks
	m.posting = c.reply_to == TABLET_REPLY and who == c.room
	if m.posting and m.on_page < 0:
		c.warnings.append("reply: tablet with no page up on it")
		m.posting = false
		c.reply_to = ""
	if m.posting:
		var shown := " ".join(text.split("\n", false))
		var wn := ScriptWalk.words_of(text).size()
		c.act(c.spoken.size(), {"kind": "post", "page": m.on_page, "text": shown, "from": c.spoken.size(),
			"to": c.spoken.size() + wn, "spans": ScriptWalk.typed_spans(shown)}, POST, POST)
		m.posted[TabletScript.url_key(String((m.pages[m.on_page] as Dictionary)["url"]))] = true
		c.reply_to = ""


## Said and typed, a post is sent: the voice waits for that before anything else happens on the page.
static func after_said(c: ScriptWalk, _who: String, _heard_as: String, _text: String) -> void:
	var m := c.of("tablet") as Marks
	if m.posting:
		c.act(c.spoken.size(), {"kind": "sent"}, TABLET_SENT, TABLET_SENT)
		m.posting = false


## The `page` block ([ScriptWalk]).
static func on_page(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var m := c.of("tablet") as Marks
	var pg := page_of(String(blk["text"]))
	if String(pg["url"]).is_empty():
		c.warnings.append("page: its first line is url: or search: (%s)" % String(blk["text"]).get_slice("\n", 0))
		return
	if not m.tablet_up:
		c.warnings.append("page: %s with the tablet down (<!-- tablet --> picks it up)" % String(pg["url"]))
	var step: Dictionary = blk.get("step", {})
	var p := int(step.get("page", m.pages.size()))
	pg["url"] = String(((m.tablet["pages"] as Array)[p] as Dictionary)["url"]) if p \
		< (m.tablet["pages"] as Array).size() else String(pg["url"])
	var how := "type"
	var entered := String(pg["url"])
	match String(step.get("kind", "")):
		"link":
			how = "tap"
		"search":
			how = "search"
			entered = String(pg["search"])
	if bool(step.get("again", false)):
		how = "again"
	var bar := how == "type" or (how == "search" and bool(step.get("bar", true)))
	var rest := page_rest(how, entered, bar)
	var tab := int(step.get("tab", m.tabs.size() - 1))
	while m.tabs.size() <= tab:
		m.tabs.append(-1)
	m.tabs[tab] = p
	m.shown_by[p] = c.act(c.spoken.size(),
		{"kind": "page", "page": p, "url": String(pg["url"]), "how": how,
		"text": entered, "bar": bar, "tab": tab, "tabs": m.tabs.duplicate(), "behind": int(step.get("behind", 0)),
		"said": blk.get("said", [])}, rest, rest)
	m.on_page = p
	m.pages.append(pg)

## The `tablet` mark ([ScriptWalk]).
static func mark_tablet(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var m := c.of("tablet") as Marks
	if m.tablet_up:
		c.warnings.append("tablet: it is already up")
		return
	m.tablet_up = true
	c.act(at, {"kind": "tablet", "up": true}, TabletPart.UP, TabletPart.UP)

## The `/tablet` mark ([ScriptWalk]).
static func mark_end_tablet(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var m := c.of("tablet") as Marks
	if not m.tablet_up:
		c.warnings.append("/tablet: it is not up")
		return
	m.tablet_up = false
	c.act(at, {"kind": "tablet", "up": false}, TabletPart.DOWN, TabletPart.DOWN)

## The `back` mark ([ScriptWalk]).
static func mark_back(c: ScriptWalk, blk: Dictionary, verb: String, _arg: String, at: int) -> void:
	var m := c.of("tablet") as Marks
	var said := "back" if verb == "back" else "new tab"
	if not m.tablet_up:
		c.warnings.append("%s: the tablet is down (<!-- tablet --> picks it up)" % said)
		return
	var step: Dictionary = blk.get("step", {})
	if step.is_empty():
		# a new tab on a tablet with nothing open yet is the blank tab it wakes on
		if verb == "back":
			c.warnings.append("back: nothing behind the page up in this tab")
		return
	var tab := int(step.get("tab", m.tabs.size() - 1))
	while m.tabs.size() <= tab:
		m.tabs.append(-1)
	if verb == "back":
		var p := int(step["page"])
		m.tabs[tab] = p
		var resume := int(m.shown_by.get(p, -1))
		m.shown_by[p] = c.act(at,
			{"kind": "page", "page": p, "url": String((m.pages[p] as Dictionary)["url"]),
			"how": "back", "text": "", "bar": false, "tab": tab, "tabs": m.tabs.duplicate(),
				"behind": int(step.get("behind", 0)),
			"resume": resume}, TabletPart.AGAIN, TabletPart.AGAIN)
		m.on_page = p
	else:
		m.tabs[tab] = -1
		c.act(at,
			{"kind": "page", "page": -1, "url": "", "how": "tab", "text": "", "bar": true,
			"tab": tab, "tabs": m.tabs.duplicate(), "behind": 0}, TABLET_TAB, TABLET_TAB)
		m.on_page = -1

## The `replay` mark ([ScriptWalk]).
static func mark_replay(c: ScriptWalk, _blk: Dictionary, _verb: String, arg: String, at: int) -> void:
	var where := arg.get_slice("|", 0).strip_edges().to_lower()
	var said := arg.get_slice("|", 1).strip_edges() if arg.contains("|") else ""
	var words := ScriptWalk.words_of(said)
	if not where in REPLAY_THROUGH or words.is_empty():
		c.warnings.append("replay: %s - what plays them (%s) and the words: replay: tablet | words"
			% [arg, ", ".join(PackedStringArray(REPLAY_THROUGH))])
		return
	if TabletScript.find_run(c.spoken, words) < 0:
		c.warnings.append("replay: \"%s\" was not said before it" % said)
	var who := c.room if not c.room.is_empty() else c.speaker
	c.act(at,
		{"kind": "replay", "from": c.spoken.size(), "to": c.spoken.size() + words.size()}, 0.0, 0.0)
	c.hold()
	c.flush(who, where)
	c.said_as = who
	c.heard_as = where
	c.speak.append(said)
	c.spoken.append_array(words)
	c.said_any = true
	c.gap = []


var _held := false                    # whether a hand holds it, as last posed
var _stood := false                   # whether the set has it


## The tablet at [param t]: its screen drawn, the world asked for its live view while a page shows it (its `live_view`).
func pose(t: float) -> void:
	if not _stood:
		return
	var st := tablet_at(t)
	_held = lift(t).x > 0.0
	var face: Dictionary = st["face"]
	show(face)
	if float(face.get("power", 0.0)) > 0.0 and live_at(t):
		format.asked("live_view", [], null)


## Whether a hand holds the thing keyed [param key] as last posed (the show audit's, [method SetPart.audit_things]).
func holds(key: String) -> bool:
	return key == String(setting("role")) and _held


## The script read ([method Format.part_took]): its pages, the words and what is heard through it.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	begin(parsed.get("tablet", {}), parsed.get("spoken", PackedStringArray()), parsed.get("heard", []), seed)


var _home := Transform3D()            # where it lies on the desk, where it is slid out to first, and the bend of its carry
var _drawn := Transform3D()
var _route := Vector3.ZERO
var _desk_root: Node3D = null         # the desk its ways are in


## Its acts as a hand carries it ([method Format.part_work]): slid out from under what it lies tucked under and carried to the
## hand, and back - each act as long as [method time_of]; the thing [param thing_of] names by its role.
func work_acts(thing_of: Callable) -> Array:
	var tab := int(thing_of.call(String(setting("role"))))
	if tab < 0:
		return []
	_p()
	var inv := _desk_root.global_transform.affine_inverse() if _desk_root != null and _desk_root.is_inside_tree() \
		else Transform3D.IDENTITY
	var slid := not _drawn.origin.is_equal_approx(_home.origin)
	var by := ((inv * _drawn).origin - (inv * _home).origin) * 100.0
	var lift_by := maxf(_route.y - _drawn.origin.y, 0.0) * 100.0
	var out: Array = []
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "tablet" or _t0[i] == INF:
			continue
		var secs := time_of(i)
		var sf := clampf(_secs.x / secs, 0.0, 0.9) if slid else 0.0
		var ch := "t%d:pose" % tab
		var tracks: Array = []
		if bool(a["up"]):
			if slid:
				tracks.append({"_ch": ch, "_ti": tab, "law": "path", "keys": [{"at": 0.0}, {"at": sf, "by": by}]})
			tracks.append({"_ch": ch, "_ti": tab, "law": "carry", "between": Vector2(sf, 1.0), "by": Vector3.ZERO,
				"lift": lift_by,
				"place": "tablet"})
		elif slid:
			tracks.append({"_ch": ch, "_ti": tab, "law": "carry", "between": Vector2(0.0, 1.0 - sf), "by": Vector3.ZERO,
				"lift": lift_by, "place": "tablet drawn", "rests": true})
			tracks.append({"_ch": ch, "_ti": tab, "law": "path", "keys": [{"at": 1.0 - sf}, {"at": 1.0, "by": -by}]})
		else:
			tracks.append({"_ch": ch, "_ti": tab, "law": "carry", "between": Vector2(0.0, 1.0), "by": Vector3.ZERO,
				"lift": lift_by})
		out.append({"name": "tablet %d" % i, "tracks": tracks, "t0": _t0[i], "t1": _t0[i] + secs})
	return out

## What act [param a] turns the eye to (a spot's key), "" for one not its own: the tablet, picked up.
func look_key(a: Dictionary) -> String:
	return "tablet" if String(a["kind"]) == "tablet" and bool(a["up"]) else ""


## What stands in a page for its video player (`<!-- player -->`): a picture by this name.
const PLAYER := "\uE0F7 the video player"
var _black: ImageTexture = null


## A picture on a page by its key: the live view once `live: tablet` has begun (its `live_texture`; dark before) for the player
## ([constant PLAYER]), else the painted picture (its `picture`).
func page_texture(key: String) -> Texture2D:
	if key == Manuscript.image_key(PLAYER):
		if live_at(format.now()):
			var live: Variant = format.asked("live_texture", [], null)
			if live is Texture2D:
				return live
		if _black == null:
			var img := Image.create(16, 9, false, Image.FORMAT_RGB8)
			img.fill(Color(0.01, 0.01, 0.012))
			_black = ImageTexture.create_from_image(img)
		return _black
	return format.asked("picture", [key], null)


## The fences a script's page is written in ([method ScriptWalk.blocks]).
const FENCES := {"page": "fence_page"}


## A page fence's [param lines] as one block, `{kind: page, text}`.
static func fence_page(lines: PackedStringArray, _classify: Callable) -> Array:
	return [{"kind": "page", "text": "\n".join(lines)}]


## In a page fence, on a line of its own: the room's words the page is brought to that place for. Group 1 the words.
const SAID := "(?m)^[ \\t]*<!--\\s*said\\s*:\\s*([^>]*?)\\s*-->[ \\t]*$"


## The tablet's browsing, worked out by the tablet format's own walk: the page fences of [param all], and each `back` and `new
## tab` while the tablet is up, written out in order as a tablet chapter's marks and read by [TabletScript] - the document
## returned (`pages`, `words`, `actions`; a page's player a picture named [constant PLAYER]). Each of those blocks is
## given its `step`: the action that walk made of it (`kind` a link tapped, an address typed, a search - in the page's box unless
## `bar` - or a back; `page`, `tab`, `behind`, `again`), and none where it made nothing of it.
static func browsing(all: Array) -> Dictionary:
	var src := PackedStringArray()
	var made: Array = []                  # the block behind each mark written, in order
	var up := false
	for b in all:
		var blk: Dictionary = b
		match String(blk["kind"]):
			"mark":
				match String(blk["verb"]):
					"tablet":
						up = true
					"/tablet":
						up = false
					"back", "newtab":
						if up:
							src.append("<!-- back -->\n" if String(blk["verb"]) == "back" else "<!-- new tab -->\n")
							made.append(blk)
			"page":
				var pg := page_of(String(blk["text"]))
				if String(pg["url"]).is_empty():
					continue
				# what browses is the desk's marks, never a line of a page
				var text := ScriptWalk.rx("(?m)^\\s*<!--\\s*(?:url|search|new tab|back)\\b[^>]*-->\\s*$").sub(String(pg["text"]),
					"", true)
				text = ScriptWalk.rx("<!--\\s*player\\s*-->").sub(text, "<!-- image: %s -->" % PLAYER, true)
				blk["said"] = said_in(text)
				text = ScriptWalk.rx(SAID).sub(text, "", true)
				src.append("<!-- search: %s -->" % pg["search"] if not String(pg["search"]).is_empty() else "<!-- url: %s -->"
					% pg["url"])
				if not String(pg["nav"]).is_empty():
					src.append("<!-- nav: %s -->" % pg["nav"])
				src.append("")
				src.append(text)
				src.append("")
				made.append(blk)
	var doc := TabletScript.parse("\n".join(src))
	for a in doc["actions"]:
		var act: Dictionary = a
		var m := int(act.get("mark", -1))
		if m >= 0 and m < made.size() and String(act["kind"]) != "open":
			(made[m] as Dictionary)["step"] = act
	return doc


## The places a page ([param text], the tablet format's markdown) is brought to for words said while it is up: each
## `<!-- said: words -->` on it, `{words (as the voice says them), before (how many of the page's words are written above
## the mark, as [TabletScript] counts them)}`.
static func said_in(text: String) -> Array:
	var out: Array = []
	for m in ScriptWalk.rx(SAID).search_all(text):
		var above := ScriptWalk.rx(SAID).sub(text.substr(0, m.get_start()), "", true)
		out.append({"words": ScriptWalk.words_of(m.get_string(1)),
			"before": (TabletScript.parse("<!-- url: page.example -->\n\n" + above)["words"] as Array).size()})
	return out


## Before the walk ([method ScriptWalk.read]): the note's pages as a tablet reads them ([method browsing]).
static func walk_begin(c: ScriptWalk) -> void:
	(c.of("tablet") as Marks).tablet = browsing(c.all)


## The walk done: a tablet left up is said so, and a page that takes a reply has its message box each time it comes up.
static func walked(c: ScriptWalk) -> void:
	var m := c.of("tablet") as Marks
	if m.tablet_up:
		c.warnings.append("tablet: still up at the end (<!-- /tablet --> puts it down)")
	for pg in m.tablet.get("pages", []):
		if m.posted.has(TabletScript.url_key(String((pg as Dictionary)["url"]))):
			(pg as Dictionary)["reply"] = true


## What the read says of the tablet: its fences' pages and the pages as it reads them.
static func read_out(c: ScriptWalk) -> Dictionary:
	var m := c.of("tablet") as Marks
	return {"pages": m.pages, "tablet": m.tablet}


## The acts placed again ([method SpinePart.plan_after]): what was worked out of its pages let go.
func planned() -> void:
	forget()


var _held_at := Callable()            # where the hand holds it, as the set says


## The places it is carried to, for the work ([member Work.places]): the hand, and where it is slid out to first.
func work_places() -> Dictionary:
	var inv := func() -> Transform3D:
		return _desk_root.global_transform.affine_inverse() if _desk_root != null and _desk_root.is_inside_tree() \
			else Transform3D.IDENTITY
	return {
		"tablet": func(_t: float) -> Transform3D:
			return inv.call() * (_held_at.call() as Transform3D) if _held_at.is_valid() else Transform3D(),
		"tablet drawn": func(_t: float) -> Transform3D: return inv.call() * _drawn,
	}


## What a read script [param parsed] asks the set to build for this part ([method ScriptWalk.gather]): a tablet where the note's
## own block [param block] names one, or the script picks it up or reads a page off it.
static func wants(parsed: Dictionary, block: Dictionary) -> Dictionary:
	if block.has("tablet"):
		return {"tablet": true}
	for a in parsed.get("actions", []):
		if String((a as Dictionary)["kind"]) in ["tablet", "page"]:
			return {"tablet": true}
	return {}
