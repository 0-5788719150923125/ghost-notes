extends RefCounted
class_name Distribution

## Distribution - many of a few props, placed by a layout, each copy made its own by a law: a city's towers on their lots, its
## lights on their roofs and along its streets, a wood, a swarm. Written as rows of an episode's `distributions.json`
## ([constant SCHEMA]), worked here into the copies [InstancedProps] draws.
##
## A row is `{key, label, members, layout, law, palette, shadows, far, most}`:
##   members  the props it copies, each `{thing, share, variants, warps}`: a thing of the set (its key, [DistributedPart]), how
##            much of the row it takes beside the others, and how many variants of it are built - each the thing with `warps`
##            added after its own ([Deforms]), every number written `{"roll": [lo, hi]}` drawn for the variant, stratified, so a
##            variant's number rises with its warp
##   layout   where the points go ([Layouts]: `one`, `grid`, `blocks`, `scatter`, `spiral`, `rings`, `along`, `on`); `on` and
##            `along` with `of` read a row written before it - the things it stood, the streets it cut
##   law      terms in order, each `{name, formula}` ([Terms], [Formula]), worked once a point, handed [constant HANDED] and every
##            name its layout says; a term named as one of [constant READS] is read back, a name left out its default
##   palette  the colors each copy may be tinted (multiplied into its own: a member to be colored is made white)
##   shadows  whether its copies cast them; `far` (m) past which they are not drawn; `most` copies at most
##
## Beside the rows, `heard` names the field of sounds the episode is heard in ([SoundField]), and `seen` the air it is seen
## through ([AirField]: low fog, clouds, showers) and the land it stands on ([Landform], a land field of data/draws/ `land_*` or
## one written for it): a copy of a row not stood `on` another stands on the land, the lowest of it under its footprint, and its
## law is handed the land's height and slope there.
##
## Centimeters throughout, the city's middle at 0 on its floor; [method work] hands transforms in meters. Pure and seeded: the
## same rows, boxes and seed give the same copies on any machine.
##
## Test: tests/world/distribution_unit.gd.


## What one row placed: each member's variant's copies (`thing#variant` -> [InstancedProps.Copies]), and what it stood - each copy
## where it is (cm), its bottom, its size (width, height, depth, cm) and its turn - for a row after it to stand `on`; and the
## streets its layout cut, for one to follow `along`.
class Placed:
	extends RefCounted
	var key := ""
	var copies := {}
	var at := PackedVector2Array()
	var bottom := PackedFloat32Array()
	var size := PackedVector3Array()
	var yaw := PackedFloat32Array()
	## Each copy's own light and tint, in the order of [member at].
	var glow := PackedFloat32Array()
	var tint := PackedColorArray()
	var streets := PackedVector2Array()
	var problems := PackedStringArray()

	func count() -> int:
		return at.size()


## The names every point's law is handed, beside the names its layout says ([constant Layouts.REGISTRY] `names`).
const HANDED := {
	"i": "which point, 0 first", "many": "how many points the layout made", "u": "which point, 0 the first to 1 the last",
	"x": "where it is across (cm, 0 the middle)", "z": "where it is toward the viewer (cm, 0 the middle)",
	"cx": "where it is across the layout, -1 its left edge to 1 its right",
		"cz": "where it is across the layout, -1 its back to 1 its front",
	"mid": "how far it is from the middle, 0 there to 1 at the layout's farthest edge",
	"lot_w": "how wide its lot is (cm; 0 where the layout has no lots)", "lot_d": "how deep its lot is (cm)",
	"face": "the way the layout turns it (degrees)", "base": "how high it stands (cm: 0 on the floor, a roof's height on a roof)",
	"r1": "a draw of its own, 0 to 1", "r2": "another", "r3": "another", "r4": "another",
	"seed": "the episode's own number, the same for every point (0 to 999): added inside a noise, it makes this city's its own",
	"ground": "how high the land is under it (cm, 0 where there is no land: the city's level)",
	"slope": "how steep the land is there (0 level, 1 at 45 degrees)",
}
## The names a law's terms are read back by, each its default where the law leaves it out.
const READS := {
	"keep": "whether it is there: kept where above 0.5 (1: every point)",
	"pick": "which member, 0 to 1 across them by their shares (a draw of its own)",
	"variant": "which variant of its member, 0 the first to 1 the last (a draw of its own)",
	"w": "how wide it is (cm; its member's own width times `size`)", "d": "how deep (cm)", "h": "how tall (cm)",
	"size": "times its width, depth and height (1)", "lift": "how far above where it stands (cm, 0)",
	"turn": "degrees turned beyond the layout's (0)", "dx": "how far moved across (cm, 0)",
		"dz": "how far moved toward the viewer (cm, 0)",
	"paint": "which palette color, 0 the first to 1 the last (a draw of its own)", "shade": "times its color's brightness (1)",
	"glow": "light of its own over all of it, its color times this (0 none; 1 to 6 shines)",
	"lit": "how brightly its parts that shine of their own shine (1 as built)",
}
## The most copies one row places, and all rows together.
const MOST := 30000
const MOST_ALL := 80000
## The most variants a member is built in.
const VARIANTS_MOST := 12

