extends RefCounted
class_name FigureFit

## FigureFit - a stand-in figure (data/figures/mannequin.json) fitted to a character's build, so what is painted over it stands at
## the character's own proportions: how wide it is for its height, how big its head is and how long its legs, from a build
## MEASURED off its front drawing ([method measured]: its width and where its eyes are, against the stand-in's own `measured`) or
## WRITTEN in its words ([method written]: how many heads tall it stands, how much of its height is legs, how wide it is against
## most of its height), the two together where both are known - the drawing's width and head with the words' legs. A written build
## is met exactly: the stand-in fitted to it stands that many heads tall on legs that share of its height ([method frame_of]
## measures it back). Legs are stretched or shortened below the hips, all above them carried up or down with them; each piece then
## follows as its `fit` says: `body` wider and deeper, `limb` set out with the joints and a little thicker, `head` grown about its
## joint, `hand` carried with its wrist - and what is laid on it at a place (its moves, binds, tints and marks) with it, a face's
## eyes and its shapes' moves grown with its head. Pure: a spec in, a spec out.
##
## Test: tests/stage/figure_fit_unit.gd.

const MANNEQUIN := "res://data/figures/mannequin.json"
## The band of a front drawing's height (from its top) its width is measured over: the chest to the hips.
const GIRTH_BAND := Vector2(0.3, 0.5)
## How far a build may be from the stand-in's, as a share of it: its width, its head, its legs.
const GIRTH_RANGE := Vector2(0.6, 1.8)
const HEAD_RANGE := Vector2(0.75, 1.9)
const LEGS_RANGE := Vector2(0.5, 1.35)
## What a written build may say: how many heads tall, the share of its height its legs are, how wide against most of its height.
const HEADS := Vector2(3.0, 9.0)
const LEGS_SHARE := Vector2(0.3, 0.6)
const WIDE := Vector2(0.6, 1.8)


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


## A build as a character's words give it, read by a writer (rules/cartoon/carried.yaml `read`): `{heads, legs, wide}` - how
## many of its own head-heights tall it stands, the share of its height its legs are (the hip down), how wide it is against most
## of its height - each held within what it may say ([constant HEADS], [constant LEGS_SHARE], [constant WIDE]); {} where
## [param d] gives none.
static func written(d: Variant) -> Dictionary:
	var out := {}
	if not (d is Dictionary):
		return out
	for k: String in ["heads", "legs", "wide"]:
		var v: Variant = (d as Dictionary).get(k)
		if v is float or v is int:
			var reach: Vector2 = {"heads": HEADS, "legs": LEGS_SHARE, "wide": WIDE}[k]
			out[k] = clampf(float(v), reach.x, reach.y)
	return out


## Written build [param build] said plainly, for the person who reads it on a card; "" for none.
static func said(build: Dictionary) -> String:
	var parts := PackedStringArray()
	if build.has("heads"):
		parts.append("%s heads tall" % String.num(float(build["heads"]), 1))
	if build.has("legs"):
		parts.append("legs %d%% of its height" % roundi(float(build["legs"]) * 100.0))
	if build.has("wide"):
		parts.append("%s as wide as most" % ("%s times" % String.num(float(build["wide"]), 2)))
	return ", ".join(parts)


## How stand-in [param written] is proportioned, in centimeters up from its feet: where its legs end (`legs`, its thigh's joint),
## its head's joint (`head`), its crown (`top`) and its chin (`chin`, the lowest of its head's strokes); {} where it has no head
## to measure.
static func frame_of(written: Dictionary) -> Dictionary:
	var spec := FigureForm.expanded(written)
	var j: Dictionary = spec.get("joints", {})
	if not (j.has("head") and j.has("head_tip")):
		return {}
	var legs := _v(j.get("thigh_l", j.get("hips", [0, 0, 0]))).y
	var hj := _v(j["head"]).y
	var top := _v(j["head_tip"]).y
	var chin := hj
	for p: Dictionary in spec.get("pieces", []):
		if String(p.get("fit", "")) != "head":
			continue
		for st: Dictionary in p.get("strokes", []):
			if bool(st.get("carve", false)):
				continue
			for a: Variant in st.get("points", []):
				var q := _v(a)
				var below := float((st["size"] as Array)[1]) * 0.5 if st.get("size") is Array \
					else (float((a as Array)[3]) if (a as Array).size() >= 4 else 0.0)
				chin = minf(chin, q.y - below)
	if legs <= 0.0 or hj <= legs or top <= hj or chin >= top:
		return {}
	return {"legs": legs, "head": hj, "top": top, "chin": chin}


