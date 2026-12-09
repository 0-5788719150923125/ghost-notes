extends RefCounted
class_name Turnaround

## Turnaround - a painted turnaround read, and a model measured against it (data/turnaround.json): what any designer of a 3D
## thing judges its work by, in numbers before pictures. Nothing here knows what the model is: a figure, a prop or a creature is
## a render from a direction and its scale.
##
## - A SHEET'S VIEWS ([method views_of]) are its runs of ink parted by columns of paper, left to right; a sheet is a turnaround
##   when they stand tall ([method is_turnaround]), and its views are named by how many there are (`orders`, each a direction
##   toward the camera from the model's middle: its front +z, its own left +x - [method direction]).
## - A SILHOUETTE ([method silhouette]) is what the paper does not reach from the picture's edge, specks dropped: a pale patch
##   inside a figure stays ink. The paper is the edge's middle color, so a render on its studio's ground reads the same way.
## - MEASURED ([method measured]): the sheet's view scaled so its top and bottom meet the model's, centered on what stands on the
##   ground (the lowest part, so a staff held out does not pull it), then cut into `bands` from the soles up. Each band says how
##   far the model's left and right edges stand out past the sheet's (centimeters of the model; below zero, inside it), and the
##   middle color of each in it. One score: the share of the two silhouettes that is both (their overlap).
## - Its own limits: a painted sheet is not a true projection and its views disagree a little (an edge `within` is right); a pose
##   differs (arms held out); it judges proportions, never size - a sheet has no scale.
##
## Pure and on any thread: Images in, numbers and an Image out. Test: tests/render/turnaround_unit.gd.

const FILE := "res://data/turnaround.json"

static var ROWS: Dictionary = _read()


## The views of sheet [param img], left to right: each the region (px of the sheet) of one run of ink parted from the next by
## a column of paper at least `gap` of its width wide. [] for a sheet with no ink.
static func views_of(img: Image) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	if img == null or img.is_empty():
		return out
	var small := _scaled(img, int(ROWS.get("work", 480)))
	var s := silhouette_of(small)
	var w := int(s["w"])
	var h := int(s["h"])
	var ink: PackedByteArray = s["ink"]
	var cols := PackedInt32Array()
	cols.resize(w)
	for y in h:
		var row := y * w
		for x in w:
			if ink[row + x] == 1:
				cols[x] += 1
	var gap := maxi(1, int(ceil(float(ROWS.get("gap", 0.006)) * w)))
	var runs: Array[Vector2i] = []
	var start := -1
	var empty := 0
	for x in w + 1:
		var filled := x < w and cols[x] > 0
		if filled:
			if start < 0:
				start = x
			empty = 0
		elif start >= 0:
			empty += 1
			if empty >= gap or x == w:
				runs.append(Vector2i(start, x - empty + 1))
				start = -1
				empty = 0
	var k := float(img.get_width()) / float(w)
	for r: Vector2i in runs:
		if r.y - r.x < maxi(2, w / 100):
			continue
		var top := h
		var bottom := -1
		for y in h:
			var row := y * w
			for x in range(r.x, r.y):
				if ink[row + x] == 1:
					top = mini(top, y)
					bottom = maxi(bottom, y)
					break
		if bottom < top:
			continue
		var at := Vector2i(int(floor(r.x * k)), int(floor(top * k)))
		var end := Vector2i(mini(img.get_width(), int(ceil(r.y * k))), mini(img.get_height(), int(ceil((bottom + 1) * k))))
		out.append(Rect2i(at, end - at))
	return out


## Whether views [param views] ([method views_of]) are a turnaround's: their middle one stands at least `tall` times taller than
## it is wide (a sheet of heads, or of things laid side by side, is not).
static func is_turnaround(views: Array[Rect2i]) -> bool:
	if views.is_empty():
		return false
	var ratios: Array[float] = []
	for r: Rect2i in views:
		ratios.append(float(r.size.y) / float(maxi(r.size.x, 1)))
	ratios.sort()
	return ratios[ratios.size() / 2] >= float(ROWS.get("tall", 1.8))


## The names of a turnaround's [param count] views, left to right (`orders`); [] for a count it does not name.
static func order_of(count: int) -> Array[String]:
	var out: Array[String] = []
	var orders: Dictionary = ROWS.get("orders", {})
	for n: Variant in orders.get(str(count), []):
		out.append(String(n))
	return out


