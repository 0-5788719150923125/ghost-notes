extends "res://tests/unit_ok_case.gd"

## held_up_unit - a flat thing held up to a camera ([HeldUp]), with no tree, on a photograph with a date on its back, held by a
## row of its own (made here):
##
## - held, its face is to the camera within the lean its sway allows, where its row floats it, and it never stops moving (the
##   control: a row with no sway holds it still);
## - turned over it shows its back, and spun half way round its top is down;
## - with words on its back it is turned over each time, read for as long as its row says, less where it is held briefly, and not
##   at all where there is no time (the control: with none, most are never turned);
## - no look is under way as it goes down, none begins before it is up, and none jumps;
## - a twirl ends on its face, going one way round;
## - one that came up upside down is righted before it goes down, and starts as it comes up where it is held only a moment.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=held_up_unit`)

const ROW := {"label": "A photograph", "blurb": "A photograph held up.", "at": [0.0, 0.05], "off": 0.4,
	"sway": {"yaw": {"lean": [-3.0, 3.0], "waves": [{"by": 2.0, "rate": 0.4, "own": 3.0}]},
		"up": {"waves": [{"by": 0.002, "rate": 1.0}]}},
	"looks": {"chance": 0.3, "again": 0.5, "first": [2.0, 3.0], "gap": [4.0, 8.0], "turn": [0.4, 0.6], "hold": [1.0, 3.0]},
	"twirl": {"chance": 0.2, "hold": [1.0, 2.0], "secs": [1.0, 1.5], "round": 3},
	"read": {"after": [2.0, 3.0], "hold": [3.0, 4.0]}, "righted": {"after": [0.5, 1.0], "turn": [0.4, 0.6]}}


func _init() -> void:
	var up := HeldUp.new(ROW)
	var eye := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.0, 1.0, 1.0))
	var facing := 1.0
	var moved := 0.0
	var first := up.held(eye, 4, 0, 0.0)
	for i in 200:
		var xf := up.held(eye, 4, 0, float(i) * 0.1)
		facing = minf(facing, -xf.basis.y.dot(eye.basis.z))
		moved = maxf(moved, xf.origin.distance_to(first.origin))
	_ok(facing > cos(deg_to_rad(5.1)) and moved > 0.001, "held, its face is to the camera, swaying (%.3f, %.1f mm)"
		% [facing, moved * 1000.0])
	var still := ROW.duplicate()
	still.erase("sway")
	var plain := HeldUp.new(still)
	_ok(plain.held(eye, 4, 0, 0.0) == plain.held(eye, 4, 0, 7.0), "control: with no sway it is held still")
	_ok((eye.affine_inverse() * plain.held(eye, 4, 0, 0.0).origin).is_equal_approx(Vector3(0.0, 0.05, -0.4)),
		"it floats where its row says")
	_ok(plain.held(eye, 4, 0, 0.0, false, PI).basis.y.dot(eye.basis.z) > 0.99, "turned over it shows its back")
	_ok((-plain.held(eye, 4, 0, 0.0, false, 0.0, PI).basis.z).dot(eye.basis.y) < -0.99
		and (-plain.held(eye, 4, 0, 0.0).basis.z).dot(eye.basis.y) > 0.99,
			"spun half round its top is down (control: unspun, up)")
	_looks(up)
	_righted(up)
	print("held_up_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _looks(up: HeldUp) -> void:
	var read := 0
	var short := 0
	var never := 0
	var late := 0
	var early := 0
	var twirls := 0
	var wrong := 0
	for k in 300:
		var reads := up.looks(9, k, 1.0, 30.0, true)
		read += 1 if not reads.is_empty() and reads[0].hold >= 3.0 else 0
		var brief := up.looks(9, k, 1.0, 5.0, true)
		short += 1 if brief.size() == 1 and brief[0].hold < 3.0 and brief[0].at < 1.5 else 0
		_held(up.looks(9, k, 1.0, 2.9, true).is_empty(), "photograph %d: read with no time to" % k)
		var plain := up.looks(9, k, 1.0, 60.0)
		never += 1 if plain.is_empty() else 0
		for l: HeldUp.Look in reads + plain:
			late += 1 if l.at + l.secs() > 60.0 - 1.0 + 0.001 else 0
			early += 1 if l.at < 1.0 else 0
			if l.twirl > 0.0:
				twirls += 1
				var before := 0.0
				for i in 61:
					var a := l.angle(l.secs() * float(i) / 60.0) * l.way
					wrong += 1 if a < before - 0.001 else 0
					before = a
				wrong += 1 if absf(before - 4.0 * PI) > 0.001 else 0
			else:
				wrong += 1 if absf(l.angle(l.secs())) > 0.001 or absf(absf(l.angle(l.turn + l.hold * 0.5)) - PI) > 0.001 else 0
	_ok(read == 300 and short == 300, "words on its back are read every time, briefly where it is held briefly (%d, %d of 300)"
		% [read, short])
	_ok(never > 150 and never < 270, "control: with none, most are never turned over (%d of 300)" % never)
	_ok(late == 0 and early == 0, "none is looked at before it is up or as it goes down (%d, %d)" % [early, late])
	_ok(twirls > 10 and wrong == 0, "a look comes back the way it went, a twirl on round to its face (%d twirls, %d wrong)"
		% [twirls, wrong])
	_ok(up.looks(9, 0, 1.0, 12.0, false, true).any(func(l: HeldUp.Look) -> bool: return l.twirl > 0.0), "one told to twirl does")
	_ok(up.looks(9, 0, 1.0, 1.0 + up.twirl_room() * 0.5, false, true).is_empty(), "control: not where no twirl fits")


func _righted(up: HeldUp) -> void:
	for k in 100:
		var r := up.righted(9, k, 2.0, 3.0, 8.0)
		_held(r.at >= 3.5 - 0.001 and r.done() <= 8.0 - 0.3 and is_equal_approx(r.spin(r.at), PI)
			and is_zero_approx(fmod(absf(r.spin(r.done())), TAU)), "photograph %d is not righted while it is held" % k)
		_held(up.righted(9, k, 2.0, 3.0, 3.2).done() <= 3.001
			and is_equal_approx(up.righted(9, k, 2.0, 3.0, 8.0, true).done(), 3.0),
			"photograph %d, held a moment, is not righted as it comes up" % k)


## Counts a fault of a sweep without a line for each that passes.
func _held(ok: bool, what: String) -> void:
	if not ok:
		_ok(false, what)
