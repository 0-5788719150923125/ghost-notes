extends Node

## book_leap_check - that a bound book opened far from where it lay takes its leaves over, never lying at another page from one
## frame to the next ([BoundBookPart], [LeafLeap], [member OpenBook.leap]).
##
##   tests/run_boot_probe.sh tests/format/book_leap_check.gd 300 --seed 7
##
## Needs a real boot (the book's parts reach Director and Spectrum) but not a renderer: it mounts the book over a chapter of
## [constant WORDS] words, gives it a leap as a part beside it would, and says where it is wanted as such a part does
## (`book_spread_wanted`), stepping the show a frame at a time. Held:
## - `far`: wanted [constant FAR] spreads on, the pages lying open are kept a frame, then a heap goes over - the book at the
##   spread it lands on, short of the one wanted, the heap's two faces and its edges shown, the left page still the one kept -
##   and its last leaves are fanned one by one, each quicker than a leaf turned in reading, to the spread wanted; the blocks
##   and the heap are together the whole book every frame;
## - `back`: wanted far back, the heap goes the other way and lands past the spread wanted, fanned back to it;
## - `near`: wanted a few spreads on, no heap goes over: the leaves between are fanned;
## - `sought`: the show sought to another moment, the book lies at the spread wanted at once.
## The control, which must fail `far`: the same book given no leap lies at the spread wanted in one frame.

const DT := 1.0 / 30.0
const WORDS := 5200
const FAR := 9

var _fails: Array = []
var _checks := 0
var _want := 0
var _t := 0.0
var _subs: Subtitles
var _format: Format


func _ready() -> void:
	_run.call_deferred()


## Where the book is wanted, as a part beside it answers `book_spread_wanted`.
func _wanted(_own: int) -> int:
	return _want


func _run() -> void:
	Illustrations.use_for_test({"index": {}}, true)
	var stage := SubViewport.new()
	stage.size = Vector2i(432, 243)
	stage.own_world_3d = true
	add_child(stage)
	Director.detach()
	var format: Format = Format.make("book")
	format.mount(stage)
	Director.attach(stage, format)
	Director.hold(true)
	var feed := HeldFeed.new()
	format.feed = feed
	format.begin_session()
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	var doc := _document()
	subs.words = _timeline(doc)
	subs.document = {"source": doc, "inks": {}}
	add_child(subs)
	subs.set_process(false)
	format.bind_captions(subs)
	var bk := format.part(BoundBookPart) as BoundBookPart
	var book := bk.book
	_subs = subs
	_format = format
	Spectrum.virtual_clock = 0.0
	Spectrum.current.time = 0.0
	subs._process(0.0)
	format.advance(Spectrum.current, 0.0, 1.0)
	while _t < bk.opened_by() + 1.0:
		_step()
		await get_tree().process_frame
	var spreads := bk.pages.layout.spreads()
	_ok(spreads > FAR + 3 and book.open >= 1.0 and book.spread == 0,
		"the fixture: a book of %d spreads lying open at its first" % spreads)
	bk._spread_by = Callable(self, "_wanted")

	# the control first: no leap to make
	_want = FAR
	_step()
	_ok(book.spread == FAR and book.turn_t < 0.0, "control: a book given no leap lies at the spread wanted in one frame")
	_want = 0
	_step()

	book.leap = LeafLeap.new()
	var total := book.stack_depth.y + book.stack_depth.w
	var got := await _leap(bk, FAR, total)
	_ok(got["kept_first"] and got["heap"] > 10 and got["whole"] and got["at"] == FAR - LeafLeap.FAN_MOST
		and got["faces"] and got["kept_shown"] and got["fans"] == LeafLeap.FAN_MOST
		and got["fan_most"] <= LeafLeap.FAN_SECS + DT * 2.0 and got["ended"] and not book.leap.back,
		"far: kept a frame, a heap over %d frames to spread %d, %d leaves fanned in at most %.2f s each, the book whole (%s)"
			% [got["heap"], got["at"], got["fans"], got["fan_most"], got])
	got = await _leap(bk, 1, total)
	_ok(got["heap"] > 10 and got["whole"] and got["at"] == 1 + LeafLeap.FAN_MOST and got["fans"] == LeafLeap.FAN_MOST
		and got["ended"] and got["went_back"],
		"back: the heap goes the other way and lands past the spread wanted, fanned back to it (%s)" % got)
	got = await _leap(bk, 1 + LeafLeap.FAN_MOST, total)
	_ok(got["heap"] == 0 and got["fans"] == LeafLeap.FAN_MOST and got["ended"],
		"near: no heap goes over, the leaves between are fanned (%s)" % got)
	_want = FAR + 2
	_t += 30.0
	_step()
	_step()
	_ok(book.spread == FAR + 2 and not book.leap.busy() and book.turn_t < 0.0,
		"sought: the show sought to another moment, the book lies at the spread wanted at once (spread %d)" % book.spread)

	if _fails.is_empty():
		print("book_leap_check: ALL OK (%d checks)" % _checks)
	else:
		for f: Variant in _fails:
			print("FAIL: " + String(f))
		print("book_leap_check: %d FAILED of %d" % [_fails.size(), _checks])
	get_tree().quit(1 if not _fails.is_empty() else 0)


