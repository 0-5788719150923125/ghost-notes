extends RefCounted
class_name Layout

## Layout - things laid out on a surface by a recipe: a file of `data/layouts/` read once by its key ([method recipe]), naming
## the primitives that place the things and setting their numbers. The surface's frame is x across and z toward the viewer
## (meters), what the things are laid round at its origin. A recipe holds no code: an algorithm is a primitive here, chosen and
## set by the recipe's rows.
##
## A recipe's number is a value ([method value]): a number, or `{"formula": "..."}` - arithmetic ([Formula]) over the names
## the caller hands, compiled once. A rect is named or `[x, z, width, depth]` of values ([method rect]); a stretch kept clear is
## `{left, right, back, front}` of values, a side left out running on ([method stretch_of]); a polygon is named ([method
## points]).
##
## A recipe `takes` what whoever lays it out may set, each a row by name ([method taken]): `label`, `blurb`, a `type` of [constant
## TAKES] and its `default` (left out: none). Its values and its caller read them by those names.
##
## The primitives, each a row of the recipe by its own key:
## - `pack` ([method pack]): things packed by their turned footprints, each tried at many places and set at the best - its
##   `classes` ranking them (flattest and smallest first), naming the `keep_out` boxes each keeps clear of, the edges it sits
##   snug against on either side (`snug`) or the bands it stands round, a side each by turns (`toward`); `turn` how a long thing
##   lies along the anchor and a short one square to it; `score` what a place costs - its distance from the `near` rect, its share
##   out of the `seen` polygon (a thing's face first), lying on the side it does not lean to, and a seeded spread.
## - `stand` ([method stand]): the big things at their places, mirrored, moved in groups and turned a little.
## - `fit` ([method fit_one]): a small thing tried at places in its region until one fits, weighed by its `misfit` terms ([method
##   misfit]: off the surface, in a stretch kept clear, in a thing standing, hiding a face).
## - rows ([method row_at], [method row_home]) and fans ([method fan_at]): things in rows a step apart, each set down a little
##   off, and things laid side by side turned to face a point.
## - `grid` ([method grid], [method grid_style]): frames laid out on a page in rows, each row split across, in a print style
##   facing pages share - a page of panels.
## - `place` ([LayoutPlacer]): things stood one by one, each clear of the ones before it - a strand draped where it is written,
##   a thing where its `at` says or nudged to the nearest spot it may stand, room found in its zone with its group, or set on or
##   in another thing.
## - what grows or runs over a surface, each a primitive of its own the recipe's row of its key sets: what grows through the space
##   and across a surface ([Growth], the Dispatch desk's `roots`), a thing held where it is seen best (`arm`, [SightFit]), cords
##   between things and a strip folded onto a heap ([CordLay]: the desk's `cables` and `paper`).
##
## Test: tests/world/layout_unit.gd (the values, what a recipe takes and a pack, each with its control).

const DIR := "res://data/layouts/"
## How far a side of a box kept clear that its recipe leaves out runs (meters): past any surface.
const FAR := 9.0

## The shapes a number, a stretch or a list a recipe `takes` is written in, each read as ([method taken]): a `pair` `[a, b]` a
## Vector2, a `rect` `[x, z, width, depth]` a Rect2, `points` `[[x, z], ...]` (three or more) Vector2s, `weights` `[[how many,
## weight], ...]` as whole counts and their weights, a `number`, a `whole` one.
const TAKES: PackedStringArray = ["pair", "rect", "points", "weights", "number", "whole"]

static var _recipes := {}
static var _unknown := {}           # recipe|name -> an error said once ([method taken])
static var _recipes_lock := Mutex.new()
static var _formulas := {}          # a formula's text -> its steps ([method Formula.compile]), compiled once
static var _formulas_lock := Mutex.new()


## The recipe [param key] (`data/layouts/KEY.json`, or a file kept elsewhere by its whole path), read once and held; an unknown
## key is an error, said once, and {}.
static func recipe(key: String) -> Dictionary:
	_recipes_lock.lock()
	if not _recipes.has(key):
		var path := key if key.begins_with("res://") else DIR + key + ".json"
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not (d is Dictionary):
			push_error("Layout: no recipe called '%s' (%s)" % [key, path])
		_recipes[key] = d if d is Dictionary else {}
	var out: Dictionary = _recipes[key]
	_recipes_lock.unlock()
	return out


## What recipe [param key] `takes`, set: each of [param given]'s values where it is the shape its row asks, else the row's
## `default`, as its type is read ([constant TAKES]); null for one with neither. A name the recipe does not take is an error, said
## once.
static func taken(key: String, given: Dictionary) -> Dictionary:
	var rows: Dictionary = recipe(key).get("takes", {})
	var out := {}
	for k: Variant in rows:
		var row: Dictionary = rows[k]
		var v: Variant = _read_as(String(row["type"]), given[k]) if given.has(k) else null
		out[k] = v if v != null else _read_as(String(row["type"]), row.get("default"))
	for k: Variant in given:
		if rows.has(k):
			continue
		_recipes_lock.lock()
		var said := _unknown.has("%s|%s" % [key, k])
		_unknown["%s|%s" % [key, k]] = true
		_recipes_lock.unlock()
		if not said:
			push_error("Layout: recipe '%s' takes nothing called '%s'" % [key, k])
	return out


## [param v] as written, read as [param type] ([constant TAKES]); null where it is not that shape.
static func _read_as(type: String, v: Variant) -> Variant:
	if type == "number" or type == "whole":
		if not (v is float or v is int):
			return null
		return int(v) if type == "whole" else float(v)
	if not (v is Array):
		return null
	var a: Array = v
	match type:
		"pair":
			return Vector2(float(a[0]), float(a[1])) if a.size() == 2 else null
		"rect":
			return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() == 4 else null
	if a.size() < (3 if type == "points" else 1):
		return null
	var out: Array = []
	for q: Variant in a:
		if not (q is Array) or (q as Array).size() != 2:
			return null
		if type == "points":
			out.append(Vector2(float(q[0]), float(q[1])))
		else:
			out.append([int(q[0]), float(q[1])])
	return out


