extends RefCounted
class_name Deforms

## Deforms - a chain of nonlinear transforms worked on a whole shape, each on what the one before it made: stretched on any axis,
## narrowed toward its top, twisted, leaned, bent round a drum, or shaped down its height by a `curve` of any number of evenly
## spaced points. A thing's `warps` ([Props]): a tower that narrows and turns as it rises, a tree's trunk that sways, a bridge's
## arch.
##
## A chain is a list of steps, each a row of [constant STEPS] (`use` and its numbers, lengths in centimeters). Heights are
## measured from the bottom of what the step is handed and the middle it narrows, twists and bends about is the middle of that
## seen from above, each step measuring what the one before made. What bends or twists needs rows to bend along: [method rows]
## says how many bands a chain wants, and [method sliced] cuts a shape at that many heights first, so a box drawn as six faces
## bends whole.
##
## A shape is a soup of triangles: points and normals, and, carried along unchanged where a cut makes new points, any per-point
## numbers beside them ([Soup]). [method worked] moves every point and turns its normal by the inverse transpose of the chain's
## own slope there (measured), so lighting follows the bend. Pure; the same chain on the same shape gives the same shape.
##
## Test: tests/geometry/deforms_unit.gd.


## A shape as triangles, three points a triangle: [member at] and [member normal], and [member extra] (each a packed float
## array, so many floats a point as its `widths` entry says) cut and carried along with them.
class Soup:
	extends RefCounted
	var at := PackedVector3Array()
	var normal := PackedVector3Array()
	var extra: Array[PackedFloat32Array] = []
	var widths := PackedInt32Array()

	func count() -> int:
		return at.size()


## The steps a chain may take: each its label, what it does, and its numbers (lengths in centimeters).
const STEPS := {
	"scale": {"label": "Scale", "blurb": "Stretched or squashed on each axis about the middle of its base.",
		"fields": {"by": {"type": "vec3", "default": [1.0, 1.0, 1.0], "blurb": "How much wider, taller and deeper (x, y, z)."}}},
	"taper": {"label": "Taper", "blurb": "Narrower toward its top (below 0, wider), across and deep alike or each its own.",
		"fields": {"by": {"type": "number", "min": -1.0, "max": 0.95, "default": 0.0,
				"blurb": "How much narrower its top is than its base, a share."},
			"across": {"type": "number", "min": -1.0, "max": 0.95, "blurb": "Across (x) only, where it differs from `by`."},
			"deep": {"type": "number", "min": -1.0, "max": 0.95, "blurb": "Deep (z) only, where it differs from `by`."}}},
	"twist": {"label": "Twist", "blurb": "Turned about its upright middle more the higher up, until its top has turned so far.",
		"fields": {"by": {"type": "angle", "min": -1080.0, "max": 1080.0, "default": 0.0,
			"blurb": "How far its top turns (degrees)."}}},
	"lean": {"label": "Lean", "blurb": "Its top moved over, its base kept, everything between in a straight slant.",
		"fields": {"by": {"type": "vec2", "default": [0.0, 0.0], "blurb": "How far its top moves (x, z; cm)."}}},
	"bend": {"label": "Bend", "blurb": "Bowed along its height as a rod is round a drum, until its top has turned so far, every slice kept square to the curve.",
		"fields": {"by": {"type": "angle", "min": -270.0, "max": 270.0, "default": 0.0,
			"blurb": "How far its top turns (degrees)."},
			"toward": {"type": "degrees", "default": 0.0,
				"blurb": "Which way it bows: 0 toward its right (+x), 90 its front (+z), 180 its left, 270 its back."}}},
	"curve": {"label": "Curve",
		"blurb": "Shaped down its height by points spaced evenly from its base to its top, smoothly between them: each point says how wide and deep it is there, how far it is moved over and how far turned - a bulb, a waist, a sway, a spiral.",
		"fields": {"points": {"type": "list", "required": true, "blurb": "Two or more, base first.",
				"of": {"type": "record", "fields": {
					"width": {"type": "number", "min": 0.0, "max": 10.0, "default": 1.0,
						"blurb": "How wide there, times its own."},
					"depth": {"type": "number", "min": 0.0, "max": 10.0, "default": 1.0,
						"blurb": "How deep there, times its own."},
					"shift": {"type": "vec2", "default": [0.0, 0.0], "blurb": "How far moved over there (x, z; cm)."},
					"turn": {"type": "angle", "default": 0.0, "blurb": "How far turned about its middle there (degrees)."}}}}}},
}

