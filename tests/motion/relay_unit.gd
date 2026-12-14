extends "res://tests/unit_ok_case.gd"

## Sheets of cells that fire the next (src/motion/relay.gd): a unit of tests/motion/motion_units_check.gd (`-- --only=relay_unit`)
##
## - a link runs from a sheet to the next and to no cell twice, a route by links alone from the first sheet.
## - the harmony says who fires: another chord at the same level lights other cells. Control: with no pitches, the chord changes
##   nothing.
## - the level is the material's own: the same music ten times as quiet fires as hard. A louder passage fires harder.
## - it reaches the last sheet, and comes down in silence.
## - a packet fires each cell of its route in turn, and is then gone.
## - the same dice make the same network, and nothing is drawn as it plays.
## - another kind of thing, from the same rules: beacons on hills, each sheet a ridge, one fire seen from the next.

const DT := 1.0 / 45.0


func _init() -> void:
	_made_of()
	_harmony()
	_own_level()
	_packets()
	_same()
	_beacons()
	print("relay_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _net(sv := 3, sheets := 4, side := 6) -> Relay:
	var dice := _rng(sv)
	var net := Relay.new()
	for s in sheets:
		net.sheet(dice, side, side, Vector2.ONE, -float(s), 0.1, 2.0 / float(side))
	net.link(dice, 3, 6, 1.4, 0.25)
	net.gate(dice, 0.4, 6.0, 1.2, Vector2(0.72, 0.92))
	net.route(dice, 12)
	return net


func _music(loud: float) -> AudioFeatures:
	var f := AudioFeatures.new()
	var bands := PackedFloat32Array()
	for b in AudioFeatures.BAND_COUNT:
		bands.append(loud)
	f.bands = bands
	f.energy = loud
	return f


## The twelve pitches with only those of [param chord] sounding.
func _chord(chord: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(12)
	for k: int in chord:
		out[k] = 1.0
	return out


func _run(net: Relay, seconds: float, loud: float, tones := PackedFloat32Array()) -> void:
	for i in int(seconds / DT):
		net.step(_music(loud), tones, DT)


## How hard sheet [param s] fires, on the whole.
func _fires(net: Relay, s: int) -> float:
	var sum := 0.0
	for j in net.count[s]:
		sum += net.level[net.first[s] + j]
	return sum / float(net.count[s])


func _made_of() -> void:
	var net := _net()
	var wrong := 0
	var seen := {}
	for k in net.link_from.size():
		var pair := Vector2i(net.link_from[k], net.link_to[k])
		wrong += 1 if net.sheet_of[pair.y] != net.sheet_of[pair.x] + 1 or seen.has(pair) else 0
		seen[pair] = true
	_ok(net.link_from.size() > 200 and wrong == 0, "every link runs to the next sheet, none twice (%d)" % net.link_from.size())
	for along in net.routes:
		for i in along.size() - 1:
			wrong += 0 if seen.has(Vector2i(along[i], along[i + 1])) else 1
		wrong += 0 if net.sheet_of[along[0]] == 0 and along.size() == 4 else 1
	_ok(net.routes.size() == 12 and wrong == 0, "every route goes by links alone, from the first sheet to the last")


func _harmony() -> void:
	# (a spectrum as loud all over as it usually is drives every cell whole by itself: here it leaves the pitches room)
	var one := _net()
	one.by_band = 0.1
	var other := _net()
	other.by_band = 0.1
	_run(one, 3.0, 0.4, _chord([0, 4, 7]))
	_run(other, 3.0, 0.4, _chord([2, 6, 9]))
	var apart := 0
	for j in one.count[0]:
		apart += 1 if absf(one.level[j] - other.level[j]) > 0.3 else 0
	_ok(apart >= 6, "another chord at the same level lights other cells (%d of 36)" % apart)
	var deaf := _net()
	deaf.by_band = 0.1
	deaf.by_pitch = 0.0
	var too := _net()
	too.by_band = 0.1
	too.by_pitch = 0.0
	_run(deaf, 3.0, 0.4, _chord([0, 4, 7]))
	_run(too, 3.0, 0.4, _chord([2, 6, 9]))
	var most := 0.0
	for j in deaf.count[0]:
		most = maxf(most, absf(deaf.level[j] - too.level[j]))
	_ok(most < 1e-6, "control: deaf to the pitches, it changes none of the first sheet")


func _own_level() -> void:
	var loud := _net()
	var quiet := _net()
	_run(loud, 4.0, 0.6)
	_run(quiet, 4.0, 0.06)
	_ok(absf(_fires(loud, 0) - _fires(quiet, 0)) < 0.02 and _fires(loud, 0) > 0.1,
		"the same music ten times as quiet fires as hard (%.2f, %.2f)" % [_fires(loud, 0), _fires(quiet, 0)])
	_ok(_fires(loud, 3) > 0.05, "...and it reaches the last sheet (%.2f)" % _fires(loud, 3))
	var was := _fires(quiet, 1)
	_run(quiet, 1.0, 0.12)
	_ok(_fires(quiet, 1) > was * 1.1, "a passage louder than the rest of it fires harder (%.2f, %.2f)" % [was, _fires(quiet, 1)])
	_run(loud, 6.0, 0.0)
	_ok(_fires(loud, 0) < 0.02 and _fires(loud, 3) < 0.1, "silence brings it down (%.3f)" % _fires(loud, 0))


func _packets() -> void:
	var net := _net()
	net.launch(1, 0.5)
	var along := net.packets[0].along
	var late := 0.0
	for i in range(1, along.size()):
		var before := net.level[along[i]]
		_run(net, 0.5 + DT, 0.0)
		late = maxf(late, 1.0 if before > 0.5 or net.level[along[i]] < 0.5 else 0.0)
	_ok(net.level[along[0]] < 1.0 and late == 0.0, "a packet fires each cell of its route in turn")
	_ok(net.packets.is_empty() and net.marks().is_empty(), "...and is then gone")
	net.launch(60, 1.0)
	_ok(net.packets.size() == Relay.PACKETS_MOST and net.marks().size() == Relay.PACKETS_MOST, "no more walk at once than may")


func _same() -> void:
	var a := _net(5)
	var b := _net(5)
	_ok(a.places == b.places and a.link_to == b.link_to and a.routes == b.routes and a.link_to != _net(6).link_to,
		"the same dice make the same network, others another")
	_run(a, 2.0, 0.5)
	_run(b, 2.0, 0.5)
	_ok(a.level == b.level, "...which plays alike")


## A fire lit on the first ridge is on the last a minute's walk later, and on none before its turn.
func _beacons() -> void:
	var dice := _rng(2)
	var hills := Relay.new()
	for s in 7:
		hills.sheet(dice, 1, 5, Vector2(1.0, 0.1), float(s), 0.2, 0.4)
	hills.link(dice, 1, 8, 1.0, 0.0)
	hills.gate(dice, 1.0, 1.0, 0.1, Vector2(0.0, 0.0))
	hills.route(dice, 1)
	hills.fall = 0.0
	hills.launch(1, 10.0)
	_run(hills, 31.0, 0.0)
	var lit := PackedInt32Array()
	for s in 7:
		lit.append(roundi(_fires(hills, s) * 5.0))
	_ok(lit == PackedInt32Array([1, 1, 1, 1, 0, 0, 0]),
		"beacons on seven ridges: half a minute on, the fourth has seen it and the fifth has not (%s)" % lit)
	_run(hills, 31.0, 0.0)
	_ok(roundi(_fires(hills, 6) * 5.0) == 1, "...and then the last")
