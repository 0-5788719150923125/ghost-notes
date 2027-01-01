extends Node

## Test for when the karaoke line is on screen. What is asserted is the shape of the presence envelope:
##   nothing on screen during a long silence before the first word (the line must not sit through an
##   intro, plate and all);
##   the line arriving shortly before it is spoken, not minutes early;
##   the line leaving shortly after the last word rather than hanging through the outro;
##   and no blink across an ordinary gap between two sentences.
##
## One rule decides what is on screen: the presence ease and the draw must agree through a pause longer
## than 1.2 s inside a sentence (a colon's clause pause once pause_scale stretches it), or the line
## flickers. The second half of this test asks both paths the same questions through a long internal
## pause; its control is a real silence between sentences, which must still go dark. Asking only the
## presence path would pass with the bug live.
##
## The format's say ([member Subtitles.captions]; the letter captions only what cannot be read on its
## page): a line the format does not caption goes dark and the one after, captioned, is on again; the
## control is the same line with no format asked, on. The line drawn is never the uncaptioned one, not even as the line before it
## lingers and fades.
##
## The words a format lights on a page of its own ([member Subtitles.on_page]; a book read from): in no line, the speaker's own
## words round them in the same sentence a line by themselves, for a line, a word and the credits alike (control: no format
## asked, the whole sentence is one line).
##
## Said in another language ([member Subtitles.other]), a line is shown where the written one it is said for would be and nowhere
## else: with none captioned none of it is, with one captioned that one alone, a page's words in no line (control: with no format
## asked, all of it).
##
## Run inside a real boot (the overlay is a CanvasLayer, and Subtitles reads the Spectrum autoload):
##   tests/run_boot_probe.sh tests/show/subtitle_presence_check.gd 90

var _fails: Array = []


## The reveal whose line's presence is held, set on each instance: the show's own (the author's settings) may be another.
const LINE := "karaoke"


