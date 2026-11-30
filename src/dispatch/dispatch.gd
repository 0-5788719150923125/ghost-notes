extends Format
class_name DispatchFormat

## DispatchFormat - one desk, late at night, in a hollow under the ground, seen from the chair (next/dispatch.md). The man
## who works it is never seen: the viewer sits where he sits, and everything on the desk moves on its own.
##
## It draws from the reading's document: its `source`, the note with its marks ([DispatchScript]); its `dispatch`, what
## the Dispatch desk's rows on the Format card hand ([method DispatchRows.document]): the desk's `seed` and each
## picture's file (`pictures`). The desk ([DispatchSet]) is built from the note's `desk:` block (the phones' labels) and
## the seed; the roots ([DispatchRoots]) from the seed. A seed changed while the note plays draws the desk again at once and
## keeps the reading's place ([method reseed]).
##
## The desk acts in the rests the voice leaves for it ([method _place]): each action of the script before its spoken
## word, placed back from that word by what the script wrote after it in the same silence (or on from the word before
## when the next is not heard yet) and, once begun, kept where it began ([method RestsPart.begun]; a live reading's words arrive a
## sentence at a time). Everything on the desk is then a pure function of show time ([method _pose]), so a render draws
## what the live reading drew and a scrub lands where the reading is.
##
## The camera sits in the chair and turns to what is active (its [AttentionPart], handed the looks [method SpinePart.looks]
## makes; [constant SPOTS]): a phone ringing, the terminal while it types or shows something, the radar on a ping, the receiver
## while it plays static, a picture landing on a screen, the printer, the bell, the lamp switched (the whole desk, to see it go
## dark). `look:` turns it on purpose and it stays, as the gain knob holds it on the radar. It leans toward what it looks at and
## its lens closes in on the small things, by the one follow every flown camera has ([CameraFollow]: the Camera card's over the
## format's own, a long look across the desk quicker than a short one); with nothing new for a while it eases back to the whole
## desk. Under every look its aim wanders as a hand's does, by the chair camera's Sway ([method Cameras.sway_at]; 0 a tripod).
## Every look holds long enough to settle, a ping to the end of the sentence said over it ([RadarPart]'s `ping_hold`), and it
## never leaves a thing only to come straight back (the part's settings, data/formats/dispatch.json).
##
## A phone in hand is held to the ear: it rises out of its row, flips open and floats up beside the camera, in the frame's
## lower right (drawn in nearer the eye where the camera has come close to something, [method held_in]), its screen saying
## who is on it and for how long, and goes back the same way. A call is speed-dialed: the phone comes up before the eye, 1
## is held and Send pressed, then it goes to the ear for the rings. One on hold lies open on the desk in front of the rows.
## A phone ringing buzzes and rattles in its row. A text chimes and the phone comes up open before the eye with the message
## on its screen, never captioned; a reply is typed into it as it is said, under the message, and sent; then it goes home.
##
## The receiver is open in its storms and under a voice that comes in on it ([method _build_receiver]): the storm brought
## down while the voice is said over it, the needle swinging with the storm and each word, the scope tracing the receiver's own
## output as a scope across its speaker would ([Oscilloscope]: its static, and the voice's real waveform). The SDR
## screen standing on the scope draws the band's spectrum and waterfall from the same stretches, and the voice's own spectrum
## from the heard audio's bands while that voice speaks ([SdrWaterfall]).
##
## The subtitles caption what cannot be read on the desk, as the letter's do: speech, never the words typed on the
## terminal as they are said or lit on the tablet's page as they are read off it ([method SpinePart.captioned]); a text is read on
## its phone and nowhere else.
##
## Redacted words on the terminal are hidden over the frame ([CensorPart], [method _censor_at]): drawn after the 3D
## and before a picture over the whole screen, so a picture covers it.

## The spots the camera turns to, and `look:` names ([method DispatchSet._spots] says where each is).
const SPOTS := {
	"home": {"label": "The desk", "blurb": "The whole desk, seen from the chair."},
	"terminal": {"label": "The terminal", "blurb": "Close on the terminal's screen, near enough to read it."},
	"keyboard": {"label": "The keyboard", "blurb": "Down at the keyboard."},
	"phones": {"label": "The phones", "blurb": "The two rows of phones, their names on the tape."},
	"radar": {"label": "The radar", "blurb": "The round green scope, its sweep and the blip."},
	"receiver": {"label": "The receiver", "blurb": "The shortwave receiver, its dial, needle and the scope on it."},
	"printer": {"label": "The printer", "blurb": "The printer at the desk's end and its paper falling to the heap."},
	"chart": {"label": "The chart", "blurb": "The chart of the council's hours, taped down."},
	"handbook": {"label": "The handbook", "blurb": "The fat binder labeled HANDBOOK."},
	"switch": {"label": "The switch", "blurb": "The switch box, GOOD above and BAD below."},
	"mug": {"label": "The mug", "blurb": "The mug in its ring of old coffee."},
	"feed": {"label": "The security monitor", "blurb": "The little black-and-white monitor."},
	"satellite": {"label": "The satellite's monitor", "blurb": "The flat monitor that looks down from orbit."},
	"tv": {"label": "The television", "blurb": "The small old television with its rabbit ears."},
	"clock": {"label": "The clock", "blurb": "Close on the little flip clock's cards."},
	"tablet": {"label": "The tablet", "blurb": "The tablet held up before the eye."},
}
## A word not heard yet is reckoned said this long after the one before it (seconds).
## What on the desk runs on its own batteries, and so stays lit when the grid goes down.
const BATTERY := ["tablet"]
## A phone at the ear, in the camera's frame (m): where it floats, and how it is turned (degrees: tipped, turned, rolled).
const EAR := Vector3(0.165, -0.105, -0.36)
const EAR_TURN := Vector3(58.0, -28.0, -18.0)
## A phone held up to be read or dialed, in the camera's frame (m): low in the middle of the picture, open, its screen to
## the eye and leaning back a little (degrees about its width: 90 holds it straight up at the eye).
const READ := Vector3(0.0, -0.118, -0.27)
const READ_LEAN := 74.0
## A phone held in the camera's frame is held no further out than what stands on the desk lets it ([method held_in]): drawn in
## along its own line from the eye, so it keeps its place in the frame, to this share of its reach at the nearest, this far (m)
## clear of everything.
const HELD_NEAREST := 0.45
const HELD_GAP := 0.01
## How a hand holding the mug sways it ([method Gesture.held_of], drawn from its own name): how far it drifts (m) and turns about
## its middle (degrees) - at the mouth, upright.
const MUG_SWAY := Vector2(0.0015, 0.0)
## How many steps a way is measured in for how fast it goes at its quickest ([method _way_rate]).
const WAY_STEPS := 32
## The mug, drunk from: where its foot comes to in the camera's own frame (m: well under the eye and barely in front of it,
## the mouth, so the whole mug is out of the picture whichever way the camera looks); how far it is lifted out of its ring before
## it goes toward the mouth, at the least and at the most (m: higher only to clear what stands under its way); how much lower than
## the mouth it comes up to it from, and from how far nearer the desk - from under the picture's lower edge, so it is never before
## the eye as it comes near; and how far it keeps over what it passes over (m).
const MUG_MOUTH := Vector3(0.03, -0.17, -0.01)
const MUG_LIFT := Vector2(0.06, 0.32)
const MUG_UNDER := 0.12
const MUG_NEARER := 0.05
const MUG_GAP := 0.02
## A thing carried off the desk ([method _carry]): the share of its way it spends going straight up out of where it stood (and
## straight down into where it goes), and how far over what lies under its way it is carried (m).
const CARRY_RISE := 0.3
## How high over the desk's top the tablet is carried between its place and the hand (m): at the least, and at the most (above
## the hand only where no way round clears what stands under it, [method tablet_route]).
const TABLET_OVER := Vector2(0.05, 0.45)
## ...and, where the straight way is not clear, how far it is drawn out toward the chair past the hand before it is brought
## across (m, [method _tablet_vias]).
const TABLET_DRAW := 0.25
## The tablet lying tucked under a thing's edge is slid out along the desk before it is lifted ([method tablet_drawn]): tried this
## far a step, at most this far, then this much further, so it rises clear of the edge by more than a touch (m); the slide takes
## at least this long (s).
const TABLET_SLIDE_STEP := 0.005
const TABLET_SLIDE_MOST := 0.12
const TABLET_SLIDE_MORE := 0.01
const TABLET_SLIDE := 0.35
## How far past the last word heard the clock's turns are planned (seconds), while the reading's end is not heard yet.
const CLOCK_AHEAD := 180.0
## How far ahead of the playhead the plan knows the reading before more of it heard makes it again (seconds, [method take_words]):
## past the longest thing it looks ahead for (a look bridged to the same thing again, the attention part's `same_bridge`).
const CARRY_GAP := 0.025
## The terminal's cursor blinks this often (seconds).
## A note that opens in the black goes down to it as its title goes: from this long before the opening to this long after,
## as [method ShowOpening.title_alpha] fades the name out.
## The live picture: where its camera behind the chair looks (where it stands and its lens are the Camera card's, [method
## _place_live]), and its viewport's size.
const LIVE_AIM := Vector3(-0.05, 0.86, -0.15)
const LIVE_SIZE := Vector2i(480, 360)
## A picture over the whole screen: its fade.
const IMAGE_FADE := DispatchScript.IMAGE_FADE
## The title typed over the opening: a paler phosphor than the terminal's own, taking the hue picked for its text.
const TITLE_INK := Color(0.62, 1.0, 0.68)
## The environment: the hollow's fog and its ambient light (its haze, exposure, shafts and air are its definition's
## EnvironmentPart's: data/formats/dispatch.json).
const FOG := Color(0.11, 0.12, 0.135)
const AMBIENT := Color(0.18, 0.2, 0.24)
const AMBIENT_ENERGY := 0.22
## The hollow's own light, where the Environment chooses none: the faint fill from above and the cold shaft down through a crack
## behind the desk (where it falls from) - and how strongly candles out of the shot burn where a light chooses candles and no
## lamp.
const FILL_COLOR := Color(0.55, 0.62, 0.75)
const FILL_ENERGY := 0.1
const CRACK_COLOR := Color(0.62, 0.7, 0.82)
const CRACK_ENERGY := 6.0
const CRACK_AT := Vector3(0.5, 3.35, -1.6)
const CRACK_AIM := Vector3(-0.1, 0.4, -1.1)
const CANDLES_ENERGY := 0.45
## What drifts keeps to, as its definition's EnvironmentPart writes it (one source): round the desk and past both its ends, the
## hollow behind it, the whole hollow.
static var AIR_NEAR: AABB = FormatPart.as_box(Format.part_settings("dispatch", "environment").get("near"))
static var AIR_FAR: AABB = FormatPart.as_box(Format.part_settings("dispatch", "environment").get("far"))
static var AIR_ROOM: AABB = FormatPart.as_box(Format.part_settings("dispatch", "environment").get("room"))

var _subs = null
var _doc_key := ""                      # the document as last loaded, but for its seed ([member _doc_seed])
var _doc_seed := 0
var _seed := 1
var _parsed := {}
var _parsed_of := ""                    # the source it was read from: handed again (a reading started part way), it is kept
# each word's moment by the steady voice's estimate, made once a source ([method _estimate])
var _est := PackedFloat32Array()
var _actions: Array = []
var _spans: Array = []
var _moves: Array = []
var _t0 := PackedFloat32Array()        # each action's start (INF until placed)
var _sp := PackedFloat32Array()        # ...and its speed (1, or quicker where its silence was short)
var _chars := {}                        # a typed block's action -> each of its characters' moments
var _term := {}                         # the note's terminal: its title, width and keys ([method TerminalProgram.config_of])
var _wants := {}                        # the things the script uses that only some desks have: clock, tablet
var _makes := {}                        # the makes chosen for the desk's parts, and the desk and its roots ([method makes_of])
# how much snow shows over the security monitor's picture ([method DispatchSet.feed_static])
var _feed_static := 0.12
var _clips := {}                        # a clip's key -> its frames ([method Illustrations.clip_of])
var _clip_tex := {}                     # ...and the frame it shows: {i, tex}
var _black: ImageTexture                # a player with nothing playing
var _sound_plan: Array = []
var _sound_rev := 0
var _now := 0.0
var _last_now := -1.0
var _held_now := {}                    # a thing's audit key -> whether a hand holds it as last posed ([method audit_things])
var _work: Work = null                 # what a hand carries, moved by the one act engine ([method _build_work])
var _work_things := {}                 # "phone LABEL" / "mug" / "tablet" -> its thing's index in the work
var _acts_key := ""                    # the acts the work was last bound to, without their times
var _last_tick := 0                     # when the desk last advanced (the machine's clock, usec): a stall told from a seek
var _labels := PackedStringArray()
var _built_for := ""
var _pictures := {}                     # a picture's key -> its texture
var _pic_task := -1                     # ...the pictures' decoding
var _pic_of := ""                       # the files the pictures up (or on their way) are of ([method _pictures_of])
var _decoded := {}                      # ...what it decoded, waiting to be made textures
# how the tablet is carried on this desk: what its way bends by, how high ([method tablet_route])
var _tablet_route := Vector3.ZERO
var _tablet_drawn := Transform3D()      # ...where it is slid out to first ([method tablet_drawn])
var _tablet_secs := Vector2.ZERO        # ...how long the slide takes and the least the carry takes ([method tablet_secs])
# a `lift` action -> how long the mug takes up to the mouth and back down (s, [method _build_lifts])
var _lifts := {}
# a way's key -> the least seconds it takes at the audit's pace, as this desk has it ([method _way_secs])
var _ways := {}
var _feeds := {}                        # what each thing on the desk is fed now ([method _pose]), by thing
## What is round the desk, as the document's Environment chooses it ([Surroundings], made safe; [method _dress_environment]): its
## light (none chosen: the hollow's own), how bright, the shafts that fall through the ceiling, what drifts in the air, and how
## strongly each lit thing on the desk shines.
var _surround := Surroundings.sanitize({})
var _surround_doc: Variant = null       # the document's own as last read ([method _ensure_doc])
## What the Environment dresses round the desk is its definition's [EnvironmentPart]: its shafts (in the crack's place) and air as
## a test reads them.
var _rays: Node3D:
	get: return _env_rig().rays if _env_rig() != null else null