## The bands each step wants at least, to bend smoothly; a curve wants more, by its points ([method rows]).
const BANDS := {"scale": 0, "taper": 0, "lean": 0, "twist": 10, "bend": 14, "curve": 4}
## The most bands a shape is cut into.
const MOST_BANDS := 64
## The most steps a chain takes, and points a curve has.
const MOST_STEPS := 8
const MOST_POINTS := 32
## A step's shape, for [Schema]: `one_of` by `use`.
static var SHAPE := _shape()


static func _shape() -> Dictionary:
	var shapes := {}
	for k: Variant in STEPS:
		var f: Dictionary = ((STEPS[k] as Dictionary)["fields"] as Dictionary).duplicate()
		f["use"] = {"type": "key", "required": true, "blurb": "Which step."}
		shapes[k] = {"type": "record", "fields": f}
	return {"type": "list", "of": {"type": "one_of", "by": "use", "shapes": shapes}}


## What is wrong with chain [param chain] as written, a line each (an unknown step, a curve of fewer than two points...).
static func problems(chain: Variant) -> PackedStringArray:
	if chain == null:
		return PackedStringArray()
	var out := Schema.problems(chain, SHAPE, "warps")
	if chain is Array:
		if (chain as Array).size() > MOST_STEPS:
			out.append("warps: %d steps, more than the most a chain takes (%d)" % [(chain as Array).size(), MOST_STEPS])
		for i in (chain as Array).size():
			var s: Variant = (chain as Array)[i]
			if s is Dictionary and String((s as Dictionary).get("use", "")) == "curve":
				var n := ((s as Dictionary).get("points", []) as Array).size() if (s as Dictionary).get("points") is Array else 0
				if n < 2 or n > MOST_POINTS:
					out.append("warps[%d]: a curve has 2 to %d points, not %d" % [i, MOST_POINTS, n])
	return out


## Chain [param chain] made safe: every step known, its numbers in range, a step that changes nothing left out. [] for none.
static func sanitize(chain: Variant) -> Array:
	var out: Array = []
	if not (chain is Array):
		return out
	for s: Variant in chain:
		if out.size() >= MOST_STEPS or not (s is Dictionary):
			continue
		var d: Dictionary = s
		var use := String(d.get("use", ""))
		match use:
			"scale":
				var by := _v3(d.get("by"), Vector3.ONE).clamp(Vector3.ONE * 0.05, Vector3.ONE * 20.0)
				if by != Vector3.ONE:
					out.append({"use": use, "by": by})
			"taper":
				var by := _num(d.get("by"), 0.0, -1.0, 0.95)
				var across := _num(d.get("across"), by, -1.0, 0.95)
				var deep := _num(d.get("deep"), by, -1.0, 0.95)
				if across != 0.0 or deep != 0.0:
					out.append({"use": use, "across": across, "deep": deep})
			"twist":
				var by := _num(d.get("by"), 0.0, -1080.0, 1080.0)
				if by != 0.0:
					out.append({"use": use, "by": by})
			"lean":
				var by := _v2(d.get("by"), Vector2.ZERO).clamp(-Vector2.ONE * 3000.0, Vector2.ONE * 3000.0)
				if by != Vector2.ZERO:
					out.append({"use": use, "by": by})
			"bend":
				var by := _num(d.get("by"), 0.0, -270.0, 270.0)
				if absf(by) > 0.01:
					out.append({"use": use, "by": by, "toward": _num(d.get("toward"), 0.0, -360.0, 360.0)})
			"curve":
				var pts: Array = []
				for p: Variant in (d.get("points", []) if d.get("points") is Array else []):
					if pts.size() >= MOST_POINTS:
						break
					var pd: Dictionary = p if p is Dictionary else {}
					pts.append({"width": _num(pd.get("width"), 1.0, 0.0, 10.0), "depth": _num(pd.get("depth"), 1.0, 0.0, 10.0),
						"shift": _v2(pd.get("shift"), Vector2.ZERO).clamp(-Vector2.ONE * 3000.0, Vector2.ONE * 3000.0),
						"turn": _num(pd.get("turn"), 0.0, -1080.0, 1080.0)})
				if pts.size() >= 2:
					out.append({"use": use, "points": pts})
	return out