## The direction toward the camera from the model's middle that view [param name] is seen from; zero for a view it does not
## name.
static func direction(name: String) -> Vector3:
	var v: Variant = (ROWS.get("views", {}) as Dictionary).get(name)
	if not (v is Array) or (v as Array).size() < 3:
		return Vector3.ZERO
	var a: Array = v
	return Vector3(float(a[0]), float(a[1]), float(a[2])).normalized()


## The other side's direction to [param dir]: the same view from the model's other side (a three-quarter from its right in place
## of its left). Itself where both are one (the front, the back).
static func other_side(dir: Vector3) -> Vector3:
	return Vector3(-dir.x, dir.y, dir.z)


## Region [param region] of [param img] (all of it where empty) as a silhouette, [param height] pixels tall (as it is where 0):
## `{w, h, ink, color, box}` - `ink` 1 where the paper does not reach, `color` the picture at that size, `box` the bounds of its
## largest piece of ink, the figure (what floats free of it - a halo, a spark - sizes neither a sheet's view nor a render).
## A painted sheet's paper is near its edge's color by `paper`; a render's ground ([param rendered]) is one color, near by
## `ground`, so a pale thing on it stays ink.
static func silhouette(img: Image, region := Rect2i(), height := 0, rendered := false) -> Dictionary:
	var part := img.get_region(region) if region.has_area() else img.duplicate() as Image
	if part.is_compressed():
		part.decompress()
	part.convert(Image.FORMAT_RGB8)
	if height > 0 and part.get_height() != height:
		part = _scaled(part, height)
	return silhouette_of(part, rendered)


## [param img] (RGB8, as it is) as a silhouette ([method silhouette]).
static func silhouette_of(img: Image, rendered := false) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var paper := _paper(data, w, h)
	var near := float(ROWS.get("ground" if rendered else "paper", 0.1)) * 255.0 * 1.732
	var far2 := near * near
	var ink := PackedByteArray()
	ink.resize(w * h)
	ink.fill(1)
	var todo := PackedInt32Array()
	for x in w:
		todo.append(x)
		todo.append((h - 1) * w + x)
	for y in h:
		todo.append(y * w)
		todo.append(y * w + w - 1)
	while not todo.is_empty():
		var i := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		if ink[i] == 0:
			continue
		var dr := float(data[i * 3]) - paper.x
		var dg := float(data[i * 3 + 1]) - paper.y
		var db := float(data[i * 3 + 2]) - paper.z
		if dr * dr + dg * dg + db * db > far2:
			continue
		ink[i] = 0
		var x := i % w
		var y := i / w
		if x > 0 and ink[i - 1] == 1:
			todo.append(i - 1)
		if x < w - 1 and ink[i + 1] == 1:
			todo.append(i + 1)
		if y > 0 and ink[i - w] == 1:
			todo.append(i - w)
		if y < h - 1 and ink[i + w] == 1:
			todo.append(i + w)
	var body := _unspeck(ink, w, h, maxi(4, int(float(ROWS.get("speck", 0.002)) * w * h)))
	return {"w": w, "h": h, "ink": ink, "color": img, "box": body}


