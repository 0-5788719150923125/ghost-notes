class_name TypesetPages
extends RefCounted

## TypesetPages - a book's pages typeset and the voice followed across them: what its pages ([BookPagesPart], `the_pages`) share
## with the parts beside them - the layout, the subtitles it follows, which printed word each spoken one is and when each was
## said, each printed word's first letter and voice, and the pictures it prints ([BookPictures]). The pages write it; the bound
## book, the page drawn, its framing and a book's other parts read it.

var layout: BookLayout = null
var subs: Object = null                  # the Subtitles node (a test's stand-in): words, clock and the eased cursor
var map := PackedInt32Array()            # spoken word -> printed word (-1 none)
var lay_t := {}                          # printed word -> when it finished being said (show time)
var lay_t0 := {}                         # ...and when it began
var char0 := PackedInt32Array()          # printed word -> its first letter's index in the text
var voice_of := PackedInt32Array()       # printed word -> its voice's place among the chapter's (Scheme.voice_hue)
var source := ""                         # what the layout was built from: "" typesets it again
var reflowed := false                    # the last typeset was of the same text (a picture or the title changed)
var pictures := BookPictures.new()


## Where the reading is: `{sub, layout, frac, next, sentence, alpha}`, or empty before any.
func reading() -> Dictionary:
	if subs == null or not is_instance_valid(subs) or map.is_empty():
		return {}
	var c := float(subs.call(&"cursor"))
	var i := clampi(int(floor(c)), 0, map.size() - 1)
	var li := map[i]
	var k := i
	while li < 0 and k > 0:
		k -= 1
		li = map[k]
	if li < 0:
		return {}
	var nxt := map[i + 1] if i + 1 < map.size() else -1
	# A spoken word with no printed one leaves the last printed word fully lit (handing its progress on
	# would re-light that word from its first letter).
	var frac := clampf(c - float(i), 0.0, 1.0) if k == i else 1.0
	return {"sub": i, "layout": li, "frac": frac, "next": nxt,
		"sentence": int((FormatPart.heard_words(subs)[i] as Dictionary).get("sentence", 0)),
		"alpha": clampf(float(subs.get(&"presence")), 0.0, 1.0)}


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
