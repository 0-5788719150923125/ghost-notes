extends "res://tests/unit_case.gd"

## Test for a take read for both ears (the Voice card's Double, hosts/voice/twin.py): read off its file, spliced, and put in
## the ears by the chain ([method Splice.decode_take], [method Splice.chunk], [member VoiceFX.spread]).
##   a unit of tests/voice/voice_units_check.gd (`-- --only=double_unit`)
##
## What it holds, each against a control that must fail:
##   - a stereo take reads as its middle and half its two ears' difference, and plain [method Splice.decode_wav] reads the
##     middle (control: the left ear alone is not it); a mono take has no spread.
##   - spliced, the spread takes the take's own cuts: as long, silent through the hesitation (control: a take with no
##     spread splices none).
##   - placed to one side (a seat, a lean), the pair moves as one voice: each ear is its share of the middle and the
##     spread together, turned up or down by the same gains, its body's and its highs' (control: the spread left where it was fits
##     neither ear).
##   - the chain puts it in the ears: the left less the right is twice the spread (as much as the room leaves of the
##     direct voice), and the two together are the chain
##     without it, the room and the echo included - the room hears the middle alone (control: with no spread the ears are
##     the same); through a phone it is one speaker, both ears the same.

const SR := 8000
const SCRATCH := "/tmp/ghost_scratch"

var _fails: PackedStringArray = []


