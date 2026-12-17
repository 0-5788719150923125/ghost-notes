extends "res://tests/unit_ok_case.gd"

## What comes off a small agent as it flies ([Aura]): a unit of tests/world/world_units_check.gd (`-- --only=aura_unit`)
##
## - every aura in data/auras/ reads as a frame reads it (control: none, or a name there is not, is no aura).
## - a mote is a pure function of the clock: the same moment, the same mote (control: another agent's number, another mote).
## - motes are left along the path the body flew in their life, and only once it is flying (control: before its flight begins,
##   none is about).

const BOX := AABB(Vector3(-1.2, 0.0, -1.2), Vector3(2.4, 0.3, 2.4))


func _init() -> void:
	var all := Data.keys("auras")
	var read := all.size() >= 3
	for k in all:
		read = read and Aura.of(k) != null
	_ok(read, "every aura reads (%s)" % ", ".join(all))
	_ok(Aura.of(Aura.NONE) == null and Aura.of("no such aura") == null, "control: none, or one not there, is no aura")
	var flier := SmallAgent.flier(SmallAgent.values_of({"name": "Dragon", "seed": 11}))
	var fliers: Array[Routines.Flier] = [flier]
	var plan := Routines.plan(5, fliers, BOX, 2400.0)
	var a := plan[0]
	var f: Routines.Flight = a.flights[0]
	var l := Aura.of("embers")
	var lag := flier.length / flier.speed
	var t := f.begins() + 6.0
	var same := true
	var near := true
	var seen := 0
	var other := 0
	for i in l.count:
		var m := Aura.mote(l, f, t, lag, 7, i)
		same = same and m == Aura.mote(l, f, t, lag, 7, i)
		other += 1 if m != Aura.mote(l, f, t, lag, 8, i) else 0
		if m.w > 0.0:
			seen += 1
			var p := Vector3(m.x, m.y, m.z)
			var best := INF
			for s in 61:
				best = minf(best, p.distance_to(f.at(t - (lag + l.life) * float(s) / 60.0)))
			near = near and best < 0.12
	_ok(same and seen > 0, "the same moment, the same motes (%d about)" % seen)
	_ok(other > 0, "control: another agent's number sheds other motes")
	_ok(near, "every mote is near the path flown in its life")
	var before := 0
	for i in l.count:
		before += 1 if Aura.mote(l, f, f.begins() - 0.5, lag, 7, i).w > 0.0 else 0
	_ok(before == 0, "control: before its flight begins, no mote is about")
	quit(1 if _fails > 0 else 0)