func _ready() -> void:
	var subs := Subtitles.new()
	subs.reveal = LINE
	# Two sentences: one at 5.0-6.1s (after a 5s intro), the next at 6.5-9.0s, then a long tail of
	# nothing, the shape of a bookended take.
	subs.words = [
		{"text": "This", "t0": 5.00, "t1": 5.30, "sentence": 0},
		{"text": "one", "t0": 5.30, "t1": 5.60, "sentence": 0},
		{"text": "is", "t0": 5.60, "t1": 5.85, "sentence": 0},
		{"text": "yours.", "t0": 5.85, "t1": 6.10, "sentence": 0},
		{"text": "The", "t0": 6.50, "t1": 6.70, "sentence": 1},
		{"text": "lake", "t0": 6.70, "t1": 7.10, "sentence": 1},
		{"text": "is", "t0": 7.10, "t1": 7.40, "sentence": 1},
		{"text": "a", "t0": 7.40, "t1": 7.55, "sentence": 1},
		{"text": "church.", "t0": 7.55, "t1": 9.00, "sentence": 1},
	]

	# --- the intro: nothing at all until the line is nearly due ---
	_off(subs, 0.0, "the very start of a 5s intro")
	_off(subs, 2.0, "two seconds into the intro")
	_off(subs, 4.0, "one second before the first word - still outside LEAD (%.1fs)"
		% Subtitles.LEAD)
	_on(subs, 4.5, "half a second before the first word - inside LEAD")

	# --- speaking ---
	_on(subs, 5.0, "the first word")
	_on(subs, 6.0, "mid first sentence")

	# --- the seam between two sentences must NOT blink ---
	_on(subs, 6.2, "in the 0.4s gap between sentences - a blink here would be worse "
		+ "than the bug being fixed")
	_on(subs, 6.5, "the second sentence's first word")
	_on(subs, 8.0, "mid second sentence")

	# --- the outro: gone shortly after the last word ---
	_on(subs, 9.2, "just after the last word, still within HANG (%.1fs)" % Subtitles.HANG)
	_off(subs, 10.0, "one second after the last word - past HANG")
	_off(subs, 12.0, "well into the outro")
	_off(subs, 15.0, "the end of the outro")

	# --- and the ease actually eases, rather than snapping ---
	_check_ease(subs)

	# One sentence, spoken either side of a 1.8s pause where the colon is. Both paths are asked every 50ms
	# right through it: the drawn line must stay the same five words the whole way.
	var colon := Subtitles.new()
	colon.reveal = LINE
	add_child(colon)
	colon.words = [
		{"text": "men", "t0": 1.00, "t1": 1.30, "sentence": 0},
		{"text": "are", "t0": 1.30, "t1": 1.55, "sentence": 0},
		{"text": "not:", "t0": 1.55, "t1": 2.00, "sentence": 0},
		{"text": "it", "t0": 3.80, "t1": 4.00, "sentence": 0},
		{"text": "felt", "t0": 4.00, "t1": 4.40, "sentence": 0},
	]
	var dark := 0
	var thin := 0
	var t := 2.0
	while t < 3.8:
		if colon._presence_target(t) < 0.5:
			thin += 1
		if colon._overlay._current_sentence(t).size() != 5:
			dark += 1
		t += 0.05
	print("subtitle_presence_check: through a 1.8s pause inside a sentence - %d instants with "
		% dark + "no line to draw, %d with the plate faded out" % thin)
	if dark > 0:
		_fails.append("colon: the drawn line vanished at %d instants inside one sentence - "
			% dark + "that is the reported flicker")
	if thin > 0:
		_fails.append("colon: presence dropped at %d instants inside one sentence" % thin)
	# The control: the fix must not become "the line never leaves": a genuine silence between two
	# sentences, longer than HANG + LEAD, must still clear the frame.
	colon.words = [
		{"text": "one.", "t0": 1.00, "t1": 1.50, "sentence": 0},
		{"text": "two.", "t0": 5.00, "t1": 5.50, "sentence": 1},
	]
	var cleared := false
	t = 1.5
	while t < 5.0:
		if colon._presence_target(t) < 0.5 and colon._overlay._current_sentence(t).is_empty():
			cleared = true
			break
		t += 0.05
	print("subtitle_presence_check: a 3.5s silence BETWEEN sentences clears the frame: %s"
		% ("yes at t=%.2f" % t if cleared else "NO"))
	if not cleared:
		_fails.append("control: a 3.5s silence between sentences never cleared the line - the "
			+ "rule now holds a line on screen through anything")
	colon.queue_free()

	# --- the format's say: a line it does not caption is dark, the next it does is on ---
	var asked := Subtitles.new()
	asked.reveal = LINE
	add_child(asked)
	asked.words = [
		{"text": "Written", "t0": 1.00, "t1": 1.40, "sentence": 0},
		{"text": "here.", "t0": 1.40, "t1": 1.80, "sentence": 0},
		{"text": "Thought", "t0": 2.20, "t1": 2.60, "sentence": 1},
		{"text": "aloud.", "t0": 2.60, "t1": 3.00, "sentence": 1},
	]
	var unasked := asked._presence_target(1.5)
	asked.captions = func(w0: int, _w1: int, _t: float) -> bool: return w0 >= 2
	var written_off := asked._presence_target(1.5)
	var thought_on := asked._presence_target(2.5)
	print("subtitle_presence_check: a line the format does not caption %.0f, the next it does %.0f, asked of no format %.0f"
		% [written_off, thought_on, unasked])
	if written_off != 0.0 or thought_on != 1.0:
		_fails.append("a format's say: the line it does not caption is %.0f, the one it does %.0f" % [written_off, thought_on])
	if unasked != 1.0:
		_fails.append("control: with no format asked, a line being spoken is %.0f" % unasked)
	# ...and at the seam after a captioned line, that line is the one drawn, then none: never the one written
	asked.captions = func(w0: int, _w1: int, _t: float) -> bool: return w0 < 2
	var drawn := {}
	for i in 60:
		for item: Variant in asked._overlay._current_sentence(1.5 + float(i) * 0.02):
			drawn[int(item.idx)] = true
	if drawn.keys() != [0, 1]:
		_fails.append("a format's say: the words drawn round a line it does not caption are %s, not the line before's"
			% [drawn.keys()])
	asked.queue_free()
	_check_on_page()
	_check_other()

	subs.queue_free()
	if _fails.is_empty():
		print("subtitle_presence_check: ALL OK")
		get_tree().quit()
		return
	print("subtitle_presence_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)


## Two lines said in another language, in more words than they are written in, each from where its written one begins.
func _check_other() -> void:
	var subs := Subtitles.new()
	subs.reveal = LINE
	add_child(subs)
	subs.words = [
		{"text": "You", "t0": 1.00, "t1": 1.40, "sentence": 0},
		{"text": "moved.", "t0": 1.40, "t1": 1.80, "sentence": 0},
		{"text": "Stay.", "t0": 6.00, "t1": 6.40, "sentence": 1},
	]
	subs.other = []
	for w: Array in [["Y", 1.0, 0], ["tú", 1.3, 0], ["te", 1.6, 0], ["moviste.", 1.9, 0], ["Quédate", 6.0, 1], ["aquí.", 6.4, 1]]:
		subs.other.append({"text": w[0], "t0": w[1], "t1": float(w[1]) + 0.3, "sentence": w[2]})
	subs.show_other()
	var shown := func() -> Array: return [subs._shown_in._presence_target(2.0), subs._shown_in._presence_target(6.2)]
	var all: Array = shown.call()
	# (the format may be asked after they are put up)
	subs.captions = func(_w0: int, _w1: int, _t: float) -> bool: return false
	var none: Array = shown.call()
	subs.captions = func(w0: int, w1: int, _t: float) -> bool: return w0 == 2 and w1 == 2
	var second: Array = shown.call()
	subs.captions = Callable()
	subs.on_page = func(w: int) -> bool: return w < 2
	var read: Array = shown.call()
	print("subtitle_presence_check: said in another language - none captioned %s, the second %s, the first on a page %s, asked of no format %s"
		% [none, second, read, all])
	if none != [0.0, 0.0] or second != [0.0, 1.0] or read != [0.0, 1.0]:
		_fails.append("another language is not shown as the written lines are: %s, %s, %s" % [none, second, read])
	if all != [1.0, 1.0]:
		_fails.append("control: with no format asked, another language's lines are %s" % [all])
	subs.queue_free()


## A sentence read off a page but for its last three words, after one of the speaker's own.
func _check_on_page() -> void:
	var subs := Subtitles.new()
	subs.reveal = LINE
	add_child(subs)
	var k := 0
	for text: String in ["Turn", "there.", "And", "he", "wept,", "he", "really", "did."]:
		subs.words.append({"text": text, "t0": 1.0 + k * 0.5, "t1": 1.45 + k * 0.5, "sentence": 0 if k < 2 else 1})
		k += 1
	var shown := func(from: float, to: float) -> Array:
		var out := {}
		var t := from
		while t < to:
			for item: Variant in subs._overlay._current_sentence(t):
				out[int(item.idx)] = true
			t += 0.02
		return out.keys()
	if shown.call(2.1, 5.0) != [2, 3, 4, 5, 6, 7]:
		_fails.append("control: with no page, the sentence is one line (%s)" % [shown.call(2.1, 5.0)])
	subs.on_page = func(w: int) -> bool: return w >= 2 and w <= 4
	if shown.call(0.5, 6.0) != [0, 1, 5, 6, 7]:
		_fails.append("on a page: the words drawn are %s, not the speaker's own" % [shown.call(0.5, 6.0)])
	_off(subs, 3.2, "the page's words are being read, the line before gone")
	_on(subs, 3.6, "the speaker's own words after the page's, in the same sentence")
	if subs.word_captioned(3, 2.6) or not subs.word_captioned(6, 4.1):
		_fails.append("on a page: one word at a time shows the page's, or not the speaker's own")
	var lay: Dictionary = subs._overlay._credits_layout(subs._overlay.get_theme_default_font(), 30, 900.0, 14.0)
	var rolled: Array = []
	for line: Variant in lay["lines"]:
		for item: Variant in line["items"]:
			rolled.append(int(item.idx))
	if rolled != [0, 1, 5, 6, 7]:
		_fails.append("on a page: the credits roll words %s, not the speaker's own" % [rolled])
	# the page's say changed: cut again only once told so
	subs.on_page = func(_w: int) -> bool: return false
	if shown.call(2.1, 5.0) != [2, 3, 4, 5, 6, 7]:
		_fails.append("on a page: a page that reads none of them leaves the sentence one line")
	print("subtitle_presence_check: a sentence partly read off a page - the speaker's own words alone are drawn")
	subs.queue_free()


func _on(subs: Subtitles, t: float, why: String) -> void:
	if subs._presence_target(t) < 0.5:
		_fails.append("t=%.2fs should SHOW the line: %s" % [t, why])


func _off(subs: Subtitles, t: float, why: String) -> void:
	if subs._presence_target(t) > 0.5:
		_fails.append("t=%.2fs should show NOTHING: %s" % [t, why])


## Presence is eased, not switched: stepping the real _process arithmetic from 0 toward 1 must take a
## handful of frames, or the line pops on at full brightness.
func _check_ease(subs: Subtitles) -> void:
	var p := 0.0
	var dt := 1.0 / 60.0
	var frames := 0
	while p < 0.9 and frames < 600:
		p = lerpf(p, 1.0, 1.0 - exp(-dt / maxf(0.01, Subtitles.FADE)))
		frames += 1
	var secs := float(frames) * dt
	print("subtitle_presence_check: fade to 90%% takes %.2fs over %d frames" % [secs, frames])
	if frames < 5:
		_fails.append("ease: presence reached full in %d frames - that is a pop, not a fade"
			% frames)
	if secs > 1.5:
		_fails.append("ease: %.2fs to fade in is sluggish; the line would trail the voice" % secs)