var _air: Effects.Air:
	get: return _env_rig().air if _env_rig() != null else null
var _crack: SpotLight3D = null          # the hollow's own shaft, down through a crack behind the desk
var _candles: OmniLight3D = null        # candles out of the shot, where the light chosen burns them and no lamp
var _lamp_share := 1.0
var _crack_energy := 0.0                # the hollow's own shaft as dressed, before an `environment:` mark dims it
var _dt := 0.0                          # this frame's step, for a note played inside the desk
var _power_now := 1.0                   # how much power the desk has this frame ([method PowerPart.power_at])
var _glass_power := 1.0                 # the same without its flicker, for the screens' glass
var _glass_rising := false              # whether the grid is coming back up ([method PowerPart.rising])
var _of_kind := {}                      # `environment` -> the actions of that kind, in order

var _root3: Node3D
var _cam: Camera3D
var _attrs: CameraAttributesPractical
var _env: Environment
var _set: DispatchSet
var _set_node: Node3D
var _roots: DispatchRoots
var _screens: DispatchScreens
var _night := "?"                # the document's night the chart was last handed ([method DispatchScreens.set_night]); none yet
var _heard: AudioFeatures               # ...and the whole frame, its waveform the receiver's scope ([ReceiverPart])
var _sounds: DispatchSounds
var _clip_jobs := {}                    # a made sound's key -> {box, task, wav}: its frames read on a worker
var _clip_wavs := {}                    # ...and the file each one's frames were read from
var _clip_levels := {}                  # ...and each one's level, dB over as made ([method SoundEffects.level_of])
var _after_censor: BackBufferCopy       # what reads the frame after the censor (the intro's blur) reads it censored
var _plate: LetterFormat.Plate
var _live_vp: SubViewport
var _live_cam: Camera3D
var _fill: DirectionalLight3D
var _mats := {}                         # a screen's or phone face's ShaderMaterial, by name


# --- mount -------------------------------------------------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	super.mount(st)
	if tablet() != null:
		tablet().answer({"minutes": _minutes_at, "texture": _page_tex, "arrival": _tablet_arrival,
			"on_reading": spine().on_reading, "sent": phones().sent_at})
	if phones() != null:
		phones().answer({"secs": _phone_secs, "on_reading": spine().on_reading})
	_screens = DispatchScreens.new()
	add_child(_screens)
	_build_world()
	_plate = LetterFormat.Plate.new()
	_plate.material = ShaderMaterial.new()
	(_plate.material as ShaderMaterial).shader = LetterFormat._plate_shader()
	add_child(_plate)
	_after_censor = BackBufferCopy.new()
	_after_censor.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_after_censor.visible = false
	add_child(_after_censor)
	_sounds = DispatchSounds.new(self)
	_sounds.receiver_share = _env_rig().heard_of("receiver") if _env_rig() != null else 1.0


## The hollow's world is its definition's [WorldPart] (data/formats/dispatch.json): the root, the environment (the dark, the glow,
## the fog) and the eye; its own lights stand in it here.
func _build_world() -> void:
	_root3 = world_root
	_env = world_env
	_cam = world_camera
	_attrs = _cam.attributes as CameraAttributesPractical
	# a faint cold light from somewhere above, so the roots stand out of the dark
	_fill = DirectionalLight3D.new()
	_fill.light_color = FILL_COLOR
	_fill.light_energy = FILL_ENERGY
	_fill.rotation_degrees = Vector3(-62.0, 25.0, 0.0)
	_root3.add_child(_fill)
	# ...and down through a crack in the ceiling behind the desk: cold light falling through the fog onto the roots there
	var crack := SpotLight3D.new()
	crack.light_color = CRACK_COLOR
	crack.light_energy = CRACK_ENERGY
	crack.spot_range = 7.0
	crack.spot_angle = 26.0
	crack.spot_angle_attenuation = 0.8
	crack.shadow_enabled = true
	crack.light_volumetric_fog_energy = 2.5
	_root3.add_child(crack)
	crack.look_at_from_position(CRACK_AT, CRACK_AIM, Vector3.UP)
	_crack = crack
	# candles somewhere in the hollow, out of the shot: lit only where the Environment's light burns candles and no lamp
	_candles = OmniLight3D.new()
	_candles.light_color = Color(1.0, 0.69, 0.4)
	_candles.omni_range = 2.6
	_candles.omni_attenuation = 1.4
	_candles.position = Vector3(-0.7, DispatchSet.DESK_Y + 0.35, 0.55)
	_candles.visible = false
	_root3.add_child(_candles)
	# what is round the desk ([EnvironmentRig]): the tonemapper as the Look has it ([Tonemaps]) at the exposure, the Environment's
	# brightness over it; shafts in the crack's place, falling on the roots round the chair; the hollow's haze; its motes spread
	# over the whole desk as the chair sees it, never over wherever the camera happens to be (on first dressing it is placed
	# nowhere yet, and every mote would be put in the middle of its region)
	world_env = _env
	world_root = _root3
	_dress_environment()


## The desk built for [param labels] and [param seed] (again only when either changed): the screens' labels here, then the set and
## its roots by the desk's [SetPart] (its generator [method DispatchSet.generate]), on a worker while the show waits (a half
## second, most of it the roots), put in as they land ([method set_stood]). A render and a test build where they stand: their
## frames wait for nothing ([method ShowFeed.render_waits]).
func _build_set(labels: PackedStringArray, seed: int) -> void:
	var key := "%s|%d|%s|%s" % [",".join(labels), seed, ",".join(PackedStringArray(_wants.keys())), JSON.stringify(_makes)]
	if key == _built_for:
		return
	_built_for = key
	_screens.build(labels)
	_dress_inks()
	var sp := part(SetPart) as SetPart
	if sp != null:
		sp.generate({"labels": labels, "seed": seed, "tex": _screens.textures(), "wants": _wants.duplicate(),
			"makes": _makes.duplicate(true)})


## The set its [SetPart] stood, put in: every glass's material, the live picture's camera; the plan's camera, the moves of what a
## hand carries and the sounds, which read the set, made again.
func set_stood(stood: Dictionary) -> void:
	var made: Dictionary = stood.get("generated", {})
	if not (made.get("desk") is DispatchSet):
		return
	_set = made["desk"]
	_set_node = _set.root
	_roots = made["roots"]
	_tablet_route = made["tablet_route"]
	_tablet_drawn = made["tablet_drawn"]
	_tablet_secs = made["tablet_secs"]
	if tablet() != null:
		tablet().carry(_tablet_secs)
	_ways = {}
	_mats = {}
	# each glass shows its picture as its make's face says ([method _glass]) (the terminal, the radar and the oscilloscope shown
	# as drawn, so the color picked for each is the one seen, [method _dress_inks])
	if _set.terminal_screen != null:
		_set.terminal_screen.material_override = _screen_mat("terminal", terminal().texture(), Color.WHITE,
			_glass("terminal", "screen"))
	var pm := StandardMaterial3D.new()
	var pp := part(PrinterPart) as PrinterPart
	pm.albedo_texture = pp.texture() if pp != null else null
	pm.roughness = 0.9
	_set.paper_print = pm
	if _set.paper != null and _set.paper.mesh != null and _set.paper.mesh.get_surface_count() > 0:
		_set.paper.mesh.surface_set_material(0, pm)
	for k in _set.screens:
		var sc: Dictionary = _set.screens[k]
		if sc["mesh"] != null:
			(sc["mesh"] as MeshInstance3D).material_override = _screen_mat(k, null, Color(1, 1, 1), _glass(k, "screen"))
	for i in _set.phones.size():
		var ph: Dictionary = _set.phones[i]
		for which in ["inner", "outer"]:
			if ph[which] != null:
				(ph[which] as MeshInstance3D).material_override = _screen_mat("%s %d" % [which, i], null, Color(1, 1, 1),
					Glass.of_face((ph["rig"] as PropRig).face_part(which)))
	_live_vp = SubViewport.new()
	_live_vp.size = LIVE_SIZE
	_live_vp.own_world_3d = false
	_live_vp.world_3d = _root3.get_world_3d()
	_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_live_cam = Camera3D.new()
	_live_cam.environment = _env
	_live_vp.add_child(_live_cam)
	_set_node.add_child(_live_vp)
	_place_live()
	attention().snap()
	_build_work()
	if spine().built_n > 0:
		spine().looks(_spot_of)
		if phones() != null:
			phones().build()
		_build_lifts()
		_build_sound()
		_bind_work()


## The terminal's text, the radar's glow and the receiver's oscilloscope as the note keeps them ([method
## DispatchSet.terminal_ink], [method DispatchSet.radar_ink], [method DispatchSet.receiver_inks]): the screens drawn in them, the
## title typed in the terminal's hue; how the scope draws ([method DispatchSet.scope_trace]); and the security monitor's static
## ([method DispatchSet.feed_static]).
func _dress_inks() -> void:
	_feed_static = DispatchSet.feed_static(_makes.get("feed_screen", {}))
	var term := DispatchSet.terminal_ink(_makes.get("terminal_screen", {}))
	if terminal() != null:
		terminal().set_ink(term, DispatchScreens.tinted(DispatchScreens.SCREEN_DARK, DispatchScreens.PHOSPHOR, term))
	if radar() != null:
		var glow := DispatchSet.radar_ink(_makes.get("radar_screen", {}))
		radar().set_ink(glow, DispatchScreens.tinted(RadarPart.GLASS, RadarPart.GLOW, glow))
	if receiver() != null:
		var trace: Color = DispatchSet.receiver_inks(_makes.get("receiver_glow", {}))["scope"]
		receiver().set_ink(trace, DispatchScreens.tinted(ReceiverPart.SCOPE_GLASS, ReceiverPart.SCOPE_GLOW, trace),
			DispatchSet.scope_trace(_makes.get("receiver_glow", {})))
	var op := part(OpeningPart) as OpeningPart
	if op != null and op.title() != null:
		op.title().ink = DispatchScreens.tinted(TITLE_INK, DispatchScreens.PHOSPHOR, term)


# --- what is round the desk -------------------------------------------------------------------------------------------

## The hollow lit, its shafts and its air as [member _surround] says ([EnvironmentRig]): brightness over the exposure, shafts
## chosen in the crack's place, the haze, what drifts built over the desk and the hollow, each lit thing on the desk at its share
## by its role, and the hollow's own lights ([method _tune_own]).
func _dress_environment() -> void:
	var p := part(EnvironmentPart) as EnvironmentPart
	if p != null:
		p.dress(_surround)


## The rig its EnvironmentPart dresses with (null before the desk's world stands, or for a desk built with no definition).
func _env_rig() -> EnvironmentRig:
	var p := part(EnvironmentPart) as EnvironmentPart
	return p.rig() if p != null else null


## What the hollow hands its EnvironmentPart: the chair's view its air is laid out for and its lens, the way down through the
## crack to its own shafts' light, and its own colors over a light preset's (the crack's, the hollow's fog).
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var home := DispatchSet.home_spot()
	var eye: Vector3 = home["eye"]
	return {"camera": Transform3D(Basis.looking_at((home["aim"] as Vector3) - eye, Vector3.UP), eye), "fov": float(home["fov"]),
		"toward": CRACK_AT - CRACK_AIM, "own_key": CRACK_COLOR, "own_fog": FOG}


## The hollow's own lights as the Environment tunes them ([method _tune_own]).
func environment_tune() -> void:
	_tune_own()


## Each of the hollow's lights' level at [param t] as it flickers ([method env_levels]).
func environment_levels(t: float) -> Dictionary:
	return env_levels(t)


