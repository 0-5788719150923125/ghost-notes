extends FormatPart
class_name OpeningPart

## OpeningPart - how a format opens and closes (next/formats_as_data.md; the Intro & outro card's opening, [Openings], drawn as
## [ShowOpening] says): the show's name over the picture thrown out of focus ([TitledOver], [IntroBlur], the eye's focus pulled in
## as the first word comes), and, where it has the whole-show fade (`own_fade`), the world brought up over `fade_up` seconds and
## down to black over the outro from the end of the last word ([method Openings.fade_out]). When the words come is the part's that
## follows them (the format's [method Format.words_followed]); a show that follows no words opens as its intro's hold ends. THE
## NAME STANDS FOR THE WHOLE INTRO: the settle is the voice's rest after it, never seconds taken out of the hold. The name and
## byline are the document's `title` and `byline`. THE INTRO IS THE TOP'S, AND THE DOCUMENT SAYS WHERE A READING BEGAN: one
## started part way (a scrub; its `start_words`, `start_index`, `start_time`) opens on the picture, sharp, in every format, with a
## part following its words or none ([method opens_as]). A format whose opening is its own (or a part of it) says so by answering
## `opening_held_at()` (where the settle before it begins) and `close_held_at()` (where the close begins). Else the spine's
## ([SpineState]) has it, and where the close begins, the focus pull as the black has it and its own blacks over the fades.
##
## EVERY FORMAT HAS ONE: a definition that writes none is given the plain one, which fades nothing itself ([method
## Format._opened]).
##
## Test: tests/studio/studio_script_check.gd (the title waits for the first word, the close for the last).

const FIELDS := {
	"face": {"label": "Face", "type": "ref", "to": "fonts", "default": "roman",
		"blurb": "The face the name is set in, by its key ([Fonts])."},
	"italic": {"label": "Byline face", "type": "ref", "to": "fonts", "default": "book_italic",
		"blurb": "The face the byline is set in, by its key."},
	"ink": {"label": "Ink", "type": "color", "default": "#ede6db", "blurb": "The name's color."},
	"ink_with": {"label": "Ink goes with", "type": "map", "fields": MakeDress.TOLD, "default": {},
		"blurb": "The color of what a note keeps that the name's goes with, as it changes (none: the ink alone)."},
	"fade_up": {"label": "Fade up", "type": "seconds", "default": 1.2,
		"blurb": "How long the picture takes to come up from black."},
	"own_fade": {"label": "Fades the world", "type": "toggle", "default": true,
		"blurb": "It has the whole-show fade: the world's brightness up from black and down to it. Off: the fade is whatever else has it (another part's, else the Director's), and this draws the name and the focus pull alone."},
}

var _blur: IntroBlur = null
var _title: TitledOver = null
var _subs: Object = null
var _seen := -2
## The words as the spine follows them and what it answers of the opening and the close ([SpineState]), taken once; null without
## a spine.
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)


func mount(_st: SubViewport) -> void:
	# (over everything else the format draws, whenever it adds it: the blur reads the picture as it ends, the name over that)
	_blur = IntroBlur.new()
	_blur.z_index = 1
	format.add_child(_blur)
	_title = TitledOver.new()
	_title.face = Fonts.face(String(setting("face")))
	_title.italic = Fonts.face(String(setting("italic")))
	_title.ink = color("ink")
	_title.z_index = 2
	format.add_child(_title)
	_read_document()


## The name it shows ([TitledOver]) and the blur it throws the world out of focus with ([IntroBlur]): what a format tints or looks
## at.
func title() -> TitledOver:
	return _title


func blur() -> IntroBlur:
	return _blur


## What a note keeps of the set's things handed on ([TopPart]): the name's ink going with the color it reads of them.
func took_makes(makes: Dictionary) -> void:
	var row: Dictionary = setting("ink_with")
	if not row.is_empty() and _title != null:
		_title.ink = MakeDress.going_with(color("ink"), row, makes)


## The name it shows, for the part that colors it to stand out from its world (a table's, as its set dresser chose).
func opening_title() -> TitledOver:
	return _title


func owns_bookend() -> bool:
	return bool(setting("own_fade"))


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_seen = -2
	_read_document()
	return false


func release() -> void:
	_subs = null


func on_stage_resized(_size: Vector2) -> void:
	if _blur != null:
		_blur.queue_redraw()
	if _title != null:
		_title.queue_redraw()


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if _title == null:
		return
	_read_document()
	var t := maxf(format.feed.show_time(), 0.0)
	var now := show_now(t)
	if not _settings_taken:
		_take_settings()
	if _own_fade and format.world_env != null:
		light_world(format.world_env, brightness_at(t, now))
	# (the lens's own pull only where the world is this part's to fade: another's camera keeps its depth of field)
	var attrs: CameraAttributesPractical = format.world_camera.attributes as CameraAttributesPractical if _own_fade \
		and format.world_camera != null else null
	ShowOpening.lens(focus_at(now), _blur, attrs)
	_title.alpha = title_alpha_at(now)
	_title.fisheye = format.feed.fisheye()
	_title.queue_redraw()


## The show's time as the words are placed on it: the reading's clock (the feed's [param t] where none is bound), on the clock of
## the reading the words were placed for ([member ReadingFollower.offset], a reading started again part way in it).
func show_now(t: float) -> float:
	var now := heard_now(_subs, t)
	var follower := format.held_words().follower
	return now + (follower.offset if follower != null else 0.0)


