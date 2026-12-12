extends "res://tests/unit_ok_case.gd"

## wash_law_unit - the wash as a stepped law on a pile (data/laws/wash.json, [GroupLaws], [Pile]), for 24 cards over 26 s (the
## shortest wash a shuffle draws) and three seeds, its numbers the law's own. No renderer. It holds:
##
## - every card is at its own rest at the start and at slot `to`'s rest at the end, to a tenth of a millimeter, and the `to`s are
##   a reordering that keeps the top card on top;
## - no card moves more than 2.5 cm between two moments a sixtieth of a second apart;
## - from 2.4 s to the gather every card's middle stays in the room the law takes (CONTROL: with `k` held to 1 a card leaves
##   it);
## - when the hands stop, nine cards in ten lie more than 4 cm from the middle;
## - two cards whose outlines cross (one's middle inside the other) never lie at the very same height (CONTROL: the same law
##   with no settle, every card on the floor, lays two crossing cards at one height);
## - the same seed gives the same tables, and a shorter wash from the same seed (a whole number of steps long, as this one) is
##   the same wash to the bit until its hands stop.
##
## The second thing, tests/fixtures/laws/stir.json (tiles in a grid stirred by one point and left where they stop): the point
## moves tiles, and two tiles whose outlines cross never lie at one height (CONTROL: with no settle they do).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=wash_law_unit`)

const STIR := "res://tests/fixtures/laws/stir.json"
const MANY := 24
const D := 26.0
const RATE := 60.0


func _initialize() -> void:
	print("wash_law_unit")
	var law := Data.read("laws", "wash")
	_ok(GroupLaws.why_not(law).is_empty(), "the wash is not refused (%s)" % GroupLaws.why_not(law))
	var takes := GroupLaws.takes_of(law, {})
	var thick := float(takes["thick"])
	var rests := _stack(MANY, thick)
	var ends := true
	var reorders := true
	var smooth := 0.0
	var roomy := true
	var spread := 1.0
	var apart := true
	for seed: int in [1, 2, 3]:
		var tr := GroupLaws.baked(law, MANY, D, seed)
		var seen := {}
		for i in MANY:
			seen[tr.to[i]] = true
			ends = ends and GroupLaws.pose(tr, i, 0.0, rests).origin.distance_to(rests[i].origin) < 1e-4
			ends = ends and GroupLaws.pose(tr, i, D, rests).origin.distance_to(rests[tr.to[i]].origin) < 1e-4
			for f in range(1, int(D * RATE) + 1):
				var a := GroupLaws.pose(tr, i, float(f - 1) / RATE, rests).origin
				var b := GroupLaws.pose(tr, i, float(f) / RATE, rests).origin
				smooth = maxf(smooth, a.distance_to(b))
		reorders = reorders and seen.size() == MANY and tr.to[MANY - 1] == MANY - 1
		roomy = roomy and _in_room(tr, rests, takes)
		var ms := float(takes["mixed"]) * D
		var out := 0
		for i in MANY:
			var p := GroupLaws.pose(tr, i, ms, rests).origin
			out += 1 if Vector2(p.x, p.z).length() > 0.04 else 0
		spread = minf(spread, float(out) / float(MANY))
		apart = apart and _apart(tr, rests, takes, 2.4, ms)
	_ok(ends, "every card at its own rest at the start and at its slot's at the end")
	_ok(reorders, "the slots are a reordering that keeps the top card on top")
	_ok(smooth < 0.025, "no card moves more than 2.5 cm in a sixtieth (most %.4f m)" % smooth)
	_ok(roomy, "from 2.4 s to the gather every card's middle stays in the room")
	_ok(spread >= 0.9, "when the hands stop nine in ten lie over 4 cm out (%.2f)" % spread)
	_ok(apart, "two cards whose outlines cross never lie at one height")

	var held := law.duplicate(true)
	for term: Dictionary in held["terms"]:
		if term["name"] == "k":
			term["formula"] = "1"
	_ok(not _in_room(GroupLaws.baked(held, MANY, D, 1), rests, takes), "control: with k held to 1 a card leaves the room")
	var flat := _unsettled(law)
	_ok(not _apart(GroupLaws.baked(flat, MANY, D, 1), rests, takes, 2.4, float(takes["mixed"]) * D),
		"control: with no settle two crossing cards lie at one height")

	var a := GroupLaws.baked(law, MANY, D, 4)
	var again := GroupLaws.baked(law, MANY, D, 4)
	_ok(a.chans == again.chans and a.to == again.to, "the same seed gives the same tables")
	var short := GroupLaws.baked(law, MANY, 22.0, 4)
	var same := true
	var stop := int(float(takes["mixed"]) * 22.0 * RATE) - 2
	for c: int in [1, 3, 4]:
		for i in MANY:
			var x: PackedFloat32Array = a.chans[c][i]
			var y: PackedFloat32Array = short.chans[c][i]
			for f in stop:
				same = same and x[f] == y[f]
	_ok(same, "a shorter wash from the same seed is the same wash until its hands stop")
	_stir()
	quit(1 if _fails > 0 else 0)


