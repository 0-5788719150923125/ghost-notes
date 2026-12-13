class_name TypesetPages
extends RefCounted

## TypesetPages - a book's pages typeset and the voice followed across them: what its pages ([BookPagesPart], `the_pages`) share
## with the parts beside them - the layout, the subtitles it follows, which printed word each spoken one is and when each was
## said, each printed word's first letter and voice, and the pictures it prints ([PicturesRead]). The pages write it; the bound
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
var pictures := PicturesRead.new(Illustrations.path_for)
## A layout set up before it typesets (`lay`), by a part beside the pages (a session's hand) in its [method
## FormatPart.took_parts]; as it is made where none does.
var typeset_in := func(_lay: BookLayout) -> void: pass
## Each page's first and last printed word (-1 for none), worked out once for the layout's pages they were read off ([method
## page_span]).
var _spans_of: Array = []
var _first := PackedInt32Array()
var _last := PackedInt32Array()
var _heard := FormatPart.Heard.new()


## Where the reading is ([WordsRead]), null before any.
func reading() -> WordsRead.Place:
	if subs == null or not is_instance_valid(subs):
		return null
	return WordsRead.at(map, float(subs.call(&"cursor")))


## The words lit at [param now] with the eye at spoken word [param heard_at] ([method WordsRead.trail]).
func trail(heard_at: int, now: float) -> WordsRead.Trail:
	var times := heard()
	return WordsRead.trail(map, times.t0, times.t1, heard_at, now, BookKit.TRAIL_OVER)


## Picture [param key]'s size as the page lays it: a sketch at the size of its ink in [param ink] (what is drawn), a picture at
## its file's own.
func picture_size(key: String, ink: Color) -> Vector2:
	if String(Illustrations.entry(key).get("placement", "")) != "sketch":
		return pictures.size_of(key)
	var drawn := pictures.inked(key, ink)
	return drawn.get_size() if drawn != null else Vector2.ZERO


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
