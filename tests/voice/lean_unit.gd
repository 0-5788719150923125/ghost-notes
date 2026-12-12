extends "res://tests/unit_case.gd"

## Test for the LEAN - the reader moving between the ears around a centered microphone
## ([member VoiceFX.lean]).
##   a unit of tests/voice/voice_units_check.gd (`-- --only=lean_unit`)
##
## What it holds, each against a control that must fail:
##   - 0 is no effect at all: both ears are the mono chain, sample for sample.
##   - the far ear never drops under 30%: the measured balance stays inside 70/30 at every
##     window of a long full-dial run (control: a 90/10 frame set is flagged).
##   - the dial is HOW OFTEN: time spent leaning rises with it, the bottom rests at center
##     most of the time, and the top never rests there (a sway).
##   - every move is eased: no jump in the position (control: a stepped track is flagged).
##   - only the voice moves: where the dry input is silent, the room's and the bed's tails
##     are the same in both ears even mid-lean.
##   - same seed, same moves.
##   - it moves while the voice is heard: through a silence the reader stays where they are, and the move carries on when
##     the voice comes back (control: the same run under the voice moves).
##   - the rest at center goes by the clock: a reading half of pauses is leaned in as soon as one without, and a short passage
##     before it is over (control: a rest counted in heard voice alone comes later).
##   - the far ear is shaded: a high tone goes further over than a low one, the pair as loud as it was, and what the ears
##     sum to keeps its highs (control: at center neither moves).
##   - it composes with Near: an approach often takes the reader to one side and holds them
##     there, and only up close does a lean reach 70/30 (control: with Lean at 0, an approach
##     never moves the reader sideways).

const SR := 1000          # the motion alone runs at a low rate: it is a function of time


var _fails: PackedStringArray = []


