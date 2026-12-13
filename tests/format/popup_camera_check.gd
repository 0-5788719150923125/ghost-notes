extends Node

## popup_camera_check - that the pop-up book's camera makes one cinematic move of it, in a landscape frame and a portrait one,
## however the words fall on the pages: the cover held through the intro while the camera sweeps in, a floating move over each
## spread's reading, the whole spread centered about each turn with every piece standing as the leaf turns.
##
##   tests/run_boot_probe.sh tests/format/popup_camera_check.gd 500 --seed 7
##
## Needs a real boot (the book's parts reach Director and Spectrum) but not a renderer: it drives the pop-up book over
## popup_check's document read at 0.35 s a word after an intro hold of [constant INTRO] s, with the rests its walk gives the voice
## ([method BookOpensPart.voiced]), its first two scenes stood as a design stands them ([constant DESIGN]: the first's scenery
## tall, a pool's worth of cut-outs on each), and measures where the book's own eye puts the paper, the words read and the top
## edge of every panel standing on it (read off the stood pieces themselves). Held, in each frame:
## - `opens`: the cover is shut until the intro hold is over, open the cover's `opening` and a second after it;
## - `entrance`: through the cover's hold the camera comes in from at least [constant ENTER_LEAST] times as far as it stands at
##   the end of it, never moving away, and the title moment ([method Format.title_at]) shows the cover shut;
## - `drifts`: while the first spread is read close, the look the framing hands the camera never stands still for
##   [constant STILL] s;
## - `across`: the look has set off toward the right page [constant BEFORE_END] s before the left page's last word;
## - `in_frame`: whenever the look is wholly close and the camera stands within [constant NEAR_ENOUGH] of its distance, the word
##   being read lies inside the frame within [constant SLACK] (the book and what stands on it may run past the frame's edges);
## - `turn`: from just before the leaf lifts until it lies down, the spread is centered within [constant MIDDLE] - in a taller
##   frame whole, everything standing on it inside the frame within [constant TALL_SLACK] (a wider frame's turn look comes nearer,
##   `turn_near`, its outer edges past the frame's);
## - `pieces`: with the leaf between a third and two thirds over, every piece of both spreads stands;
## - `desk`: once the book is open, the frame's top edge never looks past the desk (its reach behind the spine as the pop-up part
##   measures it, [member BookKit.Standing.desk_reach]).
##
## The controls, which must fail each property but `desk`: the landscape show with its words timed for a 2 s intro (the cover
## opens inside the 8 s hold), no entrance sweep (`enter_far` 1), no drift (`drift` 0: the page held, crossing as the reading
## does), the reading look far too near (`read_near` 0.5, the words read out of frame), a camera given half a second to pull out
## (`out_before` on the Camera card's row), one fixed height for every scene
## (`rise` 0.5, no part asked what stands) and a pool of twelve pieces; and `desk`'s, the portrait show eased with no bound at
## the desk (what stands told no desk).
##
## A show played again keeps its format: released, its desk's candles burn on (control: the light let go, they are gone). The
## cut-outs cast their own shadows, never a twin cut once from an old shape (control: an unmarked mesh is twinned). Pulled
## back for a turn the camera looks down at least as steeply as the reading (control: the definition's own wide pitch, lower). A
## reading begun part way finds the book open at its first frame (control: from the top, shut through the intro). Read through,
## the book is closed over its back in the outro hold, shut before the show fades out, the eye on it (control: shut at the
## show's start it is over its front).

