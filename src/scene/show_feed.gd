extends Node
class_name ShowFeed

## ShowFeed - what the show hands the parts it mounts.
##
## A scene and a format are played by a show, and a few things of the show each of them reads: the seed its rolls
## derive from, the dials a person set for this note (the camera, the handwriting, the holds at each end), values
## that move as it plays (the fade at the end, the hold left on the scene that is up, the fishing game's pull), and a
## way to ask for one more scene. A part reads them from its `feed` and never names who fills them in, which lets
## `scene/`, `layers/` and `world/` sit below the player in `src/` (docs/structure.md) and lets another player (a
## preview scrubbed by a timeline, a show whose entries arrive while it plays) drive the same parts.
##
## The Director is one: `director.gd` extends this, so the fields here are its own, written by its own setters and
## persisted by it, and it hands itself to what it mounts ([method Director.attach], `_make_scene`). Nothing is
## copied from one object to another, so nothing is a frame stale.
##
## Handed, with a default: whoever mounts a part sets its `feed`; a part nobody handed one (a test that builds a
## format by hand, a placeholder scene) starts on the show that is up ([method playing]).

## The sorts of camera the show up sees through changed ([member cameras_seen]).
signal cameras_seen_changed
## How the episode up is filmed changed ([member shots_seen]).
signal shots_seen_changed
## The note's camera follow ([member camera_follow]) changed.
signal camera_follow_changed

static var _playing: ShowFeed


## The show that is up: the first feed made in this process (the Director, an autoload), or null
## before there is one.
static func playing() -> ShowFeed:
	return _playing


func _init() -> void:
	if _playing == null:
		_playing = self


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _playing == self:
		_playing = null


# --- the note's dials ---------------------------------------------------------------------------

## Bounds on the camera severity. 0 is as gentle as it goes (a camera that drifts and never cuts); 2 is the far end.
const CAMERA_MIN := 0.0
const CAMERA_MAX := 2.0
## How severe the camera is, for a format that flies one (the comic, the book, the tablet). 0 is a slow, gentle drift
## that barely turns; 1 is the tuned default; the top of the range is fast, restless and cinematic, with real jump cuts.
##
## One knob over a whole behavior: it scales the angular excursion a shot may take, how quickly that excursion is
## spent, how long a move lasts, how much of the bag is discontinuous, how deep a push goes and how fast the sheet
## drifts. The full-frame format has no camera and ignores it.
##
## Set through [method Director.set_camera]; persisted by [Settings] as `[director] camera`.
var camera: float = 1.0
## How a flown camera follows what it turns to, as the note's Camera card sets it: only what is set ([CameraFollow] settings;
## each format lays them over its format's own, [method Format.camera_follow]). Set through [method Director.set_camera_follow];
## persisted as `[director] camera_follow`.
var camera_follow := {}
## The cameras a show cuts between, in priority order, as the note's Camera card lists them ([Cameras]): `[{sort, ...}]`, empty
## for a format's own. Set through [method Director.set_cameras]; persisted as `[director] cameras`.
var cameras: Array = []
## The sorts of camera the show up registers beyond those its format always sees through, as what makes it or plays it says (a
## game at the table registers its dice, marching, seat and drifting cameras; a reading at the table none): none until one says
## ([method see_cameras]). The Camera card lists a camera only where it is used ([method Cameras.seen]).
var cameras_seen := PackedStringArray()
## How the episode up is filmed ([method Cuts.filmed]), {} with none open: the shots written with it, which the Camera card lists
## every one of ([method see_shots]).
var shots_seen := {}
## The notebook's handwriting: a key of the notebook's hands, or "random" to draw one per session from the seed (a
## setting, not only a draw, because the seed comes from the audio's fingerprint). Set through
## [method Director.set_hand]; persisted as `[director] hand`.
var hand := "kalam"

## The show up registers the cameras [param sorts] ([member cameras_seen]): told on the app's thread by the card that opens what
## plays (a table show's episode card), and none again as a note opens ([method Director.reset_show]). Only the Camera card reads
## it: what a show plays through never depends on it, so a render sees the same cameras with no card open.
func see_cameras(sorts: PackedStringArray) -> void:
	if sorts == cameras_seen:
		return
	cameras_seen = sorts
	cameras_seen_changed.emit()

## The episode up registers how it is filmed, [param filmed] ([member shots_seen]): told as [method see_cameras] is, and read by
## the Camera card alone.
func see_shots(filmed: Dictionary) -> void:
	if filmed == shots_seen:
		return
	shots_seen = filmed
	shots_seen_changed.emit()

