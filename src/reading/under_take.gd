extends RefCounted
class_name UnderTake

## UnderTake - what is laid under a take kept, as the take plays: the place, the crowd and the songs ([ReadingBed]). A take keeps
## the voices alone, so every level, a song's moment and the place itself are mixing: heard as they are set while it plays, and
## nothing is said, joined or begun again for them.
##
## Played beside the take's own file on the show's clock ([method tick]), in a player of its own on the mixer's track for what the
## show makes ([SynthPlayer]): what the bed adds to the voice it is handed ([method added]; that voice read off the take, at the
## voices' Level, since a crowd keeps behind it). The bed is rendered ahead on its own workers, and a frame takes only what they
## have made: one that comes late is begun where the show is by then. An export's copy of the take has the same laid into it
## whole ([method lay]).
##
## Test: tests/reading/under_take_check.gd.

## How far ahead of the show it is kept (seconds): how soon a level moved is heard.
const LEAD := 0.6
## The show's time moved by more than this in a frame, or back at all, is another place in it (seconds).
const JUMP := 1.0
## How often the place is looked at for another (seconds).
const LOOK := 0.5

var panel: ReadingPanel
var _frames: Frames = null
var _file: FileAccess = null
var _fade := Fade.new()
var _bed: SoundBed = null
var _key := ""
var _next := 0                    # the take's frame the bed is at
var _t := 0.0                     # the show's time now, and how long since the place was looked at
var _looked := 0.0
var _player := SynthPlayer.new()


## How a WAV's frames lie in its file ([method HeardWave.wav_info]).
class Frames:
	extends RefCounted
	var rate := 0
	var count := 0
	var offset := 0
	var channels := 1
	var wide := 2          # bytes a sample
	var floats := false

	func _init(info: Dictionary) -> void:
		rate = int(info["rate"])
		count = int(info["frames"])
		offset = int(info["offset"])
		channels = int(info["channels"])
		wide = int(info["bits"]) / 8
		floats = bool(info["float"])


## How everything heard goes out at a take's end: from [member at] seconds over [member over] where a mark fades it, else over the
## last of its outro hold ([method ShowFeed.end_gain]).
class Fade extends RefCounted:
	var at := -1.0
	var over := 0.0
	var outro := 0.0
	var length := 0.0

	func _init(side: Dictionary = {}, long := 0.0) -> void:
		length = long
		var mark: Array = side.get("fade", []) if side.get("fade") is Array else []
		if mark.size() == 2:
			at = float(mark[0])
			over = float(mark[1])
		var ends: Dictionary = side.get("bookend", {}) if side.get("bookend") is Dictionary else {}
		outro = float(ends.get("out", 0.0))

	## A mark that fades it before the end (the show's own length, where it is played on past it) moved to the end.
	func played_on() -> void:
		if at >= 0.0 and at + over < length - 0.5:
			at = length - over

	func gain(t: float) -> float:
		if at < 0.0:
			return ShowFeed.end_gain(length - t, outro)
		var u := (t - at) / maxf(over, 0.001)
		return 1.0 if u <= 0.0 else (0.0 if u >= 1.0 else 0.5 + 0.5 * cos(PI * u))


func _init(owner: ReadingPanel) -> void:
	panel = owner
	_player.name = "Under the take"
	_player.lead = LEAD
	_player.buffer = LEAD * 2.0
	_player.most = 0.25
	_player.reset = INF
	_player.made_to = func() -> float: return float(_next) / float(_player.rate)
	_player.restart = _from
	_player.make = _made


## The take at [param path] is the one playing: what is under it got ready from its top.
func of(path: String) -> void:
	stop()
	var info := HeardWave.wav_info(path)
	if info.is_empty():
		return
	_frames = Frames.new(info)
	_file = FileAccess.open(path, FileAccess.READ)
	var side: Variant = Files.json(path.get_basename() + ".json")
	_player.rate = _frames.rate
	# (the place is heard to the show's end, past the voices' where it is played on: [method Director.played_length])
	_fade = Fade.new(side if side is Dictionary else {},
		maxf(float(_frames.count) / float(_frames.rate), Director.played_length()))
	_lay_from(0)


