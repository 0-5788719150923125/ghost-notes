extends "res://tests/unit_ok_case.gd"

## group_laws_unit - a law worked for each member of a group ([GroupLaws]), on the cut and the riffle of data/laws/, a fan made
## here (tests/fixtures/laws/fan.json: an arc opened and gathered, no reordering) and a merge on the riffle's order that is no
## riffle (tests/fixtures/laws/merge.json: a row parted into two and pushed together into one). For each, over 2, 7 and 52
## members and three seeds, it holds:
##
## - every member is at its own rest at the start and at slot `to`'s rest at the end, to a tenth of a millimeter;
## - the same seed gives the same tables twice;
## - no member moves more than 5 cm between two moments a sixtieth of a second apart.
##
## And: the cut reorders its members and the fan keeps theirs; the riffle and the merge (an `order`, `interleave`) reorder and
## keep each half's own order; a refused law is refused with why - two members sent to one slot (the control: the same law
## sending each to its own is not), a term past its length, a term named as a constant, an order there is not, a term named as
## a name its order hands, a number taken under a name its order hands (the control: one taken under the order's own number,
## inside its range, is not) or past the range of the order's own number of that name; an order's number set past its range
## is held to it (a cut asked at five times the group still reorders it).
##
## Stepped: a term reading `was_NAME` reads its value a step before, its `starts` value at the first step; a row of tiles pushed
## by a moving point (tests/fixtures/laws/push.json, settled by a pile) gathers every tile the point passes at the point, and
## the gathered tiles lie on each other, a tile's thickness apart (the control: the same law with no settle lays them all on the
## floor); a move past the most is refused, saying how much shorter it must be; a stack settled by a pile reads what lies under
## each member at its first moment (the control: with the first settle turned off, the sixth member starts five thicknesses
## low).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=group_laws_unit`)

const FAN := "res://tests/fixtures/laws/fan.json"
const MERGE := "res://tests/fixtures/laws/merge.json"
const PUSH := "res://tests/fixtures/laws/push.json"


