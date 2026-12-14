extends RefCounted
class_name Cogs

## Cogs - a circle cut into teeth, and the turn at which two such circles interlock.
##
## Two wheels mesh when their teeth are one size: a wheel of radius r and tooth size m has 2r / m of them ([method teeth]). Where
## they touch, a tooth of one stands in a gap of the other, and they turn opposite ways, each at a pace inverse to its teeth, so
## that once they interlock they always do ([method meshed]).
##
## Angles are in radians and an outline's circle has a radius of 1, its teeth standing out of it and cut into it by as much as
## told.
##
## Test: tests/geometry/cogs_unit.gd


## How many teeth [param size] across a wheel of [param radius] has, never under [param least].
static func teeth(radius: float, size: float, least: int) -> int:
	return maxi(least, roundi(2.0 * radius / size))


## The rim of a wheel of [param many] teeth, closed: each tooth a trapezoid from [param inner] out to [param outer], its tip
## [param tip] of the way to the next tooth to either side of its middle and its foot [param foot].
static func outline(many: int, inner: float, outer: float, tip: float, foot: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var apart := TAU / float(many)
	for k in many:
		var mid := float(k) * apart
		out.append(Vector2(cos(mid - foot * apart), sin(mid - foot * apart)) * inner)
		out.append(Vector2(cos(mid - tip * apart), sin(mid - tip * apart)) * outer)
		out.append(Vector2(cos(mid + tip * apart), sin(mid + tip * apart)) * outer)
		out.append(Vector2(cos(mid + foot * apart), sin(mid + foot * apart)) * inner)
	out.append(out[0])
	return out


## How a wheel of [param many] teeth stands and turns, as [its angle, its pace], meshed on one of [param on_many] that stands at
## [param on_angle] and turns at [param on_pace], their middles in line at the angle [param toward] from that one to it.
static func meshed(on_angle: float, on_pace: float, on_many: int, toward: float, many: int) -> PackedFloat64Array:
	var there := (toward - on_angle) * float(on_many) / TAU      # how many teeth along the other they touch
	return PackedFloat64Array([(toward + PI) - (0.5 - there) * TAU / float(many), -on_pace * float(on_many) / float(many)])


## How far, in teeth, two meshed wheels are from a tooth in the middle of a gap where they touch: 0 where they interlock, 0.5
## tooth on tooth. The first stands at [param a] with [param a_many] teeth, the other at [param b], [param toward] as above.
static func clash(a: float, a_many: int, b: float, b_many: int, toward: float) -> float:
	var sum := (toward - a) * float(a_many) / TAU + (toward + PI - b) * float(b_many) / TAU
	return absf(fposmod(sum, 1.0) - 0.5)
