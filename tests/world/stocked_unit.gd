extends "res://tests/unit_ok_case.gd"

## stocked_unit - flat things kept in a hollow one while some are taken out and put back ([Stocked]), with no tree, on letters in
## a tin and in a drawer, kept by a row of their own (made here):
##
## - they stand upright where the tin is tall enough, on their long sides where it is only wide enough, and lie flat where
##   neither; under a lid they need their whole height (the control: open, the same walls do);
## - in a file, all of them are somewhere once, those taken stand apart from one another's places and clear of the leaning end,
##   and those looked at have places of their own;
## - in piles, each taken is on top of what is left when it is taken, and nothing put back lies on one still to be taken;
## - one pile, with one put back before another is taken, is filed on edge instead (the control: the last one put back is not);
## - the same from the same seed.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=stocked_unit`)

const LETTER := Vector2(0.11, 0.22)
const THICK := 0.0008
const ROW := {"label": "Letters", "blurb": "Letters kept in a tin.", "looked_at": 3,
	"open": {"file": {"pitch": 0.002, "fills": 0.4, "leans": 3}, "rise": 0.0004},
	"lidded": {"file": {}}, "piles": {"full": 0.5}}


func _init() -> void:
	var stand := Basis(Vector3(1, 0, 0), PI * 0.5)
	var none := PackedByteArray([0, 0, 0])
	var tall := _tin(Vector3(0.14, 0.2, 0.3))
	_ok(_stock(tall).way_for(false, none) == "upright", "a tall tin's letters stand")
	_ok(_stock(tall, true).way_for(false, none) == "flat",
		"under a lid they need their whole height (control: open, the same tin's stand)")
	_ok(_stock(_tin(Vector3(0.24, 0.12, 0.3))).way_for(false, none) == "sideways", "a low wide one's stand on their long sides")
	_ok(_stock(_tin(Vector3(0.12, 0.03, 0.24))).way_for(false, none) == "flat", "a shallow one's lie flat")

	for seed in 40:
		_filed(_stock(tall), stand, seed)
		_heaped(_stock(_tin(Vector3(0.4, 0.06, 0.5))), PackedByteArray([0, 1, 0, 1, 0]), stand, seed)

	var under := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.0))
	_ok(_over(under, [under.translated(Vector3(0.0, THICK, 0.0))] as Array[Transform3D]) == 1,
		"control: a letter put on another lies over it")

	var single := _stock(_tin(Vector3(0.13, 0.16, 0.24)))
	_ok(single.way_for(true, PackedByteArray([1, 0])) == "upright",
		"one pile with a letter put back before another is taken is filed")
	_ok(single.way_for(true, PackedByteArray([0, 1])) == "piles", "control: one whose last letter goes back is a pile")
	print("stocked_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _tin(size: Vector3) -> AABB:
	return AABB(Vector3(-size.x * 0.5, 0.002, -size.z * 0.5), size)


func _stock(room: AABB, lidded := false) -> Stocked:
	return Stocked.new(ROW, room, LETTER, THICK, lidded)


func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng


func _filed(stock: Stocked, stand: Basis, seed: int) -> void:
	var backs := PackedByteArray([0, 1, 0])
	var count := maxi(stock.wanted("upright", 3), 3)
	var kept := stock.kept("upright", count, backs, stand, _rng(seed))
	var seen := {}
	for list: Array[Transform3D] in [kept.taken, kept.looked, kept.rest]:
		for xf in list:
			seen[roundi(xf.origin.z * 100000.0)] = true
	_held(seen.size() == count and kept.taken.size() == 3 and kept.looked_kept, "seed %d: %d letters filed, each once (%d)"
		% [seed, count, seen.size()])
	var upright := kept.taken.all(func(xf: Transform3D) -> bool: return absf(xf.basis.y.y) < 0.02)
	_held(upright, "seed %d: one taken leans with the end of the file" % seed)
	var again := stock.kept("upright", count, backs, stand, _rng(seed))
	_held(again.taken == kept.taken and again.rest == kept.rest, "seed %d: filed another way the second time" % seed)


## Takes the letters in order, each put back where [member Stocked.Kept.back_at] says, and asks that nothing lies over one as it
## goes.
func _heaped(stock: Stocked, backs: PackedByteArray, stand: Basis, seed: int) -> void:
	var count := stock.wanted("piles", backs.size())
	var kept := stock.kept("piles", count, backs, stand, _rng(seed))
	_held(kept.taken.size() + kept.rest.size() + (kept.looked.size() if kept.looked_kept else 0) == count and kept.piled,
		"seed %d: %d letters in piles, each once" % [seed, count])
	var lying: Array[Transform3D] = kept.rest.duplicate()
	lying.append_array(kept.taken)
	if kept.looked_kept:
		lying.append_array(kept.looked)
	for k in backs.size():
		var xf := kept.taken[k]
		lying.erase(xf)
		_held(_over(xf, lying) == 0, "seed %d: letter %d is taken from under %d" % [seed, k, _over(xf, lying)])
		if backs[k] == 1:
			lying.append(Transform3D(Basis(Vector3.UP, kept.back_turn), kept.back_at))


## How many of [param lying] lie over one at [param xf].
func _over(xf: Transform3D, lying: Array[Transform3D]) -> int:
	return lying.filter(func(o: Transform3D) -> bool:
		return o.origin.y > xf.origin.y and Vector2(o.origin.x - xf.origin.x, o.origin.z - xf.origin.z).length() < 0.05).size()


## Counts a fault of a sweep without a line for each that passes.
func _held(ok: bool, what: String) -> void:
	if not ok:
		_ok(false, what)
