extends RefCounted
class_name LaidFlat

## LaidFlat - a few flat things of one size laid out to be looked at, as a row of `data/lays/` ([constant SCHEMA]) says they are:
## which shapes a lay may take (each a formula for where its members lie), what it lies on, and how piles are made. A lay is its
## things' places, in order (`[{pos, yaw, face}]`: meters on the top, radians, up or down).
##
## Two ways to one: drawn ([method drawn], a shape picked for how many there are; [method piled], where some lie stacked, swept
## out or sideways), or given, each place's own `x` and `z` ([method given]). Whoever made it, a lay is judged the same way
## ([method troubles]): on what it lies on, whole in the picture, clear of the rectangle kept for something else. One given with
## any trouble is not used; one drawn that would leave the picture is laid in its fallback shape.
##
## A place may say (all optional): `comes` - drawn, dealt, swept (one waterfall with the swept ones next to it) or searched;
## `lies` - upright or sideways; `on` - on the one before, shifted back so that one's foot still shows; `destination` - "stack"
## for a squared pile, "box" for one nothing is laid on; `x`, `z`, `yaw` (degrees) and `face`.
##
## A view is `{camera: Transform3D, fov}` ([method Cameras.project]). Pure, any thread. Test: tests/world/laid_flat_unit.gd,
## tests/world/table_positions_check.gd.

const METERS := {"type": "number", "min": -5.0, "max": 5.0}
const HAND := {"type": "record", "default": {"off": 0.0, "turn": 0.0}, "blurb": "How far off true a hand leaves one.", "fields": {
	"off": {"type": "number", "min": 0.0, "max": 0.2, "required": true, "blurb": "Aside and along (meters, either way)."},
	"turn": {"type": "number", "min": 0.0, "max": 45.0, "required": true, "blurb": "Turned (degrees, either way)."}}}
const FORMULA := {"formula": {"type": "text", "required": true, "blurb": "Its formula ([Formula])."}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What is laid, and on what."},
	"blurb": {"type": "text", "required": true, "blurb": "How it lies, in a sentence."},
	"size": {"type": "list", "of": METERS, "required": true, "blurb": "One thing, across and deep (meters)."},
	"on": {"type": "record", "required": true, "blurb": "What they lie on.", "fields": {
		"size": {"type": "list", "of": METERS, "required": true, "blurb": "Across and deep (meters)."},
		"middle": {"type": "list", "of": METERS, "required": true, "blurb": "Where its middle is (x, z)."},
		"hem": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0, "blurb": "How much of its edge they keep off."}}},
	"clear": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
		"blurb": "The space kept round what stands beside them (meters)."},
	"gap": {"type": "list", "of": {"type": "number", "min": 0.1, "max": 10.0}, "required": true,
		"blurb": "From one's middle to the next's, drawn between these (its own widths)."},
	"shapes": {"type": "map", "required": true, "blurb": "The shapes a lay may take, one picked of those its count allows.",
		"of": {
		"type": "record", "fields": {
			"least": {"type": "count", "default": 0, "blurb": "The fewest it is for."},
			"counts": {"type": "list", "of": {"type": "count"}, "default": [],
				"blurb": "The only counts it is for; any where empty."},
			"draws": {"type": "map", "of": {"type": "list", "of": {"type": "number"}}, "default": {},
				"blurb": "Numbers of its own, drawn between two, that its formulas read by name."},
			"row": {"type": "record", "fields": FORMULA, "default": {"formula": "0"},
				"blurb": "Which row the `i`th of `n` is in, the farthest 0."},
			"x": {"type": "record", "fields": FORMULA, "default": {"formula": "(k - (many - 1) * 0.5) * gap"},
				"blurb": "Where it lies across: the `k`th of `many` in its `row`."},
			"z": {"type": "record", "fields": FORMULA, "default": {"formula": "0"},
				"blurb": "Where it lies toward the viewer; it may read `x`."},
			"turn": {"type": "record", "fields": FORMULA, "default": {"formula": "0"},
				"blurb": "How far it is turned (radians), by the `x` it is left at."}}}},
	"fallback": {"type": "key", "required": true,
		"blurb": "The shape a lay takes where the one drawn is too wide or leaves the picture."},
	"widest": {"type": "number", "min": 0.0, "max": 5.0, "required": true,
		"blurb": "Wider than this in one row, it takes the fallback."},
	"split": {"type": "record", "blurb": "A long one laid as the fallback now and then, on a number of its own.", "fields": {
		"of": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "The shapes that may be."},
		"least": {"type": "count", "default": 0, "blurb": "The fewest it may happen to."},
		"chance": {"type": "record", "fields": FORMULA, "default": {"formula": "0"}, "blurb": "How often, by `n`."},
		"salt": {"type": "key", "default": "split", "blurb": "What its number is drawn under."}}},
	"hand": HAND,
	"piles": {"type": "record", "blurb": "How stacked and swept ones lie.", "fields": {
		"gap": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0, "blurb": "Between two piles (meters)."},
		"one": {"type": "number", "min": -5.0, "max": 5.0, "default": 0.0, "blurb": "Where one row of piles lies (z)."},
		"two": {"type": "number", "min": -5.0, "max": 5.0, "default": 0.0, "blurb": "Where the farther of two begins (z)."},
		"before": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
			"blurb": "Laid in front of something, how far past the space kept round it (meters)."},
		"step": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
			"blurb": "A stacked one lies this far behind the one under it."},
		"tight": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0, "blurb": "...and in a squared pile."},
		"lift": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.0,
			"blurb": "How much higher each in a squared pile lies."},
		"sweep": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
			"blurb": "A swept one lies this far along from the one before."},
		"bow": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
			"blurb": "Swept in an arc, how much each step from its middle comes nearer."},
		"bow_turn": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0, "blurb": "...and turns (radians)."},
		"hand": HAND}}}}

## How one may be said to come, and to lie.
const COMES := ["drawn", "dealt", "swept", "searched"]
const LIES := ["upright", "sideways"]
## A quarter turn, as a sideways one lies: clockwise seen from above.
const SIDEWAYS := -PI * 0.5
## How much higher each laid one lies than the one before (meters).
const HAIR := 0.0002
## How far a lay may step aside from what stands on its place ([method stepped_clear]), and the step it is searched in (meters).
const STEP_MOST := 0.4
const STEP := 0.02


## A shape, its formulas compiled.
class Shape extends RefCounted:
	var key := ""
	var least := 0
	var counts := PackedInt32Array()
	var draws: Dictionary[String, Vector2] = {}
	var row: Array = []
	var x: Array = []
	var z: Array = []
	var turn: Array = []
	## Whether it turns its members at all.
	var turns := false

	func fits(n: int) -> bool:
		return n >= least and (counts.is_empty() or counts.has(n))


## Things lying together: one alone, a stack or a sweep, by their places' indices.
class Heap extends RefCounted:
	var kind := "single"
	var of := PackedInt32Array()
	## Where each lies about the pile's middle (`[Vector2 across and deep, turn, squared]`), and the room it takes.
	var offs: Array = []
	var size := Vector2.ZERO


var size := Vector2.ONE
var top := Rect2()
var hem := 0.0
var clear := 0.0
var _gap := Vector2.ONE
var _shapes: Array[Shape] = []
var _fallback: Shape
var _widest := 0.0
var _split: Dictionary = {}
var _split_chance: Array = []
var _hand: Dictionary = {}
var _piles: Dictionary = {}
static var _read: Dictionary[String, LaidFlat] = {}
static var _lock := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	var fields: Dictionary = SCHEMA["fields"]
	size = _pair(row["size"])
	var on: Dictionary = row["on"]
	top = Rect2(_pair(on["middle"]) - _pair(on["size"]) * 0.5, _pair(on["size"]))
	hem = float(on["hem"])
	clear = float(row["clear"])
	_gap = _pair(row["gap"])
	for k: String in (row["shapes"] as Dictionary):
		var s := _shape(k, (row["shapes"] as Dictionary)[k])
		_shapes.append(s)
		if k == String(row["fallback"]):
			_fallback = s
	_widest = float(row["widest"])
	_split = Schema.filled(row.get("split", {}), fields["split"])
	_split_chance = _formula(_split["chance"], ["n"])
	_hand = row["hand"]
	_piles = Schema.filled(row.get("piles", {}), fields["piles"])


