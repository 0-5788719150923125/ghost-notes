extends Node

## popup_camera_check - that the pop-up book's reading camera frames the page being read and the whole spread at a turn, in a
## landscape frame and a portrait one.
##
##   tests/run_boot_probe.sh tests/format/popup_camera_check.gd 400 --seed 7
##
## Needs a real boot (the book's parts reach Director and Spectrum) but not a renderer: it drives the pop-up book over
## popup_check's document read at 0.35 s a word, with the rests its walk gives the voice ([PopupWalk]), and measures where the
## book's own eye puts the paper. Held, in each frame:
## - half through the left page's words, the left page is the page in the middle of the frame, all of it in the frame and
##   fitted: across most of a portrait frame's width, up most of a landscape frame's height;
## - half through the right page's words, the same of the right page;
## - just before the leaf lifts, and with the leaf half over, the whole spread is in the frame.
##
## The control, which must fail: the same show framed as the novel is ([BookFramingPart]'s `close_on: line`, the line read),
## whose portrait frame loses the spread before the turn and never fits a page.

const DT := 1.0 / 30.0
const WORD := 0.35
const INTRO := 2.0
## The least of the frame's binding side a page fills close, and how near the middle its middle stands (a share of the width).
const FITS := 0.8
const MIDDLE := 0.12
## How far past the frame's edge a corner may stand (a share of it): the camera's slow wander and breath.
const SLACK := 0.02

var _fails: Array = []
var _checks := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var doc := _document()
	for frame in ["landscape", "portrait"]:
		var got := await _show(doc, frame, "page")
		_judge(got, frame, false)
	# control: the novel's framing, the line read, in portrait
	var control := await _show(doc, "portrait", "line")
	var before := _fails.size()
	_judge(control, "portrait", true)
	var caught := _fails.size() - before
	_fails.resize(before)
	_ok(caught > 0, "control: the line read's framing holds the page and the spread in portrait, so the check holds nothing")
	if _fails.is_empty():
		print("popup_camera_check: ALL OK (%d checks)" % _checks)
	else:
		for f in _fails:
			print("FAIL: " + String(f))
		print("popup_camera_check: %d FAILED of %d" % [_fails.size(), _checks])
	get_tree().quit(1 if not _fails.is_empty() else 0)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails.append(what)


## popup_check's document.
func _document() -> String:
	var src := FileAccess.get_file_as_string("res://tests/format/popup_check.gd")
	var a := src.find("const DOC := \"\"\"") + "const DOC := \"\"\"".length()
	return src.substr(a, src.find("\"\"\"", a) - a)


## The show in [param frame], its book framed `close_on` [param close_on]: at each moment, where the left page, the right page and
## the spread land in the frame - `{moment: {left, right, spread: Rect2 in shares of the frame}}`.
func _show(doc: String, frame: String, close_on: String) -> Dictionary:
	var fs := Vector2(Format.FRAME_SIZES[frame])
	var stage := SubViewport.new()
	stage.size = Vector2i((fs * 432.0 / minf(fs.x, fs.y)).round())
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	var format: Format = Format.make("popup")
	format.part_by("book_framing").settings["close_on"] = close_on
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var feed := HeldFeed.new()
	feed.intro_hold = INTRO
	feed.camera = 1.0
	format.feed = feed
	format.begin_session()
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = _timeline(doc)
	subs.document = {"source": doc, "inks": {}}
	add_child(subs)
	subs.set_process(false)
	format.bind_captions(subs)
	var t := 0.0
	Spectrum.virtual_clock = 0.0
	Spectrum.current.time = 0.0
	subs._process(0.0)
	format.advance(Spectrum.current, 0.0, 1.0)
	var tp = format.answerer("the_pages")
	var bk := format.part(BoundBookPart) as BoundBookPart
	var lay: BookLayout = tp._layout
	var p0: Array = (lay.pages[0] as Dictionary)["words"]
	var p1: Array = (lay.pages[1] as Dictionary)["words"]
	var lift := float(tp._lay_t0[int((lay.pages[2] as Dictionary)["words"][0])]) - float(bk._turn_lead())
	var at := {"left": float(tp._lay_t0[int(p0[p0.size() / 2])]), "right": float(tp._lay_t0[int(p1[p1.size() / 2])]),
		"before": lift - 0.1, "turning": lift + 0.8}
	var times: Array = at.values()
	times.sort()
	var out := {}
	for want in times:
		while t < float(want):
			t += DT
			Spectrum.virtual_clock = t
			Spectrum.current.time = t
			subs._process(DT)
			format.advance(Spectrum.current, DT, 1.0)
			await get_tree().process_frame
		var name: String = at.find_key(want)
		out[name] = {"left": _seen(bk, stage, -1.0, 0.0), "right": _seen(bk, stage, 0.0, 1.0),
			"spread": _seen(bk, stage, -1.0, 1.0), "turning": bk._turn_t >= 0.0, "spread_i": bk._spread}
	Spectrum.virtual_clock = -1.0
	Director.hold(false)
	Director.detach()
	subs.queue_free()
	stage.queue_free()
	for _i in 3:
		await get_tree().process_frame
	return out