const DT := 1.0 / 30.0
const WORD := 0.35
const INTRO := 8.0
## The intro the control's words are timed for.
const SHORT_INTRO := 2.0
## How near the look the camera has come before what it holds is judged (its distance, and its aim as a share of the distance:
## the lens is narrow), and how often then (s).
## How near its look's distance the camera must stand for what it holds to be judged (a share of it).
const NEAR_ENOUGH := 0.12
const EVERY := 0.5
## The least moments judged close.
const SAMPLES := 6
## The longest the look stands still while a spread is read close (s), and what counts as still (the book's units).
const STILL := 2.0
const STILL_MOVE := 0.002
## How long before the left page's last word the look must be on its way across (s).
const BEFORE_END := 3.0
## The least the entrance comes in, as how many times as far it starts as the nearest it comes before the cover's opening: the
## camera is lazy, trailing the sweep, and finishes coming in as the cover opens.
const ENTER_LEAST := 1.2
## How far past the frame's edge a point may stand (a share of it): the camera's slow wander and breath; and how near the frame's
## middle the spread's middle stands at a turn.
const SLACK := 0.02
## ...in a frame taller than it is wide, where the lazy camera crosses a narrow frame a page wide: a word read may lie this far
## past its edge as it crosses, and the spread so far past it, or off its middle, as it turns.
const TALL_SLACK := 0.08
const MIDDLE := 0.06
## The first two scenes stood as a design does: the first's scenery tall at the back, six cut-outs on each.
const DESIGN := {"spreads": [
	{"back": {"picture": "a snowy ridge over a far town", "z": -0.62, "height": 0.95, "aspect": 1.4, "folds": [0.5],
		"turns": [-6.0, 6.0], "at": 1},
	"pieces": [{"picture": "a lighthouse", "z": -0.5, "x": -0.55, "height": 0.45},
		{"picture": "a fishing boat", "z": -0.4, "x": 0.4, "height": 0.3},
		{"picture": "a gull", "z": -0.3, "x": -0.2, "height": 0.25},
		{"picture": "a pier", "z": -0.2, "x": 0.15, "height": 0.25},
		{"picture": "a buoy", "z": -0.1, "x": -0.5, "height": 0.2},
		{"picture": "a crate", "z": 0.0, "x": 0.5, "height": 0.2}]},
	{"back": {"picture": "a street of shops", "z": -0.62, "height": 0.5, "aspect": 2.3},
	"pieces": [{"picture": "a market stall", "z": -0.5, "x": -0.4, "height": 0.4},
		{"picture": "a bicycle", "z": -0.4, "x": 0.35, "height": 0.3},
		{"picture": "a cat", "z": -0.3, "x": -0.1, "height": 0.2},
		{"picture": "a lamp post", "z": -0.2, "x": 0.2, "height": 0.4},
		{"picture": "a barrel", "z": -0.1, "x": -0.55, "height": 0.2},
		{"picture": "a dog", "z": 0.0, "x": 0.55, "height": 0.2}]}]}
## The least height the tall scenery must stand at for the fixture to be one (the book's units).
const TALL := 0.85
## The properties, in the order they are said.
const PROPERTIES := ["opens", "entrance", "drifts", "across", "in_frame", "turn", "pieces", "desk"]

var _fails: Array = []
var _light_held := false
var _scrub_held := false
var _checks := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Illustrations.use_for_test({"index": {}}, true)
	var doc := _document()
	for frame: Variant in ["landscape", "portrait"]:
		var got := _judge(await _show(doc, frame, ""), frame)
		for p: Variant in PROPERTIES:
			_ok(bool(got[p][0]), "%s: %s - %s" % [frame, p, String(got[p][1])])
	# the controls: each property but the desk's broken in the landscape show; the desk's in the portrait show
	var broken := _judge(await _show(doc, "landscape", "broken"), "control landscape")
	for p: Variant in PROPERTIES:
		if p != "desk":
			_ok(not bool(broken[p][0]), "control: %s holds of a show made to break it, so the check holds nothing" % p)
	var roomless := _judge(await _show(doc, "portrait", "roomless"), "control portrait")
	_ok(not bool(roomless["desk"][0]),
		"control: desk holds of a show eased with no bound at the desk, so the check holds nothing")
	if _fails.is_empty():
		print("popup_camera_check: ALL OK (%d checks)" % _checks)
	else:
		for f: Variant in _fails:
			print("FAIL: " + String(f))
		print("popup_camera_check: %d FAILED of %d" % [_fails.size(), _checks])
	get_tree().quit(1 if not _fails.is_empty() else 0)


## Pulled back for a turn the camera looks down at least as steeply as the reading does, a little more (control: the definition's
## own wide pitch, which would have it sink toward the table).
func _turn_held_high(fr: BookFramingPart) -> void:
	_ok(fr._paged_wide.pitch >= fr._read_pitch + fr._turn_lift - 1e-3 and fr._wide.pitch < fr._read_pitch,
		"the turn's pull-back looks down less steeply than the reading (%.1f against %.1f), or the control (%.1f) holds nothing"
			% [fr._paged_wide.pitch, fr._read_pitch, fr._wide.pitch])