## Model silhouette [param model] (a render from the side the sheet's view shows, [param cm_px] centimeters of the model a
## pixel) against [param sheet]'s ([method silhouette] of the view), scaled so their tops and bottoms meet: `{score, bands}` -
## each band `{lo, hi, left, right, missing, sheet_color, model_color}`, `lo` and `hi` centimeters from the soles, `left` and
## `right` how far the model's edge stands past the sheet's on the picture's left and right (centimeters; below zero inside
## it), `missing` the share of its rows where one has ink and the other none, and each one's middle color where both have ink.
## {} where either is empty.
static func measured(sheet: Dictionary, model: Dictionary, cm_px: float) -> Dictionary:
	var sb: Rect2i = sheet["box"]
	var mb: Rect2i = model["box"]
	if not sb.has_area() or not mb.has_area():
		return {}
	var fit := _fit(sheet, model)
	var mw := int(model["w"])
	var sw := int(sheet["w"])
	var m_ink: PackedByteArray = model["ink"]
	var s_ink: PackedByteArray = sheet["ink"]
	var both := 0
	var either := 0
	var bands := int(ROWS.get("bands", 24))
	var out: Array = []
	var band_h := float(mb.size.y) / float(bands)
	var sc: Image = sheet["color"]
	var mc: Image = model["color"]
	for b in bands:
		var y_lo := mb.end.y - int(round((b + 1) * band_h))
		var y_hi := mb.end.y - int(round(b * band_h))
		var lefts := 0.0
		var rights := 0.0
		var rows := 0
		var lone := 0
		var s_cols: Array[Color] = []
		var m_cols: Array[Color] = []
		for y in range(maxi(y_lo, mb.position.y), mini(y_hi, mb.end.y)):
			var sy := _sheet_y(fit, y)
			var m_edge := Vector2i(-1, -1)
			var s_edge := Vector2i(-1, -1)
			var x0 := mini(mb.position.x, _model_x(fit, sb.position.x)) - 1
			var x1 := maxi(mb.end.x, _model_x(fit, sb.end.x)) + 1
			for x in range(maxi(0, x0), mini(mw, x1)):
				var m := m_ink[y * mw + x] == 1
				var sx := _sheet_x(fit, x)
				var s := sy >= 0 and sy < int(sheet["h"]) and sx >= 0 and sx < sw and s_ink[sy * sw + sx] == 1
				if m or s:
					either += 1
				if m and s:
					both += 1
				if m:
					m_edge = Vector2i(x if m_edge.x < 0 else m_edge.x, x)
				if s:
					s_edge = Vector2i(x if s_edge.x < 0 else s_edge.x, x)
				if m and s and m_cols.size() < 96 and (x + y) % 3 == 0:
					m_cols.append(mc.get_pixel(x, y))
					s_cols.append(sc.get_pixel(sx, sy))
			if m_edge.x >= 0 and s_edge.x >= 0:
				lefts += float(s_edge.x - m_edge.x)
				rights += float(m_edge.y - s_edge.y)
				rows += 1
			elif m_edge.x >= 0 or s_edge.x >= 0:
				lone += 1
		var all := rows + lone
		out.append({"lo": b * band_h * cm_px, "hi": (b + 1) * band_h * cm_px,
			"left": lefts / rows * cm_px if rows > 0 else 0.0, "right": rights / rows * cm_px if rows > 0 else 0.0,
			"missing": float(lone) / float(all) if all > 0 else 0.0,
			"sheet_color": _middle(s_cols), "model_color": _middle(m_cols)})
	# (the sheet's ink over the model's top is in the score as the sheet's alone: a figure short of its sheet is said)
	for y in range(_top_row(fit, sheet, model), mb.position.y):
		var sy := _sheet_y(fit, y)
		if sy < 0 or sy >= int(sheet["h"]):
			continue
		var n := 0
		for sx in range(sb.position.x, sb.end.x):
			n += s_ink[sy * sw + sx]
		either += int(round(float(n) / float(fit["k"])))
	return {"score": float(both) / float(maxi(either, 1)), "bands": out}


## The bands of [param result] ([method measured]) furthest from the sheet, worst first, at most `worst`: by how far an edge is
## out, or how many rows one of the two lacks. A band whose edges are both within `within` and whose rows all meet is right, and
## never said.
static func worst(result: Dictionary) -> Array:
	var within := float(ROWS.get("within", 1.0))
	var off: Array = []
	for b: Variant in result.get("bands", []):
		var d: Dictionary = b
		var err := maxf(absf(float(d["left"])), absf(float(d["right"])))
		if err > within or float(d["missing"]) > 0.25:
			off.append({"band": d, "err": err + float(d["missing"]) * 10.0})
	off.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["err"]) > float(b["err"]))
	var out: Array = []
	for o: Variant in off.slice(0, int(ROWS.get("worst", 5))):
		out.append((o as Dictionary)["band"])
	return out


## The bands of [param result] whose model color is further than `color_off` from the sheet's, furthest first, at most `worst`.
static func off_colors(result: Dictionary) -> Array:
	var off := float(ROWS.get("color_off", 0.2))
	var found: Array = []
	for b: Variant in result.get("bands", []):
		var d: Dictionary = b
		var a: Color = d["sheet_color"]
		var m: Color = d["model_color"]
		var far := Vector3(a.r - m.r, a.g - m.g, a.b - m.b).length()
		if a.a > 0.0 and m.a > 0.0 and far > off:
			found.append({"band": d, "far": far})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["far"]) > float(y["far"]))
	var out: Array = []
	for f: Variant in found.slice(0, int(ROWS.get("worst", 5))):
		out.append((f as Dictionary)["band"])
	return out