func _initialize() -> void:
	print("group_laws_unit")
	var cut := Data.read("laws", "cut")
	var fan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FAN))
	var riffle := Data.read("laws", "riffle")
	var merge: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MERGE))
	for law: Dictionary in [cut, fan, riffle, merge]:
		_holds(law)
	for law: Dictionary in [riffle, merge]:
		var halves := 0
		var out := 0
		for seed in range(1, 21):
			var tr := GroupLaws.baked(law, 52, 2.0, seed)
			var cut_at := int(GroupLaws.ordered("interleave", 52, seed, GroupLaws.takes_of(law, {}))["cut"])
			var kept_order := true
			for i in range(1, 52):
				if i != cut_at and tr.to[i] <= tr.to[i - 1]:
					kept_order = false
				out += 1 if tr.to[i] != i else 0
			halves += 1 if kept_order else 0
		_ok(halves == 20 and out > 20 * 30, "%s: interleaves (%d of 20 keep each half's order, %d members moved)"
			% [String(law["label"]), halves, out])
	var t := GroupLaws.baked(cut, 52, 1.2, 5)
	var moved := 0
	for i in 52:
		moved += 1 if t.to[i] != i else 0
	var kept := GroupLaws.baked(fan, 52, 2.0, 5)
	var same := true
	for i in 52:
		same = same and kept.to[i] == i
	_ok(moved > 40 and same, "the cut reorders its members (%d of 52 move) and the fan keeps theirs" % moved)

	var pair := {"label": "Pairs", "blurb": "",
		"terms": [{"name": "to", "formula": "floor(i / 2)"}, {"name": "mix", "formula": "u"}]}
	var why := GroupLaws.why_not(pair)
	_ok(why.contains("slot"), "a law sending two members to one slot is refused (%s)" % why)
	var each := {"label": "Pairs", "blurb": "",
		"terms": [{"name": "to", "formula": "many - 1 - i"}, {"name": "mix", "formula": "u"}]}
	_ok(GroupLaws.why_not(each).is_empty(), "control: the same law sending each member to its own slot is not")
	var long := {"label": "Long", "blurb": "",
		"terms": [{"name": "y", "formula": "0.01 * sin(tau * u) + 0.01 * sin(2 * tau * u) + 0.01 * sin(3 * tau * u)"}]}
	var as_e := {"label": "E", "blurb": "", "terms": [{"name": "e", "formula": "u"}]}
	_ok(GroupLaws.why_not(long).contains("characters") and GroupLaws.why_not(as_e).contains("\"e\""),
		"a term past its length and a term named as a constant are refused, naming them")
	var nowhere := {"label": "Nowhere", "blurb": "", "order": "stack", "terms": [{"name": "mix", "formula": "u"}]}
	var own_to := {"label": "Own", "blurb": "", "order": "interleave",
		"terms": [{"name": "to", "formula": "i"}, {"name": "mix", "formula": "u"}]}
	_ok(GroupLaws.why_not(nowhere).contains("stack") and GroupLaws.why_not(own_to).contains("\"to\""),
		"an order there is not, and a term named as a name its order hands, are refused (%s; %s)"
			% [GroupLaws.why_not(nowhere), GroupLaws.why_not(own_to)])
	var row := {"label": "Cut", "type": "number", "default": 0.5, "range": [0.3, 0.7]}
	var takes_cut := {"label": "T", "blurb": "", "order": "interleave", "takes": {"cut": row},
		"terms": [{"name": "mix", "formula": "u"}]}
	var takes_mid := {"label": "T", "blurb": "", "order": "interleave", "takes": {"middle": row},
		"terms": [{"name": "mix", "formula": "u"}]}
	var wide_mid := takes_mid.duplicate(true)
	wide_mid["takes"]["middle"]["range"] = [0.0, 5.0]
	_ok(GroupLaws.why_not(takes_cut).contains("\"cut\"") and GroupLaws.why_not(wide_mid).contains("\"middle\""),
		"a number taken under a name the order hands, or past the order's own range, is refused (%s; %s)"
			% [GroupLaws.why_not(takes_cut), GroupLaws.why_not(wide_mid)])
	_ok(GroupLaws.why_not(takes_mid).is_empty(), "control: the order's own number taken inside its range is not refused")
	var far := GroupLaws.ordered("interleave", 7, 1, {"middle": 5.0})
	var landed := {}
	for v: float in (far["to"] as PackedFloat32Array):
		landed[int(v)] = true
	_ok(landed.size() == 7 and int(far["cut"]) < 7, "a cut asked past its range is held to it (cut %d of 7)" % int(far["cut"]))
	_stepped()
	quit(1 if _fails > 0 else 0)