## A reading begun part way (a scrub) finds the book open at its first frame, the cover and the entrance behind it (control: the
## same reading from the top, its cover shut through the intro).
func _scrubbed_open(format: Format, subs: Subtitles) -> void:
	var pp := format.part_by("book_opens") as BookOpensPart
	Spectrum.virtual_clock = 0.5
	var doc: Dictionary = subs.document
	doc["start_words"] = PackedStringArray(["the", "scene"])
	var scrubbed := pp.book_open_now()
	doc.erase("start_words")
	var top := pp.book_open_now()
	Spectrum.virtual_clock = -1.0
	_ok(is_equal_approx(scrubbed, 1.0) and top < 0.01,
		"a reading begun part way does not find the book open at its first frame (%.2f), or from the top it is open (%.2f)"
			% [scrubbed, top])


## Read through, the book is closed over its back in the outro hold: its front half lies as it lay open, its back half comes
## over it, shut before the show fades out, the eye on it there (the shut book's look, across the spine); open again, it lies
## as it lay (control: the same book shut at the show's start, over its front - its front half over, the eye on the other side).
func _shut_back(format: Format, subs: Subtitles, feed: ShowFeed) -> void:
	var pp := format.part_by("book_opens") as BookOpensPart
	var bk := format.part(BoundBookPart) as BoundBookPart
	var fr := format.part_by("book_framing") as BookFramingPart
	var up := func(n: Node3D) -> float: return n.global_transform.basis.y.normalized().dot(Vector3.UP)
	var at := func(t: float) -> void:
		Spectrum.virtual_clock = t
		Spectrum.current.time = t
		subs._process(0.0)
		for _i in 3:
			format.advance(Spectrum.current, DT, 1.0)
	var done := float((subs.words.back() as Dictionary)["t1"])
	var ending := EndingFeed.new()
	ending.intro_hold = feed.intro_hold
	ending.outro_hold = 6.0
	ending.camera = feed.camera
	ending.length = done + 6.0
	format.feed = ending
	at.call(done - 1.0)
	var open_xf := bk.book.node.transform
	var open_ok: bool = not bk.shut_back() and float(up.call(bk.book.stack_r)) > 0.99
	at.call(ending.length - ShowFeed.END_FADE)
	var front: float = up.call(bk._case_l)
	var back: float = up.call(bk.book.stack_r)
	var over := bk.book.stack_r.global_position.x - bk.book.node.global_position.x
	var eye_on := fr._shot.wide_aim.x - open_xf.origin.x
	_ok(open_ok and bk.shut_back() and pp.book_open_now() < 0.001 and front > 0.99 and back < -0.99 and over < 0.0 and eye_on
		< 0.0,
		"read through, the book is not shut over its back before it fades: front half up %.2f, back half up %.2f, %.2f across, the eye %.2f across"
			% [front, back, over, eye_on])
	var lit := pp.book_fade_out(1.0)
	at.call(ending.length - ShowFeed.END_FADE * 0.5)
	_ok(is_equal_approx(lit, 1.0) and pp.book_fade_out(1.0) < 0.6 and pp.book_fade_out(1.0) > 0.4,
		"shut, the book is not whole until the show's last seconds, then fading (%.2f, then %.2f)" % [lit, pp.book_fade_out(1.0)])
	at.call(done - 1.0)
	_ok(bk.book.node.transform.is_equal_approx(open_xf), "open again, the book does not lie as it lay")
	at.call(0.0)
	var first_front: float = up.call(bk._case_l)
	_ok(not bk.shut_back() and pp.book_open_now() < 0.001 and first_front < -0.99 and float(up.call(bk.book.stack_r)) > 0.99
		and fr._shot.wide_aim.x - open_xf.origin.x > 0.0,
		"control: shut at the show's start the book is over its front, its front half over (%.2f) and the eye that side"
			% first_front)
	Spectrum.virtual_clock = -1.0
	format.feed = feed


