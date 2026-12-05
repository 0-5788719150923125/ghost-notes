extends FormatPart
class_name TabletPart

## TabletPart - a tablet over show time (next/formats_as_data.md): picked up and its screen woken (`tablet` acts, `up`), browsed
## by the browsing engine every screen that shows the web browses by ([ScreenBrowsing]) - each `page` act a page of the tablet's
## pages ([WebScript]) reached by a link tapped, an address typed into the bar, a search into the page's own box, the back arrow
## or a new tab - loading, scrolled to what the room says off it (the sentences read whole lit as they are said) or eased down it,
## a reply typed into its message box (`post`) as it is said and sent, a live page's sound button tapped round what is heard
## through it; laid down lit until it locks itself, and playing live into its player once a `live` act on it has begun. What is
## its own is how Dispatch's acts drive the screen (their moments, [method page_times], handed to the engine as its steps, [method
## _steps]; each page's scroll on the room's words, [method _page_scroll]) and the tablet lifted and carried. A pure function of
## show time, the format's acts ([method Format.act_plan]) and the words heard ([method Format.words_followed]). The format hands
## it the tablet's pages and the words said ([method took]); what else it needs it asks through the format ([method Format.asked]:
## the clock's `minutes_at`, a page picture's `picture` and the `live_texture`, the eye's `arrival_at` the tablet, a moment
## `on_reading` after a mid-way start, when a reply is `sent_at`); it says what its screen shows ([method tablet_at]) and how far
## it is lifted ([method lift]).
##
## Test: tests/dispatch/dispatch_check.gd (the Dispatch desk's tablet), tests/world/screen_browsing_unit.gd (the engine).

