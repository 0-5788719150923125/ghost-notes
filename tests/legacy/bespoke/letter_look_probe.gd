extends Node

## Not a test. Drives a real letter-format session ([LetterPart]) over a letter with a synthetic voice ([method
## DeskScript.rehearsal] over [method LetterScript.parse]: every spoken word at a steady pace, and the rests the letter
## asks the voice for) and writes PNGs to look at.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/legacy/bespoke/letter_look_probe.gd 400 \
##       --out <dir>/l --letter <a letter .md> [--svgs <key -> svg .json>] [--ink <typeset answer .json>] \
##       [--picture <png>] [--seed N] [--hand kalam] [--things mug,dog_tag] [--light lamplight] [--shafts k=v,...] [--air a,b] [--card 'a\nb'] \
##       --times 3,8,20 [--every S] [--page 1] [--words W]
##
## `--svgs` and `--ink` are what the Letter card would hand it (a sketch's drawing by its key, and hosts/math/typeset.py's answer
## for them); `--picture` stands in for every picture the letter shows. `--every S` photographs every S seconds to the end instead
## of `--times`; `--page 1` also writes the flat pad texture beside each frame. `--words W` reads at W seconds a word (0.32 by
## default). `--things` is what the Props card chose for the desk; `--light`, `--bright`, `--shafts`, `--air` and `--heard` the
## Environment card's (tests/world/environment_flags.gd; no light: the seed's); `--card` what is written on its index cards (`\n`
## a new line). `--make <prop.json>` keeps that prop in a library of the probe's own and plays the desk's books by it
## (tests/legacy/bespoke/probe_make.gd). It asserts only that a frame is not uniform.

const W := 1280
const H := 720
const DT := 1.0 / 30.0
const SENTENCE := 0.35

var _out := "user://letter"
var _letter := ""
var _svgs := ""
var _ink := ""
var _picture := ""
var _seed := 7
var _hand := Handwriting.DEFAULT
var _times: Array = [3.0, 10.0]
var _every := 0.0
var _page := false
var _word := 0.32
var _flat := 0
var _things: Variant = null
var _environment := {}             # the Environment card's block ([Surroundings]): --light, --bright, --shafts, --air, --heard