## Which way silhouette [param s] faces across its picture, as what it stands on points: +1 toward the picture's right, -1 its
## left, 0 where it cannot say (the ink of its lowest `toe` share no further than `facing` of its height from the middle of
## its `ankle` band) - a figure seen from the side, its feet pointing where it looks.
static func facing(s: Dictionary) -> int:
	var b: Rect2i = s["box"]
	if not b.has_area():
		return 0
	var h := float(b.size.y)
	var ankle: Array = ROWS.get("ankle", [0.06, 0.14])
	var toe := _middle_x(s, b.end.y - maxi(1, int(h * float(ROWS.get("toe", 0.03)))), b.end.y)
	var above := _middle_x(s, b.end.y - int(h * float(ankle[1])), b.end.y - int(h * float(ankle[0])))
	if is_nan(toe) or is_nan(above):
		return 0
	var lean := (toe - above) / h
	return 0 if absf(lean) < float(ROWS.get("facing", 0.01)) else (1 if lean > 0.0 else -1)


## Model silhouette [param model]'s picture with the sheet's laid over it as [method measured] fits them: where only the sheet
## has ink tinted red, where only the model has it tinted blue, and the sheet's outline drawn dark.
static func overlay(sheet: Dictionary, model: Dictionary) -> Image:
	var mc: Image = (model["color"] as Image).duplicate() as Image
	mc.convert(Image.FORMAT_RGB8)
	var fit := _fit(sheet, model)
	var mw := int(model["w"])
	var mh := int(model["h"])
	var sw := int(sheet["w"])
	var sh := int(sheet["h"])
	var m_ink: PackedByteArray = model["ink"]
	var s_ink: PackedByteArray = sheet["ink"]
	var at := PackedByteArray()
	at.resize(mw * mh)
	var xs := PackedInt32Array()
	xs.resize(mw)
	for x in mw:
		xs[x] = _sheet_x(fit, x)
	for y in mh:
		var sy := _sheet_y(fit, y)
		if sy < 0 or sy >= sh:
			continue
		for x in mw:
			var sx := xs[x]
			if sx >= 0 and sx < sw and s_ink[sy * sw + sx] == 1:
				at[y * mw + x] = 1
	var px := mc.get_data()
	var tints := [Color(0.9, 0.15, 0.15), Color(0.15, 0.35, 0.95)]
	for i in mw * mh:
		var s := at[i] == 1
		var m := m_ink[i] == 1
		if s == m and not s:
			continue
		var x := i % mw
		if s and ((x > 0 and at[i - 1] == 0) or (i >= mw and at[i - mw] == 0)):
			px[i * 3] = 115
			px[i * 3 + 1] = 13
			px[i * 3 + 2] = 13
		elif s != m:
			var c: Color = tints[0] if s else tints[1]
			px[i * 3] = int(px[i * 3] * 0.45 + c.r8 * 0.55)
			px[i * 3 + 1] = int(px[i * 3 + 1] * 0.45 + c.g8 * 0.55)
			px[i * 3 + 2] = int(px[i * 3 + 2] * 0.45 + c.b8 * 0.55)
	return Image.create_from_data(mw, mh, false, Image.FORMAT_RGB8, px)


## Region [param region] of sheet [param img] widened to stand [param size] as its picture's shape asks, then scaled to it: a
## sheet's view at a model's framing, for a picture beside it.
static func crop(img: Image, region: Rect2i, size: Vector2i) -> Image:
	var want := float(size.x) / float(maxi(size.y, 1))
	var r := region
	var have := float(r.size.x) / float(maxi(r.size.y, 1))
	if have < want:
		var grow := int(r.size.y * want) - r.size.x
		r = r.grow_individual(grow / 2, 0, grow - grow / 2, 0)
	else:
		var grow := int(r.size.x / want) - r.size.y
		r = r.grow_individual(0, grow / 2, 0, grow - grow / 2)
	var out := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGB8)
	out.fill(Color.WHITE)
	var src := r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var part := img.get_region(src)
	part.convert(Image.FORMAT_RGB8)
	out.blit_rect(part, Rect2i(Vector2i.ZERO, src.size), src.position - r.position)
	out.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	return out


