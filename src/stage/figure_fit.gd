extends RefCounted
class_name FigureFit

## FigureFit - a stand-in figure (data/figures/mannequin.json) fitted to a character's build, so what is painted over it keeps the
## character's own shape: how wide it is for its height and how big its head is, measured from its front drawing
## ([method measured]) and set against the build the stand-in is drawn at (its `measured`). Each piece follows as its `fit` says:
## `body` wider and deeper, `limb` set out with the joints and a little thicker, `head` grown about its joint, `hand` carried with
## its wrist. Pure: a spec in, a spec out.
##
## Test: tests/stage/figure_fit_unit.gd.

const MANNEQUIN := "res://data/figures/mannequin.json"
## The band of a front drawing's height (from its top) its width is measured over: the chest to the hips.
const GIRTH_BAND := Vector2(0.3, 0.5)
## How far a build may be from the stand-in's, as a share of it.
const GIRTH_RANGE := Vector2(0.6, 1.8)
const HEAD_RANGE := Vector2(0.8, 1.35)


## The stand-in as written.
static func mannequin() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANNEQUIN))
	return got if got is Dictionary else {}


## A front drawing's build: `{girth, eye}` - its width over the chest-to-hips band (the median of its rows, its arms at its sides
## counted), and how far down its eyes are ([param eye_y], in its pixels; no `eye` where it is under 0, unknown), each a share of
## its height. [param cut] is the drawing
## cut off its paper (alpha). {} where nothing is drawn. A loop over every pixel: a worker's.
static func measured(cut: Image, eye_y: float) -> Dictionary:
	var img := cut.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var top := -1
	var bottom := -1
	var rows := PackedInt32Array()
	rows.resize(h)
	for y in h:
		var x0 := -1
		var x1 := -1
		var i := y * w * 4 + 3
		for x in w:
			if data[i] > 127:
				if x0 < 0:
					x0 = x
				x1 = x
			i += 4
		rows[y] = x1 - x0 if x0 >= 0 else 0
		if x0 >= 0:
			if top < 0:
				top = y
			bottom = y
	if top < 0 or bottom <= top:
		return {}
	var tall := float(bottom - top)
	var band: Array[int] = []
	for y in range(int(top + GIRTH_BAND.x * tall), int(top + GIRTH_BAND.y * tall) + 1):
		band.append(rows[y])
	band.sort()
	var out := {"girth": float(band[band.size() / 2]) / tall}
	if eye_y >= 0.0:
		out["eye"] = (eye_y - float(top)) / tall
	return out


## [param spec] (a stand-in, as [method mannequin] gives it) fitted to build [param build] ([method measured]): a new spec.
static func fitted(spec: Dictionary, build: Dictionary) -> Dictionary:
	var at: Dictionary = spec.get("measured", {})
	var g := clampf(float(build.get("girth", at.get("girth", 1.0))) / maxf(float(at.get("girth", 1.0)), 0.001),
		GIRTH_RANGE.x, GIRTH_RANGE.y)
	var k := clampf(float(build.get("eye", at.get("eye", 1.0))) / maxf(float(at.get("eye", 1.0)), 0.001), HEAD_RANGE.x,
		HEAD_RANGE.y)
	var out := spec.duplicate(true)
	var joints: Dictionary = out.get("joints", {})
	var head: Vector3 = _v(joints.get("head", [0, 0, 0]))
	for j: Variant in joints:
		var p := _v(joints[j])
		if String(j) == "head_tip":
			p = head + (p - head) * k
		else:
			p.x *= g
		joints[j] = [p.x, p.y, p.z]
	var written: Dictionary = spec.get("joints", {})
	var hand_moved := _v(joints.get("hand_l")) - _v(written.get("hand_l"))
	for p: Dictionary in out.get("pieces", []):
		var how := String(p.get("fit", ""))
		for s: Dictionary in p.get("strokes", []):
			if bool(s.get("carve", false)):
				continue
			var pts: Array = s.get("points", [])
			for i in pts.size():
				var a: Array = pts[i]
				var q := _fit_point(_v(a), how, g, k, head, hand_moved)
				var r: Array = [q.x, q.y, q.z]
				if a.size() >= 4:
					r.append(float(a[3]) * _thick(how, g, k))
				pts[i] = r
			if s.get("size") is Array:
				var sz: Array = s["size"]
				s["size"] = _fit_size(_v(sz), how, g, k)
		if p.get("face_box") is Array and how == "head":
			var b: Array = p["face_box"]
			var lo := head + (Vector3(float(b[0]), float(b[1]), 0) - head) * k
			var hi := head + (Vector3(float(b[2]), float(b[3]), 0) - head) * k
			p["face_box"] = [lo.x, lo.y, hi.x, hi.y]
	out["fitted"] = {"girth": snappedf(g, 0.001), "head": snappedf(k, 0.001)}
	return out


# Point [param p] of a piece fitted as [param how].
static func _fit_point(p: Vector3, how: String, g: float, k: float, head: Vector3, hand_moved: Vector3) -> Vector3:
	match how:
		"body":
			return Vector3(p.x * g, p.y, p.z * g)
		"limb":
			return Vector3(p.x * g, p.y, p.z)
		"head":
			return head + (p - head) * k
		"hand":
			return p + Vector3(hand_moved.x, 0.0, 0.0)
	return p


static func _fit_size(s: Vector3, how: String, g: float, k: float) -> Array:
	match how:
		"body":
			return [s.x * g, s.y, s.z * g]
		"limb":
			return [s.x * sqrt(g), s.y, s.z * sqrt(g)]
		"head":
			return [s.x * k, s.y * k, s.z * k]
	return [s.x, s.y, s.z]


# How a radius grows for a piece fitted as [param how].
static func _thick(how: String, g: float, k: float) -> float:
	match how:
		"body":
			return g
		"limb":
			return sqrt(g)
		"head":
			return k
	return 1.0


static func _v(a: Variant) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO
