extends FormatPart
class_name BrowsingPart

## BrowsingPart - a reading as somebody browsing the web on a device's screen: the screen the face of the set's thing that plays
## [member FIELDS] `role`, the web pages its definition's grammar reads ([WebScript], the part `web`) browsed by the browsing
## engine ([ScreenBrowsing]), what lies round it its definition's own ([TopPart], or any set). The voice reads what is on the
## page; the hand acts in the rests the voice leaves for it (`<!-- action-hold -->`, sized by the same [method WebScript.phases]
## the acts are placed by: the spine follows the words, its gaps part places the acts).
##
## Everything on the screen is a function of show time: the acts as they fell ([BrowseActs]), each page's scroll worked out from
## them and the words heard ([Scrolled]), the chapter's own clock its status bar reads ([method clock_of]) - so an export draws
## what the live reading drew and a reading that restarts lands on the right page. The device never moves; the camera does
## ([FlatSight], answering `page_shot`): turned to landscape it swings a quarter turn round it and the screen's content
## counter-turns against the same curve, laid out for the new shape at the half-way point.
##
## How the note's citations are shown is its to set (`citations`, `citation_marks`, `references`: [Citations]): the pages are
## parsed from the words so printed, and footnoted, each page sets its notes after its writing ([WebPage]).
##
## Test: tests/format/tablet_camera_check.gd (a tablet on a desk), tests/format/browsing_unit.gd (a reader on a counter),
## tests/format/tablet_unit.gd (the grammar and the page).

const FIELDS := {
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "tablet",
		"blurb": "What the device's thing plays in the set: the thing whose face is the screen."},
	"face": {"label": "Face", "type": "key", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"glow": {"label": "Glow", "type": "number", "default": 1.15,
		"blurb": "How bright its screen shines by itself, lit (the Dispatch desk's tablet, in a darker room, is 0.6)."},
	"light": {"label": "Light", "type": "map", "default": {}, "fields": {
		"color": {"label": "Color", "type": "color", "default": "#cce0ff"},
		"energy": {"label": "Energy", "type": "number", "default": 0.22},
		"reach": {"label": "Reach", "type": "meters", "default": 0.32},
		"up": {"label": "Over the glass", "type": "meters", "default": 0.07}},
		"blurb": "What the lit screen throws on what it lies on, for a screen as tall as `sight` is written for."},
	"sight": {"label": "Sight", "type": "map", "default": {}, "fields": FlatSight.SCHEMA["fields"],
		"blurb": "How the screen is looked at: how far and steeply, wide and near, and each page's arc between them."},
	"hand": {"label": "Hand", "type": "map", "default": {}, "fields": Scrolled.SCHEMA["fields"],
		"blurb": "How its pages are scrolled: where the line being read is kept, and what is worth a swipe."},
	"status": {"label": "Status bar", "type": "map", "default": {}, "fields": {
		"from": {"label": "Earliest", "type": "whole", "default": 1260},
		"over": {"label": "Over", "type": "whole", "default": 300},
		"charge": {"label": "Charge", "type": "list", "of": {"type": "number"}, "default": [34.0, 88.0]},
		"least": {"label": "Least", "type": "number", "default": 5.0},
		"percent": {"label": "A percent", "type": "number", "default": 360.0}},
		"blurb": "What its status bar says as the chapter begins: a time of day from `from` over the next `over` minutes and a charge between two, drawn from the chapter; how long a percent lasts (s)."},
	"citations": {"label": "Citations", "type": "choice", "options": ["inline", "footnotes", "off"], "default": "inline",
		"note": true,
		"blurb": "How a source cited in parentheses, (Author, 2015), is shown on a page: `inline` as written, `footnotes` a small mark where it stood and its reference after the page's writing, `off` taken out. Never read aloud."},
	"citation_marks": {"label": "Footnote marks", "type": "choice", "options": ["numbers", "letters"], "default": "numbers",
		"note": true,
		"blurb": "What a footnote is marked with, counted afresh on each page: `numbers` 1, 2, 3 or `letters` a, b, c."},
	"references": {"label": "References", "type": "choice", "options": ["hidden", "printed"], "default": "hidden", "note": true,
		"blurb": "With footnotes, the references section at the end of the note (found by its shape): `hidden`, its footnotes carrying it, or `printed` as written."},
}