const MEMBER := {"type": "record", "fields": {
	"thing": {"type": "key", "required": true, "blurb": "The thing of the set it copies (its key)."},
	"share": {"type": "number", "min": 0.0, "max": 100.0, "default": 1.0,
		"blurb": "How much of the row it takes beside the others."},
	"variants": {"type": "whole", "min": 1, "max": VARIANTS_MOST, "default": 1, "blurb": "How many variants of it are built."},
	"warps": {"type": "list", "default": [], "of": {"type": "data"},
		"blurb": "Warps added after the thing's own in each variant ([Deforms]), a number written `{\"roll\": [lo, hi]}` drawn for each."}}}
const LAW_TERM := {"type": "record", "fields": {
	"name": {"type": "key", "required": true, "blurb": "The term's name."},
	"formula": {"type": "text", "required": true, "blurb": "Its formula, over the names handed and the terms before it."}}}
const ROW := {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "The row's name, by which a row after it stands on it."},
	"label": {"type": "text", "default": "", "blurb": "What it is called, in words."},
	"members": {"type": "list", "required": true, "of": MEMBER, "blurb": "The props it copies."},
	"layout": {"type": "data", "required": true, "blurb": "Where the points go ([Layouts])."},
	"law": {"type": "list", "default": [], "of": LAW_TERM, "blurb": "How each copy differs."},
	"palette": {"type": "list", "default": [], "of": {"type": "color"}, "blurb": "The colors a copy may be tinted."},
	"shadows": {"type": "toggle", "default": true, "blurb": "Whether its copies cast shadows."},
	"far": {"type": "meters", "default": 0.0, "blurb": "How far away its copies stop being drawn (m; 0 never)."},
	"most": {"type": "whole", "min": 1, "max": MOST, "default": MOST, "blurb": "The most copies it places."}}}
## A `distributions.json`.
const SCHEMA := {"type": "record", "fields": {
	"distributions": {"type": "list", "required": true, "of": ROW, "blurb": "The rows, in the order they are worked."},
	"heard": {"type": "record", "blurb": "What the episode is heard in ([SoundField]).", "fields": {
		"sounds": {"type": "data", "blurb": "A field of sounds' key, or tiers of a field's parts written for it."},
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}},
	"seen": {"type": "record", "blurb": "What the episode is seen through and stands on ([AirField], [Landform]).", "fields": {
		"air": {"type": "data", "blurb": "A field of air's key, or tiers of the elements it gives written for it."},
		"land": {"type": "data", "blurb": "A land field's key, or a land written for it ({shape, height, size, ...})."},
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}}}}


