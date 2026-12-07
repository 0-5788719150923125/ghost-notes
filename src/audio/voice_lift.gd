extends RefCounted
class_name VoiceLift

## VoiceLift - the voice always heard over what is made as it plays, by lifting the voice, never by lowering the rest: while the
## show's track speaks and the made track (the hands at the microphone, the synthesizer) is louder than the voice less [constant
## OVER_DB], the show's track is lifted until it is that much over them, at most [constant MOST_DB], quickly as they swell and
## slowly back as they fade ([method lifted]). What is made at the microphone is heard as raw as it is made.
##
## Use: a part whose sounds play on the made track calls [method tick] once a frame (twice in one frame does nothing) and [method
## let_go] as its show ends. Each track is heard as its peaks follow, the show's own as it was before it was lifted, so the lift
## never chases itself. A render hears what the live show hears: the lift is in the mix it records.
## Test: tests/audio/voice_lift_unit.gd

## How far over the made track the voice is kept (dB), the most it is lifted (dB), how loud the show's track must be to be
## speaking (dBFS), and how quickly the lift rises and falls (s).
const OVER_DB := 6.0
const MOST_DB := 12.0
const SPEAKING_DB := -45.0
const RISE := 0.12
const FALL := 0.9
## How quickly each track's level follows its peaks, rising and falling (s), and the floor a silent track is heard at (dBFS).
const FOLLOW_RISE := 0.03
const FOLLOW_FALL := 0.35
const FLOOR_DB := -90.0

static var _state := {"voice": FLOOR_DB, "made": FLOOR_DB, "lift": 0.0}
static var _frame := -1
static var _at := 0


## The lift tended for this frame: each track's level followed, and the show's track set where [method lifted] says.
static func tick() -> void:
	if Engine.get_process_frames() == _frame:
		return
	_frame = Engine.get_process_frames()
	var now := Time.get_ticks_usec()
	var dt := clampf(float(now - _at) / 1e6, 0.0, 0.1) if _at > 0 else 0.0
	_at = now
	var show := Mixer.peak(&"show")
	var made := Mixer.peak(&"made")
	_state = lifted(_state, maxf(show.x, show.y) - float(_state["lift"]), maxf(made.x, made.y), dt)
	Mixer.level(&"show", float(_state["lift"]))


## The show's track back as it is made.
static func let_go() -> void:
	_state = {"voice": FLOOR_DB, "made": FLOOR_DB, "lift": 0.0}
	_at = 0
	Mixer.level(&"show", 0.0)


## [param was] (`{voice, made, lift}`, dB) after [param dt] seconds with the voice's peak at [param voice_db] (before any lift)
## and the made track's at [param made_db]: each level following its peak, and the lift moving toward what keeps the voice
## [constant OVER_DB] over the made track while it speaks (none while it is silent), never past [constant MOST_DB]. Pure.
static func lifted(was: Dictionary, voice_db: float, made_db: float, dt: float) -> Dictionary:
	var voice := _follow(float(was["voice"]), maxf(voice_db, FLOOR_DB), dt)
	var made := _follow(float(was["made"]), maxf(made_db, FLOOR_DB), dt)
	var want := clampf(made + OVER_DB - voice, 0.0, MOST_DB) if voice > SPEAKING_DB else 0.0
	var lift := float(was["lift"])
	var tau := RISE if want > lift else FALL
	lift += (want - lift) * (1.0 - exp(-dt / tau)) if dt > 0.0 else 0.0
	return {"voice": voice, "made": made, "lift": lift}


static func _follow(level: float, peak: float, dt: float) -> float:
	var tau := FOLLOW_RISE if peak > level else FOLLOW_FALL
	return level + (peak - level) * (1.0 - exp(-dt / tau)) if dt > 0.0 else level