## Each step as whoever writes a chain reads it: its key, its numbers (each with what it is) and what it does.
static func told() -> Array:
	var out: Array = []
	for k: Variant in STEPS:
		var row: Dictionary = STEPS[k]
		var fields := PackedStringArray()
		for f: Variant in row["fields"]:
			fields.append("`%s` %s" % [f, String(((row["fields"] as Dictionary)[f] as Dictionary).get("blurb", ""))])
		out.append({"key": k, "fields": "; ".join(fields), "blurb": String(row["blurb"])})
	return out


## How many bands a sanitized chain wants a shape cut into (0: it moves straight lines straight, and needs none).
static func rows(chain: Array) -> int:
	var most := 0
	for s: Variant in chain:
		var use := String((s as Dictionary)["use"])
		var want := int(BANDS.get(use, 0))
		if use == "curve":
			want = maxi(want, ((s as Dictionary)["points"] as Array).size() * 4)
		most = maxi(most, want)
	return mini(most, MOST_BANDS)


## [param soup] cut at [param bands] - 1 heights evenly spaced between its bottom and its top - or across [param span] (from, to),
## the whole shape's where the soup is one piece of it - every triangle that crosses one cut along it, so each piece lies within
## one band. A new soup; 1 band or fewer is the soup as it is.
static func sliced(soup: Soup, bands: int, span := Vector2.ZERO) -> Soup:
	if bands <= 1 or soup.count() < 3:
		return soup
	var lo := span.x
	var hi := span.y
	if span == Vector2.ZERO:
		lo = INF
		hi = -INF
		for p in soup.at:
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
	if hi - lo < 1e-7:
		return soup
	var cuts := PackedFloat32Array()
	for k in range(1, bands):
		cuts.append(lerpf(lo, hi, float(k) / float(bands)))
	var out := Soup.new()
	out.widths = soup.widths
	for w in soup.widths:
		out.extra.append(PackedFloat32Array())
	var stride := 6
	for w in soup.widths:
		stride += w
	for t in soup.count() / 3:
		var poly: Array[PackedFloat32Array] = []
		var y0 := INF
		var y1 := -INF
		for j in 3:
			var i := t * 3 + j
			poly.append(_vertex(soup, i, stride))
			y0 = minf(y0, soup.at[i].y)
			y1 = maxf(y1, soup.at[i].y)
		var crossed := false
		for c in cuts:
			crossed = crossed or (c > y0 and c < y1)
		if not crossed:
			for v in poly:
				_put(out, v)
			continue
		# each band the triangle reaches, clipped to it, laid as a fan
		var edges: Array[float] = [-INF]
		for c in cuts:
			edges.append(c)
		edges.append(INF)
		for b in edges.size() - 1:
			if edges[b + 1] <= y0 or edges[b] >= y1:
				continue
			var piece := _clip(_clip(poly, edges[b], true), edges[b + 1], false)
			for k in range(1, piece.size() - 1):
				_put(out, piece[0])
				_put(out, piece[k])
				_put(out, piece[k + 1])
	return out


## [param soup] with chain [param chain] (sanitized) worked on it in place, lengths in the chain read as centimeters times
## [param unit] in the soup's own (0.01: a soup in meters). Each step measures what it is handed - or, given [param frames] (of
## [method frames]), what the whole shape the soup is a piece of was at that step.
static func worked(soup: Soup, chain: Array, unit := 0.01, frames: Array = []) -> void:
	for si in chain.size():
		var step: Dictionary = chain[si]
		var frame: Dictionary = frames[si] if si < frames.size() else _frame(soup.at)
		if frame.is_empty():
			return
		var e := maxf(float(frame["h"]), float(frame["ext"])) * 1e-4
		for i in soup.count():
			var q := soup.at[i]
			var jx := (_moved(q + Vector3(e, 0, 0), step, frame, unit) - _moved(q - Vector3(e, 0, 0), step, frame, unit)) \
				/ (2.0 * e)
			var jy := (_moved(q + Vector3(0, e, 0), step, frame, unit) - _moved(q - Vector3(0, e, 0), step, frame, unit)) \
				/ (2.0 * e)
			var jz := (_moved(q + Vector3(0, 0, e), step, frame, unit) - _moved(q - Vector3(0, 0, e), step, frame, unit)) \
				/ (2.0 * e)
			var jac := Basis(jx, jy, jz)
			soup.at[i] = _moved(q, step, frame, unit)
			if absf(jac.determinant()) > 1e-12:
				var nn := jac.inverse().transposed() * soup.normal[i]
				if nn.length() > 1e-9:
					soup.normal[i] = nn.normalized()


## What each step of [param chain] measures of the shape whose points are [param pts] (a copy is worked; the points are kept):
## for [method worked] to work a piece of the shape as the whole was.
static func frames(pts: PackedVector3Array, chain: Array, unit := 0.01) -> Array:
	var out: Array = []
	var now := pts.duplicate()
	for s: Variant in chain:
		var frame := _frame(now)
		out.append(frame)
		if frame.is_empty():
			break
		for i in now.size():
			now[i] = _moved(now[i], s as Dictionary, frame, unit)
	return out


## Where one point goes under [param step], measured against [param frame].
static func _moved(q: Vector3, step: Dictionary, frame: Dictionary, unit: float) -> Vector3:
	var mid: Vector3 = frame["mid"]
	var h: float = frame["h"]
	var f := clampf((q.y - mid.y) / h, 0.0, 1.0)
	var r := q - mid
	match String(step["use"]):
		"scale":
			var by: Vector3 = step["by"]
			return mid + r * by
		"taper":
			return mid + Vector3(r.x * (1.0 - float(step["across"]) * f), r.y, r.z * (1.0 - float(step["deep"]) * f))
		"twist":
			var a := deg_to_rad(float(step["by"])) * f
			return mid + Vector3(r.x * cos(a) - r.z * sin(a), r.y, r.x * sin(a) + r.z * cos(a))
		"lean":
			var by: Vector2 = step["by"]
			return q + Vector3(by.x, 0.0, by.y) * unit * f
		"bend":
			var total := deg_to_rad(float(step["by"]))
			var toward := deg_to_rad(float(step["toward"]))
			var dir := Vector3(cos(toward), 0.0, sin(toward))
			var u := r.x * dir.x + r.z * dir.z
			var side := r - dir * u
			side.y = 0.0
			var radius := h / total
			var a := total * (r.y / h)
			var out_u := radius - (radius - u) * cos(a)
			var up := (radius - u) * sin(a)
			return mid + dir * out_u + side + Vector3(0.0, up, 0.0)
		"curve":
			var pts: Array = step["points"]
			var at := f * float(pts.size() - 1)
			var k := clampi(int(floor(at)), 0, pts.size() - 2)
			var s := at - k
			var w := _spline(pts, k, s, "width")
			var d := _spline(pts, k, s, "depth")
			var turn := deg_to_rad(_spline(pts, k, s, "turn"))
			var sx := _spline_v(pts, k, s, 0)
			var sz := _spline_v(pts, k, s, 1)
			var x := r.x * w
			var z := r.z * d
			return mid + Vector3(x * cos(turn) - z * sin(turn) + sx * unit, r.y, x * sin(turn) + z * cos(turn) + sz * unit)
	return q