## [param spec] (a stand-in, as [method mannequin] gives it) fitted to build [param build]: measured ([method measured]: `girth`,
## `eye`), written ([method written]: `heads`, `legs`, `wide`), both (a measured width and head with written legs), or the
## factors it was fitted at before (`fitted`, as a spec fitted keeps them): a new spec, the factors it was fitted at kept as its
## `fitted` (`{girth, head, legs}`).
static func fitted(spec: Dictionary, build: Dictionary) -> Dictionary:
	var at: Dictionary = spec.get("measured", {})
	var f := frame_of(spec)
	var g := float(build.get("girth", at.get("girth", 1.0))) / maxf(float(at.get("girth", 1.0)), 0.001)
	var k := float(build.get("eye", at.get("eye", 1.0))) / maxf(float(at.get("eye", 1.0)), 0.001)
	var m := 1.0
	if build.get("fitted") is Dictionary:
		var was: Dictionary = build["fitted"]
		g = float(was.get("girth", 1.0))
		k = float(was.get("head", 1.0))
		m = float(was.get("legs", 1.0))
	elif not f.is_empty() and (build.has("heads") or build.has("legs")):
		# (its legs L, the trunk t from them to the head's joint, the head a above it and h0 from chin to crown: a figure of head
		# k and legs m stands L*m + t + a*k tall, its head k*h0 of it and its legs L*m)
		var legs := float(f["legs"])
		var t := float(f["head"]) - legs
		var a := float(f["top"]) - float(f["head"])
		var s := clampf(float(build.get("legs", legs / float(f["top"]))), LEGS_SHARE.x, LEGS_SHARE.y)
		if build.has("heads") and not build.has("eye"):
			var n := clampf(float(build["heads"]), HEADS.x, HEADS.y)
			k = t / maxf(n * (float(f["top"]) - float(f["chin"])) * (1.0 - s) - a, 0.001)
		k = clampf(k, HEAD_RANGE.x, HEAD_RANGE.y)
		m = clampf(s * (t + a * k) / (legs * (1.0 - s)), LEGS_RANGE.x, LEGS_RANGE.y)
		# ...as wide as it is for its own height
		var wide := g if build.has("girth") else float(build.get("wide", 1.0))
		g = wide * (legs * m + t + a * k) / float(f["top"])
	g = clampf(g, GIRTH_RANGE.x, GIRTH_RANGE.y)
	k = clampf(k, HEAD_RANGE.x, HEAD_RANGE.y)
	m = clampf(m, LEGS_RANGE.x, LEGS_RANGE.y) if not f.is_empty() else 1.0
	var at_legs := float(f.get("legs", 0.0))
	var out := spec.duplicate(true)
	var joints: Dictionary = out.get("joints", {})
	var head: Vector3 = _lifted(_v(joints.get("head", [0, 0, 0])), at_legs, m)
	var written: Dictionary = spec.get("joints", {})
	var riding := {}
	for j: Variant in joints:
		var p := _lifted(_v(joints[j]), at_legs, m)
		var on := _rides(String(j))
		if on == "head":
			p = head + (p - head) * k
		elif not on.is_empty():
			riding[j] = on
		else:
			p.x *= g
		joints[j] = [p.x, p.y, p.z]
	# (a finger keeps its place on its hand, which is set out with the arm)
	for j: Variant in riding:
		var on := String(riding[j])
		var moved := _v(joints.get(on)) - _lifted(_v(written.get(on)), at_legs, m)
		var q := _v(joints[j]) + moved
		joints[j] = [q.x, q.y, q.z]
	var hand_moved := _v(joints.get("hand_l")) - _v(written.get("hand_l"))
	for p: Dictionary in out.get("pieces", []):
		var how := String(FigureForm.field(p, "fit", ""))
		# (a piece made from a form follows its joints; its lengths grow as the piece would)
		if p.has("form") and not p.has("strokes"):
			var grown := FigureForm.lengths_scaled(p, _thick(how, g, k) if how != "head" else k)
			if not grown.is_empty():
				p["measures"] = grown
		for s: Dictionary in p.get("strokes", []):
			if bool(s.get("carve", false)):
				continue
			var pts: Array = s.get("points", [])
			for i in pts.size():
				var a: Array = pts[i]
				var q := _fit_point(_lifted(_v(a), at_legs, m), how, g, k, head, hand_moved)
				var r: Array = [q.x, q.y, q.z]
				if a.size() >= 4:
					r.append(float(a[3]) * _thick(how, g, k))
				pts[i] = r
			if s.get("size") is Array:
				var sz: Array = s["size"]
				s["size"] = _fit_size(_v(sz), how, g, k)
		# what is laid on a piece at a place moves with it: its soft moves, binds, tints and marks
		for field: String in ["moves", "binds", "tints", "marks"]:
			if p.get(field) is Array:
				_fit_rows(p[field], how, g, k, head, hand_moved, at_legs, m)
		if p.get("face_box") is Array and how == "head":
			var b: Array = p["face_box"]
			var lo := head + (_lifted(Vector3(float(b[0]), float(b[1]), 0), at_legs, m) - head) * k
			var hi := head + (_lifted(Vector3(float(b[2]), float(b[3]), 0), at_legs, m) - head) * k
			p["face_box"] = [lo.x, lo.y, hi.x, hi.y]
	# a face's eyes and the moves its shapes make grow with its head
	if out.get("face") is Dictionary:
		var face: Dictionary = out["face"]
		if face.get("eyes") is Dictionary and (face["eyes"] as Dictionary).has("r"):
			(face["eyes"] as Dictionary)["r"] = float((face["eyes"] as Dictionary)["r"]) * k
		for n: Variant in (face.get("shapes", {}) as Dictionary if face.get("shapes") is Dictionary else {}):
			var sh: Variant = (face["shapes"] as Dictionary)[n]
			if sh is Dictionary and (sh as Dictionary).get("moves") is Array:
				_fit_rows((sh as Dictionary)["moves"], "head", g, k, head, hand_moved, at_legs, m)
	# (unrounded: a fit kept and given back builds the very stand-in its guides were drawn over)
	out["fitted"] = {"girth": g, "head": k, "legs": m}
	return out