const FIELDS := {
	"glow": {"label": "Glow", "type": "number", "default": 0.6,
		"blurb": "How bright its screen glows lit (the tablet format's own is 1.15, in a lighter room): a page read in the dark keeps its words' color, never blown out."},
	"face": {"label": "Face", "type": "text", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"leave": {"label": "Leaving", "type": "number", "default": 1.0,
		"blurb": "How far into laying it down the eye leaves the tablet (seconds at speed 1)."},
	"role": {"label": "Role", "type": "text", "default": "tablet",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
	"held": {"label": "Held", "type": "vec3", "default": [0.0, -0.05, -0.24],
		"blurb": "Where the tablet in the hand is heard, in the eye's frame (meters)."},
}
## The tablet (seconds): picked up and its screen woken; laid back down; a key of an address typed, then the page loading; a link
## looked at before it is tapped; a page come up looked at before anything else, or one come back to (reloaded, or by the
## back arrow). A search typed into a page's own box: the box found and tapped, the hand over the keys, its words at the
## tablet format's pace ([method WebScript.char_times]), then looked over before they are entered. A new tab: its plus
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
## How bold a finger's mark is on the tablet held up near the eye ([member ScreenBrowsing.touch]), and how often its screen's
## clock moves (seconds, [member ScreenBrowsing.frame]): one screen among the desk's many.
const TOUCH := 0.45
const FRAME := 0.05
## The tablet's page: eased to what is said over EASE seconds, what is said kept this far down the view; with nothing said on it,
## eased down the page over the time it is up (GLIDE_LEAST seconds or more: a page left sooner stays where it is), never faster
## than GLIDE pixels a second (a reader's skim, never past where its writing ends: the desk's pages have no padding), or DRIFT
## pixels a second while how long it is up is not known. A word said is followed where it is this long and the word said after it
## is the next one there (a phrase, never one stray word), or where it reads on from the last word followed; a run of READ_RUN
## words read on lights the sentences it reads whole as the tablet format lights what its voice reads; a word is looked for this
## many words on from the last. What the finger goes to is brought this far down the view (a link, a search box; a message box,
## which the keyboard rises under), unless it is in view already, this far from the view's edges. The keyboard rises
## and goes down as the browsing engine has it ([constant ScreenBrowsing.KEYBOARD]).
const PAGE_EASE := 0.9
const PAGE_GLIDE := 36.0
const PAGE_GLIDE_LEAST := 2.0
const TAP_KEEP := 0.4
const BOX_KEEP := 0.3
const TAP_MARGIN := 0.06
## A live page's sound is tapped on this long before a voice heard through the tablet begins, and off this long after it
## ends (s).
const SOUND_LEAD := 0.45
const SOUND_TAIL := 0.5
const PAGE_KEEP := 0.32
const PAGE_DRIFT := 18.0
const FOLLOW_LETTERS := 5
const READ_RUN := 3
const FOLLOW_WINDOW := 400

## The screen browsed ([ScreenBrowsing]): it wakes to the browser on a blank tab, its pages ending where their writing does.
var screen := ScreenBrowsing.new()
var _doc := {}                   # the tablet's pages as the tablet format reads them ([WebScript])
var _pages := {}                 # ...a page's index -> its words and links on the screen ([method _tablet_page])
var _follow := {}                # a page's act -> where it scrolls to as words on it are said ([method page_follow])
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


## The tablet's pages ([param doc], as [WebScript] reads them), the words the script says ([param spoken]) and the runs of them
## heard through the tablet ([param heard]: `{band, from, to}`), for desk number [param seed]: every page made again as it is
## shown.
func begin(doc: Dictionary, spoken: PackedStringArray, heard: Array, seed: int) -> void:
	_doc = doc
	_spoken = spoken
	_heard = heard
	_seed = seed
	_pages = {}
	forget()
	screen.home = false
	screen.placeholders = false
	screen.touch = TOUCH
	screen.frame = FRAME
	screen.seed = seed
	screen.begin(doc)


## What it worked out of the words said let go: the acts were placed again.
func forget() -> void:
	_follow = {}
	_times_held = {}
	_steps_held = null
	_ix_of = null


## How long its slide out takes and the least its carry takes ([param secs]: `(slide, carry)`).
func carry(secs: Vector2) -> void:
	_secs = secs
	forget()


## The acts and the words as they stand now; the acts indexed again where they are another list ([method _index]).
func _p() -> void:
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	_acts = plan.acts
	_t0 = plan.t0
	_sp = plan.sp
	_chars = plan.chars
	if _acts_changed():
		_index()
	var w := format.held_words() if format != null else Format.WordsHeld.new()
	var f := w.follower
	_said0 = f.said0 if f != null else PackedFloat32Array()
	_said1 = f.said1 if f != null else PackedFloat32Array()
	_spoken_n = w.spoken_n


## The acts as a frame reads them ([method _index]): each one's kind, whether a tablet act picks it up, a live act is on the
## tablet, a page act's page, how it is reached (its address typed into the bar or not, the link's address, where back resumes),
## its tab and how many pages are behind it, whether places are marked on it for what is said; a reply's page, text and words.
enum Act { OTHER, TABLET, PAGE, POST, LIVE }
enum How { OTHER, TAP, AGAIN, BACK, TAB, TYPE, SEARCH }
var _ix_of: Variant = null                         # the acts indexed, and how many there were
var _ix_n := -1
var _ix_kind := PackedByteArray()
var _ix_up := PackedByteArray()
var _ix_page := PackedInt32Array()
var _ix_how := PackedByteArray()
var _ix_text := PackedStringArray()
var _ix_bar := PackedByteArray()
var _ix_url := PackedStringArray()
var _ix_resume := PackedInt32Array()
var _ix_tab := PackedInt32Array()
var _ix_behind := PackedInt32Array()
var _ix_said := PackedByteArray()
var _ix_from := PackedInt32Array()
var _ix_to := PackedInt32Array()
var _times_held := {}                     # a page act -> when it does each thing ([PageTimes])
var _steps_held: Variant = null                    # the acts as the browsing engine's steps ([method _steps])
var _role: Variant = null                          # the `role` setting, held until the settings change


func _acts_changed() -> bool:
	return not is_same(_acts, _ix_of) or _acts.size() != _ix_n


func _index() -> void:
	_ix_of = _acts
	_ix_n = _acts.size()
	_times_held = {}
	_steps_held = null
	_ix_kind.resize(_ix_n)
	_ix_up.resize(_ix_n)
	_ix_how.resize(_ix_n)
	_ix_bar.resize(_ix_n)
	_ix_said.resize(_ix_n)
	_ix_page.resize(_ix_n)
	_ix_text.resize(_ix_n)
	_ix_url.resize(_ix_n)
	_ix_resume.resize(_ix_n)
	_ix_tab.resize(_ix_n)
	_ix_behind.resize(_ix_n)
	_ix_from.resize(_ix_n)
	_ix_to.resize(_ix_n)
	for i in _ix_n:
		var a: Dictionary = _acts[i]
		var kind := Act.OTHER
		match String(a["kind"]):
			"tablet": kind = Act.TABLET
			"page": kind = Act.PAGE
			"post": kind = Act.POST
			"live": kind = Act.LIVE if String(a["screen"]) == "tablet" else Act.OTHER
		_ix_kind[i] = kind
		_ix_up[i] = 1 if kind == Act.TABLET and bool(a["up"]) else 0
		var how := How.OTHER
		if kind == Act.PAGE:
			match String(a["how"]):
				"tap": how = How.TAP
				"again": how = How.AGAIN
				"back": how = How.BACK
				"tab": how = How.TAB
				"type": how = How.TYPE
				"search": how = How.SEARCH
		_ix_how[i] = how
		_ix_page[i] = int(a["page"]) if kind == Act.PAGE else (int(a.get("page", -1)) if kind == Act.POST else -1)
		_ix_text[i] = String(a.get("text", "")) if kind == Act.PAGE or kind == Act.POST else ""
		_ix_bar[i] = 1 if kind == Act.PAGE and bool(a.get("bar", false)) else 0
		_ix_url[i] = String(a.get("url", "")) if kind == Act.PAGE else ""
		_ix_resume[i] = int(a.get("resume", -1)) if kind == Act.PAGE else -1
		_ix_tab[i] = int(a.get("tab", 0)) if kind == Act.PAGE else 0
		_ix_behind[i] = int(a.get("behind", 0)) if kind == Act.PAGE else 0
		_ix_said[i] = 1 if kind == Act.PAGE and not (a.get("said", []) as Array).is_empty() else 0
		_ix_from[i] = int(a["from"]) if kind == Act.POST else 0
		_ix_to[i] = int(a["to"]) if kind == Act.POST else 0


func settings_changed() -> void:
	_role = null


## When a page act does each thing ([method page_times]), typed.
class PageTimes:
	var keys := PackedFloat32Array()
	var tap := INF
	var edit := INF
	var load := 0.0
	var go := 0.0
	var shown := 0.0


## A page as the tablet's screen sets it ([method _tablet_page]), typed: the page laid out (null for no such page), its words in
## reading order with how far down each is (`[norm, y, word]`), its links (url key -> its first word) and every word written on
## it, drawn or not.
class PageOn:
	var page: WebPage = null
	var words: Array = []
	var links := {}
	var own := PackedInt32Array()


## How a page act follows what is said ([method page_follow]), typed: its marks (`[when, to]`) and the words lit (`[page word,
## spoken word]`).
class Follow:
	var marks: Array = []
	var lit: Array = []


func _sent_at(k: int) -> float:
	return float(format.asked("sent_at", [k], INF))


func _on_reading(i: int, x: float) -> float:
	return float(format.asked("on_reading", [i, x], x))


func _word_t0(si: int) -> float:
	return INF if si < 0 or si >= _said0.size() or _said0[si] == ReadingFollower.NO_TIME else _said0[si]


func _word_t1(si: int) -> float:
	return INF if si < 0 or si >= _said1.size() or _said1[si] == ReadingFollower.NO_TIME else _said1[si]


## Page [param pi] set for the tablet's screen ([method ScreenBrowsing.page]), and its words in reading order with how far down
## each is: `{page, words: [[norm, y, word]], links: {url key: its first word}, own: every word written on it, drawn or not, in
## order}` ({} for no such page).
func _tablet_page(pi: int) -> Dictionary:
	var pg := _page_on(pi)
	return {"page": pg.page, "words": pg.words, "links": pg.links, "own": pg.own} if pg.page != null else {}


## [method _tablet_page] typed ([PageOn]), made the first time it is asked.
func _page_on(pi: int) -> PageOn:
	_p()
	if _pages.has(pi):
		return _pages[pi]
	var out := PageOn.new()
	var tp := screen.page(pi)
	if tp != null:
		var words: Array = []
		var links := {}
		var all: Array = _doc["words"]
		var keys := tp.word_rect.keys()
		keys.sort()
		for wi: Variant in keys:
			var w: Dictionary = all[int(wi)]
			var r: Rect2 = tp.word_rect[wi]
			words.append([String(w["norm"]), r.position.y, int(wi)])
			var link := String(w.get("link", ""))
			if not link.is_empty() and not links.has(WebScript.url_key(link)):
				links[WebScript.url_key(link)] = int(wi)
		var own := PackedInt32Array()
		for wi in all.size():
			if int((all[wi] as Dictionary)["page"]) == pi:
				own.append(wi)
		out.page = tp
		out.words = words
		out.links = links
		out.own = own
	_pages[pi] = out
	return out


## When page action [param i] does each thing, in show time: `{keys (each key typed, in the bar or the page's own box), tap
## (the finger down: on a link, a search box, the back arrow, the new tab's plus; INF for none), edit (the bar or box taken
## and the keyboard rising; INF where nothing is typed), load (what was typed entered, the page loading from), go (how long
## it loads), shown (up from)}`.
func page_times(i: int) -> Dictionary:
	var pt := _times(i)
	return {"keys": pt.keys, "tap": pt.tap, "edit": pt.edit, "load": pt.load, "go": pt.go, "shown": pt.shown}


## [method page_times] typed ([PageTimes]), worked out once for the acts as placed.
func _times(i: int) -> PageTimes:
	_p()
	if _times_held.has(i):
		return _times_held[i]
	var t := _t0[i]
	var sp := _sp[i]
	var keys := PackedFloat32Array()
	var tap := INF
	var edit := INF
	var load := t
	var go := TabletPart.GO / sp
	match _ix_how[i]:
		How.TAP:
			tap = t + (TabletPart.TAP - 0.25) / sp
			load = t + TabletPart.TAP / sp
		How.AGAIN:
			go = TabletPart.AGAIN * 0.7 / sp
		How.BACK:
			tap = t + 0.3 / sp
			load = t + 0.45 / sp
			go = 0.1 / sp
		How.TAB:
			tap = t + 0.35 / sp
			load = t + 0.6 / sp
			go = 0.0
		_:
			var typed := _ix_text[i]
			if _ix_bar[i] == 1:
				edit = t
				for k in typed.length():
					keys.append(t + (0.3 + TabletPart.KEY * float(k)) / sp)
				load = t + (0.4 + TabletPart.KEY * float(typed.length())) / sp
			else:
				# into the page's own box: found and tapped, then typed as the tablet format types
				tap = t + (TabletPart.BOX - 0.3) / sp
				edit = t + TabletPart.BOX / sp
				var at := WebScript.char_times(typed)
				for k in typed.length():
					keys.append(edit + (TabletPart.HAND + at[k]) / sp)
				load = edit + (TabletPart.box_typing(typed) + TabletPart.ENTER) / sp
	var out := PageTimes.new()
	out.keys = keys
	out.tap = tap
	out.edit = edit
	out.load = load
	out.go = go
	out.shown = load + go
	_times_held[i] = out
	return out


## The page action before [param i] (-1 for none): what is up on the tablet as it begins.
func _page_before(i: int) -> int:
	for k in range(i - 1, -1, -1):
		if _ix_kind[k] == Act.PAGE:
			return k
	return -1


## The page of page action [param i] scrolled at [param t] (px down it): still while it is first looked at, where it came up
## ([method _page_base]), and never looked at before the camera is on the tablet ([method _tablet_seen]); then to each word said
## on it as it is said, and to its message box for a reply typed into it ([method page_follow]); with none, eased down the page
## over the time it is up ([constant PAGE_GLIDE]); and, as the hand reaches for what the next act taps on it, that brought into
## view ([method _reach_scroll]). Each a move of the browsing engine's ([method ScreenBrowsing.move]).
func _page_scroll(i: int, t: float) -> float:
	_p()
	var pg := _page_on(_ix_page[i])
	if pg.page == null or _t0[i] == INF:
		return 0.0
	var view := ScreenBrowsing.view(0)
	var most := maxf(pg.page.height - view, 0.0)
	var moves: Array = []
	var base := minf(_page_base(i), most)
	ScreenBrowsing.jump(moves, -INF, base)
	var how := _ix_how[i]
	var look := TabletPart.LOOK if how == How.TYPE or how == How.TAP or how == How.SEARCH else TabletPart.AGAIN * 0.5
	var start := maxf(_times(i).shown, _tablet_seen(i)) + look / _sp[i]
	var marks: Array = _follow_of(i, view, most).marks if t > start else []
	if not marks.is_empty() or _ix_said[i] == 1:
		for m: Variant in marks:
			var at := maxf(float((m as Array)[0]), start)
			if at > t:
				break
			# held to the page here: the marks are kept as first worked out, which may be for the words lit, unbounded
			ScreenBrowsing.move(moves, at, minf(float((m as Array)[1]), most), PAGE_EASE)
	else:
		var end := _page_end(i)
		if end == INF:
			ScreenBrowsing.move(moves, start, most, maxf(most - base, 0.0) / PAGE_DRIFT, "even")
		elif end - start >= PAGE_GLIDE_LEAST:
			ScreenBrowsing.move(moves, start, minf(most, base + PAGE_GLIDE * (end - start)), end - start)
	var k := _page_after(i)
	if k >= 0 and _t0[k] < INF and t > _t0[k]:
		var want := _reach_scroll(i, k)
		if want >= 0.0:
			ScreenBrowsing.move(moves, _t0[k], want, maxf(_times(k).tap - _t0[k] - 0.2, 0.1))
	return ScreenBrowsing.scroll_at(moves, t)


## The page action after [param i] (-1 for none).
func _page_after(i: int) -> int:
	for k in range(i + 1, _acts.size()):
		if _ix_kind[k] == Act.PAGE:
			return k
	return -1


## The page action up at [param t]: the last come up by then (-1 for none).
func _up_at(t: float) -> int:
	var up := -1
	for i in _acts.size():
		if _ix_kind[i] == Act.PAGE and _t0[i] < INF and _times(i).shown <= t:
			up = i
	return up


## The page up at [param at] scrolled ([method _page_scroll]): the browsing engine's scroll ([method ScreenBrowsing.state_at]).
func _scroll_up(_page: int, at: float) -> float:
	var i := _up_at(at)
	return _page_scroll(i, at) if i >= 0 else 0.0


## When the camera is on the tablet page action [param i] is on: as long after it was picked up as the camera takes to turn
## there (the format's `arrival`; -INF where it was not). A page is looked at from then,
## so the first page of a tablet just picked up stays where it came up until the camera has got to it.
func _tablet_seen(i: int) -> float:
	for k in range(i - 1, -1, -1):
		if _ix_kind[k] == Act.TABLET:
			if _ix_up[k] == 0 or _t0[k] == INF:
				return -INF
			if _role == null:
				_role = String(setting("role"))
			return _t0[k] + float(format.asked("arrival_at", [_t0[k] - 0.01, _role], 0.0))
	return -INF


## Where the page of page action [param i] stands as it comes up: its top - or, come back to by the back arrow or loaded
## again, where it was left ([method _page_left]).
func _page_base(i: int) -> float:
	match _ix_how[i]:
		How.BACK:
			var j := _ix_resume[i]
			return _page_left(j) if j >= 0 else 0.0
		How.AGAIN:
			var j := _page_before(i)
			return _page_left(j) if j >= 0 else 0.0
	return 0.0


## Where the page of page action [param j] is scrolled as it is left: as it stood, or brought to what the finger went to on
## it ([method _reach_scroll]).
func _page_left(j: int) -> float:
	_p()
	var k := _page_after(j)
	if k < 0 or _t0[k] == INF or _t0[j] == INF:
		return 0.0
	var reached := _reach_scroll(j, k)
	return reached if reached >= 0.0 else _page_scroll(j, _t0[k])


## What page action [param k] puts the finger to on the page of [param j], the one up before it: the link it taps, or the
## search box it types into - where that is on the page (a zero rect for neither).
func _reach_rect(j: int, k: int) -> Rect2:
	var bp := _page_on(_ix_page[j]) if j >= 0 else null
	if bp == null or bp.page == null:
		return Rect2()
	match _ix_how[k]:
		How.TAP:
			return bp.page.word_rect.get(_reach_word(j, k), Rect2())
		How.SEARCH:
			return Rect2() if _ix_bar[k] == 1 else bp.page.search_rect
	return Rect2()


## The link page action [param k] taps on the page of [param j], the one up before it: its first word (-1 for none).
func _reach_word(j: int, k: int) -> int:
	var bp := _page_on(_ix_page[j]) if j >= 0 else null
	if bp == null or bp.page == null:
		return -1
	return int(bp.links.get(WebScript.url_key(_ix_url[k]), -1))


## Where the page of page action [param j] is brought to for what page action [param k] reaches on it ([method
## _reach_rect]; -1 for nothing): where it stands if that is in view, else that [constant TAP_KEEP] down the view.
func _reach_scroll(j: int, k: int) -> float:
	_p()
	var r := _reach_rect(j, k)
	if r.size == Vector2.ZERO:
		return -1.0
	var view := ScreenBrowsing.view(0)
	var most := maxf(_page_on(_ix_page[j]).page.height - view, 0.0)
	var at := _page_scroll(j, _t0[k])
	# a box is typed into over the keyboard: it is kept in the part of the view the keyboard leaves
	var foot := 1.0 - TAP_MARGIN if _ix_how[k] == How.TAP else 1.0 - BrowserChrome.KEYBOARD - TAP_MARGIN
	if r.position.y >= at + view * TAP_MARGIN and r.end.y <= at + view * foot:
		return at
	return clampf(r.position.y - view * TAP_KEEP, 0.0, most)


## When page action [param i] is no longer up: the next page, or the tablet put down (INF until placed).
func _page_end(i: int) -> float:
	_p()
	for k in range(i + 1, _acts.size()):
		if _ix_kind[k] == Act.PAGE or (_ix_kind[k] == Act.TABLET and _ix_up[k] == 0):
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
	var f := _follow_of(i, view, most)
	return {"marks": f.marks, "lit": f.lit}


## [method page_follow] typed ([Follow]), kept once every word on it has been heard.
func _follow_of(i: int, view: float, most: float) -> Follow:
	_p()
	if _follow.has(i):
		return _follow[i]
	var a: Dictionary = _acts[i]
	var pg := _page_on(int(a["page"]))
	var marks: Array = []
	var lit: Array = []
	var words: Array = pg.words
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
	var places: Array = a.get("said", []) if pg.page != null else []
	for si in range(int(a["after"]), mini(end, spoken.size())):
		var typed := false
		for k: Variant in posts:
			var post: Dictionary = _acts[k]
			if si == int(post["from"]) and pg.page != null:
				if _t0[k] == INF:
					complete = false
				else:
					marks.append([_t0[k] + 0.1,
						clampf(pg.page.reply_rect.position.y - view * BOX_KEEP, 0.0, most)])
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
		for p: Variant in places:
			var at := WordMatch.find_run(said, (p as Dictionary)["words"])
			if at >= 0 and _word_t0(from + at) < INF:
				marks.append([_word_t0(from + at), _said_place(pg, int(p["before"]), view, most)])
		marks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var out := Follow.new()
	out.marks = marks
	out.lit = lit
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
	return WebScript._rx("[.!?][\"')\\]”’*_]*$").search(text) != null


## Where the page [param pg] ([method _tablet_page]) is brought to for a `said` mark with [param before] of its words
## written above it: what stands under the mark kept [constant PAGE_KEEP] down the view, as a word followed is.
func _said_place(pg: PageOn, before: int, view: float, most: float) -> float:
	var tp := pg.page
	var own := pg.own
	var top := 0.0
	for k in range(mini(before, own.size()) - 1, -1, -1):
		if tp.word_rect.has(own[k]):
			top = (tp.word_rect[own[k]] as Rect2).end.y
			break
	return clampf(top - view * PAGE_KEEP, 0.0, most)


## The words of page action [param i] read off it by [param t], lit as the tablet format lights what its voice reads
## ([method WebPage.draw]): `{times: {page word: Vector2(said from, to)}, cur, frac, now, char0, hue0}`.
func _page_lit(i: int, t: float) -> Dictionary:
	_p()
	var view := ScreenBrowsing.view(0)
	var times := {}
	var cur := -1
	var frac := 0.0
	for pair: Variant in _follow_of(i, view, 1.0e9).lit:
		var wi := int((pair as Array)[0])
		var si := int((pair as Array)[1])
		var t0 := _word_t0(si)
		var t1 := _word_t1(si)
		if t0 == INF or t0 > t or t - t1 > BookKit.TRAIL_TAU * 4.0:
			continue
		times[wi] = Vector2(t0, t1)
		if t < t1:
			cur = wi
			frac = clampf((t - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
	if times.is_empty():
		return {}
	return screen.lit(times, cur, frac, t)


## The tablet at [param t]: `{lift (0 on the desk, 1 held up), face}` - the face its screen shows, the browsing engine's state
## ([method ScreenBrowsing.state_at]) replayed from the acts as its steps ([method _steps]): dark until it is woken, on the blank
## tab it wakes to; the page up, or the one before it while the hand reaches the next; scrolled ([method _page_scroll]); its
## words read off it lit; the desk's time. `{on: 0}` alone while it is dark.
func tablet_at(t: float) -> Dictionary:
	_p()
	var lift := lift(t).x
	var face := screen.state_at(_steps(), t, 0, _scroll_up)
	_face_on = float(face["on"])
	if _face_on <= 0.0:
		_face = {"on": 0.0}
		return {"lift": lift, "face": _face}
	face["minutes"] = int(format.asked("minutes_at", [t], 22 * 60))
	face["battery"] = 64.0 - t / 600.0
	var up := _up_at(t)
	if up >= 0:
		face["lit"] = _page_lit(up, t)
	_face = face
	return {"lift": lift, "face": face}


var _face := {}                           # the face last worked out ([method tablet_at]), and how lit it is
var _face_on := 0.0


## The acts as the browsing engine's steps ([ScreenBrowsing]), in order ([method _make_steps]), made again when the acts are
## placed again.
func _steps() -> Array:
	_p()
	if _steps_held == null:
		_steps_held = _make_steps()
	return _steps_held


## The screen woken as the tablet is picked up and locking itself once it is laid down; each page reached ([method page_times])
## - its link or the page's search box tapped, its address or search typed, back or a new tab's plus tapped - loading and coming
## up in its tab; a reply typed into a page's message box as it is said, and sent; a live page's sound tapped on round each run of
## words heard through the tablet, and off after.
func _make_steps() -> Array:
	var out: Array = []
	var before := -1                      # the page action up before this one
	for i in _acts.size():
		var t := _t0[i]
		if t == INF:
			continue
		var sp := _sp[i]
		var step := {"t0": t, "pace": sp}
		match _ix_kind[i]:
			Act.TABLET:
				if _ix_up[i] == 1:
					step["on"] = Vector2(t + 0.5 / sp, t + 0.9 / sp)
				else:
					step["lock"] = _laid_at(i)
			Act.PAGE:
				_page_step(step, i, before)
				before = i
				for so: Variant in _sound_steps(i):
					(so as Dictionary)["n"] = out.size()
					out.append(so)
			Act.POST:
				if not _post_step(step, i):
					continue
			_:
				continue
		step["n"] = out.size()
		out.append(step)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x["t0"]) < float(y["t0"]) or (float(x["t0"]) == float(y["t0"]) and int(x["n"]) < int(y["n"])))
	return out


## Page action [param i] as a step into [param step]: what the finger goes to on the page of page action [param before] (the
## one up as it begins), what is typed, the page loading and coming up.
func _page_step(step: Dictionary, i: int, before: int) -> void:
	var pt := _times(i)
	step.merge({"page": _ix_page[i], "tab": _ix_tab[i], "behind": _ix_behind[i], "show": pt.shown,
		"load": Vector2(pt.load, pt.shown)})
	var from := _ix_page[before] if before >= 0 else -1
	match _ix_how[i]:
		How.TAP:
			var wi := _reach_word(before, i)
			if wi >= 0:
				step["taps"] = [{"t": pt.tap, "at": "link", "from": from, "word": wi}]
		How.BACK:
			step["taps"] = [{"t": pt.tap, "at": "back"}]
		How.TAB:
			step["taps"] = [{"t": pt.tap, "at": "plus"}]
			step["adds"] = pt.load
			step["adds_page"] = -1
		How.TYPE, How.SEARCH:
			var bar := _ix_bar[i] == 1
			if not bar:
				step["taps"] = [{"t": pt.tap, "at": "search", "from": from}]
			step.merge({"field": "bar" if bar else "search", "text": _ix_text[i], "edit": pt.edit, "keys": pt.keys,
				"go": pt.load})


## Reply action [param i] as a step into [param step]: its page's message box tapped, its words typed as they are said, its Send
## pressed. False for a page that takes no reply.
func _post_step(step: Dictionary, i: int) -> bool:
	var pg := _page_on(_ix_page[i])
	if pg.page == null or pg.page.reply_rect.size == Vector2.ZERO:
		return false
	var tapped := _t0[i] + (TabletPart.POST - 0.6) / _sp[i]
	var sent := _sent_at(i)
	var taps: Array = [{"t": tapped, "at": "reply"}]
	if sent < INF:
		taps.append({"t": sent - 0.15, "at": "send"})
	step.merge({"taps": taps, "field": "reply", "text": _ix_text[i], "edit": tapped,
		"keys": _chars.get(i, PackedFloat32Array()), "go": sent})
	return true


## The sound of page action [param i]'s page, a live page's: tapped on [constant SOUND_LEAD] before each run of words heard
## through the tablet while it is up, and off [constant SOUND_TAIL] after it, a step each.
func _sound_steps(i: int) -> Array:
	var pg := _page_on(_ix_page[i])
	if pg.page == null or pg.page.sound_rect.size == Vector2.ZERO:
		return []
	var from := _t0[i]
	var to := _page_end(i)
	var out: Array = []
	for run: Variant in _heard:
		var r: Dictionary = run
		if String(r["band"]) != "tablet":
			continue
		var on := _word_t0(int(r["from"])) - SOUND_LEAD
		var off := _word_t1(int(r["to"]) - 1) + SOUND_TAIL
		if on == INF or on < from or on >= to:
			continue
		var taps: Array = [{"t": on, "at": "sound"}]
		if off < INF:
			taps.append({"t": off, "at": "sound"})
		out.append({"t0": on, "sound": Vector2(on, off), "taps": taps})
	return out


## When the tablet put down by action [param i] lies on the desk again - where that falls on the reading, for one put down
## before a mid-way start (the format's `on_reading`).
func _laid_at(i: int) -> float:
	return _on_reading(i, _t0[i] + time_of(i))


## How long tablet action [param i] takes to pick the tablet up or lay it down (s): as the script times it, or the slide and the
## least the carry takes on this desk where that is longer (its generator's `tablet_secs`).
func time_of(i: int) -> float:
	_p()
	var base := TabletPart.UP if _ix_up[i] == 1 else TabletPart.DOWN
	return maxf(base / _sp[i], _secs.x + _secs.y)


## How far the tablet is on its way at [param t]: `(lift, slide)` - 0 lying in its place to 1 in the hand, and the share of the
## way under way it spends slid out along the desk ([method work_acts]).
func lift(t: float) -> Vector2:
	_p()
	var out := Vector2.ZERO
	for i in _acts.size():
		if _ix_kind[i] != Act.TABLET or _t0[i] > t or _t0[i] == INF:
			continue
		var secs := time_of(i)
		var way := clampf((t - _t0[i]) / secs, 0.0, 1.0)
		out = Vector2(way if _ix_up[i] == 1 else 1.0 - way, _secs.x / secs)
	return out


## Is the desk playing live into the tablet's player at [param t]: a `live: tablet` begun, and the tablet's screen not gone dark
## since (laid down, it plays on until it locks, [method ScreenBrowsing.locking]; picked up again before that, it never stopped)?
func live_at(t: float) -> bool:
	_p()
	var live := false
	var locks := INF                      # when the screen of the tablet laid down goes dark, unless it is picked up first
	for i in _acts.size():
		if _t0[i] > t or _t0[i] == INF:
			continue
		if _ix_kind[i] == Act.LIVE:
			live = true
		elif _ix_kind[i] == Act.TABLET:
			if _ix_up[i] == 1:
				if locks <= _on_reading(i, _t0[i]):
					live = false
				locks = INF
			else:
				locks = _laid_at(i) + ScreenBrowsing.LOCK + ScreenBrowsing.OFF
	return live and t < locks


## How long [param typed] takes to type into a page's own box: the hand over the keys, then each letter as the tablet
## format types it ([method WebScript.char_times]).
static func box_typing(typed: String) -> float:
	return HAND + float(WebScript.char_times(typed)[typed.length()])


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
				for k: Variant in st["keys"]:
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
	screen.textures = page_texture
	screen.mount(self)


## The set stood: its screen drawn on its thing's face through the browsing engine's glass ([method ScreenBrowsing.glass_on]),
## as bright as its `glow`.
func stood(on: Dictionary) -> void:
	var made: Dictionary = on.get("generated", {})
	_home = made.get("tablet_home", Transform3D())
	_drawn = made.get("tablet_drawn", _home)
	_route = made.get("tablet_route", Vector3.ZERO)
	_secs = made.get("tablet_secs", _secs)
	forget()
	_desk_root = made.get("desk_root")
	_held_at = made.get("tablet_held", Callable())
	var rig: Variant = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	_stood = rig is Object
	screen.glow = float(setting("glow"))
	screen.glass_on(rig as Object if rig is Object else null, String(setting("face")))


## The spoken words read off a page as they are said, `{spoken word: true}` ([method SpinePart.captioned]): never captioned.
func shown_words() -> Dictionary:
	_p()
	var out := {}
	var view := ScreenBrowsing.view(0)
	for i in _acts.size():
		var a: Dictionary = _acts[i]
		if String(a["kind"]) != "page" or int(a["page"]) < 0:
			continue
		for pair: Variant in page_follow(i, view, 1.0e9)["lit"]:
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
## a search engine's address), then any `nav: Forums | Members | Rules` (the site's menu, [WebScript]'s `nav`), the rest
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
		m.posted[WebScript.url_key(String((m.pages[m.on_page] as Dictionary)["url"]))] = true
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
	if WordMatch.find_run(c.spoken, words) < 0:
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
	tablet_at(t)
	_held = lift(t).x > 0.0
	screen.show(_face)
	if _face_on > 0.0 and live_at(t):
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


## The fences a script's page is written in ([method ScriptGrammar.blocks]).
const FENCES := {"page": "fence_page"}


## A page fence's [param lines] as one block, `{kind: page, text}`.
static func fence_page(lines: PackedStringArray, _classify: Callable) -> Array:
	return [{"kind": "page", "text": "\n".join(lines)}]


## In a page fence, on a line of its own: the room's words the page is brought to that place for. Group 1 the words.
const SAID := "(?m)^[ \\t]*<!--\\s*said\\s*:\\s*([^>]*?)\\s*-->[ \\t]*$"


## The tablet's browsing, worked out by the tablet format's own walk: the page fences of [param all], and each `back` and `new
## tab` while the tablet is up, written out in order as a tablet chapter's marks and read by [WebScript] - the document
## returned (`pages`, `words`, `actions`; a page's player a picture named [constant PLAYER]). Each of those blocks is
## given its `step`: the action that walk made of it (`kind` a link tapped, an address typed, a search - in the page's box unless
## `bar` - or a back; `page`, `tab`, `behind`, `again`), and none where it made nothing of it.
static func browsing(all: Array) -> Dictionary:
	var src := PackedStringArray()
	var made: Array = []                  # the block behind each mark written, in order
	var up := false
	for b: Variant in all:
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
	var doc := WebScript.parse("\n".join(src))
	for a: Variant in doc["actions"]:
		var act: Dictionary = a
		var m := int(act.get("mark", -1))
		if m >= 0 and m < made.size() and String(act["kind"]) != "open":
			(made[m] as Dictionary)["step"] = act
	return doc


## The places a page ([param text], the tablet format's markdown) is brought to for words said while it is up: each
## `<!-- said: words -->` on it, `{words (as the voice says them), before (how many of the page's words are written above
## the mark, as [WebScript] counts them)}`.
static func said_in(text: String) -> Array:
	var out: Array = []
	for m in ScriptWalk.rx(SAID).search_all(text):
		var above := ScriptWalk.rx(SAID).sub(text.substr(0, m.get_start()), "", true)
		out.append({"words": ScriptWalk.words_of(m.get_string(1)),
			"before": (WebScript.parse("<!-- url: page.example -->\n\n" + above)["words"] as Array).size()})
	return out


## Before the walk ([method ScriptWalk.read]): the note's pages as a tablet reads them ([method browsing]).
static func walk_begin(c: ScriptWalk) -> void:
	(c.of("tablet") as Marks).tablet = browsing(c.all)


## The walk done: a tablet left up is said so, and a page that takes a reply has its message box each time it comes up.
static func walked(c: ScriptWalk) -> void:
	var m := c.of("tablet") as Marks
	if m.tablet_up:
		c.warnings.append("tablet: still up at the end (<!-- /tablet --> puts it down)")
	for pg: Variant in m.tablet.get("pages", []):
		if m.posted.has(WebScript.url_key(String((pg as Dictionary)["url"]))):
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
	for a: Variant in parsed.get("actions", []):
		if String((a as Dictionary)["kind"]) in ["tablet", "page"]:
			return {"tablet": true}
	return {}
