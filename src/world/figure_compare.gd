extends RefCounted
class_name FigureCompare

## FigureCompare - a 3D figure measured against its character's painted turnaround ([Turnaround], data/turnaround.json): the
## sheet's views read and named, the figure rendered square-on from each one's side ([method FigureStudio.shots]; a side view
## from both of its sides, the nearer kept), and each pair measured band by band from the soles up. Each band is named by the
## joint at its height, and its edges by the side of the figure they are on (its left, right, front or back), so a designer
## reads "its shoulders stand 2 cm out on each side" before it looks.
##
## [method compare] renders on the app's thread (the studio's) and measures on a worker. [method face_numbers] reads a head's
## face against the sheet's as the designer marks it (crown, eyes, mouth, chin, and widths), in the head's own centimeters,
## with the head form's measures that would match. What it gives is data; the designer's words for it are FigureTools'
## (rules/figures/designer.yaml).

## The sides of a figure a picture's edge may lie on: a direction in its own space (it faces +z, its own left +x).
const SIDES := {"left": Vector3(1, 0, 0), "right": Vector3(-1, 0, 0), "front": Vector3(0, 0, 1), "back": Vector3(0, 0, -1)}
## The marks a designer reads off a sheet's face seen front-on, in that picture's pixels ([method face_numbers]): heights down
## it and widths across it.
const FACE_MARKS := ["crown", "eyes", "mouth", "chin"]
const FACE_WIDTHS := ["eyes_wide", "mouth_wide"]
## The head form's measures the face's numbers set: [mark, measure], heights from the eyes' middle, widths across.
const FACE_MEASURES := {"crown": "crown", "mouth": "mouth_drop", "chin": "chin_drop", "eyes_wide": "skull_width",
	"mouth_wide": "jaw_width"}
## How finely a head's width is read off its field (centimeters).
const FACE_STEP := 0.05

## The joints a band is named by: those within this many links of the root (the trunk, the legs, the head, the upper arms), never
## a finger or an eye.
const NAMED_DEPTH := 4


## The turnaround among sheets [param sheets] (picture paths) a figure is measured against: the one at [param pick] (from 0)
## where it is given and reads, else the first that reads as one. `{path, image, views}` - `views` its regions left to right -
## or {} for none.
static func sheet_of(sheets: Array, pick := -1) -> Dictionary:
	var order: Array = sheets if pick < 0 else sheets.slice(pick, pick + 1)
	for p: Variant in order:
		var path := String(p)
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if img == null or img.is_empty():
			continue
		var views := Turnaround.views_of(img)
		if pick >= 0 or Turnaround.is_turnaround(views):
			return {"path": path, "image": img, "views": views}
	return {}


## Figure [param spec] (its pictures in [param folder]) measured against sheet [param sheet] ([method sheet_of]), its views
## named [param names] left to right (by how many it has where empty), standing as [param how] says: `{views, picture}` - each
## view `{name, flipped, score, worst, colors}` (`worst` and `colors` bands as [method Turnaround.measured] gives them, each with
## `joint`, `left_side` and `right_side` added), `picture` one Image of every view's overlay. {} where nothing can be measured,
## `{error}` where the names do not fit the sheet.
static func compare(spec: Dictionary, folder: String, sheet: Dictionary, names: Array[String], how := {}) -> Dictionary:
	var regions: Array[Rect2i] = sheet.get("views", [] as Array[Rect2i])
	if regions.is_empty():
		return {}
	var named := names_for(sheet, names)
	if named.has("error"):
		return named
	names = named["names"]
	var dirs: Array[Vector3] = []
	for n in names:
		var d := Turnaround.direction(n)
		for v: Vector3 in [d, Turnaround.other_side(d)]:
			if not dirs.has(v):
				dirs.append(v)
	var got: Dictionary = await FigureStudio.shots(spec, folder, how, dirs)
	var images: Array[Image] = got.get("images", [] as Array[Image])
	if images.size() != dirs.size():
		return {}
	var rest := FigureBody.rest_of(spec.get("joints", {}) as Dictionary)
	var img: Image = sheet["image"]
	var cm_px := float(got["cm_px"])
	return await Workers.away(func() -> Dictionary: return measure(img, regions, names, dirs, images, cm_px, rest),
		"figure compare", {})


