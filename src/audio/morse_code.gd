extends RefCounted
class_name MorseCode

## MorseCode - words as International Morse: what is written becomes the marks a key makes, and the marks a tone.
##
## Times are in dots, the code's own unit: a dash is three, the quiet inside a letter one, between letters three, between words
## seven ([method keyed]). How long a dot lasts is the speed's ([method dot]: words a minute, the word PARIS). [method tone] makes
## any stretch of a message alone, from its place in the message and nothing kept: the samples are the same however they are asked
## for.
##
## Said by a place ([SynthPlace], the part `morse`: a message sent over and over) and by a voice ([MorseVoice]: a script read
## in it).
##
## Test: tests/audio/morse_code_unit.gd.

const SIGNS := {
	"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....", "I": "..", "J": ".---",
	"K": "-.-", "L": ".-..", "M": "--", "N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.", "S": "...", "T": "-",
	"U": "..-", "V": "...-", "W": ".--", "X": "-..-", "Y": "-.--", "Z": "--..",
	"0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-", "5": ".....", "6": "-....", "7": "--...", "8": "---..",
	"9": "----.",
	".": ".-.-.-", ",": "--..--", "?": "..--..", "'": ".----.", "!": "-.-.--", "/": "-..-.", "(": "-.--.", ")": "-.--.-",
	"&": ".-...", ":": "---...", ";": "-.-.-.", "=": "-...-", "+": ".-.-.", "-": "-....-", "\"": ".-..-.", "@": ".--.-.",
	"À": ".--.-", "Å": ".--.-", "Ä": ".-.-", "È": ".-..-", "É": "..-..", "Ñ": "--.--", "Ö": "---.", "Ü": "..--"}
const DASH := 3.0
const LETTER := 3.0
const WORD := 7.0
## How long a mark takes to come in and to go out (s), so a key is heard and never a click.
const EDGE := 0.006


## A message as a key sends it, in dots: when each mark begins and ends, each word's first mark to its last (one with no sign at
## all, an empty span where it would be), and how long it all is.
class Keyed:
	var begins := PackedFloat32Array()
	var ends := PackedFloat32Array()
	var words := PackedVector2Array()
	var length := 0.0


## [param text] keyed, its words parted by any space.
static func keyed(text: String) -> Keyed:
	var out := Keyed.new()
	var t := 0.0
	for word in _words(text):
		var first := -1.0
		for c in word:
			var sign := String(SIGNS.get(c, ""))
			if sign.is_empty():
				continue
			if first >= 0.0:
				t += LETTER
			elif t > 0.0:
				t += WORD
			for i in sign.length():
				t += 0.0 if i == 0 else 1.0
				first = t if first < 0.0 else first
				out.begins.append(t)
				t += DASH if sign[i] == "-" else 1.0
				out.ends.append(t)
		out.words.append(Vector2(first, t) if first >= 0.0 else Vector2(t, t))
	out.length = t
	return out


## [param text] as it is written down in Morse: letters apart by a space, words by a stroke.
static func written(text: String) -> String:
	var out := PackedStringArray()
	for word in _words(text):
		var signs := PackedStringArray()
		for c in word:
			if SIGNS.has(c):
				signs.append(String(SIGNS[c]))
		if not signs.is_empty():
			out.append(" ".join(signs))
	return " / ".join(out)


## How long a dot is (s) at [param speed] words a minute.
static func dot(speed: float) -> float:
	return 1.2 / maxf(speed, 1.0)


## [param n] samples of [param message] at [param rate], from [param at] seconds into it: a tone of [param hz] while the key is
## down, [param one] seconds to a dot. Empty where the key is up throughout.
static func tone(message: Keyed, one: float, hz: float, at: float, n: int, rate: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var until := at + n / rate
	var k := message.ends.bsearch(at / one)
	while k < message.begins.size() and message.begins[k] * one < until:
		var from := message.begins[k] * one
		var to := message.ends[k] * one
		var edge := minf(EDGE, (to - from) * 0.5)
		if out.is_empty():
			out.resize(n)
		for i in range(maxi(0, ceili((from - at) * rate)), mini(n, ceili((to - at) * rate))):
			var t := at + i / rate
			var e := minf(minf(t - from, to - t) / edge, 1.0)
			out[i] = e * e * (3.0 - 2.0 * e) * sin(TAU * hz * t)
		k += 1
	return out


static func _words(text: String) -> PackedStringArray:
	return text.to_upper().replace("’", "'").replace("\n", " ").replace("\t", " ").split(" ", false)