## How bright the world is at feed time [param t] and show time [param now] (0-1): up over `fade_up`, down over the outro from
## where the close begins, the show's live fade, and the format's own blacks.
func brightness_at(t: float, now: float) -> float:
	var close := float(format.asked("close_held_at", [], spine_st.close_from() if spine_st != null else last_word()))
	# (a show played past its own length goes on after its words, and goes out only at the end of the longer one)
	if format.feed.played_past > 0.0 and format.feed.show_length() > 0.0:
		close = maxf(close, format.feed.show_length() - format.feed.tail())
	var own := (1.0 - spine_st.fade_at(now)) if spine_st != null else 1.0
	if not _settings_taken:
		_take_settings()
	return clampf(clampf(t / maxf(_fade_up, 0.01), 0.0, 1.0)
		* Openings.fade_out(now, close, format.feed.tail()) * format.feed.live_fade * own, 0.0, 1.0)


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_fade_up = float(setting("fade_up"))
	_own_fade = bool(setting("own_fade"))


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _fade_up := 0.0
var _own_fade := true


## Where the opening's settle begins: the format's own where it holds it (a desk's, a letter's, a table's), else the spine's -
## never before the intro's hold ends ([method ShowFeed.lead]): THE NAME STANDS FOR THE WHOLE INTRO, whatever is placed early. A
## show that opens in the black goes down to it in its intro, and its name with it ([method SpineState.opened_black]): never on
## the black.
func opening_from() -> float:
	if spine_st != null and spine_st.dark0 and not spine_st.midway:
		return spine_st.opening()
	var own := spine_st.opening() if spine_st != null else opening()
	var held := float(format.asked("opening_held_at", [], own))
	# (a format that waits for a word or an act of its own never gets one where nobody speaks and nothing opens it)
	if held == INF and spine_st != null and spine_st.unscripted():
		held = own
	return maxf(held, format.feed.lead())


## The focus pull at show time [param now] (0 the intro's blur, 1 sharp).
func focus_at(now: float) -> float:
	var w := format.held_words()
	var at := opening_from()
	var pull := ShowOpening.pull(opens_as(), now, at, w.heard_n > 0)
	return spine_st.pull(now, at) if spine_st != null else pull


## How far up the name is at show time [param now] (0-1).
func title_alpha_at(now: float) -> float:
	var w := format.held_words()
	return ShowOpening.title_alpha(opens_as(), now, opening_from(), w.heard_n > 0)


## Where the opening's settle before the first word begins (show time, s): INF until the first word is heard.
func opening() -> float:
	var follower := format.held_words().follower
	if follower == null:
		# (no part follows the words: a settle before the first word the captions hold, never inside the intro's hold; a show
		# of scenes opens as the hold ends)
		var lead := format.feed.lead()
		var words := heard_words(_subs)
		var first := float((words[0] as Dictionary).get("t0", lead)) if not words.is_empty() else lead
		return maxf(lead, first - Openings.settle(first))
	if follower.said0.is_empty() or follower.said0[0] == ReadingFollower.NO_TIME:
		return INF
	return follower.said0[0] - Openings.settle(follower.said0[0])


## Where the close begins (show time, s): the end of the last word, INF until it is heard. Nothing the hands do holds it.
func last_word() -> float:
	var w := format.held_words()
	var follower := w.follower
	var n := w.spoken_n
	if follower == null or n == 0:
		return INF
	var last := follower.known_last()
	return follower.st1[last] if last >= n - 1 else INF


## The name and byline as the document says, where it changed ([LiveDocument], counted).
func _read_document() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var v := LiveDocument.version(_subs)
	if v >= 0 and v == _seen:
		return
	_seen = v
	var d: Dictionary = _subs.get("document") if _subs.get("document") is Dictionary else {}
	_midway = started_midway(d)
	if _title == null:
		return
	_title.channel = String(d.get("title", ""))
	_title.byline = String(d.get("byline", ""))


## Whether the reading document [param d] tells of began part way (a scrub: its `start_words`, `start_index`, `start_time`).
static func started_midway(d: Dictionary) -> bool:
	var sw: Variant = d.get("start_words")
	return (sw is PackedStringArray and not (sw as PackedStringArray).is_empty()) or int(d.get("start_index", -1)) > 0 \
		or float(d.get("start_time", 0.0)) > 0.0


## The reading began part way: it opens on the picture, sharp, never on the name again ([method opens_as]).
var _midway := false


## How this reading opens ([constant Openings.ROWS]): the note's way from the top, "none" for one begun part way - as the
## document says it was, whatever part follows the words or none.
func opens_as() -> String:
	return ShowOpening.style_of(format.feed.opening, _midway or format.held_words().midway)


## The moment the opening is shown at: the name up, nothing begun.
const SEEN_AT := 2.0


## The opening as it stands in [param aside] ([StoodAside]), thrown out of focus with the name in its ink over it: `{image,
## contrast}` - how far the ink stands out from what is behind it ([method TitledOver.contrast_on]) - or `{error}`. Each part is
## told it (`open_aside`).
func seen_opening(aside: StoodAside, _args: Dictionary) -> Dictionary:
	format.parts_do(&"open_aside", [SEEN_AT])
	var bare := await _shot_named(aside, 0.0)
	var out := StoodAside.shown(await _shot_named(aside, 1.0) if bare != null else null)
	if not out.has("error"):
		out["contrast"] = TitledOver.contrast_on(bare, _title.ink,
			TitledOver.layout(_title.face, _title.italic, String(_title.channel), String(_title.byline),
				Vector2(bare.get_size())),
				_title.face)
	_title.alpha = 0.0
	_title.queue_redraw()
	aside.hold()
	return out


func _shot_named(aside: StoodAside, alpha: float) -> Image:
	_title.alpha = alpha
	_title.queue_redraw()
	return await aside.shot()
