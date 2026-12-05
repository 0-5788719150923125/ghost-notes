extends FormatPart
class_name BrowsingPart

## BrowsingPart - a reading as somebody browsing the web on a device lying on a desk: its screen the face of the set's thing that
## plays [member FIELDS] `role` (the tablet prop's `screen`, a picture on a face as any screen in a scene shows one), the web
## pages its definition's grammar reads ([WebScript], the part `web`) browsed by the browsing engine ([ScreenBrowsing]: its pages,
## the hand's taps, typing, loads, tabs and keyboard, drawn under the browser's furniture), and the desk round it dressed from the
## note's desk rows ([DeskDress], the definition's `desk_look`, `set` and `environment`). What is its own is how a reading drives
## the screen: the acts read from the gaps, each page's scroll kept on the reading, the turn to landscape, and what its page
## camera frames ([PageCameraPart], answering `page_shot`).
##
## The voice reads what is on the page; the hand acts in the rests the voice leaves for it (`<!-- action-hold -->`, sized by the
## same [method WebScript.phases] this part schedules from). Everything on the screen is a function of show time: actions are
## placed in the gaps between the spoken words that bracket them (the words followed by the definition's spine, the acts placed by
## its gaps part: `spine` and `gaps`, reached by key), handed to the engine as its steps ([method _steps]) and the screen is
## replayed from them every frame ([method _state_at]), scroll included ([method _build_flings]), so an export draws what the live
## reading drew and a reading that restarts lands on the right page.
##
## The device never moves; the camera does. Turning to landscape swings the camera a quarter turn round it (a heading the shot
## hands the camera, no spring's), and the screen's content counter-rotates against the same curve so it stays upright while the
## device turns beneath it, re-laid out for the new shape at the half-way point. The camera's distances are for a screen
## [constant SCREEN] tall, scaled to the face it reads.
##
## How the note's citations are shown is its to set (`citations`, `citation_marks`, `references`: [Citations]): the pages are
## parsed from the words so printed, and footnoted, each page sets its notes after its writing ([WebPage]).
##
## Test: tests/format/tablet_camera_check.gd, tests/format/tablet_unit.gd (the grammar and the page).

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "tablet",
		"blurb": "What the device's thing plays in the set: the thing whose face is the screen."},
	"face": {"label": "Face", "type": "text", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"glow": {"label": "Glow", "type": "number", "default": 1.15,
		"blurb": "How bright its screen shines by itself, lit (the Dispatch desk's tablet, in a darker room, is 0.6)."},
	"citations": {"label": "Citations", "type": "choice", "options": ["inline", "footnotes", "off"], "default": "inline",
		"note": true,
		"blurb": "How a source cited in parentheses, (Author, 2015), is shown on a page: `inline` as written, `footnotes` a small mark where it stood and its reference after the page's writing, `off` taken out. Never read aloud."},
	"citation_marks": {"label": "Footnote marks", "type": "choice", "options": ["numbers", "letters"], "default": "numbers",
		"note": true,
		"blurb": "What a footnote is marked with, counted afresh on each page: `numbers` 1, 2, 3 or `letters` a, b, c."},
	"references": {"label": "References", "type": "choice", "options": ["hidden", "printed"], "default": "hidden", "note": true,
		"blurb": "With footnotes, the references section at the end of the note (found by its shape): `hidden`, its footnotes carrying it, or `printed` as written."},
}

# What it reads of the format it is a part of ([Format]): asked of it, never held.
var world_env: Environment:
	get:
		return format.world_env
	set(x):
		format.world_env = x


var world_root: Node3D:
	get:
		return format.world_root
	set(x):
		format.world_root = x


var world_camera: Camera3D:
	get:
		return format.world_camera
	set(x):
		format.world_camera = x


var document: Dictionary:
	get:
		return format.document
	set(x):
		format.document = x


var key: String:
	get:
		return format.key
	set(x):
		format.key = x


var feed: ShowFeed:
	get:
		return format.feed
	set(x):
		format.feed = x


func where(role: String) -> Vector3:
	return format.where(role)


func doc_changed(subs: Object) -> bool:
	return format.doc_changed(subs)


## The screen the camera's distances are for (meters, 3:4): a face of another size is seen from as much further or nearer.
const SCREEN := Vector2(0.15, 0.2)
## The camera: how far it stands for the whole device and for the line being read, portrait -> landscape (meters, for a screen
## [constant SCREEN] tall; its lens, a long one as in the book, is its world part's).
const WIDE := Vector2(0.64, 0.48)
const NEAR := Vector2(0.39, 0.31)
const PITCH_WIDE := 66.0
const PITCH_NEAR := 74.0
## Where the wide view looks, toward the camera from the screen's middle (a share of the screen's height).
const WIDE_AIM := 0.02
## A context switch (a new page, a new tab, the app opening, a turn) quickens the camera's springs to QUICK_PACE of their time
## for about QUICK_TIME seconds; the band it looks at is followed over LINE_TAU seconds.
const QUICK_PACE := 0.43
const QUICK_TIME := 3.0
const LINE_TAU := 3.0
## A page's arc: the shares of its words spent closing in and letting go, and how many words a
## page needs before it is worth settling into fully.
const ARC_IN := 0.15
const ARC_OUT := 0.15
const ARC_WORDS := 40.0
## The wide view outlasts an arrival: the camera is wide while the hand works, so a page that has just
## come up keeps the wide view for ARRIVE_WIDE seconds, then the arc eases in over ARRIVE_EASE.
const ARRIVE_WIDE := 14.0
const ARRIVE_EASE := 5.0
## The reading band, as shares of the page's viewport: the line being read is kept between these, and
## when it passes the foot a drag brings it to the head. The camera looks at the band's middle and never
## follows the line: at its closest, at every Camera setting, it sees the whole band (gated in
## tablet_camera_check), so the page moves and the camera holds.
const READ_BAND := Vector2(0.25, 0.7)
## A reader swipes before they get there: a paragraph is checked before its first word, in the rest after
## the one before (PARA_LEAD seconds ahead, when the rest is that long), and one that would run past the
## band's foot is swiped up to its head first. A swipe that would move the page less than MIN_SWIPE of
## the viewport is not made: text already in a good place stays where it is.
const PARA_LEAD := 1.8
const MIN_SWIPE := 0.15
## A link this close to the top or bottom of the screen (share of its height) is scrolled into view
## before it is tapped; anywhere else on screen it is tapped where it is.
const LINK_MARGIN := 0.06
## How far into its arc the camera comes for a real page, which is looked at, not read.
const REAL_LOOK := 0.5
## The row of [Cameras] its camera moves by: how close it comes at its closest ([method near_of]).
const CAMERA_ROW := "tablet"
## The screen lights the desk a little, as a lit tablet in a dark room does: its light's reach and height over the glass, for a
## screen [constant SCREEN] tall, and how bright, lit.
const GLOW_RANGE := 0.32
const GLOW_UP := 0.07
const GLOW_ENERGY := 0.22


