extends RefCounted
class_name PictureFit

## PictureFit - a picture fitted to a place: over all of it, what does not fit cut evenly off both ends ([method cover]); whole
## inside it, its middle the place's ([method contain]); or laid down as a hand sweeps over it, row by row ([method swept]), and
## which part of the picture any part of it shows ([method part_of]).
##
## Pure. Test: tests/geometry/picture_fit_unit.gd.


## What of a picture [param size] big is seen when it covers a place [param place] big: the whole of it one way, the other way
## cut evenly off both ends.
static func cover(size: Vector2, place: Vector2) -> Rect2:
	var want := place.x / place.y
	if size.x / size.y > want:
		var w := size.y * want
		return Rect2((size.x - w) * 0.5, 0.0, w, size.y)
	var h := size.x / want
	return Rect2(0.0, (size.y - h) * 0.5, size.x, h)


## Where a picture [param size] big lies whole in [param place].
static func contain(size: Vector2, place: Rect2) -> Rect2:
	var sized := size * minf(place.size.x / size.x, place.size.y / size.y)
	return Rect2(place.get_center() - sized * 0.5, sized)


## The parts of [param box] (where a picture lies) swept so far by a hand at [param at], which goes over [param place] in [param
## rows] rows, left to right and back again: the rows above its own whole, and its own as far as it has come. Parts with nothing
## in them are left out.
static func swept(box: Rect2, place: Rect2, at: Vector2, rows: int) -> Array[Rect2]:
	var deep := place.size.y / float(maxi(rows, 1))
	var row := clampi(int(floor((at.y - place.position.y) / deep)), 0, maxi(rows, 1) - 1)
	var cut := place.position.y + deep * float(row)
	var x := clampf(at.x, box.position.x, box.end.x)
	var from := box.position.x if row % 2 == 0 else x
	var to := x if row % 2 == 0 else box.end.x
	var out: Array[Rect2] = []
	for part: Rect2 in [Rect2(box.position, Vector2(box.size.x, maxf(cut - box.position.y, 0.0))),
		Rect2(from, cut, to - from, deep)]:
		var got := part.intersection(box)
		if got.size.x > 0.0 and got.size.y > 0.0:
			out.append(got)
	return out


## What of a picture [param size] big lying at [param box] shows in [param part] of it.
static func part_of(size: Vector2, box: Rect2, part: Rect2) -> Rect2:
	return Rect2((part.position - box.position) / box.size * size, part.size / box.size * size)
