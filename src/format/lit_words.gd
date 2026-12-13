extends RefCounted
class_name LitWords

## LitWords - words lit as a voice says them, letter by letter: each letter in a hue of its own the moment it is said, cooling
## back to ink by the clock alone ([method BookKit.trail]), through a pause and through words nothing shows. What is lit comes of
## a reading ([method WordsRead.trail]); a page, a screen, whatever shows the words, asks [method letter] how lit each is and
## [method color] in what. Null where nothing is read.
##
## Test: tests/format/lit_words_unit.gd, tests/legacy/bespoke/book_trail_unit.gd.

## The words said and still cooling: a word -> when it was said (from, to), the last time it was.
var said := {}
## The word being said (-1 where what is said is not shown here), when it is, and how far through it the eye has come (0 to 1).
var front := -1
var span := Vector2.ZERO
var frac := 0.0
## The clock it is all at.
var now := 0.0
## Where each word's letters begin in the running text, whose voice says it (its place among the voices), and the hue the text
## begins at.
var char0 := PackedInt32Array()
var voice_of := PackedInt32Array()
var hue0 := 0.0


## Session [param seed]'s hue: what its text begins at.
static func hue_of(seed: int) -> float:
	return float(hash([seed, "hue"]) & 0xFFFF) / 65535.0


## Whether anything is lit.
func any() -> bool:
	return front >= 0 or not said.is_empty()


## Whether any letter of word [param i] may be.
func lights(i: int) -> bool:
	return i == front or said.has(i)


## How lit letter [param k] of the [param n] of word [param i] is, 0 to 1: cooling since the voice passed it; in the word being
## said, only as far as it has come - past it, what an earlier saying of the word left.
func letter(i: int, k: int, n: int) -> float:
	var at := (float(k) + 0.5) / float(maxi(n, 1))
	var g := BookKit.trail(at, said[i], now) if said.has(i) else 0.0
	if i == front and at <= frac:
		g = maxf(g, BookKit.trail(at, span, now))
	return g


## The color letter [param k] of word [param i] is lit in, at [param value]: its voice's hue stepping along the text, its
## saturation the subtitles' wave (two slow incommensurate ripples).
func color(i: int, k: int, value: float) -> Color:
	var at := char0[i] + k if i < char0.size() else k
	var hue := Scheme.voice_hue(hue0 + float(at) * BookKit.HUE_STEP, voice_of[i] if i < voice_of.size() else 0)
	var wave := 0.5 + 0.35 * sin(float(at) * 0.21 - now * 0.9) + 0.15 * sin(float(at) * 0.36 + now * 0.45)
	return Color.from_hsv(hue, lerpf(0.45, 0.9, clampf(wave, 0.0, 1.0)), value)


## Whether it lights what [param o] does.
func same(o: LitWords) -> bool:
	return o != null and said == o.said and front == o.front and span == o.span and frac == o.frac and now == o.now \
		and char0 == o.char0 and voice_of == o.voice_of and hue0 == o.hue0