## Value [param t] over the names [param ctx] hands: a number, or a formula over them, compiled the first time it is met and
## kept. A formula that does not compile over them, or anything else, is an error and 0.
static func value(t: Variant, ctx: Dictionary) -> float:
	if t is float or t is int:
		return float(t)
	if t is Dictionary and (t as Dictionary).has("formula"):
		var text := String(t["formula"])
		_formulas_lock.lock()
		var code: Variant = _formulas.get(text)
		if code == null:
			var got := Formula.compile(text, PackedStringArray(ctx.keys()))
			code = got["code"] if bool(got["ok"]) else []
			if bool(got["ok"]):
				_formulas[text] = code
			else:
				push_error("Layout: the formula '%s' does not work out over what its caller hands: %s" % [text, got["error"]])
		_formulas_lock.unlock()
		return Formula.run(code, ctx) if not (code as Array).is_empty() else 0.0
	push_error("Layout: a value is a number or {\"formula\": ...}: %s" % str(t))
	return 0.0


## Value [param t] where a side may run on: one left out (null) is [param unbounded].
static func bound(t: Variant, ctx: Dictionary, unbounded: float) -> float:
	return unbounded if t == null else value(t, ctx)


## A rect: a name [param ctx] hands (a Rect2), or `[x, z, width, depth]` of values.
static func rect(t: Variant, ctx: Dictionary) -> Rect2:
	if t is String:
		return ctx[t]
	return Rect2(value(t[0], ctx), value(t[1], ctx), value(t[2], ctx), value(t[3], ctx))


## A polygon: a name [param ctx] hands (Vector2s), or `[[x, z], ...]` of values.
static func points(t: Variant, ctx: Dictionary) -> PackedVector2Array:
	if t is String:
		return PackedVector2Array(ctx[t])
	var out := PackedVector2Array()
	for q: Variant in t:
		out.append(Vector2(value(q[0], ctx), value(q[1], ctx)))
	return out


## Stretch [param t] (`{left, right, back, front}` of values) as its four sides, a side left out [param unbounded] that way:
## `[left, right, back, front]`.
static func stretch_of(t: Dictionary, ctx: Dictionary, unbounded: float) -> PackedFloat64Array:
	return PackedFloat64Array([bound(t.get("left"), ctx, -unbounded), bound(t.get("right"), ctx, unbounded),
		bound(t.get("back"), ctx, -unbounded), bound(t.get("front"), ctx, unbounded)])


## A box kept clear (a stretch, a side left out [constant FAR]) as a polygon (x, z), from its left back corner to its right
## front one.
static func box_of(t: Dictionary, ctx: Dictionary) -> PackedVector2Array:
	var s := stretch_of(t, ctx, FAR)
	return box(Vector2(s[0], s[2]), Vector2(s[1], s[3]))


## The boxes of a recipe's keep-out set [param key] in [param sets] (`{key: [a stretch or the key of another set, ...]}`), each a
## polygon, another set's first where it names one.
static func keep_out(sets: Dictionary, key: String, ctx: Dictionary) -> Array:
	var out: Array = []
	for b: Variant in sets.get(key, []):
		if b is String:
			out += keep_out(sets, String(b), ctx)
		else:
			out.append(box_of(b, ctx))
	return out


# --- pack -------------------------------------------------------------------------------------------------------------

## The step of a search of the whole reach for a place ([method pack], meters).
const SWEEP := 0.015


