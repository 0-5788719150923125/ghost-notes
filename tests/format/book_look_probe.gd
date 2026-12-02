extends Node

## Not a test: drives a real book-format session over a chapter with a synthetic word timeline and writes PNGs.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/format/book_look_probe.gd 400 \
##       --out /tmp/book/b --doc <chapter.md> --times 2,20,60 --pages 0,1,2,3
##
## `--times` are the show seconds to photograph (the session steps there continuously); `--pages` also writes the flat page
## textures; `--word S` is seconds per word. `--camera X` sets Director.camera for the run (not saved). `--seed N` (read by the
## Director) pins the session's draws, and the probe steps the overlay's eased cursor by its own clock, so the same arguments
## write the same pictures run to run. `--format notebook` drives the notebook instead (`--format popup` the pop-up book);
## `--sketch <png>` stands in for every `<!-- sketch: -->` as `--image` does for pictures, and `--popup <png>` (a cut-out on
## transparency) for every `<!-- popup: -->`, `--cover <png>` for the cover's picture. The words are timed from what the voice
## reads ([method TextWalk.spoken]; the format's walk, [FormatWalk] - the pop-up book's [PopupWalk] - for the session it plays:
## the rests it gives the voice in it): no sources, no citations. `--length S` gives the show a length (bookends included) and
## `--intro S` its intro, as a take would: the format then sees its end coming (a pop-up book closes its cover before it).
## `--design <popup.json>` stands a pop-up book's spreads as that design says. `--opens 1` starts the book closed and opens it
## whatever its definition says (`--opens 0` lies it open): the notebook's cover is seen so.
##
## `--audit 1` (a book a pen writes: the notebook) renders nothing: every line's pen against its voice ([method PenPace.audit])
## - how far behind and ahead of the words, its quickest pace, how often its pace jumps, how long it crawls - for voices of
## 0.35, 0.45 and 0.55 s a word, each with every word's time known and handed live a sentence at a time (a second ahead, and as
## it begins), as the desk's audit reads its own (tests/table_show/episode_desk_look_probe.gd).
##
## It asserts only that a frame is not uniform.

const W := 1280
const H := 720
const DT := 1.0 / 30.0