## Where the paper from [param from] to [param to] across (the book's units, the spine at 0) lands in the frame, as shares of
## it.
func _seen(bk: BoundBookPart, stage: SubViewport, from: float, to: float) -> Rect2:
	var cam: Camera3D = bk._cam
	var size := Vector2(stage.size)
	var z := BookKit.PAGE_H * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in [Vector3(from, 0.0, -z), Vector3(to, 0.0, -z), Vector3(from, 0.0, z), Vector3(to, 0.0, z)]:
		var w: Vector3 = bk._book.global_transform * (p as Vector3)
		if cam.is_position_behind(w):
			return Rect2(-1.0, -1.0, 3.0, 3.0)
		var s := cam.unproject_position(w) / size
		lo = lo.min(s)
		hi = hi.max(s)
	return Rect2(lo, hi - lo)


## Whether [param r] (shares of the frame) lies in the frame, within [constant SLACK].
static func _inside(r: Rect2) -> bool:
	return r.position.x >= -SLACK and r.position.y >= -SLACK and r.end.x <= 1.0 + SLACK and r.end.y <= 1.0 + SLACK


## The show [param got] in [param frame] judged ([param control]: said only as a count).
func _judge(got: Dictionary, frame: String, control: bool) -> void:
	var tag := "%s%s" % ["control " if control else "", frame]
	print("popup_camera_check: %s - left page %s, right page %s, spread before the turn %s, mid-turn %s" % [tag,
		str(got["left"]["left"]), str(got["right"]["right"]), str(got["before"]["spread"]), str(got["turning"]["spread"])])
	for side in ["left", "right"]:
		var r: Rect2 = got[side][side]
		var fill := r.size.x if frame == "portrait" else r.size.y
		_ok(_inside(r) and fill >= FITS and absf(r.get_center().x - 0.5) <= MIDDLE,
			"%s: half through the %s page's words, it is not the page fitted in the middle of the frame (%s, fills %.2f)"
				% [tag, side, str(r), fill])
	for m in ["before", "turning"]:
		var r: Rect2 = got[m]["spread"]
		_ok(_inside(r), "%s: %s the leaf lifts, the whole spread is not in the frame (%s)" % [tag, "just before" if m
			== "before" else "while", str(r)])
	_ok(bool(got["turning"]["turning"]) and not bool(got["before"]["turning"]),
		"%s: the moments are not before and during the turn" % tag)


## Every printed word said at [constant WORD] seconds a word with the rests the pop-up's walk gives the voice: a take's shape
## without a voice host.
func _timeline(doc: String) -> Array:
	var title := FrontMatter.field_of(doc, "title")
	var said := String(PopupWalk.new().spoken(doc, title)["body"])
	var text := (title + " . " if not title.is_empty() else "") + Manuscript.strip_frontmatter(said)
	text = RegEx.create_from_string("<!--\\s*hesitation\\s*:\\s*([0-9.]+)\\s*-->").sub(text, " @rest:$1 ", true)
	text = Manuscript._rx(Manuscript.COMMENT).sub(text, " ", true).replace("\n", " ").replace("\t", " ")
	var out: Array = []
	var t := INTRO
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


## The show's clock, the session's virtual one, with no end known.
class HeldFeed:
	extends ShowFeed

	func show_time() -> float:
		return maxf(Spectrum.virtual_clock, 0.0)

	func lead() -> float:
		return intro_hold
