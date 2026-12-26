class_name SlabGround
extends Object

## SlabGround - the top of a slab a city stands on where there is no land, as the pictures what lives on the ground reads
## ([GroundLife]): how high it is, where it ends, how far each place is from the streets cut in it and what stands on it.
##
##   var slab := SlabGround.of(placed)      # {} with none; {top, ends, lanes, lanes_rect, cover, cover_rect} (a worker's)
##
## The slab is the broad flat copy the most things stand on, the highest of two alike, taken for its own box: one that is round,
## or has holes, is taken for the square it fills. Its top is where what stands on it has its feet, or the box's where nothing
## does. Heights and ends are cm, the pictures' rectangles m.
##
## Test: tests/world/slab_ground_unit.gd.

## How flat a slab is at least, its thickness a share of its narrower side.
const FLAT := 0.25
## How far in from its edges it ends for what lives on it (cm).
const IN := 1.5
## The most broad copies looked at.
const MOST := 12


static func of(placed: Array[Distribution.Placed]) -> Dictionary:
	var broad: Array[Vector2i] = []
	for i in placed.size():
		var p := placed[i]
		for j in p.count() if not p.moving and not p.afield else 0:
			var s := p.size[j]
			if minf(s.x, s.z) > Distribution.THING_WIDEST and s.y < minf(s.x, s.z) * FLAT:
				broad.append(Vector2i(i, j))
	var slab: Distribution.Placed = null
	var at := 0
	var top := 0.0
	var feet := PackedFloat32Array()
	for b: Vector2i in broad.slice(0, MOST):
		var p := placed[b.x]
		var low := p.bottom[b.y]
		var high := low + p.size[b.y].y
		var on := PackedFloat32Array()
		for other in placed:
			for y in other.bottom if other != p and not other.moving else PackedFloat32Array():
				if y >= low and y <= high + 0.5:
					on.append(y)
		if slab == null or on.size() > feet.size() or on.size() == feet.size() and high > top:
			slab = p
			at = b.y
			top = high
			feet = on
	if slab == null:
		return {}
	if not feet.is_empty():
		feet.sort()
		top = feet[feet.size() / 2]
	var half := _half(slab.size[at], slab.yaw[at] if at < slab.yaw.size() else 0.0) - Vector2.ONE * IN
	var out := {"top": top, "ends": Vector4(slab.at[at].x - half.x, slab.at[at].y - half.y, slab.at[at].x + half.x,
		slab.at[at].y + half.y)}
	var worn := DistributedPart.lanes_worn(placed, 0.0, [], true, 1.0)
	if not worn.is_empty():
		out["lanes"] = worn["image"]
		out["lanes_rect"] = worn["rect"]
	var cover := DistributedPart.cover_of(placed)
	if not cover.is_empty():
		out["cover"] = cover["image"]
		out["cover_rect"] = cover["rect"]
	var small := DistributedPart.cover_of(placed, true)
	if not small.is_empty():
		out["cover_near"] = small["image"]
		out["cover_near_rect"] = small["rect"]
	return out


## Half the box along the axes that lies whole within a slab [param size] across turned by [param yaw] (degrees, cm): its own at a
## quarter turn, else the widest of the same shape.
static func _half(size: Vector3, yaw: float) -> Vector2:
	var a := deg_to_rad(yaw)
	var c := absf(cos(a))
	var s := absf(sin(a))
	var h := Vector2(size.x, size.z) * 0.5
	var own := h if c >= s else Vector2(h.y, h.x)
	return own * minf(h.x / (own.x * c + own.y * s), h.y / (own.x * s + own.y * c))