## The hollow's own lights as the Environment tunes them: with no light chosen its own (its ambient, the fill, the shaft through
## the crack, the lamp); a light chosen, its preset's colors and shares of them ([constant Surroundings.LIGHTS]) - candles out of
## the shot where it burns candles and no lamp; the crack gone where shafts are chosen; and the receiver as loud as the
## Environment says.
func _tune_own() -> void:
	var rig := _env_rig()
	if rig == null:
		return
	var own := rig.own()
	var row := rig.row()
	var key := Color.html(String(row["key_color"]))
	_env.ambient_light_color = AMBIENT if own else Color.html(String(row["ambient"]))
	_env.ambient_light_energy = AMBIENT_ENERGY * (1.0 if own else float(row["ambient_energy"]))
	_fill.light_color = FILL_COLOR if own else FILL_COLOR.lerp(key, 0.5)
	_fill.light_energy = FILL_ENERGY * (1.0 if own else float(row["ambient_energy"]))
	_lamp_share = rig.lamp_share(1.0 if own else float(row["lamp"]))
	var candles := not own and int((row["candles"] as Array)[1]) > 0 and _lamp_share <= 0.0
	_candles.visible = candles
	_candles.light_energy = CANDLES_ENERGY if candles else 0.0
	_crack.visible = not Surroundings.has_shafts(rig.spec)
	_crack.light_color = CRACK_COLOR if own else key
	_crack.light_energy = CRACK_ENERGY * (1.0 if own else float(row["key_strength"]))
	_crack_energy = _crack.light_energy
	if _sounds != null:
		_sounds.receiver_share = rig.heard_of("receiver")


## How thing [param k]'s make shows a picture on its face ([Glass]): the screen shader's settings.
func _glass(k: String, face: String) -> Dictionary:
	var rig: PropRig = _set.rigs.get(k)
	return Glass.of_face(rig.face_part(face) if rig != null else {})


func _screen_mat(name: String, tex: Texture2D, tint: Color, opts: Dictionary) -> ShaderMaterial:
	var m := Glass.material(tex, tint, opts)
	_mats[name] = m
	return m


func begin_session() -> void:
	_seed = feed.session_seed()
	attention().snap()
	super.begin_session()


func release() -> void:
	super.release()
	_subs = null
	_doc_key = ""


func _exit_tree() -> void:
	if _pic_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_pic_task)
		_pic_task = -1
	if _sounds != null:
		_sounds.stop()


# --- the Format contract ------------------------------------------------------------------------------------------------


## The things the show audit samples ([RigSamples], [ShowAudit]): every thing on the desk by its role and every phone (`phone
## LABEL`) - its node, its kind and whether a hand holds it as last posed (a phone at the ear, read or on its way; the mug lifted;
## the tablet carried); {} until the desk stands.
func audit_things() -> Dictionary:
	var out := {}
	if _set == null:
		return out
	for k in _set.rigs:
		out[String(k)] = {"node": (_set.rigs[k] as PropRig).node, "kind": String(k),
			"held": bool(_held_now.get(String(k), false))}
	for ph in _set.phones:
		var key := "phone " + String((ph as Dictionary)["label"])
		out[key] = {"node": (ph as Dictionary)["node"], "kind": "phone", "held": bool(_held_now.get(key, false))}
	return out


## The subtitles are the spine's to caption ([method SpinePart.captioned]); a picture over the frame covers them ([method
## covered]).
func bind_captions(subs) -> bool:
	super.bind_captions(subs)
	_subs = subs
	_doc_key = ""
	return false


func on_stage_resized(_size: Vector2) -> void:
	super.on_stage_resized(_size)
	for n in [_plate]:
		if n != null:
			(n as CanvasItem).queue_redraw()


func advance(features, delta: float, _bookend: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	_dt = delta
	_heard = features as AudioFeatures if features is AudioFeatures else null
	_ensure_doc()
	if _pic_task >= 0 and WorkerThreadPool.is_task_completed(_pic_task):
		WorkerThreadPool.wait_for_task_completion(_pic_task)
		_pic_task = -1
		_land_pictures()
	_now = _subs.now() if _subs != null and is_instance_valid(_subs) else t
	var waited := float(Time.get_ticks_usec() - _last_tick) / 1e6 if _last_tick > 0 else 0.0
	_last_tick = Time.get_ticks_usec()
	if jumped(_now - _last_now, waited):
		attention().snap()
	if _now < _last_now - 1.0:
		rests().forget_begun()
		spine().built_n = -1
	_last_now = _now
	if _subs != null and is_instance_valid(_subs) and not _parsed.is_empty():
		take_words(_subs.words)
	var black := spine().fade_at(_now)
	_plate.modulate = Color(1.0 - black, 1.0 - black, 1.0 - black)
	if black >= 0.999:
		attention().snap()
	# its parts' frame (what is round the desk, the title and the fades), the words and the blacks known for it
	super.advance(features, delta, _bookend)
	if _set != null:
		# (the camera first, by its part above: a phone at the ear and the mug lifted are held where it is this frame, never the
		# last)
		_pose(_now)
		_censor_at(_now)
	_show_pictures()
	_land_sounds()
	_sounds.tick(_now, self)


# --- the document --------------------------------------------------------------------------------------------------------

func _ensure_doc() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	if not _doc_key.is_empty() and not doc_changed(_subs):
		return
	var d: Dictionary = _subs.document
	# the night its words were filled for: the chart is printed round it
	var night := String(d.get("night", ""))
	if night != _night:
		_night = night
		_screens.set_night(night)
	var env := Surroundings.sanitize(d.get("environment"))
	if env != _surround_doc:
		_surround_doc = env
		_surround = env
		_dress_environment()
	var src := String(d.get("source", ""))
	var dispatch: Dictionary = d.get("dispatch", {}) if d.get("dispatch") is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	var seed := int(dispatch.get("seed", 0))
	var key := "%d|%d|%d|%d|%d|%s" % [src.hash(), String(dispatch.get("head", "")).hash(),
		hash(dispatch.get("pictures", {})), hash(dispatch.get("clips", {})),
			hash(DispatchScript.lengths_of(dispatch.get("films", {})
		if dispatch.get("films") is Dictionary else {})), " ".join(start)]
	if key == _doc_key:
		if seed != _doc_seed:
			_doc_seed = seed
			reseed(_seed_of(seed, src))
		# another make chosen for one of the desk's parts, or the desk or its roots changed: built again, the reading kept where
		# it is
		var makes := makes_of(dispatch)
		if makes != _makes:
			_makes = makes
			_build_set(_labels, _seed)
		return
	_doc_key = key
	_doc_seed = seed
	load_note(src, dispatch, start, int(d.get("start_index", -1)), float(d.get("start_time", 0.0)))


## The spare things on the desk ([constant DispatchSet.SPARE]) the script [param parsed] works, which cannot be taken off:
## `switch` where it throws the switch.
static func works_of(parsed: Dictionary) -> Dictionary:
	var out := {}
	for a in parsed.get("actions", []):
		if String((a as Dictionary)["kind"]) == "switch":
			out["switch"] = true
	return out


## What the desk builds only where the script uses it, for the script [param parsed] read from [param source]: `clock` (its
## `desk:` names one, or a fade tells the hour), `tablet` (named, or read from).
static func wants_of(parsed: Dictionary, source: String) -> Dictionary:
	var out := {}
	var desk := DispatchScript.desk_of(source)
	for k in ["clock", "tablet"]:
		if desk.has(k):
			out[k] = true
	for a in parsed.get("actions", []):
		match String((a as Dictionary)["kind"]):
			"fade":
				if int(a.get("clock", -1)) >= 0:
					out["clock"] = true
			"tablet", "page":
				out["tablet"] = true
	return out


## The makes a document's [param dispatch] chooses for the desk's parts: `{role: choice}` ([DispatchProps], [PropMakes]) - and,
## where it keeps them otherwise than its own, the desk itself (`desk`, [DispatchDesk]), the roots (`roots`, [DispatchRoots]), the
## phones' colors (`phones`, [constant DispatchSet.PHONE_FIELDS]), the terminal's and the radar's glass colors (`terminal_screen`,
## `radar_screen`, [constant DispatchSet.TERMINAL_FIELDS], [constant DispatchSet.RADAR_FIELDS]), the receiver's glows
## (`receiver_glow`, [constant DispatchSet.RECEIVER_FIELDS]) and the security monitor's static (`feed_screen`, [constant
## DispatchSet.FEED_FIELDS]), each `{seed, <its fields set>}`.
static func makes_of(dispatch: Dictionary) -> Dictionary:
	var out := {}
	var things: Dictionary = dispatch.get("things", {}) if dispatch.get("things") is Dictionary else {}
	for role in things:
		if PropMakes.valid_for(String(role), things[role]) and not (things[role] as Dictionary).is_empty():
			out[String(role)] = (things[role] as Dictionary).duplicate(true)
	var parts := {"desk": DispatchDesk.FIELDS, "roots": DispatchRoots.FIELDS, "phones": DispatchSet.PHONE_FIELDS,
		"terminal_screen": DispatchSet.TERMINAL_FIELDS, "radar_screen": DispatchSet.RADAR_FIELDS,
			"receiver_glow": DispatchSet.RECEIVER_FIELDS,
		"feed_screen": DispatchSet.FEED_FIELDS}
	for part in parts:
		var spec := Roll.clean_spec(parts[part], dispatch.get(part))
		if not spec.is_empty():
			out[part] = spec
	return out


## The desk's number a document's [param seed] names, or the words' own where it names none.
static func _seed_of(seed: int, text: String) -> int:
	return seed if seed > 0 else 1 + absi(text.hash()) % 99999


## The desk drawn again as desk number [param seed] while the note plays: the set and its roots, the radar's clutter, how each
## picture drifts and the receiver's storms - never when anything happens, so the reading keeps its place. Public for a test.
func reseed(seed: int) -> void:
	_seed = seed
	if radar() != null:
		radar().reseed(seed)
	_moves = LetterFormat.moves_of(_spans, _seed)
	for i in _spans.size():
		(_spans[i] as Dictionary).erase("move")
		if not (_moves[i] as Dictionary).is_empty():
			(_spans[i] as Dictionary)["move"] = _moves[i]
	_build_receiver()
	_build_set(_labels, _seed)


## Load a note: [param source] (its text, its marks in it) and [param dispatch] (`{seed, pictures, clips, films, head}`, any
## missing: `head` the note's frontmatter, put on words that come without it); for a reading started mid-way its first words
## [param start] (normalized), [param near] the index they are about, [param since] how far into the reading it starts (seconds; 0
## when not known). Public for a test, which hands it one by hand.
func load_note(text: String, dispatch: Dictionary, start := PackedStringArray(), near := -1, since := 0.0) -> void:
	var source := whole(text, String(dispatch.get("head", "")))
	var seed := _seed_of(int(dispatch.get("seed", 0)), text)
	_seed = seed
	# The note read once: a seek starts the reading again part way and hands the same words over, and reading them (every
	# mark, every sentence's end, each glass's words) is a quarter of a second of this thread for a long note.
	var films: Dictionary = dispatch.get("films", {}) if dispatch.get("films") is Dictionary else {}
	var made: Dictionary = dispatch.get("sounds", {}) if dispatch.get("sounds") is Dictionary else {}
	var heard := source + "\n" + JSON.stringify(DispatchScript.lengths_of(films)) + JSON.stringify(made)
	var read := _parsed.is_empty() or heard != _parsed_of
	if films_part() != null:
		films_part().take(films)
	_take_sounds(made)
	if read:
		_parsed_of = heard
		_parsed = DispatchScript.parse(source, films, made)
		_est = PackedFloat32Array()
	_actions = _parsed["actions"]
	_index_kinds()
	if films_part() != null:
		films_part().index()
	if power() != null:
		power().index()
	_spans = _parsed["spans"]
	_moves = LetterFormat.moves_of(_spans, _seed)
	for i in _spans.size():
		(_spans[i] as Dictionary).erase("move")
		if not (_moves[i] as Dictionary).is_empty():
			(_spans[i] as Dictionary)["move"] = _moves[i]
	var spoken: PackedStringArray = _parsed["spoken"]
	_term = _parsed.get("terminal", TerminalProgram.config_of(""))
	if terminal() != null:
		terminal().configure(_term)
	_wants = wants_of(_parsed, source)
	_makes = makes_of(dispatch)
	if tablet() != null:
		tablet().begin(_parsed.get("tablet", {}), _parsed["spoken"], _parsed.get("heard", []), _seed)
	_clips = dispatch.get("clips", {}) if dispatch.get("clips") is Dictionary else {}
	_clip_tex = {}
	if radar() != null:
		radar().begin(_seed, float(_parsed.get("rings", DispatchScript.SCOPE_RINGS)))
	for a in _actions if read else []:
		var act: Dictionary = a
		match String(act["kind"]):
			"session":
				act["words"] = TerminalProgram.words_on(TerminalProgram.up(TerminalProgram.at(act["glass"], act["ops"], INF)),
					_term)
			"type":
				var after := TerminalProgram.typed(act["glass"], String(act["text"]), String(act["text"]).length())
				act["words"] = TerminalProgram.words_on(TerminalProgram.up(after), _term)
	# nothing placed yet, before the set is built: a set landing rebuilds what is placed, and the last note's times are
	# not this one's (a note with more actions than the last would read past them)
	spine().built_n = -1
	rests().begin(_actions)
	_t0 = rests().starts()
	_sp = rests().speeds()
	_chars = {}
	_labels = _parsed["phones"]
	_build_set(_labels, _seed)
	_load_pictures(dispatch.get("pictures", {}) if dispatch.get("pictures") is Dictionary else {})
	var from := TabletScript.find_run(spoken, start, near) if not start.is_empty() else -1
	var est := _estimate() if from > 0 else PackedFloat32Array()
	spine().begin(spoken, DispatchScript.sentence_ends(_parsed), from, est, since, bool(_parsed.get("dark", false)),
		not start.is_empty())
	attention().snap()


## Each spoken word's moment as a steady voice would say the note ([method DispatchScript.rehearsal]): where a reading
## started part way puts what came before it. A pass over every word, made once for the note loaded.
func _estimate() -> PackedFloat32Array:
	if _est.is_empty():
		for w in DispatchScript.rehearsal(_parsed):
			_est.append(float((w as Dictionary)["t0"]))
	return _est


## The pictures' files, decoded on a worker in the app and put up as they land (a picture not landed yet leaves its screen
## as it was); in a render and a test, here. The same files as are up, or on their way, are left as they are: a reading
## started again part way hands the same note over, and decoding thirty pictures is a second of a worker each time.
func _load_pictures(paths: Dictionary) -> void:
	var of := _pictures_of(paths)
	if of == _pic_of:
		return
	_pic_of = of
	if _pic_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_pic_task)
		_pic_task = -1
	_pictures = {}
	_decoded = {}
	if paths.is_empty():
		return
	if is_inside_tree() and (SpinePart.away_in_tests or not ShowFeed.render_waits()):
		_pic_task = WorkerThreadPool.add_task(_decode.bind(paths.duplicate()), false, "the dispatch desk's pictures")
		return
	_decode(paths)
	_land_pictures()