## Things packed by the recipe's `pack` row [param rule]. [param items]: each `{size, class, face, rng, lean, show}` - `size` the
## box it fills (an AABB about its own origin), `class` a key of the row's `classes` (one that is `rise`'s `from` and as high as
## its `at` is its `to`), `face` what of it must be seen (a Rect2 in its own space; empty: all of it), `rng` its own generator,
## `show` whether it is set where it is seen whatever its class (one that stands round a band is kept in the frame too), `avoid`
## what it alone keeps off (polygons, x z).
## [param placed]: the footprints down already (polygons, x z). [param first_right]: whether the first thing that stands round
## a band (`toward`) takes its right band; each after it takes the other side from the last.
##
## A thing is tried in places drawn by its own generator; where none is clear - or none wholly in the frame, for one that is
## shown - THE WHOLE REACH IS SEARCHED, a step of [constant SWEEP] at a time, lying each way: a thing is left off only where no
## place on the whole top is clear of the rest.
##
## Back in packing order: each `{i, at, turn, foot, bare}` - its index in [param items], its middle (x, z), its turn (radians
## about up), its footprint with half the gap round it and without - or `{i}` where no place was clear.
static func pack(rule: Dictionary, items: Array, ctx: Dictionary, placed: Array, first_right: bool) -> Array:
	var classes: Dictionary = rule["classes"]
	var rise: Dictionary = rule.get("rise", {})
	var rise_at := value(rise["at"], ctx) if rise.has("at") else INF
	var gap := value(rule["gap"], ctx)
	var reach_all := rect(rule["reach"], ctx)
	var back := value(rule["back"], ctx)
	var seen := points(rule["seen"], ctx)
	var sets: Dictionary = rule.get("keep_out", {})
	var turning: Dictionary = rule["turn"]
	var sway := value(turning["sway"], ctx)
	var askew := value(turning["askew"], ctx)
	var long_by := value(turning["long"], ctx)
	var square := value(turning["square"], ctx)
	var lean: Dictionary = rule["lean"]
	var lean_share := value(lean["share"], ctx)
	var lean_own := value(lean["own"], ctx)
	var lean_other := value(lean["other"], ctx)
	var snug_share := value(lean["snug"], ctx)
	var snug_off := value(lean["off"], ctx)
	var snug_spread := value(lean["spread"], ctx)
	var score_row: Dictionary = rule["score"]
	var jitter := value(score_row["jitter"], ctx)
	var out_cost := value(score_row["seen"], ctx)
	var rest_share := value(score_row["rest"], ctx)
	var edge_cost := value(score_row["edge"], ctx)
	var edge_from := value(score_row["edge_from"], ctx)
	var side_cost := value(score_row["side"], ctx)
	var near := rect(score_row["near"], ctx)
	var tries := int(value(rule["tries"], ctx))
	var kinds: Array = []
	var rank: Array = []
	for it: Variant in items:
		var size: AABB = (it as Dictionary)["size"]
		var cls := String((it as Dictionary)["class"])
		if cls == String(rise.get("from", "")) and size.size.y >= rise_at:
			cls = String(rise["to"])
		kinds.append(cls)
		rank.append(float((classes[cls] as Dictionary)["rank"]) * 10.0 + size.size.x * size.size.z)
	var order: Array = range(items.size())
	order.sort_custom(func(a: int, b: int) -> bool: return float(rank[a]) < float(rank[b]))
	var taken := placed.duplicate()
	var results: Array = []
	var toward_k := 0
	for i: Variant in order:
		var it: Dictionary = items[i]
		var cls: Dictionary = classes[kinds[i]]
		var size: AABB = it["size"]
		var half := Vector2(size.size.x, size.size.z) * 0.5
		var mid := Vector2(size.position.x, size.position.z) + half
		var long := maxf(half.x, half.y) > long_by * maxf(minf(half.x, half.y), 1e-4)
		var shown: Rect2 = it.get("face", Rect2())
		var r: RandomNumberGenerator = it["rng"]
		var toward: Dictionary = cls.get("toward", {})
		var right := not toward.is_empty() and (first_right != (toward_k % 2 == 1))
		toward_k += int(not toward.is_empty())
		# the side this thing leans to: it lies on the other only when its own has no better place
		var leans_right := r.randf() < lean_share
		var band := Rect2()
		var zones_key := String(cls.get("keep_out", ""))
		if not toward.is_empty():
			var way: Dictionary = toward["right" if right else "left"]
			band = rect(way["band"], ctx)
			zones_key = String(way["keep_out"])
		var zones := keep_out(sets, zones_key, ctx)
		var snug: Dictionary = cls.get("snug", {})
		var show := bool(it.get("show", false))
		var avoid: Array = it.get("avoid", [])
		# a place tried: {} where it is not clear, else what it scores and how much of the thing is out of the frame
		var tried := func(at: Vector2, th: float) -> Dictionary:
			var foot := footprint(at, half + Vector2.ONE * gap * 0.5, th)
			var bare := footprint(at, half, th)
			for f: Variant in zones:
				if overlap(bare, f):
					return {}
			for f: Variant in avoid:
				if overlap(bare, f):
					return {}
			for f: Variant in taken:
				if overlap(foot, f):
					return {}
			var score := r.randf() * jitter
			var outside := 0.0
			if not toward.is_empty():
				score += at.distance_to(band.get_center())
			if toward.is_empty() or show:
				# out of the frame at all costs a step, and then by how much: wholly in it wherever there is room
				outside = 1.0 - area(Geometry2D.intersect_polygons(bare, seen)) / maxf(area([bare]), 1e-8)
				if shown.size.x > 0.0:
					# a face kept in the frame first, the rest of it after
					var seen_face := footprint(at + turned(shown.get_center() - mid, th), shown.size * 0.5, th)
					var rest := outside
					outside = 1.0 - area(Geometry2D.intersect_polygons(seen_face, seen)) / maxf(area([seen_face]), 1e-8)
					score += out_cost * rest_share * rest
				if toward.is_empty():
					score += gap_to(bare, near) + out_cost * outside + (edge_cost if outside > edge_from else 0.0) \
						+ (side_cost if (at.x > 0.0) != leans_right else 0.0)
				else:
					score += out_cost * outside + (edge_cost if outside > edge_from else 0.0)
			return {"score": score, "at": at, "turn": th, "foot": foot, "bare": bare, "outside": outside}
		var best := {}
		for _try in tries:
			# turned: a long thing mostly along the anchor's side, either end first; any other half the time square to it, and
			# half any way round
			var th := r.randf() * TAU
			if long and r.randf() >= askew:
				th = (PI * 0.5 if half.x > half.y else 0.0) + r.randf_range(-sway, sway) + (PI if r.randf() < 0.5 else 0.0)
			elif not long and r.randf() < square:
				th = PI * 0.5 * float(r.randi_range(0, 3)) + r.randf_range(-sway, sway)
			var reach := Vector2.ZERO
			for corner: Variant in [Vector2(half.x, half.y), Vector2(half.x, -half.y)]:
				var w := turned(corner, th)
				reach = reach.max(Vector2(absf(w.x), absf(w.y)))
			# mostly snug beside the anchor, on the side it leans to more often than not (round its band where it stands
			# round one), the rest anywhere it reaches
			var at := Vector2(r.randf_range(reach_all.position.x, reach_all.end.x), r.randf_range(reach_all.position.y,
				reach_all.end.y))
			var on_right := r.randf() < (lean_own if leans_right else lean_other)
			if r.randf() < snug_share:
				if not toward.is_empty():
					var around := band.grow(value(toward["room"], ctx))
					at = Vector2(r.randf_range(around.position.x, around.end.x), r.randf_range(around.position.y, around.end.y))
				elif on_right:
					at.x = value(snug["right"], ctx) + reach.x + snug_off + pow(r.randf(), 2.0) * snug_spread
				else:
					at.x = value(snug["left"], ctx) - reach.x - snug_off - pow(r.randf(), 2.0) * snug_spread
			if at.y < back or not reach_all.has_point(at):
				continue
			var got: Dictionary = tried.call(at, th)
			if not got.is_empty() and (best.is_empty() or float(got["score"]) < float(best["score"])):
				best = got
		if best.is_empty() or (show and float(best["outside"]) > 0.0):
			var z := maxf(reach_all.position.y, back)
			while z <= reach_all.end.y:
				var x := reach_all.position.x
				while x <= reach_all.end.x:
					for th: Variant in [0.0, PI * 0.5]:
						var got: Dictionary = tried.call(Vector2(x, z), th)
						if not got.is_empty() and (best.is_empty() or float(got["score"]) < float(best["score"])):
							best = got
					x += SWEEP
				z += SWEEP
		if best.is_empty():
			results.append({"i": i})
			continue
		taken.append(best["foot"])
		results.append({"i": i, "at": best["at"], "turn": best["turn"], "foot": best["foot"], "bare": best["bare"]})
	return results


