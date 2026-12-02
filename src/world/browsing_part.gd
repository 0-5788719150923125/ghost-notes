extends FormatPart
class_name BrowsingPart

## BrowsingPart - a reading as somebody browsing the web on a device lying on a desk: its screen the face of the set's thing that
## plays [member FIELDS] `role` (the tablet prop's `screen`, a picture on a face as any screen in a scene shows one), the web
## pages its definition's grammar reads ([WebScript], the part `web`) laid out into its column ([WebPage]) under the browser's
## furniture ([BrowserChrome]), and the desk round it dressed from the note's desk rows ([DeskDress], the definition's
## `desk_look`, `set` and `environment`).
##
## The voice reads what is on the page; the hand acts in the rests the voice leaves for it (`<!-- action-hold -->`, sized by the
## same [method WebScript.phases] this part schedules from). Everything on the screen is a function of show time: actions are
## placed in the gaps between the spoken words that bracket them (the words followed by the definition's spine, the acts placed
## by its gaps part: `spine` and `gaps`, reached by key) and the screen is replayed from them every frame ([method _state_at]),
## scroll included ([method _build_flings]), so an export draws what the live reading drew and a reading that restarts lands on
## the right page.
##
## The device never moves; the camera does. Turning to landscape swings the camera a quarter turn round it, and the screen's
## content counter-rotates against the same curve so it stays upright while the device turns beneath it, re-laid out for the new
## shape at the half-way point. The camera's distances are for a screen [constant SCREEN] tall, scaled to the face it reads.
##
## Test: tests/format/tablet_camera_check.gd, tests/format/tablet_unit.gd (the grammar and the page).

const FIELDS := {
	"role": {"label": "Role", "type": "text", "default": "tablet",
		"blurb": "What the device's thing plays in the set: the thing whose face is the screen."},
	"face": {"label": "Face", "type": "text", "default": "screen",
		"blurb": "Which face of its thing its screen is (its make's `face`: its size and its rounded corners)."},
	"glow": {"label": "Glow", "type": "num", "default": 1.15,
		"blurb": "How bright its screen shines by itself, lit (the Dispatch desk's tablet, in a darker room, is 0.6)."},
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


var document:
	get:
		return format.document
	set(x):
		format.document = x


var key:
	get:
		return format.key
	set(x):
		format.key = x


var feed: ShowFeed:
	get:
		return format.feed
	set(x):
		format.feed = x


func camera_follow() -> Dictionary:
	return format.camera_follow()


func where(role: String) -> Vector3:
	return format.where(role)


func doc_changed(subs: Object) -> bool:
	return format.doc_changed(subs)


## The screen, in texture pixels (portrait, 3:4), and the screen the camera's distances are for (meters, 3:4): a face of another
## size is seen from as much further or nearer.
const SW := 1200.0
const SH := 1600.0
const SCREEN := Vector2(0.15, 0.2)
## The browser's chrome, in logical pixels: status bar, tab strip, address bar row.
const STATUS := BrowserChrome.STATUS
const TABS := BrowserChrome.TABS
const BAR := BrowserChrome.BAR
const TOP := BrowserChrome.TOP
## A tap: the finger coming down, then the press and its ripple; and how long a pressed link stays shaded.
const TOUCH_IN := 0.22
const TOUCH_OUT := 0.6
const PRESS_HOLD := 0.7
## The camera: how far it stands for the whole device and for the line being read, portrait -> landscape (meters, for a screen
## [constant SCREEN] tall; its lens, a long one as in the book, is its world part's).
const WIDE := Vector2(0.64, 0.48)
const NEAR := Vector2(0.39, 0.31)
const PITCH_WIDE := 66.0
const PITCH_NEAR := 74.0
## Where the wide view looks, toward the camera from the screen's middle (a share of the screen's height).
const WIDE_AIM := 0.02
## The springs ([CameraFollow], the definition's `follow` row): the angles several times slower than the framing; a context
## switch quickens them to QUICK_PACE of their time for about QUICK_TIME seconds.
const QUICK_PACE := 0.43
const QUICK_TIME := 3.0
const ANGLE_SLOW := 3.0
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
## Each page's set-up, degrees: an offset per page plus a slow wander. Small, since a device turned much
## off square reads as wrong.
const YAW_SPREAD := 2.2
const YAW_WANDER := 0.9
const ROLL_SPREAD := 0.8
const ROLL_WANDER := 0.4
const TILT_SPREAD := 3.0
const TILT_WANDER := 1.4
## The screen lights the desk a little, as a lit tablet in a dark room does: its light's reach and height over the glass, for a
## screen [constant SCREEN] tall, and how bright, lit.
const GLOW_RANGE := 0.32
const GLOW_UP := 0.07
const GLOW_ENERGY := 0.22


var _subs = null
var _doc: Dictionary = {}
var _source := ""
var _title := ""
var _rev := -1
var _lays := {}                  # "page|orient" -> WebPage
var _textures := {}

## The words heard as the spine follows them ([member SpinePart.follower]: subtitle word -> spoken index, -1 for none; when each
## spoken word began and ended, -1 unknown), and the acts as its gaps part placed them (`[{a, t0, s}]` by start time).
var _map: Array:
	get: return _follower().map
var _st0: PackedFloat32Array:
	get: return _follower().st0
var _st1: PackedFloat32Array:
	get: return _follower().st1
var _sched: Array:
	get: return format.part_by("gaps").call("schedule")
var _flings := {}                # page -> [{t, from, to, dur}]

var _vp: SubViewport
var _canvas: ScreenCanvas
var _canvas_in: ScreenCanvas     # the incoming layout during a turn's dissolve
var _root3: Node3D
var _cam: Camera3D
var _env: Environment
var _glow: OmniLight3D
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _desk: DeskDress
var _glass_mat: ShaderMaterial = null
var _glass_xf := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
var _glass := SCREEN             # the face read, meters
var _seed := 0
var _hue0 := 0.0                 # where the rainbow starts, per session
var _char0 := PackedInt32Array() # word -> its first letter's place in the running text
var _st: Dictionary = {}         # this frame's screen state
var _now := 0.0

# the camera: where each channel is, as its follow has it ([CameraFollow]: aim, distance, pitch; the angles slower)
var _follow := CameraFollow.new([1.0, 1.0, 1.0, ANGLE_SLOW, ANGLE_SLOW, ANGLE_SLOW])
var _c_aim := Vector3.ZERO
var _c_dist := WIDE.x
var _c_pitch := PITCH_WIDE
var _c_wan := 0.0
var _c_roll := 0.0
var _c_tilt := 0.0
var _line_y := 0.0
var _ctx := ""
var _quick := 0.0
var _snap := true
var _last_now := 0.0
var _page_span := {}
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
             # page -> Vector2i(first, last) spoken index on it


# --- mount ---------------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(int(SW), int(SH))
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_canvas = ScreenCanvas.new()
	_canvas.part = self
	_vp.add_child(_canvas)
	_canvas_in = ScreenCanvas.new()
	_canvas_in.part = self
	_canvas_in.layer = 1
	_vp.add_child(_canvas_in)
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
	_desk.light.vfov = float(format.part_by("world").setting("fov"))
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.8, 0.88, 1.0)
	_glow.omni_range = GLOW_RANGE
	_glow.light_energy = 0.0
	_root3.add_child(_glow)