var _subs: Object = null
var _doc: Dictionary = {}
var _source := ""
var _title := ""
var _retype := false             # the note set how its citations are shown: laid out again
var _rev := -1
var _textures := {}
## The screen browsed ([ScreenBrowsing]): its pages, the hand's steps replayed and drawn.
var screen := ScreenBrowsing.new()
var _steps_of: Array = []        # the acts as the screen's steps ([method _steps])...
var _steps_for: Variant = null            # ...and the schedule they were made from

## The words heard as the spine follows them ([member SpineState.follower]: subtitle word -> spoken index, -1 for none; when each
## spoken word began and ended, -1 unknown), and the acts as its gaps part placed them (`[{a, t0, s}]` by start time).
var _map: Array:
	get: return _follower().map
var _st0: PackedFloat32Array:
	get: return _follower().st0
var _st1: PackedFloat32Array:
	get: return _follower().st1
var _sched: Array:
	get: return (format.part_by("gaps")).call("schedule")
var _flings := {}                # page -> its scroll's moves ([method ScreenBrowsing.move])...
var _fling_t := {}               # ...each move's time...
var _fling_o := {}               # ...and the layout it is in (-1 for none said)

## The acts as they fell ([member _sched]) as a frame reads them ([method _index_sched]): each one's start and speed, its kind,
## its page (-9 none), the layout a turn goes to, and its moments ([method WebScript.phases]): when its page shows, when it ends,
## when its thinking ends (-1 none), and a turn's camera and dissolve.
enum Kind { OTHER, ROTATE, SKIM }
var _sched_of: Variant = null
var _sc_t0 := PackedFloat64Array()
var _sc_s := PackedFloat64Array()
var _sc_kind := PackedByteArray()
var _sc_page := PackedInt32Array()
var _sc_to := PackedInt32Array()
var _sc_show := PackedFloat64Array()
var _sc_end := PackedFloat64Array()
var _sc_think := PackedFloat64Array()
var _sc_cam1 := PackedFloat64Array()
var _sc_fade0 := PackedFloat64Array()
var _sc_fade1 := PackedFloat64Array()

## The document as a frame reads it ([method _hold_doc]): the spoken words' indexes, each word's page, which pages are real, the
## first page's address, and the notifications with the spoken word each comes after.
var _spoken_held := PackedInt32Array()
var _word_page := PackedInt32Array()
var _page_real := PackedByteArray()
var _first_url := ""
var _notes: Array = []
var _note_after := PackedInt32Array()

## This frame's screen ([member _st]) as the camera reads it: its turn, layout, dissolve, whether the hand is busy, the app, tab
## and page up and how lit it is.
var _st_turn := 0.0
var _st_orient := 0
var _st_fade := Vector3(0, 0, -1)
var _st_busy := false
var _st_app := ""
var _st_tab := 0
var _st_page := -3
var _st_on := 0.0
var _scroll_o := 0               # the layout [method _scroll_in] scrolls for

var _root3: Node3D
var _cam: Camera3D
var _env: Environment
var _glow: OmniLight3D
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _desk: DeskDress
var _glass_xf := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
var _glass := SCREEN             # the face read, meters
var _seed := 0
var _st: Dictionary = {}         # this frame's screen state
var _now := 0.0

## What its page camera frames ([method page_shot]), framed each frame ([method _frame_camera]).
var _shot := PageShot.new()
var _framed := false
var _line_y := 0.0
var _ctx := ""
var _quick := 0.0
var _snap := true
var _last_now := 0.0
var _page_span := {}             # page -> Vector2i(first, last) spoken index on it
var _spans := {}                 # "page|orient|block" -> Vector2(top, bottom), see _block_span
var _block_words := {}           # "page|block" -> Array of the words in it
var _start_si := -1              # a mid-way start: the spoken index the reading begins at
var _intro := 0.0                # the intro this reading started with (see _reset_reading)
## The chapter's own clock: when each spoken word falls, estimated as a voice reads it (the intro,
## EST_WORD a word, each run of actions its own rest), the same with or without a scrub. The past of a
## mid-way start is replayed on it, and the status bar's time and battery are read off it at the word
## being read, so they say where the reading is, not how it got there.
var _est_t := PackedFloat32Array()
const EST_WORD := 0.4
## The battery runs down a percent every this many seconds of chapter: 10% an hour.
const BATTERY_PCT_S := 360.0
## A spoken word whose time is not known yet (not "any negative time": words before a mid-way start are
## known, and long past).
const NO_TIME := -1.0


# --- mount ---------------------------------------------------------------------------

func mount(_st: SubViewport) -> void:
	screen.textures = _texture_for
	screen.mount(self)
	_build_world()


## The world is its definition's world part (the root, the environment and the eye); the device and the desk are its set's,
## stood as the desk is dressed ([DeskDress]); its lamp, its fill and the screen's light on the desk stand in it here.
func _build_world() -> void:
	_root3 = world_root
	_env = world_env
	_cam = world_camera
	_lamp = SpotLight3D.new()
	_root3.add_child(_lamp)
	DeskDress.shape_lamp(_lamp)
	_fill = DirectionalLight3D.new()
	_fill.light_energy = 0.16
	_root3.add_child(_fill)
	_fill.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	_desk = DeskDress.new(_lamp, _fill)
	_desk.light.format = self
	_desk.light.root = _root3
	_desk.light.vfov = float((format.part_by("world")).setting("fov"))
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.8, 0.88, 1.0)
	_glow.omni_range = GLOW_RANGE
	_glow.light_energy = 0.0
	_root3.add_child(_glow)


## The set has stood ([SetPart]): the screen drawn onto the face of the thing playing [member FIELDS] `role`, its glass as lit as
## the screen is, and where that face lies (its middle, its axes and its size) for the camera and the touches.
func stood(on: Dictionary) -> void:
	var face := String(setting("face"))
	var rig: PropRig = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	screen.glow = float(setting("glow"))
	if screen.glass_on(rig, face) == null:
		return
	_glass = rig.face_size(face)
	var in_set := rig.node.transform
	if rig.node.is_inside_tree() and _root3.is_inside_tree():
		in_set = _root3.global_transform.affine_inverse() * rig.node.global_transform
	_glass_xf = in_set * rig.face_xf(face)
	_glass_xf.basis = _glass_xf.basis.orthonormalized()
	_glow.omni_range = GLOW_RANGE * _sized()
	_glow.position = _glass_xf * Vector3(0.0, 0.0, GLOW_UP * _sized())
	_snap = true