# --- stand ------------------------------------------------------------------------------------------------------------

## Where the big things stand by the recipe's `stand` row [param rule], drawn from [param r]: the whole mirrored across or not
## (`mirror`: how often), `fixed` where they are written (`{key: [[x, z], turn]}`), and each of `places` (the same) mirrored,
## moved with its group (`groups` in order, each `{things, out, along}`: outward by up to `jitter` where `out`, back or forward by
## up to `jitter` times `along`) and turned off its own by up to `jitter_turn` but those `still`; each of `square` turned as it
## says, mirrored. `{flip, at: {key: Vector2}, turn: {key: degrees}}`, the fixed first and the places in their order.
static func stand(rule: Dictionary, r: RandomNumberGenerator, ctx := {}) -> Dictionary:
	var flip := -1.0 if r.randf() < value(rule["mirror"], ctx) else 1.0
	var at := {}
	var turn := {}
	var fixed: Dictionary = rule.get("fixed", {})
	for k: Variant in fixed:
		var f: Array = fixed[k]
		at[k] = Vector2(value(f[0][0], ctx), value(f[0][1], ctx))
		turn[k] = value(f[1], ctx)
	var jitter := value(rule["jitter"], ctx)
	var jitter_turn := value(rule["jitter_turn"], ctx)
	var groups: Dictionary = rule.get("groups", {})
	# each group moves as one, so what stands close together stays close
	var shifts := {}
	for g: Variant in groups:
		var row: Dictionary = groups[g]
		var out := r.randf_range(0.0, jitter) if bool(row.get("out", true)) else 0.0
		shifts[g] = Vector2(out, r.randf_range(-jitter, jitter) * value(row.get("along", 1.0), ctx))
	var still: Array = rule.get("still", [])
	var places: Dictionary = rule["places"]
	for k: Variant in places:
		var b: Array = places[k]
		var p := Vector2(value(b[0][0], ctx), value(b[0][1], ctx))
		var shift := Vector2.ZERO
		for g: Variant in groups:
			if k in ((groups[g] as Dictionary)["things"] as Array):
				shift = shifts[g]
		var placed := Vector2(p.x * flip, p.y)
		at[k] = placed + Vector2(signf(placed.x) * shift.x, shift.y)
		turn[k] = value(b[1], ctx) * flip + (r.randf_range(-jitter_turn, jitter_turn) if k not in still else 0.0)
	var square: Dictionary = rule.get("square", {})
	for k: Variant in square:
		turn[k] = value(square[k], ctx) * flip
	return {"flip": flip, "at": at, "turn": turn}


# --- fit --------------------------------------------------------------------------------------------------------------

## Where a thing stands by its row [param row] of the recipe's `fit` row [param rule] (`rows`, each `{side, x, z}` and `turn` or
## `face` with `give`; `anywhere`): tried at places drawn from [param r] - across by `x` on its `side` (1 the side the surface
## is mirrored to by [param flip], -1 the other, 0 either, drawn), back by `z`, and once half the rule's `tries` are spent
## anywhere in its `anywhere` stretch where the row says so - each turned about up between its `turn` (degrees), or its `face`
## (a direction in its own space) turned to [param toward] give or take its `give`; on the surface at [param y]. Each place is
## weighed by [param misfit] (`(xf) -> float`, none where it fits): the first that fits, else the least bad. `{xf, bad}`.
static func fit_one(rule: Dictionary, row: Dictionary, r: RandomNumberGenerator, flip: float, y: float, toward: Vector2,
	ctx: Dictionary, misfit: Callable) -> Dictionary:
	var tries := int(value(rule["tries"], ctx))
	var anywhere: Array = rule["anywhere"]
	var side := int(row["side"])
	var xs := Vector2(value(row["x"][0], ctx), value(row["x"][1], ctx))
	var zs := Vector2(value(row["z"][0], ctx), value(row["z"][1], ctx))
	var best := INF
	var best_xf := Transform3D()
	for t in tries:
		var sgn := flip * float(side) if side != 0 else (1.0 if r.randf() < 0.5 else -1.0)
		var cand := Vector2(sgn * r.randf_range(xs.x, xs.y), r.randf_range(zs.x, zs.y))
		if t >= tries / 2 and bool(row.get("anywhere", false)):
			cand = Vector2(r.randf_range(value(anywhere[0][0], ctx), value(anywhere[0][1], ctx)),
				r.randf_range(value(anywhere[1][0], ctx), value(anywhere[1][1], ctx)))
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(_yaw(row, cand, toward, r, ctx))), Vector3(cand.x, y, cand.y))
		var bad := float(misfit.call(xf))
		if bad < best:
			best = bad
			best_xf = xf
		if bad <= 0.0:
			break
	return {"xf": best_xf, "bad": best}


