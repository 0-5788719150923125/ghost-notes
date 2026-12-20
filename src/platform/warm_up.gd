extends RefCounted
class_name WarmUp

## WarmUp - what the app makes by itself so that Play never waits: the voice said ahead, the show built, throws and screens
## worked out. Each is offered by whoever does it ([method offer]) and listed on the Pipeline card beside what a person asks for
## ([WarmUpRows]), so nothing is made without a row that says so.
##
## WHETHER IT IS AT WORK IS ASKED, NEVER TOLD: an offer is a question (`() -> String`: what it is doing, "" at rest), so none can
## be left saying it is busy after it ended, and one whose object is freed is dropped. Offering tells whoever shows it to look
## ([WorkWatch]); one at rest that begins again says so with [method WorkWatch.moved]. Asked on the app's thread.
##
## Test: tests/note/warm_up_unit.gd.

## What is made by itself, in the order it is listed.
const KINDS := {
	"voice": {"label": "Live voice", "blurb": "The reading planned and its voice made ahead, so Play starts at once. It is made again each time the words or a voice change."},
	"model": {"label": "Voice model", "blurb": "The voice's program started and its models loaded, once a session."},
	"show": {"label": "Stage", "blurb": "What the show stands on the stage, built off it so the app stays smooth: Play waits for whatever of it is not ready."},
	"throws": {"label": "Throws", "blurb": "Where what is thrown lands, worked out once and kept."},
	"screens": {"label": "Screens", "blurb": "What a screen in the show plays, read once and kept."},
}

static var _offers := {}         # kind -> {doing: Callable, stop: Callable, lacks: Callable}


## Work of kind [param kind] ([constant KINDS]) offered: [param doing] `() -> String` says what it is doing, "" at rest, and
## [param stop] ends it, where it can be. [param lacks] `() -> String` says what there still is to make while nothing is being
## made, "" once it is all there: at rest is not ready. A kind offered again is the newest's.
static func offer(kind: String, doing: Callable, stop := Callable(), lacks := Callable()) -> void:
	if not KINDS.has(kind):
		push_error("WarmUp: no kind called '%s'" % kind)
		return
	_offers[kind] = {"doing": doing, "stop": stop, "lacks": lacks}
	WorkWatch.moved()


## What [param kind] is doing, "" at rest or never offered.
static func doing(kind: String) -> String:
	if not _offers.has(kind):
		return ""
	var ask: Callable = _offers[kind]["doing"]
	if not ask.is_valid():
		_offers.erase(kind)
		return ""
	return String(ask.call())


## What [param kind] has still to make, "" where it is ready.
static func lacks(kind: String) -> String:
	var ask: Callable = _offers[kind]["lacks"] if _offers.has(kind) else Callable()
	return String(ask.call()) if ask.is_valid() else ""


## Whether [param kind] can be ended.
static func stops(kind: String) -> bool:
	return _offers.has(kind) and (_offers[kind]["stop"] as Callable).is_valid()


## [param kind] ended, where it can be.
static func stop(kind: String) -> void:
	if stops(kind):
		(_offers[kind]["stop"] as Callable).call()


## Every offer let go of: for a test.
static func forget() -> void:
	_offers.clear()