# --- where its story goes --------------------------------------------------------------------------

## When the story comes to other people somewhere else, for a camera that goes with it: x the moment (show seconds), y which of
## its [member story_places] places, counted from 0 as they are first come to, z when they begin to speak; the first at 0. Empty
## for a story that stays with the same people. Told by the part that knows the episode ([EpisodePart]), and added to as more of a
## live reading is heard.
var story := PackedVector3Array()
var story_places := 0


func tell_story(turns: PackedVector3Array, places: int) -> void:
	story = turns
	story_places = places


# --- the holds at each end ------------------------------------------------------------------------

## A note that names no holds gets these ([method Director.reset_show]).
const INTRO_DEFAULT := 5.0
const OUTRO_DEFAULT := 6.0
var intro_hold := INTRO_DEFAULT
var outro_hold := OUTRO_DEFAULT
## Seconds the picture takes to come into focus from the show's first frame, as it fades up: the first of the intro hold, never
## more of it than there is ([method Openings.focus_sigma]). 0: sharp from the first frame. Set through [method
## Director.set_focus_in]; persisted as `[director] focus`.
var focus_in := 0.0
## Whether the show up began part way through (a scrub, a play from a sentence): its opening is behind it, and nothing of an
## opening is drawn over it. Said by what starts a show, at each start: a stream begun again where it was sought to says so
## ([ReadingStream], [SongStream]); a file sought within plays its own clock and never is.
var part_way := false:
	set(v):
		part_way = v
		part_from = 0.0
		whole_about = 0.0
## ...how far into the whole show its clock's 0 is then (s), and about how long the whole show is while it is still being made
## ([method whole_time], [method whole_length]): both 0 again as [member part_way] is set.
var part_from := 0.0
var whole_about := 0.0
## What the picture does through the intro, for a format that draws an opening: a key of [constant Openings.ROWS]
## (none, the picture out of focus, or the show's name over it). Set through [method Director.set_opening];
## persisted as `[director] opening`.
var opening := Openings.DEFAULT
## A live reading's own fade-out, 0..1 (the outro mark's), driven by the Generative panel from the sample being
## heard. 1 always in a render, where the take's own length and bookend do it.
var live_fade := 1.0

# --- what moves as it plays -----------------------------------------------------------------------

## Below this smoothed audio level the track is treated as silent and scenes never change (forcing a cut with nothing
## playing reads as broken). Kept well under lull_threshold so a musical lull still cuts but true silence holds the scene.
@export var silence_floor: float = 0.03


## The seed every scene choice, shot and roll of this session derives from. A part draws its own
## from it, folded with a key of its own, so attaching or switching off one part never changes
## another's draws.
func session_seed() -> int:
	return 0


# --- the show's time ------------------------------------------------------------------------------
# A part is a function of the time it is handed: a format, the table and the scenes read the show's clock here, never
# off the audio engine, so a show whose time is not a song's (a preview scrubbed by a timeline, a live show conducted
# by what its agents write) drives them by answering these.

## Where the show is, in seconds: the moment a part draws itself at - the whole timeline, the bookend's lead-in
## included, and below 0 before it starts. [Director]: the session clock.
func show_time() -> float:
	return 0.0


## How long the show is on that same clock, bookends included; 0 while nobody knows (a stream until its last sound is
## made, a live show).
func show_length() -> float:
	return 0.0


## Where the show is in the whole of it, wherever it was begun: what is timed across a show (its cameras' turns, its sky, what
## flies by) reads this, never [method show_time], whose 0 is wherever a reading said live was sought to.
func whole_time() -> float:
	return show_time() + part_from


## A longer length the show is played to past its own, never saved (s; 0 for none): the Upload card's longest video ([method
## ExportList.longest]). The whole show runs to it ([method whole_length]); the voice and its outro end where they did, all that
## is timed by how far through the show it is (cameras' turns, the sky, the light, what moves) keeps to its own length and then
## goes on as it last was ([method own_length]), and the show goes out only at this one's end. An export of the show's own length
## is cut there.
var played_past := 0.0
## How long it takes to go out at the end of that (s; 0, over its outro).
var played_fade := 0.0


## The length all that is told as a share of the show is timed across: [method whole_length], or the show's own where it is played
## past it.
func own_length() -> float:
	return whole_length()


## How far through the show it is, 0 to 1: what is told as a share of it goes by this. Played on past its own length it stays at
## 1.
func gone() -> float:
	var length := own_length()
	return clampf(whole_time() / length, 0.0, 1.0) if length > 0.0 else 0.0


