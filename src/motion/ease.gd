extends RefCounted
class_name Ease

## Ease - how a move's progress goes from 0 to 1 over its time: the one library of easings. Each kind is a row of [constant
## KINDS] and a typed static function of `u` (0..1 of the time, clamped) giving how far along it is: 0 at the start and 1 at
## the end, except `spike`, which is 0 at both and 1 halfway, and `spring`, which goes past 1 and settles back by the end.
##
## Three kinds take a shape, four numbers held in a Vector4 (a channel's key writes them as `[name, number...]`): `steps` its
## count, `bezier` its handles (x1, y1, x2, y2, as CSS's cubic-bezier), `spring` how far past it swings and how many swings it
## makes. [method at] matches a kind's name; a caller that eases every frame resolves the name once with [method code] and
## calls [method by] or [method shaped] with the int. AN UNKNOWN NAME IS AN ERROR: reported once, naming it, and eased
## linearly ([method told] says whether it was).
##
## Pure and allocation-free past [method code]; safe on a worker.
##
## Test: tests/motion/ease_unit.gd.

enum Kind { LINEAR, SMOOTH, SMOOTHER, IN_QUAD, OUT_QUAD, IN_CUBIC, OUT_CUBIC, SPIKE, STEPS, BEZIER, SPRING }

const KINDS := {
	"linear": {"label": "Linear", "blurb": "At one pace from start to end.", "code": Kind.LINEAR},
	"smooth": {"label": "Smooth", "blurb": "Slow at both ends and quickest halfway (smoothstep).",
		"code": Kind.SMOOTH},
	"smoother": {"label": "Smoother",
		"blurb": "Minimum jerk: at rest at both ends, its push rising and falling without a jolt - how a hand moves a thing.",
		"code": Kind.SMOOTHER},
	"in_quad": {"label": "In", "blurb": "Sets off slowly and speeds up into the end.", "code": Kind.IN_QUAD},
	"out_quad": {"label": "Out", "blurb": "Sets off quickly and slows into the end.", "code": Kind.OUT_QUAD},
	"in_cubic": {"label": "In, strong", "blurb": "Sets off more slowly than In and speeds up harder.", "code": Kind.IN_CUBIC},
	"out_cubic": {"label": "Out, strong", "blurb": "Sets off more quickly than Out and slows longer.", "code": Kind.OUT_CUBIC},
	"spike": {"label": "Spike", "blurb": "Up and back down: none at both ends, all of it halfway.", "code": Kind.SPIKE},
	"steps": {"label": "Steps",
		"blurb": "Jumps in even steps and holds between them, as a drawing held for a few frames; its shape is how many.",
		"code": Kind.STEPS},
	"bezier": {"label": "Curve",
		"blurb": "A cubic Bezier from start to end through two handles, as CSS's cubic-bezier (x1, y1, x2, y2).",
		"code": Kind.BEZIER},
	"spring": {"label": "Spring",
		"blurb": "Let go like a spring: past the end, back and settled by it; its shape is how far past and how many swings.",
		"code": Kind.SPRING},
}

## A `steps` ease's count where its shape gives none.
const STEPS := 4
## A `bezier` ease's handles where its shape gives none: CSS's `ease`.
const BEZIER := Vector4(0.25, 0.1, 0.25, 1.0)
## A `spring` ease's overshoot (a share past the end on its first swing) and swings where its shape gives none.
const SPRING := Vector2(0.1, 3.0)

static var _told := {}               # an unknown name already reported
static var _lock := Mutex.new()


## [param kind]'s progress at [param u] of the move, in its default shape.
static func at(kind: StringName, u: float) -> float:
	return by(code(kind), u)


## The [enum Kind] named [param kind]: -1, reported once, for a name [constant KINDS] does not have.
static func code(kind: StringName) -> int:
	var row: Variant = KINDS.get(kind)
	if row == null:
		report(kind, "an ease (%s)" % ", ".join(KINDS.keys()))
		return -1
	return int((row as Dictionary)["code"])


## Whether [param kind] names an ease.
static func known(kind: StringName) -> bool:
	return KINDS.has(kind)


## Kind [param kind_code]'s progress at [param u], in its default shape (-1, an unknown name: linear).
static func by(kind_code: int, u: float) -> float:
	return shaped(kind_code, u, shape(kind_code))