## The set has stood ([SetPart]): the screen drawn onto the face of the thing playing [member FIELDS] `role`, its glass as lit as
## the screen is, and where that face lies (its middle, its axes and its size) for the camera and the touches.
func stood(on: Dictionary) -> void:
	_glass_mat = null
	var face := String(setting("face"))
	var rig: PropRig = (on.get("rigs", {}) as Dictionary).get(String(setting("role")))
	var node: MeshInstance3D = rig.face(face) if rig != null else null
	if node == null:
		return
	var part := rig.face_part(face)
	_glass = rig.face_size(face)
	var in_set := rig.node.transform
	if rig.node.is_inside_tree() and _root3.is_inside_tree():
		in_set = _root3.global_transform.affine_inverse() * rig.node.global_transform
	_glass_xf = in_set * rig.face_xf(face)
	_glass_xf.basis = _glass_xf.basis.orthonormalized()
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = BrowserChrome.glass()
	_glass_mat.set_shader_parameter("screen_tex", _vp.get_texture())
	_glass_mat.set_shader_parameter("size", (part.get("size", Vector2(15.0, 20.0)) as Vector2) * 0.01)
	_glass_mat.set_shader_parameter("radius", float(part.get("round", 0.6)) * 0.01 if String(part.get("outline", "")) == "rounded"
		else 0.0)
	_glass_mat.set_shader_parameter("glow", float(setting("glow")))
	node.material_override = _glass_mat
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
	var lk = format.part_by("desk_look")
	if lk != null:
		rows = lk.rows_over(rows)
	_dress_desk(rows, Surroundings.sanitize(doc.get("environment")), String(doc.get("title", "")))


## What the desk hands its EnvironmentPart ([DeskDress]): the wide view over the device as it is now.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var aim := _world_of(logical(0) * 0.5)
	var p := deg_to_rad(PITCH_WIDE)
	var at := aim + Vector3(0.0, sin(p), cos(p)) * WIDE.x * _sized()
	return _desk.environment_inputs(Transform3D(Basis.IDENTITY, at).looking_at(aim, Vector3.UP), _cam.fov if _cam != null
		else 22.0)


## The desk's own lights as the environment tunes them: the lamp and each kind of candle.
func environment_tune() -> void:
	_desk.shine()


func begin_session() -> void:
	_seed = feed.session_seed()
	_hue0 = float(hash([_seed, "hue"]) & 0xFFFF) / 65535.0
	_reset_reading()
	_snap = true


func release() -> void:
	_subs = null
	_desk.light.release()
	_reset_reading()


func _reset_reading() -> void:
	# the intro this reading was started with: the voice's lead-in is fixed at Play
	_intro = maxf(0.0, feed.intro_hold)
	var n := (_doc.get("spoken", PackedInt32Array()) as PackedInt32Array).size()
	_flings = {}
	# A reading started mid-way (a scrub): everything before its first word was read long ago, so every
	# tap, page, scroll and turn up to there has happened before the first frame. The past is spaced as a
	# voice would have read it, each run of actions given its own rest.
	var rests := {}
	for a in _doc.get("actions", []):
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
	format.part_by("spine").call("follow_words", norms, PackedByteArray(), _start_si, _est_t)
	format.part_by("gaps").call("take_acts", _doc.get("actions", []))



# --- the Format contract ---------------------------------------------------------------

func owns_bookend() -> bool:
	return true


func bind_captions(subs) -> bool:
	_subs = subs
	_source = ""
	_doc = {}
	# the old screen goes with the old document
	_st = {}
	_lays = {}
	_spans = {}
	_block_words = {}
	_reset_reading()
	return true


