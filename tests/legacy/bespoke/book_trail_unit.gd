extends "res://tests/unit_ok_case.gd"

## book_trail_unit - the words a page lights as they are said always cool back to ink ([method BookKit.trail], [method
## TypesetPages.trail], [BookPagePart]'s highlight; a web page's, [method WebPage.Lit.letter]), with no renderer.
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=book_trail_unit`)
##
## A reading of six printed words on two pages, then a long aside no page prints with a pause in it, two of the words read again,
## and silence - every word of it there from the start, as a reading arrives ahead of its voice. At every moment:
##
## - No letter is lit past what the clock leaves of the last time it was said (control: a word's first start taken with its last
##   end, which is ahead of the voice, holds its last letters lit).
## - A letter never brightens but as the voice reaches it: none comes back after a pause.
## - Once the trail is over each page is settled, in the aside and at the end: nothing lit, nothing that changes with the clock.
## - A web page's word being said, the voice gone quiet on it, cools the same (control: at the moment it is said it is lit).

const STEP := 0.05
const LETTERS := 9
## Each word heard: the printed word it is (-1 for none), when it begins and ends.
const HEARD := [[0, 0.0, 0.4], [1, 0.5, 0.9], [2, 1.0, 1.4], [3, 1.5, 1.9], [4, 2.0, 2.4], [5, 2.5, 2.9],
	[-1, 5.8, 6.2], [-1, 6.3, 6.7], [-1, 20.0, 20.4], [1, 30.0, 30.4], [2, 30.5, 30.9], [-1, 34.0, 34.4], [4, 36.0, 36.5]]
const END := 52.0


## What stands in for the subtitles: the words heard, the clock and the eye on them.
class SaidWords:
	extends RefCounted
	var words: Array = []
	var at := 0.0
	## A line's own presence, gone in a pause: no part of the trail.
	var presence := 0.0

	func now() -> float:
		return at

	func cursor() -> float:
		for k in words.size():
			var w: Dictionary = words[k]
			if at < float(w["t0"]):
				return float(k) - 0.001 if k > 0 else 0.0
			if at < float(w["t1"]):
				return float(k) + (at - float(w["t0"])) / (float(w["t1"]) - float(w["t0"]))
		return float(words.size())


func _init() -> void:
	print("book_trail_unit")
	_pages()
	_web()
	print("book_trail_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _pages() -> void:
	var voice := SaidWords.new()
	var part := BookPagePart.new()
	var pages := TypesetPages.new()
	pages.subs = voice
	pages.layout = BookLayout.new()
	pages.layout.pages = [{"words": [0, 1, 2]}, {"words": [3, 4, 5]}]
	part.pages = pages
	for h: Array in HEARD:
		voice.words.append({"t0": h[1], "t1": h[2]})
		pages.map.append(int(h[0]))
	var over := 0.0
	var rose := 0.0
	var most := 0.0
	var mixed := 0.0
	var unsettled := PackedStringArray()
	var was := {}
	for s in int(END / STEP):
		voice.at = float(s) * STEP
		var r := pages.reading()
		var trail := pages.trail(r.sub, voice.at)
		for page in 2:
			var hl := part._highlight_for(page, r, trail, voice.at)
			var last := -INF
			for i in range(page * 3, page * 3 + 3):
				for k in LETTERS:
					var g := BookPagePart._letter_lit(hl, i, k, LETTERS) if BookPagePart._word_lit(hl, i) else 0.0
					var said := _said(i, k, voice.at)
					last = maxf(last, said)
					# (a frame of the page is a twentieth of a second, its eased cursor a fiftieth of a word)
					var left := exp(-maxf(voice.at - said - STEP, 0.0) / BookKit.TRAIL_TAU) if said > -INF else 0.0
					over = maxf(over, g - left)
					if voice.at - said > STEP * 2.0:
						rose = maxf(rose, g - float(was.get([i, k], 0.0)))
					was[[i, k]] = g
					most = maxf(most, g)
					if i == 1 and voice.at > 15.0 and voice.at < 29.0:
						mixed = maxf(mixed,
							BookKit.trail((float(k) + 0.5) / LETTERS, Vector2(HEARD[1][1], HEARD[9][2]), voice.at))
			if voice.at - last > BookKit.TRAIL_OVER + 1.0 and hl.size() > 1:
				unsettled.append("page %d at %.1f" % [page, voice.at])
	_ok(most > 0.95, "a word is lit as it is said (%.2f)" % most)
	_ok(over < 0.02, "no letter is lit past what the clock leaves of when it was last said (%.3f over)" % over)
	_ok(mixed > 0.95, "control: a word's first start with its last end, still to come, holds a letter lit (%.2f)" % mixed)
	_ok(rose < 0.001, "no letter brightens but as the voice reaches it (%.3f)" % rose)
	_ok(unsettled.is_empty(), "a page whose trail is over is settled (%s)" % ", ".join(unsettled.slice(0, 4)))
	part.free()


## When letter [param k] of printed word [param i] was last passed by [param now], -INF for never.
func _said(i: int, k: int, now: float) -> float:
	var out := -INF
	for h: Array in HEARD:
		var t := lerpf(h[1], h[2], (float(k) + 0.5) / LETTERS)
		if int(h[0]) == i and t <= now + STEP:
			out = t
	return out


func _web() -> void:
	var lit := WebPage.Lit.new()
	lit.times = {7: Vector2(1.0, 1.5)}
	lit.cur = 7
	lit.frac = 1.0
	lit.now = 1.5
	_ok(lit.letter(7, 0.95) > 0.95, "control: a web page's word is lit as it is said")
	lit.now = 1.5 + BookKit.TRAIL_OVER
	_ok(lit.letter(7, 0.95) < 0.02, "a web page's last word cools though the voice has not left it (%.3f)" % lit.letter(7, 0.95))
	lit.frac = 0.5
	_ok(lit.letter(7, 0.95) == 0.0, "a letter not yet reached is ink")