## Kind [param kind_code]'s progress at [param u] in [param form] ([method shape]).
static func shaped(kind_code: int, u: float, form: Vector4) -> float:
	match kind_code:
		Kind.SMOOTH:
			return smooth(u)
		Kind.SMOOTHER:
			return smoother(u)
		Kind.IN_QUAD:
			return in_quad(u)
		Kind.OUT_QUAD:
			return out_quad(u)
		Kind.IN_CUBIC:
			return in_cubic(u)
		Kind.OUT_CUBIC:
			return out_cubic(u)
		Kind.SPIKE:
			return spike(u)
		Kind.STEPS:
			return steps(u, int(form.x))
		Kind.BEZIER:
			return bezier(u, form.x, form.y, form.z, form.w)
		Kind.SPRING:
			return spring(u, form.x, form.y)
	return linear(u)


## Kind [param kind_code]'s default shape (nothing for a kind that takes none).
static func shape(kind_code: int) -> Vector4:
	match kind_code:
		Kind.STEPS:
			return Vector4(STEPS, 0.0, 0.0, 0.0)
		Kind.BEZIER:
			return BEZIER
		Kind.SPRING:
			return Vector4(SPRING.x, SPRING.y, 0.0, 0.0)
	return Vector4.ZERO


## Kind [param kind_code]'s shape as a key writes it: its default, each of [param numbers] (what follows the name in
## `[name, number...]`) taking the next place of it.
static func shape_from(kind_code: int, numbers: Array) -> Vector4:
	var out := shape(kind_code)
	for i in mini(numbers.size(), 4):
		if numbers[i] is float or numbers[i] is int:
			out[i] = float(numbers[i])
	return out


## Reports [param name], unknown as [param what], once for each name.
static func report(name: StringName, what: String) -> void:
	_lock.lock()
	var first := not _told.has(name)
	_told[name] = true
	_lock.unlock()
	if first:
		push_error("ghost: Ease - '%s' is not %s" % [name, what])


## Whether [param name] has been reported unknown.
static func told(name: StringName) -> bool:
	_lock.lock()
	var out := _told.has(name)
	_lock.unlock()
	return out


static func linear(u: float) -> float:
	return clampf(u, 0.0, 1.0)


## Smoothstep: 3u^2 - 2u^3.
static func smooth(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Minimum jerk (Flash and Hogan): 10u^3 - 15u^4 + 6u^5, at rest at both ends, its acceleration rising and falling
## without a step.
static func smoother(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


static func in_quad(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x


static func out_quad(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


static func in_cubic(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * x


static func out_cubic(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


## Up and back down: sin(PI u), 0 at both ends and 1 halfway.
static func spike(u: float) -> float:
	return sin(PI * clampf(u, 0.0, 1.0))


## [param n] even steps (at least one), each held until the next: 0 until the first jump, 1 at the end.
static func steps(u: float, n: int) -> float:
	var count := float(maxi(n, 1))
	return floorf(clampf(u, 0.0, 1.0) * count) / count


## A cubic Bezier from (0, 0) to (1, 1) through handles ([param x1], [param y1]) and ([param x2], [param y2]), as CSS's
## cubic-bezier: the curve's height where it is [param u] across (the handles' x held to 0..1, their y free to overshoot).
static func bezier(u: float, x1: float, y1: float, x2: float, y2: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	# x(s) = ((xa s + xb) s + xc) s, and y the same
	var xc := 3.0 * clampf(x1, 0.0, 1.0)
	var xb := 3.0 * (clampf(x2, 0.0, 1.0) - clampf(x1, 0.0, 1.0)) - xc
	var xa := 1.0 - xc - xb
	var yc := 3.0 * y1
	var yb := 3.0 * (y2 - y1) - yc
	var ya := 1.0 - yc - yb
	# the curve's parameter where it is u across: Newton's steps, then halving where they stall
	var s := u
	var found := false
	for _i in 8:
		var off := ((xa * s + xb) * s + xc) * s - u
		if absf(off) < 1e-7:
			found = true
			break
		var slope := (3.0 * xa * s + 2.0 * xb) * s + xc
		if absf(slope) < 1e-6:
			break
		s -= off / slope
	if not found or s < 0.0 or s > 1.0:
		var lo := 0.0
		var hi := 1.0
		s = u
		for _i in 40:
			var x := ((xa * s + xb) * s + xc) * s
			if absf(x - u) < 1e-7:
				break
			if x < u:
				lo = s
			else:
				hi = s
			s = (lo + hi) * 0.5
	return ((ya * s + yb) * s + yc) * s


## A damped spring let go toward 1 from rest: past it by about [param overshoot] (a share) on its first swing, [param swings]
## swings over the move (each one past or short of 1), and at 1 exactly at the end.
static func spring(u: float, overshoot: float, swings: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	var w := PI * maxf(swings, 0.5)
	var a := -log(clampf(overshoot, 1e-4, 0.9)) * w / PI
	var left := exp(-a * u) * (cos(w * u) + a / w * sin(w * u))
	var last := exp(-a) * (cos(w) + a / w * sin(w))
	return 1.0 - left + last * u