## A thing's turn at [param place] (degrees about up), drawn from [param r]: between its row's `turn`, or its `face` turned to
## [param toward], give or take its `give`. Turned by a about up, a direction (sin b, cos b) in (x, z) goes to (sin (a + b), cos
## (a + b)).
static func _yaw(row: Dictionary, place: Vector2, toward: Vector2, r: RandomNumberGenerator, ctx: Dictionary) -> float:
	if row.has("face"):
		var a := Vector2(value(row["face"][0], ctx), value(row["face"][1], ctx))
		var to := toward - place
		var give := value(row["give"], ctx)
		return rad_to_deg(atan2(to.x, to.y) - atan2(a.x, a.y)) + r.randf_range(-give, give)
	var t := Vector2(value(row["turn"][0], ctx), value(row["turn"][1], ctx))
	return r.randf_range(t.x, t.y)


## How badly a thing ([param shape]) fits standing as [param xf] by the `fit` row [param rule]'s `misfit` terms and its own row
## [param row] - 0 where it fits. Off the surface (`edges`: `left`, `right`, `near`, a `low` one `low_over` past the near edge)
## or in one of the `away` stretches (each `{rect}`, grown by the margin where `grow`, skipped for a row marked one of its
## `unless`), or a `flat` one on a `flat_off` stretch (`{rect, turn}`: turned by `turn` degrees, grown to cover it) costs `off`;
## its outline grown by its margin (`margin`, `flat_margin` a flat one's) meeting a part of a thing standing ([param standing]:
## `{bodies, parts, blocks}` by thing) costs `in_thing` each; and it adds what more than its `most` it hides of a face in
## [param sights] ([method sight]), and what each thing standing hides of its own faces more than theirs ([param own]: `(box) ->
## Array` of its sights, `box` where it is tried).
static func misfit(rule: Dictionary, row: Dictionary, shape: Dictionary, xf: Transform3D, ctx: Dictionary, standing: Dictionary,
	sights: Array, own: Callable) -> float:
	var m: Dictionary = rule["misfit"]
	var bodies: Dictionary = standing["bodies"]
	var box := box_at(shape, xf)
	var flat := bool(row.get("flat", false))
	var low := bool(row.get("low", false))
	var margin := value(m["flat_margin"] if flat else m["margin"], ctx)
	var off := value(m["off"], ctx)
	var edges: Dictionary = m["edges"]
	var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	var bad := 0.0
	var edge := value(edges["near"], ctx) + value(m["low_over"], ctx) if low else value(edges["near"], ctx) - margin
	if foot.position.x < value(edges["left"], ctx) or foot.end.x > value(edges["right"], ctx) or foot.end.y > edge:
		bad += off
	for a: Dictionary in m["away"]:
		if (a.get("unless", []) as Array).any(func(f: String) -> bool: return bool(row.get(f, false))):
			continue
		if (foot.grow(margin) if bool(a.get("grow", false)) else foot).intersects(rect(a["rect"], ctx)):
			bad += off
			break
	if flat:
		for a: Variant in m["flat_off"]:
			var keep := rect(a["rect"], ctx)
			if foot.intersects(keep.grow(keep.size.x * 0.5 * absf(sin(deg_to_rad(value(a["turn"], ctx)))) + margin)):
				bad += off
	var part := part_at(shape, xf)
	var room := box.grow(margin)
	var grown := Geometry2D.offset_polygon(part["outline"], margin)
	var outline: PackedVector2Array = grown[0] if not grown.is_empty() else part["outline"]
	var in_thing := value(m["in_thing"], ctx)
	for o: Variant in bodies:
		if room.intersects(bodies[o]) \
			and meets(outline, float(part["lo"]) - margin, float(part["hi"]) + margin, standing["parts"][o]):
			bad += in_thing
	var blocks := blocks_at(shape, xf)
	for s: Variant in sights:
		bad += maxf(hidden(blocks, s) - float(s["most"]), 0.0)
	for s: Variant in own.call(box):
		for o: Variant in bodies:
			bad += maxf(hidden(standing["blocks"][o], s) - float(s["most"]), 0.0)
	return bad


# --- rows and fans ----------------------------------------------------------------------------------------------------

## Where the thing in column [param col] and row [param row] of the recipe's rows [param rule] lies (x, z): `step` across and
## between the rows from [param anchor] (the first's middle), across mirrored by [param flip].
static func row_at(rule: Dictionary, anchor: Vector2, flip: float, col: int, row: int) -> Vector2:
	var step := Vector2(rule["step"][0], rule["step"][1])
	return Vector2(anchor.x + flip * float(col) * step.x, anchor.y + float(row) * step.y)


## A thing of the rows [param rule] set down at [param at] on the surface at [param y], drawn from [param r]: turned off square by
## up to `turn` degrees, moved by up to `jitter` (m) each way.
static func row_home(rule: Dictionary, at: Vector2, y: float, r: RandomNumberGenerator) -> Transform3D:
	var turn := float(rule["turn"])
	var jitter := float(rule["jitter"])
	return Transform3D(Basis(Vector3.UP, deg_to_rad(r.randf_range(-turn, turn))),
		Vector3(at.x + r.randf_range(-jitter, jitter), y, at.y + r.randf_range(-jitter, jitter)))


## The [param k]th thing of a fan [param rule] laid down on the surface at [param y]: `step` on from [param anchor] across,
## mirrored by [param flip], turned to face [param toward] (x, z) and `fan` degrees more each from the `square` one's.
static func fan_at(rule: Dictionary, anchor: Vector2, flip: float, k: int, toward: Vector2, y: float) -> Transform3D:
	var spot := anchor + Vector2(flip * float(k) * float(rule["step"]), 0.0)
	var face := atan2(toward.x - spot.x, toward.y - spot.y)
	return Transform3D(Basis(Vector3.UP, face + deg_to_rad((float(k) - float(rule["square"])) * float(rule["fan"]) * flip)),
		Vector3(spot.x, y, spot.y))


# --- grid -------------------------------------------------------------------------------------------------------------