## ...and how long the whole of it is: about, and held at that, while it is being made.
func whole_length() -> float:
	return whole_about if whole_about > 0.0 else show_length()


## The seconds held before the first word, on the clock the show is timed by: the take's own lead-in
## where the bookend was baked into it (a render), else the note's intro hold.
func lead() -> float:
	return intro_hold


## The seconds held after the last word, on the clock the show is timed by: the take's own tail
## where the bookend was baked into it (a render), else the note's outro hold.
func tail() -> float:
	return outro_hold


## Seconds a show goes out over at its very end, the last of its outro hold: its sound ([method end_gain]), and the picture of a
## format that keeps its light through the hold.
const END_FADE := 2.4


## How much of a show's sound is heard [param left] seconds before its end: all of it until the last [constant END_FADE] of
## an outro hold [param outro] long (never more of the hold than there is), then eased out to nothing. Pure.
static func end_gain(left: float, outro: float) -> float:
	var over := minf(END_FADE, outro)
	if over <= 0.0 or left >= over:
		return 1.0
	return 0.5 - 0.5 * cos(PI * clampf(left / over, 0.0, 1.0))


## Hold the show's time for [param who] while [param on]: something a part draws is not ready for the moment it is at
## (a table's physics, baked on a thread of its own, behind a live reading), and it would rather wait than draw what
## an export never would. A feed with no clock to hold ignores it; [Director]: the session clock waits, unpaused.
func wait_for(_who: String, _on: bool) -> void:
	pass


## Whether this process's pictures wait for what is built for them, never drawn ahead of it: a render (an export's Movie Maker,
## its `--export`) or a test - read off the command line as [method Settings.is_probe_launch] reads it, since a test run with
## `--script` compiles this before the autoloads are up. Where it is true a part builds what it draws on the caller's thread, at
## once.
static func render_waits() -> bool:
	if not Engine.get_write_movie_path().is_empty() or OS.get_cmdline_user_args().has("--export"):
		return true
	var args := OS.get_cmdline_args()
	for i in args.size():
		if args[i].begins_with("res://tests/") and args[i].ends_with(".tscn"):
			return true
		if args[i] == "--script" and i + 1 < args.size() and args[i + 1].trim_prefix("res://").begins_with("tests/"):
			return true
	return false


## Whether the show is paused by whoever watches it (not waiting, [method wait_for], and not stopped): a part that
## makes what it draws ahead of time (a table's physics) makes more of it while nobody is watching. A feed with no
## clock to pause never is.
func paused() -> bool:
	return false


## How far ahead [param who] is ready: [param seconds] past the moment it is at, what it draws is made (a table's
## physics, baked), so the transport can show what is buffered. A feed with no transport ignores it.
func ready_ahead(_who: String, _seconds: float) -> void:
	pass



## The look turned by a part of the show this moment: [param dials]
## `{filter: amount}` laid over the Look as it is set, {} to let go. [param who] names the part, so two never fight.
func turn_look(_who: String, _dials: Dictionary) -> void:
	pass


## A filter's amount in the Look as it is set (0 off), before any part turns it: where a flag on its dial starts from.
func look_amount(_filter: String) -> float:
	return 0.0


## How far the Look's fisheye bows the picture as it is shown, 0 off to 1: what a thing drawn into the picture undoes to
## read straight over it (the opening's title, `shaders/fisheye_straight.gdshader`).
func fisheye() -> float:
	return 0.0


## The shape of the frame the show is drawn in, width over height: what a part that frames its own picture (the table's
## camera, [method TripodPart.aspect]) fits to before the stage is sized. 16:9 unless the show says otherwise.
func frame_aspect() -> float:
	return 16.0 / 9.0

## The music's harmonic signature now (12 chroma bins and a coarse shape - [HarmonicSignature]),
## empty when nothing is heard: the continuous half of harmonic seeding, a scene's palette pulled
## toward the music's key.
func signature() -> PackedFloat32Array:
	return PackedFloat32Array()


## Seconds the scene that is up may still be held, or a deliberately large number when nothing
## is cutting: a caller then uses its own natural timing ([method Director.hold_remaining]).
func hold_remaining() -> float:
	return 1e9


## One more scene, cast by the show's own rules ([method Director.mint_scene]), or null from a
## feed that casts none.
func mint_scene(_salt := 0, _quiet := false) -> GhostScene:
	return null