## The lays of `data/lays/`[param key], read once.
static func of(key: String) -> LaidFlat:
	_lock.lock()
	var out: LaidFlat = _read.get(key)
	if out == null:
		out = LaidFlat.new(Data.read("lays", key))
		_read[key] = out
	_lock.unlock()
	return out


static func _pair(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))


static func _shape(key: String, row: Dictionary) -> Shape:
	var s := Shape.new()
	s.key = key
	s.least = int(row["least"])
	s.counts = PackedInt32Array(row["counts"])
	for d: String in (row["draws"] as Dictionary):
		s.draws[d] = _pair((row["draws"] as Dictionary)[d])
	var knows := PackedStringArray(["i", "n", "gap", "wide", "deep"])
	knows.append_array(PackedStringArray(s.draws.keys()))
	s.row = _formula(row["row"], knows)
	knows.append_array(["row", "k", "many"])
	s.x = _formula(row["x"], knows)
	knows.append("x")
	s.z = _formula(row["z"], knows)
	s.turn = _formula(row["turn"], knows)
	s.turns = String((row["turn"] as Dictionary)["formula"]) != "0"
	return s


static func _formula(told: Dictionary, names: PackedStringArray) -> Array:
	var text := String(told["formula"])
	var got := Formula.compile(text, names)
	if not bool(got["ok"]):
		push_error("ghost: a lay's formula \"%s\": %s" % [text, got["error"]])
		return [[Formula.NUM, 0.0]]
	return got["code"]


# --- drawn


## [param n] laid in a shape picked by [param rng] from those so many may take, each a hair off true as a hand lays it, clear of
## [param keep] (a rectangle, x by z) and whole in [param view]. What is drawn from [param rng] is the same whether or not the
## lay ends up in its fallback.
func drawn(n: int, rng: RandomNumberGenerator, view: Dictionary, keep: Rect2) -> Array:
	if n <= 0:
		return []
	var gap := size.x * rng.randf_range(_gap.x, _gap.y)
	var fit := _shapes.filter(func(s: Shape) -> bool: return s.fits(n))
	var shape: Shape = fit[rng.randi_range(0, fit.size() - 1)]
	if n * gap > _widest:
		shape = _fallback
	elif (_split["of"] as Array).has(shape.key) and n >= int(_split["least"]):
		var split := RandomNumberGenerator.new()
		split.seed = hash([rng.seed, String(_split["salt"])])
		if split.randf() < Formula.run(_split_chance, {"n": float(n)}):
			shape = _fallback
	var vars := _vars(shape, n, gap, rng)
	var hand := _hands(n, rng, _hand)
	var out := _shaped(shape, vars, hand, keep)
	if shape != _fallback and not in_view(out, view):
		out = _shaped(_fallback, _vars(_fallback, n, gap, rng), hand, keep)
	return out


func _vars(shape: Shape, n: int, gap: float, rng: RandomNumberGenerator) -> Dictionary:
	var vars := {"n": float(n), "gap": gap, "wide": float(size.x), "deep": float(size.y)}
	for d: String in shape.draws:
		vars[d] = rng.randf_range(shape.draws[d].x, shape.draws[d].y)
	return vars


## How a hand leaves [param n] of them: `[offset, turn]` each, the later a hair higher.
static func _hands(n: int, rng: RandomNumberGenerator, how: Dictionary) -> Array:
	var off := float(how["off"])
	var turn := float(how["turn"])
	var out: Array = []
	for i in n:
		out.append([Vector3(rng.randf_range(-off, off), (float(i) + 1.0) * HAIR, rng.randf_range(-off, off)),
			deg_to_rad(rng.randf_range(-turn, turn))])
	return out