const EnvFlags := preload("res://tests/world/environment_flags.gd")
const ProbeMake := preload("res://tests/legacy/bespoke/probe_make.gd")
var _card := ""
var _make := ""                    # a .prop.json kept in the probe's own library and played by the desk's books
var _top := {}                     # the desk itself as the Props card sets it (data/forms/desk.json): `--top made=stone,wood=#7f8a92`


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if i + 1 >= args.size():
			break
		match args[i]:
			"--out": _out = args[i + 1]
			"--letter": _letter = args[i + 1]
			"--svgs": _svgs = args[i + 1]
			"--ink": _ink = args[i + 1]
			"--picture": _picture = args[i + 1]
			"--seed": _seed = int(args[i + 1])
			"--hand": _hand = args[i + 1]
			"--every": _every = float(args[i + 1])
			"--page": _page = args[i + 1] == "1"
			"--words": _word = float(args[i + 1])
			"--things": _things = Array(String(args[i + 1]).split(",", false))
			"--make": _make = args[i + 1]
			"--top": _top = ProbeMake.fields_of(args[i + 1])
			"--light", "--bright", "--shafts", "--fog", "--air", "--heard": EnvFlags.take(_environment, args[i], args[i + 1])
			"--card": _card = String(args[i + 1]).c_unescape()
			"--times":
				_times = []
				for s in String(args[i + 1]).split(","):
					_times.append(float(s))
	var source := FileAccess.get_file_as_string(_letter)
	if source.is_empty():
		print("letter_look_probe: no letter at '%s'" % _letter)
		get_tree().quit(2)
		return
	var svgs: Variant = JSON.parse_string(FileAccess.get_file_as_string(_svgs)) if not _svgs.is_empty() else {}
	var ink: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ink)) if not _ink.is_empty() else {}
	var pictures := {}
	if not _picture.is_empty():
		for s: Variant in LetterScript.parse(source, _seed)["spans"]:
			if String((s as Dictionary)["kind"]) == "image":
				pictures[String(s["key"])] = _picture
	var letter := {"seed": _seed, "hand": _hand, "svgs": svgs if svgs is Dictionary else {},
		"ink": ink if ink is Dictionary else {}, "pictures": pictures}
	if _things is Array:
		letter["things"] = _things
	if not _top.is_empty():
		letter["top"] = _top
	if not _make.is_empty():
		var choice := ProbeMake.keep(_make)
		if not choice.is_empty():
			letter["makes"] = {"books": choice}
	if not _card.is_empty():
		letter["card_text"] = _card
	var records := LetterScript.records_of(letter["ink"])
	var fonts: Dictionary = (letter["ink"] as Dictionary).get("fonts", {})
	var parsed := LetterScript.parse(source, _seed, letter["svgs"], LetterScript.lengths_of(records, _seed, fonts), records,
		_hand)
	var words := _rehearse(parsed, _word, SENTENCE, 1.0)
	var stage := SubViewport.new()
	stage.size = Vector2i(W, H)
	stage.own_world_3d = true
	stage.transparent_bg = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	Director.detach()
	var format: Format = Format.make("letter")
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = words
	subs.document = {"source": source, "letter": letter, "environment": _environment, "title": _field(source, "title"),
		"author": _field(source, "author")}
	add_child(subs)
	if format.bind_captions(subs):
		subs.overlay_hidden = true
	var end := float((words.back() as Dictionary)["t1"]) + 8.0
	# Where things happen, for choosing `--times`: each action but a line, and each span, at its first word
	for a: Dictionary in parsed["actions"]:
		var k := String((a as Dictionary)["kind"])
		if k != "pad-text" or bool(a.get("turn", false)):
			print("letter_look_probe: %-8s at %7.1fs  %s" % [k + ("+turn" if bool(a.get("turn", false)) else ""),
				_at(words, int(a.get("after", 0))), String(a.get("text", a.get("target", ""))).substr(0, 50)])
	for s: Variant in parsed["spans"]:
		print("letter_look_probe: span %-8s %7.1fs to %7.1fs" % [String((s as Dictionary)["kind"]),
			_at(words, int(s["from"])), _at(words, int(s["to"]) - 1)])
	print("letter_look_probe: %d synthetic words, %d pen actions, %d spans, %.0fs" % [words.size(),
		(parsed["actions"] as Array).size(), (parsed["spans"] as Array).size(), end])
	if _every > 0.0:
		_times = []
		var tt := _every
		while tt < end:
			_times.append(tt)
			tt += _every
	_times.sort()
	var t := 0.0
	Spectrum.virtual_clock = 0.0
	for want: Variant in _times:
		while t < float(want):
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			format.advance(Spectrum.current, DT, 1.0)
			# the desk is a function of time and its camera's springs step on their own: only the last
			# seconds before a photograph need rendering
			if float(want) - t < 1.5 or int(round(t / DT)) % 300 == 0:
				await get_tree().process_frame
		await get_tree().process_frame
		var img := stage.get_texture().get_image()
		var path := "%s_t%06.1f.png" % [_out, float(want)]
		img.save_png(path)
		if _page:
			(format.part_by("page") as PagePart)._vp.get_texture().get_image().save_png("%s_t%06.1f_page.png"
				% [_out, float(want)])
		var st := _spread(img)
		if st < 0.02:
			_flat += 1
		var page := format.part_by("page") as PagePart
		var pen := format.part_by("pen") as PenPart
		# what is being said then, against what is being written
		var saying := ""
		for w: Variant in words:
			if float((w as Dictionary)["t0"]) <= page.state.now and float(w["t1"]) >= page.state.now - 0.3:
				saying = String(w["text"])
		var writing := ""
		for i in page.state.actions.size():
			var a: Dictionary = page.state.actions[i]
			if float(pen._plan[i]["start"]) <= page.state.now and float(pen._plan[i]["end"]) > page.state.now:
				writing = String(a.get("text", a["kind"])).substr(0, 40)
		print("letter_look_probe: t=%.1f (spread %.3f) %s - the desk at %.2f, the pen at %s - saying \"%s\", writing \"%s\""
			% [want, st,
			path, page.state.now, pen.pen_at().p, saying, writing])
	print("letter_look_probe: done, %d flat" % _flat)
	Spectrum.virtual_clock = -1.0
	Director.hold(false)
	Director.detach()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	ProbeMake.release()
	get_tree().quit(1 if _flat > 0 else 0)


## [method DeskScript.rehearsal], and a hesitation's rest too (a timed one its seconds, a bare one [constant HESITATE]): a
## letter's still is held over one.
const HESITATE := 1.5


static func _rehearse(parsed: Dictionary, word: float, pause: float, lead: float) -> Array:
	var spoken: PackedStringArray = parsed["spoken"]
	var token := RegEx.create_from_string("<!--\\s*action-hold\\s*:\\s*([0-9.]+)\\s*-->|<!--\\s*hesitation\\s*(?::\\s*([0-9.]+))?\\s*-->|<!--.*?-->|\\S+")
	var out: Array = []
	var t := lead
	for chunk in String(parsed["speakable"]).split("\n\n"):
		var words := false
		for m in token.search_all(String(chunk)):
			if not m.get_string(1).is_empty():
				t += float(m.get_string(1))
			elif m.get_string().contains("hesitation"):
				t += float(m.get_string(2)) if not m.get_string(2).is_empty() else HESITATE
			elif not m.get_string().begins_with("<!--") and not WordMatch.norm(m.get_string()).is_empty():
				if out.size() < spoken.size():
					out.append({"text": spoken[out.size()], "t0": t, "t1": t + word * 0.9, "sentence": 0})
				t += word
				words = true
		if words:
			t += pause
	return out


## When spoken word [param i] of [param words] begins (the last word's end past it).
static func _at(words: Array, i: int) -> float:
	if i < words.size():
		return float((words[maxi(i, 0)] as Dictionary)["t0"])
	return float((words.back() as Dictionary)["t1"])


## A top-level frontmatter field of [param src].
static func _field(src: String, key: String) -> String:
	var m := RegEx.create_from_string("(?m)^%s:\\s*(.+)$" % key).search(src)
	return m.get_string(1).strip_edges() if m != null else ""


func _spread(img: Image) -> float:
	var lo := 1.0
	var hi := 0.0
	for y in range(0, img.get_height(), 24):
		for x in range(0, img.get_width(), 24):
			var v := img.get_pixel(x, y).get_luminance()
			lo = minf(lo, v)
			hi = maxf(hi, v)
	return hi - lo
