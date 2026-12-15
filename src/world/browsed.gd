extends RefCounted
class_name Browsed

## Browsed - a screen browsed by a hand while a voice talks about what is on it, as a row ([constant SCHEMA], data/plays/): when
## the hand does each thing to reach a page ([method moments]), how long the voice waits for it ([method rest]), and how the page
## then goes to what is said ([method follow]: a word found on it brought into view, a sentence read whole lit), or is skimmed
## with nothing said on it ([method scrolled]). A tablet in a lap, a kiosk, a library's catalog. [ScreenBrowsing] draws it.
##
## Pure. Test: tests/world/browsed_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"play": {"type": "key", "default": "", "blurb": "Which play it is."},
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What is browsed and how, in a sentence."},
	"up": {"type": "seconds", "default": 1.2, "blurb": "Picked up, its screen woken..."},
	"down": {"type": "seconds", "default": 1.8, "blurb": "...and laid back down."},
	"key": {"type": "seconds", "default": 0.11, "blurb": "Each key of an address typed into the bar."},
	"go": {"type": "seconds", "default": 0.6, "blurb": "A page loading."},
	"tap": {"type": "seconds", "default": 1.4, "blurb": "A link looked at before it is tapped."},
	"look": {"type": "seconds", "default": 2.5, "blurb": "A page come up looked at before anything else..."},
	"again": {"type": "seconds", "default": 1.0, "blurb": "...one come back to, or loaded again."},
	"box": {"type": "seconds", "default": 1.2, "blurb": "A search box found on a page and tapped..."},
	"hand": {"type": "seconds", "default": 0.4, "blurb": "...the hand over the keys..."},
	"enter": {"type": "seconds", "default": 0.7, "blurb": "...and what is typed looked over before it is entered."},
	"tab": {"type": "seconds", "default": 1.2, "blurb": "A new tab's plus tapped and the blank tab looked at."},
	"post": {"type": "seconds", "default": 1.8, "blurb": "A message box found and tapped before its words..."},
	"sent": {"type": "seconds", "default": 1.3, "blurb": "...and after them its Send pressed and the box seen empty."},
	"typist": {"type": "ref", "to": "typists", "default": "clerk",
		"blurb": "The hand a message said as it is typed is keyed by."},
	"ease": {"type": "seconds", "default": 0.9, "blurb": "The page brought to what is said, over this long..."},
	"keep": {"type": "fraction", "default": 0.32, "blurb": "...which is kept this far down the view."},
	"glide": {"type": "number", "min": 0.0, "max": 4000.0, "default": 36.0,
		"blurb": "With nothing said on it, down the page over the time it is up, no faster than this (px a second)..."},
	"glide_least": {"type": "seconds", "default": 2.0, "blurb": "...staying where it is if it is left sooner..."},
	"drift": {"type": "number", "min": 1.0, "max": 4000.0, "default": 18.0,
		"blurb": "...and this fast while how long it is up is not known (px a second)."},
	"tap_keep": {"type": "fraction", "default": 0.4, "blurb": "What the finger goes to is brought this far down the view..."},
	"box_keep": {"type": "fraction", "default": 0.3, "blurb": "...a message box this far, the keyboard rising under it..."},
	"margin": {"type": "fraction", "default": 0.06, "blurb": "...unless it is in view already, this far from its edges."},
	"sound_lead": {"type": "seconds", "default": 0.45,
		"blurb": "A live page's sound is tapped on this long before it is heard..."},
	"sound_tail": {"type": "seconds", "default": 0.5, "blurb": "...and off this long after."},
	"touch": {"type": "number", "min": 0.0, "max": 4.0, "default": 0.45, "blurb": "How bold the finger's mark is on it."},
	"frame": {"type": "seconds", "default": 0.05, "blurb": "How often its screen's clock moves."},
	"battery": {"type": "number", "min": 0.0, "max": 100.0, "default": 64.0, "blurb": "Its battery as the show begins..."},
	"battery_each": {"type": "seconds", "default": 600.0, "max": 36000.0, "blurb": "...and how long each percent of it lasts."},
	"clock": {"type": "whole", "default": 1320,
		"blurb": "The time it says where nothing in the world tells it one (minutes into the day)."},
	"send": {"type": "seconds", "default": 0.7, "blurb": "From a message's last key to its being sent."},
	"glow": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.6,
		"blurb": "How bright its screen glows lit (1.15 in a lighter room): a page read in the dark keeps its words' color, never blown out."},
	"on": {"type": "key", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"leave": {"type": "seconds", "default": 1.0, "blurb": "How far into laying it down the eye leaves it (at speed 1)."},
	"held": {"type": "vec3", "default": [0.0, -0.05, -0.24],
		"blurb": "Where it is heard in the hand, in the eye's frame (meters)."},
	"heard": {"type": "map", "of": {"type": "map"}, "default": {},
		"blurb": "What it is heard doing, a sound of the format's plan each, `{what: ...}` or `{kind: ...}`: `lifted`, `laid`, `key`, `tap`, `sent`. One it does not name is silent."}}}