# Rows laid on a piece fitted as [param how] (each `{at, r?, size?, move?}`, centimeters) moved with it, in place.
static func _fit_rows(rows: Array, how: String, g: float, k: float, head: Vector3, hand_moved: Vector3, legs: float,
		m: float) -> void:
	for row: Variant in rows:
		if not (row is Dictionary) or not ((row as Dictionary).get("at") is Array):
			continue
		var r: Dictionary = row
		var q := _fit_point(_lifted(_v(r["at"]), legs, m), how, g, k, head, hand_moved)
		r["at"] = [q.x, q.y, q.z]
		if r.has("r"):
			r["r"] = float(r["r"]) * _thick(how, g, k)
		if r.get("size") is Array:
			r["size"] = _fit_size(_v(r["size"]), how, g, k)
		if r.get("move") is Array:
			var mv := _v(r["move"]) * (k if how == "head" else 1.0)
			r["move"] = [mv.x, mv.y, mv.z]


# The joint [param j] rides on, kept in its place there as the figure is fitted: "head" for the head's tip and every joint below
# the head (grown about it with it), its hand for a finger or a hand's tip, "" for one fitted with the body.
static func _rides(j: String) -> String:
	if j == "head_tip":
		return "head"
	var at := j.trim_suffix("_tip")
	if at != j and (at == "hand_l" or at == "hand_r"):
		return at
	var up := String(FigureBody.joint(at, "parent", ""))
	while not up.is_empty():
		if up == "head" or up == "hand_l" or up == "hand_r":
			return up
		up = String(FigureBody.joint(up, "parent", ""))
	return ""

# Point [param p] with legs [param m] times as long: below [param legs] (its thigh's height) stretched toward the feet, above it
# carried up or down as far as the legs grew.
static func _lifted(p: Vector3, legs: float, m: float) -> Vector3:
	if is_equal_approx(m, 1.0):
		return p
	return Vector3(p.x, p.y * m if p.y <= legs else p.y + legs * (m - 1.0), p.z)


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