func _initialize() -> void:
	_check_read()
	_check_spliced()
	_check_ears()
	_check_placed()
	if _fails.is_empty():
		print("double_unit: ALL OK")
		quit(0)
		return
	for f in _fails:
		print("double_unit: FAIL - ", f)
	print("double_unit: %d FAILED" % _fails.size())
	quit(1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


func _tone(n: int, hz: float, amp: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = amp * sin(TAU * hz * float(i) / float(SR))
	return out


func _check_read() -> void:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var l := _tone(800, 180.0, 0.4)
	var r := _tone(800, 190.0, 0.3)
	var frames := PackedVector2Array()
	frames.resize(l.size())
	for i in l.size():
		frames[i] = Vector2(l[i], r[i])
	var path := Splice.write_wav(SCRATCH + "/double_unit_stereo.wav", frames, 2, SR)
	_ok(not path.is_empty(), "the stereo fixture was written")
	var got := Splice.decode_take(path)
	var mid: PackedFloat32Array = got[0]
	var spread: PackedFloat32Array = got[1]
	_ok(mid.size() == l.size() and spread.size() == l.size(), "both halves as long as the take (%d)" % mid.size())
	var worst := 0.0
	for i in mini(mid.size(), l.size()):
		worst = maxf(worst, absf(mid[i] + spread[i] - l[i]) + absf(mid[i] - spread[i] - r[i]))
	_ok(worst < 2e-4, "the middle plus the spread is the left, less it the right (off by %f)" % worst)
	var plain := Splice.decode_wav(path)
	var off_mid := 0.0
	var off_left := 0.0
	for i in plain.size():
		off_mid = maxf(off_mid, absf(plain[i] - mid[i]))
		off_left = maxf(off_left, absf(plain[i] - l[i]))
	_ok(off_mid < 1e-6, "a plain read is the middle")
	_ok(off_left > 0.05, "control: the left ear alone is not the middle")
	var mono := PackedVector2Array()
	mono.resize(400)
	var mono_path := Splice.write_wav(SCRATCH + "/double_unit_mono.wav", mono, 1, SR)
	_ok((Splice.decode_take(mono_path)[1] as PackedFloat32Array).is_empty(), "a mono take has no spread")


func _check_spliced() -> void:
	var pcm := PackedFloat32Array()
	pcm.resize(SR)
	pcm.fill(0.2)
	var wide := PackedFloat32Array()
	wide.resize(SR)
	wide.fill(0.05)
	var spans := [{"index": 0, "t0": 0.1, "t1": 0.4, "rest": 0.45}, {"index": 1, "t0": 0.5, "t1": 0.9}]
	var holds := [{"tok": 0, "sec": 0.25, "before": false}]
	var got := Splice.chunk(pcm, holds, spans, 1.0, SR, wide)
	var take: PackedFloat32Array = got["pcm"]
	var spread: PackedFloat32Array = got["spread"]
	_ok(take.size() == SR + int(0.25 * SR), "the hesitation is spliced into the take (%d)" % take.size())
	_ok(spread.size() == take.size(), "the spread is as long as the spliced take (%d, %d)" % [spread.size(), take.size()])
	var at := int(0.45 * SR) + int(0.1 * SR)
	_ok(absf(spread[at]) < 1e-9 and absf(take[at]) < 1e-9, "silent through the hesitation, both")
	_ok(absf(spread[int(0.2 * SR)] - 0.05) < 1e-6 and absf(spread[take.size() - 10] - 0.05) < 0.02,
		"the spread is there either side of it")
	var none := Splice.chunk(pcm, holds, spans, 1.0, SR)
	_ok((none["spread"] as PackedFloat32Array).is_empty(), "control: a take with no spread splices none")


func _chain(heard := "") -> VoiceFX:
	var fx := VoiceFX.new()
	fx.pad_seed = 9
	fx.setup(SR)
	fx.echo_wet = 0.3
	fx.room.from_dial(0.4, 0.5)
	fx.heard = heard
	return fx


func _check_ears() -> void:
	var mid := _tone(SR * 2, 180.0, 0.2)
	var wide := _tone(SR * 2, 183.0, 0.04)
	var with := _chain()
	with.spread = wide
	var st := with.process_stereo(mid.duplicate())
	var bare := _chain().process_stereo(mid.duplicate())
	var dry := with.room.dry_gain()      # the spread is the direct voice's: what the room leaves of it
	var off_diff := 0.0
	var off_sum := 0.0
	for i in st.size():
		off_diff = maxf(off_diff, absf((st[i].x - st[i].y) - 2.0 * wide[i] * dry))
		off_sum = maxf(off_sum, absf((st[i].x + st[i].y) - (bare[i].x + bare[i].y)))
	_ok(dry < 0.999 and off_diff < 1e-4, "the left less the right is twice the spread the room leaves (off by %f)" % off_diff)
	_ok(off_sum < 1e-4, "the two together are the chain without it, room and echo included (off by %f)" % off_sum)
	var apart := 0
	for i in bare.size():
		if absf(bare[i].x - bare[i].y) > 1e-6:
			apart += 1
	_ok(apart == 0, "control: with no spread the ears are the same (%d frames apart)" % apart)
	var phone := _chain("phone")
	phone.spread = wide
	var on_phone := phone.process_stereo(mid.duplicate())
	var phone_apart := 0
	for i in on_phone.size():
		if absf(on_phone[i].x - on_phone[i].y) > 1e-6:
			phone_apart += 1
	_ok(phone_apart == 0, "through a phone both ears are the same (%d frames apart)" % phone_apart)
	_ok(with.spread.is_empty(), "the spread is taken once")


func _check_placed() -> void:
	var mid := _tone(SR, 180.0, 0.2)
	var wide := _tone(SR, 183.0, 0.04)
	var fx := VoiceFX.new()
	fx.pad_seed = 9
	fx.setup(SR)
	fx.seat = 0.8
	fx.spread = wide
	var st := fx.process_stereo(mid.duplicate())
	var g := VoiceFX.lean_gains(0.8, VoiceFX.LEAN_SHARE)
	var g_high := VoiceFX.lean_gains(0.8, VoiceFX.LEAN_SHARE_HIGH)
	var shade_k := 1.0 - exp(-TAU * VoiceFX.LEAN_SHADE_HZ / float(SR))
	var body := Vector2.ZERO             # each ear's own reading under the shade
	var off := 0.0
	var off_left_in_place := 0.0
	for i in st.size():
		var pair := Vector2(mid[i] + wide[i], mid[i] - wide[i])
		body += shade_k * (pair - body)
		var want := body * g + (pair - body) * g_high
		off = maxf(off, absf(st[i].x - want.x) + absf(st[i].y - want.y))
		off_left_in_place = maxf(off_left_in_place, absf(st[i].x - (want.x - g.x * wide[i] + wide[i])))
	_ok(absf(g.x - g.y) > 0.1, "the seat puts the voice to one side (%.2f, %.2f)" % [g.x, g.y])
	_ok(off < 1e-4, "each ear is its share of the pair, turned by the seat's gains (off by %f)" % off)
	_ok(off_left_in_place > 1e-3, "control: the spread left where it was fits the left ear (off by %f)" % off_left_in_place)