## The show at [param t] seconds into the take, [param held] while it is paused, the take heard at [param gain_db], its player
## under [param host].
func tick(t: float, held: bool, gain_db: float, delta: float, host: Node) -> void:
	if _file == null:
		return
	var jumped := t < _t - 0.001 or t > _t + JUMP
	_t = t
	_fade.length = maxf(float(_frames.count) / float(_frames.rate), Director.played_length())
	_fade.played_on()
	if held:
		if _player.player != null:
			_player.player.stream_paused = true
		return
	_looked += delta
	if _looked >= LOOK:
		_looked = 0.0
		if panel.bed.of().key != _key:
			_lay_from(_next)
	if _bed == null or not host.is_inside_tree():
		return
	_bed.set_level(panel.bed.level())
	_bed.gain_db = panel.bed.gain_db()
	_bed.prefetch()
	if jumped and _player.player != null:
		_player.player.stop()
	_player.tick(t, host)
	_player.player.volume_db = gain_db


func stop() -> void:
	_player.stop()
	_bed = null
	_file = null
	_key = ""
	_next = 0
	_t = 0.0


func _lay_from(frame: int) -> void:
	_next = maxi(frame, 0)
	var place := panel.bed.of()
	_key = place.key
	_bed = place.bed(_player.rate, float(_next) / float(_player.rate))
	if _bed != null:
		_bed.set_level(panel.bed.level())
		_bed.gain_db = panel.bed.gain_db()
		_bed.prefetch()
	elif _player.player != null:
		_player.player.stop()


# The player begins again at [param t]: the bed made from there, or the one got ready where it is at hand.
func _from(t: float) -> void:
	if absf(t - float(_next) / float(_player.rate)) > JUMP * 0.5:
		_lay_from(int(t * float(_player.rate)))


# The next [param n] frames, as many as the bed has ready; those the show is past already are let go.
func _made(n: int) -> PackedVector2Array:
	if _bed == null:
		return PackedVector2Array()
	var late := clampi(int(_t * float(_player.rate)) - _next, 0, 1 << 24)
	var take := mini(late + n, _bed.ahead())
	if take <= 0:
		return PackedVector2Array()
	var voice := read(_file, _frames, _next, take)
	var out := added(voice, panel._cast.voice_gain(), _bed, _next, _player.rate, _fade)
	_next += take
	return out.slice(mini(late, take))


## [param n] frames from frame [param from] of the WAV open as [param f] (lying as [param its] say), silence past
## its end.
static func read(f: FileAccess, its: Frames, from: int, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	var is_float := its.floats
	var frame := its.channels * its.wide
	f.seek(its.offset + from * frame)
	var buf := f.get_buffer(clampi(its.count - from, 0, n) * frame)
	var right := its.wide if its.channels > 1 else 0
	for i in buf.size() / frame:
		var o := i * frame
		out[i] = Vector2(buf.decode_float(o), buf.decode_float(o + right)) if is_float \
			else Vector2(buf.decode_s16(o), buf.decode_s16(o + right)) / 32768.0
	return out


## What [param bed] adds to [param voice] heard at [param gain], whose first frame is the take's frame [param from] at [param sr]:
## the two mixed less that voice, going out as [param fade] has it. [param voice] is left at that gain.
static func added(voice: PackedVector2Array, gain: float, bed: SoundBed, from: int, sr: int, fade: Fade) -> PackedVector2Array:
	if not is_equal_approx(gain, 1.0):
		for i in voice.size():
			voice[i] *= gain
	var out := bed.mix(voice.duplicate())
	for i in out.size():
		out[i] -= voice[i]
	# (the fade is eased a block at a time: nothing is heard of a step this short)
	const BLOCK := 64
	for at in range(0, out.size(), BLOCK):
		var g := fade.gain(float(from + at) / float(sr))
		if g < 1.0:
			for i in range(at, mini(at + BLOCK, out.size())):
				out[i] *= g
	return out


## [param bed] (null for none) laid under the take at [param path], its voices at [param gain], the file written again as it is
## heard, as long as the show is played to ([param played] s; the place goes on past the voices' end). A worker's. "" done, else
## why not.
static func lay(path: String, bed: SoundBed, gain: float, played := 0.0) -> String:
	var info := HeardWave.wav_info(path)
	var f := FileAccess.open(path, FileAccess.READ)
	if info.is_empty() or f == null:
		return "the take could not be read"
	var its := Frames.new(info)
	var sr := its.rate
	var voice := read(f, its, 0, maxi(its.count, int(played * float(sr))))
	f.close()
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.get_basename() + ".json"))
	if bed == null:
		for i in voice.size():
			voice[i] *= gain
	else:
		var fade := Fade.new(side if side is Dictionary else {}, float(voice.size()) / float(sr))
		fade.played_on()
		var more := added(voice, gain, bed, 0, sr, fade)
		# (its voices are at their gain by now: [method added] puts them there)
		for i in voice.size():
			voice[i] += more[i]
	return "" if not Splice.write_wav(path, voice, 2, sr).is_empty() else "the mix could not be written"
