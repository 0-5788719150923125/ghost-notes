extends FormatPart
class_name BookOpensPart

## BookOpensPart - a bound book shown shut, opened before its first word and shut again after its last ([OpensShuts]), its voice
## waiting for the book: at the first scene while the cover opens, at each later one while the leaf turns ([SceneRests], the
## reading's walk asks it: [method voiced]). The title is the cover's, never read ([method reads_title]).
##
## Its closed cover is held through the intro hold ([method ShowFeed.lead]); read through, it is shut over its back, held shut
## through the outro hold, and only then does the picture fade. After the last word read the leaf turns to what stands at the
## book's back (the sources), where there is time to see it. A reading begun part way finds the book long open.
##
## Beside the pages ([BookPagesPart]) and the bound book, found by their questions. Test: tests/format/popup_check.gd,
## tests/format/popup_camera_check.gd, tests/format/opens_shuts_unit.gd.

const FIELDS := {
	"cover": {"label": "Cover", "type": "map", "fields": OpensShuts.SCHEMA["fields"], "default": {},
		"blurb": "When it opens and shuts, and how long each takes."},
	"turn": {"label": "Turn", "type": "map", "default": {"rest": 5.8, "early": 4.2, "out": 1.6, "settled": 1.2}, "fields": {
		"rest": {"label": "Rest", "type": "seconds", "blurb": "How long the voice rests before each later scene."},
		"early": {"label": "Early", "type": "seconds",
			"blurb": "The leaf starts to turn this long before the scene's first word."},
		"out": {"label": "Pulled out", "type": "seconds", "blurb": "The camera's pull-out before the leaf, inside the rest."},
		"settled": {"label": "Settled", "type": "seconds",
			"blurb": "The longest turn has landed this long before the first word."}},
		"blurb": "How the voice waits for a leaf to turn to the next scene."},
	"back": {"label": "Back matter", "type": "map", "default": {"after": 1.4, "least": 2.5}, "fields": {
		"after": {"label": "After", "type": "seconds", "blurb": "How long after the last word the leaf turns to it."},
		"least": {"label": "Least", "type": "seconds", "blurb": "It is not turned to with less than this left to see it."}},
		"blurb": "The leaf turned to what stands at the back after the last word read."},
}
## How far before a part-way reading's first frame its book counts as opened (seconds): every opening and entrance long done.
const LONG_AGO := 1000.0

var bound: FormatPart:
	get:
		if bound == null and format != null:
			bound = format.answerer("the_bound_book")
		return bound
var pages: TypesetPages
var book: OpenBook
var cover: OpensShuts
var _early := 0.0
var _back_after := 0.0
var _back_least := 0.0


func took_parts() -> void:
	cover = OpensShuts.new(setting("cover"))
	_early = float((setting("turn") as Dictionary).merged(FIELDS["turn"]["default"])["early"])
	var back := (setting("back") as Dictionary).merged(FIELDS["back"]["default"])
	_back_after = float(back["after"])
	_back_least = float(back["least"])
	pages = format.asked("the_pages")
	book = format.asked("the_bound_book")
	book.open_now = book_open_now
	book.opens_at = book_opens_at
	book.fade_out = book_fade_out


func book_open_now() -> float:
	return cover.open_at(format.feed.show_time(), book_opens_at(), format.feed.show_length(), _said(), format.feed.tail())


## When the closed cover starts to open (show time): before the first word as the take times it, or as the intro hold ends before
## the words are known. What the camera's entrance sweeps across.
func book_opens_at() -> float:
	if pages.started_part_way():
		return -LONG_AGO
	if pages.subs != null and is_instance_valid(pages.subs) and pages.lay_t0.has(0):
		return cover.opens_at(float(pages.lay_t0[0]) + _sub_offset())
	return format.feed.lead()


## Read through, the book is shut over its back: the back board brought over, the cover it opened by face down.
func book_shut_back() -> bool:
	return format.feed.show_length() > 0.0 and format.feed.show_time() >= _shuts_at()


func _shuts_at() -> float:
	return cover.shuts_at(format.feed.show_length(), _said(), format.feed.tail())


## When the last word known has been said (show time), -INF for none.
func _said() -> float:
	var t1 := pages.heard().t1
	return t1[t1.size() - 1] + _sub_offset() if not t1.is_empty() else -INF


## The words' clock against the show's: what to add to a word's time to have it in show time.
func _sub_offset() -> float:
	return format.feed.show_time() - heard_now(pages.subs, 0.0)


## Lit until the book is shut (the Director's fade would dim the whole outro, the close with it).
func book_fade_out(bookend: float) -> float:
	return OpensShuts.light(format.feed.show_time(), format.feed.show_length(), bookend)


## The leaf turns early in the voice's rest for it, so the next scene has stood up before its first word.
func book_turn_lead() -> float:
	return _early


## Once the last word read has been said, the leaf turns to the back matter and stays there - unless the cover would shut before
## it could be seen.
func book_spread_wanted(want: int) -> int:
	var lay := pages.layout as SpreadLayout
	if lay == null or lay.back_from < 0:
		return want
	if book.spread >= lay.back_from:
		return book.spread
	if want < lay.back_from - 1 or pages.subs == null or not is_instance_valid(pages.subs):
		return want
	var left := _shuts_at() - format.feed.show_time()
	if format.feed.show_length() > 0.0 and left < (bound.get(&"turns") as LeafTurns).secs_from(book.spread) + _back_least:
		return want
	var last := -1
	for li: Variant in pages.lay_t:
		last = maxi(last, int(li))
	var first_back := pages.page_span(lay.back_from * 2).x
	if first_back < 0:
		first_back = lay.words.size()
	if last < 0 or last < first_back - 4 or heard_now(pages.subs, 0.0) < float(pages.lay_t[last]) + _back_after:
		return want
	return lay.back_from


# --- the voice's rests --------------------------------------------------------------------------

## What format [param key]'s definition says of this part's setting [param field], its default under it.
static func told(key: String, field: String) -> Dictionary:
	var said: Dictionary = Format.part_settings(key, "book_opens").get(field, {})
	return said.merged(FIELDS[field]["default"])


## What the voice reads of a book that opens and turns ([FormatWalk] asks): its words with a rest before the first word while the
## cover opens, and one at each later scene while its leaf turns.
static func voiced(key: String, body: String, _doc: Dictionary = {}) -> String:
	return SceneRests.rested(body, OpensShuts.new(told(key, "cover")).rest(), float(told(key, "turn")["rest"]))


## Whether the voice reads the note's title: never, it is the cover's.
static func reads_title(_key: String) -> bool:
	return false