## What a set of picture files is: each one's key, its path and when it was last written (a picture painted again is another).
static func _pictures_of(paths: Dictionary) -> String:
	var out := PackedStringArray()
	for key in paths:
		out.append("%s=%s@%d" % [key, paths[key], FileAccess.get_modified_time(String(paths[key]))])
	return "\n".join(out)


func _decode(paths: Dictionary) -> void:
	var out := {}
	for key in paths:
		var img := Image.load_from_file(String(paths[key]))
		if img == null or img.is_empty():
			continue
		img.generate_mipmaps()
		out[String(key)] = img
	_decoded = out


func _land_pictures() -> void:
	for key in _decoded:
		_pictures[key] = ImageTexture.create_from_image(_decoded[key])
	_decoded = {}


## The voice's words so far, handed to the spine ([method SpinePart.take_words]), which makes the plan again where more came.
## Public for a test, which hands it words as a live reading would.
func take_words(words: Array) -> void:
	spine().take_words(words, false)


## What follows from where the acts fell ([method SpinePart.plan], each placed in its silence by [RestsPart], what has begun
## kept): the typed characters' moments, where the camera looks, the phones' and the mug's moves (their ways as the camera has
## them), and what is heard.
func planned() -> void:
	_t0 = rests().starts()
	_sp = rests().speeds()
	if terminal() != null:
		terminal().forget()
	if tablet() != null:
		tablet().forget()
	# each typed act's keys, its device's ([method Format.part_keys])
	_chars = part_keys(_chars)
	_build_receiver()
	if radar() != null:
		radar().build(_now, _overhead())
	if _set != null:
		spine().looks(_spot_of)
	if phones() != null:
		phones().build()
	_build_lifts()
	if _set != null:
		_build_sound()
		_bind_work()


## When action [param i] ends: its start and its length, at its speed.
func _end_of(i: int) -> float:
	return _t0[i] + float((_actions[i] as Dictionary)["len"]) / _sp[i]


## How long phone [param label]'s move from [param from] to [param to] (its desk slot [param slot]) begun at [param t0] takes (s):
## [param secs] as the script times it, or longer where its way is longer than that allows at the show audit's pace ([method
## ShowAudit.least_secs]). A phone at the ear or before the eye is held in the camera's frame, so its way is measured as the
## camera the plan turns to has it as the move begins and as it ends, and where it looked just before (the camera eases from
## there). As timed until the desk stands.
func _phone_secs(label: String, from: String, to: String, slot: int, t0: float, secs: float) -> float:
	var li := _labels.find(label)
	if _set == null or li < 0 or li >= _set.phones.size():
		return secs
	var least := 0.0
	for when in [t0 - 0.01, t0, t0 + secs]:
		least = maxf(least, _way_secs(attention().at(when), "phone|%d|%s|%s|%d" % [li, from, to, slot], func(cam: Transform3D) -> Callable:
			var home := _set.phone_home(li)
			var ear := held_in(_set, cam, ear_local())
			var read := held_in(_set, cam, read_local())
			var mid := _set.phone_box.get_center()
			var a := _where(from, home, ear, read, slot) * mid
			var b := _where(to, home, ear, read, slot) * mid
			# ...as the work carries it: straight up clear of the phones beside it in its row or on the desk before it goes
			# across, lifted no lower than that ([method Work._rise_among])
			var rise := Vector2(_phone_rise(from), _phone_rise(to))
			var lift := maxf(phones().lift(from, to), maxf(rise.x, rise.y) + Work.CLEAR_GAP)
			return func(u: float) -> Vector3: return Hands.carried(a, b, Vector3.ZERO, Vector3.ZERO, lift, u, 0, rise)))
	return maxf(secs, least)


## How high a phone rises straight up from [param place] before it goes across, as the work carries it (m): clear of the phones
## standing beside it in its row or lying open by it on the desk - a phone's height and the work's gap; none held in the air.
func _phone_rise(place: String) -> float:
	return _set.phone_box.size.y + Work.CLEAR_GAP if place in ["row", "desk"] else 0.0


## The least seconds a way takes at the show audit's pace ([method ShowAudit.least_secs]) with the camera at spot [param spot]
## ([method _attention]): [param way_of] makes the way for that camera (a point for each share of it, 0-1, eased as it is posed);
## worked out once a desk, by [param key] and the spot ([member _ways]).
func _way_secs(spot: Dictionary, key: String, way_of: Callable) -> float:
	var k := "%s|%s|%s" % [key, str(spot.get("aim")), str(spot.get("eye"))]
	if not _ways.has(k):
		var cam := Transform3D(Basis.looking_at((spot["aim"] as Vector3) - (spot["eye"] as Vector3), Vector3.UP), spot["eye"])
		_ways[k] = ShowAudit.least_secs(_way_rate(way_of.call(cam)), 1.0)
	return float(_ways[k])


## How fast way [param at] (a point for each share of it, 0-1) goes at its quickest, in meters for its whole time: over
## [constant WAY_STEPS] steps, so [method ShowAudit.least_secs] told it with no ease of its own gives the least time it takes.
static func _way_rate(at: Callable) -> float:
	var most := 0.0
	var last: Vector3 = at.call(0.0)
	for i in range(1, WAY_STEPS + 1):
		var p: Vector3 = at.call(float(i) / float(WAY_STEPS))
		most = maxf(most, p.distance_to(last) * float(WAY_STEPS))
		last = p
	return most


## The desk's own looks for act [param i] ([method SpinePart.looks]): the radar while a sound plays (a jet crosses it), the whole
## desk while the mug is lifted (it is seen to rise toward the chair and leave the picture past its lower edge).
func looks_for(i: int, _spot_at: Callable) -> Array:
	if _t0[i] == INF:
		return []
	match String((_actions[i] as Dictionary)["kind"]):
		"sound":
			return [{"t0": _t0[i], "t1": _end_of(i) + 1.5, "spot": _spot("radar")}]
		"lift":
			return [{"t0": _t0[i], "t1": _end_of(i), "spot": _spot("home")}]
	return []


## The next look the script holds, its words not heard yet (a live reading knows a sentence or so ahead), laid on [param looks] as
## settled: when it comes as soon as a placed one would be held for (the same thing within the attention's `same_bridge`, anything
## but the whole desk within the linger and `away_least`), the camera holds on until it is placed, rather than pull back to the
## whole desk for nothing.
func looks_settled(looks: Array) -> void:
	var ap := attention()
	if looks.is_empty() or ap == null:
		return
	var last: Dictionary = looks.back()
	var li := int(last.get("i", -1))
	var nk := _next_look(li) if li >= 0 else -1
	if nk >= 0 and _t0[nk] == INF and float(last["t1"]) < INF:
		var key := _look_key(_actions[nk])
		var comes := spine().said_by(int((_actions[nk] as Dictionary)["after"]))
		var same := key == _look_key(_actions[li]) and not key.is_empty()
		var soon := comes - float(last["t1"]) <= (float(ap.setting("same_bridge")) if same
			else float(last.get("linger", ap.setting("home_after"))) + float(ap.setting("away_least")))
		if soon and key != "home" and not bool(last.get("leaves", false)):
			last["t1"] = INF


## The chair's eye: what it turns to and when ([AttentionPart], its definition's).
## Where the thing playing [param role] stands on the desk, as a part asks to be heard from it ([method Format.where]): a phone
## (`phone LABEL`) at its home in its row, anything else at its place on the desk.
func stands_at(role: String) -> Vector3:
	if _set == null:
		return Vector3.ZERO
	if role.begins_with("phone "):
		var li := _labels.find(role.trim_prefix("phone "))
		return _set.phone_home(li).origin if li >= 0 else Vector3.ZERO
	return _set.desk_at(role)


## Whether a picture over the whole frame covers it now: its words are captioned ([method SpinePart.captioned]).
func covered() -> bool:
	return LetterFormat.cover_of(_plate.layers) >= 0.5


func spine() -> SpinePart:
	return part(SpinePart) as SpinePart


func rests() -> RestsPart:
	return part(RestsPart) as RestsPart


func phones() -> PhonesPart:
	return part(PhonesPart) as PhonesPart


func tablet() -> TabletPart:
	return part(TabletPart) as TabletPart


## How long the camera takes to reach the tablet picked up by act [param k], from what it looked at before ([method
## CameraFollow.arrival]): the tablet's `arrival` ([method TabletPart.answer]).
func _tablet_arrival(k: int) -> float:
	var was := attention().at(_t0[k] - 0.01)
	var to := _spot("tablet")
	return attention().follow().arrival(CameraFollow.apart(was["eye"], was["aim"], to["aim"]))


func power() -> PowerPart:
	return part(PowerPart) as PowerPart


func films_part() -> FilmsPart:
	return part(FilmsPart) as FilmsPart


func receiver() -> ReceiverPart:
	return part(ReceiverPart) as ReceiverPart


func terminal() -> TerminalPart:
	return part(TerminalPart) as TerminalPart


func clock() -> ClockPart:
	return part(ClockPart) as ClockPart


func radar() -> RadarPart:
	return part(RadarPart) as RadarPart


## The acts as placed ([method Format.act_plan]): the script's actions, each's start and speed, each typed one's keys, what has
## begun and the show's time.
func acts_planned() -> Dictionary:
	return {"acts": _actions, "t0": _t0, "sp": _sp, "chars": _chars, "begun": rests().held() if rests() != null else {},
		"now": _now}


## What crosses over the desk as it is heard, for the radar ([method RadarPart.build]): each jet, nearest
## [constant DispatchSounds.JET_CLOSEST] into it.
func _overhead() -> Array:
	var out: Array = []
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		if String(a["kind"]) == "sound" and String(a.get("sound", "")) == "jet" and not a.has("made") and _t0[i] < INF:
			out.append({"t0": _t0[i], "t1": _end_of(i), "closest": DispatchSounds.JET_CLOSEST})
	return out


func attention() -> AttentionPart:
	return part(AttentionPart) as AttentionPart


## The next action after [param i] that turns the camera ([method _look_key]), in the script's order: -1 for none.
func _next_look(i: int) -> int:
	for k in range(i + 1, _actions.size()):
		var b: Dictionary = _actions[k]
		if not bool(b.get("dark", false)) and not _look_key(b).is_empty():
			return k
	return -1


## What action [param a] turns the camera to (a key of [member DispatchSet.spots], "phone" for a phone's own), "" for
## nothing - as the looks have it ([method SpinePart.looks]).
static func _look_key(a: Dictionary) -> String:
	match String(a["kind"]):
		"session", "type", "strike", "sleep", "bell":
			return "terminal"
		"ping", "sound", "gain":
			return "radar"
		"moving":
			return "" if bool(a.get("passing", false)) else "radar"
		"static", "receiver":
			return "" if bool(a.get(DispatchScript.UNWATCHED, false)) else "receiver"
		"print":
			return "printer"
		"switch":
			return "switch"
		"look":
			return String(a["at"])
		"picture", "live", "off":
			return "" if bool(a.get(DispatchScript.UNWATCHED, false)) else String(a.get("screen", ""))
		"call", "ring":
			return "phone"
		"hang_up":
			return "phones"
		"text", "reply", "lift", "lamp", "power":
			return "home"
		"play":
			return "" if bool(a.get(DispatchScript.UNWATCHED, false)) else String(a["screen"])
		"fade":
			return "clock" if not bool(a["to"]) and int(a.get("clock", -1)) >= 0 else ""
		"tablet":
			return "tablet" if bool(a["up"]) else ""
	return ""


