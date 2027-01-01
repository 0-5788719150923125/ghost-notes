extends CanvasLayer
class_name Subtitles

## Subtitles - the karaoke overlay, session-owned rather than editor-owned.
##
## Draws the current sentence at the bottom in the source spelling (caps, quotes and punctuation intact; the phoneme normalization
## never reaches the reader), wrapping onto up to three lines before it shrinks the font, and never wider than its area ([method
## text_area]): a word too wide for it shrinks until it fits. Emphasis is drawn as emphasis: markdown's `*italic*` and `**bold**`
## reach here as a level on the word (see TextNorm's emphasis sentinels) and the overlay synthesizes a slanted or emboldened face.
##
## The tracker is a narrator's eye, not a metronome: an eased cursor that chases the true playback
## position with momentum, and comes to rest at pauses (the target holds at a word boundary). The base hue
## rides the live harmonic signature, and the color moves on a sea ([SubtitleSea]): the eye is a source
## whose harmonics raise waves that run back through the words already said, in live playback and baked
## exports alike.
##
## Timing comes from a sidecar JSON written next to a voice take by the reading ([ReadingPanel]), so the
## same overlay works in a live reading, a plain `--audio` boot and the export render, where no panel exists.

## The line only exists while there is something to read. [constant LEAD] is how long before its first word
## a line may appear, and [constant HANG] how long after its last it stays. Both are longer than an
## ordinary gap between sentences, so at a normal seam the next line's window opens before the previous
## one's closes and the overlay never blinks; it leaves only when the speaking stops. A pause inside a
## sentence never brings it off (see [method span_at], the single rule both the plate's ease and the drawn
## text obey).
const LEAD := 0.8
const HANG := 0.7
## Seconds to ease in and out over (a line that snapped on would be the only hard cut in the frame).
const FADE := 0.3

## How a line's words are revealed, the Director's choice ([member Director.subtitle_reveal]): a key and
## the words the Look card shows for it.
const REVEALS := {
	"karaoke": "the whole line shown, each word lit as it is spoken",
	"glitch": "the words appear as they are spoken, a few scrambled glyphs running just ahead of the voice - reaching on, falling back, reaching again",
	"credits": "every line rolling slowly up the whole frame as a film's end credits do, the line being said near the middle, lit as it is spoken",
	"word": "one word at a time where a line goes, on its dark plate, each shown as it is spoken",
	"voices": "two words at a time for each of the voices heard most (as many as the Look's Voices shown says) - the reading's and a stream's words - each in a place of its own on the frame",
	"cast": "two words at a time for every voice, as the voices reveal shows them - each where no other voice is while it speaks, so a conversation's turns stand apart on the frame",
	"none": "no subtitles: the words are not shown (a reader reading from the page itself)",
}
## The word reveal ([constant REVEALS] `word`): only the word being said ([method word_at]), where a line of the karaoke goes and
## as it is set - its type, its dark plate, its shadow ([method text_area]) - shrunk only where a word is wider than the line's
## area. A word shows from WORD_EARLY before it is said until the next one shows, or WORD_HANG past its end, then fades over
## WORD_FADE. The punctuation that ends a phrase and the quotes round a word are left off ([method word_shown]). A pure function
## of the clock.
const WORD_EARLY := 0.04
## The voices reveal ([constant REVEALS] `voices`): for each of the voices heard most, as many as the Look's Voices shown says
## ([member Director.subtitle_voices], at most VOICES_MOST; [method voices_of]: seconds spoken while the reading lasts, times how
## loud), its words a few at a time ([method chunks_of]: at most VOICE_WORDS, never across the end of a phrase or a pause of
## VOICE_BREAK seconds), each group up from just before its first word is said until the next is up, or WORD_HANG past its last
## word's end then fading over WORD_FADE ([method chunk_at]) - a word said lit, one yet to be said at VOICE_AHEAD of it in its
## place, so a group never moves. Each voice at its own place ([constant PLACES], shares of the frame's text area: x of the
## group's middle, y of its baseline), most heard first - the two heard most low on the frame, one each side, the third above
## them, the rest up the frame either side - at VOICE_FS of a line's size. Its words are the reading's ([member words], by their
## `speaker`), those of each stream the document's `captions` name ([method caption_words]: a file of a stream's words in its own
## seconds, heard from its `start` in the show, `into` in itself, at its `level`) and those of each voice its `said` names
## ([method said_words]: a corpus said by one voice alone, each line where [Chorus] has it said, at its `level`; named by its
## voice, or by its copy where a voice of the reading has that name).
const VOICES_MOST := 6
## The cast reveal ([constant REVEALS] `cast`): the voices reveal with every voice in it, none left out for being heard least.
## Each voice has a place of its own, most heard first, while PLACES last; one past them shares the place whose voices it is up
## nearest the least ([method places_of]: its groups held from WORD_EARLY before to WORD_HANG and WORD_FADE after, CAST_NEAR
## seconds either side), so a turn never comes up where the one just before it stood.
const CAST_NEAR := 2.0
const PLACES := [Vector2(0.3, 0.78), Vector2(0.7, 0.92), Vector2(0.5, 0.45), Vector2(0.68, 0.63), Vector2(0.32, 0.27),
	Vector2(0.68, 0.13)]
const VOICE_FS := 1.0
const VOICE_WORDS := 2
const VOICE_BREAK := 0.5
const VOICE_AHEAD := 0.35
const WORD_HANG := 0.45
const WORD_FADE := 0.15
## The credits ([constant REVEALS] `credits`): every line of the words, each centered and wrapped, rolling up the frame at ONE
## SPEED all the way, as a film's end credits do - the speed the lines need to stand apart where they come closest ([method
## credits_pace]), each line set down the roll where that speed has it when it is said, so its middle crosses CREDITS_AT of the
## frame's height at the middle of its saying and a long pause between lines (a song's break) is empty roll, never a slower one; a
## line said too soon after another for that speed is set just below it ([method credits_places]). The line being said is lit as
## the karaoke lights it; the lines said dim above it, those to come wait below, and every line fades out toward the frame's top
## and bottom (CREDITS_EDGE of its height). Type CREDITS_FS at 1080 lines, rows CREDITS_ROW of it apart and lines at least
## CREDITS_GAP of a row more; up from CREDITS_LEAD seconds before the first word to CREDITS_HANG after the last. A pure function
## of the clock: a render and a scrub see the same roll.
const CREDITS_AT := 0.5
const CREDITS_FS := 40
const CREDITS_ROW := 1.45
const CREDITS_GAP := 0.55
const CREDITS_EDGE := 0.24
const CREDITS_WIDE := 0.78
const CREDITS_LEAD := 4.0
const CREDITS_HANG := 5.0
const CREDITS_SAID := 0.5
const CREDITS_COMING := 0.34
## The speed is the one that keeps this share of the lines apart at their own times (the closest few are set below their neighbor
## instead of speeding the whole roll); a roll of one line goes at CREDITS_PACE rows a second.
const CREDITS_KEEP := 0.9
const CREDITS_PACE := 0.6
## The glitch ([constant REVEALS] `glitch`, after the vortex chat's GlitchedLabel): the line is written as
## it is spoken, in one steady sweep ([method glitch_front]) that has every word written within
## GLITCH_SETTLE seconds of its start (from GLITCH_EARLY before it), so the word being said is never the
## scrambled one, and that goes on through a pause. Each row is centered on what is written of it and the
## noise's mean reach ([constant GLITCH_CENTERED]). Past the sweep a few letters' places show noise
## ([method glitch_reach]: it reaches on a letter at a time, falls back and reaches again, as a guess
## retracted); beyond that, nothing yet. The noise is a glyph from the sets below, each letter holding its
## own for GLITCH_HOLD (the simple set nearest the front), now and then with a faint ghost beside it. A pure
## function of show time and the line: a render and a scrub see the same noise.
const GLITCH_SETTLE := 0.28
const GLITCH_EARLY := 0.06
## How long a letter of noise holds a glyph (seconds, its own length in this range), and how often a hold's
## end changes it.
const GLITCH_HOLD := Vector2(0.045, 0.11)
const GLITCH_CHANGE := 0.7
## How often the noise's reach moves (steps a second), the most letters it reaches past the front and the
## fewest a guess reaches, and the steps in one run of guesses ([method glitch_reach]).
const GLITCH_STEPS := 12.0
const GLITCH_AHEAD := 10
const GLITCH_LEAST := 4
const GLITCH_RUN := 48
## A row is centered on what is written and this many letters more: the noise's mean reach past the sweep
## (3.1 letters from the front over 400 lines, which stands half a letter behind the sweep). Centering on
## what is written alone hangs the noise off the row's right end and the line sits right of center. A
## constant, so the words hold still while the noise reaches on and backs off.
const GLITCH_CENTERED := 2.6
const GLITCH_SIMPLE := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!?#$%^&*<>-_/\\[]{}|="
const GLITCH_COMPLEX := "┌┐└┘├┤┬┴┼━┃┏┓┗┛┣┫┳┻╋※×○◎●△▲▽▼☉♠♡♢♣♤♥♦♧"


## When letter [param ch] of [param n] in a word spoken from [param t0] to [param t1] settles into itself
## ([constant GLITCH_SETTLE]): never after the word has begun by more than the settle.
static func settle_at(t0: float, t1: float, ch: int, n: int) -> float:
	var span := clampf(t1 - t0, 0.05, GLITCH_SETTLE)
	return t0 - GLITCH_EARLY + span * float(ch) / float(maxi(n, 1))