## A page's print style by the recipe's `grid` row [param rule], drawn from [param r]: `{gutter, margin, radius}` - the gutter
## between frames and the margin round them as shares of the page's width (the margin never under the gutter), the corners'
## radius a share of a frame's shorter side up to `radius`, drawn toward hard corners by the power `round`. Facing pages share
## one, as a printed book's do.
static func grid_style(rule: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var gutter := r.randf_range(float(rule["gutter"][0]), float(rule["gutter"][1]))
	var margin := maxf(gutter, r.randf_range(float(rule["margin"][0]), float(rule["margin"][1])))
	return {"gutter": gutter, "margin": margin, "radius": float(rule["radius"]) * pow(r.randf(), float(rule["round"]))}


## Frames laid out on a page [param tall] times as tall as it is wide by the recipe's `grid` row [param rule] in [param style]
## ([method grid_style]), drawn from [param r]: in reading order, each a Rect2 in the page's own box (1 wide, y down). A page
## reads in rows: `count` frames (a range) in `rows` rows (a range) of at most `across`, the rows' heights and each row's widths
## an uneven split none under `even` (`rows`, `across`) of an even share, drawn again up to `tries` times until every frame's
## width over height is within `aspect`, else an even grid of the `fallback` frames a row.
static func grid(rule: Dictionary, style: Dictionary, r: RandomNumberGenerator, tall: float) -> Array:
	for _t in int(rule["tries"]):
		var out := _grid_try(rule, style, r, tall)
		if not out.is_empty():
			return out
	var even := RandomNumberGenerator.new()
	even.seed = 1
	var plain := rule.duplicate()
	plain["aspect"] = [0.0, INF]
	return _grid_rows(plain, style, even, tall, rule["fallback"])


static func _grid_try(rule: Dictionary, style: Dictionary, r: RandomNumberGenerator, tall: float) -> Array:
	var want := r.randi_range(int(rule["count"][0]), int(rule["count"][1]))
	var most := int(rule["across"])
	var lo := maxi(int(rule["rows"][0]), int(ceil(float(want) / float(most))))
	var hi := mini(int(rule["rows"][1]), want)
	if hi < lo:
		return []
	var rows := r.randi_range(lo, hi)
	var per_row: Array = []
	var left := want
	for i in rows:
		var top := mini(most, left - (rows - i - 1))
		if top < 1:
			return []
		per_row.append(r.randi_range(1, top))
		left -= int(per_row[i])
	if left != 0:
		per_row[rows - 1] = int(per_row[rows - 1]) + left
		if int(per_row[rows - 1]) < 1 or int(per_row[rows - 1]) > most:
			return []
	return _grid_rows(rule, style, r, tall, per_row)


## The frames of rows holding [param per_row] frames each, or [] where one is outside the row's `aspect`.
static func _grid_rows(rule: Dictionary, style: Dictionary, r: RandomNumberGenerator, tall: float, per_row: Array) -> Array:
	var gutter := float(style["gutter"])
	var margin := float(style["margin"])
	var rows := per_row.size()
	var heights := _grid_split(rows, r, float(rule["even"]["rows"]))
	var inner := Vector2(1.0 - 2.0 * margin, tall - 2.0 * margin)
	var out: Array = []
	var y := margin
	for i in rows:
		var h: float = (inner.y - gutter * float(rows - 1)) * float(heights[i])
		var n := int(per_row[i])
		var widths := _grid_split(n, r, float(rule["even"]["across"]))
		var x := margin
		for k in n:
			var w: float = (inner.x - gutter * float(n - 1)) * float(widths[k])
			var a := w / maxf(h, 1e-4)
			if a < float(rule["aspect"][0]) or a > float(rule["aspect"][1]):
				return []
			out.append(Rect2(x, y, w, h))
			x += w + gutter
		y += h + gutter
	return out


## [param n] shares summing to 1, each at least [param floor_share] of an even one: uneven, never a sliver.
static func _grid_split(n: int, r: RandomNumberGenerator, floor_share: float) -> Array:
	if n <= 1:
		return [1.0]
	var raw: Array = []
	var total := 0.0
	for _i in n:
		var v := r.randf_range(floor_share, 2.0 - floor_share)
		raw.append(v)
		total += v
	return raw.map(func(v: float) -> float: return v / total)


# --- geometry ---------------------------------------------------------------------------------------------------------

## [param v] (x, z) turned [param th] about the vertical, as a node's `rotation.y` turns it.
static func turned(v: Vector2, th: float) -> Vector2:
	var w := Basis(Vector3.UP, th) * Vector3(v.x, 0.0, v.y)
	return Vector2(w.x, w.z)


## The corners of a rectangle [param half] each way about its middle [param at] (x, z), turned [param th] as [method turned].
static func footprint(at: Vector2, half: Vector2, th: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(at + turned(half * corner, th))
	return out


## An axis-aligned box from [param lo] to [param hi] as a polygon (x, z).
static func box(lo: Vector2, hi: Vector2) -> PackedVector2Array:
	return PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)])


## Whether two convex polygons overlap: no axis of either's edges parts them.
static func overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for p: PackedVector2Array in [a, b]:
		for i in p.size():
			var axis := (p[(i + 1) % p.size()] - p[i]).orthogonal()
			var a0 := INF
			var a1 := -INF
			for q in a:
				a0 = minf(a0, axis.dot(q))
				a1 = maxf(a1, axis.dot(q))
			var b0 := INF
			var b1 := -INF
			for q in b:
				b0 = minf(b0, axis.dot(q))
				b1 = maxf(b1, axis.dot(q))
			if a1 <= b0 or b1 <= a0:
				return false
	return true


## How far the nearest corner of [param foot] lies from [param near] (meters; 0 on it).
static func gap_to(foot: PackedVector2Array, near: Rect2) -> float:
	var least := INF
	for q in foot:
		var d := Vector2(maxf(maxf(near.position.x - q.x, q.x - near.end.x), 0.0),
			maxf(maxf(near.position.y - q.y, q.y - near.end.y), 0.0))
		least = minf(least, d.length())
	return least