## A stepped law: `was_NAME`, a pile settling a row of tiles pushed together, and the most.
func _stepped() -> void:
	var count := {"label": "Count", "blurb": "", "starts": {"n": 5},
		"terms": [{"name": "n", "formula": "was_n + 1"}, {"name": "y", "formula": "n * 0.001"}]}
	var c := GroupLaws.baked(count, 1, 1.0, 1)
	var y0 := float((c.chans[2][0] as PackedFloat32Array)[0])
	var y10 := float((c.chans[2][0] as PackedFloat32Array)[10])
	_ok(is_equal_approx(y0, 0.006) and is_equal_approx(y10, 0.016),
		"was_n reads n a step before, its starts value at the first (y %.3f, then %.3f ten steps on)" % [y0, y10])
	var push: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PUSH))
	_ok(GroupLaws.why_not(push).is_empty(), "the push is not refused (%s)" % GroupLaws.why_not(push))
	var nobody := GroupLaws.baked(push, 0, 1.0, 1)
	_ok(nobody.many == 0 and nobody.to.is_empty(), "a pile of none is worked into no tables")
	var many := 7
	var d := 2.0
	var tr := GroupLaws.baked(push, many, d, 1)
	var rests: Array[Transform3D] = []
	for i in many:
		rests.append(Transform3D.IDENTITY)
	var end_px := 0.05 + many * 0.02
	var gathered := true
	var heights: Array[float] = []
	for i in many:
		var at := GroupLaws.pose(tr, i, d, rests).origin
		gathered = gathered and absf(at.x - (end_px + 0.015)) < 0.001
		heights.append(at.y)
	heights.sort()
	var apart := 1.0
	for k in range(1, many):
		apart = minf(apart, heights[k] - heights[k - 1])
	_ok(gathered, "every tile the point passes is gathered at the point")
	_ok(apart > 0.004 - 1e-5, "the gathered tiles lie on each other, a tile's thickness apart (at least %.4f m)" % apart)
	var loose := push.duplicate(true)
	loose.erase("settle")
	(loose["terms"] as Array)[5] = {"name": "y", "formula": "0"}
	var flat := GroupLaws.baked(loose, many, d, 1)
	var flat_top := 0.0
	for i in many:
		flat_top = maxf(flat_top, GroupLaws.pose(flat, i, d, rests).origin.y)
	_ok(flat_top < 0.004, "control: with no settle the same tiles all lie on the floor (highest %.4f m)" % flat_top)
	var long := GroupLaws.too_long(push, 2000, 60.0)
	_ok(long.contains("shorter") and GroupLaws.too_long(push, many, d).is_empty(),
		"a move past the most is refused, saying how much shorter (%s)" % long)
	var stack := {"label": "Stack", "blurb": "", "settle": "pile",
		"takes": {"thick": {"label": "Thickness", "type": "number", "default": 0.004, "range": [0.0005, 0.02]}},
		"terms": [{"name": "layer", "formula": "i"}, {"name": "y", "formula": "lies - i * thick"}]}
	var first := float((GroupLaws.baked(stack, 7, 0.5, 1).chans[2][5] as PackedFloat32Array)[0])
	GroupLaws.settle_first = false
	var lagged := float((GroupLaws.baked(stack, 7, 0.5, 1).chans[2][5] as PackedFloat32Array)[0])
	GroupLaws.settle_first = true
	_ok(absf(first) < 1e-4, "a stack reads what lies under each member at its first moment (the sixth off by %.4f m)" % first)
	_ok(absf(lagged + 0.02) < 1e-4, "control: with the first settle off the sixth starts five thicknesses low (%.4f m)" % lagged)


## Law [param law]'s properties over 2, 7 and 52 members and three seeds.
func _holds(law: Dictionary) -> void:
	var name := String(law["label"])
	_ok(GroupLaws.why_not(law).is_empty(), "%s: the law is not refused (%s)" % [name, GroupLaws.why_not(law)])
	var ends := 0.0
	var jump := 0.0
	var again := true
	for many: int in [2, 7, 52]:
		var rests: Array[Transform3D] = []
		for i in many:
			rests.append(Transform3D(Basis(Vector3.UP, 0.01 * float(i % 3)), Vector3(0.0, 0.0003 * float(i), 0.0)))
		for seed: int in [1, 2, 3]:
			var d := 1.5
			var t := GroupLaws.baked(law, many, d, seed)
			var t2 := GroupLaws.baked(law, many, d, seed)
			again = again and t.to == t2.to and str(t.chans) == str(t2.chans)
			for i in many:
				ends = maxf(ends, GroupLaws.pose(t, i, 0.0, rests).origin.distance_to(rests[i].origin))
				ends = maxf(ends, GroupLaws.pose(t, i, d, rests).origin.distance_to(rests[t.to[i]].origin))
				var was := GroupLaws.pose(t, i, 0.0, rests).origin
				for f in range(1, int(d * 60.0) + 1):
					var at := GroupLaws.pose(t, i, float(f) / 60.0, rests).origin
					jump = maxf(jump, at.distance_to(was))
					was = at
	_ok(ends < 0.0001,
		"%s: every member at its rest at the start and at its slot's at the end (off %.4f mm)" % [name, ends * 1000.0])
	_ok(again, "%s: the same seed gives the same tables twice" % name)
	_ok(jump < 0.05, "%s: no member moves more than 5 cm in a sixtieth of a second (at most %.1f mm)" % [name, jump * 1000.0])
