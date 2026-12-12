extends RefCounted
class_name Pile

## Pile - flat things lying on a floor and on each other: each by its place (x, z), its turn about the up axis and its size
## (width, length, thickness) in, how high its bottom lies and how it tilts out. A thing lies over every thing laid before it
## (lower `order` first, then lower index) whose outline holds a point of its own, or whose middle its own outline holds: its
## middle and its four corners each rest on the highest top under them (a lower thing's middle under its outline holds its
## middle up), its middle lies as high as that or the mean of its corners, whichever is higher, and it
## tips along its length and leans across its width by the difference between its ends' and its sides' supports. Pure, and
## cheap enough to work every step for a deck's worth of things (an outline far from another is passed over by its reach).
##
## Use: [method settled]. A law names it as its `settle` ([constant GroupLaws.SETTLES]).
##
## Test: tests/world/pile_unit.gd.

## How steeply a thing may tilt, degrees: past it, it is held there (it would slide off, which a pile does not say).
const TILT_MOST := 35.0


## Things at [param places] (x, z), turned [param turns] (radians about up), [param sizes] (width across x, length along z, as
## they lie unturned) and [param thick] each, laid in [param order] (lower first; an equal one by index): `{lies, tip, lean}`,
## each a value a thing - how high its bottom's middle lies over the floor (meters), and its tilt about its own width (tip,
## degrees: its far end up) and its own length (lean, degrees: its right side up).
static func settled(places: PackedVector2Array, turns: PackedFloat32Array, sizes: PackedVector2Array,
		thick: PackedFloat32Array, order: PackedFloat32Array) -> Dictionary:
	var n := places.size()
	var lies := PackedFloat32Array()
	var tip := PackedFloat32Array()
	var lean := PackedFloat32Array()
	lies.resize(n)
	tip.resize(n)
	lean.resize(n)
	var laid := range(n)
	laid.sort_custom(func(a: int, b: int) -> bool:
		return order[a] < order[b] or (order[a] == order[b] and a < b))
	var reach := PackedFloat32Array()
	var cs := PackedVector2Array()
	reach.resize(n)
	cs.resize(n)
	for k in n:
		reach[k] = sizes[k].length() * 0.5
		cs[k] = Vector2(cos(turns[k]), sin(turns[k]))
	var down := PackedInt32Array()
	for k: int in laid:
		var c := cs[k].x
		var s := cs[k].y
		var hw := sizes[k].x * 0.5
		var hl := sizes[k].y * 0.5
		var at := places[k]
		# its middle, then its corners: far left, far right, near left, near right (far is -z, its length's end)
		var pts := PackedVector2Array([at,
			at + Vector2(-hw * c - hl * s, hw * s - hl * c), at + Vector2(hw * c - hl * s, -hw * s - hl * c),
			at + Vector2(-hw * c + hl * s, hw * s + hl * c), at + Vector2(hw * c + hl * s, -hw * s + hl * c)])
		var under := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
		var least := 0.0
		# the highest under each point, whatever the order asked: the last laid first (they lie highest), and one no higher
		# than what is under every point already skipped
		for d in range(down.size() - 1, -1, -1):
			var j := down[d]
			var top := lies[j] + thick[j]
			if top <= least:
				continue
			var off := places[j] - at
			var far := reach[j] + reach[k]
			if off.length_squared() > far * far:
				continue
			# (each point in the lower thing's own frame, inline: a call a point is most of the cost)
			var jc := cs[j].x
			var js := cs[j].y
			var jw := sizes[j].x * 0.5
			var jl := sizes[j].y * 0.5
			for q in 5:
				if top > under[q]:
					var dx := pts[q].x - places[j].x
					var dz := pts[q].y - places[j].y
					if absf(dx * jc - dz * js) <= jw and absf(dx * js + dz * jc) <= jl:
						under[q] = top
			# a lower thing whose middle lies under this one's outline holds it up there too, wherever its corners fall
			if top > under[0] and absf(-off.x * c + off.y * s) <= hw and absf(-off.x * s - off.y * c) <= hl:
				under[0] = top
			least = minf(minf(minf(under[0], under[1]), minf(under[2], under[3])), under[4])
		var corners := (under[1] + under[2] + under[3] + under[4]) * 0.25
		lies[k] = maxf(under[0], corners)
		var far := (under[1] + under[2]) * 0.5
		var near := (under[3] + under[4]) * 0.5
		var left := (under[1] + under[3]) * 0.5
		var right := (under[2] + under[4]) * 0.5
		tip[k] = clampf(rad_to_deg(atan2(far - near, maxf(sizes[k].y, 1e-6))), -TILT_MOST, TILT_MOST)
		lean[k] = clampf(rad_to_deg(atan2(right - left, maxf(sizes[k].x, 1e-6))), -TILT_MOST, TILT_MOST)
		down.append(k)
	return {"lies": lies, "tip": tip, "lean": lean}


## Whether the outline of a thing at [param at], turned [param turn], [param size] across and along, holds point [param p].
static func _holds(at: Vector2, turn: float, size: Vector2, p: Vector2) -> bool:
	return _holds_by(at, Vector2(cos(turn), sin(turn)), size, p)


## Whether the outline of a thing at [param at], turned by [param cs] (its turn's cosine and sine), [param size] across and
## along, holds point [param p].
static func _holds_by(at: Vector2, cs: Vector2, size: Vector2, p: Vector2) -> bool:
	var d := p - at
	return absf(d.x * cs.x - d.y * cs.y) <= size.x * 0.5 and absf(d.x * cs.y + d.y * cs.x) <= size.y * 0.5
