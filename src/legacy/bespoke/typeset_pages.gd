class_name TypesetPages
extends RefCounted

## TypesetPages - a book's pages typeset and the voice followed across them: what its pages ([BookPagesPart], `the_pages`) share
## with the parts beside them - the layout, the subtitles it follows, which printed word each spoken one is and when each was
## said, each printed word's first letter and voice, and the pictures it prints ([BookPictures]). The pages write it; the bound
## book, the page drawn, its framing and a book's other parts read it.

var layout: BookLayout = null
var subs: Object = null                  # the Subtitles node (a test's stand-in): words, clock and the eased cursor
var map := PackedInt32Array()            # spoken word -> printed word (-1 none)
var lay_t := {}                          # printed word -> when it finished being said (show time), the last time it is read
var lay_t0 := {}                         # ...and when it began, the first (one reading's times together: [method trail])
var char0 := PackedInt32Array()          # printed word -> its first letter's index in the text
var voice_of := PackedInt32Array()       # printed word -> its voice's place among the chapter's (Scheme.voice_hue)
var source := ""                         # what the layout was built from: "" typesets it again
var reflowed := false                    # the last typeset was of the same text (a picture or the title changed)
var pictures := BookPictures.new()
## A layout set up before it typesets (`lay`), by a part beside the pages (a session's hand) in its [method
## FormatPart.took_parts]; as it is made where none does.
var typeset_in := func(_lay: BookLayout) -> void: pass
## Each page's first and last printed word (-1 for none), worked out once for the layout's pages they were read off ([method
## page_span]).
var _spans_of: Array = []
var _first := PackedInt32Array()
var _last := PackedInt32Array()
var _heard := FormatPart.Heard.new()


## Where the reading is ([method reading]): the spoken word, the printed word it is and how far into it the eased cursor is (0 to
## 1).
class Reading:
	extends RefCounted
	var sub := 0
	var layout := 0
	var frac := 0.0


## The words lit ([method trail]): each printed word already said and not yet ink again, with when it was said (`{word:
## Vector2(from, to)}`); the word being said now (-1 where what is said is not printed) and when it is.
class Trail:
	extends RefCounted
	var said := {}
	var front := -1
	var front_span := Vector2.ZERO


## Where the reading is, null before any.
func reading() -> Reading:
	if subs == null or not is_instance_valid(subs) or map.is_empty():
		return null
	var c := float(subs.call(&"cursor"))
	var i := clampi(int(floor(c)), 0, map.size() - 1)
	var li := map[i]
	var k := i
	while li < 0 and k > 0:
		k -= 1
		li = map[k]
	if li < 0:
		return null
	var r := Reading.new()
	r.sub = i
	r.layout = li
	# A spoken word with no printed one leaves the last printed word read to its end (handing its progress on
	# would read that word again from its first letter).
	r.frac = clampf(c - float(i), 0.0, 1.0) if k == i else 1.0
	return r


## The words lit at [param now] with the eye at spoken word [param sub], walked back from it as far as the trail reaches. EACH
## READING OF A WORD HAS ITS OWN TIMES: a word read again is lit by the last reading the eye has reached, never by one still to
## come (a reading arrives ahead of the voice).
func trail(sub: int, now: float) -> Trail:
	var out := Trail.new()
	var times := heard()
	var last := mini(sub, mini(map.size(), times.t1.size()) - 1)
	if last < 0:
		return out
	out.front = map[last]
	out.front_span = Vector2(times.t0[last], times.t1[last])
	for k in range(last - 1, -1, -1):
		if now - times.t1[k] > BookKit.TRAIL_OVER:
			break
		if map[k] >= 0 and not out.said.has(map[k]):
			out.said[map[k]] = Vector2(times.t0[k], times.t1[k])
	return out


## The voice followed from its first word again: no word of it heard yet, nothing lit.
func follow_again() -> void:
	map = PackedInt32Array()
	lay_t = {}
	lay_t0 = {}
	_heard = FormatPart.Heard.new()


## When each spoken word began and ended ([FormatPart.Heard]), read on from [member subs] as its words grow.
func heard() -> FormatPart.Heard:
	return _heard.read_on(subs)


## Page [param page]'s first and last printed word, (-1, -1) where it prints none or is no page of the layout.
func page_span(page: int) -> Vector2i:
	if layout == null:
		return Vector2i(-1, -1)
	if not is_same(_spans_of, layout.pages):
		_spans_of = layout.pages
		_first.resize(layout.pages.size())
		_last.resize(layout.pages.size())
		for i in layout.pages.size():
			var ws: Array = (layout.pages[i] as Dictionary)["words"]
			_first[i] = int(ws[0]) if not ws.is_empty() else -1
			_last[i] = int(ws[ws.size() - 1]) if not ws.is_empty() else -1
	if page < 0 or page >= _first.size():
		return Vector2i(-1, -1)
	return Vector2i(_first[page], _last[page])


## The spread printed word [param li] is on, [param otherwise] for none.
func spread_of(li: int, otherwise: int) -> int:
	if layout == null or li < 0 or li >= layout.words.size():
		return otherwise
	return int((layout.words[li] as Dictionary)["page"]) / 2


## Whether the reading began part way (a scrub, a play from a sentence): its document names the words it starts at, which a
## reading from the top never does ([method ReadingStream.start_words]).
func started_part_way() -> bool:
	if subs == null or not is_instance_valid(subs) or not (subs.get(&"document") is Dictionary):
		return false
	var sw: Variant = (subs.get(&"document") as Dictionary).get("start_words", PackedStringArray())
	return sw is PackedStringArray and not (sw as PackedStringArray).is_empty()