## The middle of [param pts]'s base seen from above, its height and its widest extent: {} for none.
static func _frame(pts: PackedVector3Array) -> Dictionary:
	if pts.is_empty():
		return {}
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	return {"mid": Vector3(box.get_center().x, box.position.y, box.get_center().z), "h": maxf(box.size.y, 1e-6),
		"ext": maxf(box.size.x, box.size.z)}


## Catmull-Rom through the points' [param key], between point [param k] and the next at [param s] (0..1).
static func _spline(pts: Array, k: int, s: float, key: String) -> float:
	var p0 := float((pts[maxi(k - 1, 0)] as Dictionary)[key])
	var p1 := float((pts[k] as Dictionary)[key])
	var p2 := float((pts[k + 1] as Dictionary)[key])
	var p3 := float((pts[mini(k + 2, pts.size() - 1)] as Dictionary)[key])
	return _cr(p0, p1, p2, p3, s)


static func _spline_v(pts: Array, k: int, s: float, axis: int) -> float:
	var p0: Vector2 = (pts[maxi(k - 1, 0)] as Dictionary)["shift"]
	var p1: Vector2 = (pts[k] as Dictionary)["shift"]
	var p2: Vector2 = (pts[k + 1] as Dictionary)["shift"]
	var p3: Vector2 = (pts[mini(k + 2, pts.size() - 1)] as Dictionary)["shift"]
	return _cr(p0[axis], p1[axis], p2[axis], p3[axis], s)


static func _cr(p0: float, p1: float, p2: float, p3: float, s: float) -> float:
	var s2 := s * s
	return 0.5 \
		* (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * s2 * s)


# --- cutting --------------------------------------------------------------------------------------

## Point [param i] of [param soup] as one row of floats: where, its normal, then its extras.
static func _vertex(soup: Soup, i: int, stride: int) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(stride)
	var p := soup.at[i]
	var n := soup.normal[i]
	v[0] = p.x
	v[1] = p.y
	v[2] = p.z
	v[3] = n.x
	v[4] = n.y
	v[5] = n.z
	var o := 6
	for e in soup.extra.size():
		var w := soup.widths[e]
		for k in w:
			v[o + k] = soup.extra[e][i * w + k]
		o += w
	return v


static func _put(out: Soup, v: PackedFloat32Array) -> void:
	out.at.append(Vector3(v[0], v[1], v[2]))
	out.normal.append(Vector3(v[3], v[4], v[5]).normalized())
	var o := 6
	for e in out.extra.size():
		var w := out.widths[e]
		out.extra[e].append_array(v.slice(o, o + w))
		o += w


## The part of convex polygon [param poly] above height [param y] ([param above]), or below it: its order kept.
static func _clip(poly: Array[PackedFloat32Array], y: float, above: bool) -> Array[PackedFloat32Array]:
	var out: Array[PackedFloat32Array] = []
	if is_inf(y):
		return poly
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var ia := (a[1] >= y) == above
		var ib := (b[1] >= y) == above
		if ia:
			out.append(a)
		if ia != ib:
			var t := (y - a[1]) / (b[1] - a[1])
			var c := PackedFloat32Array()
			c.resize(a.size())
			for k in a.size():
				c[k] = lerpf(a[k], b[k], t)
			c[1] = y
			out.append(c)
	return out


# --- reading ----------------------------------------------------------------------------------------

static func _num(v: Variant, otherwise: float, lo: float, hi: float) -> float:
	if v is float or v is int:
		return clampf(float(v), lo, hi)
	return otherwise


static func _v2(v: Variant, otherwise: Vector2) -> Vector2:
	if v is Vector2:
		return v
	if v is Array and (v as Array).size() >= 2 and ((v as Array)[0] is float or (v as Array)[0] is int):
		return Vector2(float((v as Array)[0]), float((v as Array)[1]))
	return otherwise


static func _v3(v: Variant, otherwise: Vector3) -> Vector3:
	if v is Vector3:
		return v
	if v is float or v is int:
		return Vector3.ONE * float(v)
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float((v as Array)[0]), float((v as Array)[1]), float((v as Array)[2]))
	return otherwise
