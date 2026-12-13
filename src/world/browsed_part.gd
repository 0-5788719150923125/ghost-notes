extends FormatPart
class_name BrowsedPart

## BrowsedPart - a screen picked up and browsed over show time ([Browsed], data/browsed/; [ScreenBrowsing] draws it): woken as it
## is taken up (`tablet` acts, `up`), each `page` act a page of its pages ([WebScript]) reached by a link tapped, an address typed
## into the bar, a search into the page's own box, the back arrow or a new tab - then scrolled to what the room says off it (the
## sentences read whole lit as they are said) or eased down it; a reply typed into its message box (`post`) as it is said and
## sent; a live page's sound tapped on round what is heard through it; laid down lit until it locks itself, and playing live into
## its player once a `live` act on it has begun. How the hand browses and what it is heard doing are its row. A pure function of
## show time, the format's acts ([method Format.act_plan]) and the words heard ([method Format.words_followed]). The format hands
## it its pages and the words said ([method took]); what else it needs it asks through the format ([method Format.asked]: the
## clock's `count_at`, a page picture's `picture` and the `live_texture`, the eye's `arrival_at` it, a moment `on_reading` after a
## mid-way start, when a reply is `sent_at`); it says what its screen shows ([method tablet_at]) and how far it is lifted ([method
## lift]).
##
## Test: tests/world/browsed_unit.gd (a library's catalog), tests/legacy/bespoke/dispatch_check.gd (a desk's tablet),
## tests/world/screen_browsing_unit.gd (the screen).