func advance(_features, delta: float, bookend: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	var slen := feed.show_length()
	var b := bookend if slen > 0.0 and t > slen * 0.5 else clampf(t / 1.2, 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	_env.adjustment_brightness = clampf(b * feed.live_fade, 0.0, 1.0)
	_ensure_doc()
	_now = _subs.now() if _subs != null and is_instance_valid(_subs) else t
	# A seek (the scrubber, in a file session) is a cut, not a move: the camera lands at once.
	if absf(_now - _last_now) > 1.0:
		_snap = true
	_last_now = _now
	if not _doc.is_empty() and _subs != null and is_instance_valid(_subs):
		# the words heard handed to the spine, which has the gaps part place the acts where more came ([method planned_first])
		format.part_by("spine").call("take_words", _subs.words, false)
	_st = _state_at(_now)
	_glow.light_energy = GLOW_ENERGY * float(_st.get("on", 0.0))
	if _desk.look.is_empty():
		# (a desk of its own until a document says otherwise)
		_dress_desk({}, Surroundings.sanitize({}), "")
	_desk.light.tick(t)
	_tick_camera(delta)
	_canvas.queue_redraw()
	var fade: Vector3 = _st.get("fade", Vector3(0, 0, -1))
	_canvas_in.visible = fade.z >= 0.0
	_canvas_in.modulate.a = clampf(fade.z, 0.0, 1.0)
	if _canvas_in.visible:
		_canvas_in.queue_redraw()


# --- the document ----------------------------------------------------------------------

func _ensure_doc() -> void:
	if not _doc.is_empty() and _rev == Illustrations.revision and _subs != null and is_instance_valid(_subs) \
		and not doc_changed(_subs):
		return
	var src := ""
	var title := ""
	if _subs != null and is_instance_valid(_subs):
		var d: Dictionary = _subs.document
		src = String(d.get("source", ""))
		title = String(d.get("title", ""))
		if title.is_empty():
			title = FrontMatter.field_of(src, "title")
	if src == _source and title == _title and _rev == Illustrations.revision and not _doc.is_empty():
		return
	if src.is_empty() and not _doc.is_empty():
		return
	_source = src
	_title = title
	if _rev != Illustrations.revision:
		_textures = {}
	_rev = Illustrations.revision
	_doc = WebScript.parse(src, String(key))
	_start_si = -1
	if _subs != null and is_instance_valid(_subs):
		var sw: Variant = (_subs.document as Dictionary).get("start_words", PackedStringArray())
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
	_char0 = PackedInt32Array()
	var c := 0
	for w in _doc["words"]:
		_char0.append(c)
		c += String((w as Dictionary)["text"]).length() + 1
	_lays = {}
	_spans = {}
	_block_words = {}
	_reset_reading()
	print("ghost: tablet - %d pages, %d actions, %d spoken words" % [(_doc["pages"] as Array).size(),
		(_doc["actions"] as Array).size(), (_doc["spoken"] as PackedInt32Array).size()])


## The layout of page [param p] for orientation [param o] (0 portrait, 1 landscape).
func layout(p: int, o: int) -> WebPage:
	var k := "%d|%d" % [p, o]
	if not _lays.has(k):
		var lp := WebPage.new()
		var L := logical(o)
		lp.build(_doc, p, L.x, (L.y - TOP) * 2.4, L.y - TOP)
		_lays[k] = lp
	return _lays[k]


static func logical(o: int) -> Vector2:
	return Vector2(SW, SH) if o == 0 else Vector2(SH, SW)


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
## The words as the spine follows them ([member SpinePart.follower]).
func _follower() -> ReadingFollower:
	return format.part_by("spine").get("follower")


## Where the acts fell, as the gaps part placed them: the page's scrolls worked out again from them ([method _build_flings]).
## Asked by the spine each time it plans.
func planned_first() -> void:
	if not _doc.is_empty():
		_build_flings()


## The spoken index being read now and how far through it: `{si, wi, frac}`, or empty.
func _reading() -> Dictionary:
	if _subs == null or not is_instance_valid(_subs) or _map.is_empty():
		return {}
	var c: float = _subs.cursor()
	var i := clampi(int(floor(c)), 0, _map.size() - 1)
	var k := i
	while k > 0 and int(_map[k]) < 0:
		k -= 1
	var si := int(_map[k])
	if si < 0:
		return {}
	return {"si": si, "wi": int((_doc["spoken"] as PackedInt32Array)[si]),
		"frac": clampf(c - float(i), 0.0, 1.0) if k == i else 1.0}


# --- the schedule ----------------------------------------------------------------------

## Every quarter turn begun by [param t]: `[{from, to, u, ph}]`, `u` in the action's own
## nominal seconds.
func _rotations(t: float) -> Array:
	var out: Array = []
	for e in _sched:
		var a: Dictionary = e["a"]
		if t < float(e["t0"]):
			break
		if a["kind"] == "rotate":
			out.append({"from": 1 - int(a["to"]), "to": int(a["to"]), "ph": _ph(a),
				"u": (t - float(e["t0"])) / float(e["s"])})
	return out


## How far the camera has turned toward landscape at [param t]: 0..1, eased.
func _turn_at(t: float) -> float:
	var v := 0.0
	for r in _rotations(t):
		var k := smoothstep(0.0, 1.0, float(r["u"]) / float((r["ph"] as Dictionary)["cam1"]))
		v = lerpf(float(r["from"]), float(r["to"]), k)
	return v


## Which layout the screen holds at [param t] - the new one from the middle of its dissolve.
func _orient_at(t: float) -> int:
	var o := 0
	for r in _rotations(t):
		var ph: Dictionary = r["ph"]
		o = int(r["to"]) if float(r["u"]) >= (float(ph["fade0"]) + float(ph["fade1"])) * 0.5 else int(r["from"])
	return o


## The dissolve under way at [param t]: `Vector3(from, to, k)`, or k < 0 for none.
func _fade_at(t: float) -> Vector3:
	var rs := _rotations(t)
	if rs.is_empty():
		return Vector3(0, 0, -1)
	var r: Dictionary = rs.back()
	var ph: Dictionary = r["ph"]
	var u := float(r["u"])
	if u <= float(ph["fade0"]) or u >= float(ph["fade1"]):
		return Vector3(0, 0, -1)
	return Vector3(float(r["from"]), float(r["to"]),
		smoothstep(float(ph["fade0"]), float(ph["fade1"]), u))


## When page [param p] comes on screen, or INF.
func _shown_at(p: int) -> float:
	for e in _sched:
		var a: Dictionary = e["a"]
		if int(a.get("page", -9)) == p:
			return float(e["t0"]) + float(_ph(a)["show"]) * float(e["s"])
	return INF


## When page [param p] last came on screen at or before [param t] - a page come back to by
## Back arrives again. -INF when it has not.
func _arrived_at(p: int, t: float) -> float:
	var out := -INF
	for e in _sched:
		var a: Dictionary = e["a"]
		if int(a.get("page", -9)) == p:
			var show := float(e["t0"]) + float(_ph(a)["show"]) * float(e["s"])
			if show <= t:
				out = maxf(out, show)
	return out


static func _ph(a: Dictionary) -> Dictionary:
	return WebScript.phases(String(a["kind"]), String(a.get("text", "")), int(a.get("n", 0)),
		int(a.get("m", 0)), (a.get("hops", []) as Array).size())


static func _vh(o: int) -> float:
	return logical(o).y - TOP


## The scroll, per page, as a list of moves in time order. Two kinds of move, as a hand makes them: a
## flick (fast at once, then gliding to rest) to reach a link about to be tapped, and a drag (eased in
## and out) for everything else - keeping the line being read in view, and a skim, which drags down to
## each picture it passes, rests on it, and drags on to the next words read. A turn re-states the place
## as the same share of the new layout's length.
func _build_flings() -> void:
	_flings = {}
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
		for e in _sched:
			var a: Dictionary = e["a"]
			var ph := _ph(a)
			if (a["kind"] == "link" or a["kind"] == "skim") and int(a["from"]) == p and a.has("word"):
				ev.append({"t": float(e["t0"]) + float(ph["scroll0"]) * float(e["s"]), "kind": a["kind"],
					"wi": int(a["word"]), "pics": a.get("pics", []), "depth": float(a.get("depth", 1.1)),
					"w": (float(ph["scroll1"]) - float(ph["scroll0"])) * float(e["s"])})
			elif a["kind"] == "rotate":
				ev.append({"t": float(e["t0"]) + (float(ph["fade0"]) + float(ph["fade1"])) * 0.5
					* float(e["s"]) + 0.001, "kind": "turn"})
		ev.sort_custom(func(x, y): return float(x["t"]) < float(y["t"]))
		var list: Array = []
		var cur := 0.0
		var o := _orient_at(t_show)
		var busy_until := -INF
		for x in ev:
			var t := maxf(float(x["t"]), t_show)
			if x["kind"] == "turn":
				var no := _orient_at(t)
				if no == o:
					continue
				var m0 := maxf(1.0, layout(p, o).height - _vh(o))
				var m1 := maxf(0.0, layout(p, no).height - _vh(no))
				cur = clampf(_eval(list, t) / m0 * m1, 0.0, m1)
				o = no
				list.append({"t": t, "from": cur, "to": cur, "dur": 0.0, "o": o})
				continue
			var lp := layout(p, o)
			var r: Rect2 = lp.word_rect.get(int(x["wi"]), Rect2())
			var vh := _vh(o)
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
						var from := _eval(list, t)
						var dur := _drag_time(absf(cur - from))
						list.append({"t": t, "from": from, "to": cur, "dur": dur, "drag": true, "o": o})
						busy_until = t + dur
				"skim":
					# stops: each picture centered where the camera looks, then the next words placed as a
					# paragraph is - and a stop already as good as made is not made
					var stops: Array = []
					var at := cur
					var mid := (READ_BAND.x + READ_BAND.y) * 0.5
					for bi in x["pics"]:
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
						stops.append(clampf(_eval(list, t) + vh * float(x["depth"]), 0.0, mx))
					# each picture: dragged to, then held still for a real look; the last stop (the next
					# words) takes whatever of the window is left
					var win := float(x["w"])
					var tk := t
					for k in stops.size():
						var last := k == stops.size() - 1
						var from := _eval(list, tk)
						var dur := maxf(1.0, t + win - tk) if last else WebScript.PICTURE_DRAG
						if absf(float(stops[k]) - from) >= 6.0:
							list.append({"t": tk, "from": from, "to": stops[k], "dur": dur, "drag": true, "o": o})
						tk += WebScript.PICTURE_DWELL
					cur = float(stops.back())
					busy_until = t + win
				"link":
					var from := _eval(list, t)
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
						list.append({"t": tf, "from": _eval(list, tf), "to": to, "o": o,
							"dur": minf(_fling_time(absf(to - from) / float(flicks)), win / float(flicks) * 1.5)})
					cur = want
					busy_until = t + win
		_flings[p] = list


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
	var lp := layout(p, o)
	var out := Vector2(INF, -INF)
	var blocks: Array = (_doc["pages"][p] as Dictionary)["blocks"]
	var take := [bi]
	if bi < blocks.size() and String((blocks[bi] as Dictionary)["kind"]) == "heading" and bi + 1 < blocks.size():
		take.append(bi + 1)
	for b in take:
		for wi in _block_words.get("%d|%d" % [p, int(b)], []):
			var wr: Rect2 = lp.word_rect.get(wi, Rect2())
			if wr.size.y > 0.0:
				out = Vector2(minf(out.x, wr.position.y), maxf(out.y, wr.end.y))
	if out.x == INF:
		out = Vector2.ZERO
	_spans[key] = out
	return out


static func _fling_time(d: float) -> float:
	return clampf(0.45 + 0.22 * sqrt(d / 100.0), 0.55, 1.5)


## A reader's drag is unhurried: a second for a few lines, two for a screenful.
static func _drag_time(d: float) -> float:
	return clampf(0.9 + 0.3 * sqrt(d / 100.0), 1.1, 2.2)


## Position along the moves at [param t]. A flick is fast at once and glides to rest; a drag
## eases in and out.
static func _eval(list: Array, t: float) -> float:
	var pos := 0.0
	for f in list:
		var d: Dictionary = f
		if float(d["t"]) > t:
			break
		var dur := float(d["dur"])
		var u := 1.0 if dur <= 0.0 else clampf((t - float(d["t"])) / dur, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, u) if d.has("drag") else (1.0 - exp(-4.5 * u)) / (1.0 - exp(-4.5))
		pos = lerpf(float(d["from"]), float(d["to"]), e)
	return pos


## Page [param p]'s scroll at [param t], in the layout for orientation [param o]: during a dissolve both
## layouts are on screen, and the one not the page's own is given the same share of its length.
func scroll_of(p: int, t: float, o := -1) -> float:
	var list: Array = _flings.get(p, [])
	var pos := _eval(list, t)
	if o < 0:
		return pos
	var lo := _orient_at(_shown_at(p))
	for f in list:
		if float((f as Dictionary)["t"]) > t:
			break
		lo = int((f as Dictionary).get("o", lo))
	if lo == o:
		return pos
	var m0 := maxf(1.0, layout(p, lo).height - _vh(lo))
	var m1 := maxf(0.0, layout(p, o).height - _vh(o))
	return clampf(pos / m0 * m1, 0.0, m1)


# --- the screen, replayed ----------------------------------------------------------------

## The whole screen at [param t], from the start: which app, which tab, what the address bar says, the
## keyboard, the finger. Cheap (a chapter has tens of actions), and the screen never depends on what the
## last frame showed.
func _state_at(t: float) -> Dictionary:
	var st := {"on": 0.0, "app": "home", "open": 0.0, "tabs": [], "tab": 0, "bar": "",
		"editing": "", "typed": "", "kb": 0.0, "key": "", "key_k": 0.0, "touch": Vector2(-1, -1),
		"touch_k": 0.0, "load": -1.0, "busy": false, "hist": {}}
	st["turn"] = _turn_at(t)
	st["orient"] = _orient_at(t)
	st["fade"] = _fade_at(t)
	var o := int(st["orient"])
	for e in _sched:
		var t0 := float(e["t0"])
		if t < t0:
			break
		var a: Dictionary = e["a"]
		var kind := String(a["kind"])
		var text := String(a.get("text", ""))
		var ph := _ph(a)
		var u := (t - t0) / float(e["s"])
		if u < float(ph["end"]):
			# a skim is reading, not handling: the camera stays on the page, and so for the thinking
			# before a new tab
			if kind == "skim" or u < float(ph.get("think", -1.0)):
				st["skim"] = true
			else:
				st["busy"] = true
		match kind:
			"wake":
				st["on"] = smoothstep(float(ph["on0"]), float(ph["on1"]), u)
			"open":
				st["on"] = 1.0
				_touch(st, u, float(ph["tap"]), BrowserChrome.icon_rect(logical(o), 0, true).get_center())
				if u >= float(ph["open0"]):
					st["app"] = "browser"
					st["open"] = smoothstep(float(ph["open0"]), float(ph["open1"]), u)
					if (st["tabs"] as Array).is_empty():
						(st["tabs"] as Array).append(-2)
				_load(st, u, ph, int(a["page"]))
			"link":
				var from := int(a["from"])
				var lp := layout(from, o)
				var r: Rect2 = lp.word_rect.get(int(a["word"]), Rect2())
				# the link itself shades while it is pressed, as a link does under a finger
				if u >= float(ph["tap"]) - 0.05 and u < float(ph["tap"]) + PRESS_HOLD:
					st["press_word"] = int(a["word"])
					st["press_page"] = from
					st["press_k"] = 1.0 - clampf((u - float(ph["tap"])) / PRESS_HOLD, 0.0, 1.0) * 0.6
				var tap_t := t0 + float(ph["tap"]) * float(e["s"])
				_touch(st, u, float(ph["tap"]), Vector2(r.get_center().x,
					r.get_center().y - scroll_of(from, tap_t, o) + TOP))
				# a link that redirects opens a tab of its own, a beat after the tap, blank and loading
				if bool(a.get("new_tab", false)) and u >= float(ph["tap"]) + 0.15:
					var tabs: Array = st["tabs"]
					tabs.append(-2)
					st["tab"] = tabs.size() - 1
				_load(st, u, ph, int(a["page"]))
				_hop(st, u, ph, a)
			"type", "search":
				var was_editing := not String(st["editing"]).is_empty()
				var in_box := kind == "search" and not bool(a.get("bar", false))
				var target := "search" if in_box else "bar"
				if not was_editing:
					var at := BrowserChrome.bar_rect(logical(o)).get_center()
					if in_box:
						var sp := int(a["from"])
						at = layout(sp, o).search_rect.get_center() + Vector2(0.0, TOP - scroll_of(sp, t, o))
					_touch(st, u, float(ph["tap"]), at)
				if u >= float(ph["edit"]) and u < float(ph["go"]):
					st["editing"] = target
					var ct := WebScript.char_times(text)
					var tu := u - float(ph["chars0"])
					var n := 0
					while n < text.length() and tu >= ct[n]:
						n += 1
					st["typed"] = text.substr(0, n)
					var kb := 1.0 if was_editing else smoothstep(float(ph["edit"]), float(ph["kb1"]), u)
					st["kb"] = kb
					if n > 0 and u < float(ph["chars1"]) + 0.15:
						st["key"] = text[n - 1]
						st["key_k"] = 1.0 - clampf((tu - ct[n - 1]) / 0.18, 0.0, 1.0)
					elif u >= float(ph["go"]) - 0.25:
						st["key"] = "\n"
						st["key_k"] = 1.0 - clampf((u - float(ph["go"]) + 0.25) / 0.25, 0.0, 1.0)
				elif u >= float(ph["go"]):
					st["editing"] = ""
					st["typed"] = ""
					st["kb"] = 1.0 - smoothstep(float(ph["go"]), float(ph["kb0"]), u)
				_load(st, u, ph, int(a["page"]))
				_hop(st, u, ph, a)
			"back":
				_touch(st, u, float(ph["tap"]), BrowserChrome.back_at())
				if u >= float(ph["show"]):
					var tabs: Array = st["tabs"]
					var hist: Array = (st["hist"] as Dictionary).get(int(st["tab"]), [])
					if not hist.is_empty():
						hist.pop_back()
					tabs[int(st["tab"])] = int(a["page"])
			"tab":
				_touch(st, u, float(ph["tap"]), BrowserChrome.plus_rect(logical(o)).get_center())
				if u >= float(ph["add"]):
					var tabs: Array = st["tabs"]
					tabs.append(-1)
					st["tab"] = tabs.size() - 1
					st["editing"] = "bar"
					st["typed"] = ""
					st["kb"] = smoothstep(float(ph["add"]), float(ph["add"]) + 0.5, u)
	_note_at(st, t)
	return st


## A finger at [param at], landing at nominal second [param tap]: `touch_dt` is how far from the
## press this moment is (negative while the finger comes down), for the press and its ripple.
func _touch(st: Dictionary, u: float, tap: float, at: Vector2) -> void:
	if u >= tap - TOUCH_IN and u <= tap + TOUCH_OUT:
		st["touch"] = at
		st["touch_dt"] = u - tap
		st["touch_k"] = 1.0


## The notification banner up at [param t], if any: `st.note` and how long it has been up.
func _note_at(st: Dictionary, t: float) -> void:
	var span := WebScript.NOTE_HOLD + WebScript.NOTE_SLIDE * 2.0
	for n in _doc.get("notes", []):
		var si := int((n as Dictionary)["after"])
		if si >= _st0.size() or _st0[si] == NO_TIME:
			continue
		var u := t - (_st0[si] + WebScript.NOTE_IN)
		if u >= 0.0 and u < span:
			st["note"] = n
			st["note_u"] = u


## A redirect under way: from `hops0` to `show`, the hop the page is being sent through, in the address
## bar, with the load bar starting over for each. The page is mostly white: a hop shows anything only now
## and then (`WebScript.hop_shows`), and only between going white and being left.
func _hop(st: Dictionary, u: float, ph: Dictionary, a: Dictionary) -> void:
	var hops: Array = a.get("hops", [])
	if hops.is_empty() or u < float(ph["hops0"]) or u >= float(ph["show"]):
		return
	var spans := WebScript.hop_spans(hops)
	var x := u - float(ph["hops0"])
	var k := 0
	while k < spans.size() - 1 and x >= spans[k]:
		x -= spans[k]
		k += 1
	var f := clampf(x / maxf(0.001, spans[k]), 0.0, 1.0)
	st["hop"] = String(hops[k])
	st["hop_page"] = WebScript.hop_shows(String(hops[k])) and f >= 0.3 and f < 0.8
	st["load"] = minf(f * 1.3, 0.92)


## The load bar, and the page arriving at `show`.
func _load(st: Dictionary, u: float, ph: Dictionary, page: int) -> void:
	var tabs: Array = st["tabs"]
	if tabs.is_empty():
		tabs.append(-2)
	if u >= float(ph["load0"]) and u < float(ph["load1"]):
		st["load"] = inverse_lerp(float(ph["load0"]), float(ph["load1"]), u)
	if u >= float(ph["show"]):
		var was := int(tabs[int(st["tab"])])
		if was >= 0 and was != page:
			var hd: Dictionary = st["hist"]
			if not hd.has(int(st["tab"])):
				hd[int(st["tab"])] = []
			(hd[int(st["tab"])] as Array).append(was)
		tabs[int(st["tab"])] = page
	elif u >= float(ph["load0"]) and int(tabs[int(st["tab"])]) == -1:
		tabs[int(st["tab"])] = -2


# --- geometry of the screen, in logical pixels -----------------------------------------------

## Logical canvas -> screen texture for a layout in orientation [param o]: portrait as it is, landscape a
## quarter turn round, upright to a camera stood at the slab's side. Always full screen: the content never
## turns or shrinks on the glass.
static func content_xf(o: int) -> Transform2D:
	if o == 0:
		return Transform2D.IDENTITY
	return Transform2D(Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, SH))


## A logical point as a point on the glass, in the world.
func _world_of(p: Vector2) -> Vector3:
	var tp := content_xf(int(_st.get("orient", 0))) * p
	return _glass_xf * Vector3((tp.x / SW - 0.5) * _glass.x, (0.5 - tp.y / SH) * _glass.y, 0.0)


## A point [param at] in the world as a point of the screen's texture, in its pixels: where the glass's plane is met there.
func screen_of(at: Vector3) -> Vector2:
	var l := _glass_xf.affine_inverse() * at
	return Vector2((l.x / _glass.x + 0.5) * SW, (0.5 - l.y / _glass.y) * SH)


## The glass's plane, facing out of it.
func glass_plane() -> Plane:
	return Plane(_glass_xf.basis.z, _glass_xf.origin)


# --- the camera ----------------------------------------------------------------------------

func _sev() -> float:
	return clampf(feed.camera, ShowFeed.CAMERA_MIN, ShowFeed.CAMERA_MAX)


## The journal's camera. Each page has an arc: it opens wide on the whole slab, closes in on the reading
## as the reading gets under way, and lets go (back to wide) over the last of the page's words
## ([method _arc]); a page with little to read barely closes in. Every channel is a slow critically
## damped spring, so a change of target is a pressure that builds and eases, never a move.
##
## The slab is never square to the frame: each page sets its own small twist (yaw and roll) and tilt,
## through springs several times slower, with a wander of minutes on top - far smaller than the book's.
## Tilt is paid for in distance: the slab foreshortens by the sine of the pitch, so the camera stands
## closer by the same factor and the slab keeps its size in the frame.
##
## Fast only on a context switch (a new page, a new tab, the app opening, a turn), where the springs
## quicken for a few seconds and relax again ([member _quick]).
##
## The quarter turn itself is the schedule's eased curve, unsprung: a move the hand makes.
func _tick_camera(delta: float) -> void:
	var t := _now
	var sev := _sev()
	var turn := float(_st.get("turn", 0.0))
	var o := int(_st.get("orient", 0))
	var page := _current_page()
	var busy := bool(_st.get("busy", false))
	# a context switch quickens everything for a few seconds
	var ctx := "%s|%d|%d|%d" % [_st.get("app", ""), page, int(_st.get("tab", 0)), o]
	if ctx != _ctx:
		_ctx = ctx
		_quick = 1.0
	_quick = maxf(0.0, _quick - delta / QUICK_TIME)
	var k := 0.0 if busy or page < 0 else _arc(page)
	# a real page is not read, it is looked at: part way in, on its upper half, for as long as the hand lingers
	var real := page >= 0 and bool((_doc["pages"][page] as Dictionary).get("real", false))
	if real and not busy:
		k = REAL_LOOK
	if page >= 0:
		var since := t - _arrived_at(page, t)
		k *= smoothstep(ARRIVE_WIDE, ARRIVE_WIDE + ARRIVE_EASE, since)
	# The eyes stay put, the page moves: the camera looks at the middle of the reading band (READ_BAND),
	# never at the line; the drags keep the line in the band. Low-passed, for the changes of layout (a
	# turn, a real page) that move the band itself.
	var L := logical(o)
	var line := TOP + _vh(o) * (READ_BAND.x + READ_BAND.y) * 0.5
	if real:
		line = TOP + _vh(o) * 0.35
	if _snap or _quick > 0.98:
		_line_y = line
	_line_y = lerpf(_line_y, line, 1.0 - exp(-maxf(delta, 0.0) / LINE_TAU))
	var wide_aim := _glass_xf * Vector3(0.0, -WIDE_AIM * _glass.y, 0.0)
	var aim := wide_aim.lerp(_world_of(Vector2(L.x * 0.5, _line_y)), k)
	var dist := lerpf(wide_of(turn), near_of(turn, sev), k) * _sized() * (1.0 + 0.012 * sin(t * 0.033 + 2.1) * sev)
	var pitch := lerpf(PITCH_WIDE, PITCH_NEAR, k)
	# this page's own small set-up, and a wander of minutes on top
	var pk := page + 7
	var yaw := (_hash01(["yaw", pk]) - 0.5) * 2.0 * YAW_SPREAD + sin(t * 0.019 + float(_seed % 97)) * YAW_WANDER * sev
	var roll := (_hash01(["roll", pk]) - 0.5) * 2.0 * ROLL_SPREAD + sin(t * 0.043 + 0.7) * ROLL_WANDER * sev
	var tilt := (_hash01(["tilt", pk]) - 0.5) * 2.0 * TILT_SPREAD + sin(t * 0.031 + 2.4) * TILT_WANDER * sev
	_follow.configure(camera_follow())
	var to := [aim, dist, pitch, yaw, roll, tilt]
	if _snap:
		_snap = false
		_follow.snap(to)
	# a context switch quickens its springs; the Camera dial makes a severe camera's quicker, a gentle one's slower
	var pace := lerpf(1.0, QUICK_PACE, _quick) / lerpf(0.75, 1.25, clampf(sev * 0.5, 0.0, 1.0))
	var c := _follow.step(to, delta, _cam.position, pace)
	_c_aim = c[0]
	_c_dist = c[1]
	_c_pitch = c[2]
	_c_wan = c[3]
	_c_roll = c[4]
	_c_tilt = c[5]
	var p := deg_to_rad(_c_pitch + _c_tilt)
	# tilt is paid for in distance: closer as the slab foreshortens, so it keeps its size
	var d := _c_dist * sin(p) / sin(deg_to_rad(_c_pitch))
	# (from the screen's foot, whichever way the device lies: its top's way along the desk)
	var foot := -_glass_xf.basis.y
	var y := deg_to_rad(turn * 90.0 + _c_wan) + atan2(foot.x, foot.z)
	var dir := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
	_cam.position = _c_aim + dir * d
	_cam.look_at(_c_aim, Vector3.UP)
	_cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(_c_roll))
	if not _cam.current:
		_cam.make_current()