## The area of [param polys] together (each a polygon, as [method Geometry2D.intersect_polygons] gives them).
static func area(polys: Array) -> float:
	var out := 0.0
	for p: PackedVector2Array in polys:
		var s := 0.0
		for i in p.size():
			s += p[i].cross(p[(i + 1) % p.size()])
		out += absf(s) * 0.5
	return out


## What of [param thing] (as [method Props.sanitize] makes it) is of [param material]: the rectangle its parts' points of it
## span in the thing's own space (meters, x z) - or an empty one, where none is or no material is named.
static func face_of(thing: Dictionary, material: String) -> Rect2:
	if material.is_empty():
		return Rect2()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for part: Dictionary in thing["parts"]:
		if String(part.get("material", "")) != material or not (part.get("points") is Array):
			continue
		var at: Vector3 = part.get("at", Vector3.ZERO) if part.get("at") is Vector3 else Vector3.ZERO
		for q: Variant in part["points"]:
			var v := (Vector2(at.x, at.z) + (q as Vector2)) * 0.01
			lo = lo.min(v)
			hi = hi.max(v)
	return Rect2(lo, hi - lo) if lo.x < INF else Rect2()


# --- solids -----------------------------------------------------------------------------------------------------------

## What a built thing fills, read off its meshes (a cable's and a wire's left out, [constant THIN]; a face lying flat on
## something, [method lies_flat], no part of a box): its [method shape] at the origin unturned, turned and moved to where it is
## tried ([method box_at], [method part_at], [method blocks_at]), whether it meets what stands ([method meets]), and how much of a
## face another hides from an eye ([method sight], [method hidden]).

## A mesh that is a cable or a wire (a rod a make draws, a cord laid between things): no part of the box its thing fills.
const THIN := &"thin"


## Every vertex under [param n] (its own meshes and its children's), placed by [param xf], but a thin mesh's.
static func gather(n: Node3D, xf: Transform3D) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN):
		pts = xf * MeshFaces.held(mi.mesh)
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			pts.append_array(gather(c3, xf * c3.transform))
	return pts


## [param node]'s own shape, at the origin unturned: the outline of its vertices seen from above, how high they reach and each
## mesh's own box ([method mesh_boxes]) - what [method box_at] and [method blocks_at] turn and move.
static func shape(node: Node3D) -> Dictionary:
	var pts := gather(node, Transform3D.IDENTITY)
	var boxes: Array = []
	mesh_boxes(node, Transform3D.IDENTITY, boxes)
	if pts.is_empty():
		return {"outline": PackedVector2Array([Vector2.ZERO]), "lo": 0.0, "hi": 0.0, "boxes": boxes}
	var flat := PackedVector2Array()
	var lo := INF
	var hi := -INF
	for p in pts:
		flat.append(Vector2(p.x, p.z))
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	return {"outline": Geometry2D.convex_hull(flat), "lo": lo, "hi": hi, "boxes": boxes}


## Each mesh under [param n] placed by [param xf] as a block ([method block]), a flat one's and a thin one's left out: the
## smaller of its own box turned as it is - square to its part where a make's mesh says where its part stands in it (its `xform`
## meta, [method Props.build]) - and the box its vertices fill square to [param xf]'s frame (a shape turned on its own axis, as a
## four-sided body is, fills its own box only half).
static func mesh_boxes(n: Node3D, xf: Transform3D, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN) and not lies_flat(mi):
		var own := mi.mesh.get_aabb()
		var own_xf := xf
		if mi.has_meta("xform"):
			var px: Transform3D = mi.get_meta("xform")
			var local := px.affine_inverse() * MeshFaces.held(mi.mesh)
			if not local.is_empty():
				own = AABB(local[0], Vector3.ZERO)
				for q in local:
					own = own.expand(q)
				own_xf = xf * px
		var pts := xf * MeshFaces.held(mi.mesh)
		var square := AABB(pts[0], Vector3.ZERO) if not pts.is_empty() else AABB()
		for p in pts:
			square = square.expand(p)
		out.append(block(square, Transform3D.IDENTITY) if square.get_volume() < own.get_volume() else block(own, own_xf))
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			mesh_boxes(c3, xf * c3.transform, out)


## Whether [param mi] is flat on something already: a make's face (its `size` meta, [method Props.build]) or a quad.
static func lies_flat(mi: MeshInstance3D) -> bool:
	return mi.has_meta("size") or mi.mesh is QuadMesh


## A mesh's own box [param b] placed by [param xf]: `{box, xf, inv}` and `world`, the box it fills square to the surface.
static func block(b: AABB, xf: Transform3D) -> Dictionary:
	return {"box": b, "xf": xf, "inv": xf.affine_inverse(), "world": xf * b}


## A [method shape]'s blocks turned about up and moved by [param xf].
static func blocks_at(s: Dictionary, xf: Transform3D) -> Array:
	var out: Array = []
	for b: Variant in s["boxes"]:
		out.append(block(b["box"], xf * (b["xf"] as Transform3D)))
	return out


## The box a [method shape] fills turned about up and moved by [param xf].
static func box_at(s: Dictionary, xf: Transform3D) -> AABB:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q: Variant in s["outline"]:
		var w := xf * Vector3(q.x, 0.0, q.y)
		lo = lo.min(Vector2(w.x, w.z))
		hi = hi.max(Vector2(w.x, w.z))
	return AABB(Vector3(lo.x, xf.origin.y + float(s["lo"]), lo.y),
		Vector3(hi.x - lo.x, float(s["hi"]) - float(s["lo"]), hi.y - lo.y))


## A [method shape] turned about up and moved by [param xf]: its outline from above and how high it reaches, `{outline, lo, hi,
## box}` - one part ([method part_of]).
static func part_at(s: Dictionary, xf: Transform3D) -> Dictionary:
	var outline := PackedVector2Array()
	for q: Variant in s["outline"]:
		var w := xf * Vector3(q.x, 0.0, q.y)
		outline.append(Vector2(w.x, w.z))
	return {"outline": outline, "lo": xf.origin.y + float(s["lo"]), "hi": xf.origin.y + float(s["hi"]), "box": box_at(s, xf)}