## Where the eye looks for [param key] ([method Format.part_looks]): a phone (`phone LABEL`) close in its row with the lens
## [param fov] wide, else the desk's spot by that key; [param fov] below 0: {} for a key the desk has no spot of.
func _spot_of(key: String, fov: float) -> Dictionary:
	if key.begins_with("phone "):
		return _phone_spot(key.trim_prefix("phone "), fov)
	if fov < 0.0 and (_set == null or not _set.spots.has(key)):
		return {}
	return _spot(key)


func _spot(key: String) -> Dictionary:
	return _set.spots.get(key, _set.spots["home"])


## A spot close on phone [param label] in its row, the lens [param fov] wide; on its lid's little screen for a text.
func _phone_spot(label: String, fov: float, lid := false) -> Dictionary:
	var i := _labels.find(label)
	if i < 0:
		return _spot("phones")
	var home := _set.phone_home(i)
	var aim := home.origin + Vector3(0, DispatchSet.PHONE.y, 0.02 if lid else 0.0)
	var eye := DispatchSet.EYE + (aim - DispatchSet.EYE).normalized() * (0.30 if lid else 0.18)
	return {"aim": aim, "eye": eye, "fov": fov}


## What is heard and when ([DispatchSounds]): each `{t, t1?, what | kind, at, ...}`, by time.
func _build_sound() -> void:
	_hand_clock()
	var out: Array = []
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		var t := _t0[i]
		if t == INF:
			continue
		var e := _end_of(i)
		match String(a["kind"]):
			"sound":
				# a sound made from its words plays as made; else the jet the desk knows
				if a.has("made"):
					out.append({"t": t, "t1": e, "kind": "clip", "key": String(a["made"]),
						"gain": db_to_linear(float(_clip_levels.get(String(a["made"]), 0.0)))})
				elif String(a["sound"]) == "jet":
					out.append({"t": t, "t1": e, "kind": "jet"})
			"lift":
				out.append({"t": t + 0.1, "what": "lift", "at": _set.desk_at("mug")})
				out.append({"t": _lift_end(i) - 0.05, "what": "thud", "at": _set.desk_at("mug")})
	# what each of the desk's parts is heard doing
	out.append_array(part_sounds())
	# what goes on from one moment to another heard from where it stands
	for x in out:
		if (x as Dictionary).has("kind") and x.has("at") and not x.has("ears"):
			x["ears"] = DispatchSounds.ears_of(x["at"])
		# a beep as long as the desk's bell rings
		if String(x.get("kind", "")) == "bell" and not x.has("t1"):
			x["t1"] = float(x["t"]) + DispatchSounds.BELL_LEN
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	_sound_plan = out
	_sound_rev += 1


## The desk's sound plan, and its revision ([DispatchSounds]).
func sound_plan() -> Array:
	return _sound_plan


func sound_rev() -> int:
	return _sound_rev


# --- the power, the environment, the films ----------------------------------------------------------------------------

## Each Environment element's share of itself at [param t]: its place in the block's `elements` -> 0 to 1 (-1 the hollow's own
## shaft, where the block chooses no shafts and a mark names them), as each `environment:` mark switched it, eased over its
## seconds; before the first mark that names it, the other way. An element no mark names is not in it (whole).
func env_levels(t: float) -> Dictionary:
	var out := {}
	for i in _of_kind.get("environment", PackedInt32Array()):
		var a: Dictionary = _actions[i]
		var begun := _t0[i] < INF and _t0[i] <= t
		var u := clampf((t - _t0[i]) / maxf(float(a["secs"]), 1e-3), 0.0, 1.0) if begun else 0.0
		for name in (a["set"] as Dictionary):
			var to := 1.0 if bool((a["set"] as Dictionary)[name]) else 0.0
			for e in _env_named(String(name)):
				if not out.has(e):
					out[e] = 1.0 - to
				if begun:
					out[e] = lerpf(float(out[e]), to, u)
	return out


## The elements [param name] names in what is round the desk ([method Surroundings.named]); `shafts` with none chosen, the
## hollow's own (-1).
func _env_named(name: String) -> Array:
	var out := Array(Surroundings.named(_surround, name))
	if out.is_empty() and name.strip_edges().to_lower() == "shafts" and not Surroundings.has_shafts(_surround):
		out.append(-1)
	return out


## The sounds made for the script's `sound:` marks ([param made]: key -> {wav, secs, tail}, [method SoundEffects.made_in]): each
## file's frames read on a worker ([method SoundEffects.frames_of]) and handed to the desk's sound once read ([method
## _land_sounds]); one already read from the same file is kept.
func _take_sounds(made: Dictionary) -> void:
	_clip_levels = {}
	for key in made:
		_clip_levels[key] = float((made[key] as Dictionary).get("level", 0.0))
		var wav := String((made[key] as Dictionary).get("wav", ""))
		var stamp := "%s@%d" % [wav, FileAccess.get_modified_time(wav)]
		if wav.is_empty() or String(_clip_wavs.get(key, "")) == stamp \
			or (_clip_jobs.has(key) and String(_clip_jobs[key]["wav"]) == stamp):
			continue
		var box := [PackedVector2Array()]
		_clip_jobs[key] = {"box": box, "wav": stamp, "task": WorkerThreadPool.add_task(func() -> void: box[0] = SoundEffects.frames_of(wav))}


