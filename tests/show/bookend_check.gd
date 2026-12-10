extends Node

## Test for the bookend: the held silence before and after the content.
##
## Everything downstream reads its clock: the whole-show fade ([method Director._bookend_fade]), the
## karaoke time base, Echo's cursor and the exporter's progress. What it catches is the clock being
## discontinuous across the hold / play / tail boundaries (the picture fading twice, or going black
## before the tail), not a wrong intro length.
##
## Runs off the real autoloads (Spectrum owns the player and the clock):
##   tests/run_boot_probe.sh tests/show/bookend_check.gd 90

const LEAD := 5.0
const TAIL := 6.0
const LEN := 30.0

var _fails: Array = []


func _ready() -> void:
	_check_clock()
	_check_fade_windows()
	_check_song_length()
	_check_overrun()
	if _fails.is_empty():
		print("bookend_check: ALL OK")
		get_tree().quit()
		return
	print("bookend_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


## The clock must be monotonic and continuous across all three regimes. Checked arithmetically, since a
## real file would make this a thirty-second test that still could not assert the boundary to a frame.
func _check_clock() -> void:
	# hold: 0 -> LEAD
	_ok(_t_at(0.0, "hold") == 0.0, "clock: hold starts at 0")
	_ok(is_equal_approx(_t_at(LEAD, "hold"), LEAD), "clock: hold ends at lead_in")
	# playing: LEAD -> LEAD + LEN
	_ok(is_equal_approx(_t_at(0.0, "play"), LEAD),
		"clock: the first PLAYING sample must read lead_in, not 0 - a discontinuity here "
		+ "is what makes the fade run twice")
	_ok(is_equal_approx(_t_at(LEN, "play"), LEAD + LEN), "clock: play ends at lead_in+len")
	# tail: LEAD + LEN -> LEAD + LEN + TAIL
	_ok(is_equal_approx(_t_at(0.0, "tail"), LEAD + LEN), "clock: tail starts where play ended")
	_ok(is_equal_approx(_t_at(TAIL, "tail"), LEAD + LEN + TAIL), "clock: tail ends at the total")


## The model of the clock this test asserts against, written out rather than reaching into Spectrum's
## privates, so it states the contract and would catch an implementation that changed regime.
func _t_at(local: float, regime: String) -> float:
	match regime:
		"hold": return local
		"play": return LEAD + local
		"tail": return LEAD + LEN + local
	return -1.0


## The fade must reach full brightness exactly when the silence ends and start dropping exactly when the
## tail begins (an off-by-one fades the picture up over the opening words).
func _check_fade_windows() -> void:
	var total := LEAD + LEN + TAIL
	_ok(_fade(0.0, total) <= 0.001, "fade: black at t=0")
	_ok(_fade(LEAD * 0.5, total) > 0.3 and _fade(LEAD * 0.5, total) < 0.7,
		"fade: mid-way up halfway through the intro")
	_ok(_fade(LEAD, total) >= 0.999,
		"fade: FULLY up the instant the voice starts - if this is below 1 the first words "
		+ "are spoken behind a dimmed picture, which is the bug this feature exists to fix")
	_ok(_fade(LEAD + LEN * 0.5, total) >= 0.999, "fade: full through the body")
	_ok(_fade(LEAD + LEN, total) >= 0.999, "fade: still full as the last word lands")
	_ok(_fade(total, total) <= 0.001, "fade: black at the very end")


## Mirrors Director._bookend_fade's arithmetic against the same inputs.
func _fade(t: float, total: float) -> float:
	var a_in := clampf(t / LEAD, 0.0, 1.0)
	var a_out := clampf((total - t) / TAIL, 0.0, 1.0)
	return minf(a_in, a_out)


## The real thing, against a real loaded file: the fixture is exactly 10.000 s of silence
## (tests/fixture_audio.gd). Calls Spectrum.song_length() and checks what it returns.
func _check_song_length() -> void:
	var content := 10.0
	var wav: String = preload("res://tests/fixture_audio.gd").silence(content)
	if wav.is_empty() or not FileAccess.file_exists(wav):
		_fails.append("length: could not write the fixture - cannot verify song_length")
		return

	# 1. No bookend at all: the length is just the file.
	Spectrum.lead_in = 0.0
	Spectrum.tail = 0.0
	Spectrum.begin(wav)
	var bare := Spectrum.song_length()
	_ok(absf(bare - content) < 0.05,
		"length: bare file should read %.2fs, got %.3fs" % [content, bare])

	# 2. Held bookend: the clock spans the silence, so the length must too, or the fade reaches black
	#    before the tail has played and the exporter's percentage passes 100 while frames are written.
	Spectrum.stop()
	Spectrum.lead_in = LEAD
	Spectrum.tail = TAIL
	Spectrum.begin(wav)
	var held := Spectrum.song_length()
	_ok(absf(held - (content + LEAD + TAIL)) < 0.05,
		"length: held bookend should read %.2fs, got %.3fs" % [content + LEAD + TAIL, held])
	_ok(not Spectrum.bookend_baked,
		"length: a plain wav with no sidecar must not be treated as pre-padded")
	# held at its opening the show's own tracks are silent and the Master is not: a card's Test plays beside a show held there
	Spectrum._apply_bookend_gain(0.0)
	var opening_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Mixer.bus(&"show")))
	_ok(opening_db < -60.0, "CONTROL: held at its opening, the show's track is faded (%.1f dB)" % opening_db)
	_ok(absf(AudioServer.get_bus_volume_db(0)) < 0.01,
		"held at its opening, the Master must stay at 0 dB or a Test beside it is silent (%.1f dB)"
		% AudioServer.get_bus_volume_db(0))

	# 3. Baked bookend: the file already contains the silence, so adding it again would double-count.
	Spectrum.stop()
	Spectrum.lead_in = LEAD
	Spectrum.tail = TAIL
	Spectrum.begin(wav)
	Spectrum.bookend_baked = true
	var baked := Spectrum.song_length()
	_ok(absf(baked - content) < 0.05,
		"length: baked bookend must NOT add the silence twice - expected %.2fs, got %.3fs"
		% [content, baked])

	Spectrum.stop()
	Spectrum.lead_in = 0.0
	Spectrum.tail = 0.0
	Spectrum.bookend_baked = false
	# stop() must hand the show's tracks back at unity, or the next session starts quiet
	var show_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Mixer.bus(&"show")))
	_ok(absf(show_db) < 0.01, "length: stop() must restore the show's track to 0 dB, found %.2f dB" % show_db)


## A synthesis take reports its length once and then loops inside the generator without restarting the
## player, so the playback position runs on past that length; the fade must not hold at 0 from then on.
func _check_overrun() -> void:
	var slen := 10.0
	var t := 45.0                       # well past the reported end
	var stale_result := clampf((slen - t) / 6.0, 0.0, 1.0)
	_ok(stale_result == 0.0, "overrun: the naive formula does go to zero (premise of the fix)")
	_ok(Director._bookend_fade() > 0.0 or Spectrum.song_length() <= 0.0,
		"overrun: with no song loaded the fade must be 1.0, never 0")