static func wide_of(turn: float) -> float:
	return lerpf(WIDE.x, WIDE.y, turn)


## How far the camera stands at its closest, for a turn and a Camera setting [param sev].
static func near_of(turn: float, sev: float) -> float:
	return lerpf(wide_of(turn), lerpf(NEAR.x, NEAR.y, turn), clampf(0.55 + 0.3 * sev, 0.0, 1.0))


## What the camera sees of the screen at its closest through a lens [param fov] degrees (the frame's short side), in logical
## pixels above and below where it looks: `Vector2(above, below)`. The screen lies oblique to the view, so the far side (the top
## of the page) shows more; tilt does not change it, since tilt is paid for in distance.
static func close_view(o: int, sev: float, fov: float) -> Vector2:
	var d := near_of(float(o), sev) * (1.0 - 0.012 * sev)
	var h := deg_to_rad(fov * 0.5)
	var p := deg_to_rad(PITCH_NEAR)
	var px := SH / SCREEN.y                 # logical pixels per meter, either way round
	return Vector2(d * sin(h) / sin(p - h), d * sin(h) / sin(p + h)) * px


## How far into page [param page]'s arc the reading is: 0 wide, 1 close. A pure function of how much of
## the page's text has been read, scaled down for a page with little to read.
func _arc(page: int) -> float:
	var span: Vector2i = _page_span.get(page, Vector2i(-1, -1))
	if span.x < 0:
		return 0.0
	var r := _reading()
	if r.is_empty():
		return 0.0
	var si := int(r["si"])
	var n := float(span.y - span.x + 1)
	var p := clampf((float(si - span.x) + float(r["frac"])) / n, 0.0, 1.0)
	return smoothstep(0.0, ARC_IN, p) * (1.0 - smoothstep(1.0 - ARC_OUT, 1.0, p)) \
		* clampf(n / ARC_WORDS, 0.25, 1.0)


