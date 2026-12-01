extends FormatPart
class_name OpeningPart

## OpeningPart - how a format with a world of its own opens and closes (next/formats_as_data.md; the Intro & outro card's opening,
## [Openings], drawn as [ShowOpening] says): the show's name over the world thrown out of focus ([TitleCard], [IntroBlur], the
## eye's focus pulled in as the first word comes), the picture brought up over `fade_up` seconds and down to black over the outro
## from the end of the last word ([method Openings.fade_out]) - so it owns the whole-show fade. When the words come is the part's
## that follows them (the format's [method Format.words_followed]); the name and byline are the document's `title` and `byline`. A
## format whose opening and close are its own (or a part of it) says so by answering `opening_held_at()` (else the spine's
## `opening_at()`) (where the settle before it begins), `close_from()` (where the close begins), `pull_at(t, opening, pull)` (the
## focus pull as it has it) and `brightness_scale(t)` (its own blacks over the fades).
##
## Test: tests/studio/studio_script_check.gd (the title waits for the first word, the close for the last).

const FIELDS := {
	"face": {"label": "Face", "type": "text", "default": "roman", "blurb": "The face the name is set in, by its key ([Fonts])."},
	"italic": {"label": "Byline face", "type": "text", "default": "book_italic",
		"blurb": "The face the byline is set in, by its key."},
	"ink": {"label": "Ink", "type": "color", "default": [0.93, 0.9, 0.86], "blurb": "The name's color, `[r, g, b]`."},
	"fade_up": {"label": "Fade up", "type": "num", "default": 1.2,
		"blurb": "How long the picture takes to come up from black (s)."},
}

var _blur: IntroBlur = null
var _title: TitleCard = null
var _subs: Object = null
var _doc_v := -2


func mount(_st: SubViewport) -> void:
	# (over everything else the format draws, whenever it adds it: the blur reads the picture as it ends, the name over that)
	_blur = IntroBlur.new(ShowOpening.INTRO_SHADER)
	_blur.z_index = 1
	format.add_child(_blur)
	_title = TitleCard.new()
	_title.face = Fonts.face(String(setting("face")))
	_title.italic = Fonts.face(String(setting("italic")))
	_title.ink = color("ink")
	_title.z_index = 2
	format.add_child(_title)


## The name it shows ([TitleCard]) and the blur it throws the world out of focus with ([IntroBlur]): what a format tints or looks
## at.
func title() -> TitleCard:
	return _title


func blur() -> IntroBlur:
	return _blur


func owns_bookend() -> bool:
	return true


func bind_captions(subs) -> bool:
	_subs = subs
	_doc_v = -2
	return false


func release() -> void:
	_subs = null


func on_stage_resized(_size: Vector2) -> void:
	if _blur != null:
		_blur.queue_redraw()
	if _title != null:
		_title.queue_redraw()


func advance(_features, _delta: float, _bookend: float) -> void:
	if _title == null:
		return
	_read_document()
	var t := maxf(format.feed.show_time(), 0.0)
	var now := float(_subs.now()) if _subs != null and is_instance_valid(_subs) and _subs.has_method("now") else t
	var w := format.words_followed()
	if format.world_env != null:
		var close := float(format.asked("close_from", [], last_word()))
		var own := float(format.asked("brightness_scale", [now], 1.0))
		format.world_env.adjustment_brightness = clampf(clampf(t / maxf(float(setting("fade_up")), 0.01), 0.0, 1.0)
			* Openings.fade_out(now, close, format.feed.tail()) * format.feed.live_fade * own, 0.0, 1.0)
	# (a format whose opening is its own holds it - a desk's, a letter's - else the spine's)
	var opening := float(format.asked("opening_held_at", [], format.asked("opening_at", [], opening())))
	var style := ShowOpening.style_of(format.feed.opening, bool(w.get("midway", false)))
	var attrs: CameraAttributesPractical = format.world_camera.attributes as CameraAttributesPractical if format.world_camera \
		!= null else null
	var pull := ShowOpening.pull(style, now, opening, int(w.get("heard_n", 0)) > 0)
	pull = float(format.asked("pull_at", [now, opening, pull], pull))
	ShowOpening.lens(pull, _blur, attrs)
	_title.alpha = ShowOpening.title_alpha(style, now, opening, int(w.get("heard_n", 0)) > 0)
	_title.fisheye = format.feed.fisheye()
	_title.queue_redraw()


## Where the opening's settle before the first word begins (show time, s): INF until the first word is heard.
func opening() -> float:
	var follower: ReadingFollower = format.words_followed().get("follower")
	if follower == null or follower.said0.is_empty() or follower.said0[0] == ReadingFollower.NO_TIME:
		return INF
	return follower.said0[0] - Openings.settle(follower.said0[0])


## Where the close begins (show time, s): the end of the last word, INF until it is heard. Nothing the hands do holds it.
func last_word() -> float:
	var w := format.words_followed()
	var follower: ReadingFollower = w.get("follower")
	var n := int(w.get("spoken_n", 0))
	if follower == null or n == 0:
		return INF
	var last := follower.known_last()
	return follower.st1[last] if last >= n - 1 else INF


## The name and byline as the document says, where it changed ([LiveDocument], counted).
func _read_document() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var v := LiveDocument.version(_subs)
	if v >= 0 and v == _doc_v:
		return
	_doc_v = v
	var d: Dictionary = _subs.get("document") if _subs.get("document") is Dictionary else {}
	_title.channel = String(d.get("title", ""))
	_title.byline = String(d.get("byline", ""))
