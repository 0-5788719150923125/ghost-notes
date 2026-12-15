extends RefCounted
class_name Filament

## Filament - an organic growing path: root, tendril, lightning, thread, or fur.
##
## A path is grown segment by segment by following a [Flow2D] field (so it meanders and curls), turning toward that flow
## through a nonlinearity, branching stochastically, tapering as it goes, and carrying a per-segment birth time so it can be
## revealed along a growth front. Its [Form] sets the character: roots that spread and droop, tendrils that coil, lightning
## that kinks and forks, threads that flow, fur that holds a lean. Built once from a seed; drawn growing, colored by a [Shade].
##
## All coordinates are ghost's centered unit-fraction space; widths are pixels. The layer of them is `src/layers/strands.gd`.

## form -> shaping config. flow_follow: how hard it turns toward the flow. branch: per-step fork chance. spread: fork
## half-angle. jitter: per-step wobble. kink: occasional sharp deflection (lightning). taper: width kept per segment.
## bias_ang/bias_amt: a pull toward a fixed heading (gravity / upward reach). tendril: the chance a fork also frays into a
## hair-thin stub. A caller may give a path a pull direction of its own ([method grow]), as each tuft of fur has.
const FORMS := {
	"root":      {"flow_follow": 0.45, "branch": 0.30, "max_depth": 4, "ratio": 0.74,
		"spread": 0.62, "jitter": 0.05, "kink": 0.0, "taper": 0.90, "bias_ang": 1.5708, "bias_amt": 0.14, "tendril": 0.0},
	"tendril":   {"flow_follow": 0.80, "branch": 0.16, "max_depth": 3, "ratio": 0.80,
		"spread": 0.70, "jitter": 0.03, "kink": 0.0, "taper": 0.93, "bias_ang": -1.5708, "bias_amt": 0.05, "tendril": 0.0},
	"lightning": {"flow_follow": 0.22, "branch": 0.34, "max_depth": 4, "ratio": 0.70,
		"spread": 0.60, "jitter": 0.30, "kink": 0.55, "taper": 0.82, "bias_ang": 1.5708, "bias_amt": 0.10, "tendril": 0.26},
	"thread":    {"flow_follow": 0.92, "branch": 0.05, "max_depth": 2, "ratio": 0.85,
		"spread": 0.50, "jitter": 0.01, "kink": 0.0, "taper": 0.96, "bias_ang": 0.0, "bias_amt": 0.0, "tendril": 0.0},
	"fur":       {"flow_follow": 0.22, "branch": 0.05, "max_depth": 1, "ratio": 0.85,
		"spread": 0.55, "jitter": 0.05, "kink": 0.0, "taper": 0.965, "bias_ang": 0.0, "bias_amt": 0.11, "tendril": 0.0},
}

const MAX_SEGS := 3000        # safety cap against a pathological branch explosion


## A row of [constant FORMS] as a path grows by it, read once ([method named]) and held by whoever grows many.
class Form:
	extends RefCounted
	var flow_follow := 0.45
	var branch := 0.3
	var max_depth := 4
	var ratio := 0.74
	var spread := 0.62
	var jitter := 0.05
	var kink := 0.0
	var taper := 0.9
	var bias_ang := 0.0
	var bias_amt := 0.0
	var tendril := 0.0

	## The form [param name]; one not in [constant FORMS] is an error, and a root.
	static func named(name: String) -> Form:
		if not FORMS.has(name):
			push_error("ghost: Filament - no form named '%s'" % name)
		var row: Dictionary = FORMS.get(name, FORMS["root"])
		var f := Form.new()
		for k: String in row:
			f.set(k, row[k])
		return f