func _current_page() -> int:
	if _st.get("app", "home") != "browser":
		return -3
	var tabs: Array = _st.get("tabs", [])
	if tabs.is_empty():
		return -2
	return int(tabs[clampi(int(_st["tab"]), 0, tabs.size() - 1)])


# --- drawing the screen ---------------------------------------------------------------------

## Draw the screen. [param layer] 0 is the screen as it is; 1 is the incoming layout of a turn, drawn on a
## second canvas faded in over the first, so the glass is always full.
func draw_screen(ci: CanvasItem, layer := 0) -> void:
	if _doc.is_empty():
		ci.draw_rect(Rect2(0.0, 0.0, SW, SH), Color.BLACK)
		return
	var fade: Vector3 = _st.get("fade", Vector3(0, 0, -1))
	if layer == 1 and fade.z < 0.0:
		return
	ci.draw_rect(Rect2(0.0, 0.0, SW, SH), Color.BLACK)
	var on := float(_st.get("on", 0.0))
	if on <= 0.001:
		return
	var o := int(_st.get("orient", 0))
	if fade.z >= 0.0:
		o = int(fade.y) if layer == 1 else int(fade.x)
	var L := logical(o)
	var xf := content_xf(o)
	ci.draw_set_transform_matrix(xf)
	BrowserChrome.draw_home(ci, L, _seed)
	if _st["app"] == "browser":
		var k := float(_st["open"])
		if k < 1.0:
			# the app grows out of its icon
			var ir := BrowserChrome.icon_rect(logical(o), 0, true)
			var sc := lerpf(ir.size.x / L.x, 1.0, k)
			var at := ir.get_center().lerp(L * 0.5, k)
			ci.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(sc, sc), 0.0, at - L * 0.5 * sc))
		_draw_browser(ci, o)
		ci.draw_set_transform_matrix(xf)
	_draw_status(ci, o, _st["app"] == "browser" and float(_st["open"]) > 0.5)
	_draw_keyboard(ci, o)
	if float(_st["touch_k"]) > 0.0:
		_draw_touch(ci, _st["touch"], float(_st.get("touch_dt", 0.0)))
	if _st.has("note"):
		BrowserChrome.draw_note(ci, L, _st["note"], float(_st["note_u"]))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if on < 1.0:
		ci.draw_rect(Rect2(0.0, 0.0, SW, SH), Color(0, 0, 0, 1.0 - on))


