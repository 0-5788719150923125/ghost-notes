extends RefCounted
class_name Clumps

## Clumps - a cloud of points gathered where rows say: balls dense at their middles and rings dense along their rims, each taking
## its share of the points, every place falling off as a gaussian does.
##
## A row is a [Clump] ([method of]): its `kind`, and
##   share    how much of the points the rows before it left it takes; the last row takes what is left
##   at       its middle
##   size     a ball's spread
##   radius   a ring's, `width` how far its rim spreads and `depth` how far it spreads out of its plane (x and y)
##   other    [share, radius]: the share of a ring's own points that stand at another radius
##
## [method cloud] draws from the dice it is handed, point by point, and holds nothing.
##
## Test: tests/geometry/clumps_unit.gd


class Clump:
	extends RefCounted
	var ring := false
	var share := 1.0
	var at := Vector3.ZERO
	var size := 0.1
	var radius := 0.5
	var width := 0.1
	var depth := 0.1
	var other_share := 0.0
	var other_radius := 0.0


const KINDS := ["ball", "ring"]


## The clump [param row] says, its settings by name.
static func of(row: Dictionary) -> Clump:
	var c := Clump.new()
	var kind := String(row.get("kind", "ball"))
	if not KINDS.has(kind):
		push_error("ghost: Clumps - no clump of the kind '%s' (%s)" % [kind, ", ".join(KINDS)])
	c.ring = kind == "ring"
	c.share = float(row.get("share", 1.0))
	var at: Array = row.get("at", [0.0, 0.0, 0.0])
	c.at = Vector3(float(at[0]), float(at[1]), float(at[2]))
	c.size = float(row.get("size", 0.1))
	c.radius = float(row.get("radius", 0.5))
	c.width = float(row.get("width", 0.1))
	c.depth = float(row.get("depth", 0.1))
	var other: Array = row.get("other", [])
	if other.size() == 2:
		c.other_share = float(other[0])
		c.other_radius = float(other[1])
	return c


## [param many] points gathered in [param clumps], each axis then taken [param stretch] times as far.
static func cloud(clumps: Array[Clump], many: int, stretch: Vector3, dice: RandomNumberGenerator) -> PackedVector3Array:
	var out := PackedVector3Array()
	if clumps.is_empty():
		return out
	out.resize(many)
	for i in many:
		var c := clumps[clumps.size() - 1]
		for k in clumps.size() - 1:
			if dice.randf() < clumps[k].share:
				c = clumps[k]
				break
		out[i] = (_in_ring(c, dice) if c.ring else _in_ball(c, dice)) * stretch
	return out


static func _in_ball(c: Clump, dice: RandomNumberGenerator) -> Vector3:
	return Vector3(gauss(dice), gauss(dice), gauss(dice)) * c.size + c.at


static func _in_ring(c: Clump, dice: RandomNumberGenerator) -> Vector3:
	var a := dice.randf() * TAU
	var r := c.radius
	if c.other_share > 0.0 and dice.randf() < c.other_share:
		r = c.other_radius
	r += gauss(dice) * c.width
	return Vector3(cos(a) * r, sin(a) * r, gauss(dice) * c.depth) + c.at


## A number about 0 that strays by 1 (Box-Muller).
static func gauss(dice: RandomNumberGenerator) -> float:
	return sqrt(-2.0 * log(maxf(1e-6, dice.randf()))) * cos(TAU * dice.randf())