## The names of sheet [param sheet]'s views ([method sheet_of]): [param names] where given, else as many as it has name
## (`orders`). `{names}`, or `{error}`: `count` (with `views`, how many it has) where they are not as many, `name` (with `name`)
## for one no view is called.
static func names_for(sheet: Dictionary, names: Array[String]) -> Dictionary:
	var count := (sheet.get("views", []) as Array).size()
	var out: Array[String] = names if not names.is_empty() else Turnaround.order_of(count)
	if out.size() != count:
		return {"error": "count", "views": count}
	for n in out:
		if Turnaround.direction(n) == Vector3.ZERO:
			return {"error": "name", "name": n}
	return {"names": out}


## The pure half of [method compare], on any thread: each view of [param img] at [param regions], named [param names], against
## the render [param images] holds from its side in [param dirs] - and from its other side, where it has one: one side is kept
## for the whole sheet, as a turnaround turns one way. It is the side the sheet's views face where their feet say ([method
## Turnaround.facing]), else the one they overlap more. [param cm_px] centimeters a render's pixel; bands named by the joints
## of [param rest].
static func measure(img: Image, regions: Array[Rect2i], names: Array[String], dirs: Array[Vector3], images: Array[Image],
		cm_px: float, rest: Dictionary) -> Dictionary:
	var models: Array[Dictionary] = []
	for shot in images:
		models.append(Turnaround.silhouette_of(shot, true))
	var h := images[0].get_height()
	var tried: Array = []
	var votes := 0.0
	for i in regions.size():
		var view := Turnaround.silhouette(img, regions[i], h)
		var d := Turnaround.direction(names[i])
		var sides: Array[int] = [dirs.find(d)]
		var o := Turnaround.other_side(d)
		if not o.is_equal_approx(d):
			sides.append(dirs.find(o))
		var got: Array[Dictionary] = []
		for k in sides:
			got.append(Turnaround.measured(view, models[k], cm_px))
		tried.append({"view": view, "sides": sides, "got": got})
		if sides.size() < 2 or got[0].is_empty() or got[1].is_empty():
			continue
		var face := Turnaround.facing(view)
		var f0 := Turnaround.facing(models[sides[0]])
		var f1 := Turnaround.facing(models[sides[1]])
		if face != 0 and f0 != f1 and f0 != 0 and f1 != 0:
			votes += 1.0 if f1 == face else -1.0
		else:
			votes += 0.01 * signf(float(got[1]["score"]) - float(got[0]["score"]))
	var flipped := votes > 0.0
	var views: Array = []
	var overlays: Array[Image] = []
	for i in tried.size():
		var t: Dictionary = tried[i]
		var sides: Array[int] = t["sides"]
		var got: Array[Dictionary] = t["got"]
		var k := 1 if flipped and sides.size() > 1 else 0
		var best: Dictionary = got[k]
		if best.is_empty():
			continue
		var worst := Turnaround.worst(best)
		var colors := Turnaround.off_colors(best)
		for b: Variant in worst + colors:
			_named(b as Dictionary, dirs[sides[k]], rest)
		views.append({"name": names[i], "flipped": k == 1, "score": float(best["score"]), "worst": worst, "colors": colors})
		overlays.append(Turnaround.overlay(t["view"] as Dictionary, models[sides[k]]))
	return {"views": views, "picture": _laid(overlays)}