## The screen browsed: its pages, the hand's steps replayed and drawn...
var screen := ScreenBrowsing.new()
## ...the acts where they fell, each page's scroll, how it is looked at, and its face where it lies.
var acts := BrowseActs.new()
var scrolls: Scrolled
var sight: FlatSight
var glass := FaceLaid.new()
## This frame's screen, how far the device is turned, what the hand is at ([method BrowseActs.hand_at]) and the moment it is.
var shown := ScreenBrowsing.State.new()
var turned := 0.0
var hand := 0
var now := 0.0

var _subs: Object = null
var _doc: Dictionary = {}
var _source := ""
var _title := ""
var _retype := false             # the note set how its citations are shown: laid out again
var _rev := -1
var _pictures := PicturesRead.new(Illustrations.path_for)
var _fade := BrowseActs.WHOLE
var _glow: OmniLight3D
var _light := Vector3.ZERO       # what it throws: how bright, how far, how high it hangs
var _clock := PackedFloat32Array()
var _minutes := 0                # the status bar as the chapter begins, how far its charge may fall and how long a percent lasts
var _charge := 0.0
var _least := 0.0
var _percent := 1.0
var _start_si := -1              # a mid-way start: the spoken index the reading begins at
var _shot := FlatShot.new()
var _up := FlatSight.Up.new()
var _framed := false
var _snap := true
var _scroll_o := 0               # the layout [method _scroll_in] scrolls for

## The document as a frame reads it ([method _hold_doc]): the spoken words' indexes, each word's page, which pages are real, each
## page's first and last spoken index, and the notifications with the spoken word each comes after.
var _spoken := PackedInt32Array()
var _word_page := PackedInt32Array()
var _page_real := PackedByteArray()
var _page_from := PackedInt32Array()
var _page_to := PackedInt32Array()
var _notes: Array = []
var _note_after := PackedInt32Array()


# --- mount ---------------------------------------------------------------------------

func took_parts() -> void:
	_take_settings()


func _take_settings() -> void:
	scrolls = Scrolled.new(setting("hand"))
	sight = FlatSight.new(setting("sight"))
	var light: Dictionary = Schema.filled(setting("light"), FIELDS["light"])
	_light = Vector3(float(light["energy"]), float(light["reach"]), float(light["up"]))
	screen.glow = float(setting("glow"))


func mount(_st: SubViewport) -> void:
	screen.textures = _pictures.texture_for
	screen.mount(self)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(String((Schema.filled(setting("light"), FIELDS["light"]) as Dictionary)["color"]))
	_glow.omni_range = _light.y
	_glow.light_energy = 0.0
	format.world_root.add_child(_glow)


## The set has stood ([SetPart]): the screen drawn onto the face of the thing playing [member FIELDS] `role`, its glass as lit as
## the screen is, and where that face lies for the camera and the touches.
func stood(on: Dictionary) -> void:
	var face := String(setting("face"))
	var rig: PropRig = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	if screen.glass_on(rig, face) == null:
		return
	glass = FaceLaid.of(rig, face, format.world_root)
	sight.fit(glass.size.y)
	_glow.omni_range = _light.y * sight.sized
	_glow.position = glass.xf * Vector3(0.0, 0.0, _light.z * sight.sized)
	_cut()


## Where the top it lies on is seen from widest, in the world.
func top_seen() -> Transform3D:
	return sight.seen_from(_world_of(ScreenBrowsing.logical(0) * 0.5))


func begin_session() -> void:
	screen.seed = format.feed.session_seed()
	_reset_reading()
	_cut()


func release() -> void:
	_subs = null
	_pictures.release()
	_reset_reading()


func _cut() -> void:
	_snap = true


## The reading from its start, or from a mid-way start (a scrub): everything before its first word was read long ago, so every
## tap, page, scroll and turn up to there has happened before the first frame, its past spaced by the chapter's own clock.
func _reset_reading() -> void:
	scrolls.still()
	var spoken: PackedInt32Array = _doc.get("spoken", PackedInt32Array())
	var asked: Array = _doc.get("actions", [])
	# (each run of acts given the gap the gaps part leaves round it: its lead after the word before, its tail before the next)
	var gaps := format.part_by("gaps")
	# the intro this reading was started with: the voice's lead-in is fixed at Play
	_clock = clock_of(spoken.size(), asked, maxf(0.0, format.feed.intro_hold),
		float(gaps.setting("lead")) + float(gaps.setting("tail")))
	SpineState.of(format).follow_words(_norms(), PackedByteArray(), _start_si, _clock)
	gaps.call("take_acts", asked)
	acts.take(gaps.call("schedule"))


## How long a word is reckoned to take (s).
const WORD := 0.4