## The desk's set has stood: its room light and candles lit ([DeskDress]).
func set_stood(on: Dictionary) -> void:
	_desk.stood(on, _root3)


## How much bigger the face read is than the screen the camera's distances are for.
func _sized() -> float:
	return _glass.y / SCREEN.y if _glass.y > 0.0 else 1.0


## The desk dressed as the note's rows and Environment say ([DeskDress]): its number the desk rows' (`seed`), else the note's own,
## from its title.
func _dress_desk(rows: Dictionary, env: Dictionary, title: String) -> void:
	if _root3 == null:
		return
	_desk.light.widest = {"dist": WIDE.x * _sized(), "pitch": PITCH_WIDE}
	_desk.dress(format, rows, env, DeskDress.number(rows, title, "%s desk" % String(key)))


## What the document says of the desk, taken as it changes ([method FormatPart.took_document]): the Format card's desk rows, the
## Environment card's block and the title the desk's number falls back on.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if not _desk.look.is_empty() and not (changed.has("format") or changed.has("environment") or changed.has("title")
			or changed.has("parts")):
		return
	var rows: Dictionary = doc.get("format", {}) if doc.get("format") is Dictionary else {}
	# (the desk's own rows over it, [DeskLookPart])
	var lk := format.part_by("desk_look")
	if lk != null:
		rows = lk.call(&"rows_over", rows)
	_dress_desk(rows, Surroundings.sanitize(Format.environment_of(format, doc)), String(doc.get("title", "")))


## What the desk hands its EnvironmentPart ([DeskDress]): the wide view over the device as it is now.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var aim := _world_of(ScreenBrowsing.logical(0) * 0.5)
	var p := deg_to_rad(PITCH_WIDE)
	var at := aim + Vector3(0.0, sin(p), cos(p)) * WIDE.x * _sized()
	return _desk.environment_inputs(Transform3D(Basis.IDENTITY, at).looking_at(aim, Vector3.UP), _cam.fov if _cam != null
		else 22.0)


## The desk's own lights as the environment tunes them: the lamp and each kind of candle.
func environment_tune() -> void:
	_desk.shine()


func begin_session() -> void:
	_seed = feed.session_seed()
	screen.seed = _seed
	_reset_reading()
	_snap = true


func release() -> void:
	_subs = null
	_reset_reading()


## The desk's candles burn as long as the tablet is in the world: a show stopped and played again keeps the same desk.
func _exit_tree() -> void:
	_desk.light.release()


func _reset_reading() -> void:
	# the intro this reading was started with: the voice's lead-in is fixed at Play
	_intro = maxf(0.0, feed.intro_hold)
	var n := (_doc.get("spoken", PackedInt32Array()) as PackedInt32Array).size()
	_flings = {}
	_fling_t = {}
	_fling_o = {}
	# A reading started mid-way (a scrub): everything before its first word was read long ago, so every
	# tap, page, scroll and turn up to there has happened before the first frame. The past is spaced as a
	# voice would have read it, each run of actions given its own rest.
	var rests := {}
	for a: Variant in _doc.get("actions", []):
		var k := int((a as Dictionary)["after"])
		rests[k] = float(rests.get(k, 0.0)) + float((a as Dictionary)["dur"])
	_est_t = PackedFloat32Array()
	_est_t.resize(n)
	var tp := _intro
	# (each run of actions given the gap the gaps part leaves round it: its lead after the word before, its tail before the next)
	var gp := format.part_by("gaps")
	var gap := float(gp.setting("lead")) + float(gp.setting("tail"))
	for j in n:
		if rests.has(j):
			tp += float(rests[j]) + gap
		_est_t[j] = tp
		tp += EST_WORD
	# the words followed by the spine from the top, or from a mid-way start with its past spaced by that estimate; the acts handed
	# to the gaps part, none placed
	var norms := PackedStringArray()
	if not _doc.is_empty():
		for k in (_doc["spoken"] as PackedInt32Array):
			norms.append(String((_doc["words"][k] as Dictionary)["norm"]))
	SpineState.of(format).follow_words(norms, PackedByteArray(), _start_si, _est_t)
	(format.part_by("gaps")).call("take_acts", _doc.get("actions", []))



# --- the Format contract ---------------------------------------------------------------

func owns_bookend() -> bool:
	return true


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_source = ""
	_doc = {}
	_hold_doc()
	# the old screen goes with the old document
	_st = {}
	_st_turn = 0.0
	_st_orient = 0
	_st_fade = Vector3(0, 0, -1)
	_st_busy = false
	_st_app = ""
	_st_tab = 0
	_st_page = -3
	_st_on = 0.0
	screen.begin({})
	_spans = {}
	_block_words = {}
	_reset_reading()
	return true