## The tap, made to read on a white page: a dark press that grows as the finger comes down, and on the
## press a ring of the system blue that spreads and fades.
func _draw_touch(ci: CanvasItem, at: Vector2, dt: float) -> void:
	var blue := Color(0.16, 0.42, 1.0)
	if dt < 0.0:
		var k := 1.0 - (-dt) / TOUCH_IN
		ci.draw_circle(at, lerpf(20.0, 38.0, k), Color(0.08, 0.1, 0.16, 0.55 * k))
		return
	var f := clampf(dt / TOUCH_OUT, 0.0, 1.0)
	ci.draw_circle(at, 38.0, Color(0.08, 0.1, 0.16, 0.55 * (1.0 - smoothstep(0.0, 0.5, f))))
	ci.draw_circle(at, lerpf(38.0, 90.0, f), Color(blue, 0.25 * (1.0 - f)))
	# sized for the picture, not the page: the slab is a third of the frame, so the ring is bold
	ci.draw_arc(at, lerpf(40.0, 150.0, sqrt(f)), 0.0, TAU, 64, Color(blue, 1.0 - f * f), lerpf(11.0, 5.0, f), true)


## Shade the link under a pressing finger: every word of it, in its own color, softly.
func _draw_press(ci: CanvasItem, page: int, o: int) -> void:
	var wi := int(_st.get("press_word", -1))
	if wi < 0:
		return
	var dw: Array = _doc["words"]
	var link := String((dw[wi] as Dictionary)["link"])
	var lp := layout(page, o)
	var dy := TOP - scroll_of(page, _now, o)
	var k := float(_st.get("press_k", 0.0))
	var i := wi
	while i < dw.size() and String((dw[i] as Dictionary)["link"]) == link \
			and int((dw[i] as Dictionary)["page"]) == page and lp.word_rect.has(i):
		var r: Rect2 = lp.word_rect[i]
		ci.draw_style_box(BrowserChrome.box(Color(lp.accent, 0.34 * k), 10),
			Rect2(r.position + Vector2(-4.0, dy), r.size + Vector2(8.0, 0.0)))
		i += 1


