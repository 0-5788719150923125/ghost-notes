extends RefCounted
class_name PointWay

## PointWay - the way a point goes under a law ([Motions] `_point_law`): round a middle (`around`, with its radius, period,
## direction, start and lift), held at a place (`at`, worked over by a `rub`), or through keys ([PathKey]) - and pressed onto a
## surface (`press`, `gap`). A circle's and a rub's track is its own way ([ActTrack] extends it); an aim's `tip` and `grip` are
## one each, with the point of the tool they name. Places are a point by name or [x, y, z] centimeters on the table; numbers that
## may be formulas are Variants ([WorkLaws.num]). Made once by [Motions]; read, never written, once the acts are bound, but for
## the hand that works it ([member hand_seed], set as the acts are fitted).

var point := ""                   # an aim's end: the tool's point it moves
var has_around := false
var around: Variant = null
var lift: Variant = 0.0           # a circle's rise (cm, a number or a formula); a carry's lift (cm)
var has_radius := false
var radius := Vector2.ZERO
var period: Variant = 1.5         # a circle's (or a swing's) seconds a round (a number or a formula)
var dir := 1.0
var start := 0.0
var has_at := false
var at: Variant = null
var has_rub := false
var rub: Dictionary = {}          # a verb law's settings, as [method WorkLaws.rub_at] reads them: {law, pace, reach, lift, dir}
var keys: Array[PathKey] = []
var has_press := false
var press := ""
var gap := 0.15
var has_hand_seed := false
var hand_seed := 0                # whose hand works it: the seed of its rounds ([method Hands.round_of])


## Keep [param seed] as the hand that works it.
func keep_hand(seed: int) -> void:
	hand_seed = seed
	has_hand_seed = true


## The way's own fields copied from [param other].
func copy_way(other: PointWay) -> void:
	point = other.point
	has_around = other.has_around
	around = other.around
	lift = other.lift
	has_radius = other.has_radius
	radius = other.radius
	period = other.period
	dir = other.dir
	start = other.start
	has_at = other.has_at
	at = other.at
	has_rub = other.has_rub
	rub = other.rub
	keys = other.keys
	has_press = other.has_press
	press = other.press
	gap = other.gap
	has_hand_seed = other.has_hand_seed
	hand_seed = other.hand_seed


## A copy of this way.
func copy() -> PointWay:
	var out := PointWay.new()
	out.copy_way(self)
	return out


## The way's fields written into [param out] (a tool's reply, a test): only what it has.
func way_into(out: Dictionary) -> void:
	if not point.is_empty():
		out["point"] = point
	if has_around:
		out["around"] = around
	if has_radius:
		out["radius"] = radius
		out["lift"] = lift
		out["period"] = period
		out["dir"] = dir
		out["start"] = start
	if has_at:
		out["at"] = at
	if has_rub:
		out["rub"] = rub
	if not keys.is_empty():
		out["keys"] = keys.map(func(k: PathKey) -> Dictionary: return k.to_dict())
	if has_press:
		out["press"] = press
		out["gap"] = gap
	if has_hand_seed:
		out["_hand"] = hand_seed


## The way as it is written out.
func to_dict() -> Dictionary:
	var out := {}
	way_into(out)
	return out