func _shaped(shape: Shape, vars: Dictionary, hand: Array, keep: Rect2) -> Array:
	var n := hand.size()
	var row_of := PackedInt32Array()
	var many: Dictionary[int, int] = {}
	for i in n:
		vars["i"] = float(i)
		var r := int(Formula.run(shape.row, vars))
		row_of.append(r)
		many[r] = int(many.get(r, 0)) + 1
	var done: Dictionary[int, int] = {}
	var out: Array = []
	for i in n:
		var r := row_of[i]
		vars["i"] = float(i)
		vars["row"] = float(r)
		vars["k"] = float(done.get(r, 0))
		vars["many"] = float(many[r])
		done[r] = int(done.get(r, 0)) + 1
		vars["x"] = Formula.run(shape.x, vars)
		var pos := Vector3(float(vars["x"]), 0.0, Formula.run(shape.z, vars)) + ((hand[i] as Array)[0] as Vector3)
		var yaw := float((hand[i] as Array)[1])
		if shape.turns:
			vars["x"] = float(pos.x)
			yaw += Formula.run(shape.turn, vars)
		out.append({"pos": pos, "yaw": yaw, "face": "up"})
	return _stepped(out, keep)


## [param slots] moved off [param keep] by the least step back or aside that clears it ([method FlatLay.clear_of]).
func _stepped(slots: Array, keep: Rect2) -> Array:
	var off := FlatLay.clear_of(slots, size, keep)
	for sl: Dictionary in slots:
		sl["pos"] = (sl["pos"] as Vector3) + Vector3(off.x, 0.0, off.y)
	return slots


# --- in piles


## [param places] laid as the piles they make ([method piles_of]), in a row, or in two where one would leave the picture or what
## it lies on; a lay with nothing stacked, swept or sideways is [method drawn]. [param tall]: what stands in [param keep] hides
## what is behind it, so its whole column to the far edge is kept clear. [param before]: they lie in front of it.
func piled(places: Array, rng: RandomNumberGenerator, view: Dictionary, keep: Rect2, tall := false, before := false) -> Array:
	var n := places.size()
	var piles := piles_of(places)
	if piles.size() == n and not tall and not places.any(lies_sideways):
		return drawn(n, rng, view, keep)
	var arc := rng.randf() < 0.5
	for pile in piles:
		_shape_pile(pile, places, arc)
	var hand := _hands(n, rng, _piles["hand"])
	var front := keep.end.y + size.y * 0.5 + float(_piles["before"])
	if tall:
		keep = Rect2(keep.position.x, top.position.y, keep.size.x, keep.end.y - top.position.y)
	for rows: int in [1, 2]:
		var back := front if before else float(_piles["one"] if rows == 1 else _piles["two"])
		var out := _stepped(_in_rows(piles, hand, rows, n, back), keep)
		if rows == 2 or (in_view(out, view) and on_top(out)):
			return out
	return []


## Where each of [param pile] lies about its middle, and the room it takes.
func _shape_pile(pile: Heap, places: Array, arc: bool) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var half_way := float(pile.of.size() - 1) * 0.5
	for j in pile.of.size():
		var place: Dictionary = places[pile.of[j]]
		var squared := String(place.get("destination", "")) == "stack"
		var yaw := SIDEWAYS if lies_sideways(place) else 0.0
		var at := Vector2.ZERO
		if pile.kind == "stack":
			at = Vector2(0.0, -float(_piles["tight" if squared else "step"]) * float(j))
		elif pile.kind == "sweep":
			at = Vector2(float(_piles["sweep"]) * float(j), absf(float(j) - half_way) * float(_piles["bow"]) if arc else 0.0)
			if arc:
				yaw += -float(_piles["bow_turn"]) * (float(j) - half_way)
		pile.offs.append([at, yaw, squared])
		var half := size * 0.5 if absf(sin(yaw)) < 0.5 else Vector2(size.y, size.x) * 0.5
		lo = lo.min(at - half)
		hi = hi.max(at + half)
	for o: Array in pile.offs:
		o[0] = (o[0] as Vector2) - (lo + hi) * 0.5
	pile.size = hi - lo