func advance(_features: Variant, delta: float, bookend: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	var slen := feed.show_length()
	var b := bookend if slen > 0.0 and t > slen * 0.5 else clampf(t / 1.2, 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	_env.adjustment_brightness = clampf(b * feed.live_fade, 0.0, 1.0)
	_ensure_doc()
	_now = heard_now(_subs, t)
	# A seek (the scrubber, in a file session) is a cut, not a move: the camera lands at once.
	if absf(_now - _last_now) > 1.0:
		_snap = true
	_last_now = _now
	if not _doc.is_empty() and _subs != null and is_instance_valid(_subs):
		# the words heard handed to the spine, which has the gaps part place the acts where more came ([method planned_first])
		(format.part_by("spine")).take_words(heard_words(_subs), false)
	_st = _state_at(_now)
	_glow.light_energy = GLOW_ENERGY * _st_on
	if _desk.look.is_empty():
		# (a desk of its own until a document says otherwise)
		_dress_desk({}, Surroundings.sanitize({}), "")
	_desk.light.tick(t)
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
	if not _doc.is_empty() and _rev == Illustrations.revision and _subs != null and is_instance_valid(_subs) \
		and not doc_changed(_subs) and not _retype:
		return
	var src := ""
	var title := ""
	if _subs != null and is_instance_valid(_subs):
		var d: Dictionary = _subs.get(&"document")
		src = String(d.get("source", ""))
		title = String(d.get("title", ""))
		if title.is_empty():
			title = FrontMatter.field_of(src, "title")
	if src == _source and title == _title and _rev == Illustrations.revision and not _doc.is_empty() and not _retype:
		return
	if src.is_empty() and not _doc.is_empty():
		return
	_retype = false
	_source = src
	_title = title
	if _rev != Illustrations.revision:
		_textures = {}
	_rev = Illustrations.revision
	# its citations shown as the note says ([Citations]): the pages laid out from the words so printed, each note's words by its
	# mark
	var how := citations_how()
	var cited := Citations.printed(src, how)
	_doc = WebScript.parse(String(cited["text"]), String(key))
	_doc["citations"] = cited["notes"]
	_doc["citation_marks"] = how["marks"]
	_hold_doc()
	_start_si = -1
	if _subs != null and is_instance_valid(_subs):
		var sw: Variant = (_subs.get(&"document") as Dictionary).get("start_words", PackedStringArray())
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty():
			var norms := PackedStringArray()
			for wi in (_doc["spoken"] as PackedInt32Array):
				norms.append(String((_doc["words"][wi] as Dictionary)["norm"]))
			_start_si = WordMatch.find_run(norms, sw)
	_page_span = {}
	var sp: PackedInt32Array = _doc["spoken"]
	for si in sp.size():
		var pg := int((_doc["words"][sp[si]] as Dictionary)["page"])
		var cur: Vector2i = _page_span.get(pg, Vector2i(si, si))
		_page_span[pg] = Vector2i(mini(cur.x, si), maxi(cur.y, si))
	screen.begin(_doc)
	_spans = {}
	_block_words = {}
	_reset_reading()
	print("ghost: tablet - %d pages, %d actions, %d spoken words" % [(_doc["pages"] as Array).size(),
		(_doc["actions"] as Array).size(), (_doc["spoken"] as PackedInt32Array).size()])


func _texture_for(key: String) -> Texture2D:
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return null
	if not _textures.has(path):
		var img := Image.load_from_file(path)
		_textures[path] = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
	return _textures[path]


# --- the words -------------------------------------------------------------------------

## Map the spoken words onto the chapter's, as far as they have arrived: the book's sequential match with
## a resync window, against spoken words only.
## The words as the spine follows them ([member SpineState.follower]).
func _follower() -> ReadingFollower:
	return SpineState.of(format).follower


## Where the acts fell, as the gaps part placed them: the page's scrolls worked out again from them ([method _build_flings]).
## Asked by the spine each time it plans.
func planned_first() -> void:
	if not _doc.is_empty():
		_build_flings()


## The spoken index being read now and how far through it: `{si, wi, frac}`, or empty.
func _reading() -> Dictionary:
	var r := _read_now()
	return {"si": r.si, "wi": r.wi, "frac": r.frac} if r != null else {}


## Where the reading is ([method _reading]), typed: the spoken index, its word and how far through it.
class Reading:
	var si := 0
	var wi := 0
	var frac := 0.0


## [method _reading] typed: null for none.
func _read_now() -> Reading:
	if _subs == null or not is_instance_valid(_subs) or _map.is_empty():
		return null
	var c := float(_subs.call(&"cursor"))
	var i := clampi(int(floor(c)), 0, _map.size() - 1)
	var k := i
	while k > 0 and int(_map[k]) < 0:
		k -= 1
	var si := int(_map[k])
	if si < 0:
		return null
	var out := Reading.new()
	out.si = si
	out.wi = _spoken_held[si]
	out.frac = clampf(c - float(i), 0.0, 1.0) if k == i else 1.0
	return out


## What a frame reads of the document, held as it changes ([method _ensure_doc]).
func _hold_doc() -> void:
	_spoken_held = _doc.get("spoken", PackedInt32Array())
	_word_page = PackedInt32Array()
	for w: Variant in _doc.get("words", []):
		_word_page.append(int((w as Dictionary)["page"]))
	_page_real = PackedByteArray()
	for pg: Variant in _doc.get("pages", []):
		_page_real.append(1 if bool((pg as Dictionary).get("real", false)) else 0)
	var pages: Array = _doc.get("pages", [])
	_first_url = String((pages[0] as Dictionary).get("url", "")) if not pages.is_empty() else ""
	_notes = _doc.get("notes", [])
	_note_after = PackedInt32Array()
	for n: Variant in _notes:
		_note_after.append(int((n as Dictionary)["after"]))


# --- the schedule ----------------------------------------------------------------------

## The schedule indexed again where it is another list ([method _index_sched]).
func _hold_sched() -> void:
	var s := _sched
	if _sched_changed(s):
		_index_sched(s)


func _sched_changed(s: Array) -> bool:
	return not is_same(s, _sched_of)


## Each act as it fell, typed: its start, speed, kind, page and turn, and its moments.
func _index_sched(s: Array) -> void:
	_sched_of = s
	var n := s.size()
	_sc_t0.resize(n)
	_sc_s.resize(n)
	_sc_show.resize(n)
	_sc_end.resize(n)
	_sc_think.resize(n)
	_sc_cam1.resize(n)
	_sc_fade0.resize(n)
	_sc_fade1.resize(n)
	_sc_kind.resize(n)
	_sc_page.resize(n)
	_sc_to.resize(n)
	for k in n:
		var e: Dictionary = s[k]
		var a: Dictionary = e["a"]
		var ph := _ph(a)
		_sc_t0[k] = float(e["t0"])
		_sc_s[k] = float(e["s"])
		_sc_kind[k] = Kind.ROTATE if a["kind"] == "rotate" else (Kind.SKIM if String(a["kind"]) == "skim" else Kind.OTHER)
		_sc_page[k] = int(a.get("page", -9))
		_sc_to[k] = int(a["to"]) if a["kind"] == "rotate" else 0
		_sc_show[k] = float(ph.get("show", NAN))
		_sc_end[k] = float(ph["end"])
		_sc_think[k] = float(ph.get("think", -1.0))
		_sc_cam1[k] = float(ph.get("cam1", 1.0))
		_sc_fade0[k] = float(ph.get("fade0", 0.0))
		_sc_fade1[k] = float(ph.get("fade1", 0.0))


## The last quarter turn begun by [param t] (-1 for none).
func _last_turn(t: float) -> int:
	var out := -1
	for k in _sc_t0.size():
		if t < _sc_t0[k]:
			break
		if _sc_kind[k] == Kind.ROTATE:
			out = k
	return out


## How far the camera has turned toward landscape at [param t]: 0..1, eased.
func _turn_at(t: float) -> float:
	_hold_sched()
	var k := _last_turn(t)
	if k < 0:
		return 0.0
	var u := (t - _sc_t0[k]) / _sc_s[k]
	return lerpf(float(1 - _sc_to[k]), float(_sc_to[k]), smoothstep(0.0, 1.0, u / _sc_cam1[k]))


## Which layout the screen holds at [param t] - the new one from the middle of its dissolve.
func _orient_at(t: float) -> int:
	_hold_sched()
	var k := _last_turn(t)
	if k < 0:
		return 0
	var u := (t - _sc_t0[k]) / _sc_s[k]
	return _sc_to[k] if u >= (_sc_fade0[k] + _sc_fade1[k]) * 0.5 else 1 - _sc_to[k]


## The dissolve under way at [param t]: `Vector3(from, to, k)`, or k < 0 for none.
func _fade_at(t: float) -> Vector3:
	_hold_sched()
	var k := _last_turn(t)
	if k < 0:
		return Vector3(0, 0, -1)
	var u := (t - _sc_t0[k]) / _sc_s[k]
	if u <= _sc_fade0[k] or u >= _sc_fade1[k]:
		return Vector3(0, 0, -1)
	return Vector3(float(1 - _sc_to[k]), float(_sc_to[k]), smoothstep(_sc_fade0[k], _sc_fade1[k], u))


## When page [param p] comes on screen, or INF.
func _shown_at(p: int) -> float:
	_hold_sched()
	for k in _sc_t0.size():
		if _sc_page[k] == p:
			return _sc_t0[k] + _sc_show[k] * _sc_s[k]
	return INF


## When page [param p] last came on screen at or before [param t] - a page come back to by
## Back arrives again. -INF when it has not.
func _arrived_at(p: int, t: float) -> float:
	_hold_sched()
	var out := -INF
	for k in _sc_t0.size():
		if _sc_page[k] == p:
			var show := _sc_t0[k] + _sc_show[k] * _sc_s[k]
			if show <= t:
				out = maxf(out, show)
	return out


static func _ph(a: Dictionary) -> Dictionary:
	return WebScript.phases(String(a["kind"]), String(a.get("text", "")), int(a.get("n", 0)),
		int(a.get("m", 0)), (a.get("hops", []) as Array).size())


## The scroll, per page, as a list of moves in time order. Two kinds of move, as a hand makes them: a
## flick (fast at once, then gliding to rest) to reach a link about to be tapped, and a drag (eased in
## and out) for everything else - keeping the line being read in view, and a skim, which drags down to
## each picture it passes, rests on it, and drags on to the next words read. A turn re-states the place
## as the same share of the new layout's length.
func _build_flings() -> void:
	_flings = {}
	_fling_t = {}
	_fling_o = {}
	var pages: Array = _doc["pages"]
	var spoken: PackedInt32Array = _doc["spoken"]
	var dw: Array = _doc["words"]
	for p in pages.size():
		var t_show := _shown_at(p)
		if t_show == INF:
			continue
		var ev: Array = []
		var last_block := -1
		for si in spoken.size():
			var w: Dictionary = dw[spoken[si]]
			if int(w["page"]) != p or _st0[si] == NO_TIME:
				continue
			# a paragraph's first word is checked early, in the rest before it
			var lead := int(w["block"]) != last_block
			last_block = int(w["block"])
			var te := _st0[si] - 0.9
			if lead:
				te = _st0[si] - PARA_LEAD
				if si > 0 and _st1[si - 1] != NO_TIME:
					te = maxf(te, _st1[si - 1] + 0.1)
			ev.append({"t": te, "kind": "read", "wi": spoken[si], "lead": lead, "block": int(w["block"])})
		for e: Variant in _sched:
			var a: Dictionary = e["a"]
			var ph := _ph(a)
			if (a["kind"] == "link" or a["kind"] == "skim") and int(a["from"]) == p and a.has("word"):
				ev.append({"t": float(e["t0"]) + float(ph["scroll0"]) * float(e["s"]), "kind": a["kind"],
					"wi": int(a["word"]), "pics": a.get("pics", []), "depth": float(a.get("depth", 1.1)),
					"w": (float(ph["scroll1"]) - float(ph["scroll0"])) * float(e["s"])})
			elif a["kind"] == "rotate":
				ev.append({"t": float(e["t0"]) + (float(ph["fade0"]) + float(ph["fade1"])) * 0.5
					* float(e["s"]) + 0.001, "kind": "turn"})
		ev.sort_custom(func(x: Variant, y: Variant) -> Variant: return float(x["t"]) < float(y["t"]))
		var list: Array = []
		var cur := 0.0
		var o := _orient_at(t_show)
		var busy_until := -INF
		for x: Variant in ev:
			var t := maxf(float(x["t"]), t_show)
			if x["kind"] == "turn":
				var no := _orient_at(t)
				if no == o:
					continue
				var m0 := maxf(1.0, screen.page(p, o).height - ScreenBrowsing.view(o))
				var m1 := maxf(0.0, screen.page(p, no).height - ScreenBrowsing.view(no))
				cur = clampf(ScreenBrowsing.scroll_at(list, t) / m0 * m1, 0.0, m1)
				o = no
				ScreenBrowsing.jump(list, t, cur)["o"] = o
				continue
			var lp := screen.page(p, o)
			var r: Rect2 = lp.word_rect.get(int(x["wi"]), Rect2())
			var vh := ScreenBrowsing.view(o)
			var mx := maxf(0.0, lp.height - vh)
			match String(x["kind"]):
				"read":
					if t < busy_until:
						continue
					var to := cur
					if bool(x["lead"]):
						to = _place(_block_span(p, o, int(x["block"])), cur, vh, mx)
					elif r.end.y > cur + vh * READ_BAND.y or r.position.y < cur + vh * 0.02:
						to = clampf(r.position.y - vh * READ_BAND.x, 0.0, mx)
					if to != cur:
						cur = to
						var dur := ScreenBrowsing.drag_time(absf(cur - ScreenBrowsing.scroll_at(list, t)))
						ScreenBrowsing.move(list, t, cur, dur)["o"] = o
						busy_until = t + dur
				"skim":
					# stops: each picture centered where the camera looks, then the next words placed as a
					# paragraph is - and a stop already as good as made is not made
					var stops: Array = []
					var at := cur
					var mid := (READ_BAND.x + READ_BAND.y) * 0.5
					for bi: Variant in x["pics"]:
						var pr: Rect2 = lp.block_rect.get(int(bi), Rect2())
						if pr.size.y > 0.0:
							var c := clampf(pr.get_center().y - vh * mid, 0.0, mx)
							at = at if absf(c - at) < vh * 0.06 else c
							stops.append(at)
					if int(x["wi"]) >= 0:
						var w0: Dictionary = dw[int(x["wi"])]
						stops.append(_place(_block_span(p, o, int(w0["block"])), at, vh, mx))
					else:
						# a glance before leaving: some way further down (a screen for an unread page, a
						# third of one on a real page, whose top is the part worth looking at)
						stops.append(clampf(ScreenBrowsing.scroll_at(list, t) + vh * float(x["depth"]), 0.0, mx))
					# each picture: dragged to, then held still for a real look; the last stop (the next
					# words) takes whatever of the window is left
					var win := float(x["w"])
					var tk := t
					for k in stops.size():
						var last := k == stops.size() - 1
						var dur := maxf(1.0, t + win - tk) if last else WebScript.PICTURE_DRAG
						if absf(float(stops[k]) - ScreenBrowsing.scroll_at(list, tk)) >= 6.0:
							ScreenBrowsing.move(list, tk, float(stops[k]), dur)["o"] = o
						tk += WebScript.PICTURE_DWELL
					cur = float(stops.back())
					busy_until = t + win
				"link":
					var from := ScreenBrowsing.scroll_at(list, t)
					# A link on screen is tapped where it is; only one off screen (or at its edge) is fetched
					if r.position.y >= from + vh * LINK_MARGIN and r.end.y <= from + vh * (1.0 - LINK_MARGIN):
						continue
					var want := clampf(r.position.y - vh * 0.45, 0.0, mx)
					if absf(want - from) < 8.0:
						continue
					var flicks := maxi(1, int(ceil(absf(want - from) / (vh * 1.1))))
					var win := float(x["w"])
					for f in flicks:
						var tf := t + win * float(f) / float(flicks)
						var to := lerpf(from, want, float(f + 1) / float(flicks))
						ScreenBrowsing.move(list, tf, to, minf(ScreenBrowsing.fling_time(absf(to - from) / float(flicks)),
							win / float(flicks) * 1.5), "fling")["o"] = o
					cur = want
					busy_until = t + win
		_flings[p] = list
		var ts := PackedFloat64Array()
		var os := PackedInt32Array()
		for f: Variant in list:
			ts.append(float((f as Dictionary)["t"]))
			os.append(int((f as Dictionary).get("o", -1)))
		_fling_t[p] = ts
		_fling_o[p] = os


## Where to scroll for a paragraph spanning [param span] (top, bottom on its page) about to be read, from
## scroll [param at]: where it is, if it fits inside the reading band; else its top to the band's head,
## unless that moves the page by less than MIN_SWIPE and the paragraph is on screen.
static func _place(span: Vector2, at: float, vh: float, mx: float) -> float:
	if span.y <= span.x:
		return at
	var on_screen := span.x >= at + vh * 0.02 and span.x < at + vh * 0.9
	if on_screen and span.y <= at + vh * READ_BAND.y:
		return at
	var to := clampf(span.x - vh * READ_BAND.x, 0.0, mx)
	if on_screen and absf(to - at) < vh * MIN_SWIPE:
		return at
	return to


## The extent of block [param bi] of page [param p] in the layout for [param o], top to bottom, from its
## words' rects - a heading together with what follows it.
func _block_span(p: int, o: int, bi: int) -> Vector2:
	var key := "%d|%d|%d" % [p, o, bi]
	if _spans.has(key):
		return _spans[key]
	if _block_words.is_empty():
		var dw: Array = _doc["words"]
		for wi in dw.size():
			var w: Dictionary = dw[wi]
			var bk := "%d|%d" % [int(w["page"]), int(w["block"])]
			if not _block_words.has(bk):
				_block_words[bk] = []          # an Array: a packed array taken out of a dictionary is a copy
			(_block_words[bk] as Array).append(wi)
	var lp := screen.page(p, o)
	var out := Vector2(INF, -INF)
	var blocks: Array = (_doc["pages"][p] as Dictionary)["blocks"]
	var take := [bi]
	if bi < blocks.size() and String((blocks[bi] as Dictionary)["kind"]) == "heading" and bi + 1 < blocks.size():
		take.append(bi + 1)
	for b: Variant in take:
		for wi: Variant in _block_words.get("%d|%d" % [p, int(b)], []):
			var wr: Rect2 = lp.word_rect.get(wi, Rect2())
			if wr.size.y > 0.0:
				out = Vector2(minf(out.x, wr.position.y), maxf(out.y, wr.end.y))
	if out.x == INF:
		out = Vector2.ZERO
	_spans[key] = out
	return out


## Page [param p]'s scroll at [param t], in the layout for orientation [param o]: during a dissolve both
## layouts are on screen, and the one not the page's own is given the same share of its length.
func scroll_of(p: int, t: float, o := -1) -> float:
	var list: Array = _flings.get(p, [])
	var pos := ScreenBrowsing.scroll_at(list, t)
	if o < 0:
		return pos
	var lo := _orient_at(_shown_at(p))
	var ts: PackedFloat64Array = _fling_t.get(p, PackedFloat64Array())
	var os: PackedInt32Array = _fling_o.get(p, PackedInt32Array())
	for k in ts.size():
		if ts[k] > t:
			break
		if os[k] >= 0:
			lo = os[k]
	if lo == o:
		return pos
	var m0 := maxf(1.0, screen.page(p, lo).height - ScreenBrowsing.view(lo))
	var m1 := maxf(0.0, screen.page(p, o).height - ScreenBrowsing.view(o))
	return clampf(pos / m0 * m1, 0.0, m1)


# --- the screen, replayed ----------------------------------------------------------------

## The whole screen at [param t], replayed by the browsing engine ([ScreenBrowsing]) from the acts as they fell: which app, which
## tab, what the bar says, the keyboard, the finger - and the turn, the camera's busy and skimming, the banner up, the status
## bar's clock and the words lit. Cheap (a chapter has tens of actions), and the screen never depends on what the last frame
## showed.
func _state_at(t: float) -> Dictionary:
	var o := _orient_at(t)
	_scroll_o = o
	var st := screen.state_at(_steps(), t, o, _scroll_in)
	var turn := _turn_at(t)
	var fade := _fade_at(t)
	var busy := false
	var skim := false
	for k in _sc_t0.size():
		var t0 := _sc_t0[k]
		if t < t0:
			break
		var u := (t - t0) / _sc_s[k]
		if u < _sc_end[k]:
			# a skim is reading, not handling: the camera stays on the page, and so for the thinking before a new tab
			if _sc_kind[k] == Kind.SKIM or u < _sc_think[k]:
				skim = true
			else:
				busy = true
	st["turn"] = turn
	st["fade"] = fade
	st["busy"] = busy
	if skim:
		st["skim"] = true
	_note_at(st, t)
	var ct := _chapter_t()
	st["minutes"] = 21 * 60 + int(_stable01("clock") * 300.0) + int(ct / 60.0)
	st["battery"] = _battery(ct)
	_st_turn = turn
	_st_orient = o
	_st_fade = fade
	_st_busy = busy
	_st_app = String(st["app"])
	_st_tab = int(st["tab"])
	_st_page = int(st["page"])
	_st_on = float(st["on"])
	st["lit"] = _lit(_st_page)
	return st


## Page [param p]'s scroll at [param at] in the layout [member _scroll_o] ([method scroll_of]): the browsing engine's scroll.
func _scroll_in(p: int, at: float) -> float:
	return scroll_of(p, at, _scroll_o)


## The acts as they fell ([member _sched]), as the browsing engine's steps: each act's moments (its [method WebScript.phases] at
## its speed) in show seconds. Made again only when the acts are placed again ([method _make_steps]).
func _steps() -> Array:
	var sched := _sched
	if _steps_changed(sched):
		_make_steps(sched)
	return _steps_of


func _steps_changed(sched: Array) -> bool:
	return not is_same(sched, _steps_for)


func _make_steps(sched: Array) -> void:
	_steps_for = sched
	_steps_of = []
	for e: Variant in sched:
		var a: Dictionary = e["a"]
		var t0 := float(e["t0"])
		var s := maxf(float(e["s"]), 0.001)
		var ph := _ph(a)
		var at := func(k: String) -> float: return t0 + float(ph[k]) * s
		var step := {"t0": t0, "pace": 1.0 / s}
		for k: Variant in ["tab", "behind"]:
			if a.has(k):
				step[k] = a[k]
		match String(a["kind"]):
			"wake":
				step["on"] = Vector2(at.call("on0"), at.call("on1"))
			"open":
				step["taps"] = [{"t": at.call("tap"), "at": "icon"}]
				step["opens"] = Vector2(at.call("open0"), at.call("open1"))
			"link":
				step["taps"] = [{"t": at.call("tap"), "at": "link", "from": int(a["from"]), "word": int(a["word"])}]
				if bool(a.get("new_tab", false)):
					# a link that redirects opens a tab of its own, a beat after the tap, blank and loading
					step["adds"] = float(at.call("tap")) + 0.15 * s
					step["adds_page"] = -2
			"type", "search":
				var box := String(a["kind"]) == "search" and not bool(a.get("bar", false))
				step["taps"] = [{"t": at.call("tap"), "at": "search", "from": int(a["from"])} if box
					else {"t": at.call("tap"), "at": "bar"}]
				var text := String(a.get("text", ""))
				var ct := WebScript.char_times(text)
				var keys := PackedFloat32Array()
				for k in text.length():
					keys.append(float(at.call("chars0")) + ct[k] * s)
				step.merge({"field": "search" if box else "bar", "text": text, "edit": at.call("edit"), "keys": keys,
					"go": at.call("go")})
			"back":
				step["taps"] = [{"t": at.call("tap"), "at": "back"}]
			"tab":
				step["taps"] = [{"t": at.call("tap"), "at": "plus"}]
				step["adds"] = at.call("add")
				step["adds_page"] = -1
			_:
				continue
		if ph.has("show"):
			step["show"] = at.call("show")
			step["page"] = int(a["page"])
		if ph.has("load0"):
			step["load"] = Vector2(at.call("load0"), at.call("load1"))
		if not (a.get("hops", []) as Array).is_empty():
			step["hops"] = a["hops"]
			step["hops0"] = at.call("hops0")
		_steps_of.append(step)


## The screen handed to the browsing engine to draw: during a turn's dissolve both layouts, the one turned to faded in over the
## other, each at its page's place in it.
func _show() -> void:
	var fade := _st_fade
	if fade.z < 0.0:
		screen.show(_st)
		return
	screen.show(_turned(int(fade.x)), _turned(int(fade.y)), fade.z)


## This frame's screen laid out for orientation [param o].
func _turned(o: int) -> Dictionary:
	var s := _st.duplicate()
	s["orient"] = o
	if _st_page >= 0:
		s["scroll"] = snappedf(scroll_of(_st_page, _now, o), 0.5)
	return s


## The notification banner up at [param t], if any: `st.note` and how long it has been up.
func _note_at(st: Dictionary, t: float) -> void:
	var span := WebScript.NOTE_HOLD + WebScript.NOTE_SLIDE * 2.0
	for k in _notes.size():
		var n: Dictionary = _notes[k]
		var si := _note_after[k]
		if si >= _st0.size() or _st0[si] == NO_TIME:
			continue
		var u := t - (_st0[si] + WebScript.NOTE_IN)
		if u >= 0.0 and u < span:
			st["note"] = n
			st["note_u"] = u


# --- geometry of the screen, in logical pixels -----------------------------------------------

## A logical point as a point on the glass, in the world.
func _world_of(p: Vector2) -> Vector3:
	var tp := ScreenBrowsing.content_xf(_st_orient) * p
	var size := ScreenBrowsing.SIZE
	return _glass_xf * Vector3((tp.x / size.x - 0.5) * _glass.x, (0.5 - tp.y / size.y) * _glass.y, 0.0)


## A point [param at] in the world as a point of the screen's texture, in its pixels: where the glass's plane is met there.
func screen_of(at: Vector3) -> Vector2:
	var l := _glass_xf.affine_inverse() * at
	return Vector2((l.x / _glass.x + 0.5), (0.5 - l.y / _glass.y)) * ScreenBrowsing.SIZE


## The glass's plane, facing out of it.
func glass_plane() -> Plane:
	return Plane(_glass_xf.basis.z, _glass_xf.origin)


# --- the camera ----------------------------------------------------------------------------

## What the camera frames. Each page has an arc: it opens wide on the whole slab, closes in on the reading as the reading gets
## under way, and lets go (back to wide) over the last of the page's words ([method _arc]); a page with little to read barely
## closes in. The camera ([PageCameraPart]) sets each page at its own small twist and tilt and follows it all on slow springs:
## fast only on a context switch (a new page, a new tab, the app opening, a turn), where this framing quickens them for a few
## seconds ([member _quick]). The quarter turn itself is the schedule's eased curve, a heading no spring follows: a move the hand
## makes.
func _frame_camera(delta: float) -> void:
	var t := _now
	var turn := _st_turn
	var o := _st_orient
	var page := _current_page()
	var busy := _st_busy
	# a context switch quickens everything for a few seconds
	var ctx := "%s|%d|%d|%d" % [_st_app, page, _st_tab, o]
	if ctx != _ctx:
		_ctx = ctx
		_quick = 1.0
	_quick = maxf(0.0, _quick - delta / QUICK_TIME)
	var k := 0.0 if busy or page < 0 else _arc(page)
	# a real page is not read, it is looked at: part way in, on its upper half, for as long as the hand lingers
	var real := page >= 0 and _page_real[page] == 1
	if real and not busy:
		k = REAL_LOOK
	if page >= 0:
		var since := t - _arrived_at(page, t)
		k *= smoothstep(ARRIVE_WIDE, ARRIVE_WIDE + ARRIVE_EASE, since)
	# The eyes stay put, the page moves: the camera looks at the middle of the reading band (READ_BAND),
	# never at the line; the drags keep the line in the band. Low-passed, for the changes of layout (a
	# turn, a real page) that move the band itself.
	var L := ScreenBrowsing.logical(o)
	var line := ScreenBrowsing.TOP + ScreenBrowsing.view(o) * (READ_BAND.x + READ_BAND.y) * 0.5
	if real:
		line = ScreenBrowsing.TOP + ScreenBrowsing.view(o) * 0.35
	if _snap or _quick > 0.98:
		_line_y = line
		_snap = false
	_line_y = lerpf(_line_y, line, 1.0 - exp(-maxf(delta, 0.0) / LINE_TAU))
	var sized := _sized()
	# (from the screen's foot, whichever way the device lies: its top's way along the desk)
	var foot := -_glass_xf.basis.y
	_shot.eye = _cam
	_shot.k = k
	_shot.wide_aim = _glass_xf * Vector3(0.0, -WIDE_AIM * _glass.y, 0.0)
	_shot.close_aim = _world_of(Vector2(L.x * 0.5, _line_y))
	_shot.wide_dist = wide_of(turn) * sized
	_shot.close_dist = lerpf(NEAR.x, NEAR.y, turn) * sized
	_shot.wide_pitch = PITCH_WIDE
	_shot.close_pitch = PITCH_NEAR
	_shot.page = page
	_shot.heading = turn * 90.0 + rad_to_deg(atan2(foot.x, foot.z))
	_shot.now = t
	_shot.wander_at = t
	_shot.pace = lerpf(1.0, QUICK_PACE, _quick)
	_framed = true


## What its page camera frames now: null before the first frame.
func page_shot() -> PageShot:
	return _shot if _framed else null


static func wide_of(turn: float) -> float:
	return lerpf(WIDE.x, WIDE.y, turn)


## How far the camera stands at its closest, for a turn and a Camera setting [param sev] (its row's own closeness,
## [constant CAMERA_ROW]).
static func near_of(turn: float, sev: float) -> float:
	return lerpf(wide_of(turn), lerpf(NEAR.x, NEAR.y, turn), PageShot.close_share(CAMERA_ROW, sev))


## What the camera sees of the screen at its closest through a lens [param fov] degrees (the frame's short side), in logical
## pixels above and below where it looks: `Vector2(above, below)`. The screen lies oblique to the view, so the far side (the top
## of the page) shows more; tilt does not change it, since tilt is paid for in distance.
static func close_view(o: int, sev: float, fov: float) -> Vector2:
	var d := near_of(float(o), sev) * (1.0 - 0.012 * sev)
	var h := deg_to_rad(fov * 0.5)
	var p := deg_to_rad(PITCH_NEAR)
	var px := ScreenBrowsing.SIZE.y / SCREEN.y                 # logical pixels per meter, either way round
	return Vector2(d * sin(h) / sin(p - h), d * sin(h) / sin(p + h)) * px


## How far into page [param page]'s arc the reading is: 0 wide, 1 close. A pure function of how much of
## the page's text has been read, scaled down for a page with little to read.
func _arc(page: int) -> float:
	var span: Vector2i = _page_span.get(page, Vector2i(-1, -1))
	if span.x < 0:
		return 0.0
	var r := _read_now()
	if r == null:
		return 0.0
	var si := r.si
	var n := float(span.y - span.x + 1)
	var p := clampf((float(si - span.x) + r.frac) / n, 0.0, 1.0)
	return smoothstep(0.0, ARC_IN, p) * (1.0 - smoothstep(1.0 - ARC_OUT, 1.0, p)) \
		* clampf(n / ARC_WORDS, 0.25, 1.0)


## The page up ([ScreenBrowsing]'s `page`: -1 a blank tab, -2 loading, -3 the home screen).
func _current_page() -> int:
	return _st_page


# --- the screen's furniture ----------------------------------------------------------------------

## Where the reading is on the chapter's own clock ([member _est_t]): the estimate at the word
## being read and how far through it; before any word, the time since the start.
func _chapter_t() -> float:
	var r := _read_now()
	if r == null or _est_t.is_empty():
		return _now
	return _est_t[r.si] + EST_WORD * r.frac


## A 0..1 the chapter fixes, not the session: the session seed of a live reading is a hash of its text.
func _stable01(salt: String) -> float:
	return float(hash([_title, _first_url, salt]) & 0xFFFF) / 65535.0


func _hash01(salt: Variant) -> float:
	return float(hash([_seed, salt]) & 0xFFFF) / 65535.0


## How full the battery is [param ct] seconds into the chapter's own clock.
func _battery(ct: float) -> float:
	return clampf(lerpf(34.0, 88.0, _stable01("batt")) - ct / BATTERY_PCT_S, 5.0, 100.0)


## The book's highlight, letter by letter: what [method WebPage.draw] needs to color the words of [param page] as the voice
## reaches them - the word being said and how far through it, and when each word already said was spoken, so its color can cool.
## Words long cooled are left out (ink again).
func _lit(page: int) -> Dictionary:
	var r := _read_now()
	if r == null or page < 0:
		return {}
	var spoken := _spoken_held
	var si := r.si
	var times := {}
	for k in range(si, -1, -1):
		if _st1[k] != NO_TIME and _now - _st1[k] > BookKit.TRAIL_TAU * 4.0:
			break
		var wi := spoken[k]
		if _word_page[wi] != page or _st0[k] == NO_TIME:
			continue
		times[wi] = Vector2(_st0[k], _st1[k])
	return screen.lit(times, r.wi, r.frac, _now)


## Debug line for probes.
func debug_line() -> String:
	var cam := format.part_by("page_camera")
	return (String(cam.call(&"debug_line")) + " | " if cam != null else "") \
			+ "app %s tab %s page %d orient %d turn %.2f scroll %.0f kb %.2f typed '%s' reading %s" % [
		_st.get("app", "?"), str(_st.get("tabs", [])), _current_page(), int(_st.get("orient", 0)),
		float(_st.get("turn", 0.0)), float(_st.get("scroll", 0.0)), float(_st.get("kb", 0.0)),
		String(_st.get("typed", "")), str(_reading())] + " battery %.1f%% (chapter t %.0f)" % [
		_battery(_chapter_t()), _chapter_t()] + (" hop %s (%s)" % [_st["hop"],
		"page" if bool(_st.get("hop_page", false)) else "white"] if _st.has("hop") else "")