func _initialize() -> void:
	_check_zero_is_off()
	_check_balance_limit()
	_check_dial_is_how_often()
	_check_eased()
	_check_only_the_voice_moves()
	_check_seeded()
	_check_composes_with_near()
	_check_still_in_silence()
	_check_rests_by_the_clock()
	_check_far_ear_shaded()
	if _fails.is_empty():
		print("lean_unit: ALL OK")
		quit(0)
		return
	for f in _fails:
		print("lean_unit: FAIL - ", f)
	print("lean_unit: %d FAILED" % _fails.size())
	quit(1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


## A steady voice-like signal: a 180 Hz tone with a slow swell, never silent.
func _tone(n: int, sr: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / float(sr)
		out[i] = 0.2 * sin(TAU * 180.0 * t) * (0.7 + 0.3 * sin(TAU * 0.3 * t))
	return out


## The lean's position over [param seconds], at [constant SR].
func _track(k: float, seconds: float, seed: int = 1) -> PackedFloat32Array:
	var fx := VoiceFX.new()
	fx.pad_seed = seed
	fx.setup(SR)
	fx.lean = k
	fx._resolve_lean()
	var out := PackedFloat32Array()
	out.resize(int(seconds * SR))
	for i in out.size():
		out[i] = fx._tick_lean(1.0)
	return out


func _check_zero_is_off() -> void:
	var a := VoiceFX.new()
	var b := VoiceFX.new()
	for fx: VoiceFX in [a, b]:
		fx.pad_seed = 5
		fx.setup(22050)
		fx.echo_wet = 0.3
		fx.room.from_dial(0.4, 0.5)
		fx.pad = 0.5
	var src := _tone(22050 * 4, 22050)
	var mono := a.process(src.duplicate())
	var st := b.process_stereo(src.duplicate())
	var off := 0
	for i in mono.size():
		if st[i].x != mono[i] or st[i].y != mono[i]:
			off += 1
	_ok(off == 0, "lean 0 is not the mono chain in both ears (%d samples differ)" % off)
	# control: the same at full lean must differ, or this proves nothing
	var c := VoiceFX.new()
	c.pad_seed = 5
	c.setup(22050)
	c.lean = 1.0
	var st2 := c.process_stereo(src.duplicate())
	var differ := 0
	for i in st2.size():
		if absf(st2[i].x - st2[i].y) > 1e-4:
			differ += 1
	_ok(differ > st2.size() / 4, "control: lean 1 left the ears identical (%d)" % differ)


## The balance per 50 ms window: the near ear's share of the summed RMS.
func _worst_share(st: PackedVector2Array, sr: int) -> float:
	var win := sr / 20
	var worst := 0.5
	var i := 0
	while i + win <= st.size():
		var l := 0.0
		var r := 0.0
		for j in range(i, i + win):
			l += st[j].x * st[j].x
			r += st[j].y * st[j].y
		l = sqrt(l)
		r = sqrt(r)
		if l + r > 1e-6:
			worst = maxf(worst, maxf(l, r) / (l + r))
		i += win
	return worst


func _check_balance_limit() -> void:
	var sr := 8000
	var fx := VoiceFX.new()
	fx.pad_seed = 3
	fx.setup(sr)
	fx.lean = 1.0
	var st := fx.process_stereo(_tone(sr * 60, sr))
	var worst := _worst_share(st, sr)
	print("lean_unit: deepest measured balance %.1f/%.1f" % [worst * 100.0, (1.0 - worst) * 100.0])
	var home_cap := 0.5 + (VoiceFX.LEAN_SHARE - 0.5) * VoiceFX.LEAN_REACH_HOME
	_ok(worst <= home_cap + 0.005, "from where the reader sits, a lean went past %.3f (%.3f)"
		% [home_cap, worst])
	_ok(worst >= home_cap - 0.01, "a minute at full lean never got near its reach (%.3f)" % worst)
	# fully in, the same lean reaches the limit and no further
	var close := VoiceFX.new()
	close.pad_seed = 3
	close.setup(sr)
	close.lean = 1.0
	close.near_to(1.0, 0.0)
	var st_in := close.process_stereo(_tone(sr * 60, sr))
	var worst_in := _worst_share(st_in, sr)
	print("lean_unit: deepest measured balance up close %.1f/%.1f" % [worst_in * 100.0, (1.0 - worst_in) * 100.0])
	_ok(worst_in <= VoiceFX.LEAN_SHARE + 0.005, "up close, the balance went past 70/30 (%.3f)" % worst_in)
	_ok(worst_in > worst + 0.01, "up close, a lean reaches no further (%.3f vs %.3f)" % [worst_in, worst])
	# the law itself, past the ends of its travel
	var g := VoiceFX.lean_gains(5.0)
	_ok(absf(g.y / (g.x + g.y) - VoiceFX.LEAN_SHARE) < 1e-4, "lean_gains does not clamp")
	_ok(absf(g.x * g.x + g.y * g.y - 2.0) < 1e-4, "lean_gains is not constant power")
	# control: a 90/10 frame set must be flagged by the same measurement
	var bad := PackedVector2Array()
	bad.resize(sr)
	for i in sr:
		var v := sin(TAU * 180.0 * float(i) / float(sr))
		bad[i] = Vector2(0.9 * v, 0.1 * v)
	_ok(_worst_share(bad, sr) > VoiceFX.LEAN_SHARE + 0.1, "control: 90/10 was not caught")


## Fraction of the time spent off center, and the longest rest at center, in seconds.
func _stats(track: PackedFloat32Array) -> Dictionary:
	var off := 0
	var rest := 0
	var longest := 0
	for v in track:
		if absf(v) > 0.05:
			off += 1
			rest = 0
		else:
			rest += 1
			longest = maxi(longest, rest)
	return {"off": float(off) / float(track.size()), "rest": float(longest) / float(SR)}


func _check_dial_is_how_often() -> void:
	var secs := 600.0
	var low := _stats(_track(0.1, secs))
	var mid := _stats(_track(0.5, secs))
	var top := _stats(_track(1.0, secs))
	print("lean_unit: off center 0.1 %.0f%%, 0.5 %.0f%%, 1.0 %.0f%%; longest rest %.1f / %.1f / %.1f s"
		% [low.off * 100.0, mid.off * 100.0, top.off * 100.0, low.rest, mid.rest, top.rest])
	_ok(low.off < 0.45, "0.1 does not rest at center most of the time (%.2f)" % low.off)
	_ok(low.off > 0.05, "0.1 hardly ever leans (%.2f) - dead travel" % low.off)
	_ok(low.off < mid.off and mid.off < top.off, "time leaning does not rise with the dial")
	_ok(top.off > 0.85, "1.0 is not a constant sway (%.2f off center)" % top.off)
	_ok(top.rest < 1.0, "1.0 rests at center (%.1f s)" % top.rest)
	# turned to 0 mid-lean, the reader goes home and stays
	var fx := VoiceFX.new()
	fx.pad_seed = 1
	fx.setup(SR)
	fx.lean = 1.0
	fx._resolve_lean()
	for i in SR * 5:
		fx._tick_lean(1.0)
	fx.lean = 0.0
	fx._resolve_lean()
	var last := 1.0
	for i in SR * 8:
		last = fx._tick_lean(1.0)
	_ok(last == 0.0, "turned to 0, the reader did not come home (%.3f)" % last)


## The largest step between samples, per second.
func _max_speed(track: PackedFloat32Array) -> float:
	var top := 0.0
	for i in range(1, track.size()):
		top = maxf(top, absf(track[i] - track[i - 1]))
	return top * SR


func _check_eased() -> void:
	var speed := _max_speed(_track(1.0, 300.0))
	print("lean_unit: fastest move %.2f per second" % speed)
	_ok(speed < 2.5, "a move is a jump, not a lean (%.2f/s)" % speed)
	# control: a track that steps must be flagged
	var stepped := PackedFloat32Array()
	stepped.resize(SR)
	for i in SR:
		stepped[i] = 0.0 if i < SR / 2 else 0.8
	_ok(_max_speed(stepped) > 2.5, "control: a stepped track was not caught")


## The room and the bed stay put: wherever the dry input is silent, the ears agree.
func _check_only_the_voice_moves() -> void:
	var sr := 8000
	var fx := VoiceFX.new()
	fx.pad_seed = 9
	fx.setup(sr)
	fx.lean = 1.0
	fx.echo_wet = 0.5
	fx.room.from_dial(0.7, 0.6)
	fx.presence = 0.7
	# voice, then a long gap with only the tails and the presence filter's own decay
	var src := _tone(sr * 20, sr)
	var gap := PackedFloat32Array()
	gap.resize(sr * 4)
	src.append_array(gap)
	var st := fx.process_stereo(src)
	# the presence lowpass on the direct voice decays a few ms into the gap; skip 50 ms
	var spread := 0.0
	var tail := 0.0
	for i in range(sr * 20 + sr / 20, st.size()):
		spread = maxf(spread, absf(st[i].x - st[i].y))
		tail = maxf(tail, absf(st[i].x))
	_ok(tail > 1e-3, "control: there is no tail to test (%.5f)" % tail)
	_ok(spread < 1e-4, "the room moved with the reader (ears differ by %.5f in the gap)" % spread)
	var during := 0.0
	for i in range(sr * 2, sr * 20):
		during = maxf(during, absf(st[i].x - st[i].y))
	_ok(during > 0.02, "control: the voice did not move either (%.4f)" % during)


func _check_seeded() -> void:
	var a := _track(0.5, 120.0, 11)
	var b := _track(0.5, 120.0, 11)
	var c := _track(0.5, 120.0, 12)
	_ok(a == b, "the same seed made different moves")
	_ok(a != c, "control: a different seed made the same moves")


## The fraction of time off center while the reader is in, and while they are not, over many
## approaches (in for 8 s, home for 12 s), with Lean at [param k].
func _joint(k: float) -> Vector2:
	var fx := VoiceFX.new()
	fx.pad_seed = 21
	fx.setup(SR)
	fx.lean = k
	# a voice throughout: the reader moves only while it is heard
	var block := _tone(SR / 10, SR)
	var in_off := 0
	var in_n := 0
	var out_off := 0
	var out_n := 0
	for cycle in 60:
		fx.near_to(1.0, 0.0)
		for b in 80:
			fx.process_stereo(block.duplicate())
			if b >= 25:                   # once the approach has arrived
				in_n += 1
				if absf(fx._lean_pos) > 0.05:
					in_off += 1
		fx.near_to(0.0, 0.0)
		for b in 120:
			fx.process_stereo(block.duplicate())
			if b >= 25:
				out_n += 1
				if absf(fx._lean_pos) > 0.05:
					out_off += 1
	return Vector2(float(in_off) / in_n, float(out_off) / out_n)


func _check_composes_with_near() -> void:
	var j := _joint(0.2)
	print("lean_unit: at Lean 0.2, off center %.0f%% of the time in, %.0f%% otherwise"
		% [j.x * 100.0, j.y * 100.0])
	_ok(j.x > 0.45, "an approach seldom takes the reader to a side (%.2f)" % j.x)
	_ok(j.x > j.y + 0.2, "leaning is no likelier up close than anywhere else (%.2f vs %.2f)" % [j.x, j.y])
	var none := _joint(0.0)
	_ok(none.x == 0.0 and none.y == 0.0, "control: with Lean at 0 an approach moved the reader sideways")


## Moved only while heard: twenty seconds of silence leave the reader where the voice left them, once its level has faded
## (a second in); the same twenty seconds of voice do not.
func _check_still_in_silence() -> void:
	var still := _moved_over(false)
	var heard := _moved_over(true)
	_ok(still < 1e-6, "the reader moved %.3f through a silence" % still)
	_ok(heard > 0.2, "control: under the voice the reader moved only %.3f" % heard)


## How far the reader goes over twenty seconds at Lean 1, after five of voice: through more voice ([param voiced]) or silence.
func _moved_over(voiced: bool) -> float:
	var fx := VoiceFX.new()
	fx.pad_seed = 5
	fx.setup(SR)
	fx.lean = 1.0
	fx.process_stereo(_tone(SR * 5, SR))
	var lo := INF
	var hi := -INF
	var quiet := PackedFloat32Array()
	quiet.resize(SR / 10)
	for b in 200:
		fx.process_stereo(_tone(SR / 10, SR) if voiced else quiet.duplicate())
		if b >= 10:
			lo = minf(lo, fx._lean_pos)
			hi = maxf(hi, fx._lean_pos)
	return hi - lo


## The first second the reader is off center at Lean [param k], of voice in [param on] of every [param of] tenths of a second.
func _first_lean(k: float, seed: int, on: int, of: int) -> float:
	var fx := VoiceFX.new()
	fx.pad_seed = seed
	fx.setup(SR)
	fx.lean = k
	var quiet := PackedFloat32Array()
	quiet.resize(SR / 10)
	for b in 600:
		fx.process_stereo(_tone(SR / 10, SR) if b % of < on else quiet.duplicate())
		if absf(fx._lean_pos) > 0.3:
			return float(b) * 0.1
	return 60.0


func _check_rests_by_the_clock() -> void:
	var steady := 0.0
	var paused := 0.0
	var latest := 0.0
	for seed in range(1, 21):
		steady += _first_lean(0.6, seed, 1, 1) / 20.0
		var t := _first_lean(0.6, seed, 30, 60)
		paused += t / 20.0
		latest = maxf(latest, t)
	print("lean_unit: first lean at 0.6 after %.1f s, %.1f s in a reading half pauses (%.1f at the latest)"
		% [steady, paused, latest])
	_ok(paused < steady * 1.6, "pauses make the leans rarer (%.1f s against %.1f)" % [paused, steady])
	_ok(latest < 10.0, "a short passage is over before its first lean (%.1f s)" % latest)
	_ok(_first_lean(0.6, 1, 0, 1) == 60.0, "control: with no voice at all the reader leaned")


## The near ear's level over the far one's (dB), both ears' power together and their sum's level, for a tone of [param hz] with
## the voice seated at [param seat].
func _seated(hz: float, seat: float) -> Vector3:
	var sr := 22050
	var fx := VoiceFX.new()
	fx.pad_seed = 4
	fx.setup(sr)
	fx.seat = seat
	var src := PackedFloat32Array()
	src.resize(sr)
	for i in sr:
		src[i] = 0.2 * sin(TAU * hz * float(i) / float(sr))
	var st := fx.process_stereo(src)
	var l := 0.0
	var r := 0.0
	var both := 0.0
	for i in range(sr / 10, sr):
		l += st[i].x * st[i].x
		r += st[i].y * st[i].y
		both += pow((st[i].x + st[i].y) * 0.5, 2.0)
	return Vector3(linear_to_db(sqrt(r / l)), linear_to_db(sqrt(l + r)), linear_to_db(sqrt(both)))


func _check_far_ear_shaded() -> void:
	var low := _seated(200.0, 1.0)
	var high := _seated(6000.0, 1.0)
	print("lean_unit: ears apart by %.1f dB at 200 Hz, %.1f dB at 6 kHz" % [low.x, high.x])
	_ok(low.x < 8.5, "the far ear lost the voice's body (%.1f dB)" % low.x)
	_ok(high.x > low.x + 4.0, "the far ear is not shaded (%.1f dB against %.1f)" % [high.x, low.x])
	var mid := _seated(6000.0, 0.0)
	_ok(absf(mid.x) < 0.01, "control: at center the ears differ (%.2f dB)" % mid.x)
	_ok(absf(high.y - mid.y) < 0.5, "a side is louder or duller than center (%.2f dB)" % (high.y - mid.y))
	_ok(high.z > mid.z - 2.5, "summed to one speaker a side is muffled (%.2f dB)" % (high.z - mid.z))