## The cut-outs, given a new shape as each spread stands, cast their own shadows: after the desk has stood and its casters were
## cut ([ShadowCasters]), no piece of the pool has a twin cut once from an old shape, and each still casts (control: a mesh not
## marked so is given a twin and stops casting itself).
func _own_shadows(format: Format) -> void:
	var pp := format.part_by("spread_layers") as SpreadLayersPart
	var own := pp._pool.all(func(m: MeshInstance3D) -> bool:
		return not m.has_meta("shadow_twin") and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var holder := Node3D.new()
	var plain := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	plain.mesh = quad
	holder.add_child(plain)
	ShadowCasters.cut_under(holder, 0.1)
	var twinned := plain.has_meta("shadow_twin") and plain.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.free()
	_ok(pp._pool.size() > 0 and own and twinned,
		"the cut-outs do not cast their own shadows after the desk's casters are cut, or the control (twinned %s) holds nothing"
			% twinned)

## A show stopped and played again keeps its format, its parts released: the desk's candles still burn after the release, as
## nothing dresses the desk again while nothing about it changed (control: the light let go, its candles are gone).
func _kept_lit(format: Format) -> void:
	var pp := format.part_by("spread_layers") as SpreadLayersPart
	var flames := (format.part_by("set") as SetPart)._flames
	var lit := func() -> bool: return not flames.things.is_empty() and is_instance_valid(flames.root)
	var before: bool = lit.call()
	format.release()
	var after: bool = lit.call()
	flames.release()
	_ok(before and after and not lit.call(),
		"the desk's candles burn on after the show is released for a play again (control: the light let go, they are gone)")

func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails.append(what)


## popup_check's document.
func _document() -> String:
	var src := FileAccess.get_file_as_string("res://tests/format/popup_check.gd")
	var a := src.find("const DOC := \"\"\"") + "const DOC := \"\"\"".length()
	return src.substr(a, src.find("\"\"\"", a) - a)


## The show in [param frame], as [param how] says (`broken`: made to break each property but the desk's; `roomless`: what stands
## told no desk), measured from the first frame until the first turn is over.
func _show(doc: String, frame: String, how: String) -> Dictionary:
	var fs := Vector2(Format.FRAME_SIZES[frame])
	var stage := SubViewport.new()
	stage.size = Vector2i((fs * 432.0 / minf(fs.x, fs.y)).round())
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	var format: Format = Format.make("popup")
	var fr := format.part_by("book_framing") as BookFramingPart
	var broken := how == "broken"
	if broken:
		fr.settings["rise"] = 0.5
		fr.settings["rise_at"] = -0.4
		fr.settings["tall_ease"] = 0.0
		fr.settings["enter_far"] = 1.0
		fr.settings["drift"] = 0.0
		fr.settings["read_near"] = 0.5
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var feed := HeldFeed.new()
	feed.intro_hold = INTRO
	feed.camera = 1.0
	if broken:
		feed.cameras = [{"sort": "popup", "out_before": 0.5}]
	format.feed = feed
	format.begin_session()
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = _timeline(doc, SHORT_INTRO if broken else INTRO)
	subs.document = {"source": doc, "inks": {}, "popup": DESIGN}
	# (a candle on the desk for [method _kept_lit]; a document's `parts` reads the settings broken above again)
	if not broken:
		subs.document["parts"] = {"desk_look": {"things": ["pillar"]}}
	add_child(subs)
	subs.set_process(false)
	format.bind_captions(subs)
	if not _scrub_held:
		_scrub_held = true
		_scrubbed_open(format, subs)
	var t := 0.0
	Spectrum.virtual_clock = 0.0
	Spectrum.current.time = 0.0
	subs._process(0.0)
	format.advance(Spectrum.current, 0.0, 1.0)
	var pp := format.part(SpreadLayersPart) as SpreadLayersPart
	if broken:
		fr.book.standing = func(_s: int) -> BookKit.Standing: return null
		for m: Variant in pp._pool.slice(12):
			(m as MeshInstance3D).visible = false
		pp._pool.resize(12)
	elif how == "roomless":
		var deskless := Deskless.new(pp)
		fr.book.standing = func(s: int) -> BookKit.Standing: return deskless.book_standing(s)
	var tp: BookPagesPart = format.answerer("the_pages")
	var bk := format.part(BoundBookPart) as BoundBookPart
	var cam := format.part(PageCameraPart) as PageCameraPart
	var lay: BookLayout = tp.pages.layout
	var p0: Array = (lay.pages[0] as Dictionary)["words"]
	var left_end := float(tp.pages.lay_t0[int(p0[p0.size() - 1])])
	var lift := float(tp.pages.lay_t0[int((lay.pages[2] as Dictionary)["words"][0])]) - float(bk._turn_lead())
	var out := {"tallest": pp.book_standing(0).tallest, "room": pp.book_standing(0).desk_reach, "far": INF, "close": [],
		"targets": [], "spread": [], "pieces": [], "open_before": 0.0, "open_after": 0.0, "enter": [], "title_open": 1.0,
		"left_end_across": -1.0}
	var opens_at: float = fr.book.opens_at.call()
	var title_at := INTRO + Format.title_at("popup")
	var last := -INF
	var spread_to := lift + bk.turns.secs_from(0) + 0.2
	while t < spread_to:
		t += DT
		Spectrum.virtual_clock = t
		Spectrum.current.time = t
		subs._process(DT)
		format.advance(Spectrum.current, DT, 1.0)
		await get_tree().process_frame
		var open: float = bk.book.open_now.call()
		if t <= INTRO - 0.3:
			out["open_before"] = maxf(float(out["open_before"]), open)
		if absf(t - (INTRO + OpensShuts.new().opening + 1.0)) < DT * 0.5:
			out["open_after"] = open
		if absf(t - title_at) < DT * 0.5:
			out["title_open"] = open
		if t < opens_at:
			(out["enter"] as Array).append(cam.distance())
		if open >= BookFramingPart.OPEN:
			out["far"] = minf(float(out["far"]), _top_reach(bk, stage))
		var shot := fr.page_shot()
		var close: bool = fr._want >= 0 and bk.book.spread == 0 and bk.book.turn_t < 0.0 and shot != null
		if close:
			(out["targets"] as Array).append([t, shot.close_aim, shot.close_dist])
		if absf(t - (left_end - BEFORE_END)) < DT * 0.5 and bk.book.spread == 0:
			out["left_end_across"] = fr._across
		# (the look wholly close and the camera near its distance: a lazy camera trails a moving look, never quite arriving)
		var come := close and fr._k_target >= 0.999 and absf(cam.distance() - shot.close_dist) <= NEAR_ENOUGH * shot.close_dist
		var tops := _tops(pp)
		if come and t - last >= EVERY:
			last = t
			# the word being read is what must be in frame: close, the book and what stands on it run past the frame's edges
			var over := PackedVector3Array()
			var word := _word_read(tp)
			if word != Vector3.INF:
				over.append(word)
			(out["close"] as Array).append({"t": t, "rect": _seen(bk, stage, over)})
		if t >= lift - 0.1:
			var z := BookKit.PAGE_H * 0.5
			var paper := PackedVector3Array([Vector3(-1.0, 0.0, -z), Vector3(1.0, 0.0, -z), Vector3(-1.0, 0.0, z),
				Vector3(1.0, 0.0, z)])
			paper.append_array(tops)
			(out["spread"] as Array).append({"rect": _seen(bk, stage, paper), "turning": bk.book.turn_t >= 0.0, "t": t})
		var k: float = bk.turns.over()
		if bk.book.turn_t >= 0.0 and k >= 0.33 and k <= 0.67:
			var stood := 0
			for m: Variant in pp._pool:
				stood += 1 if (m as MeshInstance3D).visible else 0
			var whole: int = pp._scene(bk.book.spread).pieces.size() + pp._scene(bk.book.turn_to).pieces.size()
			(out["pieces"] as Array).append([stood, whole])
	Spectrum.virtual_clock = -1.0
	if not _light_held:
		_light_held = true
		_turn_held_high(fr)
		_own_shadows(format)
		_shut_back(format, subs, feed)
		_kept_lit(format)
	Director.hold(false)
	Director.detach()
	subs.queue_free()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	return out


## Where the word being read lies on its page (the book's units), INF for none.
static func _word_read(tp: BookPagesPart) -> Vector3:
	var r: WordsRead.Place = tp.pages.reading()
	if r == null:
		return Vector3.INF
	var w: Dictionary = tp.pages.layout.words[r.word]
	var c: Vector2 = (w["rect"] as Rect2).get_center()
	return Vector3(c.x / BookLayout.PAGE.x - (1.0 if int(w["page"]) % 2 == 0 else 0.0), 0.0,
		(c.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H)


## The top edge of each panel of every piece standing in the book now, in pairs (the book's units), read off the pieces as they
## are stood: each crease's foot on its page, raised along the spread's crease by the piece's height.
static func _tops(pp: SpreadLayersPart) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m: Variant in pp._pool:
		var mi := m as MeshInstance3D
		if not mi.visible:
			continue
		var mat := mi.material_override as ShaderMaterial
		var feet: PackedVector3Array = mat.get_shader_parameter("foot")
		var up: Vector3 = mat.get_shader_parameter("crease") * float(mat.get_shader_parameter("height"))
		var on := PackedVector3Array()
		for f in feet:
			if f.z == 0.0:
				break
			var page_dir: Vector3 = mat.get_shader_parameter("leaf_l" if f.z < 0.0 else "leaf_r")
			var org: Vector3 = mat.get_shader_parameter("org_l" if f.z < 0.0 else "org_r")
			on.append(org + page_dir * f.x + Vector3(0.0, 0.0, f.y) + up)
		for i in on.size() - 1:
			out.append_array([on[i], on[i + 1]])
	return out


## How far toward the reader (the book's z; behind the spine below 0) the frame's top edge meets the page's plane, through the
## book's own eye: -INF where it looks over it.
static func _top_reach(bk: BoundBookPart, stage: SubViewport) -> float:
	var cam: Camera3D = bk.book.cam
	var at := Vector2(stage.size.x * 0.5, 0.0)
	var from := cam.project_ray_origin(at)
	var way := cam.project_ray_normal(at)
	var plane: float = bk.book.node.global_position.y
	if way.y >= -1e-5:
		return -INF
	var hit := from + way * ((plane - from.y) / way.y)
	return (hit.z - bk.book.node.global_position.z) / bk.book.node.scale.z


## Where the points [param pts] (the book's units) land in the frame, as shares of it.
func _seen(bk: BoundBookPart, stage: SubViewport, pts: PackedVector3Array) -> Rect2:
	var cam: Camera3D = bk.book.cam
	var size := Vector2(stage.size)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		var w: Vector3 = bk.book.node.global_transform * p
		if cam.is_position_behind(w):
			return Rect2(-1.0, -1.0, 3.0, 3.0)
		var s := cam.unproject_position(w) / size
		lo = lo.min(s)
		hi = hi.max(s)
	return Rect2(lo, hi - lo)


## Whether [param r] (shares of the frame) lies in the frame, within [constant SLACK].
static func _inside(r: Rect2, slack := SLACK) -> bool:
	return r.position.x >= -slack and r.position.y >= -slack and r.end.x <= 1.0 + slack and r.end.y <= 1.0 + slack


## The show [param got] judged: `{property: [holds, what was seen]}`, said on a line as [param tag].
func _judge(got: Dictionary, tag: String) -> Dictionary:
	var out := {}
	out["opens"] = [float(got["open_before"]) <= 0.0 and float(got["open_after"]) >= 0.99,
		"open %.2f before the intro hold ends, %.2f after it has opened" % [float(got["open_before"]), float(got["open_after"])]]
	var enter: Array = got["enter"]
	var away := false
	for i in range(1, enter.size()):
		away = away or float(enter[i]) > float(enter[i - 1]) * 1.002
	# (how far it comes in: its start against the nearest it comes over the entrance - a lazy camera trails the sweep, so it is
	# still on its way in as the cover opens)
	var nearest := float(enter.min()) if not enter.is_empty() else 1.0
	var ratio := float(enter[0]) / maxf(nearest, 1e-4) if enter.size() > 1 else 1.0
	out["entrance"] = [ratio >= ENTER_LEAST and not away and float(got["title_open"]) <= 0.0,
		"starts %.2f times as far as it ends%s, the cover %.2f open at the title moment"
			% [ratio, ", moving away" if away else "",
			float(got["title_open"])]]
	# the look handed the camera never still long while the spread is read close
	var targets: Array = got["targets"]
	var still := 0.0
	var since := 0
	for i in targets.size():
		var a: Array = targets[since]
		var b: Array = targets[i]
		if (a[1] as Vector3).distance_to(b[1]) > STILL_MOVE * float(b[2]) or absf(float(a[2]) - float(b[2])) > STILL_MOVE \
			* float(b[2]):
			since = i
		still = maxf(still, float(b[0]) - float(a[0]))
	out["drifts"] = [targets.size() > 30 and still < STILL, "the look stood still %.1f s at most over %d frames close" % [still,
		targets.size()]]
	out["across"] = [float(got["left_end_across"]) > 0.02, "%.2f of the way across %.0f s before the left page's last word"
		% [float(got["left_end_across"]), BEFORE_END]]
	var worst := ""
	var close: Array = got["close"]
	for c: Variant in close:
		if not _inside(c["rect"], TALL_SLACK if tag.ends_with("portrait") else SLACK):
			worst = "%s at %.1f s" % [str(c["rect"]), float(c["t"])]
	out["in_frame"] = [close.size() >= SAMPLES and worst.is_empty() and float(got["tallest"]) >= TALL,
		"%d moments come to, %s; scenery %.2f tall" % [close.size(), "all in frame" if worst.is_empty() else "out: " + worst,
			float(got["tallest"])]]
	var turn_bad := ""
	var turned := false
	for s: Variant in got["spread"]:
		var r: Rect2 = s["rect"]
		turned = turned or bool(s["turning"])
		# (in a frame as wide as it is tall or wider the turn's look is nearer than the whole spread, its outer edges past the
		# frame's: centered there; whole and centered in a taller frame)
		var whole: bool = _inside(r, TALL_SLACK) if tag.begins_with("portrait") or tag.ends_with("portrait") else true
		if not whole or absf(r.get_center().x - 0.5) > (TALL_SLACK if tag.ends_with("portrait") else MIDDLE):
			turn_bad = "%s at %.2f s" % [str(r), float(s["t"])]
	out["turn"] = [turned and turn_bad.is_empty(), "the spread %s" % ("centered" if turn_bad.is_empty() else
		"off: " + turn_bad)]
	var short := ""
	var pieces: Array = got["pieces"]
	for p: Variant in pieces:
		if int(p[0]) < int(p[1]):
			short = "%d of %d" % [int(p[0]), int(p[1])]
	out["pieces"] = [not pieces.is_empty() and short.is_empty(), "%d moments mid-turn%s" % [pieces.size(),
		"" if short.is_empty() else ", one standing " + short]]
	out["desk"] = [float(got["far"]) >= -float(got["room"]), "the top edge %.2f behind the spine, the desk %.2f"
		% [-float(got["far"]), float(got["room"])]]
	var said: Array = []
	for p: Variant in PROPERTIES:
		said.append("%s %s (%s)" % [p, "ok" if bool(out[p][0]) else "BROKEN", String(out[p][1])])
	print("popup_camera_check: %s - %s" % [tag, "; ".join(said)])
	return out


## Every printed word said at [constant WORD] seconds a word, from the end of an intro hold [param intro] s long, with the rests
## the pop-up's walk gives the voice: a take's shape without a voice host.
func _timeline(doc: String, intro: float) -> Array:
	var said := String(FormatWalk.new("popup", Callable()).spoken(doc, FrontMatter.field_of(doc, "title"))["body"])
	var text := Manuscript.strip_frontmatter(said)
	text = RegEx.create_from_string("<!--\\s*hesitation\\s*:\\s*([0-9.]+)\\s*-->").sub(text, " @rest:$1 ", true)
	text = Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true).replace("\n", " ").replace("\t", " ")
	var out: Array = []
	var t := intro
	var si := 0
	for raw in text.split(" ", false):
		var word := String(raw).strip_edges()
		if word.begins_with("@rest:"):
			t += float(word.substr(6))
			continue
		if word == "." or word.is_empty() or word.begins_with("#"):
			continue
		out.append({"text": word, "t0": t, "t1": t + WORD * 0.85, "sentence": si, "emph": 0})
		t += WORD
		if word.rstrip("\"')*_").ends_with("."):
			si += 1
			t += 0.45
	return out


## What stands as the pop-up part says, told of no desk under it: each the same as long as the part's is.
class Deskless:
	extends RefCounted
	var part: SpreadLayersPart
	var held := {}

	func _init(p: SpreadLayersPart) -> void:
		part = p

	func book_standing(s: int) -> BookKit.Standing:
		var st := part.book_standing(s)
		if not held.has(st):
			var copy := BookKit.Standing.new()
			copy.edges = st.edges
			copy.tallest = st.tallest
			held[st] = copy
		return held[st]


## A show with its end known: [member length] long.
class EndingFeed:
	extends HeldFeed

	var length := 0.0

	func show_length() -> float:
		return length


## The show's clock, the session's virtual one, with no end known.
class HeldFeed:
	extends ShowFeed

	func show_time() -> float:
		return maxf(Spectrum.virtual_clock, 0.0)

	func lead() -> float:
		return intro_hold
