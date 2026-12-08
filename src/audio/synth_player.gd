extends RefCounted
class_name SynthPlayer

## SynthPlayer - a sound made as the show plays, kept a little ahead of it in a player of its own on the mixer's track for what
## the show makes ([Mixer]: the one synthesizer's, the hands' sounds): the show's time handed each tick ([method tick]), the sound
## begun again where the show jumped, held where it is while the show stands still ([StillClock]), and the next samples asked of
## its maker as the player has room for them.
##
## Its maker is three callables: [member made_to] (the show time of the next sample made, NAN before any), [member restart]
## (begin again at a show time) and [member make] (the next n samples, stereo, its clock going on with them).

## The sample rate, how far ahead of the show the sound is kept, how far the show may jump before it begins again there, and the
## player's buffer (seconds).
var rate := 22050
var lead := 0.15
var reset := 0.35
var buffer := 0.5
## The most one tick makes (seconds), or twice the time since the last tick where that is more: after a jump the lead is filled
## over a few ticks, never in one frame - the player, begun with this much, never runs dry meanwhile (ticked slowly, it may make
## more), so the sound stays where the show is.
var most := 0.05
## The player's node name.
var name := "Synth"
var made_to: Callable
var restart: Callable
var make: Callable
var still := StillClock.new()    # whether the show stands still, by the machine's clock
var player: AudioStreamPlayer = null
var _pb: AudioStreamGeneratorPlayback = null
var _ticked := 0                 # when it last made samples (usec)


## The show at [param t]: the sound kept [member lead] ahead of it in a player under [param host] (made the first time), begun
## again where the show jumped and held where it is while the show stands still.
func tick(t: float, host: Node) -> void:
	if player == null:
		player = Mixer.player(&"made", host, Mixer.generator(rate, buffer), name)
	if still.still(t):
		player.stream_paused = true
		return
	player.stream_paused = false
	var at := float(made_to.call())
	if not player.playing or is_nan(at) or t < at - lead - reset or t > at + reset:
		player.stop()
		player.play()
		_pb = player.get_stream_playback()
		restart.call(t)
		at = float(made_to.call())
	var now := Time.get_ticks_usec()
	var most_s := maxf(most, 2.0 * float(now - _ticked) / 1e6) if _ticked > 0 else most
	_ticked = now
	var n := mini(mini(int((t + lead - at) * float(rate)), _pb.get_frames_available()), int(most_s * float(rate)))
	if n > 0:
		_pb.push_buffer(make.call(n))


## Let go: the player stopped and taken off its host.
func stop() -> void:
	if player != null and is_instance_valid(player):
		player.stop()
		player.queue_free()
	player = null