## Where the reading is on the chapter's own clock ([member _est_t]): the estimate at the word
## being read and how far through it; before any word, the time since the start.
func _chapter_t() -> float:
	var r := _reading()
	if r.is_empty() or _est_t.is_empty():
		return _now
	return _est_t[int(r["si"])] + EST_WORD * float(r["frac"])


## A 0..1 the chapter fixes, not the session: the session seed of a live reading is a hash of its text.
func _stable01(salt: String) -> float:
	var first := String((_doc["pages"][0] as Dictionary).get("url", "")) if not _doc.is_empty() \
		and not (_doc["pages"] as Array).is_empty() else ""
	return float(hash([_title, first, salt]) & 0xFFFF) / 65535.0


func _hash01(salt) -> float:
	return float(hash([_seed, salt]) & 0xFFFF) / 65535.0


func _draw_status(ci: CanvasItem, o: int, light: bool) -> void:
	var ct := _chapter_t()
	var mins := 21 * 60 + int(_stable01("clock") * 300.0) + int(ct / 60.0)
	var level := clampf(lerpf(34.0, 88.0, _stable01("batt")) - ct / BATTERY_PCT_S, 5.0, 100.0)
	BrowserChrome.draw_status(ci, logical(o), light, mins, level)


func _draw_browser(ci: CanvasItem, o: int) -> void:
	var L := logical(o)
	var page := _current_page()
	ci.draw_rect(Rect2(Vector2.ZERO, L), Color.WHITE)
	# the page - or, mid-redirect, the hop being passed through
	var hop := String(_st.get("hop", ""))
	if not hop.is_empty():
		BrowserChrome.draw_hop(ci, L, hop, bool(_st.get("hop_page", false)), _now)
	elif page >= 0:
		var lp := layout(page, o)
		lp.draw(ci, TOP, scroll_of(page, _now, o), TOP, L.y, _lit(page), _now, _texture_for)
		if int(_st.get("press_page", -9)) == page:
			_draw_press(ci, page, o)
	elif page == -1:
		_draw_start(ci, o)
	# the chrome over it
	var tabs: Array = _st["tabs"]
	var titles: Array = []
	for i in tabs.size():
		titles.append(WebScript.host_of(hop) if i == int(_st["tab"]) and not hop.is_empty() else _tab_title(int(tabs[i])))
	BrowserChrome.draw_browser(ci, L, {"tabs": titles, "tab": int(_st["tab"]),
		"can_back": not ((_st["hist"] as Dictionary).get(int(_st["tab"]), []) as Array).is_empty(), "url": _shown_url(page),
		"editing": String(_st["editing"]) == "bar", "typed": String(_st["typed"]), "hop": hop, "load": float(_st["load"]),
			"now": _now})
	# a search being typed shows in the page's box
	if String(_st["editing"]) == "search" and page >= 0:
		var sr := layout(page, o).search_rect
		BrowserChrome.draw_typed(ci, Rect2(sr.position.x, sr.position.y + TOP - scroll_of(page, _now, o), sr.size.x, sr.size.y),
			String(_st["typed"]))


