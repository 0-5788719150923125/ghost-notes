extends "res://tests/unit_ok_case.gd"

## dealt_unit - flat things taken one after another from where they wait, shown, laid and turned ([Dealt], [DealtPile]): the cards
## of a table (data/dealt/cards.json) and a stack of thick square coasters (tests/fixtures/dealt/coasters.json), each by its own
## times.
##
## - The pile is squared, pushed aside as the first is taken, and a thing shorter for each that leaves its top; the one on top
##   lies as the thing it is comes up.
## - One drawn waits on the pile, comes up and is held; one dealt goes down face up and is never held up; a run is swept out one
##   behind another, no edge under the line it travels.
## - One lying under another slides out from under it before it rises, and put back lies on top of it (control: told it overlaps
##   nothing, it rises through it).
## - One that flies out on its own comes down as it lies; one kept in a hollow waits there in sight and is let down into its place
##   again.
## - Nothing leaps: between two moments a hundredth of a second apart no thing goes further than a hand takes it, the moment it is
##   let down the last of its way among them (control: one put down at once from where it is held does).
## - A pose is the same whatever was asked before it.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=dealt_unit`)

const EYE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.8, -0.6), Vector3(0, 0.6, 0.8)), Vector3(0.0, 0.7, 0.6))

var _d: Dealt


func _init() -> void:
	for of: String in ["cards", "coasters"]:
		_deal(of)
		_pile(of)
		_taken(of)
		_under(of)
		_alone(of)
		_again(of)
		_smooth(of)
	print("dealt_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## Five things off a pile of twelve: one drawn, one dealt sideways, two swept, one lying over half of the first swept.
func _deal(of: String) -> void:
	var cards := of == "cards"
	_d = Dealt.of("cards") if cards \
		else Dealt.new(Schema.whole(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/dealt/%s.json" % of)),
		Dealt.SCHEMA))
	_d.eye = EYE
	_d.seed = 5
	_d.size = Vector2(0.07, 0.12) if cards else Vector2(0.1, 0.1)
	_d.thick = 0.0007 if cards else 0.004
	_d.lands = Vector3(0.2, 0.0, 0.1)
	_d.pile.thick = 0.0004 if cards else 0.004
	_d.pile.count = 12
	_d.pile.side = Vector3(0.3, 0.0, 0.0)
	_d.pile.base = _d.pile.side
	_d.things = []
	for k in 5:
		var th := Dealt.Thing.new()
		th.pos = Vector3(-0.3 + 0.14 * float(k), 0.0, 0.0)
		_d.things.append(th)
	_d.things[1].yaw = PI * 0.5
	_d.things[2].reversed = true
	_d.things[3].pos = _d.things[2].pos + Vector3(_d.size.x * 0.5, _d.thick, 0.0)
	_d.placed(_d.size)
	var acts: Array = []
	for a: Array in [["shuffle", 0, 0], ["draw", 1, 1], ["deal", 2, 2], ["fan", 3, 4], ["show", 3, 3], ["deal", 5, 5],
		["flip", 2, 2], ["spread", 0, 0]]:
		acts.append({"a": {"kind": a[0], "card": a[1], "last": a[2]}, "t0": 10.0 + 12.0 * float(acts.size()), "s": 1.0})
	_d.read(acts, "deck")


func _at(k: int, t: float) -> Dealt.Posed:
	var out := Dealt.Posed.new()
	_d.pose(out, k, t)
	return out


func _pile(of: String) -> void:
	var e := _d.things[0].events[0]
	_ok(_d.pile_at(e.begun).is_equal_approx(Vector3.ZERO)
		and _d.pile_at(e.at(0.0) + _d.pile.secs + 0.5).is_equal_approx(_d.pile.side),
		"%s: the pile stands in the middle until the first is taken, then at its side" % of)
	_ok(_d.taken_by(0.0) == 0 and _d.taken_by(1000.0) == 5 and _d.taken_before(3) == 3,
		"each that leaves its top makes it one shorter")
	_ok(not _d.next_upside(0.0) and _d.next_upside(_d.leaves(2) - 0.01) and not _d.next_upside(_d.leaves(2) + 0.01),
		"and its top lies as the next taken comes up")


func _taken(of: String) -> void:
	var drawn := _d.things[0].events[0]
	var place := _d.things[0].lies(_d.thick)
	var up := _at(0, _d.up_at(drawn))
	_ok(not _at(0, drawn.begun - 0.1).visible and up.up
		and up.xf.is_equal_approx(_d.held(0, _d.up_at(drawn), _d.up_at(drawn), INF)), "%s: one drawn comes up and is held" % of)
	_ok(_at(0, _d.down_at(_d.things[0].events[1]) + 0.01).xf.is_equal_approx(place), "and is laid in its place")
	var dealt := _d.things[1].events[0]
	var never := true
	for i in 60:
		never = never and not _at(1, dealt.t0 + _d.down_at(dealt) * float(i) / 60.0).up
	_ok(never and _at(1, _d.down_at(dealt) + 0.01).xf.is_equal_approx(_d.things[1].lies(_d.thick)),
		"one dealt goes straight down")
	_ok(absf(_at(1, _d.down_at(dealt) + 0.01).xf.basis.y.y + 1.0) < 1e-4, "face up")
	var run := _d.things[3].events[0]
	_ok(run.behind > 0.0 and _d.things[2].events[0].behind == 0.0 and _at(2, run.t0).visible
		and not _at(3, run.t0 - 0.01).visible,
		"a run goes one behind another")
	var low := INF
	for i in 40:
		var p := _at(2, _d.things[2].events[0].at(float(i) * 0.05))
		if p.visible:
			low = minf(low, _lowest(p.xf))
	_ok(low > -0.0001, "with no edge under what it slides on (%.1f mm)" % (low * 1000.0))


func _lowest(xf: Transform3D) -> float:
	var low := INF
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			for y: float in [-0.5, 0.5]:
				low = minf(low, (xf * Vector3(x * _d.size.x, y * _d.thick, z * _d.size.y)).y)
	return low


func _under(of: String) -> void:
	var show := _d.things[2].events[1]
	var slid := _d.reached("shown", "clear")
	var was := _at(2, show.begun - 0.01).xf
	var over := _at(3, show.begun - 0.01).xf
	_ok(over.origin.y - was.origin.y > _d.thick * 0.99, "%s: the second swept out lies on the first" % of)
	_ok(_flat_off(2, show.at(slid * 0.98)) < 0.0002 and not _passes(2, 3, show), "which slides out before it rises")
	var laps := _d.things[2].laps
	_d.things[2].laps = []
	_ok(_passes(2, 3, show), "control: told it overlaps nothing, it rises through the one on it")
	_d.things[2].laps = laps
	var back := _d.down_at(_d.things[2].events[2]) + 0.1
	_ok(_at(2, back).xf.origin.y - _at(3, back).xf.origin.y > _d.thick * 0.99, "and is put back on top of it")


func _flat_off(k: int, t: float) -> float:
	return absf(_at(k, t).xf.origin.y - _at(k, _d.things[k].events[1].begun - 0.01).xf.origin.y)


## Thing [param a], taken up by [param e], is through thing [param b] on its way: level with it and over some of the same top.
func _passes(a: int, b: int, e: Dealt.Event) -> bool:
	for i in 100:
		var p := _at(a, e.at(float(i) / 100.0 * _d.secs_of("shown"))).xf.origin
		var q := _at(b, e.begun).xf.origin
		if absf(p.y - q.y) < _d.thick * 0.9 and FlatLay.overlaps({"pos": p, "yaw": 0.0}, {"pos": q, "yaw": 0.0}, _d.size):
			return true
	return false


func _alone(of: String) -> void:
	_ok(_d.flying(2, 1.0).is_equal_approx(_d.landed(true)) and _d.flying(2, 0.0).origin.is_equal_approx(_d.on_pile(2).origin),
		"%s: one that flies out of the pile comes down as it lies" % of)
	var th := _d.things[4]
	th.kept = true
	th.back = true
	th.kept_at = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.06, -0.3))
	th.back_at = th.kept_at.translated(Vector3(0.0, 0.0, 0.01))
	_ok(_at(4, 0.0).visible and _at(4, 0.0).xf == th.kept_at and _at(4, 1000.0).xf.origin.is_equal_approx(th.back_at.origin),
		"one kept in a hollow waits in sight and goes back")
	var turn := _d.things[1].events[1]
	_ok(absf(_at(1, _d.turned_at(turn) + 0.01).xf.basis.y.y - 1.0) < 1e-4, "and one turned where it lies is over")