## The second thing: tiles stirred by a point, held apart by the pile (control: not, with no settle).
func _stir() -> void:
	var stir: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STIR))
	_ok(GroupLaws.why_not(stir).is_empty(), "the stir is not refused (%s)" % GroupLaws.why_not(stir))
	var takes := GroupLaws.takes_of(stir, {})
	var rests: Array[Transform3D] = []
	for i in 25:
		rests.append(Transform3D.IDENTITY)
	var tr := GroupLaws.baked(stir, 25, 4.0, 1)
	var moved := 0
	for i in 25:
		var a := GroupLaws.pose(tr, i, 0.0, rests).origin
		var b := GroupLaws.pose(tr, i, 4.0, rests).origin
		moved += 1 if Vector2(a.x - b.x, a.z - b.z).length() > 0.01 else 0
	_ok(moved >= 4, "the point moves the tiles it meets (%d of 25 moved)" % moved)
	_ok(_apart(tr, rests, takes, 0.0, 4.0), "two stirred tiles whose outlines cross never lie at one height")
	_ok(not _apart(GroupLaws.baked(_unsettled(stir), 25, 4.0, 1), rests, takes, 0.0, 4.0),
		"control: with no settle two stirred tiles lie at one height")


## [param law] with no settle: what it reads of the pile is 0.
static func _unsettled(law: Dictionary) -> Dictionary:
	var out := law.duplicate(true)
	out.erase("settle")
	for term: Dictionary in out["terms"]:
		for w: String in ["lies", "tip", "lean"]:
			term["formula"] = String(term["formula"]).replace(w, "0")
	return out


## [param many] rests stacked [param thick] apart.
static func _stack(many: int, thick: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in many:
		out.append(Transform3D(Basis(), Vector3(0.0, float(i) * thick, 0.0)))
	return out


## Whether every member's middle stays in the room [param takes] says from 2.4 s to the gather.
static func _in_room(tr: GroupLaws.Tracks, rests: Array[Transform3D], takes: Dictionary) -> bool:
	var g0 := float(takes["mixed"]) * tr.secs + float(takes["wait"])
	var rx := float(takes["room_x"])
	var rz := float(takes["room_z"])
	var f := 2.4
	while f < g0:
		for i in tr.many:
			var p := GroupLaws.pose(tr, i, f, rests).origin
			if pow(p.x / rx, 2.0) + pow(p.z / rz, 2.0) > 1.0 + 1e-3:
				return false
		f += 0.1
	return true


## Whether, at 40 moments from [param from] to [param to], no two members whose outlines cross (one's middle inside the other's)
## lie at the very same height.
static func _apart(tr: GroupLaws.Tracks, rests: Array[Transform3D], takes: Dictionary, from: float, to: float) -> bool:
	var size := Vector2(float(takes["wide"]), float(takes["long"]))
	var half := 2e-5
	for k in 40:
		var t := lerpf(from, to, float(k) / 39.0)
		var at: Array[Vector3] = []
		var turn: Array[float] = []
		for i in tr.many:
			var xf := GroupLaws.pose(tr, i, t, rests)
			at.append(xf.origin)
			turn.append(xf.basis.get_euler().y)
		for a in tr.many:
			for b in range(a + 1, tr.many):
				var pa := Vector2(at[a].x, at[a].z)
				var pb := Vector2(at[b].x, at[b].z)
				if (Pile._holds(pa, turn[a], size, pb) or Pile._holds(pb, turn[b], size, pa)) \
						and absf(at[a].y - at[b].y) < half:
					return false
	return true