## The made sounds whose frames are read, handed to the desk's sound (a new map each time, never one changed under its feet).
func _land_sounds() -> void:
	if _clip_jobs.is_empty() or _sounds == null:
		return
	var clips := _sounds.clips.duplicate()
	for key in _clip_jobs.keys():
		var job: Dictionary = _clip_jobs[key]
		if not WorkerThreadPool.is_task_completed(int(job["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
		clips[key] = (job["box"] as Array)[0]
		_clip_wavs[key] = job["wav"]
		_clip_jobs.erase(key)
	_sounds.clips = clips


## The `environment` actions, in order (the power's and the films' are their parts').
func _index_kinds() -> void:
	var env := PackedInt32Array()
	for i in _actions.size():
		if String((_actions[i] as Dictionary)["kind"]) == "environment":
			env.append(i)
	_of_kind = {"environment": env}


## The terminal's glass: a film on it ([param film]) shows in place of its program; else its program's face, as lit as the desk
## has power.
func _pose_terminal(film: Dictionary) -> void:
	var m: ShaderMaterial = _mats.get("terminal")
	if m == null:
		return
	if not film.is_empty():
		films_part().show_film(m, film, _now)
		return
	m.set_shader_parameter("has_face", true)
	m.set_shader_parameter("face", terminal().texture() if terminal() != null else null)
	m.set_shader_parameter("mono", 0.0)
	m.set_shader_parameter("snow", 0.0)
	m.set_shader_parameter("power", _glass_power)
	m.set_shader_parameter("rising", _glass_rising)


## Everything on the desk that runs on the grid at the power it has ([method PropRig.set_power]): its lights and its glowing
## parts, the radar's and the oscilloscope's glass, the receiver's dial lamp. What runs on its batteries ([constant BATTERY]) and
## a screen a film plays on ([param on_glass] the terminal's) stay lit.
func _pose_power(on_glass: Dictionary) -> void:
	for k in _set.rigs:
		if String(k) in BATTERY:
			continue
		var p := _power_now
		if String(k) == "terminal":
			p = maxf(p, float(on_glass.get("power", 0.0)))
		elif films_part() != null and films_part().now().has(String(k)):
			p = maxf(p, float((films_part().now()[String(k)] as Dictionary)["power"]))
		(_set.rigs[k] as PropRig).set_power(p)
	for card in [_set.dial, _set.meter]:
		if card != null and (card as MeshInstance3D).material_override is StandardMaterial3D:
			((card as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = DispatchSet.DIAL_GLOW * _power_now


# --- what a hand carries -----------------------------------------------------------------------------------------------

## What a hand carries on the desk, moved by the one act engine ([Work]): the phones, the mug and the tablet, each a thing of its
## own, carried by the plan's moves as acts placed at their times ([method Work.place_runs]). A phone goes up to the ear or before
## the eye - places that move with the camera ([member Work.places], [method held_in]: drawn in toward the eye clear of the desk)
## - onto the desk, where it rests open, and home to its row; ringing or texted, it buzzes where it stands (the phones' own acts,
##   [method PhonesPart.work_acts]).
## The mug is drunk from (Work's `drink`: up to the mouth under the eye and back to its ring); the tablet is slid out from under
## what it lies tucked under ([method tablet_drawn]) and carried to the hand, and back. How high each is lifted over the desk is
## the desk's to say, by its things' outlines ([method mug_lift], [method tablet_route], [method PhonesPart.lift]). Built as the
## desk stands; bound again only where the moves themselves change, else told their times.
func _build_work() -> void:
	_work = Work.new()
	_work.set_root = _set.root
	_work.seed = _seed
	_work_things = {}
	for ph in _set.phones:
		_take_into_work("phone " + String((ph as Dictionary)["label"]), (ph as Dictionary)["rig"], (ph as Dictionary)["node"])
	# (the mug stands in a node of its own, its rig under it; the tablet is its rig's)
	if _set.mug != null and _set.rigs.get("mug") is PropRig:
		_take_into_work("mug", _set.rigs["mug"], _set.mug)
	if _set.tablet != null and _set.rigs.get("tablet") is PropRig:
		_take_into_work("tablet", _set.rigs["tablet"], _set.tablet)
	var places := {
		"ear": func(_t: float) -> Transform3D: return _in_set(held_in(_set, _cam.global_transform, ear_local())),
		"read": func(_t: float) -> Transform3D: return _in_set(held_in(_set, _cam.global_transform, read_local())),
		"tablet": func(_t: float) -> Transform3D: return _in_set(_set.tablet_held_xf()),
		"tablet drawn": func(_t: float) -> Transform3D: return _in_set(_tablet_drawn),
	}
	for k in _set.phones.size():
		var slot: int = k
		places["desk %d" % k] = func(_t: float) -> Transform3D: return _in_set(_set.held_xf(slot))
	_work.places = places
	_work.build({"acts": [], "notes": []}, 0)
	_acts_key = ""


## [param name]'s thing taken into the work, standing as [param node] (its rig [param rig]'s node, or one holding it): what it is
## and its meshes, its parts left to its rig (a phone's lid).
func _take_into_work(name: String, rig: PropRig, node: Node3D) -> void:
	if rig == null or node == null:
		return
	var b := rig.built
	_work_things[name] = _work.things.size()
	_work.take({"name": name}, {"size": b.get("size", AABB()), "meshes": b.get("meshes", []), "works": [], "wicks": []}, node)


## A transform in the world ([param xf]) in the desk's own space, where the work places what it moves.
func _in_set(xf: Transform3D) -> Transform3D:
	return (_set.root.global_transform.affine_inverse() if _set.root.is_inside_tree() else Transform3D.IDENTITY) * xf


## The plan's moves made the work's acts, each placed at its time ([method _build_phones], [method _build_lifts], the tablet's
## actions).
func _bind_work() -> void:
	if _work == null or _set == null:
		return
	var acts: Array = []
	var out: Array = []
	var add := func(name: String, tracks: Array, t0: float, t1: float) -> void:
		if t0 == INF or not (t1 > t0):
			return
		out.append({"i": acts.size(), "t0": t0, "t1": t1})
		acts.append({"name": name, "tracks": tracks})
	# what the desk's parts have a hand carry (the phones' moves, their buzzing)
	for x in part_work(func(name: String) -> int: return int(_work_things.get(name, -1))):
		add.call(String(x["name"]), x["tracks"], float(x["t0"]), float(x["t1"]))
	# the mug, drunk from along its own way ([method _drunk])
	var mug := int(_work_things.get("mug", -1))
	var paths := {}
	for i in _actions.size():
		if mug < 0 or String((_actions[i] as Dictionary)["kind"]) != "lift" or _t0[i] == INF:
			continue
		var at: int = i
		paths["lift %d" % i] = func(u: float, t: float) -> Transform3D: return _drunk(at, u, t)
		add.call("lift %d" % i, [{"_ch": "t%d:pose" % mug, "_ti": mug, "law": "follow", "path": "lift %d" % i}], _t0[i],
			_t0[i] + _drink_secs(i))
	_work.paths = paths
	# the tablet, slid out from under what it lies tucked under and carried to the hand, and back
	var tab := int(_work_things.get("tablet", -1))
	var slid := tab >= 0 and not _tablet_drawn.origin.is_equal_approx(_set.tablet_home.origin)
	var by := (_in_set(_tablet_drawn).origin - _in_set(_set.tablet_home).origin) * 100.0 if tab >= 0 else Vector3.ZERO
	var lift := maxf(_tablet_route.y - _tablet_drawn.origin.y, 0.0) * 100.0
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		if tab < 0 or String(a["kind"]) != "tablet" or _t0[i] == INF:
			continue
		var secs := tablet().time_of(i)
		var sf := clampf(_tablet_secs.x / secs, 0.0, 0.9) if slid else 0.0
		var ch := "t%d:pose" % tab
		var tracks: Array = []
		if bool(a["up"]):
			if slid:
				tracks.append({"_ch": ch, "_ti": tab, "law": "path", "keys": [{"at": 0.0}, {"at": sf, "by": by}]})
			tracks.append({"_ch": ch, "_ti": tab, "law": "carry", "between": Vector2(sf, 1.0), "by": Vector3.ZERO, "lift": lift,
				"place": "tablet"})
		elif slid:
			tracks.append({"_ch": ch, "_ti": tab, "law": "carry", "between": Vector2(0.0, 1.0 - sf), "by": Vector3.ZERO,
				"lift": lift, "place": "tablet drawn", "rests": true})
			tracks.append({"_ch": ch, "_ti": tab, "law": "path", "keys": [{"at": 1.0 - sf}, {"at": 1.0, "by": -by}]})
		else:
			tracks.append({"_ch": ch, "_ti": tab, "law": "carry", "between": Vector2(0.0, 1.0), "by": Vector3.ZERO, "lift": lift})
		add.call("tablet %d" % i, tracks, _t0[i], _t0[i] + secs)
	var key := str(acts)
	if key != _acts_key:
		_acts_key = key
		_work.rebind({"acts": acts, "notes": []}, 0)
	_work.place_runs(out, _now)


## The mug drunk from by action [param i], [param u] of the way through it, at show time [param t] (the desk's space): lifted
## gently upright out of its ring and carried on an arc to the mouth ([method mug_way]: only as high as clears what stands under
## it), coming up to it from below, just under the eye wherever it is now (it leans and breathes) and out of the picture past its
## lower edge; held there for the sip, and set back down in its ring the same way - each way as long as the plan times it ([method
## _build_lifts]); never tipping, swaying as the hand holding it does ([constant MUG_SWAY]).
func _drunk(i: int, u: float, t: float) -> Transform3D:
	var ways: Vector2 = _lifts.get(i, Vector2(DispatchScript.LIFT_UP, DispatchScript.LIFT_DOWN) / _sp[i])
	var hold := DispatchScript.LIFT_HOLD / _sp[i]
	var e := u * _drink_secs(i)
	var k := 1.0
	if e < ways.x:
		k = Hands.smooth(e / ways.x)
	elif e >= ways.x + hold:
		k = 1.0 - Hands.smooth((e - ways.x - hold) / ways.y)
	var home := _set.mug_home
	var xf := Transform3D(home.basis, mug_way(_set, home.origin, _cam.global_transform * MUG_MOUTH, k))
	xf = Gesture.held_of("mug", _seed, t, xf * Vector3(0.0, _set.mug_tall() * 0.5, 0.0), MUG_SWAY.x * k, MUG_SWAY.y * k) * xf
	return _in_set(xf)


## How long the mug lifted by action [param i] is drunk from (s): its way up, its hold at the mouth and its way down ([member
## _lifts]).
func _drink_secs(i: int) -> float:
	var ways: Vector2 = _lifts.get(i, Vector2(DispatchScript.LIFT_UP, DispatchScript.LIFT_DOWN) / _sp[i])
	return ways.x + DispatchScript.LIFT_HOLD / _sp[i] + ways.y


## The work told where the eye is and posed at [param t]: what a hand carries, where its acts have it.
func _tick_work(t: float) -> void:
	if _work == null:
		return
	_work.eye = _in_set(_cam.global_transform)
	_work.eye_fov = _cam.fov
	_work.tick(t)


# --- the desk at a moment ---------------------------------------------------------------------------------------------

## Everything on the desk at [param t]: the phones, the terminal, the radar, the receiver, the printer, the screens, the
## switch, the mug, the roots. What a thing's parts do is its make's: each is fed what the script has it at now ([member _feeds],
## by thing: the receiver's signal, the radar's gain, the switch's side, the lamp's light...) and its rig poses it
## ([method DispatchSet.pose]).
func _pose(t: float) -> void:
	_feeds = part_feeds(t)
	_power_now = power().power_at(t) if power() != null else 1.0
	_glass_power = power().power_at(t, false) if power() != null else 1.0
	_glass_rising = power().rising(t) if power() != null else false
	if films_part() != null:
		films_part().tick(t, _dt, DispatchScript.FILM_SCREENS, feed.paused())
	var film_now: Dictionary = films_part().now() if films_part() != null else {}
	_pose_phones(t)
	if terminal() != null:
		terminal().show(terminal().terminal_at(t))
	var on_glass: Dictionary = film_now.get("terminal", {})
	_pose_terminal(on_glass)
	if radar() != null:
		radar().show(radar().radar_at(t))
	var st := receiver().storm_at(t) if receiver() != null else {}
	var voice := float(st.get("voice", 0.0))
	# the scope, the receiver's own output; the SDR screen, its rows made as show time passes them
	if receiver() != null:
		receiver().tick(t, _heard, _power_now, _sounds.receiver_share if _sounds != null else 1.0, ShowFeed.render_waits(),
			_set.spectrum_screen != null)
	# what the receiver hears: the storm, swelling in a word said over it, never quite still
	_feeds["receiver"] = {"signal": clampf(0.08 + float(st.get("level", 0.0)) * 0.85 + voice * 0.45 + 0.03 * sin(t * 1.3), 0.0,
		1.0) * _power_now}
	# what the screen throws on the desk: as much as its glass is lit, never a whole screen's worth for a cursor alone; a film's
	# picture, a screenful
	_feeds["terminal"] = {"lit": maxf(TerminalProgram.lit_share(terminal().terminal_at(t) if terminal() != null
		else {"asleep": true}) * _power_now, 0.6
		* float(on_glass.get("power", 0.0)))}
	_pose_printer(t)
	_pose_screens(t)
	_pose_clock(t)
	_pose_tablet(t)
	_pose_mug(t)
	# the lamp as lit as its light is chosen and the grid lets it
	if _feeds.has("lamp"):
		_feeds["lamp"]["lit"] = float(_feeds["lamp"]["lit"]) * _lamp_share * _power_now
	_pose_power(on_glass)
	_set.pose(t, _feeds)
	_roots.grow(t)
	var levels := env_levels(t)
	if _crack != null:
		_crack.light_energy = _crack_energy * float(levels.get(-1, 1.0))
	if films_part() != null:
		films_part().hear(feed.paused())


## Each phone at [param t]: where it is (its row, rising to the ear, at the ear, laid open on the desk, back to the row - the
## work's, [method _bind_work]), its lid, and what its screens show - its little screen lit by a ring or a text. The pool of lit
## faces goes first to the phone in hand, then those on the desk, then one ringing or texting.
func _pose_phones(t: float) -> void:
	_tick_work(t)
	var lit: Array = []                   # [phone index, which screen, state]
	for i in _set.phones.size():
		var ph: Dictionary = _set.phones[i]
		var label := String(ph["label"])
		var st := phones().screens_at(label, t) if phones() != null else {"open": 0.0, "held": false, "screens": []}
		for sc in st["screens"]:
			lit.append([i, String((sc as Array)[0]), (sc as Array)[1]])
		(ph["rig"] as PropRig).pose(t, {"open": float(st["open"])})
		_held_now["phone " + label] = bool(st["held"])
	var used := {}
	var k := 0
	lit.sort_custom(func(x: Array, y: Array) -> bool: return _rank(String(x[2]["mode"])) < _rank(String(y[2]["mode"])))
	for l in lit:
		if k >= PhonesPart.FACES:
			break
		phones().show_face(k, l[2])
		var m: ShaderMaterial = _mats["%s %d" % [String(l[1]), int(l[0])]]
		m.set_shader_parameter("has_face", true)
		m.set_shader_parameter("face", phones().face_texture(k))
		m.set_shader_parameter("power", 1.0)
		used["%s %d" % [String(l[1]), int(l[0])]] = true
		k += 1
	for i in _set.phones.size():
		for which in ["inner", "outer"]:
			var name := "%s %d" % [which, i]
			if not used.has(name):
				var m: ShaderMaterial = _mats[name]
				m.set_shader_parameter("has_face", false)
				m.set_shader_parameter("power", 0.0)


static func _rank(mode: String) -> int:
	return {"call": 0, "calling": 0, "dial": 0, "read": 0, "hold": 1, "ring": 2, "text": 2}.get(mode, 3)


## A phone at the ear and a phone held up to be read, in the camera's frame ([constant EAR], [constant READ]).
static func ear_local() -> Transform3D:
	return Transform3D(Basis.from_euler(EAR_TURN * (PI / 180.0)), EAR)


static func read_local() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(READ_LEAN)), READ)


## A phone held at [param local] in the camera's frame ([constant EAR], [constant READ]), the camera at [param cam_xf], over
## [param set]'s desk: as far out as it is held where that keeps [constant HELD_GAP] clear of the desk and its things ([method
## DispatchSet.held_clear]), else the farthest out along its line from the eye that does, down to [constant HELD_NEAREST] of the
## way; where none does, as it is held. Public for a test.
static func held_in(set: DispatchSet, cam_xf: Transform3D, local: Transform3D) -> Transform3D:
	var full := cam_xf * local
	if set.phone_box.size == Vector3.ZERO or set.held_clear(set.phone_box, full, HELD_GAP):
		return full
	var lo := HELD_NEAREST
	var hi := 1.0
	if not set.held_clear(set.phone_box, cam_xf * Transform3D(local.basis, local.origin * lo), HELD_GAP):
		return full
	for i in 8:
		var mid := (lo + hi) * 0.5
		if set.held_clear(set.phone_box, cam_xf * Transform3D(local.basis, local.origin * mid), HELD_GAP):
			lo = mid
		else:
			hi = mid
	return cam_xf * Transform3D(local.basis, local.origin * lo)


## Where a phone is in [param place] ("row", "ear" - [param ear], in the world - "read", held up before the eye
## ([param held]), or "desk", its [param slot]).
func _where(place: String, home: Transform3D, ear: Transform3D, held: Transform3D, slot: int) -> Transform3D:
	match place:
		"read":
			return held
		"ear":
			return ear
		"desk":
			return _set.held_xf(maxi(slot, 0))
	return home


## A thing carried from [param a] to [param b], [param u] of the way (0-1), as a hand carries it past what stands in its way:
## straight up out of where it stood until it is as high as [param by] (over what stands under its way), across no lower, and
## straight down into where it goes - each end that is below that height; the rest of the way smoothly, a hand's. Across, it
## bends toward [param by] (x, z): half way between the two, it goes straight.
static func _carry(a: Transform3D, b: Transform3D, u: float, by: Vector3) -> Transform3D:
	var over := by.y
	var up := CARRY_RISE if a.origin.y < over else 0.0
	var down := CARRY_RISE if b.origin.y < over else 0.0
	var h := Hands.smooth(clampf((u - up) / maxf(1.0 - up - down, 1e-3), 0.0, 1.0))
	var o := a.origin * ((1.0 - h) * (1.0 - h)) + by * (2.0 * h * (1.0 - h)) + b.origin * (h * h)
	var floor_y := over
	if u < up:
		floor_y = lerpf(a.origin.y, over, Hands.smooth(u / up))
	elif u > 1.0 - down:
		floor_y = lerpf(over, b.origin.y, Hands.smooth((u - (1.0 - down)) / down))
	o.y = maxf(lerpf(a.origin.y, b.origin.y, Hands.smooth(u)), floor_y)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), h)
	return Transform3D(Basis(q), o)


## The note as written: [param body], with frontmatter [param head] on it where it has none of its own (a synced note's
## words are read without it, and the desk reads its `desk:` and `terminal:` blocks from it).
static func whole(body: String, head: String) -> String:
	if head.strip_edges().is_empty() or FrontMatter.split(body).has:
		return body
	return "---\n%s\n---\n%s" % [head, body]


## What this format shows as pictures ([method Format.pictures_of], the note's Pictures card): every picture the script
## puts on a screen, over the frame or on a tablet's page, each painted as a whole screen's - a `live:` screen is this desk,
## never painted - and each clip a screen plays (`clip`, its file's name: imported, never painted).
static func pictures_in(body: String) -> Array:
	var out := Manuscript.images(DispatchScript.pictures_only(body))
	var seen := {}
	for m in DispatchScript._rx("(?m)"
		+ DispatchScript.VIDEO.trim_prefix("^").trim_suffix("$")).search_all(Manuscript.strip_frontmatter(body)):
		var prompt := m.get_string(3).strip_edges()
		var key := Manuscript.image_key(prompt)
		if not seen.has(key):
			seen[key] = true
			out.append({"kind": "image", "key": key, "prompt": prompt, "placement": "screen",
				"clip": m.get_string(2).strip_edges()})
	return out


## Where the receiver is open made again ([ReceiverPart]): for the desk's number, each word's moments as the reading has them.
func _build_receiver() -> void:
	if receiver() != null:
		receiver().build(_seed, spine().follower, spine().spoken_n)


## The printer at [param t] as its [PrinterPart] says: its head fed where it is across, the set's paper fed as far as it came
## out ([method DispatchSet.feed_paper]: its creases and its fold onto the heap go with it).
func _pose_printer(t: float) -> void:
	var pp := part(PrinterPart) as PrinterPart
	if pp == null:
		return
	var st := pp.state_at(t)
	var line := DispatchSet.SHEET.y / float(PrinterPart.PAPER_FOLD)
	var fed := _set.feed_paper((float((st["lines"] as PackedStringArray).size()) + float(st["feed"])) * line)
	pp.show(st, fed / line)
	_feeds["printer"] = {"head": float(st["head"])}


## The three screens at [param t]: each the last picture pinned to it (or this desk, live), or dark after an `off`; the feed
## snowy with nothing on it; each fed how brightly its picture lights the desk (`glow`).
func _pose_screens(t: float) -> void:
	var live := false
	for k in _set.screens:
		var key := String(k)
		var film: Dictionary = films_part().now().get(key, {}) if films_part() != null else {}
		if not film.is_empty() and _mats.has(key):
			films_part().show_film(_mats[key] as ShaderMaterial, film, _now)
			_feeds[key] = {"glow": 0.35 * float(film["power"])}
			continue
		var on_it: Dictionary = part(ScreensPart).call("shown_at", key, t) if part(ScreensPart) != null \
			else {"shown": "", "since": INF}
		var shown := String(on_it["shown"])
		var since := float(on_it["since"])
		if not _mats.has(key):
			continue
		var m: ShaderMaterial = _mats[key]
		var power := 1.0
		var tex: Texture2D = null
		var snowing := false
		if shown == "live":
			tex = _live_vp.get_texture()
			live = true
		elif shown.begins_with("clip:"):
			tex = _clip_frame(shown.substr(5), since)
			snowing = tex == null
		elif not shown.is_empty():
			tex = _pictures.get(shown)
		if since < 0.0:
			power = clampf(1.0 + since / 0.5, 0.0, 1.0)
		elif since < INF:
			power = clampf(since / 0.35, 0.0, 1.0)
		# which way its glass is going: the grid's, while the grid is not whole, else its own
		m.set_shader_parameter("rising", _glass_rising if _glass_power < 1.0 else (since >= 0.0 and since < 0.35))
		if snowing:
			# a clip not imported yet: the screen's static, never a still where a moving picture belongs
			m.set_shader_parameter("snow", 0.85)
			m.set_shader_parameter("has_face", false)
			m.set_shader_parameter("power", power * _glass_power)
			m.set_shader_parameter("frame", floor(t * 24.0))
			_feeds[key] = {"glow": (0.3 + 0.025 * sin(t * 17.0) * sin(t * 5.3)) * power}
			continue
		if key != "feed":
			m.set_shader_parameter("snow", 0.06 if tex != null and shown.begins_with("clip:") else 0.0)
			m.set_shader_parameter("frame", floor(t * 24.0))
		if key == "feed" and tex == null:
			m.set_shader_parameter("snow", 0.85)
			m.set_shader_parameter("has_face", false)
			m.set_shader_parameter("power", _glass_power)
			m.set_shader_parameter("brightness", 0.5)
			m.set_shader_parameter("frame", floor(t * 24.0))
			_feeds[key] = {"glow": 0.32 + 0.03 * sin(t * 17.0) * sin(t * 5.3)}
			continue
		if key == "feed":
			m.set_shader_parameter("snow", _feed_static)
			m.set_shader_parameter("brightness", 1.4)
			m.set_shader_parameter("frame", floor(t * 24.0))
		m.set_shader_parameter("has_face", tex != null)
		if tex != null:
			m.set_shader_parameter("face", tex)
		m.set_shader_parameter("power", (power if (tex != null or since < 0.0) else 0.0) * _glass_power)
		_feeds[key] = {"glow": 0.35 * power if tex != null else 0.0}
	_live_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	if live and _live_cam != null:
		_place_live()


## The camera behind the chair where the Camera card's Cameras stand it ([constant Cameras.REGISTRY] `behind`), looking at
## [constant LIVE_AIM]: a change there is seen on its next frame.
func _place_live() -> void:
	var e := Cameras.entry_of(Cameras.sanitize(feed.cameras if feed != null else [], true, "dispatch"), "behind")
	_live_cam.fov = Cameras.value(e, "lens")
	var eye := Vector3(Cameras.value(e, "side"), Cameras.value(e, "height"), Cameras.value(e, "back")) * 0.01
	_live_cam.look_at_from_position(eye, LIVE_AIM, Vector3.UP)


## Whether the mug is held at [param t]: drunk from (the work's `drink`, [method _bind_work]: lifted out of its ring only as high
## as clears what stands under it, [method mug_lift], up to the mouth under the eye and out of the picture past its lower edge,
## held for the sip, back in its ring - each way as long as the script times it, or longer where the show audit's pace asks it,
## [method _build_lifts]).
func _pose_mug(t: float) -> void:
	_held_now["mug"] = false
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		if String(a["kind"]) == "lift" and _t0[i] <= t and _t0[i] < INF and t <= _lift_end(i):
			_held_now["mug"] = true


## When the mug lifted by action [param i] is back in its ring.
func _lift_end(i: int) -> float:
	return _t0[i] + _drink_secs(i)


## How long each lift's way up to the mouth and back down takes ([member _lifts]): as the script times it, or longer where the
## mug's way is longer than that allows at the show audit's pace ([method ShowAudit.least_secs]) - the mouth under the eye as the
## camera the plan turns to has it as the lift begins and at the mouth. As timed until the desk stands.
func _build_lifts() -> void:
	_lifts = {}
	if _set == null:
		return
	for i in _actions.size():
		if String((_actions[i] as Dictionary)["kind"]) != "lift" or _t0[i] == INF:
			continue
		var up := DispatchScript.LIFT_UP / _sp[i]
		var least := 0.0
		for when in [_t0[i] - 0.01, _t0[i], _t0[i] + up]:
			least = maxf(least, _way_secs(attention().at(when), "mug", func(cam: Transform3D) -> Callable:
				var home := _set.mug_home.origin
				var mouth := cam * MUG_MOUTH
				var lift := mug_lift(_set, home, mouth)
				var mid := Vector3(0.0, _set.mug_tall() * 0.5, 0.0)
				return func(u: float) -> Vector3: return _mug_at(home, mouth, lift, Hands.smooth(u)) + mid))
		_lifts[i] = Vector2(maxf(up, least), maxf(DispatchScript.LIFT_DOWN / _sp[i], least))


## Where the mug is [param s] of its way (0 in its ring at [param home], 1 at the mouth at [param mouth]) on the desk of [param
## set]: a smooth arc - lifted straight up out of its ring first, then on toward the face, coming up to the mouth from below it
## and a little nearer the desk - lifted no higher than clears what stands under its way ([method mug_lift]).
static func mug_way(set: DispatchSet, home: Vector3, mouth: Vector3, s: float) -> Vector3:
	return _mug_at(home, mouth, mug_lift(set, home, mouth), s)


## How far the mug is lifted out of its ring on its way from [param home] to [param mouth] on the desk of [param set]: no higher
## than clears what stands under its way ([constant MUG_LIFT]; the tallest it may be where nothing lower clears).
static func mug_lift(set: DispatchSet, home: Vector3, mouth: Vector3) -> float:
	var lift := MUG_LIFT.x
	while lift < MUG_LIFT.y \
		and not set.way_clear(_mug_samples(home, mouth, lift), set.mug_radius, set.mug_tall(), MUG_GAP, ["mug"]):
		lift += 0.02
	return minf(lift, MUG_LIFT.y)


## The mug's arc ([method mug_way]) lifted [param lift] out of its ring, at [param s] of the way: a cubic curve from its ring up
## and over to the mouth.
static func _mug_at(home: Vector3, mouth: Vector3, lift: float, s: float) -> Vector3:
	var flat := Vector3(home.x - mouth.x, 0.0, home.z - mouth.z)
	var back := flat.normalized() * MUG_NEARER if flat.length() > 1e-4 else Vector3.ZERO
	var p1 := home + Vector3(0.0, lift, 0.0)
	var p2 := mouth + back + Vector3(0.0, -MUG_UNDER, 0.0)
	var u := clampf(s, 0.0, 1.0)
	var v := 1.0 - u
	return home * (v * v * v) + p1 * (3.0 * v * v * u) + p2 * (3.0 * v * u * u) + mouth * (u * u * u)


static func _mug_samples(home: Vector3, mouth: Vector3, lift: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(1, 25):
		out.append(_mug_at(home, mouth, lift, float(i) / 24.0))
	return out


## The redacted words on the terminal at [param t], and the coordinates beside the radar's blip while its glass is lit, hidden
## over this frame where the camera sees them ([CensorPart]): a run being typed is covered to its end from its first key,
## as an editor's box goes up when a name begins to appear (unless finishing it would wrap or scroll the screen: then as it
## stands).
func _censor_at(t: float) -> void:
	if terminal() == null:
		return
	var shown := terminal().terminal_at(t)
	var runs: Array = []
	if not bool(shown["asleep"]):
		var lines: PackedStringArray = shown["lines"]
		runs = terminal().redactions(lines)
		if not runs.is_empty():
			var whole: PackedStringArray = terminal().terminal_at(t, true)["lines"]
			if whole.size() == lines.size() and whole[0] == lines[0]:
				runs = terminal().redactions(whole)
	if _set.radar_screen != null and _power_now > 0.0:
		var curve := float(_glass("radar", "scope").get("curve", 0.0))
		for r in radar().redactions() if radar() != null else []:
			r["glass"] = _set.radar_screen
			r["curve"] = curve
			runs.append(r)
	var cp := part(CensorPart) as CensorPart
	if cp == null:
		return
	cp.cover(runs, _set.terminal_screen, float(_glass("terminal", "screen").get("curve", 0.0)), _cam, t)
	var op := part(OpeningPart) as OpeningPart
	_after_censor.visible = cp.showing() and op != null and op.blur() != null and op.blur().visible


## The clock ([ClockPart]) handed when each time is set and how far it runs: each fade up with a time turns its cards to it as the
## picture comes up (the black is a jump in the story's time), set from the fade's start; it runs to the voice's last word and
## what the desk does after it ([method _after_last]), and while the last word is not heard yet only [constant CLOCK_AHEAD] past
## the last word that is (the plan is made again as words come). A mid-way start's fades before it count from where they fall on
## the reading ([method spine().on_reading]), never from the far past its earlier actions are placed in.
func _hand_clock() -> void:
	if clock() == null:
		return
	var last := spine().word_t1(spine().spoken_n - 1)
	var until := last + spine().after_last() + feed.tail()
	if last == INF:
		var k := spine().follower.known_last()
		var heard := spine().word_t1(k) if k >= 0 else 0.0
		until = (heard if heard < INF else 0.0) + CLOCK_AHEAD
	var sets: Array = []
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		if String(a["kind"]) == "fade" and int(a.get("clock", -1)) >= 0 and _t0[i] < INF:
			sets.append([spine().on_reading(i, _t0[i] + float(a["secs"]) / _sp[i]), int(a["clock"]),
				spine().on_reading(i, _t0[i])])
	clock().set_times(sets, until)


func _pose_clock(t: float) -> void:
	if _set.clock_face != null and clock() != null:
		clock().show(t)


## The desk's time at [param t] in minutes into the day (the clock's, [method ClockPart.clock_at]; late evening before it is set):
## what the tablet's status bar says.
func _minutes_at(t: float) -> int:
	var c := clock().clock_at(t) if clock() != null else {}
	var hm := String(c.get("to", "")).split(":")
	return int(hm[0]) * 60 + int(hm[1]) if hm.size() == 2 else 22 * 60


## A picture on a tablet's page by its key: the player the live desk once `live: tablet` has begun (dark before), else
## the painted picture.
func _page_tex(key: String) -> Texture2D:
	if key == Manuscript.image_key(DispatchScript.PLAYER):
		if tablet().live_at(_now) and _live_vp != null:
			return _live_vp.get_texture()
		if _black == null:
			var img := Image.create(16, 9, false, Image.FORMAT_RGB8)
			img.fill(Color(0.01, 0.01, 0.012))
			_black = ImageTexture.create_from_image(img)
		return _black
	return _pictures.get(key)


## The tablet at [param t]: lifted off the desk and held low over its near edge to be read, the camera looking down into it, and
## laid back (the work's, [method _bind_work]: slid out from under what it lies tucked under, then carried); its screen as [method
## tablet_at] has it.
func _pose_tablet(t: float) -> void:
	if _set.tablet == null:
		return
	var st := tablet().tablet_at(t)
	_held_now["tablet"] = tablet().lift(t).x > 0.0
	var face: Dictionary = st["face"]
	tablet().show(face)
	if float(face.get("power", 0.0)) > 0.0 and tablet().live_at(t) and _live_vp != null:
		_live_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if _live_cam != null:
			_place_live()


## How the tablet is carried from where it is slid out to on [param set]'s desk ([param drawn]; [method tablet_drawn] where none
## is given) to the hand: what its way bends by, as high as it is carried ([method _carry]'s `by`). It keeps [constant CARRY_GAP]
## over what stands under it, by each thing's own outline, so it is never lifted over what it only passes beside ([method
## DispatchSet.slab_clear]): the straightest of [method _tablet_vias] that clears no higher than the hand holds it, as low as it
## does; else the lowest that clears, by any of them; at [constant TABLET_OVER]'s most and straight where nothing does.
static func tablet_route(set: DispatchSet, drawn: Variant = null) -> Vector3:
	if set.tablet == null:
		return Vector3.ZERO
	var home: Transform3D = drawn if drawn is Transform3D else tablet_drawn(set)
	var held := set.tablet_held_xf()
	var vias := _tablet_vias(home.origin, held.origin)
	var hand := held.origin.y - home.origin.y
	var clears := func(via: Vector3, over: float) -> bool:
		return set.slab_clear(set.tablet_box, home, tablet_way(home, held, Vector3(via.x, home.origin.y + over, via.z)),
			CARRY_GAP, ["tablet"])
	for via in vias:
		var over := TABLET_OVER.x
		while over < hand + 0.001:
			if clears.call(via, over):
				return Vector3(via.x, home.origin.y + over, via.z)
			over += 0.01
	var over := maxf(hand, TABLET_OVER.x) + 0.01
	while over < TABLET_OVER.y + 0.001:
		for via in vias:
			if clears.call(via, over):
				return Vector3(via.x, home.origin.y + over, via.z)
		over += 0.01
	return Vector3(vias[0].x, home.origin.y + TABLET_OVER.y, vias[0].z)


## Where the tablet on [param set]'s desk is slid out to along it before it is lifted: where it lies, unless something reaches
## over it there (a lip it lies tucked under) - then the least way out along the desk ([constant TABLET_SLIDE_STEP] at a time, at
## most [constant TABLET_SLIDE_MOST]) from which it rises to the hand's height clear of everything, sliding clear of what stands
## beside it, and [constant TABLET_SLIDE_MORE] further where that is clear too: toward the hand first, then toward the chair, then
## either way across. Where it lies when none is clear.
static func tablet_drawn(set: DispatchSet) -> Transform3D:
	var home := set.tablet_home
	if set.tablet == null or _rises_clear(set, home):
		return home
	var held := set.tablet_held_xf()
	var toward := Vector3(held.origin.x - home.origin.x, 0.0, held.origin.z - home.origin.z).normalized()
	for dir in [toward, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var s := TABLET_SLIDE_STEP
		while s <= TABLET_SLIDE_MOST + 0.0001:
			var out := Transform3D(home.basis, home.origin + (dir as Vector3) * s)
			if _rises_clear(set, out) and _slides_clear(set, home, out):
				var more := Transform3D(home.basis, out.origin + (dir as Vector3) * TABLET_SLIDE_MORE)
				return more if _rises_clear(set, more) and _slides_clear(set, home, more) else out
			s += TABLET_SLIDE_STEP
	return home


## Whether the tablet lying at [param at] on [param set]'s desk rises straight up to the hand's height clear of everything, what
## reaches over it counted ([method DispatchSet.slab_clear]).
static func _rises_clear(set: DispatchSet, at: Transform3D) -> bool:
	var high := set.tablet_held_xf().origin.y - at.origin.y
	var way: Array = []
	for i in range(1, int(ceil(high / 0.01)) + 1):
		way.append(at.translated(Vector3.UP * minf(float(i) * 0.01, high)))
	return set.slab_clear(set.tablet_box, at, way, CARRY_GAP, ["tablet"], false)


## Whether the tablet slid along [param set]'s desk from [param home] to [param out] keeps clear of what stands beside it (what it
## lies tucked under is over it, none of its way).
static func _slides_clear(set: DispatchSet, home: Transform3D, out: Transform3D) -> bool:
	return set.slab_clear(set.tablet_box, home, _slide_way(home, out), CARRY_GAP, ["tablet"])


## The tablet's slide from [param home] to [param out], a step a centimeter or less.
static func _slide_way(home: Transform3D, out: Transform3D) -> Array:
	var way: Array = []
	var n := maxi(int(ceil(home.origin.distance_to(out.origin) / 0.01)), 1)
	for i in range(1, n + 1):
		way.append(home.interpolate_with(out, float(i) / float(n)))
	return way


## How long the tablet's way on [param set]'s desk takes (s): `(slide, carry)` - its slide out to [param drawn] (none where it is
## not slid; at least [constant TABLET_SLIDE]), and the least its carry by [param route] takes at the show audit's pace ([method
## ShowAudit.least_secs]).
static func tablet_secs(set: DispatchSet, drawn: Transform3D, route: Vector3) -> Vector2:
	if set.tablet == null:
		return Vector2.ZERO
	var home := set.tablet_home
	var held := set.tablet_held_xf()
	var mid := set.tablet_box.get_center()
	var slide := 0.0
	if not drawn.origin.is_equal_approx(home.origin):
		slide = maxf(TABLET_SLIDE, ShowAudit.least_secs(_way_rate(func(u: float) -> Vector3: return home.interpolate_with(drawn, Hands.smooth(u)) * mid), 1.0))
	var carry := ShowAudit.least_secs(_way_rate(func(u: float) -> Vector3: return _carry(drawn, held, u, route) * mid), 1.0)
	return Vector2(slide, carry)


## What the tablet's way from [param home] to [param held] may bend by (x, z), the straightest first: straight; half round;
## out toward the chair as far as the hand, then along the desk's near side; and drawn out [constant TABLET_DRAW] past the hand
## first, as a thing is taken from beside what stands close in front of it.
static func _tablet_vias(home: Vector3, held: Vector3) -> Array[Vector3]:
	var mid := home.lerp(held, 0.5)
	var corner := Vector3(home.x, mid.y, held.z)
	return [mid, mid.lerp(corner, 0.5), corner, corner + Vector3(0.0, 0.0, TABLET_DRAW)]


## Where the tablet is at each step of its carry from [param home] to [param held] by [param route] ([method tablet_route]), as
## its clearance is looked for ([method tablet_clear]) - past its first moment, where it still lies in its place.
static func tablet_way(home: Transform3D, held: Transform3D, route: Vector3) -> Array:
	var out: Array = []
	for i in range(1, 41):
		out.append(_carry(home, held, float(i) / 40.0, route))
	return out


## Whether the tablet's whole way on [param set]'s desk keeps clear of what stands on it: slid out from where it lies to [param
## drawn] clear of what stands beside it, rising there clear of everything (what it lay tucked under counted), and carried by
## [param route] clear of what stands under its way ([method DispatchSet.slab_clear]).
static func tablet_clear(set: DispatchSet, drawn: Transform3D, route: Vector3) -> bool:
	var home := set.tablet_home
	var slid := drawn.origin.is_equal_approx(home.origin) or (_slides_clear(set, home, drawn) and _rises_clear(set, drawn))
	return slid and set.slab_clear(set.tablet_box, drawn, tablet_way(drawn, set.tablet_held_xf(), route), CARRY_GAP, ["tablet"])


## Clip [param key]'s frame [param secs] into it, looping ([method Illustrations.clip_frame]); null until it is imported.
func _clip_frame(key: String, secs: float) -> Texture2D:
	var clip: Dictionary = _clips.get(key, {})
	if clip.is_empty() or int(clip.get("frames", 0)) <= 0:
		return null
	var i := posmod(int(floor(maxf(secs, 0.0) * float(clip.get("fps", 12)))), int(clip["frames"]))
	var cur: Dictionary = _clip_tex.get(key, {})
	if int(cur.get("i", -1)) == i:
		return cur["tex"]
	var img := Image.load_from_file(Illustrations.clip_frame(clip, i))
	if img == null or img.is_empty():
		return cur.get("tex")
	var tex: ImageTexture = cur.get("tex")
	if tex != null and Vector2i(tex.get_size()) == img.get_size():
		tex.update(img)
	else:
		tex = ImageTexture.create_from_image(img)
	_clip_tex[key] = {"i": i, "tex": tex}
	return tex


# --- the camera --------------------------------------------------------------------------------------------------------

## Whether the clock moving [param moved] seconds while [param waited] went by on the machine's clock is a jump the camera is put
## across (a seek, a reading begun elsewhere) - not a stall of the app's thread (a heavy frame, a note coming up on a screen),
## which moves the clock as far as the time it took and is eased out of.
static func jumped(moved: float, waited: float) -> bool:
	return moved > waited + 1.0 or moved < -1.0


# --- the pictures over the whole screen ---------------------------------------------------------------------------------

## When a picture over the whole screen comes in: where it is written in its silence - after the word before its passage by
## what is written before it there (a hesitation, the rests of the actions), back from its passage's first word by what is
## written after it once that word is heard, never before the word before it ended - and never before what the desk does
## ahead of it in that silence is done (the actions written before it, a block's typing among them). INF while one of those
## is not placed yet.
func _picture_in(sp: Dictionary) -> float:
	var from := int(sp["from"])
	var t := spine().word_t0(from) - IMAGE_FADE
	if from > 0:
		var prev1 := spine().word_t1(from - 1)
		t = prev1 + 0.1 + float(sp.get("fwd", 0.0))
		if from < spine().spoken_n and spine().word_t0(from) < INF:
			t = maxf(prev1 + 0.1, minf(t, spine().word_t0(from) - float(sp.get("back", 0.0))))
	for i in range(mini(int(sp.get("acts", 0)), _actions.size()) - 1, -1, -1):
		var a: Dictionary = _actions[i]
		if int(a["after"]) != from:
			break
		t = maxf(t, _t0[i] + float(a["rest"]) / _sp[i] + 0.1)
	return t


## The pictures up now over the desk: each faded in when it comes in ([method _picture_in]), dissolving into the next or out
## after its passage's last word, moving its own way ([constant LetterFormat.MOVES]).
func _show_pictures() -> void:
	var layers: Array = []
	var shown: Array = []
	for s in _spans:
		var sp: Dictionary = s
		if _pictures.has(String(sp["key"])) and int(sp["to"]) > int(sp["from"]):
			shown.append(sp)
	for i in shown.size():
		var sp: Dictionary = shown[i]
		var from := int(sp["from"])
		var to := int(sp["to"])
		var nxt: Dictionary = shown[i + 1] if i + 1 < shown.size() else {}
		var under := not nxt.is_empty() and bool(nxt.get("blend", false)) and int(nxt["from"]) == to
		var t0 := _picture_in(sp)
		var t1 := _picture_in(nxt) if under else spine().word_t1(to - 1) + 0.1
		if t0 == INF or _now < t0 or (t1 < INF and _now > t1 + IMAGE_FADE):
			continue
		var a := clampf((_now - t0) / IMAGE_FADE, 0.0, 1.0)
		if not under and t1 < INF:
			a = minf(a, 1.0 - clampf((_now - t1) / IMAGE_FADE, 0.0, 1.0))
		var u := clampf((_now - t0) / maxf(float(to - from) * DeskScript.SAID_WORD + IMAGE_FADE * 2.0, 1.0), 0.0, 1.0)
		var mv: Dictionary = sp.get("move", {"grow": Vector2(1.04, 1.16), "way": Vector2.RIGHT, "drift": 0.5})
		var grow: Vector2 = mv["grow"]
		var tex: Texture2D = _pictures[String(sp["key"])]
		layers.append({"tex": tex, "alpha": a * a * (3.0 - 2.0 * a), "grow": lerpf(grow.x, grow.y, u),
			"drift": (mv["way"] as Vector2) * lerpf(-float(mv["drift"]), float(mv["drift"]), u)})
	if layers != _plate.layers:
		_plate.layers = layers
		_plate.queue_redraw()


# --- for a test --------------------------------------------------------------------------------------------------------

## Where phone [param label] IS at [param t] in its moves: "row", "ear", "desk" or "moving".
func phone_at(label: String, t: float) -> String:
	return phones().phone_at(label, t) if phones() != null else "row"


## What the camera turns to at [param t]: the key of [member DispatchSet.spots] its aim is, or "phone" for a phone's own.
func looking_at(t: float) -> String:
	var want := attention().at(t)
	for k in _set.spots:
		if (_set.spots[k] as Dictionary)["aim"] == want["aim"]:
			return String(k)
	return "phone"


## Each action's placed start (INF until it is).
func starts() -> PackedFloat32Array:
	return _t0
