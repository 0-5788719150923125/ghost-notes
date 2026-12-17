extends "res://tests/unit_ok_case.gd"

## A crowd heard under a voice (src/audio/chorus_bed.gd): a unit of tests/audio/audio_units_check.gd
## (`-- --only=chorus_bed_unit`)
##
## - The same frames however the calls are sliced, the worker's ahead or not.
## - A bed made at a later moment hears what was already being said there: past its fade in, the frames of a bed from the start.
## - A voice's level is its loudness (control: 6 dB down is half as loud), and a spread voice's lines are said apart between the
##   ears, some to the left and some to the right; a placed voice is heard where its takes are (control: spread, it moves).
## - Laid over a voice, the voice is still there; a bed with nothing to say is silent and says it is not active.
## - The voice it is heard under stays in front: while that voice speaks the crowd is down by its duck, and it comes back up as
##   the voice pauses (control: under silence it is heard as alone, and with no duck as alone under the voice too). Only the voice
##   it is handed is followed: a loud place it is laid on ducks nothing.

const SR := 8000


## A voice of [param n] takes, each [param seconds] of one level in both ears (in the left alone where [param placed] is
## "left"), spread between the ears by [param spread].
func _voice(n: int, seconds: float, level := 0.0, seed := 5, spread := 0.7, placed := "") -> Dictionary:
	var left: Array = []
	var right: Array = []
	for i in n:
		var clip := PackedFloat32Array()
		clip.resize(int(seconds * SR))
		clip.fill(0.1 * float(i + 1))
		left.append(clip)
		var other := clip.duplicate()
		if placed == "left":
			other.fill(0.0)
		right.append(other)
	return {"left": left, "right": right, "speaks": {"every": 1.5}, "level": level, "seed": seed, "spread": spread}