# --- fitting -----------------------------------------------------------------------------------------------------------------

# How the sheet's view stands over the model's: `{k, my, sy, mx, sx}` - the sheet's pixels per model pixel, the bottoms that meet,
# and the middles of what stands on the ground (the lowest fifth) that meet. The scale is the one within `fit` ([least, most,
# step] times the tops meeting) whose rows' outlines overlap most, over both one's rows and the other's: a halo or a staff's tip
# higher in one than the other does not set it, and a scale that lifts the sheet's head over the model's pays for it.
static func _fit(sheet: Dictionary, model: Dictionary) -> Dictionary:
	var sb: Rect2i = sheet["box"]
	var mb: Rect2i = model["box"]
	var k0 := float(sb.size.y) / float(maxi(mb.size.y, 1))
	var fit := {"k": k0, "my": mb.end.y - 1, "sy": sb.end.y - 1, "mx": _footing(model), "sx": _footing(sheet)}
	var se := _edges(sheet)
	var me := _edges(model)
	var range_: Array = ROWS.get("fit", [1.0, 1.0, 1.0])
	var best := -1.0
	var k_best := k0
	var t := float(range_[0])
	while t <= float(range_[1]) + 0.0001:
		fit["k"] = k0 * t
		var both := 0.0
		var either := 0.0
		for y in range(_top_row(fit, sheet, model), mb.end.y):
			var sy := _sheet_y(fit, y)
			var ml := me[y * 2] if y >= 0 else -1
			var sl := se[sy * 2] if sy >= 0 and sy < int(sheet["h"]) else -1
			if ml < 0 and sl < 0:
				continue
			if ml < 0 or sl < 0:
				either += float((me[y * 2 + 1] - ml) if ml >= 0 else (se[sy * 2 + 1] - sl) / float(fit["k"]))
				continue
			var a0 := float(ml)
			var a1 := float(me[y * 2 + 1])
			var b0 := float(fit["mx"]) + (sl - float(fit["sx"])) / float(fit["k"])
			var b1 := float(fit["mx"]) + (se[sy * 2 + 1] - float(fit["sx"])) / float(fit["k"])
			both += maxf(0.0, minf(a1, b1) - maxf(a0, b0))
			either += maxf(a1, b1) - minf(a0, b0)
		var score := both / maxf(either, 1.0)
		if score > best:
			best = score
			k_best = k0 * t
		t += float(range_[2])
	fit["k"] = k_best
	return fit


# The highest row (model pixels, below zero over its picture) either silhouette's ink reaches as [param fit] lays the sheet
# over the model.
static func _top_row(fit: Dictionary, sheet: Dictionary, model: Dictionary) -> int:
	var sb: Rect2i = sheet["box"]
	var lifted := float(fit["my"]) - (float(fit["sy"]) - float(sb.position.y)) / float(fit["k"])
	return mini((model["box"] as Rect2i).position.y, floori(lifted))


# Each row's leftmost and rightmost ink in silhouette [param s], two a row; -1 for a row with none.
static func _edges(s: Dictionary) -> PackedInt32Array:
	var w := int(s["w"])
	var h := int(s["h"])
	var ink: PackedByteArray = s["ink"]
	var out := PackedInt32Array()
	out.resize(h * 2)
	out.fill(-1)
	for y in h:
		var row := y * w
		for x in w:
			if ink[row + x] == 1:
				if out[y * 2] < 0:
					out[y * 2] = x
				out[y * 2 + 1] = x
	return out


static func _sheet_y(fit: Dictionary, y: int) -> int:
	return int(round(float(fit["sy"]) - (float(fit["my"]) - y) * float(fit["k"])))


static func _sheet_x(fit: Dictionary, x: int) -> int:
	return int(round(float(fit["sx"]) + (x - float(fit["mx"])) * float(fit["k"])))


static func _model_x(fit: Dictionary, sx: int) -> int:
	return int(round(float(fit["mx"]) + (sx - float(fit["sx"])) / float(fit["k"])))


# The mean x (px) of silhouette [param s]'s ink in rows [param y0] to [param y1]; NAN for none.
static func _middle_x(s: Dictionary, y0: int, y1: int) -> float:
	var w := int(s["w"])
	var ink: PackedByteArray = s["ink"]
	var sum := 0.0
	var n := 0
	for y in range(maxi(0, y0), mini(int(s["h"]), y1)):
		for x in w:
			if ink[y * w + x] == 1:
				sum += x
				n += 1
	return sum / n if n > 0 else NAN