## Where the glitch's front is at [param t] (letters into the line, a fraction into the next), for the
## line's words [param spans] ([[first letter, letters, t0, t1], ...] in order): one steady sweep through
## the line, pauses and all, never behind the voice. Each word must be written by the time it settles
## ([method settle_at]); the sweep is the least curve over all of those that starts at the line's first
## letter and never speeds up (their upper hull), so it runs straight through a pause rather than waiting
## at a comma.
static func glitch_front(spans: Array, t: float) -> float:
	if spans.is_empty():
		return 0.0
	var first: Array = spans[0]
	var pts: Array = [Vector2(float(first[2]) - GLITCH_EARLY, float(first[0]))]
	for w: Array in spans:
		var n := int(w[1])
		var at := maxf(settle_at(float(w[2]), float(w[3]), n, n), pts[pts.size() - 1].x + 1e-3)
		pts.append(Vector2(at, maxf(float(int(w[0]) + n), pts[pts.size() - 1].y)))
	var hull: Array = []
	for p: Variant in pts:
		while hull.size() >= 2:
			var o: Vector2 = hull[hull.size() - 2]
			var a: Vector2 = hull[hull.size() - 1]
			if (a.x - o.x) * (p.y - o.y) - (a.y - o.y) * (p.x - o.x) >= 0.0:
				hull.pop_back()
			else:
				break
		hull.append(p)
	if t <= hull[0].x:
		return hull[0].y
	for i in range(1, hull.size()):
		var b: Vector2 = hull[i]
		if t <= b.x:
			var a: Vector2 = hull[i - 1]
			return lerpf(a.y, b.y, (t - a.x) / maxf(b.x - a.x, 1e-6))
	return hull[hull.size() - 1].y


## How many letters past the front the noise reaches at [param t] in line [param line]: in each run of
## [constant GLITCH_RUN] steps ([constant GLITCH_STEPS] a second) it reaches on a letter a step to a first
## guess ([constant GLITCH_LEAST] to [constant GLITCH_AHEAD]), holds it, backs off a letter a step part of
## the way, reaches again to a second, holds, and backs off to one, resting there until the run ends. Every
## run starts and ends at one, so it never jumps.
static func glitch_reach(line: int, t: float) -> int:
	var step := floori(t * GLITCH_STEPS)
	var run := floori(float(step) / float(GLITCH_RUN))
	var at := step - run * GLITCH_RUN
	var h := hash([line, run, "reach"])
	var p1 := GLITCH_LEAST + h % (GLITCH_AHEAD - GLITCH_LEAST + 1)
	var p2 := GLITCH_LEAST + (h >> 4) % (GLITCH_AHEAD - GLITCH_LEAST + 1)
	var mid := 1 + (h >> 8) % maxi(p1 / 2, 1)
	var holds := [1 + (h >> 12) % 3, 1 + (h >> 14) % 3]
	# the run as legs: [from, to, steps]
	var legs := [[1, p1, p1 - 1], [p1, p1, holds[0]], [p1, mid, p1 - mid], [mid, p2, p2 - mid], [p2, p2, holds[1]],
		[p2, 1, p2 - 1]]
	for leg: Variant in legs:
		var n := int(leg[2])
		if at < n:
			return int(leg[0]) + signi(int(leg[1]) - int(leg[0])) * (at + 1)
		at -= n
	return 1


## The glyph letter [param ch] of word [param wi] shows at [param t], [param ahead] letters past the front:
## a glyph of [param simple] (always, at the front itself) or [param complex]. Each letter keeps its own
## time: it holds a glyph [constant GLITCH_HOLD] seconds, and at the end of a hold changes only
## GLITCH_CHANGE of the time (every letter turning over together reads as a boil). [param pick] chooses
## again from the same moment (the overlay's way past a glyph too wide for its place).
static func glitch_glyph(wi: int, ch: int, t: float, ahead: int, simple: String, complex: String, pick := 0) -> String:
	var own := hash([wi, ch, "hold"])
	var hold := lerpf(GLITCH_HOLD.x, GLITCH_HOLD.y, float(own % 1000) / 999.0)
	var tick := floori(t / hold + float((own >> 10) % 1000) / 999.0)
	# the last tick it changed on
	for back in 8:
		if hash([wi, ch, tick, "turn"]) % 100 < int(GLITCH_CHANGE * 100.0):
			break
		tick -= 1
	var h := hash([wi, ch, tick, pick])
	var pool := simple if (ahead <= 0 or complex.is_empty() or h % 3 != 0) else complex
	return pool[(h >> 4) % pool.length()]

var words: Array = []               # [{text, t0, t1, sentence}] - may still be GROWING
                                    # (a live VoiceStream shares its array by reference)
## Every sound of the reading with its time, `[{p, t0, t1}]`, beside [member words] and shared the same
## way: what a format whose mouth says them reads ([LikenessPart]). Empty for a take whose voice hands
## back none.
var phones: Array = []
var loop_length := 0.0              # >0 once a streamed take loops: wrap time by this
var time_base := 0.0                # playback time when the current content started
## 0..1, eased. Multiplies every alpha the overlay draws, plate included.
var presence := 0.0
## The manuscript this reading came from, when there is one: `{source}`, the chapter's markdown. Carried
## beside the words so a format that typesets the text ([BookPagesPart]) gets it live and in the export
## render alike (it rides the sidecar). A card hands a playing show its part through [LiveDocument], never by writing into it.
var document: Dictionary = {}:
	set(v):
		document = v
		doc_version += 1
		if _shown_in != null:
			_shown_in.document = v
## How many times [member document] has changed (a new one handed, or a part published through [LiveDocument]): a format works the
## document out again only where this moved since it last read it - never by comparing the document itself each frame.
var doc_version := 0
## True when a format shows the words itself: the clock and the eased cursor keep running, because that
## format reads them, and only the drawing stops.
var overlay_hidden := false
## A format that shows some of the words itself says which lines are captioned (the letter: none it has
## written where they can be read, [WrittenPart]): handed a line's first and last word (indices of
## [member words]) and the time, it answers whether the line is drawn; the line eases out and in as any
## does. Unset, every line is.
var captions: Callable = Callable()
## A format that lights some of the words on a page of its own as they are said (a book read from, [PassagesPart]) says which:
## handed a word's index, whether it is the page's. Those words are in no line here, whatever the reveal: a sentence is cut where
## they begin and end, so the speaker's own words in it are a line by themselves. Unset, none are. Where its answers change,
## it calls [method recut].
var on_page: Callable = Callable():
	set(v):
		on_page = v
		recut()
## Where the frame is in the window (main sets it as the stage fits): the subtitles lay out in the show's
## frame, not the window; an empty rect means the whole viewport (an export). A portrait frame keeps its
## safe area clear ([constant SAFE]).
var frame_rect := Rect2():
	set(v):
		frame_rect = v
		if _shown_in != null:
			_shown_in.frame_rect = v
## The words' clock, `() -> float`, where they are not the session's (a note played inside another, [NestedShow]); unset, the
## session's.
var clock := Callable()
## The song the colors listen to (a [member Spectrum.nested] one, its harmony and bands); null for the session's.
var song: _Song = null
const _Song := preload("res://src/audio/spectrum.gd")
## How the words are revealed here, a key of [constant REVEALS]; "" for the show's own choice ([member Director.subtitle_reveal]).
var reveal := ""
## The safe area of a portrait frame, as shares of it: what every platform draws its buttons and captions
## over (Google's safe zones for 1080x1920 keep the top 288, the bottom 672 and the right 192 pixels
## clear; the left keeps a small margin of its own).
const SAFE := {"top": 0.15, "bottom": 0.35, "right": 0.178, "left": 0.044}
## The share of a landscape frame's width a line's plate may span, centered: platforms crop a frame's sides, and a line run to the
## edge reads as cut off (and is long to read).
const WIDE := 0.76
## Space between words and round a line inside its plate, at 1080 (scaled with the type).
const GAP := 14.0
const PAD := 12.0


## Where a line of subtitles goes in [param frame]: `{k, max_w, cx, base_y, pad, gap}`: the type's scale (off the frame's short
## side, as the scenes size themselves), the widest a line's words may run (its plate's padding already taken off), the middle it
## is centered on, the last line's baseline, and the plate's padding and the space between words at that scale. A landscape frame
## keeps its middle WIDE and 70 px up at 1080; a portrait one lays out inside its SAFE area, centered on the frame's middle - as
## wide as the SAFE area allows on both sides of it - so a line is never off to one side.
static func text_area(frame: Rect2) -> Dictionary:
	var vp := frame.size
	var k := minf(vp.x, vp.y) / 1080.0
	var pad := PAD * k
	if vp.y <= vp.x:
		var wide := vp.x * WIDE
		return {"k": k, "max_w": wide - 2.0 * pad, "cx": frame.position.x + vp.x * 0.5, "pad": pad, "gap": GAP * k,
			"base_y": frame.position.y + vp.y - 70.0 * k,
				"area": Rect2(frame.position.x + (vp.x - wide) * 0.5, frame.position.y, wide, vp.y)}
	var side := vp.x * maxf(float(SAFE["left"]), float(SAFE["right"]))
	var area := Rect2(frame.position.x + side, frame.position.y + vp.y * float(SAFE["top"]),
		vp.x - 2.0 * side, vp.y * (1.0 - float(SAFE["top"]) - float(SAFE["bottom"])))
	return {"k": k, "max_w": area.size.x - 2.0 * pad, "cx": frame.position.x + vp.x * 0.5, "base_y": area.end.y, "area": area,
		"pad": pad, "gap": GAP * k}


## The word the word reveal shows at [param t] of [param words] (in time order, as a reading lays them): `[index, alpha]`, or
## `[-1, 0.0]` for none. The last word begun (from WORD_EARLY before it) holds until WORD_HANG past its end and fades over
## WORD_FADE.
static func word_at(words: Array, t: float) -> Array:
	var lo := 0
	var hi := words.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if float((words[mid] as Dictionary).get("t0", 0.0)) - WORD_EARLY <= t:
			lo = mid + 1
		else:
			hi = mid
	var k := lo - 1
	if k < 0:
		return [-1, 0.0]
	var past := t - float((words[k] as Dictionary).get("t1", 0.0)) - WORD_HANG
	var a := 1.0 if past <= 0.0 else 1.0 - past / WORD_FADE
	return [k, a] if a > 0.0 else [-1, 0.0]