## What is wrong with [param file] (a `distributions.json`, parsed), a line each: its shape, a layout or law that does not read, a
## member not among [param members] (the set's keys; none handed: not checked), a row stood on before it is written.
static func problems(file: Variant, members: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var out := Schema.problems(file, SCHEMA, "distributions")
	if not out.is_empty() or not (file is Dictionary):
		return out
	var seen := {}
	var names := _names()
	var rows: Array = (file as Dictionary)["distributions"]
	if rows.is_empty():
		out.append("distributions: none written")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var at := "distributions[%d] (%s)" % [i, String(row["key"])]
		if seen.has(String(row["key"])):
			out.append("%s: the key is taken by a row before it" % at)
		out.append_array(Schema.problems(row["layout"], Layouts.SHAPES, at + ".layout"))
		var lay: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
		var of := String(lay.get("of", ""))
		if not of.is_empty() and not seen.has(of):
			out.append("%s: its layout stands on \"%s\", which is not a row written before it" % [at, of])
		if String(lay.get("use", "")) == "along" and of.is_empty() and (lay.get("points", []) as Array).size() < 2:
			out.append("%s: `along` follows `points` (two or more) or the streets of the row `of` names" % at)
		var made := Terms.compile(_terms_of(row), names)
		if not bool(made["ok"]):
			out.append("%s.law: %s" % [at, String(made["error"])])
		for m: Dictionary in row["members"]:
			if not members.is_empty() and not members.has(String(m["thing"])):
				out.append("%s: \"%s\" is not a thing of the city (%s)" % [at, String(m["thing"]), ", ".join(members)])
			out.append_array(Deforms.problems(_drawn_warps(m.get("warps", []) as Array, 0.5)).duplicate())
		seen[String(row["key"])] = true
	out.append_array(SoundField.problems((file as Dictionary).get("heard")))
	var looks: Variant = (file as Dictionary).get("seen")
	if looks is Dictionary:
		out.append_array(AirField.problems((looks as Dictionary).get("air")))
		out.append_array(AirField.land_problems((looks as Dictionary).get("land")))
	return out


## [param file]'s rows with every default laid in; [] where it is not a distributions file.
static func rows_of(file: Variant) -> Array:
	if not (file is Dictionary) or not ((file as Dictionary).get("distributions") is Array):
		return []
	return ((Schema.filled(file, SCHEMA) as Dictionary)["distributions"] as Array)


## The variants of every member of [param rows], each `{thing, variant, warps}`: the warps added to the thing's own for it
## ([Deforms] steps, every roll drawn for the variant), keyed `thing#variant` as [method work] reads their boxes.
static func variants_of(rows: Array) -> Dictionary:
	var out := {}
	for row: Dictionary in rows:
		for m: Dictionary in row["members"]:
			var n := clampi(int(m.get("variants", 1)), 1, VARIANTS_MOST)
			for v in n:
				var key := variant_key(String(m["thing"]), v, String(row["key"]))
				out[key] = {"thing": String(m["thing"]), "variant": v,
					"warps": _drawn_warps(m.get("warps", []) as Array, (v + 0.5) / n)}
	return out


## The key a member's variant is built and boxed under: its row's, so two rows may warp one thing their own ways.
static func variant_key(thing: String, v: int, row: String) -> String:
	return "%s#%s#%d" % [row, thing, v]


## Rows [param rows] worked with seed [param seed]: what each placed ([Placed]), in order. [param boxes] is each variant's box as
## built (meters, keyed by [method variant_key]); a member with none is left out, saying so. On [param land] (none: level) a copy
## stands where the land is lowest under it.
static func work(rows: Array, boxes: Dictionary, seed: int, land: Landform = null) -> Array[Placed]:
	var out: Array[Placed] = []
	var by_key := {}
	var total := 0
	var names := _names()
	var own_seed := float(_mix(seed, 0) % 1000)
	for row: Dictionary in rows:
		var placed := Placed.new()
		placed.key = String(row["key"])
		var salt := placed.key.hash()
		var pts := _points(row, by_key, _mix(seed, salt))
		placed.streets = pts.streets
		var grounded := land != null and String((row["layout"] as Dictionary).get("use", "")) != "on"
		var made := Terms.compile(_terms_of(row), names)
		if not bool(made["ok"]):
			placed.problems.append(String(made["error"]))
			out.append(placed)
			by_key[placed.key] = placed
			continue
		var slots := names.duplicate()
		for t: Variant in made["code"]:
			slots.append(String((t as Array)[0]))
		var run := Terms.fast(made["code"], slots)
		var reads := {}
		for r: String in READS:
			reads[r] = slots.find(r) if _named(made["code"], r) else -1
		var members := _members(row, boxes, placed)
		if members.is_empty():
			out.append(placed)
			by_key[placed.key] = placed
			continue
		var palette: Array = row.get("palette", [])
		var most := mini(int(row.get("most", MOST)), MOST_ALL - total)
		var ext := pts.extent
		var half := ext.size * 0.5
		var mid := ext.get_center()
		var reach := maxf(half.length(), 0.001)
		var lay_names: Array = []
		for k: Variant in pts.names:
			lay_names.append([slots.find(String(k)), pts.names[k]])
		var n := pts.count()
		for i in n:
			if placed.count() >= most:
				placed.problems.append("past the most copies (%d): the rest left out" % most)
				break
			var p := pts.at[i]
			var row_v := PackedFloat64Array()
			row_v.resize(slots.size())
			row_v[0] = i
			row_v[1] = n
			row_v[2] = float(i) / float(maxi(n - 1, 1))
			row_v[3] = p.x
			row_v[4] = p.y
			row_v[5] = (p.x - mid.x) / maxf(half.x, 0.001)
			row_v[6] = (p.y - mid.y) / maxf(half.y, 0.001)
			row_v[7] = clampf(p.distance_to(mid) / reach, 0.0, 1.0)
			row_v[8] = pts.lot[i].x
			row_v[9] = pts.lot[i].y
			row_v[10] = pts.yaw[i]
			row_v[11] = pts.base[i]
			for k in 4:
				row_v[12 + k] = _draw(seed, salt, i, k)
			row_v[16] = own_seed
			if land != null:
				row_v[17] = land.height_at(p.x, p.y)
				row_v[18] = land.slope_at(p.x, p.y)
			for ln: Array in lay_names:
				if int(ln[0]) >= 0:
					row_v[int(ln[0])] = float((ln[1] as PackedFloat32Array)[i])
			row_v = run.call(&"run", row_v)
			if _read(row_v, reads, "keep", 1.0) <= 0.5:
				continue
			var mem: Dictionary = _pick(members, _read(row_v, reads, "pick", _draw(seed, salt, i, 5)))
			var variants: Array = mem["variants"]
			var vi := clampi(int(floor(_read(row_v, reads, "variant", _draw(seed, salt, i, 6)) * variants.size())), 0,
				variants.size() - 1)
			var vk := String(variants[vi])
			var box: AABB = boxes[vk]
			var own := box.size * 100.0
			var sz := _read(row_v, reads, "size", 1.0)
			var w := maxf(_read(row_v, reads, "w", own.x), 0.001) * sz
			var h := maxf(_read(row_v, reads, "h", own.y), 0.001) * sz
			var d := maxf(_read(row_v, reads, "d", own.z), 0.001) * sz
			var yaw := pts.yaw[i] + _read(row_v, reads, "turn", 0.0)
			var at := p + Vector2(_read(row_v, reads, "dx", 0.0), _read(row_v, reads, "dz", 0.0))
			var bottom := pts.base[i] + _read(row_v, reads, "lift", 0.0) + (land.under(at, w, d, yaw) if grounded else 0.0)
			var scale := Vector3(w / maxf(own.x, 0.001), h / maxf(own.y, 0.001), d / maxf(own.z, 0.001))
			var basis := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(scale)
			var centre := box.get_center()
			var foot := basis * Vector3(centre.x, box.position.y, centre.z)
			var origin := Vector3(at.x * 0.01, bottom * 0.01, at.y * 0.01) - foot
			var tint := Color.WHITE
			if not palette.is_empty():
				var pi := clampi(int(floor(_read(row_v, reads, "paint", _draw(seed, salt, i, 7)) * palette.size())), 0,
					palette.size() - 1)
				tint = Color.html(String(palette[pi]))
			var shade := _read(row_v, reads, "shade", 1.0)
			if shade != 1.0:
				tint = Color(clampf(tint.r * shade, 0.0, 1.0), clampf(tint.g * shade, 0.0, 1.0), clampf(tint.b * shade, 0.0, 1.0))
			if not placed.copies.has(vk):
				placed.copies[vk] = InstancedProps.Copies.new()
			var glow := maxf(_read(row_v, reads, "glow", 0.0), 0.0)
			(placed.copies[vk] as InstancedProps.Copies).add(Transform3D(basis, origin), tint, glow, _draw(seed, salt, i, 8),
				maxf(_read(row_v, reads, "lit", 1.0), 0.0))
			placed.glow.append(glow)
			placed.tint.append(tint)
			placed.at.append(at)
			placed.bottom.append(bottom)
			placed.size.append(Vector3(w, h, d))
			placed.yaw.append(yaw)
		total += placed.count()
		out.append(placed)
		by_key[placed.key] = placed
	return out


## Every name a point's law is handed: [constant HANDED], in order, then every name a layout says.
static func _names() -> PackedStringArray:
	var out := PackedStringArray(HANDED.keys())
	for k: Variant in Layouts.REGISTRY:
		for nm: Variant in ((Layouts.REGISTRY[k] as Dictionary)["names"] as Dictionary):
			if not out.has(String(nm)):
				out.append(String(nm))
	return out


static func _terms_of(row: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in row.get("law", []):
		if t is Dictionary:
			out.append([String((t as Dictionary).get("name", "")), String((t as Dictionary).get("formula", ""))])
	return out


static func _named(code: Array, name: String) -> bool:
	for t: Variant in code:
		if String((t as Array)[0]) == name:
			return true
	return false


static func _read(row: PackedFloat64Array, reads: Dictionary, name: String, otherwise: float) -> float:
	var at := int(reads.get(name, -1))
	return float(row[at]) if at >= 0 else otherwise


## The row's members that have boxes: each `{share, variants: [key, ...]}`; one without is said in [param placed].
static func _members(row: Dictionary, boxes: Dictionary, placed: Placed) -> Array:
	var out: Array = []
	for m: Dictionary in row["members"]:
		var keys: Array = []
		for v in clampi(int(m.get("variants", 1)), 1, VARIANTS_MOST):
			var k := variant_key(String(m["thing"]), v, String(row["key"]))
			if boxes.has(k) and (boxes[k] as AABB).size.length() > 0.0:
				keys.append(k)
		if keys.is_empty():
			placed.problems.append("\"%s\" is not built: left out" % String(m["thing"]))
		elif float(m.get("share", 1.0)) > 0.0:
			out.append({"share": float(m.get("share", 1.0)), "variants": keys})
	return out


static func _pick(members: Array, f: float) -> Dictionary:
	var total := 0.0
	for m: Dictionary in members:
		total += float(m["share"])
	var at := clampf(f, 0.0, 0.999999) * total
	for m: Dictionary in members:
		at -= float(m["share"])
		if at < 0.0:
			return m
	return members[members.size() - 1]


## The points row [param row]'s layout makes, each with how high it stands (`base`): those of [Layouts], or on the things a row
## before it stood, or along the streets it cut ([param by_key]).
static func _points(row: Dictionary, by_key: Dictionary, seed: int) -> Layouts.Points:
	var lay: Dictionary = Schema.filled(row["layout"], (Layouts.SHAPES["shapes"] as Dictionary).get(
		String((row["layout"] as Dictionary).get("use", "")), {}) as Dictionary) if row["layout"] is Dictionary else {}
	var use := String(lay.get("use", ""))
	var of: Placed = by_key.get(String(lay.get("of", "")))
	var pts: Layouts.Points
	if use == "on":
		pts = _on(lay, of, seed)
	elif use == "along" and of != null:
		pts = Layouts.Points.new()
		Layouts.along(of.streets, float(lay.get("spacing", 1.0)), float(lay.get("side", 0.0)), pts)
		pts = Layouts.without_holes(pts, lay.get("holes", []) as Array)
	else:
		pts = Layouts.points(lay, seed)
	return pts


## Points on the things row [param of] stood, as [param lay] says (`where`: top, side or foot; `count` each).
static func _on(lay: Dictionary, of: Placed, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	if of == null:
		return out
	var where := String(lay.get("where", "top"))
	var count := Layouts._v2(lay, "count", Vector2.ONE)
	var dice := Roll.rng(seed, "on")
	var lo := Vector2(INF, INF)
	var hi := -lo
	for j in of.count():
		var c := of.at[j]
		var sz := of.size[j]
		var yaw := deg_to_rad(of.yaw[j])
		var many := lerpf(count.x, count.y, dice.randf())
		var n := int(floor(many)) + (1 if dice.randf() < many - floor(many) else 0)
		for _k in n:
			if out.count() >= Layouts.MOST:
				break
			var local := Vector2.ZERO
			var base := of.bottom[j]
			var face := of.yaw[j]
			match where:
				"top":
					local = Vector2((dice.randf() - 0.5) * sz.x * 0.8, (dice.randf() - 0.5) * sz.z * 0.8)
					base += sz.y
				"side":
					var s := dice.randi_range(0, 3)
					var along := (dice.randf() - 0.5) * 0.9
					var half := Vector2(sz.x, sz.z) * 0.5
					local = [Vector2(half.x, along * sz.z), Vector2(along * sz.x, half.y), Vector2(-half.x, along * sz.z),
						Vector2(along * sz.x, -half.y)][s]
					base += dice.randf() * sz.y * 0.95
					face += 90.0 * s
				_:
					var s := dice.randi_range(0, 3)
					var along := (dice.randf() - 0.5)
					var half := Vector2(sz.x, sz.z) * 0.5 + Vector2.ONE * 0.4
					local = [Vector2(half.x, along * sz.z), Vector2(along * sz.x, half.y), Vector2(-half.x, along * sz.z),
						Vector2(along * sz.x, -half.y)][s]
			var p := c + local.rotated(-yaw)
			out.add(p, Vector2.ZERO, face, {"on_h": sz.y, "up": (base - of.bottom[j]) / maxf(sz.y, 0.001)}, base)
			lo = lo.min(p)
			hi = hi.max(p)
	if out.count() > 0:
		out.extent = Rect2(lo, hi - lo)
	return Layouts.without_holes(out, lay.get("holes", []) as Array)


## Warps [param warps] as [Deforms] reads them, every `{"roll": [lo, hi]}` drawn at [param f] (0..1).
static func _drawn_warps(warps: Array, f: float) -> Array:
	var out: Array = []
	for w: Variant in warps:
		out.append(_drawn(w, f))
	return out


static func _drawn(v: Variant, f: float) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.get("roll") is Array and (d["roll"] as Array).size() == 2:
			return lerpf(float((d["roll"] as Array)[0]), float((d["roll"] as Array)[1]), f)
		var out := {}
		for k: Variant in d:
			out[k] = _drawn(d[k], f)
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _drawn(x, f))
	return v


## A draw 0 to 1 for point [param i]'s [param k]th, the same on any machine for the same seed and salt.
static func _draw(seed: int, salt: int, i: int, k: int) -> float:
	var h := _mix(_mix(_mix(seed, salt), i), k)
	return float(h & 0xFFFFFF) / 16777216.0


static func _mix(a: int, b: int) -> int:
	var h := (a * 0x9E3779B1 + b * 0x85EBCA77 + 0x165667B1) & 0xFFFFFFFF
	h = ((h ^ (h >> 15)) * 0x2C1B3C6D) & 0xFFFFFFFF
	h = ((h ^ (h >> 12)) * 0x297A2D39) & 0xFFFFFFFF
	return h ^ (h >> 15)