var _out := "user://book"
var _doc := "/home/crow/repos/rift/books/north-star/chapters/40-pauses-and-clauses.md"
var _times: Array = [3.0, 30.0]
var _pages: Array = []
var _word := 0.26
var _flat := 0
var _image := ""        # a PNG to stand in for every illustration (via Illustrations' test seam)
var _turns := 0         # photograph the middle of this many leaf turns
var _format := "book"
var _sketch := ""       # a PNG to stand in for every sketch
var _popup := ""        # a PNG to stand in for every pop-up
var _cover := ""        # a PNG to stand in for the cover's picture
var _length := 0.0      # the show's length, 0 for none known
var _intro := 2.0       # seconds before the first word
var _design := ""       # a pop-up book's design (popup.json) to stand its spreads by
var _audit := false     # every line's pen against its voice, nothing rendered
var _session := {}      # the session the words are read in, as a reading's walk is handed it: {seed, hand}
var _opens := ""        # "1" or "0": whether the bound book starts closed, over its definition's `opens`


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if i + 1 >= args.size():
			break
		match args[i]:
			"--out": _out = args[i + 1]
			"--doc": _doc = args[i + 1]
			"--word": _word = float(args[i + 1])
			"--camera": Director.camera = float(args[i + 1])
			"--image": _image = args[i + 1]
			"--sketch": _sketch = args[i + 1]
			"--popup": _popup = args[i + 1]
			"--cover": _cover = args[i + 1]
			"--length": _length = float(args[i + 1])
			"--intro": _intro = float(args[i + 1])
			"--design": _design = args[i + 1]
			"--format": _format = args[i + 1]
			"--turns": _turns = int(args[i + 1])
			"--settle": _settle = int(args[i + 1])
			"--audit": _audit = args[i + 1] == "1"
			"--opens": _opens = args[i + 1]
			"--times":
				_times = []
				for s in String(args[i + 1]).split(","):
					_times.append(float(s))
			"--pages":
				_pages = []
				for s in String(args[i + 1]).split(","):
					_pages.append(int(s))
	var body := FileAccess.get_file_as_string(_doc)
	if not _image.is_empty() or not _sketch.is_empty() or not _popup.is_empty() or not _cover.is_empty():
		var idx := {}
		for im in Manuscript.images(body):
			var f := _sketch if bool(im.get("sketch", false)) else (_popup if bool(im.get("popup", false)) else _image)
			if String(im.get("placement", "")) == "cover" and not _cover.is_empty():
				f = _cover
			if not f.is_empty():
				idx[String(im["key"])] = {"versions": [{"file": f, "sig": ""}], "current": 0}
		Illustrations.use_for_test({"index": idx}, true)
	if _audit:
		var plain := ShowFeed.new()
		_session = {"seed": plain.session_seed(), "hand": plain.hand}
		plain.free()
		_audit_all(body)
		get_tree().quit(0)
		return
	var stage := SubViewport.new()
	stage.size = Vector2i(W, H)
	stage.own_world_3d = true
	stage.transparent_bg = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	Director.detach()
	var format: Format = Format.make(_format)
	if not _opens.is_empty() and format.part_by("bound_book") != null:
		format.part_by("bound_book").settings["opens"] = _opens == "1"
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	if _length > 0.0:
		var pf := ProbeFeed.new()
		pf.length = _length
		pf.intro_hold = _intro
		pf.camera = Director.camera
		format.feed = pf

	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	_session = {"seed": format.feed.session_seed(), "hand": format.feed.hand}
	subs.words = _timeline(body)
	# the voices' inks, as the Generative panel hands them over (book_document)
	var inks := {}
	var voices: Variant = (FrontMatter.read_block(body).data as Dictionary).get("voice", {}).get("voices", {})
	if voices is Dictionary:
		for who in voices:
			if voices[who] is Dictionary and not String(voices[who].get("ink", "")).is_empty():
				inks[who] = String(voices[who]["ink"])
	subs.document = {"source": body, "inks": inks}
	if not _design.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(_design))
		if d is Dictionary:
			subs.document["popup"] = d
	add_child(subs)
	# the overlay's eased cursor stepped by the probe's own clock, never the frame's: the pictures repeat run to run
	subs.set_process(false)
	if format.bind_captions(subs):
		subs.overlay_hidden = true
	print("book_look_probe: %d synthetic words, %.0fs" % [subs.words.size(),
		float((subs.words.back() as Dictionary)["t1"]) if not subs.words.is_empty() else 0.0])

	var t := 0.0
	Spectrum.virtual_clock = 0.0
	_times.sort()
	for want in _times:
		while t < float(want):
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			subs._process(DT)
			format.advance(Spectrum.current, DT, 1.0)
			await get_tree().process_frame
			var bk := format.part(BoundBookPart) as BoundBookPart
			# The end of a turn, frame by frame: the last frames of the leaf and the first after it lies down.
			if _settle > 0 and bk._turn_t >= BookKit.TURN_TIME - 3.0 * DT:
				await get_tree().process_frame
				stage.get_texture().get_image().save_png("%s_end_%02d.png" % [_out, _settle_i])
				_settle_i += 1
			elif _settle > 0 and _was_turning and bk._turn_t < 0.0:
				for f in 4:
					if f > 0:
						t += DT
						Spectrum.virtual_clock = t
						Spectrum.current.time = t
						subs._process(DT)
						format.advance(Spectrum.current, DT, 1.0)
					await get_tree().process_frame
					stage.get_texture().get_image().save_png("%s_end_%02d.png" % [_out, _settle_i])
					_settle_i += 1
				print("book_look_probe: turn ended at t=%.2f, %d frames written" % [t, _settle_i])
				_settle -= 1
			_was_turning = bk._turn_t >= 0.0
			if _turns > 0 and bk._turn_t >= 0.8 and bk._turn_t < 0.8 + DT:
				await get_tree().process_frame
				var ti := stage.get_texture().get_image()
				ti.save_png("%s_turn_t%04d.png" % [_out, int(t)])
				print("book_look_probe: mid-turn at t=%.1f %s" % [t, bk.debug_line()])
				_turns -= 1
		await get_tree().process_frame
		var img := stage.get_texture().get_image()
		var path := "%s_t%04d.png" % [_out, int(want)]
		img.save_png(path)
		var st := _spread(img)
		if st < 0.02:
			_flat += 1
		print("book_look_probe: t=%.1f %s -> %s (spread %.3f)" % [want,
			(format.part(BoundBookPart) as BoundBookPart).debug_line(), path, st])
	for p in _pages:
		var bv := format.part(BookPagePart) as BookPagePart
		var c: BookPagePart.PageCanvas = bv._canvases[0]
		bv._slot_page[0] = int(p)
		c.page = int(p)
		c.position = Vector2(bv._page_pad() if int(p) % 2 == 0 else 0.0, bv._page_pad_top())
		c.hl = {}
		c.queue_redraw()
		(bv._vps[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		for _i in 3:
			await get_tree().process_frame
		var pimg := (bv._vps[0] as SubViewport).get_texture().get_image()
		pimg.save_png("%s_page%02d.png" % [_out, int(p)])
		bv._slot_state[0] = ""
	print("book_look_probe: done, %d flat" % _flat)
	Spectrum.virtual_clock = -1.0
	Director.hold(false)
	Director.detach()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(1 if _flat > 0 else 0)


## Every printed word, spoken at a steady pace with a rest at each sentence end - the shape of
## a real take's sidecar, without a voice host.
var _settle := 0
var _settle_i := 0
var _was_turning := false


func _timeline(body: String) -> Array:
	var walk: TextWalk = PopupWalk.new() if _format == "popup" \
		else FormatWalk.new(_format, func() -> Dictionary: return _session)
	var title := FrontMatter.field_of(body, "title")
	var said := String(walk.spoken(body, title)["body"])
	# each word in reading order, a rest (a hesitation's seconds, as the walk wrote it) added before the word it opens
	var text := (title + " . " if not title.is_empty() else "") + Manuscript.strip_frontmatter(said)
	var rest := RegEx.create_from_string("<!--\\s*hesitation\\s*:\\s*([0-9.]+)\\s*-->")
	text = rest.sub(text, " @rest:$1 ", true)
	text = Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true).replace("\n", " ").replace("\t", " ")
	var out: Array = []
	var t := _intro
	var si := 0
	for raw in text.split(" ", false):
		var word := String(raw).strip_edges()
		if word.begins_with("@rest:"):
			t += float(word.substr(6))
			continue
		if word == "." or word.is_empty() or word.begins_with("#"):
			continue
		out.append({"text": word, "t0": t, "t1": t + _word * 0.85, "sentence": si, "emph": 0})
		t += _word
		var tail := word.rstrip("\"'”’)*_")
		if tail.ends_with(".") or tail.ends_with("?") or tail.ends_with("!"):
			si += 1
			t += 0.45
	return out


func _spread(img: Image) -> float:
	var lo := 1.0
	var hi := 0.0
	for y in range(0, img.get_height(), 24):
		for x in range(0, img.get_width(), 24):
			var l := img.get_pixel(x, y).get_luminance()
			lo = minf(lo, l)
			hi = maxf(hi, l)
	return hi - lo


## A show's clock with a length, for a probe with no song: the session's virtual clock, a known end, an intro.
class ProbeFeed:
	extends ShowFeed
	var length := 0.0

	func show_time() -> float:
		return maxf(Spectrum.virtual_clock, 0.0)

	func show_length() -> float:
		return length

	func lead() -> float:
		return intro_hold


# --- the audit ----------------------------------------------------------------------------------------------------------

## Past these a line's pen is listed under the matrix (the desk's: tests/table_show/episode_desk_look_probe.gd).
const AUDIT_BEHIND := 1.0
const AUDIT_AHEAD := 6.0
const AUDIT_JUMPS := 3
const AUDIT_CRAWL := 1.5
const AUDIT_FASTEST := 4.3


## Every line's pen against its voice, for three voices, known and live ([method _audit_run]): the worst of each and the lines
## past the desk's bounds.
func _audit_all(body: String) -> void:
	print("book_look_probe: audit - voice / words        behind(s)  ahead(words)  fastest  jumps  crawl(s)  lines past")
	for w in [0.35, 0.45, 0.55]:
		_word = w
		var words := _timeline(body)
		for live in [-1.0, 1.0, 0.0]:
			var got := _audit_run(body, words, live)
			var worst := {"behind": -INF, "ahead": 0.0, "fastest": 0.0, "jumps": 0, "crawl": 0.0}
			var past: Array = []
			for r in got:
				var a: Dictionary = r["audit"]
				worst["behind"] = maxf(float(worst["behind"]), float(a["behind"]))
				worst["ahead"] = maxf(float(worst["ahead"]), float(a["ahead"]))
				worst["fastest"] = maxf(float(worst["fastest"]), float(a["fastest"]))
				worst["jumps"] = maxi(int(worst["jumps"]), int(a["jumps"]))
				worst["crawl"] = maxf(float(worst["crawl"]), float(a["crawl"]))
				if float(a["behind"]) > AUDIT_BEHIND or float(a["ahead"]) > AUDIT_AHEAD or int(a["jumps"]) > AUDIT_JUMPS \
						or float(a["crawl"]) > AUDIT_CRAWL or float(a["fastest"]) > AUDIT_FASTEST:
					past.append(r)
			print("book_look_probe: audit - %-14s %-7s %8.1f  %12.1f  %7.1f  %5d  %8.1f  %d of %d" % ["%.2f s a word" % w,
				"known" if live < 0.0 else "live %.0f" % live, worst["behind"], worst["ahead"], worst["fastest"], worst["jumps"],
				worst["crawl"], past.size(), got.size()])
			for r in past:
				var a: Dictionary = r["audit"]
				print("book_look_probe: audit -     %6.1f s  %-34s behind %.1f  ahead %.1f  fastest %.1f (at %.1f)  jumps %d  crawl %.1f"
					% [float(r["at"]), String(r["what"]).substr(0, 34), a["behind"], a["ahead"], a["fastest"], a["fastest_at"],
					a["jumps"], a["crawl"]])


## One notebook writing [param body] as [param words] are said - all known ([param live] below 0), or handed a sentence at a time
## [param live] seconds before it begins - asked every tenth of a second: each line's audit, its words' times as the spine
## heard them.
func _audit_run(body: String, words: Array, live: float) -> Array:
	var stage := SubViewport.new()
	stage.size = Vector2i(320, 180)
	stage.own_world_3d = true
	add_child(stage)
	var format: Format = Format.make(_format)
	var feed := ShowFeed.new()
	feed.intro_hold = _intro
	format.feed = feed
	format.mount(stage)
	format.begin_session()
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = words
	subs.document = {"source": body, "inks": {}}
	add_child(subs)
	subs.set_process(false)
	format.bind_captions(subs)
	Spectrum.virtual_clock = 0.0
	Spectrum.current.time = 0.0
	format.advance(Spectrum.current, DT, 1.0)
	var pg = format.part_by("page")
	var pen = format.part_by("pen")
	var opens := PackedFloat32Array()
	var last := -1
	for wd in words:
		if int((wd as Dictionary)["sentence"]) != last:
			last = int(wd["sentence"])
			opens.append(float(wd["t0"]))
		else:
			opens.append(opens[opens.size() - 1])
	var writes: Array = []
	for i in pg._actions.size():
		if (pg._actions[i] as Dictionary).has("map"):
			writes.append(i)
	var times_of := {}
	var drawn_of := {}
	for i in writes:
		times_of[i] = PackedFloat32Array()
		drawn_of[i] = PackedFloat32Array()
	var end := float((words.back() as Dictionary)["t1"]) + 4.0
	var t := 0.0
	while t < end:
		var n := words.size()
		if live >= 0.0:
			n = 0
			while n < words.size() and opens[n] <= t + live:
				n += 1
		pg._now = t
		format.take_words(words.slice(0, n) if n < words.size() else words)
		for i in writes:
			if float(pen._plan[i]["start"]) <= t and t <= float(pen._plan[i]["end"]) + 0.5:
				var ts: PackedFloat32Array = times_of[i]
				ts.append(t)
				times_of[i] = ts
				var ds: PackedFloat32Array = drawn_of[i]
				ds.append(pen._written(i))
				drawn_of[i] = ds
		t += 0.1
	var out: Array = []
	for i in writes:
		var a: Dictionary = pg._actions[i]
		var said: Array = []
		for k in a["own"]:
			said.append(Vector2(pen._word_t0(k), pen._word_t1(k)))
		var times: PackedFloat32Array = times_of[i]
		if times.size() < 2:
			out.append({"at": INF, "what": String(a.get("text", "")), "audit": {"behind": INF, "ahead": 0.0, "fastest": 0.0,
				"fastest_at": 0.0, "jumps": 0, "crawl": 0.0}})
			continue
		out.append({"at": times[0], "what": String(a.get("text", "")), "audit": PenPace.audit(a["map"], said, times, drawn_of[i],
			pen._length(i))})
	Spectrum.virtual_clock = -1.0
	subs.queue_free()
	stage.queue_free()
	return out