## The words of each voice the voices reveal shows, most heard first ([method voices_of]), each in time order. Worked out again
## only when the reading's words or the document's captions change.
func heard_lists() -> Array:
	_hear_voices()
	return _voice_lists


## Where each group of words of each voice the voices reveal shows begins ([method chunks_of]), beside [method heard_lists].
func heard_chunks() -> Array:
	_hear_voices()
	return _voice_chunks


## When each of those groups begins and ends ([method chunk_times]), beside [method heard_chunks].
func heard_times() -> Array:
	_hear_voices()
	return _voice_times


## The place ([constant PLACES]) of each voice the voices reveal shows, beside [method heard_lists].
func heard_places() -> PackedInt32Array:
	_hear_voices()
	return _voice_places


## The names of the voices the voices reveal shows, most heard first ([method heard_lists]).
func heard_names() -> Array:
	_hear_voices()
	return _voice_names


func _hear_voices() -> void:
	var cast := reveal_now() == "cast"
	# (the cast reveal leaves no voice out)
	var count := 1 << 20 if cast else clampi(Director.subtitle_voices, 1, VOICES_MOST)
	if not is_same(_voices_of, words) or _voices_n != words.size() or _voices_doc != doc_version or _voices_count != count:
		var caps: Variant = document.get("captions", [])
		var alone: Variant = document.get("said", [])
		_voices_count = count
		_voices_of = words
		_voices_n = words.size()
		_voices_doc = doc_version
		var all := {}
		var loud := {}
		# a stream is heard while the reading lasts: its words past the reading's end are no one's
		var until := float((words.back() as Dictionary).get("t1", 3600.0)) + 1.0 if not words.is_empty() else 3600.0
		# ...and both are on the show's clock, where a reading begun part way counts its own from where it starts
		var from := float(document.get("start_time", 0.0))
		for w: Variant in words:
			var who := String((w as Dictionary).get("speaker", ""))
			if not all.has(who):
				all[who] = []
				loud[who] = 1.0
			(all[who] as Array).append(w)
		for c: Variant in caps if caps is Array else []:
			if not c is Dictionary:
				continue
			var who := String((c as Dictionary).get("who", "stream"))
			all[who] = words_from(caption_words(c, _caption_file(String((c as Dictionary).get("file", ""))), from + until), from)
			loud[who] = db_to_linear(float((c as Dictionary).get("level", 0.0)))
		for s: Variant in alone if alone is Array else []:
			if not s is Dictionary:
				continue
			var who := said_name(s, all)
			all[who] = words_from(said_words(s, from + until), from)
			loud[who] = db_to_linear(float((s as Dictionary).get("level", 0.0)))
		_voice_names = voices_of(all, loud, count)
		_voice_lists = []
		_voice_chunks = []
		_voice_times = []
		for n: String in _voice_names:
			_voice_lists.append(all[n])
			_voice_chunks.append(chunks_of(all[n], VOICE_WORDS))
			_voice_times.append(chunk_times(all[n], _voice_chunks.back()))
		_voice_places = places_of(_voice_times, PLACES.size()) if cast else PackedInt32Array(range(_voice_names.size()))


# A file of a stream's words ({words: [{text, t0, t1}]}), read once.
func _caption_file(path: String) -> Array:
	if not _captions.has(path):
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_captions[path] = (got as Dictionary).get("words", []) if got is Dictionary \
			and (got as Dictionary).get("words") is Array \
			else []
	return _captions[path]


## The voices of [param all] (`{name: words}`) heard most, at most [param most] of them, most heard first: each scored by the
## seconds its words are said times how loud it is ([param loud], `{name: gain}`, 1 where it says none).
static func voices_of(all: Dictionary, loud: Dictionary, most: int) -> Array:
	var scored: Array = []
	for n: Variant in all:
		var said := 0.0
		for w: Variant in all[n]:
			said += maxf(float((w as Dictionary).get("t1", 0.0)) - float((w as Dictionary).get("t0", 0.0)), 0.0)
		if said > 0.0:
			scored.append([said * float(loud.get(n, 1.0)), String(n)])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var out: Array = []
	for i in mini(most, scored.size()):
		out.append(scored[i][1])
	return out


## A stream's words [param said] (in its own seconds) as the show hears them, by caption [param c] (`{start, into, loop,
## length}`): from `start` in the show, `into` in itself, once (to its end) or looped to [param until] seconds of the show. In
## time order.
static func caption_words(c: Dictionary, said: Array, until := 3600.0) -> Array:
	var start := float(c.get("start", 0.0))
	var into := float(c.get("into", 0.0))
	var length := float(c.get("length", 0.0))
	var loop := bool(c.get("loop", false)) and length > into + 1.0
	var out: Array = []
	var round_at := 0.0
	while true:
		for w: Variant in said:
			var t0 := float((w as Dictionary).get("t0", 0.0))
			if t0 < into or (length > 0.0 and t0 >= length):
				continue
			var at := start + round_at + t0 - into
			if at > until:
				return out
			out.append({"text": String((w as Dictionary).get("text", "")).strip_edges(), "t0": at,
				"t1": start + round_at + float((w as Dictionary).get("t1", t0)) - into})
		if not loop:
			break
		round_at += length - into
	return out


## [param said], words on the show's clock, as a reading begun at show time [param from] counts them: those over by then left out,
## the rest from there.
static func words_from(said: Array, from: float) -> Array:
	if from <= 0.0:
		return said
	var out: Array = []
	for w: Dictionary in said:
		if float(w["t1"]) > from:
			out.append(w.merged({"t0": float(w["t0"]) - from, "t1": float(w["t1"]) - from}, true))
	return out


## The words of a voice saying its corpus alone ([param s], an entry of the document's `said`, [method ChorusBank.said_alone]) as
## the show hears them: each of its lines said where [Chorus] has the voice say it, from the show's start up to [param until]
## seconds, its words from there - in time order, each line said its own sentence.
static func said_words(s: Dictionary, until := 3600.0) -> Array:
	var lines: Array = s.get("lines", []) if s.get("lines") is Array else []
	var lengths := PackedFloat32Array()
	for line: Variant in lines:
		lengths.append(float((line as Dictionary).get("length", 0.0)) if line is Dictionary else 0.0)
	var speaks: Variant = s.get("speaks", {})
	var out: Array = []
	var k := 0
	for said: Chorus.Said in Chorus.turns(speaks if speaks is Dictionary else {}, lengths, int(s.get("seed", 0)), 0.0, until):
		var line: Variant = lines[said.line]
		var words: Variant = (line as Dictionary).get("words", []) if line is Dictionary else []
		for w: Variant in words if words is Array else []:
			if not w is Dictionary:
				continue
			var d: Dictionary = w
			out.append({"text": String(d.get("text", "")), "t0": said.at + float(d.get("t0", 0.0)),
				"t1": said.at + float(d.get("t1", 0.0)), "sentence": k * 256 + int(d.get("sentence", 0)),
				"emph": int(d.get("emph", 0))})
		k += 1
	return out


## The name the voices reveal knows a voice saying its corpus alone ([param s], as [method said_words] takes it) by, beside the
## voices already named in [param taken]: its voice's, or its copy's (its file's name) where that is taken or it has none.
static func said_name(s: Dictionary, taken: Dictionary) -> String:
	var who := String(s.get("who", ""))
	return String(s.get("key", "")).get_file().get_basename() if who.is_empty() or taken.has(who) else who


