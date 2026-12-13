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
## transparency) for every `<!-- popup: -->`, `--cover <png>` for the cover's picture; `--image a.png,b.png` (and `--popup`) hands
## several out in turn, a design's layers by spread, so a turn's two spreads are told apart. The words are timed from what the
## voice reads ([method TextWalk.spoken]; the format's walk, [FormatWalk] - the pop-up book's [method BookOpensPart.voiced] - for
## the session it plays: the rests it gives the voice in it), or with `--take <a take's .json>` as that take said them: no
## sources, no citations. `--length S` gives the show a length (bookends included) and `--intro S` its intro and `--outro S` its
## outro, as a take would: the format then sees its end coming (a pop-up book closes its cover before it); `--focus S` has the
## picture come into focus over its first S seconds, as the Director draws it, and `--opening title` (or `blur`) opens it so
## through its intro ([Openings]; set for the run, never saved). `--design <popup.json>` stands a pop-up book's spreads as that
## design says (its layers' pictures stood in by `--image`, `--popup` and `--cover` as the script's are). `--opens 1` starts the
## book closed and opens it whatever its definition says (`--opens 0` lies it open): the notebook's cover is seen so. `--citations
## inline|footnotes|off`, `--marks numbers|letters` and `--references hidden|printed` set the pages' rows as a note does (the
## document's `parts`), as do `--make <prop.json>` (that prop kept in a library of the probe's own,
## tests/legacy/bespoke/probe_make.gd, plays the book and the desk's books) and `--things a,b` (what is on a pop-up book's desk)
## and `--top made=stone,wood=#7f8a92` (the desk itself, data/forms/desk.json); `--stand a.prop.json,b.prop.json` keeps those
## props there too, each one of the things the format's set stands only once an episode describes it (the first such thing its set
## writes: a study's desk things); `--own <own.json>` stands an episode's own makes instead, from the author's library as it is.
## `--scene 1` (or a thing's name) then says the set as an agent placing its things reads it ([SceneLook]) and saves its pictures
## beside the others (`<out>_scene/`), through the show's own eye too; `--scene-at S` asks the whole-scene Refine's look for the
## camera S seconds in as well. `--draft <prop.json>` looks at it as the Refine of the thing `--scene` names does with that text
## ([PropTools]' `scene`), its pictures in `<out>_draft/`.
##
## `--audit 1` (a book a pen writes: the notebook) renders nothing: every line's pen against its voice ([method PenPace.audit])
## - how far behind and ahead of the words, its quickest pace, how often its pace jumps, how long it crawls - for voices of
## 0.35, 0.45 and 0.55 s a word, each with every word's time known and handed live a sentence at a time (a second ahead, and as
## it begins), as the desk's audit reads its own (tests/legacy/bespoke/episode_desk_look_probe.gd).
##
## `--eye x,y,z` and `--look x,y,z` photograph from a fixed point at another (meters from the book's middle) in place of the
## show's camera: the book's spine, its head and tail seen up close.
##
## `--frame portrait` (or `standard`) shows it in that frame and `--short N` sets its short side in pixels (720): the stage is the
## frame's shape, and the book's camera fits what it frames to it. `--track 1` follows the eye over every frame stepped and says
## when the framing comes close and when it goes wide, then the camera's numbers - its holds, its
## moves a minute, its quickest aim, turn, push and eye - and the show audit ([ShowAudit]) of the desk's things against the eye
## ([RigSamples]) and of the eye's own motion, taken as a thing in view. `--moments 1` photographs the first turn's moments by
## name (`_1_left` to `_8_close`: the left page read, the pan, the right page, the pull out, the spread before the leaf lifts, mid
## turn, the push in, the new left page).
##
## `--format study` follows its script's passages only in a document with no front matter (the part matches the words heard
## against the whole source); a far passage's leap ([LeafLeap]) is photographed with `--times` a tenth of a second apart.
##
## It asserts only that a frame is not uniform.

