extends "res://tests/unit_case.gd"

## Test for what the receiver's scope draws ([RadioBand], [method ReceiverSound.receiver_wave]; how, [SignalScope], is
## tests/audio/signal_scope_unit.gd's). It holds:
##
## - the receiver's own static: idle a faint hiss, opened up by a storm; a pop the receiver plays is a spike on the trace where
##   it is heard (the control: the moment before it, no spike); with the grid down, nothing;
## - a voice on the receiver is its real waveform (the heard audio's), through its words; the room's voice never (the control:
##   the same waveform through the receiver's word is on it);
## - the static alone is brought up to fill the glass, and drawn as a figure unless the receiver's property says a sweep.
##
## Run: a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=dispatch_scope_unit`)

const WINDOW := 0.04

var _fails: Array = []


func _init() -> void:
	var rate := SignalScope.RATE
	var n := int(WINDOW * float(rate))
	var crackle := {"t": 10.0, "t1": 20.0, "kind": "static", "storm": "popcorn", "seed": 7, "under": [], "words": []}
	var station := {"t": 60.0, "t1": 70.0, "kind": "static", "storm": "popcorn", "seed": 5, "under": [[1.0, 4.0]],
		"words": [[1.25, 1.75], [2.5, 3.2]]}
	var open := [crackle, station]
	# the static: faint idle, opened by a storm, nothing with the grid down
	var idle := _rms(ReceiverSound.receiver_wave(open, 5.0, n, rate, 1.0, true))
	var storm := _rms(ReceiverSound.receiver_wave(open, 15.0, n, rate, 1.0, true))
	_ok(idle > 0.0 and idle < 0.003 and storm > idle * 3.0, "idle the receiver hisses faintly, a storm opens it up (%.5f, %.5f)"
		% [idle, storm])
	var dead := ReceiverSound.receiver_wave(open, 15.0, n, rate, 1.0, false)
	_ok(_peak(dead) == 0.0, "with the grid down the receiver is silent")
	# a pop the receiver plays, alone in the 40 ms before it and loud: a spike where it is heard
	var slot := -1
	var prob := func(s: int) -> bool: return ReceiverSound.unit(7, s) < ReceiverSound.POP_RATE * ReceiverSound.POP_SLOT \
		* ReceiverSound.receiver_level(crackle, float(s) * ReceiverSound.POP_SLOT)
	for s in range(300, 2200):
		if prob.call(s) and ReceiverSound.unit(14, s) > 0.7:
			var alone := true
			for e in range(s - 12, s):
				alone = alone and not prob.call(e)
			if alone:
				slot = s
				break
	var onset := 10.0 + float(slot) * ReceiverSound.POP_SLOT
	var at := ReceiverSound.receiver_wave(open, onset + 0.01, n, rate, 1.0, true)
	var before := ReceiverSound.receiver_wave(open, onset - 0.0005, n, rate, 1.0, true)
	var lead := at.slice(0, n - int(0.012 * float(rate)))
	var spike := _peak(at.slice(n - int(0.012 * float(rate))))
	_ok(slot > 0 and spike > _rms(lead) * 4.0, "a pop the receiver plays is a spike where it is heard (%.4f over %.5f)"
		% [spike, _rms(lead)])
	_ok(_peak(before) < _rms(before) * 4.0, "the control: the moment before the pop there is no spike")
	# the voice: its real waveform through the receiver's word; the room's never
	var tone := func(t: float) -> AudioFeatures: return _tone(t, 200.0, 0.5)
	var band := RadioBand.new(Data.read("bands", "shortwave"))
	var heard := band.output(61.5, open, tone.call(61.5), true, 1.0, WINDOW)
	var room := band.output(5.0, open, tone.call(5.0), true, 1.0, WINDOW)
	var c_heard := _match(heard, 61.5, 200.0)
	var c_room := _match(room, 5.0, 200.0)
	_ok(c_heard > 0.9, "through the receiver's word its voice is the heard waveform itself (matching %.3f)" % c_heard)
	_ok(c_room < 0.2, "the room's voice is never on it (matching %.3f; the control, through the receiver's word, %.3f)"
		% [c_room, c_heard])
	# the static alone fills the glass
	var row := Data.read("scopes", "receiver")
	var alone_trace := SignalScope.worked(row, 15.0, band.source(15.0, open, null, true, 1.0), 1.0, -1.0)
	_ok(float(alone_trace["gain"]) > 10.0 and _peak(alone_trace["trace"]) > 0.3,
		"the static alone is brought up to fill the glass (gain %.1f, peak %.2f)"
			% [float(alone_trace["gain"]), _peak(alone_trace["trace"])])
	# how it draws is the receiver's property
	_ok(MakeDress.kept("receiver", {})["trace"] == "figure" and MakeDress.kept("receiver", {"trace": "sweep"})["trace"]
		== "sweep",
		"the scope draws a figure unless the receiver's property says a sweep")
	if _fails.is_empty():
		print("dispatch_scope_unit: ALL OK")
		quit(0)
	else:
		for e: Variant in _fails:
			print("dispatch_scope_unit: FAIL  " + e)
		quit(1)


## A frame of heard audio whose waveform is a tone of [param hz] at [param amp], its window ending at [param t].
func _tone(t: float, hz: float, amp: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	f.time = t
	f.hear_from(func() -> PackedFloat32Array:
		var w := PackedFloat32Array()
		w.resize(AudioFeatures.WAVE_SAMPLES)
		for i in w.size():
			w[i] = amp * sin(TAU * hz * (t - float(w.size() - 1 - i) / float(AudioFeatures.WAVE_RATE)))
		return w)
	return f


## How well [param s] (ending at [param t]) matches a tone of [param hz] there: its correlation with it.
func _match(s: PackedFloat32Array, t: float, hz: float) -> float:
	var sxy := 0.0
	var sxx := 0.0
	var syy := 0.0
	for i in s.size():
		var y := sin(TAU * hz * (t - float(s.size() - 1 - i) / float(SignalScope.RATE)))
		sxy += s[i] * y
		sxx += s[i] * s[i]
		syy += y * y
	return sxy / maxf(sqrt(sxx * syy), 1e-9)


func _rms(s: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in s:
		sum += v * v
	return sqrt(sum / float(maxi(s.size(), 1)))


func _peak(s: PackedFloat32Array) -> float:
	var most := 0.0
	for v in s:
		most = maxf(most, absf(v))
	return most


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)