## Where each group of the words [param list] (in time order) begins, the voices reveal showing them a group at a time: at most
## [param most] words, a group ending at a word that ends a phrase ([method ends_phrase]), before a word of another sentence and
## before a pause of VOICE_BREAK seconds.
static func chunks_of(list: Array, most: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var n := 0
	for k in list.size():
		var w: Dictionary = list[k]
		if k > 0:
			var was: Dictionary = list[k - 1]
			if n >= most or ends_phrase(String(was.get("text", ""))) or was.get("sentence", 0) != w.get("sentence", 0) \
					or float(w.get("t0", 0.0)) - float(was.get("t1", 0.0)) >= VOICE_BREAK:
				n = 0
		if n == 0:
			out.append(k)
		n += 1
	return out


## Whether word [param text] ends a phrase: a comma, stop, colon, semicolon, question or exclamation mark, ellipsis or dash at its
## end, past the quotes round it.
static func ends_phrase(text: String) -> bool:
	var s := text.strip_edges()
	while not s.is_empty() and "\"”’'".contains(s[s.length() - 1]):
		s = s.left(s.length() - 1)
	return not s.is_empty() and ",.;:?!…-–—".contains(s[s.length() - 1])


## When each group of [param list]'s words beginning at [param starts] ([method chunks_of]) begins and ends: `[begins, ends]`, its
## first word's start and its last word's end (seconds), what [method chunk_at] reads.
static func chunk_times(list: Array, starts: PackedInt32Array) -> Array[PackedFloat32Array]:
	var begins := PackedFloat32Array()
	var ends := PackedFloat32Array()
	for c in starts.size():
		var last := (starts[c + 1] if c + 1 < starts.size() else list.size()) - 1
		begins.append(float((list[starts[c]] as Dictionary).get("t0", 0.0)))
		ends.append(float((list[last] as Dictionary).get("t1", 0.0)))
	return [begins, ends]


## The group of words the voices reveal shows at [param t], its groups beginning at [param begins] and ending at [param ends]
## ([method chunk_times]): `[group, alpha]`, or `[-1, 0.0]` for none. The last group begun (from WORD_EARLY before its first word)
## holds until WORD_HANG past its last word's end and fades over WORD_FADE.
static func chunk_at(begins: PackedFloat32Array, ends: PackedFloat32Array, t: float) -> Array:
	var lo := 0
	var hi := begins.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if begins[mid] - WORD_EARLY <= t:
			lo = mid + 1
		else:
			hi = mid
	var c := lo - 1
	if c < 0:
		return [-1, 0.0]
	var past := t - ends[c] - WORD_HANG
	var a := 1.0 if past <= 0.0 else 1.0 - past / WORD_FADE
	return [c, a] if a > 0.0 else [-1, 0.0]


## The place each voice takes in the cast reveal, of [param n] places, by when its groups are up ([param times], each voice's
## [method chunk_times], most heard first): its own while there are places left, then the one whose voices are up within
## CAST_NEAR of it the least time.
static func places_of(times: Array, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var held: Array = []              # each place's spans up, [from, to] pairs
	for i in n:
		held.append(PackedFloat32Array())
	for v: Array in times:
		var begins: PackedFloat32Array = v[0]
		var ends: PackedFloat32Array = v[1]
		var spans := PackedFloat32Array()
		for c in begins.size():
			spans.append(begins[c] - WORD_EARLY - CAST_NEAR)
			spans.append(ends[c] + WORD_HANG + WORD_FADE + CAST_NEAR)
		var best := out.size()
		if best >= n:
			best = 0
			var least := INF
			for p in n:
				var shared := _shared(held[p], spans)
				if shared < least:
					least = shared
					best = p
		out.append(best)
		(held[best] as PackedFloat32Array).append_array(spans)
	return out


# The seconds spans [param a] and [param b] (each [from, to] pairs) are up at once.
static func _shared(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var t := 0.0
	for i in range(0, a.size(), 2):
		for j in range(0, b.size(), 2):
			t += maxf(minf(a[i + 1], b[j + 1]) - maxf(a[i], b[j]), 0.0)
	return t


## Where the voices reveal sets voice [param i]'s word, [param w] wide at size [param fs], in text area [param box] ([method
## text_area]): the word's left end and baseline, kept inside the area.
static func voice_place(i: int, w: float, box: Dictionary) -> Vector2:
	var area: Rect2 = box["area"]
	var at: Vector2 = PLACES[i % PLACES.size()]
	var pad: float = box["pad"]
	var x := clampf(area.position.x + area.size.x * at.x - w * 0.5, area.position.x + pad, area.end.x - pad - w)
	return Vector2(x, area.position.y + area.size.y * at.y)


## A word as the word reveal shows it: the quotes round it and the commas, stops, colons, semicolons and dashes ending it left
## off; a question or exclamation mark kept. A word that is nothing but those marks is shown as it is.
static func word_shown(text: String) -> String:
	var s := text.strip_edges()
	for q: Variant in ["\"", "“", "”"]:
		s = s.trim_prefix(q).trim_suffix(q)
	if s.begins_with("‘") and s.ends_with("’"):
		s = s.substr(1, s.length() - 2)
	while not s.is_empty() and ",.;:…-–—".contains(s[s.length() - 1]):
		s = s.left(s.length() - 1)
	for q: Variant in ["\"", "”", "’"]:
		s = s.trim_suffix(q)
	return s if not s.is_empty() else text.strip_edges()
var _cursor := 0.0                  # the narrator's eye: global word progress, eased
## How far ahead of the voice every reveal shows its words (seconds): a word up a little before it is heard reads with the voice,
## one up after it trails it, and a word's measured start may be late by a frame or two of its loudness.
const AHEAD := 0.25
## How much further ahead of the voice the eye reads (seconds): 0 with the words shown. The eye is eased and so trails the voice
## by about a fifth of a second; a format that lights its own printed words by it sets this to light each as it is said.
var lead := 0.0
var _hue_sm := 0.6
## The first and last word of the line last on screen: what the draw fades out once no line is due ([method span_at]), so a line
## never gives way to a page's words, or snaps off, as it goes. (-1, -1) for none.
var _leaving := Vector2i(-1, -1)
## The water the line's color moves on: the eye raises its waves ([method _process]), the draw reads them.
var sea := SubtitleSea.new()
var _letters := PackedInt32Array()  # word k's first letter through the whole reading (a gap is one)
var _letters_of: Array = []         # ...in this words array
var _overlay: Overlay
var _voice_names: Array = []        # the voices the voices reveal shows ([method heard_lists])
var _voice_lists: Array = []        # ...each one's words
var _voice_chunks: Array = []       # ...where each group of them begins (PackedInt32Array)
var _voice_times: Array = []        # ...when each group begins and ends ([method chunk_times])
var _voice_places := PackedInt32Array()  # ...the place each stands at ([method heard_places])
var _voices_of: Array = []          # ...worked out from this words array
var _voices_n := -1                 # ...at this size
var _voices_doc := -1               # ...at this document's version
var _voices_count := 0               # ...for this many voices
var _captions := {}                 # a stream's words file -> its words
var _order := {}                    # speaker -> its place among the reading's voices
var _order_of: Array = []           # ...in this words array
var _order_n := 0                   # ...read this far

## Voice [param who]'s place among this reading's voices, by when each first speaks (see [constant
## Scheme.VOICE_BANDS]). A word that names no voice (an older sidecar) is the first
## voice's. Read on as [member words] grows; a new reading starts it over.
func voice_order(who: String) -> int:
	if who.is_empty():
		return 0
	if not is_same(_order_of, words) or _order_n > words.size():
		_order_of = words
		_order = {}
		_order_n = 0
	while _order_n < words.size():
		var w := String((words[_order_n] as Dictionary).get("speaker", ""))
		if not w.is_empty() and not _order.has(w):
			_order[w] = _order.size()
		_order_n += 1
	return int(_order.get(who, 0))


## Where word [param k] begins, in letters through the whole reading with each gap one ([param k] at the
## end: one past the last gap): the places [member sea] keeps its waves in. Read on as [member words]
## grows; a new reading, or a word that is no longer the one counted, starts it over.
func letter_of(k: int) -> int:
	var n := _letters.size() - 1
	if not is_same(_letters_of, words) or n > words.size() or (n > 0
			and _letters[n] - _letters[n - 1] != String((words[n - 1] as Dictionary).text).length() + 1):
		_letters_of = words
		_letters = PackedInt32Array([0])
	while _letters.size() <= mini(k, words.size()):
		var at := _letters.size() - 1
		_letters.append(_letters[at] + String((words[at] as Dictionary).text).length() + 1)
	return _letters[clampi(k, 0, _letters.size() - 1)]


## Where the eye is, in [method letter_of]'s letters: the word it is on and how far into it.
func _eye_letter() -> float:
	var k := clampi(floori(_cursor), 0, words.size())
	if k >= words.size():
		return float(letter_of(k))
	var frac := clampf(_cursor - float(k), 0.0, 1.0)
	return float(letter_of(k)) + frac * float(String((words[k] as Dictionary).text).length())


## The sidecar path for an audio file, or "" if none exists.
static func sidecar_for(audio_path: String) -> String:
	if audio_path.is_empty():
		return ""
	var side := audio_path.get_basename() + ".json"
	return side if FileAccess.file_exists(side) else ""


## Load a sidecar written by the synth editor. Returns false on malformed data.
func load_sidecar(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("words") is Array):
		push_warning("ghost: subtitle sidecar unreadable: " + path)
		return false
	words = parsed.words
	if (parsed as Dictionary).get("phones") is Array:
		phones = parsed.phones
	if (parsed as Dictionary).get("book") is Dictionary:
		document = parsed.book
	other = (parsed as Dictionary)["said"] if (parsed as Dictionary).get("said") is Array else []
	return true


## The words in the language they are said in, where that is not the one they are written in ([Versions], a take's `said`): shown
## in place of [member words], which stay the show's clock.
var other: Array = []
var _shown_in: Subtitles = null


## The words shown in the language said ([member other]) put up in place of these, or these again where they are said as written.
## Nothing where the format prints the words itself ([member overlay_hidden] already set). They are shown where the written ones
## are and nowhere else: what the format says of those ([member captions], [member on_page]) holds for what is said in their
## place.
func show_other() -> void:
	if _shown_in != null:
		_shown_in.queue_free()
		_shown_in = null
		overlay_hidden = false
	if other.is_empty() or overlay_hidden:
		return
	_shown_in = Subtitles.new()
	_shown_in.words = other
	_shown_in.phones = phones
	_shown_in.document = document
	_shown_in.frame_rect = frame_rect
	_shown_in.clock = _now
	_shown_in.song = song
	_shown_in.reveal = reveal
	_shown_in.captions = _captioned_as_written
	_shown_in.on_page = func(k: int) -> bool:
		return on_page.is_valid() and bool(on_page.call(_written_at(float((other[k] as Dictionary)["t0"]))))
	add_child(_shown_in)
	overlay_hidden = true


# Whether words [param w0] to [param w1] of [member other] are captioned at [param t]: as the written words of that time are.
func _captioned_as_written(w0: int, w1: int, t: float) -> bool:
	if not captions.is_valid() or words.is_empty():
		return true
	var first := _written_at(float((other[w0] as Dictionary)["t0"]))
	return bool(captions.call(first, maxi(_written_at(float((other[w1] as Dictionary)["t0"])), first), t))


# The written word being said at [param t] (s), the one before it in a rest: a version's line begins with its written one.
func _written_at(t: float) -> int:
	var at := words.bsearch_custom({"t0": t + 0.02}, func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["t0"]) < float(b["t0"]), false)
	return maxi(at - 1, 0)


## The take playing is now the one at [param path], another version of the same words: said in its language from here on.
func say_again(path: String) -> void:
	var side: Variant = Files.json(path.get_basename() + ".json")
	other = (side as Dictionary)["said"] if side is Dictionary and (side as Dictionary).get("said") is Array else []
	if side is Dictionary and (side as Dictionary).get("phones") is Array:
		phones = (side as Dictionary)["phones"]
	show_other()


func _ready() -> void:
	layer = 9
	_overlay = Overlay.new()
	_overlay.owner_node = self
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)


## The reading's own clock: seconds into the take.
func now() -> float:
	return _now()


## The moment the words are shown for: [constant AHEAD] past the reading's clock ([method _now]).
func _seen() -> float:
	return _now() + AHEAD


## The narrator's eye: global word progress (word index + fraction within it), eased.
func cursor() -> float:
	return _cursor


func _now() -> float:
	var t: float = (float(clock.call()) if clock.is_valid() else Spectrum.current.time) - time_base
	if loop_length > 0.0:
		t = fmod(maxf(t, 0.0), loop_length)
	return t


## How the words are revealed now: this overlay's own choice, else the show's ([member Director.subtitle_reveal]).
func reveal_now() -> String:
	return reveal if REVEALS.has(reveal) else Director.subtitle_reveal


## The credits' one speed (rows a second) for lines said at [param times] (each line's middle) that must stand [param needs] rows
## apart (each from the next): fast enough for CREDITS_KEEP of the pairs to stand apart at their own times (all of them, in a roll
## of fewer than five).
static func credits_pace(times: PackedFloat32Array, needs: PackedFloat32Array) -> float:
	var r := PackedFloat32Array()
	for i in range(times.size() - 1):
		r.append(needs[i] / maxf(times[i + 1] - times[i], 0.05))
	if r.is_empty():
		return CREDITS_PACE
	r.sort()
	if r.size() < 5:
		return r[r.size() - 1]
	return r[clampi(int(floor(float(r.size()) * CREDITS_KEEP)) - 1, 0, r.size() - 1)]


## Where each line's middle lies down the roll (rows) at speed [param pace]: where the roll is when it is said, or just below the
## line before it ([param needs] rows on) where that is further down.
static func credits_places(times: PackedFloat32Array, needs: PackedFloat32Array, pace: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in times.size():
		var y := times[i] * pace
		if i > 0:
			y = maxf(y, out[i - 1] + needs[i - 1])
		out.append(y)
	return out


## The true position as global word progress: word index + fraction within it. Between words (a pause, a
## breath) the target holds at the previous word's end, which lets the eased eye rest there.
func _target(t: float) -> float:
	var last_end := 0.0
	for k in words.size():
		var w: Dictionary = words[k]
		if t < float(w.t0):
			return float(k)          # in the gap before word k: rest at its door
		if t < float(w.t1):
			return float(k) + (t - float(w.t0)) / maxf(0.001, float(w.t1) - float(w.t0))
		last_end = float(k) + 1.0
	return last_end


## Sentence spans: `[{si, lo, hi, w0, w1, page}]` in time order, lo/hi the first word's start and the last word's end,
## so a span covers a sentence's internal pauses; a sentence partly read off a page ([member on_page]) is a span for each run
## of it, `page` the page's own. Cached, as the list is walked every frame and can run to
## thousands of words; rebuilt when it changes, which is word by word while a take streams (a live
## [VoiceStream] shares this array by reference, and [ReadingPanel] clears it in place between takes).
var _spans: Array = []
var _spans_n := -1
var _spans_tail := -1.0
var _cuts := 0                      # how many times the spans were asked for afresh ([method recut])


## The spans cut again: which words are a page's ([member on_page]) has changed.
func recut() -> void:
	_spans_n = -1
	_cuts += 1
	if _shown_in != null:
		_shown_in.recut()


func _spans_now() -> Array:
	var n := words.size()
	var tail := float(words[n - 1].t1) if n > 0 else -1.0
	if n == _spans_n and is_equal_approx(tail, _spans_tail):
		return _spans
	_spans = []
	var at := {}                       # sentence id -> its position in _spans
	for k in n:
		var w: Dictionary = words[k]
		var si := int(w.sentence)
		var page := on_page.is_valid() and bool(on_page.call(k))
		if at.has(si) and bool(_spans[int(at[si])].page) == page:
			var e: Dictionary = _spans[int(at[si])]
			e.lo = minf(float(e.lo), float(w.t0))
			e.hi = maxf(float(e.hi), float(w.t1))
			e.w1 = k
		else:
			at[si] = _spans.size()
			_spans.append({"si": si, "lo": float(w.t0), "hi": float(w.t1), "w0": k, "w1": k, "page": page})
	_spans_n = n
	_spans_tail = tail
	return _spans


## Whether span [param i] is a line of these subtitles at [param t]: none of a page's words ([member on_page]), and one the
## format captions ([member captions]).
func _is_line(i: int, t: float) -> bool:
	var e: Dictionary = _spans_now()[i]
	return not bool(e.page) and (not captions.is_valid() or bool(captions.call(int(e.w0), int(e.w1), t)))


## The one rule for what belongs on screen at [param t]: the position in [method _spans_now] of the
## line to show, or -1 for nothing. The presence ease and the draw both use it, so a pause longer
## than 1.2 s inside a sentence (a colon with a `pause_scale` over 1) cannot leave `presence` at 1.0 with
## nothing to draw. A span that is no line ([method _is_line]) is never the answer. In order of preference:
##   1. t inside a line, internal pauses included;
##   2. else, between spans, the next one, if it is a line that starts within LEAD (it takes over at a seam);
##   3. else the last line, if it ended within HANG (a line lingers rather than snapping off);
##   4. else nothing: the speaking has stopped, or its words are read elsewhere.
func span_at(t: float) -> int:
	var spans := _spans_now()
	var inside := false
	var nxt := spans.size()
	for i in spans.size():
		var e: Dictionary = spans[i]
		if t < float(e.lo):
			nxt = i
			break
		if t < float(e.hi):
			inside = true
			if _is_line(i, t):
				return i
	if not inside and nxt < spans.size() and float(spans[nxt].lo) - t <= LEAD and _is_line(nxt, t):
		return nxt
	for i in range(nxt - 1, -1, -1):
		if t - float(spans[i].hi) > HANG:
			break
		if t >= float(spans[i].hi) and _is_line(i, t):
			return i
	return -1


## The span the voice is at [param t], a line or not ([method span_at]'s order with every span a line): the one lit among
## others on screen.
func span_said(t: float) -> int:
	var spans := _spans_now()
	var last := -1
	for i in spans.size():
		if t < float(spans[i].lo):
			if float(spans[i].lo) - t <= LEAD and (last < 0 or t >= float(spans[last].hi)):
				return i
			break
		last = i
	return last if last >= 0 and t - float(spans[last].hi) <= HANG else -1


## Should anything be on screen at time [param t], and how strongly? 1 while a line is selected by
## [method span_at], else 0: the question the draw asks, so the plate and the text cannot disagree about
## whether there is anything to read.
func _presence_target(t: float) -> float:
	if reveal_now() == "credits":
		var spans := _spans_now()
		return 1.0 if not spans.is_empty() and t >= float(spans[0].lo) - CREDITS_LEAD and t <= float(spans.back().hi) \
			+ CREDITS_HANG else 0.0
	if reveal_now() == "word":
		var at := word_at(words, t)
		return 1.0 if int(at[0]) >= 0 and word_captioned(int(at[0]), t) else 0.0
	if reveal_now() == "voices" or reveal_now() == "cast":
		for times: Array in heard_times():
			if int(chunk_at(times[0], times[1], t)[0]) >= 0:
				return 1.0
		return 0.0
	return 1.0 if span_at(t) >= 0 else 0.0


## Whether word [param k] is shown at [param t]: its span is a line ([method _is_line]).
func word_captioned(k: int, t: float) -> bool:
	if not captions.is_valid() and not on_page.is_valid():
		return true
	var spans := _spans_now()
	for i in spans.size():
		if k >= int(spans[i].w0) and k <= int(spans[i].w1):
			return _is_line(i, t)
	return true


func _process(delta: float) -> void:
	if words.is_empty():
		presence = 0.0
		return
	var now := _seen()
	var line := span_at(now)
	if line >= 0:
		_leaving = Vector2i(int(_spans_now()[line].w0), int(_spans_now()[line].w1))
	presence = lerpf(presence, _presence_target(now), 1.0 - exp(-delta / maxf(0.01, FADE)))
	# Snap the tail of the ease to zero: an exponential never arrives, and a plate at alpha 0.003 is a
	# faint gray bar over a bright scene for the whole silence.
	if presence < 0.004:
		presence = 0.0
	# The cursor keeps tracking while the line is hidden: it is eased over seconds, so freezing it would
	# leave it stale and racing to catch up on screen.
	var target := _target(now + lead)
	var gap := target - _cursor
	if absf(gap) > 3.0:
		_cursor = target             # a loop seam or a restart: snap, don't chase
		_leaving = Vector2i(-1, -1)
	else:
	# the weave: momentum grows with how far behind the eye is
		var rate := 3.0 + 7.0 * clampf(absf(gap) - 0.15, 0.0, 1.5)
		_cursor = lerpf(_cursor, target, 1.0 - exp(-rate * delta))
	# the sea runs on through a hidden line, as the eye does, so a line shown again is not calm
	sea.hear(song.current.bands if song != null else Spectrum.current.bands, now)
	sea.emit(now, _eye_letter())
	if overlay_hidden or reveal_now() == "none":
		if _overlay.visible:
			_overlay.visible = false
		return
	if not _overlay.visible:
		_overlay.visible = true
	_overlay.queue_redraw()


class Overlay:
	extends Control
	var owner_node: Subtitles

	const BASE_FS := 30
	const MIN_FS := 20
	const MAX_LINES := 3
	## The frame height every hard-coded pixel below is expressed against.
	const REF_H := 1080.0
	# The color is the sea's ([SubtitleSea]), keyed on the letter, not the word, so a wave runs through a
	# word and on into the next. Under it the hue turns a little from letter to letter (HUE_SPAN), so calm
	# water is not one flat tint. A said letter at rest is calm, a soft tint; where the water stands high it
	# is brighter and richer, its hue turned on (HUE_SWING), and in a trough it falls a little toward gray
	# (the trough pulling less than the crest lifts). HEIGHT is the water's height that lifts a letter all
	# the way. All of it settles with distance from the eye: the sea moves a letter SETTLE letters behind
	# the eye by a third of what it moves one beside it, so the words just said ripple and older ones rest
	# at CALM. The letters just said flare over FLARE letters behind the eye, gently.
	const HUE_SPAN := 0.0015         # hue turned per letter under the waves
	const HUE_SWING := 0.02          # hue turned at a full crest (and back at a full trough)
	const HEIGHT := 1.0
	const SAT_CALM := 0.24
	const VAL_CALM := 0.78
	const SAT_CREST := 0.26
	const VAL_CREST := 0.16
	const SAT_TROUGH := 0.08
	const VAL_TROUGH := 0.07
	const SETTLE := 24.0
	const FLARE := 8.0
	const FLARE_SAT := 0.55
	const FLARE_MIX := 0.6
	# Emphasis is drawn, not spelled: `*I will never hurt you*` reaches here as a level on the word, never
	# as asterisks. Godot synthesizes both faces off the one theme font, so no second font file:
	# `variation_embolden` thickens the outline and `variation_transform` shears it.
	const EMBOLDEN := 0.6
	## The oblique shear, as FreeType's matrix takes it: x' = x + SLANT * y, y up in outline space, so a
	## positive value leans the tops to the right. 0.22 is about 12 degrees, a real italic's.
	const SLANT := 0.22
	var _faces := {}                 # level -> Font
	var _glitch_sets := {}           # Font -> [simple, complex]: the glitch glyphs it can draw

	## The face for an emphasis level: 0 plain, 1 italic, 2 bold, 3 both.
	func _face(base: Font, level: int) -> Font:
		if level <= 0 or base == null:
			return base
		if _faces.has(level):
			return _faces[level]
		var fv := FontVariation.new()
		fv.base_font = base
		if level & 2:
			fv.variation_embolden = EMBOLDEN
		if level & 1:
			fv.variation_transform = Transform2D(Vector2(1.0, SLANT), Vector2(0.0, 1.0),
				Vector2.ZERO)
		_faces[level] = fv
		return fv

	func _draw() -> void:
		if owner_node == null or owner_node.words.is_empty():
			return
		if owner_node.reveal_now() == "word":
			_draw_word()
			return
		if owner_node.reveal_now() == "voices" or owner_node.reveal_now() == "cast":
			_draw_voices()
			return
	# Nothing is being read: draw nothing at all, plate included (an empty line would still draw its
	# dark plate, a black bar waiting for words).
		var vis: float = owner_node.presence
		if vis <= 0.01:
			return
		if owner_node.reveal_now() == "credits":
			_draw_credits(vis)
			return
		var t: float = owner_node._seen()
		var line_words: Array = _current_sentence(t)
		if line_words.is_empty() and owner_node._leaving.x >= 0 and owner_node._leaving.y < owner_node.words.size():
			line_words = _items(owner_node._leaving.x, owner_node._leaving.y)
		if line_words.is_empty():
			return
		var font := get_theme_default_font()
		var frame: Rect2 = owner_node.frame_rect if owner_node.frame_rect.has_area() else get_viewport_rect()
		var box := Subtitles.text_area(frame)
		var max_w: float = box["max_w"]
		var cx: float = box["cx"]
	# Every pixel number below is relative to a 1080-tall frame: the export renders at a multiple of the
	# delivered size and ffmpeg resolves it back down (see exporter.QUALITIES), so literal pixels would
	# come out smaller in the file than in the viewer. Sizing off the frame makes the type occupy the same
	# fraction at any render resolution.
		var k: float = box["k"]
		var fit := fit_line(line_words, font, k, max_w, float(box["gap"]))
		var fs: int = fit["fs"]
		var lines: Array = fit["lines"]
		var lh := float(fs) + 12.0 * k
		# the harmonic hue is the BASE the sea turns each letter from (see _glyph_color)
		var base_hue := _harmonic_hue()
		var now := owner_node._now()
		var gap: float = box["gap"]
	# the cursor as a character position within this sentence, so the flare is measured in glyphs
		var ccur: float = _char_cursor(line_words)
	# the sea along this line, a letter at a time: its places are the reading's, so a wave stays in the
	# words it was raised in
		var last_item: Dictionary = line_words[line_words.size() - 1]
		var sea: PackedFloat32Array = owner_node.sea.line(float(owner_node.letter_of(int(line_words[0].idx))),
			int(last_item.cstart) + String(last_item.word.text).length(), now)
		var glitch := owner_node.reveal_now() == "glitch"
		var base_y: float = box["base_y"]
		var y: float = base_y - (lines.size() - 1) * lh
	# The plate: scenes range from black voids to white-hot fields, so color alone cannot keep text
	# legible. Each line gets a rounded dark plate sized to its own width (a full-width band would
	# cover the show), and every glyph is drawn once in near-black underneath: the plate carries the
	# contrast, the shadow catches the edges over bright content.
	# The glitch's reveal: where the sweep is ([method Subtitles.glitch_front]) and how far past it the
	# noise reaches; a letter beyond that is not drawn yet. Each row is centered on what is written of it
	# so the words come out of the middle of the screen, and on the noise's mean reach past it
	# (GLITCH_CENTERED): its plate round what is drawn, noise and all
		var sweep := 0.0
		var front := 1 << 30
		var reach := 0
		if glitch:
			var spans: Array = []
			for item: Variant in line_words:
				spans.append([int(item.cstart), String(item.word.text).length(), float((item.word as Dictionary).get("t0", 0.0)),
					float((item.word as Dictionary).get("t1", 0.0))])
			sweep = Subtitles.glitch_front(spans, now)
			front = floori(sweep)
			reach = Subtitles.glitch_reach(int(line_words[0].idx), now)
		var starts: Array = []
		for row: Variant in lines:
			var total := -gap
			for item: Variant in row:
				total += item.w + gap
			var x0 := cx - total * 0.5
			var drawn := total
			if glitch:
				x0 = _glitch_x(row, sweep, cx, font, fs, gap)
				drawn = _written(row, float(front + reach), font, fs, gap)
			starts.append(x0)
			if drawn > 0.0:
				var pad: float = box["pad"]
				var plate := Rect2(x0 - pad, y - float(fs) - 4.0 * k, drawn + pad * 2.0, lh + 2.0 * k)
				draw_rect(plate, Color(0.04, 0.04, 0.05, 0.72 * vis), true)
			y += lh
		y = base_y - (lines.size() - 1) * lh
	# the pen advances glyph by glyph so the gradient can turn within a word and a spoken glyph keeps
	# its own lingering color
		for ri in lines.size():
			var row: Array = lines[ri]
			var x: float = starts[ri]
			for item: Variant in row:
				var text: String = item.word.text
				var ci: int = int(item.cstart)   # this word's first char, sentence-local
				var face := _face(font, int((item.word as Dictionary).get("emph", 0)))
				var order := owner_node.voice_order(String((item.word as Dictionary).get("speaker", "")))
				for ch in text.length():
					var glyph := text.substr(ch, 1)
					var cw := face.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					var pos := Vector2(x, y)
					var col := _glyph_color(base_hue, ci + ch, ccur, sea, order)
					col.a *= vis
					var ahead := ci + ch - front
					if glitch and ahead >= reach:
						# Not reached yet: nothing, in the letter's own place
						x += cw
						continue
					if glitch and glyph != " " and ahead >= 0:
	# Not said yet: a glyph of noise in the letter's own place, centered on it so the line
	# never reflows, flickering, now and then with a ghost beside it
						var sets: Array = _glitch_set(face)
	# Always the line's own size: a glyph much wider than its letter's place is chosen again,
	# never shrunk to fit (an "i" or a comma's noise would come out at half size)
						var g := Subtitles.glitch_glyph(int(item.idx), ch, now, ahead, sets[0], sets[1])
						var gs := fs
						var gw := face.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x
						var room := maxf(cw * 1.35, float(fs) * 0.45)
						for again in range(1, 6):
							if gw <= room:
								break
							g = Subtitles.glitch_glyph(int(item.idx), ch, now, ahead, sets[0], sets[1], again)
							gw = face.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x
						var gp := pos + Vector2((cw - gw) * 0.5, 0.0)
						var h := hash([int(item.idx), ch, floori(now * Subtitles.GLITCH_STEPS), "ghost"])
	# as bright as the words it stands for, near enough
						col = col.lightened(0.25)
						col.a *= 0.75 + 0.25 * float(h % 7) / 6.0
						draw_string(face, gp + Vector2(1.5 * k, 1.5 * k), g, HORIZONTAL_ALIGNMENT_LEFT, -1, gs,
							Color(0, 0, 0, 0.85 * vis))
						draw_string(face, gp, g, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, col)
						# a ghost beside it, most often at the far end of the reach, where the guess is newest
						if h % (3 if ahead == reach - 1 else 11) == 0:
							var ghost := Subtitles.glitch_glyph(int(item.idx), ch + 97, now, ahead + 1, sets[0], sets[1])
							var gc := col
							gc.a *= 0.35
							draw_string(face, gp + Vector2(cw * (0.6 if h % 2 == 0 else -0.6), 0.0), ghost,
								HORIZONTAL_ALIGNMENT_LEFT, -1, gs, gc)
						x += cw
						continue
	# the shadow, under every state: the edge that survives a bright frame bleeding past the plate
					draw_string(face, pos + Vector2(1.5 * k, 1.5 * k), glyph,
						HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.85 * vis))
					draw_string(face, pos, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
					x += cw
				x += gap
			y += lh

	var _roll_of := ""               # the words the credits were laid out for, their size and width...
	# ...and how they lie: {rows: [[items]], line_of: [row's line], mids, times, lines: [{span, items}]}
	var _roll := {}

	## The credits ([constant Subtitles.REVEALS] `credits`): every line laid out down the frame, rolled to where the clock has
	## them at its one speed ([method Subtitles.credits_pace]), the line being said lit as the karaoke lights it, the rest dimmed,
	## all fading toward the frame's top and bottom.
	func _draw_credits(vis: float) -> void:
		var font := get_theme_default_font()
		var frame: Rect2 = owner_node.frame_rect if owner_node.frame_rect.has_area() else get_viewport_rect()
		var k := minf(frame.size.x, frame.size.y) / REF_H
		var fs := int(round(Subtitles.CREDITS_FS * k))
		var lh := float(fs) * Subtitles.CREDITS_ROW
		var lay := _credits_layout(font, fs, frame.size.x * Subtitles.CREDITS_WIDE, Subtitles.GAP * k)
		var rows: Array = lay["rows"]
		if rows.is_empty():
			return
		var now := owner_node._now()
		var roll := float(lay["pace"]) * now
		var mid_y := frame.position.y + frame.size.y * Subtitles.CREDITS_AT + float(fs) * 0.35
		var edge := frame.size.y * Subtitles.CREDITS_EDGE
		var cx := frame.position.x + frame.size.x * 0.5
		var gap := Subtitles.GAP * k
		var lit: int = owner_node.span_said(now)
		var base_hue := _harmonic_hue()
		var line_of: Array = lay["line_of"]
		var tops: PackedFloat32Array = lay["tops"]
		for ri in rows.size():
			var y := mid_y + (tops[ri] - roll) * lh
			if y < frame.position.y - lh or y > frame.end.y + lh:
				continue
			var fade := clampf((y - frame.position.y) / edge, 0.0, 1.0) * clampf((frame.end.y - y) / edge, 0.0, 1.0)
			fade = fade * fade * (3.0 - 2.0 * fade)
			if fade <= 0.01:
				continue
			var row: Array = rows[ri]
			var line: Dictionary = (lay["lines"] as Array)[int(line_of[ri])]
			var at := int(line["span"])
			var total := -gap
			for item: Variant in row:
				total += float(item.w) + gap
			var x := cx - total * 0.5
			var sea := PackedFloat32Array()
			var ccur := 0.0
			if at == lit:
				ccur = _char_cursor(line["items"])
				var last: Dictionary = (line["items"] as Array).back()
				sea = owner_node.sea.line(float(owner_node.letter_of(int((line["items"] as Array)[0].idx))),
					int(last.cstart) + String(last.word.text).length(), now)
			var said := lit < 0 or at < lit
			for item: Variant in row:
				var text: String = item.word.text
				var face := _face(font, int((item.word as Dictionary).get("emph", 0)))
				var order := owner_node.voice_order(String((item.word as Dictionary).get("speaker", "")))
				for ch in text.length():
					var glyph := text.substr(ch, 1)
					var cw := face.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					var col: Color
					if at == lit:
						col = _glyph_color(base_hue, int(item.cstart) + ch, ccur, sea, order)
					else:
						col = Color.from_hsv(Scheme.voice_hue(base_hue + float(int(item.cstart) + ch) * HUE_SPAN, order), 0.16,
							0.86, Subtitles.CREDITS_SAID if said else Subtitles.CREDITS_COMING)
					col.a *= vis * fade
					draw_string(face, Vector2(x, y) + Vector2(2.0 * k, 2.0 * k), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
						Color(0, 0, 0, 0.8 * col.a))
					draw_string(face, Vector2(x, y), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
					x += cw
				x += gap

	## How the credits lie for the words as they stand at size [param fs], [param wide] across: each line (a span none of it a
	## page's, [member Subtitles.on_page]) wrapped
	## into rows, the roll's one speed ([method Subtitles.credits_pace]), each line's middle down the roll ([method
	## Subtitles.credits_places]) and each row's place from it. Laid out again only when the words, the size or the width change.
	func _credits_layout(font: Font, fs: int, wide: float, gap: float) -> Dictionary:
		var all: Array = owner_node.words
		var tail := str(float(all.back().t1)) if not all.is_empty() else ""
		var key := "%d|%d|%d|%d|%s" % [all.size(), owner_node._cuts, fs, int(wide), tail]
		if key == _roll_of:
			return _roll
		var lines: Array = []
		var spans: Array = owner_node._spans_now()
		for i in spans.size():
			if not bool(spans[i].page):
				lines.append({"span": i, "items": _items(int(spans[i].w0), int(spans[i].w1))})
		var wrapped: Array = []
		var times := PackedFloat32Array()
		for li in lines.size():
			var items: Array = (lines[li] as Dictionary)["items"]
			wrapped.append(_wrap(items, font, fs, wide, gap))
			times.append((float(items[0].word.t0) + float(items.back().word.t1)) * 0.5)
		var needs := PackedFloat32Array()
		for li in range(lines.size() - 1):
			needs.append(float((wrapped[li] as Array).size() + (wrapped[li + 1] as Array).size()) * 0.5 + Subtitles.CREDITS_GAP)
		var pace := Subtitles.credits_pace(times, needs)
		var places := Subtitles.credits_places(times, needs, pace)
		var rows: Array = []
		var line_of: Array = []
		var tops := PackedFloat32Array()
		for li in lines.size():
			var n := (wrapped[li] as Array).size()
			for r in n:
				rows.append((wrapped[li] as Array)[r])
				line_of.append(li)
				tops.append(places[li] - float(n - 1) * 0.5 + float(r))
		_roll_of = key
		_roll = {"rows": rows, "line_of": line_of, "tops": tops, "pace": pace, "lines": lines}
		return _roll

	## Where row [param row] starts, the glitch's sweep at letter [param sweep]: centered on [param cx] by what is
	## written of it and [constant Subtitles.GLITCH_CENTERED] letters of noise.
	func _glitch_x(row: Array, sweep: float, cx: float, font: Font, fs: int, gap: float) -> float:
		return cx - _written(row, sweep + Subtitles.GLITCH_CENTERED, font, fs, gap) * 0.5

	## How wide row [param row] is up to letter [param upto] of its sentence (a fraction of the next letter, and
	## of the gap after a word, counted in), at size [param fs]; the glitch centers a row on it. No gap after
	## the row's last word: its next letter is on the next row, and a trailing gap stands the row off center.
	func _written(row: Array, upto: float, font: Font, fs: int, gap: float) -> float:
		var w := 0.0
		for k in row.size():
			var item: Dictionary = row[k]
			var text: String = item.word.text
			var c0 := int(item.cstart)
			if upto <= float(c0):
				break
			if upto >= float(c0 + text.length()):
				w += item.w + (gap * clampf(upto - float(c0 + text.length()), 0.0, 1.0) if k < row.size() - 1 else 0.0)
				continue
			var face := _face(font, int((item.word as Dictionary).get("emph", 0)))
			for ch in text.length():
				var cw := face.get_string_size(text.substr(ch, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				w += cw * clampf(upto - float(c0 + ch), 0.0, 1.0)
		return w

	## Letter [param ci]'s color (of this sentence), the eye at letter [param ccur], on [param sea] (this
	## line's [method SubtitleSea.line]) in the voice of [param order]: the hue its place and the harmonics
	## cresting there turn it to, lit by how high the water stands there, both settling with distance from
	## the eye ([constant SETTLE]); the letters just said flare. Ahead of the voice it waits dim, faintly
	## tinted, so the coming color is previewed.
	static func _glyph_color(base_hue: float, ci: int, ccur: float, sea: PackedFloat32Array, order := 0) -> Color:
		var d := ccur - float(ci)                       # >0 spoken (behind), <=0 waiting (ahead)
		if d <= 0.0:
			return Color.from_hsv(Scheme.voice_hue(base_hue + float(ci) * HUE_SPAN, order), 0.18, 0.6, 0.92)
		var at := ci * SubtitleSea.STRIDE
		var here := at + SubtitleSea.STRIDE <= sea.size()
		var near := exp(-maxf(d - 1.0, 0.0) / SETTLE)
		var lift := clampf((sea[at] if here else 0.0) / HEIGHT, -1.0, 1.0) * near
		var pull := (sea[at + 1] if here else 0.0) * near
		var hue := Scheme.voice_hue(base_hue + float(ci) * HUE_SPAN + pull + HUE_SWING * lift, order)
		var sat := SAT_CALM + lift * (SAT_CREST if lift > 0.0 else SAT_TROUGH)
		var val := VAL_CALM + lift * (VAL_CREST if lift > 0.0 else VAL_TROUGH)
		var col := Color.from_hsv(hue, sat, clampf(val, 0.0, 1.0))
		var glow := clampf(1.0 - (d - 1.0) / FLARE, 0.0, 1.0)
		return col.lerp(Color.from_hsv(hue, FLARE_SAT, 1.0), glow * FLARE_MIX)

	## The cursor expressed as a character position within the current sentence: the word-level eye
	## (owner._cursor) resolved through the per-word character offsets (item.cstart) the layout carries.
	## Past the last word it reads as the full length so the whole sentence lingers together.
	func _char_cursor(items: Array) -> float:
		if items.is_empty():
			return 0.0
		var cw := int(floor(owner_node._cursor))
		var frac: float = owner_node._cursor - float(cw)
		for it: Variant in items:
			if int(it.idx) == cw:
				return float(it.cstart) + frac * float(String(it.word.text).length())
		var last: Dictionary = items[items.size() - 1]
		if cw < int(items[0].idx):
			return 0.0
		return float(last.cstart) + float(String(last.word.text).length()) + 1.0

	## The current sentence as [{idx (global), word, w (pixel width), cstart}] items. cstart is the word's
	## first-character index within the sentence (words separated by one gap character), so color is keyed
	## on the continuous character sequence.
	func _current_sentence(t: float) -> Array:
	# One rule, shared with the presence ease: see Subtitles.span_at.
		var pos: int = owner_node.span_at(t)
		if pos < 0:
			return []
		var e: Dictionary = owner_node._spans_now()[pos]
		return _items(int(e.w0), int(e.w1))

	## The line of words [param w0] to [param w1], one sentence's, as [method _current_sentence] hands it.
	func _items(w0: int, w1: int) -> Array:
		var all: Array = owner_node.words
		var si := int(all[w0].sentence)
		var out: Array = []
		var cstart := 0
		for k in range(w0, w1 + 1):
			if int(all[k].sentence) == si:
				out.append({"idx": k, "word": all[k], "w": 0.0, "cstart": cstart})
				cstart += String(all[k].text).length() + 1   # +1 for the inter-word gap
		return out

	## The glitch glyphs [param face] can draw, of [constant Subtitles.GLITCH_SIMPLE] and [constant
	## Subtitles.GLITCH_COMPLEX]: a font without box drawing shows none of it rather than tofu.
	func _glitch_set(face: Font) -> Array:
		if _glitch_sets.has(face):
			return _glitch_sets[face]
		var out: Array = []
		for pool: Variant in [Subtitles.GLITCH_SIMPLE, Subtitles.GLITCH_COMPLEX]:
			var kept := ""
			for c: Variant in pool:
				if face.has_char(String(c).unicode_at(0)):
					kept += c
			out.append(kept)
		if String(out[0]).is_empty():
			out[0] = "#*+=-/\\|"
		_glitch_sets[face] = out
		return out

	## The size and rows a line is drawn in at scale [param k], no row wider than [param max_w] with [param gap] between its
	## words: `{fs, lines}`. Wrapped onto up to MAX_LINES rows before it shrinks toward MIN_FS; a word wider than the area alone
	## shrinks the line past that until it fits.
	func fit_line(items: Array, font: Font, k: float, max_w: float, gap: float) -> Dictionary:
		var fs := int(round(BASE_FS * k))
		var min_fs := int(round(MIN_FS * k))
		var step := maxi(1, int(round(2.0 * k)))
		var lines := _wrap(items, font, fs, max_w, gap)
		while fs > min_fs and (lines.size() > MAX_LINES or _widest(lines, gap) > max_w):
			fs -= step
			lines = _wrap(items, font, fs, max_w, gap)
		while fs > 6 and _widest(lines, gap) > max_w:
			fs -= 1
			lines = _wrap(items, font, fs, max_w, gap)
		return {"fs": fs, "lines": lines}

	## The widest of [param lines]' rows: its words' widths and [param gap] between each two.
	static func _widest(lines: Array, gap: float) -> float:
		var most := 0.0
		for row: Variant in lines:
			var w := -gap
			for item: Variant in row:
				w += float(item.w) + gap
			most = maxf(most, w)
		return most

	## The word reveal ([constant Subtitles.REVEALS] `word`): the word being said ([method Subtitles.word_at]) alone, where a
	## karaoke line goes, at its size, on its plate ([method Subtitles.text_area]).
	func _draw_word() -> void:
		var t: float = owner_node._seen()
		var at := Subtitles.word_at(owner_node.words, t)
		var wi := int(at[0])
		if wi < 0 or not owner_node.word_captioned(wi, t):
			return
		var word: Dictionary = owner_node.words[wi]
		var text := Subtitles.word_shown(String(word.get("text", "")))
		var frame: Rect2 = owner_node.frame_rect if owner_node.frame_rect.has_area() else get_viewport_rect()
		var box := Subtitles.text_area(frame)
		var face := _face(get_theme_default_font(), int(word.get("emph", 0)))
		var k: float = box["k"]
		var fs := word_size(face, text, k, float(box["max_w"]))
		var w := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var a := float(at[1])
		var order := owner_node.voice_order(String(word.get("speaker", "")))
		var col := Color.from_hsv(Scheme.voice_hue(_harmonic_hue(), order), 0.26, 1.0, a)
		var pad: float = box["pad"]
		var pos := Vector2(float(box["cx"]) - w * 0.5, float(box["base_y"]))
		# ...on the line's own plate, as the karaoke sets a line
		draw_rect(Rect2(pos.x - pad, pos.y - float(fs) - 4.0 * k, w + pad * 2.0, float(fs) + 14.0 * k),
			Color(0.04, 0.04, 0.05, 0.72 * a), true)
		draw_string(face, pos + Vector2(1.5 * k, 1.5 * k), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.85 * a))
		draw_string(face, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

	## The voices reveal ([constant Subtitles.REVEALS] `voices`): each voice heard most its group of words being said ([method
	## Subtitles.chunk_at]), at its own place ([method Subtitles.voice_place]), on its plate, in its own hue: a word said lit, one
	## yet to be said faint in its place.
	func _draw_voices() -> void:
		var t: float = owner_node._seen()
		var lists: Array = owner_node.heard_lists()
		var chunks: Array = owner_node.heard_chunks()
		var times: Array = owner_node.heard_times()
		var places: PackedInt32Array = owner_node.heard_places()
		var frame: Rect2 = owner_node.frame_rect if owner_node.frame_rect.has_area() else get_viewport_rect()
		var box := Subtitles.text_area(frame)
		var k: float = box["k"]
		var pad: float = box["pad"]
		var area: Rect2 = box["area"]
		var plain := get_theme_default_font()
		for i in lists.size():
			var list: Array = lists[i]
			var starts: PackedInt32Array = chunks[i]
			var at := Subtitles.chunk_at(times[i][0], times[i][1], t)
			var c := int(at[0])
			if c < 0:
				continue
			var w0 := starts[c]
			var w1 := (starts[c + 1] if c + 1 < starts.size() else list.size()) - 1
			var texts := PackedStringArray()
			for wi in range(w0, w1 + 1):
				texts.append(Subtitles.word_shown(String((list[wi] as Dictionary).get("text", ""))))
			var fs := word_size(plain, " ".join(texts), k * Subtitles.VOICE_FS, area.size.x * 0.62)
			var gap := plain.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var widths := PackedFloat32Array()
			var w := -gap
			for j in texts.size():
				var face := _face(plain, int((list[w0 + j] as Dictionary).get("emph", 0)))
				widths.append(face.get_string_size(texts[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
				w += gap + widths[j]
			var a := float(at[1])
			var hue := Scheme.voice_hue(_harmonic_hue(), i)
			var pos := Subtitles.voice_place(places[i], w, box)
			draw_rect(Rect2(pos.x - pad, pos.y - float(fs) - 4.0 * k, w + pad * 2.0, float(fs) + 14.0 * k),
				Color(0.04, 0.04, 0.05, 0.72 * a), true)
			var x := pos.x
			for j in texts.size():
				var word: Dictionary = list[w0 + j]
				var said := t >= float(word.get("t0", 0.0)) - Subtitles.WORD_EARLY
				var wa := a * (1.0 if said else Subtitles.VOICE_AHEAD)
				var face := _face(plain, int(word.get("emph", 0)))
				var at_x := Vector2(x, pos.y)
				draw_string(face, at_x + Vector2(1.5 * k, 1.5 * k), texts[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
					Color(0, 0, 0, 0.85 * wa))
				draw_string(face, at_x, texts[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
					Color.from_hsv(hue, 0.3, 1.0, wa) if said else Color(1, 1, 1, wa))
				x += widths[j] + gap

	## The size the word reveal sets [param text] in at scale [param k]: a karaoke line's ([constant BASE_FS]), or smaller where
	## the word would be wider than [param max_w].
	static func word_size(face: Font, text: String, k: float, max_w: float) -> int:
		var fs := int(round(BASE_FS * k))
		while fs > 6:
			var w := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if w <= max_w:
				break
			fs = maxi(6, mini(fs - 1, int(floor(float(fs) * max_w / w))))
		return fs

	## Greedy wrap into rows that fit max_w at the given font size, [param gap] between words; also fills each item's pixel width.
	func _wrap(items: Array, font: Font, fs: int, max_w: float, gap: float) -> Array:
		var lines: Array = []
		var row: Array = []
		var used := -gap
		for item: Variant in items:
	# Measured in the face it will be drawn in: an emboldened word is wider than the plain one and
	# the plate is sized from these numbers.
			item.w = _face(font, int((item.word as Dictionary).get("emph", 0))).get_string_size(
				item.word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if used + gap + item.w > max_w and not row.is_empty():
				lines.append(row)
				row = []
				used = -gap
			row.append(item)
			used += gap + item.w
		if not row.is_empty():
			lines.append(row)
		return lines

	func _harmonic_hue() -> float:
		var sig: PackedFloat32Array = owner_node.song.harmonic_signature() if owner_node.song != null \
			else Spectrum.harmonic_signature()
		if sig.size() >= 12:
			var best := 0
			for i in 12:
				if sig[i] > sig[best]:
					best = i
			var target := float(best) / 12.0
			var d := fposmod(target - owner_node._hue_sm + 0.5, 1.0) - 0.5
			owner_node._hue_sm = fposmod(owner_node._hue_sm + d * 0.03, 1.0)
		return owner_node._hue_sm