var W := 1280
var H := 720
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
var _focus := 0.0       # seconds the picture takes to come into focus
var _outro := 6.0       # seconds held after the last word, with a length
var _design := ""       # a pop-up book's design (popup.json) to stand its spreads by
var _audit := false     # every line's pen against its voice, nothing rendered
var _session := {}      # the session the words are read in, as a reading's walk is handed it: {seed, hand}
var _opens := ""        # "1" or "0": whether the bound book starts closed, over its definition's `opens`
var _frame := "landscape"
var _short := 720
var _track := false     # the eye followed over every frame, its numbers and audits said at the end
var _moments := false   # the first turn's moments photographed, each by its name
var _moment_names := {}  # show time -> its name
var _cites := {}        # what the note sets of how the pages print its citations: {citations, citation_marks, references}
var _make := ""         # a .prop.json kept in the probe's own library, playing the book and the desk's books
var _stand := ""        # .prop.json files kept there too, each one of the things the set stands once an episode describes it
var _scene := false    # the set as an agent placing its things sees it ([SceneLook]): its report said, its pictures saved
var _scene_at := -1.0   # ...and through the show's camera this many seconds into the video too (`--scene-at S`)
var _scene_of := ""    # ...asked about this thing (a name a place is written under)
var _draft := ""        # ...its prop as this file has it, in place of the version kept
var _opening := Openings.DEFAULT    # what the picture does through the intro ([Openings])
var _take := ""         # a take's .json: its words' times in place of the steady voice's
var _own := ""          # an episode's own.json: its set's makes stand, from the author's library
var _things: Variant = null  # what is on the desk (a pop-up book's), as the Props card ticks it
var _top := {}          # the desk itself as the Props card sets it (data/forms/desk.json)
var _eye := Vector3.INF      # `--eye x,y,z`: photograph from here instead (meters from the book's middle)
var _look := Vector3.ZERO    # `--look x,y,z`: ...looking at this