## The piles side by side in [param rows] rows, the farthest at [param back]: one row about that line, two with it as their far
## edge.
func _in_rows(piles: Array[Heap], hand: Array, rows: int, n: int, back: float) -> Array:
	var out: Array = []
	out.resize(n)
	var gap := float(_piles["gap"])
	var per := ceili(float(piles.size()) / float(rows))
	for r in rows:
		var row := piles.slice(r * per, mini((r + 1) * per, piles.size()))
		var wide := gap * float(maxi(row.size() - 1, 0))
		var deep := 0.0
		for p: Heap in row:
			wide += p.size.x
			deep = maxf(deep, p.size.y)
		var x := -wide * 0.5
		var z := back if rows == 1 else back + deep * 0.5
		for p: Heap in row:
			for j in p.of.size():
				var i := p.of[j]
				var off: Array = p.offs[j]
				var at: Vector2 = off[0]
				var up := float(j) * float(_piles["lift"]) if bool(off[2]) else 0.0
				out[i] = {"pos": Vector3(x + p.size.x * 0.5 + at.x, up, z + at.y) + ((hand[i] as Array)[0] as Vector3),
					"yaw": float(off[1]) + float((hand[i] as Array)[1]), "face": "up"}
			x += p.size.x + gap
		back += deep + gap
	return out


## The piles [param places] make: one `on` the one before joins its pile as a stack; swept ones next to each other are one sweep.
static func piles_of(places: Array) -> Array[Heap]:
	var out: Array[Heap] = []
	for i in places.size():
		var place: Dictionary = places[i]
		var swept := String(place.get("comes", "drawn")) == "swept"
		var last: Heap = out[-1] if not out.is_empty() else null
		if last != null and last.kind == "sweep":
			if swept:
				last.of.append(i)
				continue
		elif last != null and bool(place.get("on", false)) \
				and String((places[i - 1] as Dictionary).get("destination", "")) != "box":
			last.kind = "stack"
			last.of.append(i)
			continue
		var pile := Heap.new()
		pile.kind = "sweep" if swept else "single"
		pile.of.append(i)
		out.append(pile)
	return out


## Where [param c], a thing as a plan writes it, is laid: its `position`, {} where it says none.
static func place_of(c: Variant) -> Dictionary:
	var p: Variant = (c as Dictionary).get("position") if c is Dictionary else null
	return p if p is Dictionary else {}


static func lies_sideways(place: Dictionary) -> bool:
	return String(place.get("lies", "upright")) == "sideways"


# --- given


## The lay [param places] give themselves, each its own `x` and `z` - or [] where any has none, or the lay has a trouble
## ([method troubles]).
func given(places: Array, view: Dictionary, keep: Rect2, on := {}) -> Array:
	var out: Array = []
	for i in places.size():
		var p: Dictionary = places[i]
		if not typeof(p.get("x")) in [TYPE_INT, TYPE_FLOAT] or not typeof(p.get("z")) in [TYPE_INT, TYPE_FLOAT]:
			return []
		out.append({"pos": Vector3(float(p["x"]), (float(i) + 1.0) * HAIR, float(p["z"])),
			"yaw": deg_to_rad(float(p.get("yaw", 0.0))), "face": String(p.get("face", "up"))})
	return out if troubles(out, view, keep, on).is_empty() else []


# --- judged