func _init() -> void:
	_sliced()
	_later()
	_level()
	_over()
	_ducked()
	print("chorus_bed_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _sliced() -> void:
	var whole := ChorusBed.new([_voice(4, 0.8)], SR).render(SR * 6)
	var bed := ChorusBed.new([_voice(4, 0.8)], SR)
	var parts := PackedVector2Array()
	for n: int in [1, 333, 4096, 7, SR * 2, SR * 6]:
		if parts.size() >= whole.size():
			break
		bed.prefetch(0.5)
		parts.append_array(bed.render(mini(n, whole.size() - parts.size())))
	bed.finish()
	var loud := 0.0
	for v in whole:
		loud = maxf(loud, absf(v.x))
	_ok(parts == whole and loud > 0.0, "the same frames however the calls are sliced (loudest %.2f)" % loud)


func _later() -> void:
	var from_start := ChorusBed.new([_voice(3, 1.2)], SR).render(SR * 20)
	var t0 := 11.0
	var later := ChorusBed.new([_voice(3, 1.2)], SR, t0).render(SR * 4)
	var past := int(ChorusBed.FADE * SR) + 1
	var same := true
	for i in range(past, later.size()):
		same = same and later[i].is_equal_approx(from_start[int(t0 * SR) + i])
	_ok(same, "a bed made later hears what was being said there, past its fade in")


func _level() -> void:
	var full := ChorusBed.new([_voice(3, 0.8, 0.0)], SR).render(SR * 8)
	var down := ChorusBed.new([_voice(3, 0.8, -6.0206)], SR).render(SR * 8)
	var a := 0.0
	var b := 0.0
	var left := 0
	var right := 0
	for i in full.size():
		a += absf(full[i].x) + absf(full[i].y)
		b += absf(down[i].x) + absf(down[i].y)
		if absf(full[i].x) > absf(full[i].y) * 1.2:
			left += 1
		elif absf(full[i].y) > absf(full[i].x) * 1.2:
			right += 1
	_ok(a > 0.0 and absf(b / a - 0.5) < 0.01, "THE CONTROL: 6 dB down is half as loud (%.3f)" % (b / a if a > 0.0 else 0.0))
	_ok(left > 0 and right > 0, "lines are said apart between the ears (%d frames to the left, %d to the right)" % [left, right])
	var placed := ChorusBed.new([_voice(3, 0.8, 0.0, 5, 0.0, "left")], SR).render(SR * 8)
	var moved := ChorusBed.new([_voice(3, 0.8, 0.0, 5, 0.7, "left")], SR).render(SR * 8)
	var heard := 0.0
	var leaked := 0.0
	var differs := false
	for i in placed.size():
		heard += absf(placed[i].x)
		leaked += absf(placed[i].y)
		differs = differs or not placed[i].is_equal_approx(moved[i])
	_ok(heard > 0.0 and leaked == 0.0 and differs,
		"a placed voice is heard where its takes are (control: spread, it is moved between the ears)")


func _over() -> void:
	var voice := PackedVector2Array()
	voice.resize(SR)
	voice.fill(Vector2(0.05, 0.05))
	var alone := ChorusBed.new([_voice(2, 0.8)], SR).render(SR)
	var flat := ChorusBed.new([_voice(2, 0.8)], SR)
	flat.duck = 0.0
	var mixed := flat.mix(voice.duplicate())
	_ok(mixed[0].is_equal_approx(alone[0] + Vector2(0.05, 0.05))
		and mixed[SR - 1].is_equal_approx(alone[SR - 1] + Vector2(0.05, 0.05)),
		"laid over a voice, the voice is still there (and, with no duck, the crowd as alone)")
	var none := ChorusBed.new([], SR)
	_ok(not none.active() and none.mix(voice.duplicate()) == voice, "a bed with nothing to say is silent, and not active")


## How loud the crowd of [param mixed] is against [param alone] (the crowd by itself) from [param a] to [param b] seconds, the
## voice [param voice] it was mixed under taken away.
func _share(mixed: PackedVector2Array, alone: PackedVector2Array, voice: PackedVector2Array, a: float, b: float) -> float:
	var heard := 0.0
	var own := 0.0
	for i in range(int(a * SR), int(b * SR)):
		heard += absf(mixed[i].x - voice[i].x)
		own += absf(alone[i].x)
	return heard / own if own > 0.0 else -1.0


## A place that lays a loud constant under what it is handed.
class Loud extends SoundBed:
	func active() -> bool:
		return true

	func mix(voice: PackedVector2Array) -> PackedVector2Array:
		var out := voice
		for i in out.size():
			out[i] += Vector2(0.1, 0.1)
		return out


func _ducked() -> void:
	var n := SR * 10
	var voice := PackedVector2Array()
	voice.resize(n)
	for i in SR * 3:
		voice[i] = Vector2(0.05, 0.05)
	var alone := ChorusBed.new([_voice(3, 0.8)], SR).render(n)
	var under := ChorusBed.new([_voice(3, 0.8)], SR).mix(voice.duplicate())
	var speaking := _share(under, alone, voice, 1.0, 3.0)
	var paused := _share(under, alone, voice, 6.5, 10.0)
	var want := db_to_linear(-VoiceDuck.DUCK)
	_ok(absf(speaking - want) < 0.02, "while the voice speaks, the crowd is down by its duck (%.3f of itself, %.3f wanted)"
		% [speaking, want])
	_ok(paused > 0.93 and paused <= 1.0001, "as the voice pauses it comes back up (%.3f of itself by 3.5 s on)" % paused)
	var silence := PackedVector2Array()
	silence.resize(n)
	_ok(ChorusBed.new([_voice(3, 0.8)], SR).mix(silence) == alone, "THE CONTROL: under silence it is heard as alone")
	var quiet := PackedVector2Array()
	quiet.resize(n)
	var placed := ChorusBed.new([_voice(3, 0.8)], SR, 0.0, Loud.new()).mix(quiet)
	var most := 0.0
	for i in n:
		most = maxf(most, absf(placed[i].x - 0.1 - alone[i].x))
	_ok(most < 0.0001, "laid on a loud place, under silence it is still heard as alone: only the voice is followed (off by %.5f)"
		% most)