## The part of a figure's height (from its soles, 0 to 1) joint [param j] of a figure at rest as [param rest] stands in: from
## the lowest of it, the joints hung from it and its parent's place to the highest, widened by a tenth of the figure's height -
## the head whole, a forearm, a knee. A sheet's view cut there shows that part close.
static func band_of(rest: Dictionary, j: String) -> Vector2:
	var tall := maxf(FigureBody.tall_of(rest), 1.0)
	var lo := (rest[j] as Vector3).y
	var hi := lo
	for k: Variant in rest:
		var n := String(k)
		var base := n.trim_suffix("_tip")
		if base == j or FigureBody.parent_in(base, rest) == j:
			lo = minf(lo, (rest[k] as Vector3).y)
			hi = maxf(hi, (rest[k] as Vector3).y)
	var up := FigureBody.parent_in(j, rest)
	if not up.is_empty():
		var y := ((rest[up] as Vector3).y + (rest[j] as Vector3).y) * 0.5
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return Vector2(clampf(lo / tall - 0.1, 0.0, 1.0), clampf(hi / tall + 0.1, 0.0, 1.0))


## The mean score of [param result]'s views ([method compare]): 0 for none.
static func score_of(result: Dictionary) -> float:
	var views: Array = result.get("views", [])
	var sum := 0.0
	for v: Variant in views:
		sum += float((v as Dictionary)["score"])
	return sum / views.size() if not views.is_empty() else 0.0


# Band [param b] named: the joint of [param rest] whose height is nearest its middle (a left one for a pair), and the sides of
# the figure its picture's left and right edges lie on, seen from [param dir].
static func _named(b: Dictionary, dir: Vector3, rest: Dictionary) -> void:
	var mid := (float(b["lo"]) + float(b["hi"])) * 0.5
	var joint := ""
	var near := INF
	for j: Variant in rest:
		var n := String(j)
		if n.ends_with("_r") or n.ends_with("_r_tip") or _depth(n.trim_suffix("_tip"), rest) > NAMED_DEPTH:
			continue
		var d := absf((rest[j] as Vector3).y - mid)
		if d < near:
			near = d
			joint = n
	b["joint"] = joint
	var right := Vector3.UP.cross(dir).normalized()
	b["right_side"] = _side(right)
	b["left_side"] = _side(-right)


# How many links joint [param j] hangs below the root of a figure at rest as [param rest] (a tip one below its joint).
static func _depth(j: String, rest: Dictionary) -> int:
	var n := 0
	var up := FigureBody.parent_in(j, rest)
	while not up.is_empty() and n < 32:
		n += 1
		up = FigureBody.parent_in(up, rest)
	return n


static func _side(v: Vector3) -> String:
	var best := ""
	var most := -INF
	for k: String in SIDES:
		var d := v.dot(SIDES[k] as Vector3)
		if d > most:
			most = d
			best = k
	return best


# Pictures [param shots] side by side on one sheet, made smaller where it would be wider than an agent is shown whole.
static func _laid(shots: Array[Image]) -> Image:
	if shots.is_empty():
		return null
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var out := Image.create(w * shots.size(), h, false, Image.FORMAT_RGB8)
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, shots[i].get_size()), Vector2i(i * w, 0))
	var edge := TextGen.LOOK_EDGE
	if out.get_width() > edge:
		out.resize(edge, int(float(h) * edge / out.get_width()), Image.INTERPOLATE_LANCZOS)
	return out


