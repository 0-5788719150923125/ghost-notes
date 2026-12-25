extends "res://tests/unit_ok_case.gd"

## body_lofts_unit - the plain body's stations (data/figures/forms/: the trunk, arms and legs as lofts, FigureParts.loft; the hand
## as a palm and finger rods on their joints): a person's build whatever its seed, and fingers that curl onto the palm.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=body_lofts_unit`)
##
## - A PERSON'S BUILD: on three seeded bodies, the front silhouette of the trunk, arms, hands, legs and feet (drawn square-on,
##   the head's height from its joints) read as [method FigureFit.measured] reads a drawing is as wide over the chest to the hips
##   as a person, stands on legs a person's share of its height, and is as broad at the shoulders as one. CONTROL: a trunk that
##   reaches 10 cm lower stands on legs shorter than a person's.
## - THE LOFTS' FIELD: the ovals standing for each loft's field (FigureParts.strokes_of: a worn thing is kept off them, a shell
##   held over them) give its surface within 1 cm at all but a twentieth of its points (its ends' domes, inside the next piece).
##   CONTROL: four ovals down a leg do not.
## - THE LOFTS' FIELD IS SMOOTH: read finely down each column of each loft's surface, the field strays from its own running mean
##   over 3 cm by under 3.5 mm, so what is kept off it or held over it has no rings. CONTROL: the torso's ovals blended 0.3 cm
##   into each other and not drawn in for it wave more.
## - FINGERS ON THE PALM: in every hand shape (data/figures/hands.json), no point of a finger's or the thumb's two outer segments
##   past its knuckle is more than 2 mm inside the palm. CONTROL: a fist curled half again as far passes through it.
##
## Group: figures

const PX := 4.0
const PERSON_GIRTH := Vector2(0.24, 0.38)
const PERSON_LEGS := Vector2(0.42, 0.52)
const PERSON_SHOULDERS := Vector2(0.2, 0.29)
const SHOULDER_BAND := Vector2(0.17, 0.21)
const THROUGH := 0.2
const FIELD_OFF := 1.0
const RIPPLE := 0.35
## The control's blend between ovals, centimeters.
const OLD_BLEND := 0.3