# The middle (px) of what silhouette [param s] stands on: its ink's mean x over the lowest fifth of its height.
static func _footing(s: Dictionary) -> float:
	var b: Rect2i = s["box"]
	var w := int(s["w"])
	var ink: PackedByteArray = s["ink"]
	var sum := 0.0
	var n := 0
	for y in range(b.end.y - maxi(1, b.size.y / 5), b.end.y):
		for x in range(b.position.x, b.end.x):
			if ink[y * w + x] == 1:
				sum += x
				n += 1
	return sum / n if n > 0 else b.get_center().x


# --- pixels ------------------------------------------------------------------------------------------------------------------

static func _scaled(img: Image, height: int) -> Image:
	var out := img.duplicate() as Image
	if out.is_compressed():
		out.decompress()
	out.convert(Image.FORMAT_RGB8)
	var w := maxi(1, int(round(float(out.get_width()) * height / float(maxi(out.get_height(), 1)))))
	out.resize(w, height, Image.INTERPOLATE_BILINEAR)
	return out


# The paper's color: the middle of the picture's edge, channel by channel (0-255).
static func _paper(data: PackedByteArray, w: int, h: int) -> Vector3:
	var rs: Array[int] = []
	var gs: Array[int] = []
	var bs: Array[int] = []
	var step := maxi(1, (w + h) / 200)
	for i in range(0, w, step):
		for j: int in [i, (h - 1) * w + i]:
			rs.append(data[j * 3])
			gs.append(data[j * 3 + 1])
			bs.append(data[j * 3 + 2])
	for i in range(0, h, step):
		for j: int in [i * w, i * w + w - 1]:
			rs.append(data[j * 3])
			gs.append(data[j * 3 + 1])
			bs.append(data[j * 3 + 2])
	rs.sort()
	gs.sort()
	bs.sort()
	return Vector3(rs[rs.size() / 2], gs[gs.size() / 2], bs[bs.size() / 2])


# Runs of ink smaller than [param least] pixels in [param ink] made paper: specks of a painting's grain, a stray mark. The
# bounds of the largest run left; an empty box for none.
static func _unspeck(ink: PackedByteArray, w: int, h: int, least: int) -> Rect2i:
	var largest := 0
	var body := Rect2i()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for start in w * h:
		if ink[start] == 0 or seen[start] == 1:
			continue
		var run := PackedInt32Array([start])
		seen[start] = 1
		var i := 0
		while i < run.size():
			var p := run[i]
			i += 1
			var x := p % w
			for q: int in [p - 1 if x > 0 else -1, p + 1 if x < w - 1 else -1, p - w, p + w]:
				if q >= 0 and q < w * h and ink[q] == 1 and seen[q] == 0:
					seen[q] = 1
					run.append(q)
		if run.size() < least:
			for p in run:
				ink[p] = 0
		elif run.size() > largest:
			largest = run.size()
			var lo := Vector2i(w, h)
			var hi := Vector2i(-1, -1)
			for p in run:
				lo = Vector2i(mini(lo.x, p % w), mini(lo.y, p / w))
				hi = Vector2i(maxi(hi.x, p % w), maxi(hi.y, p / w))
			body = Rect2i(lo, hi - lo + Vector2i.ONE)
	return body


static func _box(ink: PackedByteArray, w: int, h: int) -> Rect2i:
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	for y in h:
		var row := y * w
		for x in w:
			if ink[row + x] == 1:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	return Rect2i(lo, hi - lo + Vector2i.ONE) if hi.x >= 0 else Rect2i()


# The middle of [param cols], channel by channel; clear for none.
static func _middle(cols: Array[Color]) -> Color:
	if cols.is_empty():
		return Color(0, 0, 0, 0)
	var rs: Array[float] = []
	var gs: Array[float] = []
	var bs: Array[float] = []
	for c: Color in cols:
		rs.append(c.r)
		gs.append(c.g)
		bs.append(c.b)
	rs.sort()
	gs.sort()
	bs.sort()
	return Color(rs[rs.size() / 2], gs[gs.size() / 2], bs[bs.size() / 2])


static func _read() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (got is Dictionary):
		push_error("Turnaround: %s does not read" % FILE)
		return {}
	return got