## How a page is reached: a link on the page up tapped, the page loaded again, back, a new tab, an address typed into the bar, a
## search.
enum How { OTHER, TAP, AGAIN, BACK, TAB, TYPE, SEARCH }
const HOWS := {"tap": How.TAP, "again": How.AGAIN, "back": How.BACK, "tab": How.TAB, "type": How.TYPE, "search": How.SEARCH}


## When a hand does each thing to reach a page, in show time: each key typed in the bar or the page's own box; the finger down on
## a link, a search box, the back arrow, the new tab's plus (INF for none); the bar or box taken and the keyboard rising (INF
## where nothing is typed); what was typed entered, the page loading from; how long it loads; up from.
class Moments extends RefCounted:
	var keys := PackedFloat32Array()
	var tap := INF
	var edit := INF
	var load := 0.0
	var go := 0.0
	var shown := 0.0


## A page as a screen sets it: the page laid out (null for no such page), its words in reading order with how far down each is
## (`[norm, y, word]`), its links (url key -> its first word), every word written on it, drawn or not, and its words as what is
## said is looked for among them.
class Page extends RefCounted:
	var page: WebPage = null
	var words: Array = []
	var links := {}
	var own := PackedInt32Array()
	var text := Quoted.Text.new()


	## Page [param pi] of [param doc] ([WebScript]) laid out as [param laid].
	static func of(laid: WebPage, doc: Dictionary, pi: int) -> Page:
		var out := Page.new()
		if laid == null:
			return out
		var all: Array = doc["words"]
		var keys := laid.word_rect.keys()
		keys.sort()
		for wi: Variant in keys:
			var w: Dictionary = all[int(wi)]
			out.words.append([String(w["norm"]), (laid.word_rect[wi] as Rect2).position.y, int(wi)])
			var link := String(w.get("link", ""))
			if not link.is_empty() and not out.links.has(WebScript.url_key(link)):
				out.links[WebScript.url_key(link)] = int(wi)
		for wi in all.size():
			if int((all[wi] as Dictionary)["page"]) == pi:
				out.own.append(wi)
		out.page = laid
		out.text = Quoted.Text.of(all, PackedInt32Array(out.words.map(func(w: Array) -> int: return int(w[2]))))
		return out


	## The first word of its link to [param url] (-1 for none).
	func link_word(url: String) -> int:
		return int(links.get(WebScript.url_key(url), -1))


## What is said while a page is up: the script's words, the first and one past the last of them (its run), when each begins as
## far as it is heard ([member ReadingFollower.said0]); the runs of them typed into the page and when each is begun; and the
## places the script marks on the page (`{words, before}`: the words it is brought there for, how many of its own are above).
class Said extends RefCounted:
	var words := PackedStringArray()
	var from := 0
	var end := 0
	var starts := PackedFloat32Array()
	var typed: Array[Vector2i] = []
	var typed_at := PackedFloat32Array()
	var places: Array = []

	func start(si: int) -> float:
		return INF if si < 0 or si >= starts.size() or starts[si] == ReadingFollower.NO_TIME else starts[si]


## How a page goes to what is said: where it is brought and when (`[when, to]`), the words lit (`[page word, spoken word]`), and
## whether every word of it has been heard.
class Follow extends RefCounted:
	var marks: Array = []
	var lit: Array = []
	var whole := false