## The chapter's own clock: when each of its [param words] spoken words falls (s), estimated as a voice reads it - [param intro]
## before the first, [constant WORD] a word, [param acts] ([WebScript]'s, each `after` a word and `dur` long) rested for together
## where they come, [param gap] round each run of them. The same from the top or from a mid-way start, so what is read off it (a
## status bar's time, how far a battery has run down) says where the reading is, never how it got there.
static func clock_of(words: int, acts_asked: Array, intro: float, gap: float) -> PackedFloat32Array:
	var rests := {}
	for a: Dictionary in acts_asked:
		var k := int(a["after"])
		rests[k] = float(rests.get(k, 0.0)) + float(a["dur"])
	var out := PackedFloat32Array()
	out.resize(words)
	var t := intro
	for j in words:
		if rests.has(j):
			t += float(rests[j]) + gap
		out[j] = t
		t += WORD
	return out


## The spoken words as they are matched to the voice's.
func _norms() -> PackedStringArray:
	var out := PackedStringArray()
	for k: int in _doc.get("spoken", PackedInt32Array()):
		out.append(String((_doc["words"][k] as Dictionary)["norm"]))
	return out


# --- the Format contract ---------------------------------------------------------------

func owns_bookend() -> bool:
	return true


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_source = ""
	_doc = {}
	_hold_doc()
	# the old screen goes with the old document
	shown = ScreenBrowsing.State.new()
	turned = 0.0
	hand = 0
	_fade = BrowseActs.WHOLE
	screen.begin({})
	scrolls.begin({}, screen, acts)
	_reset_reading()
	return true