## What a path is colored by, along its length and by its branch depth.
class Shade:
	extends RefCounted
	const FINE := 36.0           # the grain's bands along a path
	var hue := 0.0
	var hue_depth := 0.0         # added each branch depth
	var hue_along := 0.0         # added from base to tip
	var sat := 0.5
	var pale := 0.0              # how much of its saturation the tip has lost
	var value := 0.45            # brightness at the base
	var rise := 0.0              # added from base to tip
	var grain := 0.0             # faint bands along it
	var bright := 1.0            # scales the whole brightness
	var alphas := PackedFloat32Array([1.0])    # by branch depth; the last one's past its end
	var tip := Color(1.0, 1.0, 1.0, 0.9)       # the bud at the live tip

	## The color [param along] the path (0 base .. 1 tip) on a branch [param depth] deep.
	func at(depth: int, along: float) -> Color:
		var v := value + rise * along + grain * sin(along * FINE + float(depth) * 1.7)
		return Color.from_hsv(fposmod(hue + hue_depth * float(depth) + hue_along * along, 1.0),
			clampf(sat * (1.0 - pale * along), 0.0, 1.0), clampf(bright * clampf(v, 0.1, 1.0), 0.0, 1.0),
			alphas[mini(depth, alphas.size() - 1)])


# Each segment: its ends (unit fractions), its widths there (px), its birth times (0..1 along the longest root-to-tip path) and
# its branch depth.
var _a := PackedVector2Array()
var _b := PackedVector2Array()
var _w0 := PackedFloat32Array()
var _w1 := PackedFloat32Array()
var _born0 := PackedFloat32Array()
var _born1 := PackedFloat32Array()
var _depth := PackedInt32Array()
var _total := 0.0             # max arclength to any tip (normalizer for born times)
var _max_depth := 0           # deepest branch level (so trunk vs tip can be told apart)


## The deepest branch level reached (0 = an unbranched trunk), so a caller can fade or color a filament by depth.
func max_depth() -> int:
	return _max_depth


## How many segments it has.
func size() -> int:
	return _a.size()


## A point on it already [param revealed], and the way it runs there: Vector3(x, y, heading), [param rng] choosing among
## them; Vector3.INF where a few tries find none.
func point_on(revealed: float, rng: RandomNumberGenerator) -> Vector3:
	for _attempt in (6 if not _a.is_empty() else 0):
		var i := rng.randi() % _a.size()
		if _born0[i] <= revealed:
			var p := _a[i].lerp(_b[i], rng.randf())
			return Vector3(p.x, p.y, (_b[i] - _a[i]).angle())
	return Vector3.INF


## Grow a filament of [param form] from [param origin] heading [param heading] (radians), of about [param length] over
## [param steps] segments, starting [param width] px wide, following [param flow]. Seeded by [param rng]. [param cluster]
## (0..1) makes the growth chunky: each forked branch's reveal time is delayed past its parent's, so the shape accumulates
## region by region; 0 is a smooth, uniform front. [param pull], if not NAN, replaces the form's own bias_ang.
static func grow(form: Form, origin: Vector2, heading: float, length: float, width: float, steps: int, flow: Flow2D,
		rng: RandomNumberGenerator, cluster := 0.0, pull := NAN) -> Filament:
	var f := Filament.new()
	f._build(origin, heading, length / float(maxi(1, steps)), width, 0, steps, form, flow, rng, 0.0, cluster,
		form.bias_ang if is_nan(pull) else pull)
	if f._total > 0.0:
		for i in f._a.size():
			f._born0[i] /= f._total
			f._born1[i] /= f._total
	return f