const ProbeMake := preload("res://tests/legacy/bespoke/probe_make.gd")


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
			"--scene-at": _scene_at = float(args[i + 1])
			"--draft": _draft = args[i + 1]
			"--opening": _opening = Openings.known(args[i + 1])
			"--focus": _focus = float(args[i + 1])
			"--outro": _outro = float(args[i + 1])
			"--design": _design = args[i + 1]
			"--format": _format = args[i + 1]
			"--turns": _turns = int(args[i + 1])
			"--settle": _settle = int(args[i + 1])
			"--audit": _audit = args[i + 1] == "1"
			"--opens": _opens = args[i + 1]
			"--frame": _frame = args[i + 1]
			"--short": _short = int(args[i + 1])
			"--track": _track = args[i + 1] == "1"
			"--moments": _moments = args[i + 1] == "1"
			"--citations": _cites["citations"] = args[i + 1]
			"--marks": _cites["citation_marks"] = args[i + 1]
			"--references": _cites["references"] = args[i + 1]
			"--make": _make = args[i + 1]
			"--stand": _stand = args[i + 1]
			"--own": _own = args[i + 1]
			"--take": _take = args[i + 1]
			"--scene":
				_scene = true
				_scene_of = "" if args[i + 1] == "1" else args[i + 1]
			"--things": _things = Array(String(args[i + 1]).split(",", false))
			"--top": _top = ProbeMake.fields_of(args[i + 1])
			"--eye": _eye = _vec3(args[i + 1])
			"--look": _look = _vec3(args[i + 1])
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
		var nth := 0
		for im: Dictionary in Manuscript.images(body):
			var f := _sketch if bool(im.get("sketch", false)) \
				else _one_of(_popup if bool(im.get("popup", false)) else _image, nth)
			nth += 1
			if String(im.get("placement", "")) == "cover" and not _cover.is_empty():
				f = _cover
			if not f.is_empty():
				idx[String(im["key"])] = {"versions": [{"file": f, "sig": ""}], "current": 0}
		# a design's own layers stood in for the same way: its scenery and floor as pictures, its cut-outs as pop-ups
		var design: Variant = JSON.parse_string(FileAccess.get_file_as_string(_design)) if not _design.is_empty() else null
		for pic: Variant in LayeredDesign.of("popup").pictures_of(design if design is Dictionary else {}):
			var layer := String((pic as Dictionary)["layer"])
			var f := _cover if layer == "cover" else _one_of(_popup if layer.begins_with("piece") else _image, int(pic["scene"]))
			if not f.is_empty():
				idx[String(pic["key"])] = {"versions": [{"file": f, "sig": ""}], "current": 0}
		Illustrations.use_for_test({"index": idx}, true)
	if _audit:
		var plain := ShowFeed.new()
		_session = {"seed": plain.session_seed(), "hand": plain.hand}
		plain.free()
		_audit_all(body)
		get_tree().quit(0)
		return
	var fs := Vector2(Format.FRAME_SIZES.get(_frame, Format.FRAME_SIZES["landscape"]))
	var size := (fs * float(_short) / minf(fs.x, fs.y)).round()
	W = int(size.x)
	H = int(size.y)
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
	# (the picture's focus as asked here, never the settings': over this run's intro)
	Director.focus_in = _focus
	if _focus > 0.0:
		Director.intro_hold = _intro
	if _length > 0.0:
		var pf := ProbeFeed.new()
		pf.length = _length
		pf.intro_hold = _intro
		pf.outro_hold = _outro
		pf.camera = Director.camera
		pf.opening = _opening
		format.feed = pf

	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	_session = {"seed": format.feed.session_seed(), "hand": format.feed.hand}
	subs.words = _timeline(body) if _take.is_empty() else _taken(_take)
	# the voices' inks, as the Generative panel hands them over (book_document)
	var inks := {}
	var voices: Variant = ((FrontMatter.read_block(body).data as Dictionary).get("voice", {}) as Dictionary).get("voices", {})
	if voices is Dictionary:
		for who: Variant in voices:
			if voices[who] is Dictionary and not String((voices[who] as Dictionary).get("ink", "")).is_empty():
				inks[who] = String(voices[who]["ink"])
	subs.document = {"source": body, "inks": inks}
	# (the note's name and byline, as an opening's title shows them)
	for k: String in ["title", "byline"]:
		var said := FrontMatter.field_of(FileAccess.get_file_as_string(_doc), k)
		if not said.is_empty():
			subs.document[k] = said
	# the note's Environment, as its card hands it to the reading
	var env: Variant = (FrontMatter.read_block(body).data as Dictionary).get("environment")
	if env is Dictionary:
		subs.document["environment"] = env
	var parts := {}
	if not _cites.is_empty():
		parts["book_pages"] = _cites
	# the note's choices on its Format card: the make kept for its book (and its desk's books), what is on its desk
	var choice := ProbeMake.keep(_make) if not _make.is_empty() else {}
	if not choice.is_empty():
		parts["bound_book"] = {"makes": {String(format.part_by("bound_book").setting("role")): choice}}
	if format.part_by("desk_look") != null and (not choice.is_empty() or _things is Array or not _top.is_empty()):
		parts["desk_look"] = {}
		if not choice.is_empty():
			parts["desk_look"]["makes"] = {"books": choice}
		if _things is Array:
			parts["desk_look"]["things"] = _things
		if not _top.is_empty():
			parts["desk_look"]["top"] = _top
	# ...and the things its set stands once an episode describes them, each played by a prop kept for the probe
	var asked := ""
	for th: Variant in Format.part_settings(_format, "set").get("things", []):
		if th is Dictionary and bool((th as Dictionary).get("asked", false)):
			asked = String((th as Dictionary).get("role", (th as Dictionary).get("key", "")))
			break
	var stands := {}
	for path in _stand.split(",", false) if not asked.is_empty() else PackedStringArray():
		var c := ProbeMake.keep(path, not (choice.is_empty() and stands.is_empty()))
		if not c.is_empty():
			stands[SetPart.free_key(_format, asked, stands)] = c
	# ...or by the makes an episode keeps of its own (its `own.json`), from the author's library as it is
	var own: Variant = JSON.parse_string(FileAccess.get_file_as_string(_own)) if not _own.is_empty() else null
	if own is Dictionary and (own as Dictionary).get("rows") is Dictionary and ((own as Dictionary)["rows"] as Dictionary).get(
			"set.makes") is Dictionary:
		stands = (own["rows"] as Dictionary)["set.makes"]
	if not stands.is_empty():
		parts["set"] = {"makes": stands}
		# ...each where the episode keeps it placed (its `things`, the `moved` facet)
		var placed := {}
		if own is Dictionary and (own as Dictionary).get("things") is Dictionary:
			for k: Variant in (own["things"] as Dictionary):
				var th: Variant = (own["things"] as Dictionary)[k]
				if th is Dictionary and (th as Dictionary).get("moved") is Dictionary:
					placed[String(k)] = (th as Dictionary)["moved"]
		if not placed.is_empty():
			(parts["set"] as Dictionary)["places"] = placed
	if not parts.is_empty():
		subs.document["parts"] = parts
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
	if _moments:
		Spectrum.current.time = 0.0
		subs._process(0.0)
		format.advance(Spectrum.current, 0.0, 1.0)
		_add_moments(format)
	_times.sort()
	for want: Variant in _times:
		_say_opening(format, float(want))
		while t < float(want):
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			subs._process(DT)
			format.advance(Spectrum.current, DT, 1.0)
			Director._tick_focus()
			await get_tree().process_frame
			var bk := format.part(BoundBookPart) as BoundBookPart
			if _track:
				_follow(format, bk, t)
			# The end of a turn, frame by frame: the last frames of the leaf and the first after it lies down.
			if _settle > 0 and bk.book.turn_t >= bk.turns.long - 3.0 * DT:
				await get_tree().process_frame
				stage.get_texture().get_image().save_png("%s_end_%02d.png" % [_out, _settle_i])
				_settle_i += 1
			elif _settle > 0 and _was_turning and bk.book.turn_t < 0.0:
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
			_was_turning = bk.book.turn_t >= 0.0
			if _turns > 0 and bk.book.turn_t >= 0.8 and bk.book.turn_t < 0.8 + DT:
				await get_tree().process_frame
				var ti := stage.get_texture().get_image()
				ti.save_png("%s_turn_t%04d.png" % [_out, int(t)])
				print("book_look_probe: mid-turn at t=%.1f %s" % [t, bk.debug_line()])
				_turns -= 1
		if _eye != Vector3.INF:
			# a fixed look at the book from where `--eye` says, at `--look` (meters from the book's middle), not the show's own
			var bkc := format.part(BoundBookPart) as BoundBookPart
			var at: Vector3 = bkc.book.node.global_position
			bkc.book.cam.global_transform = Transform3D(Basis.IDENTITY, at + _eye).looking_at(at + _look, Vector3.UP)
		await get_tree().process_frame
		var img := stage.get_texture().get_image()
		var path := "%s_t%04d.png" % [_out, int(want)] if is_equal_approx(float(want), roundf(want)) else "%s_t%06.1f.png" \
			% [_out, want]
		if _moment_names.has(want):
			path = "%s_%s.png" % [_out, _moment_names[want]]
		if img == null:
			# the dummy renderer (no GHOST_PROBE_GPU): nothing to photograph, the eye followed all the same
			print("book_look_probe: t=%.1f %s (no picture headless)"
				% [want, (format.part(BoundBookPart) as BoundBookPart).debug_line()])
			continue
		img.save_png(path)
		var st := _spread(img)
		if st < 0.02:
			_flat += 1
		print("book_look_probe: t=%.1f %s -> %s (spread %.3f)" % [want,
			(format.part(BoundBookPart) as BoundBookPart).debug_line(), path, st])
	for p: Variant in _pages:
		var bv := format.part(BookPagePart) as BookPagePart
		var c: BookPagePart.PageCanvas = bv._canvases[0]
		bv.drawing.page_of[0] = int(p)
		c.page = int(p)
		var pad: float = bv.drawing.page_pad.call()
		var top: float = bv.drawing.page_pad_top.call()
		c.position = Vector2(pad if int(p) % 2 == 0 else 0.0, top)
		c.lit = null
		c.queue_redraw()
		(bv._vps[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		for _i in 3:
			await get_tree().process_frame
		var pimg := (bv._vps[0] as SubViewport).get_texture().get_image()
		pimg.save_png("%s_page%02d.png" % [_out, int(p)])
		bv._slots[0] = BookPagePart.Slot.new()
	if _track:
		_say_track()
	if _scene:
		var shown := Director.shown_format()
		var sp: SetPart = shown.part_by("set") as SetPart if shown != null else null
		if sp != null:
			var block := {"makes": sp.setting("makes"), "places": sp.setting("places")}
			var makes := SetPart.makes_of(block)
			var seen: Dictionary = await SceneLook.look(_format, makes,
				SetPlaces.places_of(block, SetPlaces.place_names(sp.settings, makes)), sp.handed(), _scene_of, _out + "_scene",
				# (through the show's own eye as the last picture above has it)
				[shown.show_eye().merged({"name": "now", "moment": Clock.text(Director.show_time()), "length": "?"})])
			print("book_look_probe: the scene as an agent sees it\n%s\nbook_look_probe: scene views %s"
				% [String(seen["report"]), str(seen["views"])])
			# ...and as the Props card's whole-scene Refine works on it ([WorldProps], [SceneTools]): the first thing placed by
			# where its middle is to stand, and the set looked at again
			var rows := WorldRows.for_note({"format": _format}) as WorldRows
			add_child(rows)
			rows.apply({"parts": {"set": {"makes": makes}}})
			if not _draft.is_empty():
				var tools := PropTools.new()
				tools.text = TextTools.new()
				tools.text.read_text = func() -> Variant: return FileAccess.get_file_as_string(_draft)
				tools.name = String(rows.make_of(_scene_of).get("kept", ""))
				tools.dir = _out + "_draft"
				tools.scene = func() -> Dictionary: return rows._props.scene_of("role:" + _scene_of)
				var told: Dictionary = await tools.call_tool("scene", {})
				print("book_look_probe: %s as its draft has it, %d pictures\n%s" % [_scene_of,
					(told.get("images", []) as Array).size(), String(told.get("text", "")).left(400)])
			var sc: Dictionary = rows._props._scene()
			var things: Array = (sc["things"] as Callable).call()
			if not things.is_empty():
				var first := String((things[0] as Dictionary)["name"])
				var did: Dictionary = await (sc["place_all"] as Callable).call({first: {"to": [-30.0, 22.0], "turn": 25.0}})
				var after: Dictionary = await (sc["look"] as Callable).call(first, _out + "_scene_after", _scene_at)
				print("book_look_probe: %d things; %s placed to [-30, 22]: %s, now %s\n%s\nbook_look_probe: after views %s" % [
					things.size(), first, str(did), JSON.stringify(rows.place_of(first)), String(after.get("report", "")),
					str(after.get("views", []))])
			rows.queue_free()
	print("book_look_probe: done, %d flat" % _flat)
	Spectrum.virtual_clock = -1.0
	Director.hold(false)
	Director.detach()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	ProbeMake.release()
	get_tree().quit(1 if _flat > 0 else 0)


## Every printed word, spoken at a steady pace with a rest at each sentence end - the shape of
## a real take's sidecar, without a voice host.
var _settle := 0
var _settle_i := 0
var _was_turning := false


func _timeline(body: String) -> Array:
	var walk: TextWalk = FormatWalk.new("popup", Callable()) if _format == "popup" \
		else FormatWalk.new(_format, func() -> Dictionary: return _session)
	var spoken: Dictionary = walk.spoken(body, FrontMatter.field_of(body, "title"))
	var said := String(spoken["body"])
	# the title as the walk has it read (a pop-up book's never: it is the cover's), then each word in reading order, a rest (a
	# hesitation's seconds, as the walk wrote it) added before the word it opens
	var title := String(spoken.get("title", ""))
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


## A kept take's words, each as it was said.
func _taken(path: String) -> Array:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out: Array = []
	for w: Variant in (got as Dictionary).get("words", []) if got is Dictionary else []:
		out.append({"text": String(w["text"]), "t0": float(w["t0"]), "t1": float(w["t1"]), "sentence": int(w["sentence"]),
			"emph": 0})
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

## Past these a line's pen is listed under the matrix (the desk's: tests/legacy/bespoke/episode_desk_look_probe.gd).
const AUDIT_BEHIND := 1.0
const AUDIT_AHEAD := 6.0
const AUDIT_JUMPS := 3
const AUDIT_CRAWL := 1.5
const AUDIT_FASTEST := 4.3


## Every line's pen against its voice, for three voices, known and live ([method _audit_run]): the worst of each and the lines
## past the desk's bounds.
func _audit_all(body: String) -> void:
	print("book_look_probe: audit - voice / words        behind(s)  ahead(words)  fastest  jumps  crawl(s)  lines past")
	for w: Variant in [0.35, 0.45, 0.55]:
		_word = w
		var words := _timeline(body)
		for live: Variant in [-1.0, 1.0, 0.0]:
			var got := _audit_run(body, words, live)
			var worst := {"behind": -INF, "ahead": 0.0, "fastest": 0.0, "jumps": 0, "crawl": 0.0}
			var past: Array = []
			for r: Variant in got:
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
			for r: Variant in past:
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
	var pg: PagePart = format.part_by("page")
	var pen: PenPart = format.part_by("pen")
	var opens := PackedFloat32Array()
	var last := -1
	for wd: Variant in words:
		if int((wd as Dictionary)["sentence"]) != last:
			last = int(wd["sentence"])
			opens.append(float(wd["t0"]))
		else:
			opens.append(opens[opens.size() - 1])
	var writes: Array = []
	for i: int in pg.state.actions.size():
		if (pg.state.actions[i] as Dictionary).has("map"):
			writes.append(i)
	var times_of := {}
	var drawn_of := {}
	for i: Variant in writes:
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
		pg.state.now = t
		format.take_words(words.slice(0, n) if n < words.size() else words)
		for i: Variant in writes:
			if float(pen._plan[i]["start"]) <= t and t <= float(pen._plan[i]["end"]) + 0.5:
				var ts: PackedFloat32Array = times_of[i]
				ts.append(t)
				times_of[i] = ts
				var ds: PackedFloat32Array = drawn_of[i]
				ds.append(pen.written(i))
				drawn_of[i] = ds
		t += 0.1
	var out: Array = []
	for i: Variant in writes:
		var a: Dictionary = pg.state.actions[i]
		var said: Array = []
		for k: Variant in a["own"]:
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


# --- the eye followed -----------------------------------------------------------------------------------------------------

## The eye moves when its aim goes faster than this share of a page's width a second, it turns faster than this (degrees a
## second) or it comes nearer or goes farther faster than this share of its distance a second; a hold is still at least
## [constant TRACK_HOLD] seconds.
const TRACK_AIM := 0.03
const TRACK_TURN := 0.4
const TRACK_PUSH := 0.02
const TRACK_HOLD := 0.5

var _samples := RigSamples.new()
var _audit_things := ShowAudit.new()
var _audit_eye := ShowAudit.new()
var _track_last := {}
var _track_rows: Array = []       # [t, aim (pages/s), turn (deg/s), push (share/s), eye (m/s)]
var _framing_said := ""


## One frame of the eye at show time [param t]: its speeds since the last, the audits fed, the framing's change said.
func _follow(format: Format, bk: BoundBookPart, t: float) -> void:
	var cam: Camera3D = bk.book.cam
	var pc: PageCameraPart = format.part_by("page_camera")
	if cam == null or pc == null:
		return
	var xf := cam.global_transform
	var aim: Vector3 = pc.camera_aim()
	var dist: float = pc.distance()
	var page_m: float = bk.book.node.scale.x
	if not _track_last.is_empty():
		var dt := t - float(_track_last["t"])
		if dt > 0.0:
			var was: Vector3 = _track_last["fwd"]
			_track_rows.append([t, aim.distance_to(_track_last["aim"]) / page_m / dt,
				rad_to_deg(was.angle_to(-xf.basis.z)) / dt,
				absf(log(maxf(dist, 1e-6) / maxf(float(_track_last["dist"]), 1e-6))) / dt,
				xf.origin.distance_to(_track_last["eye"]) / dt])
	_track_last = {"t": t, "aim": aim, "dist": dist, "fwd": -xf.basis.z, "eye": xf.origin}
	var f := _samples.frame(format, t)
	if not f.is_empty():
		_audit_things.add(f)
	_audit_eye.add({"t": t, "things": {"eye": {"kind": "eye", "xf": xf, "box": AABB(Vector3.ONE * -0.01, Vector3.ONE * 0.02),
		"held": false, "shown": true}}})
	var framing: BookFramingPart = format.part_by("book_framing")
	var shot := framing.page_shot() if framing != null else null
	var line := _framing_said if shot == null else ("close" if shot.k > 0.75 else "wide" if shot.k < 0.25 else _framing_said)
	if line != _framing_said:
		_framing_said = line
		print("book_look_probe: framing at t=%.2f %s, %.3f m off (%s)" % [t, line, dist, bk.debug_line()])


## The first turn's moments added to the times photographed, each named: the left page read, the reading crossing to the right
## page and half through it, the pull out before the leaf lifts and the spread just before it does, the leaf half over, the push
## in after it lies down and the new left page read - from the words' times and the book's turn lead.
## Where the format's opening stands as show time [param want] is stepped to: when its settle begins, its first word and the
## acts placed before any word, and how far up the name is at each second up to then.
func _say_opening(format: Format, want: float) -> void:
	var op := format.part(OpeningPart) as OpeningPart
	if op == null or not Openings.blurred(_opening):
		return
	var first: PackedStringArray = []
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	for i in mini(acts.size(), t0.size()):
		if int((acts[i] as Dictionary).get("after", -1)) == 0:
			first.append("%s at %.2f"
				% [String((acts[i] as Dictionary).get("verb", (acts[i] as Dictionary).get("act", "?"))), t0[i]])
	var name: PackedStringArray = []
	for s in range(0, ceili(want) + 1):
		name.append("%d s: %.2f" % [s, op.title_alpha_at(float(s))])
	print(("book_look_probe: the opening before %.1f s - intro %.1f s, its settle from %.2f s, first word at %.2f s, "
		+ "acts before any word [%s]; the name's alpha %s")
		% [want, _intro, op.opening_from(), (op.spine_st.word_t0(0) if op.spine_st != null else -1.0), ", ".join(first),
		", ".join(name)])


func _add_moments(format: Format) -> void:
	var tp: Variant = format.answerer("the_pages")
	var bk := format.part(BoundBookPart) as BoundBookPart
	var lay: BookLayout = tp.pages.layout
	if lay == null or lay.pages.size() < 4:
		return
	var p0: Array = (lay.pages[0] as Dictionary)["words"]
	var p1: Array = (lay.pages[1] as Dictionary)["words"]
	var n: Array = (lay.pages[2] as Dictionary)["words"]
	if n.is_empty():
		n = (lay.pages[3] as Dictionary)["words"]
	# (a first spread with a picture for a page: both pages' moments are its written page's)
	if p0.is_empty():
		p0 = p1
	if p1.is_empty():
		p1 = p0
	if p0.is_empty() or n.is_empty():
		print("book_look_probe: no first turn to photograph (the first spread or the one after it has no words)")
		return
	var said: Dictionary = tp.pages.lay_t0
	var lift := float(said.get(int(n[0]), 0.0)) - float(bk._turn_lead())
	var land := lift + bk.turns.secs_from(0)
	var at := {"1_left": float(said.get(int(p0[p0.size() / 2]), 0.0)), "2_pan": float(said.get(int(p1[0]), 0.0)) - 0.2,
		"3_right": float(said.get(int(p1[p1.size() / 2]), 0.0)), "4_out": lift - 2.0, "5_spread": lift - 0.1,
		"6_turn": lift + 0.8, "7_in": land + 1.4, "8_close": land + 4.5}
	for k: Variant in at:
		var v := snappedf(float(at[k]), DT)
		_times.append(v)
		_moment_names[v] = k
		print("book_look_probe: moment %s at t=%.2f" % [k, v])


## The camera's numbers over the frames followed, and both audits.
func _say_track() -> void:
	var holds := 0
	var moves := 0
	var still_for := TRACK_HOLD
	var moving := false
	var held_s := 0.0
	var top := [0.0, 0.0, 0.0, 0.0]
	var top_t := [0.0, 0.0, 0.0, 0.0]
	var span := 0.0
	for r: Variant in _track_rows:
		span += DT
		for k in 4:
			if float(r[k + 1]) > float(top[k]):
				top[k] = float(r[k + 1])
				top_t[k] = float(r[0])
		if float(r[1]) > TRACK_AIM or float(r[2]) > TRACK_TURN or float(r[3]) > TRACK_PUSH:
			if not moving and still_for >= TRACK_HOLD:
				moves += 1
			moving = true
			still_for = 0.0
		else:
			still_for += DT
			if moving and still_for >= TRACK_HOLD:
				moving = false
				holds += 1
			if not moving:
				held_s += DT
	print("book_look_probe: camera - %s %dx%d over %.0f s: %d holds (held %.0f%% of the time), %.1f moves a minute"
		% [_frame, W, H, span, holds, 100.0 * held_s / maxf(span, 1e-6), float(moves) * 60.0 / maxf(span, 1e-6)])
	print("book_look_probe: camera - quickest: aim %.2f pages/s (t=%.1f), turn %.1f deg/s (t=%.1f), push %.0f%%/s (t=%.1f), eye %.3f m/s (t=%.1f)"
		% [top[0], top_t[0], top[1], top_t[1], float(top[2]) * 100.0, top_t[2], top[3], top_t[3]])
	print("book_look_probe: audit of the desk's things against the eye (%d frames):\n%s" % [_audit_things.frame_count(),
		_audit_things.report()])
	print("book_look_probe: audit of the eye's own motion (%d frames):\n%s" % [_audit_eye.frame_count(), _audit_eye.report()])


## The stand-in [param files] names for picture [param n]: the one file, or of several (comma-separated) each in turn - a
## design's by spread, so the two spreads of a turn are told apart. "" for none.
static func _one_of(files: String, n: int) -> String:
	var all := files.split(",", false)
	return "" if all.is_empty() else String(all[posmod(n, all.size())])


static func _vec3(text: String) -> Vector3:
	var p := text.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else Vector3.ZERO