var typist: Typist
var up := 0.0
var down := 0.0
var key := 0.0
var go := 0.0
var tap := 0.0
var look := 0.0
var again := 0.0
var box := 0.0
var hand := 0.0
var enter := 0.0
var tab := 0.0
var post := 0.0
var sent := 0.0
var ease := 0.0
var keep := 0.0
var glide := 0.0
var glide_least := 0.0
var drift := 1.0
var tap_keep := 0.0
var box_keep := 0.0
var margin := 0.0
var sound_lead := 0.0
var sound_tail := 0.0
var touch := 0.0
var frame := 0.0
var battery := 0.0
var battery_each := 1.0
var clock := 0
var send := 0.0
var glow := 0.0
var on := ""
var leave := 0.0
var held := Vector3.ZERO
var heard := {}

static var _made := {}
static var _guard := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var fields: Dictionary = SCHEMA["fields"]
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	for k: String in fields:
		match String((fields[k] as Dictionary)["type"]):
			"seconds", "number", "fraction":
				set(k, float(row[k]))
			"whole":
				set(k, int(row[k]))
	typist = Typist.of(String(row["typist"]))
	heard = row["heard"]
	on = String(row["on"])
	held = FormatPart.as_vec3(row["held"])


## What is browsed as [param named] (data/plays/), read once.
static func of(named: String) -> Browsed:
	_guard.lock()
	var out: Browsed = _made.get(named)
	if out == null:
		out = Browsed.new(Data.read("plays", named))
		_made[named] = out
	_guard.unlock()
	return out


## When the hand does each thing to reach a page [param how], begun at [param t] at speed [param sp]: [param typed] what it types,
## into the address bar ([param bar]) or the page's own box.
func moments(how: How, typed: String, bar: bool, t: float, sp: float) -> Moments:
	var out := Moments.new()
	out.load = t
	out.go = go / sp
	match how:
		How.TAP:
			out.tap = t + (tap - 0.25) / sp
			out.load = t + tap / sp
		How.AGAIN:
			out.go = again * 0.7 / sp
		How.BACK:
			out.tap = t + 0.3 / sp
			out.load = t + 0.45 / sp
			out.go = 0.1 / sp
		How.TAB:
			out.tap = t + 0.35 / sp
			out.load = t + 0.6 / sp
			out.go = 0.0
		_:
			if bar:
				out.edit = t
				for k in typed.length():
					out.keys.append(t + (0.3 + key * float(k)) / sp)
				out.load = t + (0.4 + key * float(typed.length())) / sp
			else:
				# into the page's own box: found and tapped, then typed as a browsing hand types
				out.tap = t + (box - 0.3) / sp
				out.edit = t + box / sp
				var at := WebScript.char_times(typed)
				for k in typed.length():
					out.keys.append(out.edit + (hand + at[k]) / sp)
				out.load = out.edit + (box_typing(typed) + enter) / sp
	out.shown = out.load + out.go
	return out


## How long [param typed] takes to type into a page's own box: the hand over the keys, then each letter.
func box_typing(typed: String) -> float:
	return hand + float(WebScript.char_times(typed)[typed.length()])


## How long the voice waits for a page reached [param how], [param typed] into the address bar ([param bar]) or the page's own
## box.
func rest(how: How, typed: String, bar: bool) -> float:
	match how:
		How.AGAIN, How.BACK:
			return again
		How.TAB:
			return tab
		How.TAP:
			return tap + go + look
	if bar:
		return go + look + key * float(typed.length())
	return box + box_typing(typed) + enter + go + look


## How long a page reached [param how] is looked at, still, before it is scrolled.
func stilled(how: How) -> float:
	return look if how == How.TYPE or how == How.TAP or how == How.SEARCH else again * 0.5