func _build(p: Vector2, ang: float, seg_len: float, width: float, depth: int, steps: int, form: Form, flow: Flow2D,
		rng: RandomNumberGenerator, born: float, cluster: float, pull: float) -> void:
	var w := width
	for s in steps:
		if _a.size() >= MAX_SEGS:
			return
		# Turn toward the flow (nonlinear follow), then a gentle pull toward the form's bias heading, then wobble and the
		# occasional kink.
		ang = lerp_angle(ang, flow.angle_at(p, ang), form.flow_follow)
		if form.bias_amt > 0.0:
			ang = lerp_angle(ang, pull, form.bias_amt)
		ang += rng.randf_range(-1.0, 1.0) * form.jitter
		if form.kink > 0.0 and rng.randf() < 0.5:
			ang += rng.randf_range(-1.0, 1.0) * form.kink
		p = _lay(p, ang, seg_len, w, w * form.taper, born, depth)
		w *= form.taper
		born += seg_len

		# Fork: a child continues from here, shorter, thinner, one depth deeper.
		if depth < form.max_depth and rng.randf() < form.branch:
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			# Clustered growth: delay the child's birth time so it reveals as a later chunk, after this run.
			var gap := seg_len * cluster * rng.randf_range(1.5, 4.5)
			_build(p, ang + side * form.spread, seg_len * form.ratio, w * 0.7, depth + 1,
				maxi(2, int(float(steps) * form.ratio)), form, flow, rng, born + gap, cluster, pull)

			# Tiny tendril: a brief hair-thin offshoot at a sharp angle that does not keep growing (the fine fuzz lightning frays
			# into).
			if form.tendril > 0.0 and rng.randf() < form.tendril:
				var tside := 1.0 if rng.randf() < 0.5 else -1.0
				_stub(p, ang + tside * form.spread * 1.7, seg_len * 0.5, w * 0.5, born + gap, form.max_depth, rng)


# A short dead-end offshoot (1-3 kinky segments, no recursion) - a "tendril".
func _stub(p: Vector2, ang: float, seg_len: float, width: float, born: float, depth: int, rng: RandomNumberGenerator) -> void:
	for s in rng.randi_range(1, 3):
		if _a.size() >= MAX_SEGS:
			return
		ang += rng.randf_range(-1.0, 1.0) * 0.5
		p = _lay(p, ang, seg_len, width, width * 0.7, born, depth)
		width *= 0.7
		born += seg_len


# One segment from `p`; its far end.
func _lay(p: Vector2, ang: float, seg_len: float, w0: float, w1: float, born: float, depth: int) -> Vector2:
	var np := p + Vector2(cos(ang), sin(ang)) * seg_len
	_a.append(p)
	_b.append(np)
	_w0.append(w0)
	_w1.append(w1)
	_born0.append(born)
	_born1.append(born + seg_len)
	_depth.append(depth)
	_total = maxf(_total, born + seg_len)
	_max_depth = maxi(_max_depth, depth)
	return np


## Draw the filament revealed up to growth front [param grown] (0..1), its points carried to pixels by [param to_px] (a scale,
## and a turn where it leans), colored by [param shade]. A bud glows at the live tip while it grows.
##
## [param jitter] (unit-fraction) + [param t] (time) give a timelapse twitch: the trunk is steady while young tips tremble, and
## segments at the advancing front shake hardest.
func draw_growing(ci: CanvasItem, to_px: Transform2D, grown: float, shade: Shade, jitter := 0.0, t := 0.0) -> void:
	var maxd := float(maxi(1, _max_depth))
	for i in _a.size():
		if _born0[i] > grown:
			continue                                  # not yet reached by the front
		var col := shade.at(_depth[i], _born0[i])
		if col.a < 0.004:
			continue
		var frac := 1.0
		if _born1[i] > grown:
			frac = clampf((grown - _born0[i]) / maxf(1e-6, _born1[i] - _born0[i]), 0.0, 1.0)
		var jo := Vector2.ZERO
		if jitter > 0.0:
			# Stable trunk, twitchy tip (by depth), strongest near the live front.
			var front_f := clampf(1.0 - (grown - _born1[i]) / 0.18, 0.0, 1.0)
			var ph := float(i + 1) * 1.7
			jo = Vector2(sin(t * 5.0 + ph), cos(t * 4.3 + ph * 1.3)) \
				* (jitter * float(_depth[i]) / maxd * (0.25 + 0.75 * front_f))
		var b := to_px * (_a[i].lerp(_b[i], frac) + jo)
		var w := maxf(0.6, lerpf(_w0[i], _w1[i], frac))
		ci.draw_line(to_px * (_a[i] + jo), b, col, w, true)
		if frac > 0.0 and frac < 1.0:                 # the live, advancing tip
			ci.draw_circle(b, w * 1.3, shade.tip)