func _initialize() -> void:
	print("body_lofts_unit")
	var spec := FigureLibrary.plain()
	var rest := FigureBody.rest_of(spec["joints"] as Dictionary)
	for seed: int in [1, 2, 3]:
		var made := FigureForm.expanded(_seeded(spec, seed))
		var got := _build(made, rest)
		_ok(got["girth"] >= PERSON_GIRTH.x and got["girth"] <= PERSON_GIRTH.y and got["legs"] >= PERSON_LEGS.x
			and got["legs"] <= PERSON_LEGS.y and got["shoulders"] >= PERSON_SHOULDERS.x and got["shoulders"]
				<= PERSON_SHOULDERS.y,
			"seed %d: %.3f wide over the chest to the hips, legs %.3f of its height, %.3f broad at the shoulders" % [seed,
				got["girth"], got["legs"], got["shoulders"]])
	var low := FigureForm.expanded(_seeded(spec, 1))
	for p: Dictionary in low["pieces"]:
		if String(p.get("name", "")) == "torso":
			var first: Array = ((p["loft"] as Array)[0] as Dictionary)["through"][0]
			first[1] = float(first[1]) - 10.0
	var sunk := _build(low, rest)
	_ok(sunk["legs"] < PERSON_LEGS.x, "CONTROL: a trunk reaching 10 cm lower stands on legs %.3f of its height" % sunk["legs"])

	var plain := FigureForm.expanded(spec)
	for p: Dictionary in plain["pieces"]:
		if not p.has("loft"):
			continue
		for r: Dictionary in (p["loft"] as Array if p["loft"] is Array else [p["loft"]]):
			var one := p.duplicate()
			one["loft"] = r
			var off := _off(FigureParts.strokes_of(one), FigureParts.loft(r)["verts"] as PackedVector3Array)
			_ok(off < FIELD_OFF, "%s: its ovals' field meets its loft within %.2f mm at all but a twentieth"
				% [p["name"], off * 10.0])
			var wave := _ripple(FigureParts.strokes_of(one), r)
			_ok(wave < RIPPLE, "%s: its ovals' field strays %.2f mm from its running mean at most" % [p["name"], wave * 10.0])
			if String(p["name"]) == "torso" and r == (p["loft"] as Array)[0]:
				var old: Array = []
				for st: Dictionary in FigureParts.strokes_of(one):
					var o := st.duplicate(true)
					var lift := float(st["blend"]) * FigureParts.LOFT_LIFT * 2.0
					o["size"] = [float(st["size"][0]) + lift, st["size"][1], float(st["size"][2]) + lift]
					o["blend"] = OLD_BLEND
					old.append(o)
				var rings := _ripple(old, r)
				_ok(rings > RIPPLE, "CONTROL: blended %.1f cm and not drawn in, the torso's field strays %.2f mm"
					% [OLD_BLEND, rings * 10.0])
			if String(p["name"]) == "legs":
				var few := _off(FigureParts.loft_strokes(FigureParts._loft_of(r), 4),
					FigureParts.loft(r)["verts"] as PackedVector3Array)
				_ok(few > FIELD_OFF, "CONTROL: four ovals down a leg meet it within %.2f mm" % (few * 10.0))

	var hand := {}
	for p: Dictionary in FigureForm.expanded(spec)["pieces"]:
		if String(p.get("name", "")) == "hand":
			hand = p
	for shape: String in FigureBody.HANDS:
		var deep := _through(hand, rest, FigureBody.hand_turns(shape, "hand_l"))
		_ok(deep < THROUGH, "%s: the fingers reach %.2f mm inside the palm at most" % [shape, deep * 10.0])
	var curled := {}
	var fist := FigureBody.hand_turns("fist", "hand_l")
	for j: Variant in fist:
		var q: Quaternion = fist[j]
		curled[j] = Quaternion(q.get_axis().normalized(), q.get_angle() * 1.5) if q.get_angle() > 0.0001 else q
	var past := _through(hand, rest, curled)
	_ok(past > THROUGH, "CONTROL: a fist curled half again as far reaches %.2f mm inside the palm" % (past * 10.0))
	print("body_lofts_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


# How far (centimeters) the field of [param strokes] is from [param pts] at all but a twentieth of them: one side's field
# against one side's loft (mirrored, the other side's would cover a loft's end crossing the middle).
func _off(strokes: Array, pts: PackedVector3Array) -> float:
	var f := Props.field_of(strokes, false)
	var box := AABB(pts[0], Vector3.ZERO)
	for q in pts:
		box = box.expand(q)
	var d := Props._sample(f, Props._near(f, box.grow(3.0)), pts)
	var far: Array[float] = []
	for v in d:
		far.append(absf(v))
	far.sort()
	return far[int(far.size() * 0.95)]


# How far (centimeters) the field of [param strokes] strays at most from its running mean over 3 cm, read at eight points
# between each two rings down each column of loft [param r]'s surface, away from its ends.
func _ripple(strokes: Array, r: Dictionary) -> float:
	var f := Props.field_of(strokes, false)
	var v: PackedVector3Array = FigureParts.loft(r)["verts"]
	var around := clampi(int(r.get("around", 24)), 6, FigureParts.LOFT_AROUND_MOST)
	var per := clampf(float(r.get("per", 1.0)), 0.1, 20.0)
	var rings := maxi(ceili(float(FigureParts._loft_of(r)["length"]) / per), 2)
	var sub := 8
	var win := maxi(roundi(1.5 / (per / float(sub))), 2)
	var skip := maxi(roundi(3.0 / (per / float(sub))), win)
	var box := AABB(v[0], Vector3.ZERO)
	for q in v:
		box = box.expand(q)
	var near := Props._near(f, box.grow(3.0))
	var worst := 0.0
	for j in around:
		var pts := PackedVector3Array()
		for k in rings:
			for t in sub:
				pts.append(v[k * around + j].lerp(v[(k + 1) * around + j], float(t) / float(sub)))
		var d := Props._sample(f, near, pts)
		for i in range(skip, d.size() - skip):
			var mean := 0.0
			for w in range(-win, win + 1):
				mean += d[i + w]
			worst = maxf(worst, absf(d[i] - mean / float(2 * win + 1)))
	return worst


# The plain figure with its body's forms drawn by [param seed] (each piece its own draw); its head as written.
func _seeded(spec: Dictionary, seed: int) -> Dictionary:
	var out := spec.duplicate(true)
	for p: Dictionary in out["pieces"]:
		if p.has("form") and String(p["name"]) != "head":
			p["seed"] = seed * 7919 + String(p["name"]).hash() % 1000
	return out


# A figure's front silhouette, its body's pieces drawn square-on, read as a drawing is: `{girth, legs, shoulders}`, each a share
# of its height (its crown its head's top joint).
func _build(made: Dictionary, rest: Dictionary) -> Dictionary:
	var tris: Array[PackedVector3Array] = []
	for p: Dictionary in made["pieces"]:
		if String(p.get("name", "")) in ["head"]:
			continue
		var got := FigureBuild._surface_made(p)
		if not got.is_empty():
			var v: PackedVector3Array = got[0]
			var cm := PackedVector3Array()
			for q in v:
				cm.append(q * 100.0)
			tris.append(_corners(cm, got[2] as PackedInt32Array))
		for r: Variant in (p.get("parts", []) as Array if p.get("parts") is Array else []):
			var m := FigureParts.made(r as Dictionary)
			if m.is_empty():
				continue
			if String(p.get("side", "")) == "r":
				m = FigureParts.mirrored(m)
			tris.append(_corners(m["verts"] as PackedVector3Array, m["index"] as PackedInt32Array))
	var top: float = (rest["head_tip"] as Vector3).y
	var low := INF
	var half := 0.0
	for t in tris:
		for q in t:
			low = minf(low, q.y)
			half = maxf(half, absf(q.x))
	var w := ceili(half * 2.0 * PX) + 8
	var h := ceili((top - low) * PX) + 1
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for t in tris:
		for k in range(0, t.size(), 3):
			_fill(img, [t[k], t[k + 1], t[k + 2]], top, w)
	var got := FigureFit.measured(img, (top - (rest["eye_l"] as Vector3).y) * PX)
	# (legs: the lowest row whose middle is drawn - the crotch; shoulders: the widest row in their band)
	var crotch := h - 1
	while crotch > 0 and img.get_pixel(w / 2, crotch).a < 0.5:
		crotch -= 1
	var broad := 0
	for y in range(int(SHOULDER_BAND.x * h), int(SHOULDER_BAND.y * h)):
		var a := -1
		var b := -1
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				if a < 0:
					a = x
				b = x
		broad = maxi(broad, b - a + 1 if a >= 0 else 0)
	return {"girth": float(got.get("girth", 0.0)), "legs": float(h - 1 - crotch) / float(h),
		"shoulders": float(broad) / float(h)}


func _corners(v: PackedVector3Array, index: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in index:
		out.append(v[i])
	return out


# Triangle [param t] (centimeters) filled into [param img] seen from the front: x across from its middle, y down from [param top].
func _fill(img: Image, t: Array, top: float, w: int) -> void:
	var p: Array[Vector2] = []
	for q: Vector3 in t:
		p.append(Vector2(q.x * PX + w * 0.5, (top - q.y) * PX))
	var lo := p[0].min(p[1]).min(p[2])
	var hi := p[0].max(p[1]).max(p[2])
	var area := (p[1] - p[0]).cross(p[2] - p[0])
	if absf(area) < 1e-9:
		return
	for y in range(maxi(floori(lo.y), 0), mini(ceili(hi.y), img.get_height() - 1) + 1):
		for x in range(maxi(floori(lo.x), 0), mini(ceili(hi.x), img.get_width() - 1) + 1):
			var c := Vector2(x + 0.5, y + 0.5)
			var a := (p[1] - p[0]).cross(c - p[0]) / area
			var b := (p[2] - p[1]).cross(c - p[1]) / area
			var d := (p[0] - p[2]).cross(c - p[2]) / area
			if a >= 0.0 and b >= 0.0 and d >= 0.0:
				img.set_pixel(x, y, Color.BLACK)


# How far (centimeters) the deepest point of a finger's or the thumb's two outer segments past its knuckle goes inside the palm,
# the hand [param hand] turned as [param turns] say.
func _through(hand: Dictionary, rest: Dictionary, turns: Dictionary) -> float:
	var frames := FigureBody.frames(rest, turns)
	var palm := {}
	for r: Dictionary in hand["parts"]:
		if String(r["name"]) == "palm":
			palm = r
	var on: Transform3D = frames["hand_l"]
	var at: Vector3 = on.origin + on.basis * (FigureBody.v3(palm["at"]) - (rest["hand_l"] as Vector3))
	var ax: Array = palm["axes"]
	var y := FigureBody.v3(ax[1]).normalized()
	var x := FigureBody.v3(ax[0])
	x = (x - y * x.dot(y)).normalized()
	var axes := on.basis * Basis(x, y, x.cross(y).normalized())
	var radii := FigureBody.v3(palm["size"]) * 0.5
	var sq := float(palm.get("square", 2.0))
	var deepest := 0.0
	for r: Dictionary in hand["parts"]:
		var name := String(r["name"])
		if not (name.ends_with("_2") or name.ends_with("_3")):
			continue
		var j := String(r["joint"])
		var f: Transform3D = frames[j]
		var m := FigureParts.made(r)
		# (past its knuckle: the ball at its root, where the thumb's sits on the palm's edge)
		var knuckle := float((r["radii"] as Array)[0]) * 1.05
		for v: Vector3 in (m["verts"] as PackedVector3Array):
			if v.distance_to(rest[j] as Vector3) < knuckle:
				continue
			var q := axes.inverse() * (f.origin + f.basis * (v - (rest[j] as Vector3)) - at)
			var e := pow(absf(q.x / radii.x), sq) + pow(absf(q.y / radii.y), sq) + pow(absf(q.z / radii.z), sq)
			if e < 1.0:
				# (how deep, along the palm's thinnest way)
				deepest = maxf(deepest, (1.0 - pow(e, 1.0 / sq)) * minf(radii.z, minf(radii.x, radii.y)))
	return deepest