func advance(_features: Variant, delta: float, bookend: float) -> void:
	var feed := format.feed
	var t := maxf(feed.show_time(), 0.0)
	var slen := feed.show_length()
	var b := bookend if slen > 0.0 and t > slen * 0.5 else clampf(t / 1.2, 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	light_world(format.world_env, b * feed.live_fade)
	_ensure_doc()
	_pictures.land()
	var was := now
	now = heard_now(_subs, t)
	if absf(now - was) > 1.0:
		_cut()                      # a seek (the scrubber, in a file session): the camera lands at once
	if not _doc.is_empty() and _subs != null and is_instance_valid(_subs):
		# the words heard handed to the spine, which has the gaps part place the acts where more came ([method planned_first])
		(format.part_by("spine")).take_words(heard_words(_subs), false)
	acts.take((format.part_by("gaps")).call("schedule"))
	shown = _state_at(now)
	_glow.light_energy = _light.x * shown.on
	_frame_camera(delta)
	_show()


# --- the document ----------------------------------------------------------------------

## How the note's citations are shown, as its rows say ([Citations]).
func citations_how() -> Dictionary:
	return {"citations": String(setting("citations")), "marks": String(setting("citation_marks")),
		"references": String(setting("references"))}


func settings_changed() -> void:
	super.settings_changed()
	_retype = true


func _ensure_doc() -> void:
	var bound := _subs != null and is_instance_valid(_subs)
	var same := not _doc.is_empty() and _rev == Illustrations.revision and not _retype
	if same and bound and not format.doc_changed(_subs):
		return
	var src := ""
	var title := ""
	if bound:
		var d: Dictionary = _subs.get(&"document")
		src = String(d.get("source", ""))
		title = String(d.get("title", ""))
		if title.is_empty():
			title = FrontMatter.field_of(src, "title")
	if (same and src == _source and title == _title) or (src.is_empty() and not _doc.is_empty()):
		return
	_retype = false
	_source = src
	_title = title
	if _rev != Illustrations.revision:
		_pictures.forget()
	_rev = Illustrations.revision
	_read_doc(src)


## The pages of [param src] laid out, its citations shown as the note says: the words so printed, each note's words by its mark.
func _read_doc(src: String) -> void:
	var how := citations_how()
	var cited := Citations.printed(src, how)
	_doc = WebScript.parse(String(cited["text"]), String(format.key))
	_doc["citations"] = cited["notes"]
	_doc["citation_marks"] = how["marks"]
	_hold_doc()
	# read on a worker from now, so a page's are there before it comes up
	for pg: Dictionary in _doc["pages"]:
		for b: Dictionary in pg["blocks"]:
			if b.has("key"):
				_pictures.warm([b["key"]])
	_start_si = -1
	if _subs != null and is_instance_valid(_subs):
		var from: Variant = (_subs.get(&"document") as Dictionary).get("start_words", PackedStringArray())
		if from is PackedStringArray and not (from as PackedStringArray).is_empty():
			_start_si = WordMatch.find_run(_norms(), from)
	screen.begin(_doc)
	scrolls.begin(_doc, screen, acts)
	_reset_reading()
	print("ghost: %s - %d pages, %d actions, %d spoken words" % [format.key, (_doc["pages"] as Array).size(),
		(_doc["actions"] as Array).size(), _spoken.size()])


## What a frame reads of the document, held as it changes ([method _ensure_doc]).
func _hold_doc() -> void:
	_spoken = _doc.get("spoken", PackedInt32Array())
	_word_page = PackedInt32Array()
	for w: Dictionary in _doc.get("words", []):
		_word_page.append(int(w["page"]))
	var pages: Array = _doc.get("pages", [])
	_page_real = PackedByteArray()
	_page_from = PackedInt32Array()
	_page_to = PackedInt32Array()
	for pg: Dictionary in pages:
		_page_real.append(1 if bool(pg.get("real", false)) else 0)
		_page_from.append(-1)
		_page_to.append(-1)
	for si in _spoken.size():
		var p := _word_page[_spoken[si]]
		if _page_from[p] < 0:
			_page_from[p] = si
		_page_to[p] = si
	_notes = _doc.get("notes", [])
	_note_after = PackedInt32Array()
	for n: Dictionary in _notes:
		_note_after.append(int(n["after"]))
	# what its status bar says is the chapter's, not the session's: a live reading's session seed is a hash of its text
	var first := String((pages[0] as Dictionary).get("url", "")) if not pages.is_empty() else ""
	var status: Dictionary = Schema.filled(setting("status"), FIELDS["status"])
	_minutes = int(status["from"]) + int(_drawn(first, "clock") * float(status["over"]))
	_charge = lerpf(float(status["charge"][0]), float(status["charge"][1]), _drawn(first, "batt"))
	_least = float(status["least"])
	_percent = float(status["percent"])


## A 0..1 the chapter fixes, its first page at [param url].
func _drawn(url: String, salt: String) -> float:
	return float(hash([_title, url, salt]) & 0xFFFF) / 65535.0


# --- the words -------------------------------------------------------------------------

## The words as the spine follows them ([member SpineState.follower]: subtitle word -> spoken index; when each spoken word began
## and ended).
func words_heard() -> ReadingFollower:
	return SpineState.of(format).follower


## Where the acts fell, as the gaps part placed them: the pages' scrolls worked out again from them. Asked by the spine each time
## it plans.
func planned_first() -> void:
	if not _doc.is_empty():
		acts.take((format.part_by("gaps")).call("schedule"))
		var heard := words_heard()
		scrolls.plan(heard.st0, heard.st1)


## Where the reading is now ([WordsRead]), its `word` the chapter's spoken index; null for none.
func reading() -> WordsRead.Place:
	if _subs == null or not is_instance_valid(_subs):
		return null
	return WordsRead.at(words_heard().map, float(_subs.call(&"cursor")))


# --- the screen, replayed ----------------------------------------------------------------

## The whole screen at [param t], replayed by the browsing engine from the acts as they fell - and beside it the turn, the
## dissolve and what the hand is at. Cheap (a chapter has tens of acts), and the screen never depends on what the last frame
## showed.
func _state_at(t: float) -> ScreenBrowsing.State:
	var o := acts.orient_at(t)
	_scroll_o = o
	var st := screen.state_at(acts.steps, t, o, _scroll_in)
	turned = acts.turn_at(t)
	_fade = acts.fade_at(t)
	hand = acts.hand_at(t)
	_note_at(st, t)
	# its clock and its charge are the chapter's own, at the word being read; before any word, the time since the start
	var r := reading()
	var read_to := _clock[r.word] + WORD * r.frac if r != null and not _clock.is_empty() else now
	st.minutes = _minutes + int(read_to / 60.0)
	st.battery = clampf(_charge - read_to / _percent, _least, 100.0)
	st.lit = _lit(st.page, r)
	return st


## Page [param p]'s scroll at [param at] in the layout [member _scroll_o]: the browsing engine's scroll.
func _scroll_in(p: int, at: float) -> float:
	return scrolls.at(p, at, _scroll_o)


## The screen handed to the browsing engine to draw: during a turn's dissolve both layouts, the one turned to faded in over the
## other, each at its page's place in it.
func _show() -> void:
	if _fade.z < 0.0:
		screen.show(shown)
		return
	screen.show(_laid_for(int(_fade.x)), _laid_for(int(_fade.y)), _fade.z)


## This frame's screen laid out for orientation [param o].
func _laid_for(o: int) -> ScreenBrowsing.State:
	var s := shown.copy()
	s.orient = o
	if shown.page >= 0:
		s.scroll = snappedf(scrolls.at(shown.page, now, o), 0.5)
	return s


## The notification banner up at [param t], if any: [member ScreenBrowsing.State.note] and how long it has been up.
func _note_at(st: ScreenBrowsing.State, t: float) -> void:
	var span := WebScript.NOTE_HOLD + WebScript.NOTE_SLIDE * 2.0
	var st0 := words_heard().st0
	for k in _notes.size():
		var si := _note_after[k]
		if si >= st0.size() or st0[si] == ReadingFollower.NO_TIME:
			continue
		var u := t - (st0[si] + WebScript.NOTE_IN)
		if u >= 0.0 and u < span:
			st.note = _notes[k]
			st.note_u = u


## The highlight, letter by letter: what [method WebPage.draw] needs to color the words of [param page] as the voice reaches them
## - the word being said ([param r]) and how far through it, and when each word already said was spoken, so its color can cool
## ([method WordsRead.trail]). Null while nothing is read.
func _lit(page: int, r: WordsRead.Place) -> LitWords:
	if r == null or page < 0:
		return null
	var heard := words_heard()
	var trail := WordsRead.trail(_spoken, heard.st0, heard.st1, r.word, now, BookKit.TRAIL_OVER)
	var out := LitWords.new()
	out.now = now
	for wi: int in trail.said:
		if _word_page[wi] == page:
			out.said[wi] = trail.said[wi]
	if trail.front >= 0 and _word_page[trail.front] == page and now - trail.front_span.y <= BookKit.TRAIL_OVER:
		out.front = trail.front
		out.span = trail.front_span
		out.frac = r.frac
	return screen.lit(out)


# --- the camera ----------------------------------------------------------------------------

## What the camera frames ([FlatSight]). The quarter turn is the acts' eased curve, a heading no spring follows: a move the hand
## makes.
func _frame_camera(delta: float) -> void:
	var page := shown.page
	_up.page = page
	_up.what = "%s|%d|%d|%d" % [shown.app, page, shown.tab, shown.orient]
	_up.turned = turned
	_up.orient = shown.orient
	_up.busy = hand & BrowseActs.BUSY != 0
	_up.looked = page >= 0 and _page_real[page] == 1
	_up.since = now - acts.arrived_at(page, now) if page >= 0 else 0.0
	_up.arc = _arc(page)
	if _snap:
		sight.snap()
		_snap = false
	sight.step(_up, scrolls.band, delta)
	sight.frame(_shot, glass, _up, _world_of(Vector2(ScreenBrowsing.logical(shown.orient).x * 0.5, sight.line)))
	_shot.eye = format.world_camera
	_shot.now = now
	_shot.wander_at = now
	_framed = true


## What its page camera frames now: null before the first frame.
func page_shot() -> FlatShot:
	return _shot if _framed else null


## How far into page [param page]'s arc the reading is ([method FlatSight.arc]).
func _arc(page: int) -> float:
	var r := reading()
	if r == null or page < 0 or _page_from[page] < 0:
		return 0.0
	var n := _page_to[page] - _page_from[page] + 1
	return sight.arc(WritingWatch.Reading.through(clampf((float(r.word - _page_from[page]) + r.frac) / float(n), 0.0, 1.0), n))


## A point of the screen as it is laid out now ([method ScreenBrowsing.logical] pixels), on the glass in the world.
func _world_of(p: Vector2) -> Vector3:
	return glass.point(ScreenBrowsing.content_xf(shown.orient) * p, ScreenBrowsing.SIZE)


## Debug line for probes.
func debug_line() -> String:
	var cam := format.part_by("page_camera")
	var r := reading()
	return (String(cam.call(&"debug_line")) + " | " if cam != null else "") \
		+ "app %s tab %s page %d orient %d turn %.2f scroll %.0f kb %.2f typed '%s' reading %s battery %.1f%%" % [shown.app,
			str(shown.tabs), shown.page, shown.orient, turned, shown.scroll, shown.kb, shown.typed,
			"%d (%.2f)" % [r.word, r.frac] if r != null else "-", shown.battery] \
		+ (" hop %s (%s)" % [shown.hop, "page" if shown.hop_page else "white"] if not shown.hop.is_empty() else "")