## A head's face against a sheet's: head piece [param piece] as written (made from a form) and as drawn ([param drawn], its
## strokes), its eyes' middle at the height [param rest] puts `eye_l`, against [param marks] a designer read off the sheet's
## face front-on ([constant FACE_MARKS] down the picture, [constant FACE_WIDTHS] across it, pixels). Both are brought to this
## head's height from crown to chin, so a mark reads in its centimeters: `{tall, sheet, head, measures, held}` - `sheet` and
## `head` each mark's height from the eyes (crown over them, mouth and chin under) and each width, `measures` the form's
## measures that would match the sheet (heights as it reads them, each width scaled by how far off this head's is), `held` those
## the form's range held. `{error}`: "form" where the head has no form, "order" where the marks do not go down the face.
static func face_numbers(piece: Dictionary, drawn: Dictionary, rest: Dictionary, marks: Dictionary) -> Dictionary:
	var m := FigureForm.measures_of(piece)
	var rows: Dictionary = FigureForm.form(String(piece.get("form", ""))).get("measures", {})
	if m.is_empty() or not rest.has("eye_l") or not m.has("crown") or not m.has("chin_drop"):
		return {"error": "form"}
	var px := {}
	for k: String in FACE_MARKS:
		if not (marks.get(k) is float or marks.get(k) is int):
			return {"error": "order"}
		px[k] = float(marks[k])
	if not (px["crown"] < px["eyes"] and px["eyes"] < px["mouth"] and px["mouth"] < px["chin"]):
		return {"error": "order"}
	var tall := float(m["crown"]) + float(m["chin_drop"])
	var k := tall / (float(px["chin"]) - float(px["crown"]))
	var eye_y := (rest["eye_l"] as Vector3).y
	var f := Props.field_of(FigureParts.strokes_of(drawn), bool(drawn.get("mirror", false)))
	var head := {"crown": float(m["crown"]), "mouth": float(m["mouth_drop"]), "chin": float(m["chin_drop"]),
		"eyes_wide": wide_at(f, eye_y), "mouth_wide": wide_at(f, eye_y - float(m["mouth_drop"]))}
	var sheet := {"crown": (float(px["eyes"]) - float(px["crown"])) * k, "mouth": (float(px["mouth"]) - float(px["eyes"])) * k,
		"chin": (float(px["chin"]) - float(px["eyes"])) * k}
	for w: String in FACE_WIDTHS:
		if marks.get(w) is float or marks.get(w) is int:
			sheet[w] = float(marks[w]) * k
	var measures := {}
	var held: Array[String] = []
	for mark: String in FACE_MEASURES:
		if not sheet.has(mark):
			continue
		var key: String = FACE_MEASURES[mark]
		var want := float(sheet[mark])
		if FACE_WIDTHS.has(mark):
			want = float(m[key]) * want / maxf(float(head[mark]), 0.01)
		var row: Dictionary = rows.get(key, {})
		var kept := clampf(want, float(row.get("min", -INF)), float(row.get("max", INF)))
		if not is_equal_approx(kept, want):
			held.append(key)
		measures[key] = snappedf(kept, 0.01)
	return {"tall": tall, "sheet": sheet, "head": head, "measures": measures, "held": held}


## How wide a head's field [param f] is at height [param y], seen from the front: twice the farthest its solid reaches from
## the middle (x 0) at that height, at any depth (centimeters).
static func wide_at(f: Dictionary, y: float) -> float:
	if f.is_empty():
		return 0.0
	var box: AABB = Props._cut_of(f)[0]
	var pts := PackedVector3Array()
	var zs := PackedFloat32Array()
	var z := box.position.z
	while z <= box.end.z:
		zs.append(z)
		z += 0.25
	var xs := ceili(maxf(absf(box.position.x), absf(box.end.x)) / 0.25) + 1
	for zz in zs:
		for i in xs:
			pts.append(Vector3(float(i) * 0.25, y, zz))
	var d := Props._sample(f, Props._near(f, AABB(Vector3(0, y - 0.5, box.position.z), Vector3(xs * 0.25, 1.0,
		box.size.z))), pts)
	var most := -1.0
	for zi in zs.size():
		for i in xs:
			if d[zi * xs + i] <= 0.0:
				var lo := float(i) * 0.25
				var hi := lo + 0.25
				# (the edge between this step and the next, bisected)
				if i + 1 < xs and d[zi * xs + i + 1] > 0.0:
					for t in ceili(log(0.25 / FACE_STEP) / log(2.0)) + 1:
						var mid := (lo + hi) * 0.5
						var dm := Props._sample(f, Props._near(f, AABB(Vector3(mid, y, zs[zi]), Vector3.ZERO).grow(0.5)),
							PackedVector3Array([Vector3(mid, y, zs[zi])]))
						if dm[0] <= 0.0:
							lo = mid
						else:
							hi = mid
				most = maxf(most, lo)
	return 2.0 * most if most >= 0.0 else 0.0