func _again(of: String) -> void:
	var on: Array[Transform3D] = []
	for i in 50:
		on.append(_at(i % 5, float(i) * 2.0).xf)
	var same := true
	for i in range(49, -1, -1):
		same = same and on[i] == _at(i % 5, float(i) * 2.0).xf
	_ok(same, "%s: a pose is the same whatever was asked before it" % of)


func _smooth(of: String) -> void:
	var most := 0.0
	for k: int in [0, 2]:
		var laid := _d.things[k].events[-1]
		for i in int((laid.ends() - _d.things[k].events[0].t0) / 0.01):
			var t := _d.things[k].events[0].t0 + float(i) * 0.01
			var was := _at(k, t)
			var now := _at(k, t + 0.01)
			if was.visible and now.visible:
				most = maxf(most, was.xf.origin.distance_to(now.xf.origin))
	var held := _at(0, _d.up_at(_d.things[0].events[0])).xf.origin
	_ok(most < 0.03 and held.distance_to(_d.things[0].lies(_d.thick).origin) > 0.03,
		"%s: none leaps (%.1f mm in a hundredth of a second)" % [of, most * 1000.0])
	var laid := _d.things[0].events[1]
	var near := laid.at(_d.reached("laid", "to") * 1.45 / 1.7)
	var drop := absf(_at(0, near - 0.005).xf.origin.y - _at(0, near + 0.005).xf.origin.y)
	_ok(drop < 0.001, "%s: let down the last of its way without a jump (%.2f mm)" % [of, drop * 1000.0])