## What is wrong with the lay [param slots], one by one ("2: off the edge at the back"): empty when each lies on what they lie on
## (and on [param on], the table's own top made safe, where one is handed: [BuiltTop]), whole in [param view] and clear of
## [param keep]. They may lie over each other.
func troubles(slots: Array, view: Dictionary, keep: Rect2, on := {}) -> PackedStringArray:
	var out := PackedStringArray()
	for i in slots.size():
		var sl: Dictionary = slots[i]
		var foot := FlatLay.foot(sl["pos"], float(sl["yaw"]), size)
		var why := PackedStringArray()
		if not top.grow(-hem).encloses(foot):
			why.append("off the edge at " + _sides_past(foot))
		if not seen_whole(foot, view):
			why.append("partly out of the picture")
		# one stepped clear touches it exactly: a millimeter is not over it
		if foot.grow(-0.001).intersects(keep):
			why.append("over what is kept clear")
		if not on.is_empty():
			for c in FlatLay.corners(sl, size):
				if not BuiltTop.inside(on, c, hem):
					why.append("off the table's top")
					break
		if not why.is_empty():
			out.append("%d: %s" % [i + 1, ", ".join(why)])
	return out


func _sides_past(foot: Rect2) -> String:
	var within := top.grow(-hem)
	var sides := PackedStringArray()
	if foot.position.x < within.position.x:
		sides.append("the left")
	if foot.end.x > within.end.x:
		sides.append("the right")
	if foot.position.y < within.position.y:
		sides.append("the back")
	if foot.end.y > within.end.y:
		sides.append("the front")
	return " and ".join(sides)


## Does every one of [param slots] lie whole on what they lie on, inside its hem?
func on_top(slots: Array) -> bool:
	return slots.all(func(sl: Dictionary) -> bool:
		return top.grow(-hem).encloses(FlatLay.foot(sl["pos"], float(sl["yaw"]), size)))


func in_view(slots: Array, view: Dictionary) -> bool:
	return slots.all(func(sl: Dictionary) -> bool: return seen_whole(FlatLay.foot(sl["pos"], float(sl["yaw"]), size), view))


## Is the rectangle [param foot] (x by z, on the top) whole in the picture of [param view]?
static func seen_whole(foot: Rect2, view: Dictionary) -> bool:
	for c: Vector2 in [foot.position, Vector2(foot.end.x, foot.position.y), foot.end, Vector2(foot.position.x, foot.end.y)]:
		var at: Variant = Cameras.project(view["camera"], float(view["fov"]), Vector3(c.x, 0.0, c.y))
		if at == null or (at as Vector2).x < 0.0 or (at as Vector2).x > 1.0 or (at as Vector2).y < 0.0 or (at as Vector2).y > 1.0:
			return false
	return true


## The rectangle kept clear round a thing [param of] across and deep standing at [param at].
func kept(at: Vector3, of: Vector2) -> Rect2:
	return Rect2(at.x - of.x * 0.5 - clear, at.z - of.y * 0.5 - clear, of.x + clear * 2.0, of.y + clear * 2.0)


## [param slots] stepped aside, all together, by the least that takes every one off each of [param outlines] (things standing on
## the top, x by z) and leaves them none of [method troubles] - searched in rings out to [constant STEP_MOST]; the slots as they
## are where none meets any, or where no step within reach clears them.
func stepped_clear(slots: Array, outlines: Array, view: Dictionary, keep: Rect2, on := {}) -> Array:
	var meets := func(off: Vector2) -> bool:
		for sl: Dictionary in slots:
			var poly := Geo.of_rect(FlatLay.foot((sl["pos"] as Vector3) + Vector3(off.x, 0.0, off.y), float(sl["yaw"]), size))
			for o: PackedVector2Array in outlines:
				if Geo.within(o, poly, 0.0):
					return true
		return false
	if outlines.is_empty() or not meets.call(Vector2.ZERO):
		return slots
	var r := STEP
	while r <= STEP_MOST:
		var ways := maxi(12, int(TAU * r / STEP))
		for k in ways:
			var off := Vector2.from_angle(TAU * float(k) / float(ways)) * r
			if meets.call(off):
				continue
			var moved: Array = []
			for sl: Dictionary in slots:
				moved.append(sl.merged({"pos": (sl["pos"] as Vector3) + Vector3(off.x, 0.0, off.y)}, true))
			if troubles(moved, view, keep, on).is_empty():
				return moved
		r += STEP
	return slots
