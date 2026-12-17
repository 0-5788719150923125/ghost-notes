extends "res://tests/unit_ok_case.gd"

## Billowing clouds laid out over a city ([Cumulus]): a unit of tests/world/world_units_check.gd (`-- --only=cumulus_unit`)
##
## - one number, one sky: the same clouds every time (control: another number, other clouds); as many as told, never more than
##   [constant Cumulus.MOST], each of [constant Cumulus.PUFFS] puffs or fewer.
## - a cloud stands on its base: no puff's middle under it, and its box holds every puff (control: a box made too small misses).
## - the middle stays clear: no cloud's base within its share of the city's width (control: told 0, one stands there).
## - the deck holds every cloud, from its lowest base up (control: with none, it is empty).
## - a drifting cloud stays on the deck, comes in at the near edge as it leaves at the far one, faded out there and whole in
##   the middle (control: still air, it stays where it stood).
## - the kind of cloud is a file of data/billows/: a towering sky heaps higher than cumulus (control: a kind that is not there
##   is the default one).

const BOX := AABB(Vector3(-1.2, 0.0, -1.2), Vector3(2.4, 0.3, 2.4))
const VALUES := {"count": 12, "height": 45.0, "size": 45.0, "heap": 0.5, "clear": 0.2, "drift": 0.8}


## How high the clouds of [param list] heap over their bases on the whole (m): the mean of each one's highest puff top.
func _mean_heap(list: Array[Cumulus.Cloud]) -> float:
	var sum := 0.0
	for c in list:
		var top := 0.0
		for i in c.puffs.size():
			top = maxf(top, c.puffs[i].y + c.puffs[i].w)
		sum += top
	return sum / maxf(float(list.size()), 1.0)


func _init() -> void:
	var a := Cumulus.clouds(7, VALUES, BOX)
	var b := Cumulus.clouds(7, VALUES, BOX)
	var other := Cumulus.clouds(8, VALUES, BOX)
	var same := a.size() == b.size()
	for i in mini(a.size(), b.size()):
		same = same and a[i].at == b[i].at and a[i].puffs == b[i].puffs
	_ok(same and a.size() > 0, "one number, one sky (%d clouds)" % a.size())
	_ok(other.size() == 0 or other[0].at != a[0].at, "control: another number, other clouds")
	_ok(a.size() <= 12 and Cumulus.clouds(7, {"count": 99}, BOX).size() <= Cumulus.MOST, "never more than told or than the most")
	var puffs_ok := true
	var held := true
	for c in a:
		puffs_ok = puffs_ok and c.puffs.size() <= Cumulus.PUFFS
		for j in c.puffs.size():
			var p := c.puffs[j]
			puffs_ok = puffs_ok and p.y >= 0.0 and p.w > 0.0
			held = held and c.bounds.has_point(Vector3(p.x, p.y, p.z))
	_ok(puffs_ok, "each cloud's puffs stand on its base, no more than its share")
	_ok(held, "a cloud's box holds every puff")
	var small := AABB(a[0].bounds.position, a[0].bounds.size * 0.2)
	var missed := false
	for j in a[0].puffs.size():
		var p := a[0].puffs[j]
		missed = missed or not small.has_point(Vector3(p.x, p.y, p.z))
	_ok(missed, "control: a box made too small misses a puff")
	var clear := 0.2 * 2.4 * 0.85
	var nearest := INF
	for s in 30:
		for c in Cumulus.clouds(s, VALUES, BOX):
			nearest = minf(nearest, Vector2(c.at.x, c.at.z).length())
	_ok(nearest >= clear, "the middle stays clear in thirty skies (nearest base %.2f m from it, %.2f m kept)" % [nearest, clear])
	var open := VALUES.duplicate()
	open["clear"] = 0.0
	var anywhere := INF
	for s in 30:
		for c in Cumulus.clouds(s, open, BOX):
			anywhere = minf(anywhere, Vector2(c.at.x, c.at.z).length())
	_ok(anywhere < clear, "control: told no clear middle, a cloud stands in it (%.2f m)" % anywhere)
	var deck := Cumulus.deck(a, VALUES, BOX)
	var in_deck := true
	for c in a:
		in_deck = in_deck and c.at.y >= deck.position.y - 0.001 and c.at.y <= deck.end.y
	_ok(in_deck and deck.position.y >= 0.38 and deck.position.y <= 0.52, "the deck holds every cloud from its lowest base")
	_ok(Cumulus.deck([], VALUES, BOX).size == Vector3.ZERO, "control: with no clouds the deck is empty")
	var wind := Cumulus.wind_of(7, VALUES)
	var half := Cumulus.half_of(BOX, VALUES)
	var on_deck := true
	var faded := 1.0
	var whole := 0.0
	for k in 400:
		var at := Cumulus.at_time(a[0], float(k) * 5.0, wind, BOX, half)
		on_deck = on_deck and absf(at.x) <= half + 0.001 and absf(at.z) <= half + 0.001
		var f := Cumulus.fade_at(at, BOX, half, 0.3)
		faded = minf(faded, f)
		whole = maxf(whole, f)
	_ok(on_deck and absf(wind.length() - 0.008) < 0.0001, "a drifting cloud stays on the deck, round and round")
	_ok(faded < 0.05 and whole > 0.99, "faded out at the deck's edge, whole in its middle (%.2f, %.2f)" % [faded, whole])
	_ok(Cumulus.at_time(a[0], 500.0, Vector2.ZERO, BOX, half) == a[0].at, "control: in still air it stays where it stood")
	var cumulus := _mean_heap(Cumulus.clouds(7, VALUES, BOX))
	var tall := VALUES.duplicate()
	tall["shape"] = "towering"
	var towering := _mean_heap(Cumulus.clouds(7, tall, BOX))
	_ok(towering > cumulus * 1.4, "the kind of cloud is its data: towering heaps higher than cumulus (%.3f m, %.3f m)"
		% [towering, cumulus])
	var unknown := VALUES.duplicate()
	unknown["shape"] = "no such kind"
	_ok(is_equal_approx(_mean_heap(Cumulus.clouds(7, unknown, BOX)), cumulus),
		"control: a kind data/billows/ has not is the default kind")
	var turned := VALUES.duplicate()
	turned["count"] = 40
	var rings := 0
	for r: Variant in Cumulus.shape_of(turned)["rings"]:
		rings += int((r as Dictionary)["count"])
	_ok(rings == Cumulus.PUFFS, "the default kind's rings fill a cloud's puffs (%d)" % rings)
	print("cumulus_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