## The show a frame on.
func _step() -> void:
	_t += DT
	Spectrum.virtual_clock = _t
	Spectrum.current.time = _t
	_subs._process(DT)
	_format.advance(Spectrum.current, DT, 1.0)


## The book wanted at spread [param want] and stepped until it lies there (ten seconds at most): what was seen on the way.
func _leap(bk: BoundBookPart, want: int, total: float) -> Dictionary:
	var book := bk.book
	var out := {"kept_first": false, "heap": 0, "whole": true, "at": -1, "faces": true, "kept_shown": true, "fans": 0,
		"fan_most": 0.0, "ended": false, "went_back": false}
	var from := book.spread
	_want = want
	_step()
	# (the frame it is wanted: the pages open are kept, the book where it lay)
	out["kept_first"] = book.leap.held and book.spread == from and not book.leap.running()
	var fan_for := 0.0
	var was_turning := false
	for i in 300:
		_step()
		await get_tree().process_frame
		if book.leap.running():
			out["heap"] = int(out["heap"]) + 1
			out["at"] = book.spread
			out["went_back"] = book.leap.back
			var lie := book.leap.lies(book.leap.over())
			out["whole"] = bool(out["whole"]) and absf(book.stack_depth.y + book.stack_depth.w + lie.thick - total) < 1e-4
			out["faces"] = bool(out["faces"]) and book.leaf_t.visible and bk._heap_under.visible and bk._heap_body.visible
			var kept_on := book.leaf_r if book.leap.back else book.leaf_l
			out["kept_shown"] = bool(out["kept_shown"]) and (kept_on.material_override as ShaderMaterial) \
				.get_shader_parameter("front") == bk._kept[2 if book.leap.back else 0].picture()
		else:
			out["whole"] = bool(out["whole"]) and absf(book.stack_depth.y + book.stack_depth.w - total) < 1e-4
		var turning := book.turn_t >= 0.0
		if turning:
			fan_for += DT
		elif was_turning:
			out["fans"] = int(out["fans"]) + 1
			out["fan_most"] = maxf(float(out["fan_most"]), fan_for)
			fan_for = 0.0
		was_turning = turning
		if book.spread == want and not turning and not book.leap.busy():
			out["ended"] = true
			break
	return out


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


## A chapter of [constant WORDS] words in short paragraphs.
func _document() -> String:
	var out := PackedStringArray(["# The Long Way Round", ""])
	var line := PackedStringArray()
	for i in WORDS:
		line.append(["river", "stone", "lantern", "morning", "the", "over", "quiet", "window"][hash(i) % 8])
		if line.size() == 60:
			out.append(" ".join(line).capitalize() + ".")
			out.append("")
			line.clear()
	return "\n".join(out)


## Every word of [param doc] a third of a second after the one before, from the book's opening on.
func _timeline(doc: String) -> Array:
	var out: Array = []
	var t := 10.0
	var si := 0
	for raw in doc.replace("\n", " ").split(" ", false):
		if raw == "#":
			continue
		out.append({"text": raw, "t0": t, "t1": t + 0.28, "sentence": si, "emph": 0})
		t += 0.33
		if raw.ends_with("."):
			si += 1
	return out


## The show's clock, the session's virtual one, with no end known.
class HeldFeed:
	extends ShowFeed

	func show_time() -> float:
		return maxf(Spectrum.virtual_clock, 0.0)