## Whether [param outline], from [param lo] to [param hi] high, meets any of [param parts] ([method part_of]).
static func meets(outline: PackedVector2Array, lo: float, hi: float, parts: Array) -> bool:
	for pd: Dictionary in parts:
		if float(pd["hi"]) < lo or float(pd["lo"]) > hi:
			continue
		if not Geometry2D.intersect_polygons(outline, pd["outline"]).is_empty():
			return true
	return false


## One part round [param pts]: their outline from above, how high they reach, their box.
static func part_of(pts: PackedVector3Array) -> Dictionary:
	var flat := PackedVector2Array()
	var b := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		flat.append(Vector2(p.x, p.z))
		b = b.expand(p)
	return {"outline": Geometry2D.convex_hull(flat), "lo": b.position.y, "hi": b.end.y, "box": b}


## Each mesh under [param n] a part ([method part_of]) - two where it reaches past the surface's [param edges] (`[half its width,
## its far edge, its near edge]`, [method on_surface]): what is over it and what is past it, so a thing high over it and falling
## past its end closes nothing under it.
static func mesh_parts(n: Node3D, xf: Transform3D, out: Array, edges: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(THIN) and not lies_flat(mi):
		var pts := xf * MeshFaces.held(mi.mesh)
		var over := PackedVector3Array()
		var past := PackedVector3Array()
		for q in pts:
			if on_surface(q, edges):
				over.append(q)
			else:
				past.append(q)
		if not over.is_empty() and not past.is_empty():
			# where an edge of a triangle crosses the surface's edge, the point it crosses at belongs to both
			for t in range(0, pts.size() - 2, 3):
				for e: Variant in [[t, t + 1], [t + 1, t + 2], [t + 2, t]]:
					var a := pts[int(e[0])]
					var b := pts[int(e[1])]
					if on_surface(a, edges) != on_surface(b, edges):
						var c := _crossing(a, b, edges)
						over.append(c)
						past.append(c)
		for some: Variant in [over, past]:
			if (some as PackedVector3Array).size() >= 3:
				out.append(part_of(some))
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			mesh_parts(c3, xf * c3.transform, out, edges)


## Whether [param q] is over the surface of [param edges] (`[half its width, its far edge, its near edge]`), seen from above, or
## within a centimeter of its edge.
static func on_surface(q: Vector3, edges: Array) -> bool:
	return absf(q.x) <= float(edges[0]) + 0.01 and q.z >= float(edges[1]) - 0.01 and q.z <= float(edges[2]) + 0.01


## Where the segment from [param a] to [param b], one end over the surface of [param edges] and one past it, crosses its edge.
static func _crossing(a: Vector3, b: Vector3, edges: Array) -> Vector3:
	var inside := a if on_surface(a, edges) else b
	var outside := b if on_surface(a, edges) else a
	for i in 12:
		var m := inside.lerp(outside, 0.5)
		if on_surface(m, edges):
			inside = m
		else:
			outside = m
	return inside


## A face's [param points], thing [param k]'s, as [param eye] sees them: `{k, eye, points, seen, most}`, `seen` the angles across
## and up they span ([method span]), [param most] how much of it may be hidden.
static func sight(points: PackedVector3Array, eye: Vector3, k: String, most: float) -> Dictionary:
	return {"k": k, "eye": eye, "points": points, "seen": span(points, eye), "most": most}


## [param points] as [param eye] sees them, looking toward -z: the angles across and up they span (radians).
static func span(points: PackedVector3Array, eye: Vector3) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in points:
		var d := p - eye
		var a := Vector2(atan2(d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		lo = lo.min(a)
		hi = hi.max(a)
	return Rect2(lo, hi - lo)


## The share of [param points] inside the picture a camera at [param spot] (`{aim, eye, fov}`) takes, its lens [param aspect]
## wide for its height.
static func in_frame(points: PackedVector3Array, spot: Dictionary, aspect: float) -> float:
	var eye: Vector3 = spot["eye"]
	var f := ((spot["aim"] as Vector3) - eye).normalized()
	var right := f.cross(Vector3.UP).normalized()
	var up := right.cross(f)
	var t := tan(deg_to_rad(float(spot["fov"]) * 0.5))
	var n := 0
	for p in points:
		var v := p - eye
		var z := v.dot(f)
		if z > 0.0 and absf(v.dot(up)) <= t * z and absf(v.dot(right)) <= t * aspect * z:
			n += 1
	return float(n) / maxf(float(points.size()), 1.0)


## How much of a face ([param s], a [method sight]) a thing made of [param blocks] ([method block]) hides: the share of its points
## whose line from the eye passes through one of the blocks on the way - each its mesh's own box, turned as the mesh is - of the
## blocks standing wholly before that eye.
static func hidden(blocks: Array, s: Dictionary) -> float:
	var eye: Vector3 = s["eye"]
	var near: Array = []
	for b: Variant in blocks:
		var w: AABB = (b as Dictionary)["world"]
		if w.end.z > eye.z - 0.02:
			continue
		var corners := PackedVector3Array()
		for i in 8:
			corners.append(w.get_endpoint(i))
		if span(corners, eye).intersects(s["seen"]):
			near.append(b)
	if near.is_empty():
		return 0.0
	var pts: PackedVector3Array = s["points"]
	var n := 0
	for p in pts:
		var to := p.lerp(eye, 0.01)
		for b: Variant in near:
			var inv: Transform3D = (b as Dictionary)["inv"]
			if ((b as Dictionary)["box"] as AABB).intersects_segment(inv * eye, inv * to) != null:
				n += 1
				break
	return float(n) / maxf(float(pts.size()), 1.0)