func _tab_title(p: int) -> String:
	if p == -1:
		return "New Tab"
	if p < 0:
		return "Loading…"
	return layout(p, 0).title


func _shown_url(p: int) -> String:
	if p < 0:
		return ""
	# a results page shows what was searched for, as a browser's bar does
	var pg: Dictionary = _doc["pages"][p]
	if bool(pg.get("results", false)) and not String(pg.get("query", "")).is_empty():
		return String(pg["query"])
	return WebScript.host_of(String((_doc["pages"][p] as Dictionary)["url"]))


func _draw_start(ci: CanvasItem, o: int) -> void:
	BrowserChrome.draw_start(ci, logical(o), _seed)


## The book's highlight, letter by letter: what [method WebPage.draw] needs to color the words of
## [param page] as the voice reaches them - the word being said and how far through it, and when each word
## already said was spoken, so its color can cool. Words long cooled are left out (ink again).
func _lit(page: int) -> Dictionary:
	var r := _reading()
	if r.is_empty():
		return {}
	var spoken: PackedInt32Array = _doc["spoken"]
	var si := int(r["si"])
	var times := {}
	for k in range(si, -1, -1):
		if _st1[k] != NO_TIME and _now - _st1[k] > BookKit.TRAIL_TAU * 4.0:
			break
		var wi := spoken[k]
		if int((_doc["words"][wi] as Dictionary)["page"]) != page or _st0[k] == NO_TIME:
			continue
		times[wi] = Vector2(_st0[k], _st1[k])
	return {"cur": int(r["wi"]), "frac": float(r["frac"]), "now": _now, "times": times,
		"char0": _char0, "hue0": _hue0}


func _draw_keyboard(ci: CanvasItem, o: int) -> void:
	BrowserChrome.draw_keyboard(ci, logical(o), float(_st["kb"]), String(_st["key"]), float(_st["key_k"]))


## Debug line for probes.
func debug_line() -> String:
	return "cam d %.3f p %.2f yaw %.2f roll %.2f tilt %.2f aim %.3f,%.3f | " % [_c_dist, _c_pitch,
		_c_wan, _c_roll, _c_tilt, _c_aim.x, _c_aim.z] \
			+ "app %s tab %s page %d orient %d turn %.2f scroll %.0f kb %.2f typed '%s' reading %s" % [
		_st.get("app", "?"), str(_st.get("tabs", [])), _current_page(), int(_st.get("orient", 0)),
		float(_st.get("turn", 0.0)), scroll_of(_current_page(), _now, int(_st.get("orient", 0))), float(_st.get("kb", 0.0)),
		String(_st.get("typed", "")), str(_reading())] + " battery %.1f%% (chapter t %.0f)" % [
		clampf(lerpf(34.0, 88.0, _stable01("batt")) - _chapter_t() / BATTERY_PCT_S, 5.0, 100.0),
		_chapter_t()] + (" hop %s (%s)" % [_st["hop"],
		"page" if bool(_st.get("hop_page", false)) else "white"] if _st.has("hop") else "")


## The screen's drawing surface: holds nothing, its part draws.
class ScreenCanvas:
	extends Node2D
	var part: BrowsingPart = null
	var layer := 0

	func _draw() -> void:
		if part != null:
			part.draw_screen(self, layer)