## How page [param on] goes to what is said while it is up ([param said]), in a view [param view] high, [param most] the furthest
## down: each word found on it ([Quoted]) kept `keep` down the view, and the sentences read whole off it lit. A message typed
## into it brings its box `box_keep` down, its words never looked for; and a page with places marked goes to those alone, each
## as its words begin, none lit.
func follow(on: Page, said: Said, view: float, most: float) -> Follow:
	var out := Follow.new()
	var last := mini(said.end, said.words.size())
	# as far as it has been heard
	var known := said.from
	while known < last:
		var run := -1
		for n in said.typed.size():
			if known >= said.typed[n].x and known < said.typed[n].y:
				run = n
		if said.start(known) == INF if run < 0 else (known == said.typed[run].x and on.page != null
			and said.typed_at[run] == INF):
			break
		known += 1
	out.whole = known >= last
	for n in said.typed.size():
		var run := said.typed[n]
		if run.x < known and run.x < run.y and on.page != null:
			out.marks.append([said.typed_at[n] + 0.1, clampf(on.page.reply_rect.position.y - view * box_keep, 0.0, most), run.x])
	if said.places.is_empty() or on.page == null:
		var found := Quoted.new().read(on.text, said.words, said.from, known, said.typed)
		for h in found.hits:
			out.marks.append([said.start(h.since), clampf(float((on.words[h.word] as Array)[1]) - view * keep, 0.0, most),
				h.said])
		for v in found.whole:
			out.lit.append([int((on.words[v.x] as Array)[2]), v.y])
		out.marks.sort_custom(func(x: Array, y: Array) -> bool: return int(x[2]) < int(y[2]))
		return out
	var heard_here := said.words.slice(said.from, maxi(last, said.from))
	for p: Dictionary in said.places:
		var at := WordMatch.find_run(heard_here, p["words"])
		if at >= 0 and said.start(said.from + at) < INF:
			out.marks.append([said.start(said.from + at), _place(on, int(p["before"]), view, most)])
	out.marks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	return out


## Where page [param on] is brought to for a place with [param before] of its words written above it: what stands under it kept
## `keep` down the view, as a word followed is.
func _place(on: Page, before: int, view: float, most: float) -> float:
	var top := 0.0
	for k in range(mini(before, on.own.size()) - 1, -1, -1):
		if on.page.word_rect.has(on.own[k]):
			top = (on.page.word_rect[on.own[k]] as Rect2).end.y
			break
	return clampf(top - view * keep, 0.0, most)


## The page's moves ([method ScreenBrowsing.move]) up to [param t]: where it came up ([param base]), still until [param start];
## then to each of [param marks] as it comes - or, with [param followed] false, eased down over the time it is up, [param end]
## when it is left (INF while that is not known). [param most] the furthest down it goes.
func scrolled(t: float, base: float, most: float, start: float, end: float, followed: bool, marks: Array) -> Array:
	var moves: Array = []
	ScreenBrowsing.jump(moves, -INF, base)
	if followed:
		for m: Array in marks:
			var at := maxf(float(m[0]), start)
			if at > t:
				break
			# held to the page here: the marks are kept as first worked out, which may be for the words lit, unbounded
			ScreenBrowsing.move(moves, at, minf(float(m[1]), most), ease)
	elif end == INF:
		ScreenBrowsing.move(moves, start, most, maxf(most - base, 0.0) / drift, "even")
	elif end - start >= glide_least:
		ScreenBrowsing.move(moves, start, minf(most, base + glide * (end - start)), end - start)
	return moves


## Where the page, standing at [param at], is brought to for the finger to go to [param thing] on it: where it stands if that is
## in the part of the view left over the keyboard ([param keyed]), else that `tap_keep` down the view.
func reached(thing: Rect2, at: float, view: float, most: float, keyed: bool) -> float:
	var foot := 1.0 - margin if not keyed else 1.0 - BrowserChrome.KEYBOARD - margin
	if thing.position.y >= at + view * margin and thing.end.y <= at + view * foot:
		return at
	return clampf(thing.position.y - view * tap_keep, 0.0, most)


## When each key of a message is struck as the voice says it: [param text], its words' letters ([param spans], `{c0, c1}` each),
## begun by [param from], each word's [param starts] and [param ends]. A word's keys are struck unevenly as a hand does ([method
## Typist.times]), never before a beat into it; INF for a word not heard yet.
func said_keys(text: String, spans: Array, from: float, starts: PackedFloat32Array,
	ends: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(text.length())
	out.fill(INF)
	var last := from + typist.lead * 0.6
	for k in spans.size():
		var c0 := int((spans[k] as Dictionary)["c0"])
		var c1 := int((spans[k] as Dictionary)["c1"])
		if starts[k] == INF or ends[k] == INF:
			break
		var st := maxf(starts[k], last)
		var e := maxf(ends[k], st + 0.04 * float(c1 - c0))
		var struck := typist.times(text, c0, c1)
		for c in range(c0, c1):
			out[c] = st + struck[c - c0] * (e - st)
		last = e
	return out