const FIELDS := {
	"browsed": {"label": "Browsed", "type": "ref", "to": "browsed", "default": "tablet",
		"blurb": "How its hand browses it and what it is heard doing (data/browsed/)."},
	"glow": {"label": "Glow", "type": "number", "default": 0.6,
		"blurb": "How bright its screen glows lit (1.15 in a lighter room): a page read in the dark keeps its words' color, never blown out."},
	"face": {"label": "Face", "type": "key", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"leave": {"label": "Leaving", "type": "seconds", "default": 1.0,
		"blurb": "How far into laying it down the eye leaves the tablet (seconds at speed 1)."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "tablet",
		"blurb": "What its thing plays in the set: where it is heard from ([method Format.where])."},
	"held": {"label": "Held", "type": "vec3", "default": [0.0, -0.05, -0.24],
		"blurb": "Where the tablet in the hand is heard, in the eye's frame (meters)."},
}
## A finger goes to a message box this long before its words, and to its Send this long before it is sent (s).
const TAPPED := 0.6
const PRESSED := 0.15

## The screen browsed ([ScreenBrowsing]): it wakes to the browser on a blank tab, its pages ending where their writing does.
var screen := ScreenBrowsing.new()
var browsed := Browsed.of(String(FIELDS["browsed"]["default"]))
var _doc := {}                   # its pages as they are read ([WebScript])
var _pages := {}                 # ...a page's index -> its words and links on the screen ([method page_on])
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
## heard through the tablet ([param heard]: `{band, from, to}`), for show number [param seed]: every page made again as it is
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
	screen.touch = browsed.touch
	screen.frame = browsed.frame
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


## The acts as a frame reads them ([method _index]): each one's kind and the word it comes before, whether a tablet act picks it
## up, a live act is on the tablet, a page act's page, how it is reached (its address typed into the bar or not, the link's
## address, where back resumes), its tab and how many pages are behind it, whether places are marked on it for what is said; a
## reply's page, text and words.
enum Act { OTHER, TABLET, PAGE, POST, LIVE }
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
var _ix_places: Array[Array] = []
var _ix_after := PackedInt32Array()
var _ix_from := PackedInt32Array()
var _ix_to := PackedInt32Array()
var _times_held := {}                     # a page act -> when it does each thing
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
	_ix_page.resize(_ix_n)
	_ix_text.resize(_ix_n)
	_ix_url.resize(_ix_n)
	_ix_resume.resize(_ix_n)
	_ix_tab.resize(_ix_n)
	_ix_behind.resize(_ix_n)
	_ix_places.resize(_ix_n)
	_ix_after.resize(_ix_n)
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
		_ix_how[i] = int(Browsed.HOWS.get(String(a["how"]), Browsed.How.OTHER)) if kind == Act.PAGE else Browsed.How.OTHER
		_ix_after[i] = int(a.get("after", 0))
		_ix_page[i] = int(a["page"]) if kind == Act.PAGE else (int(a.get("page", -1)) if kind == Act.POST else -1)
		_ix_text[i] = String(a.get("text", "")) if kind == Act.PAGE or kind == Act.POST else ""
		_ix_bar[i] = 1 if kind == Act.PAGE and bool(a.get("bar", false)) else 0
		_ix_url[i] = String(a.get("url", "")) if kind == Act.PAGE else ""
		_ix_resume[i] = int(a.get("resume", -1)) if kind == Act.PAGE else -1
		_ix_tab[i] = int(a.get("tab", 0)) if kind == Act.PAGE else 0
		_ix_behind[i] = int(a.get("behind", 0)) if kind == Act.PAGE else 0
		_ix_places[i] = a.get("said", []) if kind == Act.PAGE else []
		_ix_from[i] = int(a["from"]) if kind == Act.POST else 0
		_ix_to[i] = int(a["to"]) if kind == Act.POST else 0


func settings_changed() -> void:
	_role = null


func _sent_at(k: int) -> float:
	return float(format.asked("sent_at", [k], INF))


func _on_reading(i: int, x: float) -> float:
	return float(format.asked("on_reading", [i, x], x))


func _word_t0(si: int) -> float:
	return INF if si < 0 or si >= _said0.size() or _said0[si] == ReadingFollower.NO_TIME else _said0[si]


func _word_t1(si: int) -> float:
	return INF if si < 0 or si >= _said1.size() or _said1[si] == ReadingFollower.NO_TIME else _said1[si]


## Page [param pi] set for its screen ([method ScreenBrowsing.page]), made the first time it is asked.
func page_on(pi: int) -> Browsed.Page:
	_p()
	if not _pages.has(pi):
		_pages[pi] = Browsed.Page.of(screen.page(pi), _doc, pi)
	return _pages[pi]


## When page action [param i] does each thing, in show time, worked out once for the acts as placed.
func page_times(i: int) -> Browsed.Moments:
	_p()
	if not _times_held.has(i):
		_times_held[i] = browsed.moments(_ix_how[i] as Browsed.How, _ix_text[i], _ix_bar[i] == 1, _t0[i], _sp[i])
	return _times_held[i]


## The page action before [param i] (-1 for none): what is up on the tablet as it begins.
func _page_before(i: int) -> int:
	for k in range(i - 1, -1, -1):
		if _ix_kind[k] == Act.PAGE:
			return k
	return -1


## The page of page action [param i] scrolled at [param t] (px down it): still while it is first looked at, where it came up
## ([method _page_base]), and never looked at before the camera is on the tablet ([method _tablet_seen]); then to each word said
## on it as it is said, and to its message box for a reply typed into it ([method page_follow]); with none, eased down the page
## over the time it is up ([method Browsed.scrolled]); and, as the hand reaches for what the next act taps on it, that brought
## into view ([method _reach_scroll]). Each a move of the browsing engine's ([method ScreenBrowsing.move]).
func _page_scroll(i: int, t: float) -> float:
	_p()
	var pg := page_on(_ix_page[i])
	if pg.page == null or _t0[i] == INF:
		return 0.0
	var view := ScreenBrowsing.view(0)
	var most := maxf(pg.page.height - view, 0.0)
	var start := maxf(page_times(i).shown, _tablet_seen(i)) + browsed.stilled(_ix_how[i] as Browsed.How) / _sp[i]
	var marks: Array = page_follow(i, view, most).marks if t > start else []
	var moves := browsed.scrolled(t, minf(_page_base(i), most), most, start, _page_end(i),
		not marks.is_empty() or not _ix_places[i].is_empty(), marks)
	var k := _page_after(i)
	if k >= 0 and _t0[k] < INF and t > _t0[k]:
		var want := _reach_scroll(i, k)
		if want >= 0.0:
			ScreenBrowsing.move(moves, _t0[k], want, maxf(page_times(k).tap - _t0[k] - 0.2, 0.1))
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
		if _ix_kind[i] == Act.PAGE and _t0[i] < INF and page_times(i).shown <= t:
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
		Browsed.How.BACK:
			var j := _ix_resume[i]
			return _page_left(j) if j >= 0 else 0.0
		Browsed.How.AGAIN:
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
	var bp := page_on(_ix_page[j]) if j >= 0 else null
	if bp == null or bp.page == null:
		return Rect2()
	match _ix_how[k]:
		Browsed.How.TAP:
			return bp.page.word_rect.get(_reach_word(j, k), Rect2())
		Browsed.How.SEARCH:
			return Rect2() if _ix_bar[k] == 1 else bp.page.search_rect
	return Rect2()


## The link page action [param k] taps on the page of [param j], the one up before it: its first word (-1 for none).
func _reach_word(j: int, k: int) -> int:
	var bp := page_on(_ix_page[j]) if j >= 0 else null
	if bp == null or bp.page == null:
		return -1
	return bp.link_word(_ix_url[k])


## Where the page of page action [param j] is brought to for what page action [param k] reaches on it ([method
## _reach_rect]; -1 for nothing, [method Browsed.reached]).
func _reach_scroll(j: int, k: int) -> float:
	_p()
	var r := _reach_rect(j, k)
	if r.size == Vector2.ZERO:
		return -1.0
	var view := ScreenBrowsing.view(0)
	var most := maxf(page_on(_ix_page[j]).page.height - view, 0.0)
	var at := _page_scroll(j, _t0[k])
	# a box is typed into over the keyboard: it is kept in the part of the view the keyboard leaves
	return browsed.reached(r, at, view, most, _ix_how[k] != Browsed.How.TAP)


## When page action [param i] is no longer up: the next page, or the tablet put down (INF until placed).
func _page_end(i: int) -> float:
	_p()
	for k in range(i + 1, _acts.size()):
		if _ix_kind[k] == Act.PAGE or (_ix_kind[k] == Act.TABLET and _ix_up[k] == 0):
			return _t0[k]
	return INF


## How page action [param i] goes to what is said while it is up ([method Browsed.follow]), in a view [param view] high, [param
## most] the furthest down; kept once every word on it has been heard.
func page_follow(i: int, view: float, most: float) -> Browsed.Follow:
	_p()
	if _follow.has(i):
		return _follow[i]
	var said := Browsed.Said.new()
	said.words = _spoken
	said.starts = _said0
	said.from = _ix_after[i]
	said.end = _spoken_n
	said.places = _ix_places[i]
	for k in range(i + 1, _acts.size()):
		if _ix_kind[k] == Act.PAGE or (_ix_kind[k] == Act.TABLET and _ix_up[k] == 0):
			said.end = _ix_after[k]
			break
		if _ix_kind[k] == Act.POST:
			said.typed.append(Vector2i(_ix_from[k], _ix_to[k]))
			said.typed_at.append(_t0[k])
	var out := browsed.follow(page_on(_ix_page[i]), said, view, most)
	if out.whole:
		_follow[i] = out
	return out


## The words of page action [param i] read off it by [param t], lit as they are drawn ([method
## WebPage.draw]), or null with none read.
func _page_lit(i: int, t: float) -> LitWords:
	_p()
	var view := ScreenBrowsing.view(0)
	var out := LitWords.new()
	out.now = t
	for pair: Variant in page_follow(i, view, 1.0e9).lit:
		var wi := int((pair as Array)[0])
		var si := int((pair as Array)[1])
		var t0 := _word_t0(si)
		var t1 := _word_t1(si)
		if t0 == INF or t0 > t or t - t1 > BookKit.TRAIL_OVER:
			continue
		if t < t1:
			out.front = wi
			out.span = Vector2(t0, t1)
			out.frac = clampf((t - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
		else:
			out.said[wi] = Vector2(t0, t1)
	return screen.lit(out) if out.any() else null


## The face the tablet's screen shows at [param t], the browsing engine's state ([method ScreenBrowsing.state_at]) replayed from
## the acts as its steps ([method _steps]): dark until it is woken, on the blank tab it wakes to; the page up, or the one before
## it while the hand reaches the next; scrolled ([method _page_scroll]); its words read off it lit; the world's time. Nothing on
## while it is dark.
func tablet_at(t: float) -> ScreenBrowsing.State:
	_p()
	var face := screen.state_at(_steps(), t, 0, _scroll_up)
	_face_on = face.on
	if _face_on <= 0.0:
		_face = ScreenBrowsing.State.new()
		return _face
	var told := int(format.asked("count_at", [t], -1))
	face.minutes = told if told >= 0 else browsed.clock
	face.battery = browsed.battery - t / browsed.battery_each
	var up := _up_at(t)
	if up >= 0:
		face.lit = _page_lit(up, t)
	_face = face
	return face


var _face := ScreenBrowsing.State.new()   # the face last worked out ([method tablet_at]), and how lit it is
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
	var pt := page_times(i)
	step.merge({"page": _ix_page[i], "tab": _ix_tab[i], "behind": _ix_behind[i], "show": pt.shown,
		"load": Vector2(pt.load, pt.shown)})
	var from := _ix_page[before] if before >= 0 else -1
	match _ix_how[i]:
		Browsed.How.TAP:
			var wi := _reach_word(before, i)
			if wi >= 0:
				step["taps"] = [{"t": pt.tap, "at": "link", "from": from, "word": wi}]
		Browsed.How.BACK:
			step["taps"] = [{"t": pt.tap, "at": "back"}]
		Browsed.How.TAB:
			step["taps"] = [{"t": pt.tap, "at": "plus"}]
			step["adds"] = pt.load
			step["adds_page"] = -1
		Browsed.How.TYPE, Browsed.How.SEARCH:
			var bar := _ix_bar[i] == 1
			if not bar:
				step["taps"] = [{"t": pt.tap, "at": "search", "from": from}]
			step.merge({"field": "bar" if bar else "search", "text": _ix_text[i], "edit": pt.edit, "keys": pt.keys,
				"go": pt.load})


## Reply action [param i] as a step into [param step]: its page's message box tapped, its words typed as they are said, its Send
## pressed. False for a page that takes no reply.
func _post_step(step: Dictionary, i: int) -> bool:
	var pg := page_on(_ix_page[i])
	if pg.page == null or pg.page.reply_rect.size == Vector2.ZERO:
		return false
	var tapped := _t0[i] + (browsed.post - TAPPED) / _sp[i]
	var sent := _sent_at(i)
	var taps: Array = [{"t": tapped, "at": "reply"}]
	if sent < INF:
		taps.append({"t": sent - PRESSED, "at": "send"})
	step.merge({"taps": taps, "field": "reply", "text": _ix_text[i], "edit": tapped,
		"keys": _chars.get(i, PackedFloat32Array()), "go": sent})
	return true


## The sound of page action [param i]'s page, a live page's: tapped on `sound_lead` before each run of words heard
## through the tablet while it is up, and off `sound_tail` after it, a step each.
func _sound_steps(i: int) -> Array:
	var pg := page_on(_ix_page[i])
	if pg.page == null or pg.page.sound_rect.size == Vector2.ZERO:
		return []
	var from := _t0[i]
	var to := _page_end(i)
	var out: Array = []
	for r: Dictionary in _heard:
		if String(r["band"]) != "tablet":
			continue
		var on := _word_t0(int(r["from"])) - browsed.sound_lead
		var off := _word_t1(int(r["to"]) - 1) + browsed.sound_tail
		if on == INF or on < from or on >= to:
			continue
		var taps: Array = [{"t": on, "at": "sound"}]
		if off < INF:
			taps.append({"t": off, "at": "sound"})
		out.append({"t0": on, "sound": Vector2(on, off), "taps": taps})
	return out


## When the tablet put down by action [param i] lies where it was again - where that falls on the reading, for one put down
## before a mid-way start (the format's `on_reading`).
func _laid_at(i: int) -> float:
	return _on_reading(i, _t0[i] + time_of(i))


## How long tablet action [param i] takes to pick the tablet up or lay it down (s): as the script times it, or the slide and the
## least the carry takes there where that is longer (its generator's `tablet_secs`).
func time_of(i: int) -> float:
	_p()
	var base := browsed.up if _ix_up[i] == 1 else browsed.down
	return maxf(base / _sp[i], _secs.x + _secs.y)


## How far the tablet is on its way at [param t]: `(lift, slide)` - 0 lying in its place to 1 in the hand, and the share of the
## way under way it spends slid out from its place ([method work_acts]).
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


## Is the world playing live into its player at [param t]: a `live: tablet` begun, and the tablet's screen not gone dark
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


## What it is heard doing, as sounds of the format's plan (its row's `heard`): lifted as the hand takes it and laid down again,
## where its thing lies; a page's keys and taps, a reply's tap, keys and sending, in the hand (`held`).
func sounds() -> Array:
	_p()
	var at := format.where(String(setting("role"))) if format != null else Vector3.ZERO
	var near := format.before_eye(vec3("held")) if format != null else Vector3.ZERO
	var out: Array = []
	for i in _acts.size():
		var t := _t0[i]
		if t == INF:
			continue
		match _ix_kind[i]:
			Act.TABLET:
				if _ix_up[i] == 1:
					_heard_as(out, "lifted", t + 0.15, at)
				else:
					_heard_as(out, "laid", t + (browsed.down - 0.1) / _sp[i], at)
			Act.PAGE:
				var pt := page_times(i)
				for k in pt.keys:
					_heard_as(out, "key", k, near)
				if pt.tap < INF:
					_heard_as(out, "tap", pt.tap, near)
			Act.POST:
				var times: PackedFloat32Array = _chars.get(i, PackedFloat32Array())
				_heard_as(out, "tap", t + (browsed.post - TAPPED) / _sp[i], near)
				for c in times.size():
					if times[c] == INF:
						break
					if _ix_text[i][c] != " ":
						_heard_as(out, "key", times[c], near)
				var sent := _sent_at(i)
				if sent < INF:
					_heard_as(out, "sent", sent - PRESSED, near)
	return out


## [param doing] at [param t] laid on [param out] as its row says it is heard.
func _heard_as(out: Array, doing: String, t: float, at: Vector3) -> void:
	if browsed.heard.has(doing):
		var told := {"t": t, "at": at}
		told.merge(browsed.heard[doing])
		out.append(told)


## Act [param i]'s [param look] as this part works it out ([method AttentionPart.looks_for]): picked up, it is read until it is
## being laid down.
func look_timed(i: int, look: Dictionary) -> void:
	var plan := format.held_plan()
	var a: Dictionary = plan.acts[i]
	if String(a["kind"]) != "tablet":
		return
	look["t1"] = INF
	for k in range(i + 1, plan.acts.size()):
		var b: Dictionary = plan.acts[k]
		if String(b["kind"]) == "tablet" and not bool(b["up"]):
			if plan.t0[k] < INF:
				look["t1"] = plan.t0[k] + float(setting("leave")) / plan.sp[k]
			return


## Each reply typed into a page's message box, each key's moment ([method Browsed.said_keys]).
func keys(_was: Dictionary) -> Dictionary:
	_p()
	var out := {}
	for i in _acts.size():
		if _ix_kind[i] != Act.POST:
			continue
		var spans: Array = (_acts[i] as Dictionary)["spans"]
		var starts := PackedFloat32Array()
		var ends := PackedFloat32Array()
		for k in spans.size():
			starts.append(_word_t0(_ix_from[i] + k))
			ends.append(_word_t1(_ix_from[i] + k))
		out[i] = browsed.said_keys(_ix_text[i], spans if _t0[i] < INF else [], _t0[i], starts, ends)
	return out


func mount(_st: SubViewport) -> void:
	browsed = Browsed.of(String(setting("browsed")))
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
		for pair: Variant in page_follow(i, view, 1.0e9).lit:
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
## `reply:`'s word for the page up on it ([member ScriptWalk.answers]).
const TABLET_REPLY := "tablet"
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
## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var browsed: Browsed  # how it is browsed, for how long its acts take
	var tablet_up: bool = false  # the tablet held up
	var pages: Array = []  # the tablet's pages, in order: {url, search, text}
	var on_page: int = -1  # the page up on the tablet (-1 a blank tab)
	var tabs: Array = [-1]  # the page up in each of the tablet's tabs
	var shown_by: Dictionary = {}  # a page -> the action that last had it up
	var posted: Dictionary = {}  # the addresses whose page takes a reply
	var tablet := {}  # the tablet's pages as the tablet format reads them, each block given its step
	var posting := false  # the paragraph said now is posted to the page up


static func walk_state(c: ScriptWalk) -> Marks:
	var m := Marks.new()
	var told: Dictionary = Schema.filled(c.part_settings.get("tablet", {}), {"type": "record", "fields": FIELDS})
	m.browsed = Browsed.of(String(told["browsed"]))
	c.answers[TABLET_REPLY] = func() -> String: return "" if m.tablet_up and m.on_page >= 0 else "tablet with no page up on it"
	return m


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
			"to": c.spoken.size() + wn, "spans": ScriptWalk.typed_spans(shown)}, m.browsed.post, m.browsed.post)
		m.posted[WebScript.url_key(String((m.pages[m.on_page] as Dictionary)["url"]))] = true
		c.reply_to = ""


## Said and typed, a post is sent: the voice waits for that before anything else happens on the page.
static func after_said(c: ScriptWalk, _who: String, _heard_as: String, _text: String) -> void:
	var m := c.of("tablet") as Marks
	if m.posting:
		c.act(c.spoken.size(), {"kind": "sent"}, m.browsed.sent, m.browsed.sent)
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
	var rest := m.browsed.rest(Browsed.HOWS[how] as Browsed.How, entered, bar)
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
	c.act(at, {"kind": "tablet", "up": true}, m.browsed.up, m.browsed.up)

## The `/tablet` mark ([ScriptWalk]).
static func mark_end_tablet(c: ScriptWalk, _blk: Dictionary, _verb: String, _arg: String, at: int) -> void:
	var m := c.of("tablet") as Marks
	if not m.tablet_up:
		c.warnings.append("/tablet: it is not up")
		return
	m.tablet_up = false
	c.act(at, {"kind": "tablet", "up": false}, m.browsed.down, m.browsed.down)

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
			"resume": resume}, m.browsed.again, m.browsed.again)
		m.on_page = p
	else:
		m.tabs[tab] = -1
		c.act(at,
			{"kind": "page", "page": -1, "url": "", "how": "tab", "text": "", "bar": true,
			"tab": tab, "tabs": m.tabs.duplicate(), "behind": 0}, m.browsed.tab, m.browsed.tab)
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


var _home := Transform3D()            # where it lies, where it is slid out to first, and the bend of its carry
var _drawn := Transform3D()
var _route := Vector3.ZERO
var _desk_root: Node3D = null         # what its ways are in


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
				# what browses is the script's marks, never a line of a page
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
	for act: Dictionary in doc["actions"]:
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


## What a read script [param parsed] asks the set to build for this part ([method ScriptWalk.wants_of]): a tablet where the note's
## own block [param block] names one, or the script picks it up or reads a page off it.
static func wants(_settings: Dictionary, parsed: Dictionary, block: Dictionary) -> Dictionary:
	if block.has("tablet"):
		return {"tablet": true}
	for a: Variant in parsed.get("actions", []):
		if String((a as Dictionary)["kind"]) in ["tablet", "page"]:
			return {"tablet": true}
	return {}
