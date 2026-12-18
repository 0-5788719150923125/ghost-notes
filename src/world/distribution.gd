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
##   colors   its parts colored apart: a part of its members (the name of a material) -> the set of colors each copy draws that
##            part's from ([ColorSets]); a term `paint_<part>` says which, else a draw of its own; what no set colors takes
##            `palette`
##   shadows  whether its copies cast them; `far` (m) past which they are not drawn; `most` copies at most
##   tiles    the nearest and farthest tiles out its layout is laid over ([Tiles]; a `scatter` or a `fields`), where the world is
##            more than one: a wood from the place's edge to the hills, the hedges of every field
##
## THE WORLD MAY BE MANY TILES (`world.tiles`: how many go out from the middle one to each side). A row laid over them is thinned
## with distance and each copy widened for it, as the tiers say (`thin`, [WorldTiers]), and one that would place more than its
## share is thinned evenly, never cut off part way ([method fitted]). Any layout may reach past the middle tile by its own
## numbers.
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
	## Whether those streets wind ([member Layouts.Points.winding]), and how wide their layout cut them (cm; 0 none).
	var winding := false
	var street_width := 0.0
	## Whether it is laid over the world's tiles, or stands on or along what is: round the place, never part of it.
	var afield := false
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
	"away": "how far it is from the middle of the world (cm)",
	"tile": "how many tiles out from the middle one it is (0 in it)",
	"lane": "how far it is from the edge of the nearest street or lane a row before it cut (cm, below 0 on it; 999 where none is near)",
	"clear": "how far it is from the side of the nearest thing a row before it stood (cm, below 0 inside it; 999 where none is near): `step(1, clear)` in `keep` leaves room round what stands",
}
## How near a lane or a thing is looked for ([constant HANDED] `lane`, `clear`): past it the name is [constant NOT_NEAR] (cm).
const NEAR_MOST := 24.0
const NOT_NEAR := 999.0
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
## ...and where the world is many tiles; and how many points one row's layout may make there before it is thinned.
const MOST_TILED := 60000
const MOST_ALL_TILED := 240000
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
	"colors": {"type": "map", "default": {}, "of": {"type": "key"},
		"blurb": "Its parts colored apart: a part's name -> the set of colors it is drawn from ([ColorSets])."},
	"shadows": {"type": "toggle", "default": true, "blurb": "Whether its copies cast shadows."},
	"windows": {"type": "toggle",
		"blurb": "Whether the Environment's City lights light windows up its walls: towers with none of their own (left out: in a world of one tile, where it is made many times over)."},
	"far": {"type": "meters", "default": 0.0, "blurb": "How far away its copies stop being drawn (m; 0 never)."},
	"most": {"type": "whole", "min": 1, "max": MOST_TILED, "default": MOST, "blurb": "The most copies it places."},
	"tiles": {"type": "list", "of": {"type": "whole", "min": 0, "max": Tiles.MOST}, "default": [],
		"blurb": "The nearest and farthest tiles out a `scatter` or a `fields` is laid over (none: as large as its layout says)."}}}
## A `distributions.json`.
const SCHEMA := {"type": "record", "fields": {
	"distributions": {"type": "list", "required": true, "of": ROW, "blurb": "The rows, in the order they are worked."},
	"colors": ColorSets.BLOCK,
	"world": {"type": "record", "blurb": "How far the world goes ([Tiles]).", "fields": {
		"tiles": {"type": "whole", "min": 0, "max": Tiles.MOST, "default": 0,
			"blurb": "How many tiles go out from the middle one to each side (0: the middle one alone)."},
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}},
	"heard": {"type": "record", "blurb": "What the episode is heard in ([SoundField]).", "fields": {
		"sounds": {"type": "data", "blurb": "A field of sounds' key, or tiers of a field's parts written for it."},
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}},
	"seen": {"type": "record", "blurb": "What the episode is seen through and stands on ([AirField], [Landform]).", "fields": {
		"air": {"type": "data", "blurb": "A field of air's key, or tiers of the elements it gives written for it."},
		"land": {"type": "data", "blurb": "A land field's key, or a land written for it ({shape, height, size, ...})."},
		"sky": {"type": "data", "blurb": "A sky's key, or one written for it ([SkyField]); none: the dark."},
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}}}}


## What is wrong with [param file] (a `distributions.json`, parsed), a line each: its shape, a layout or law that does not read, a
## member not among [param members] (the set's keys; none handed: not checked), a row stood on before it is written.
## [param own] are the author's sets of colors beside the file's ([method ColorSets.of]); null, and a set no one has is no problem
## here: its part keeps the color it was made in ([method work]).
static func problems(file: Variant, members: PackedStringArray = PackedStringArray(), own: Variant = {}) -> PackedStringArray:
	var out := Schema.problems(file, SCHEMA, "distributions")
	if not out.is_empty() or not (file is Dictionary):
		return out
	var seen := {}
	var names := _names()
	var rows: Array = (file as Dictionary)["distributions"]
	if rows.is_empty():
		out.append("distributions: none written")
	out.append_array(ColorSets.problems((file as Dictionary).get("colors")))
	if not out.is_empty():
		return out
	var sets := ColorSets.of((file as Dictionary).get("colors"), own if own is Dictionary else {})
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
		var rings := rings_of(row, Tiles.MOST)
		if not (row.get("tiles", []) as Array).is_empty() and not _follows(row):
			if (row["tiles"] as Array).size() != 2 or rings.x > rings.y:
				out.append("%s.tiles: the nearest and the farthest tiles out, two whole numbers" % at)
			elif not Layouts.TILED.has(String(lay.get("use", ""))):
				out.append("%s.tiles: only %s is laid over tiles; `%s` reaches as far as its own numbers say" % [at,
					" or ".join(PackedStringArray(Layouts.TILED.map(func(k: String) -> String: return "`%s`" % k))), lay.get("use", "")])
			elif rings.y > tiles_of(file):
				out.append("%s.tiles: %d tiles out, and the world has %d (`world.tiles`)" % [at, rings.y, tiles_of(file)])
		var made := Terms.compile(_terms_of(row), names)
		if not bool(made["ok"]):
			out.append("%s.law: %s" % [at, String(made["error"])])
		var colors: Dictionary = row.get("colors", {})
		if colors.size() > TieredProps.PARTS_MOST:
			out.append("%s.colors: at most %d parts colored apart" % [at, TieredProps.PARTS_MOST])
		for part: Variant in colors:
			if own != null and not sets.has(String(colors[part])):
				out.append("%s.colors.%s: \"%s\" is no set of colors (%s)" % [at, part, colors[part],
					", ".join(PackedStringArray(sets.keys()))])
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
		out.append_array(SkyField.problems((looks as Dictionary).get("sky")))
	return out


## [param file]'s rows with every default laid in; [] where it is not a distributions file.
static func rows_of(file: Variant) -> Array:
	if not (file is Dictionary) or not ((file as Dictionary).get("distributions") is Array):
		return []
	return ((Schema.filled(file, SCHEMA) as Dictionary)["distributions"] as Array)


## [param rows] tuned as [param how] says, by their keys ([constant DistributionsCard.ROW]): shown or not, how many of its copies,
## how large, how bright, and its parts' sets of colors - each a hand's, over what the episode wrote. [method work] reads it
## (`tuned`).
static func tuned(rows: Array, how: Dictionary) -> Array:
	var out: Array = []
	for row: Dictionary in rows:
		var t: Variant = how.get(String(row["key"]))
		if not (t is Dictionary) or (t as Dictionary).is_empty():
			out.append(row)
			continue
		var now := row.duplicate()
		now["tuned"] = t
		if (t as Dictionary).get("colors") is Dictionary:
			now["colors"] = (row.get("colors", {}) as Dictionary).merged(t["colors"], true)
		out.append(now)
	return out


## How many tiles go out from the middle one to each side in [param file]'s world (0: the middle one alone).
static func tiles_of(file: Variant) -> int:
	var w: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	return clampi(int((w as Dictionary).get("tiles", 0)), 0, Tiles.MOST) if w is Dictionary else 0


## The nearest and farthest tiles out row [param row] is laid over, no farther than [param most]; [constant Layouts.NOT_TILED]
## for one that is not, and for one that stands on or along another row: it goes as far as that does.
static func rings_of(row: Dictionary, most: int) -> Vector2i:
	var t: Array = row.get("tiles", [])
	if t.size() != 2 or most <= 0 or _follows(row):
		return Layouts.NOT_TILED
	return Vector2i(mini(int(t[0]), most), mini(int(t[1]), most))


static func _follows(row: Dictionary) -> bool:
	return not String((row["layout"] as Dictionary).get("of", "")).is_empty() if row.get("layout") is Dictionary else false


## The share of its points a row laid over [param rings] with layout [param lay] keeps, thinned by [param thin], so that it makes
## no more than [param most].
static func fitted(lay: Dictionary, rings: Vector2i, thin: Array, most: int) -> float:
	if rings == Layouts.NOT_TILED:
		return 1.0
	var each := float(lay.get("spacing", 1.0))
	var n := Tiles.count(rings.x, rings.y, each, thin)
	if String(lay.get("use", "")) == "fields":
		# about two sides a field, each a field across
		var across := Tiles.reach(rings.y) * 2.0
		var field := float(lay.get("field", 40.0))
		n = 0.0
		for r in range(rings.x, rings.y + 1):
			n += pow(Tiles.ACROSS, 2.0) * (1.0 if r == 0 else 8.0 * r) / (field * field) * 2.0 * field / each \
				* Tiles.kept(float(r), thin)
		n = minf(n, across * across / (field * field) * 2.0 * field / each)
	return clampf(float(most) / maxf(n, 1.0), 0.0005, 1.0)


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
## stands where the land is lowest under it. [param sets] are the sets of colors in force ([method ColorSets.of]). In a world
## [param tiles] out (0: the middle alone), the rows laid over tiles are thinned as [param thin] says ([method Tiles.kept]).
static func work(rows: Array, boxes: Dictionary, seed: int, land: Landform = null, tiles := 0, thin: Array = [],
		sets: Dictionary = {}) -> Array[Placed]:
	var out: Array[Placed] = []
	var by_key := {}
	var total := 0
	var names := _names()
	var own_seed := float(_mix(seed, 0) % 1000)
	var all := MOST_ALL_TILED if tiles > 0 else MOST_ALL
	var lanes: Layouts.Buckets = null      # the streets and what stands so far, filled where a law asks how near they are
	var things: Layouts.Buckets = null
	var sides: Array[Vector3] = []         # ...each thing's half width, half depth and turn, as `things` numbers them
	var widths: Array[float] = []
	for row: Dictionary in rows:
		var placed := Placed.new()
		placed.key = String(row["key"])
		var salt := placed.key.hash()
		var rings := rings_of(row, tiles)
		var host: Placed = by_key.get(String((row["layout"] as Dictionary).get("of", ""))) if row["layout"] is Dictionary \
			else null
		placed.afield = rings != Layouts.NOT_TILED or host != null and host.afield
		var most := mini(int(row.get("most", MOST)), all - total)
		var lay_of: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
		var share := fitted(lay_of, rings, thin, maxi(most, 1))
		# (a patchwork of fields is the episode's, the same for every row and for the ground's paint)
		var pts := _points(row, by_key, seed if String(lay_of.get("use", "")) == "fields" else _mix(seed, salt), rings, thin,
			share)
		placed.streets = pts.streets
		placed.winding = pts.winding
		placed.street_width = float(lay_of.get("width", lay_of.get("street", lay_of.get("road", 0.0)))) \
			if not pts.streets.is_empty() else 0.0
		var around := String(lay_of.get("use", "")) == "on" and String(lay_of.get("where", "")) == "round"
		var grounded := land != null and (String(lay_of.get("use", "")) != "on" or around)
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
		var tune: Dictionary = row.get("tuned", {})
		var many := float(tune.get("many", 1.0)) if bool(tune.get("shown", true)) else 0.0
		var larger := float(tune.get("size", 1.0))
		var brighter := float(tune.get("glow", 1.0))
		var palette: Array = row.get("palette", [])
		var apart: Array[Array] = []           # each part colored apart: its name, its set, its term, its draws' salt
		for part: Variant in row.get("colors", {}):
			var cs: ColorSets.ColorSet = sets.get(String((row["colors"] as Dictionary)[part]))
			if cs != null:
				var term := "paint_" + String(part).to_snake_case()
				apart.append([String(part), cs, slots.find(term), String(part).hash()])
		var asks_lane := _asks(row, "lane")
		var asks_clear := _asks(row, "clear")
		if asks_lane and lanes == null:
			lanes = Layouts.Buckets.new(NEAR_MOST * 0.5)
			for p in out:
				_lanes_in(p, lanes, widths)
		if asks_clear and things == null:
			things = Layouts.Buckets.new(NEAR_MOST * 0.5)
			for p in out:
				_things_in(p, things, sides)
		var ext := pts.extent
		var half := ext.size * 0.5
		var mid := ext.get_center()
		var reach := maxf(half.length(), 0.001)
		var lay_names: Array = []
		for k: Variant in pts.names:
			lay_names.append([slots.find(String(k)), pts.names[k]])
		var n := pts.count()
		var stepped := pts.names.has("step")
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
			row_v[19] = p.length()
			row_v[20] = Tiles.ring(p)
			row_v[21] = _lane_near(p, lanes, widths) if asks_lane else NOT_NEAR
			row_v[22] = _thing_near(p, things, sides) if asks_clear else NOT_NEAR
			for ln: Array in lay_names:
				if int(ln[0]) >= 0:
					row_v[int(ln[0])] = float((ln[1] as PackedFloat32Array)[i])
			row_v = run.call(&"run", row_v)
			if _read(row_v, reads, "keep", 1.0) <= 0.5 or many < 1.0 and _draw(seed, salt, i, 9) >= many:
				continue
			var mem: Dictionary = _pick(members, _read(row_v, reads, "pick", _draw(seed, salt, i, 5)))
			var variants: Array = mem["variants"]
			var vi := clampi(int(floor(_read(row_v, reads, "variant", _draw(seed, salt, i, 6)) * variants.size())), 0,
				variants.size() - 1)
			var vk := String(variants[vi])
			var box: AABB = boxes[vk]
			var own := box.size * 100.0
			var sz := _read(row_v, reads, "size", 1.0) * larger
			# far off it stands for the ones left out round it: as much wider as covers their ground, a little taller
			var bulk := pts.bulk[i] if i < pts.bulk.size() else 1.0
			var w := maxf(_read(row_v, reads, "w", own.x), 0.001) * sz * bulk
			var h := maxf(_read(row_v, reads, "h", own.y), 0.001) * sz * pow(bulk, BULK_TALL)
			var d := maxf(_read(row_v, reads, "d", own.z), 0.001) * sz * (bulk if not stepped else 1.0)
			var yaw := pts.yaw[i] + _read(row_v, reads, "turn", 0.0)
			var at := p + Vector2(_read(row_v, reads, "dx", 0.0), _read(row_v, reads, "dz", 0.0))
			var bottom := (pts.base[i] if not (around and grounded) else 0.0) + _read(row_v, reads, "lift", 0.0) \
				+ (land.under(at, w, d, yaw) if grounded else 0.0)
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
			var glow := maxf(_read(row_v, reads, "glow", 0.0), 0.0) * brighter
			(placed.copies[vk] as InstancedProps.Copies).add(Transform3D(basis, origin), tint, glow, _draw(seed, salt, i, 8),
				maxf(_read(row_v, reads, "lit", 1.0), 0.0) * brighter)
			for a in apart:
				var ps := _mix(salt, int(a[3]))
				var at_of := row_v[int(a[2])] if int(a[2]) >= 0 else _draw(seed, ps, i, 0)
				var c: Color = (a[1] as ColorSets.ColorSet).drawn(at_of, _draw(seed, ps, i, 1), _draw(seed, ps, i, 2),
					_draw(seed, ps, i, 3))
				if shade != 1.0:
					c = Color(clampf(c.r * shade, 0.0, 1.0), clampf(c.g * shade, 0.0, 1.0), clampf(c.b * shade, 0.0, 1.0))
				(placed.copies[vk] as InstancedProps.Copies).paint(String(a[0]), c)
			placed.glow.append(glow)
			placed.tint.append(tint)
			placed.at.append(at)
			placed.bottom.append(bottom)
			placed.size.append(Vector3(w, h, d))
			placed.yaw.append(yaw)
		total += placed.count()
		out.append(placed)
		by_key[placed.key] = placed
		if lanes != null:
			_lanes_in(placed, lanes, widths)
		if things != null:
			_things_in(placed, things, sides)
	return out


## How much taller a copy standing for others is, as a power of how much wider.
const BULK_TALL := 0.35
## A thing wider than this (cm) is what a place stands on, never what stands in it ([method _things_in]).
const THING_WIDEST := 120.0


## Whether the law of [param row] reads the name [param name].
static func _asks(row: Dictionary, name: String) -> bool:
	var word := RegEx.create_from_string("\\b%s\\b" % name)
	for t: Variant in row.get("law", []):
		if t is Dictionary and word.search(String((t as Dictionary).get("formula", ""))) != null:
			return true
	return false


## The streets [param p] cut, put in [param lanes] a point every two centimeters, each numbered by its width in [param widths].
static func _lanes_in(p: Placed, lanes: Layouts.Buckets, widths: Array[float]) -> void:
	if p.streets.is_empty():
		return
	widths.append(p.street_width)
	for k in p.streets.size() / 2:
		var a := p.streets[k * 2]
		var b := p.streets[k * 2 + 1]
		var n := maxi(1, ceili(a.distance_to(b) * 0.5))
		for i in n:
			# (each stretch is kept by its middle, with where it begins: the rest of it is as far the other way)
			lanes.put(a.lerp(b, (float(i) + 0.5) / float(n)), widths.size() - 1, a.lerp(b, float(i) / float(n)))


## What [param p] stood, put in [param things], each numbered by its half width, half depth and turn in [param sides].
static func _things_in(p: Placed, things: Layouts.Buckets, sides: Array[Vector3]) -> void:
	for j in p.count():
		var sz := p.size[j]
		if maxf(sz.x, sz.z) > THING_WIDEST:
			continue
		sides.append(Vector3(sz.x * 0.5, sz.z * 0.5, deg_to_rad(p.yaw[j])))
		# (a long thing is kept by more than its middle, so it is found from beside its ends)
		var along := Vector2(sz.x, 0.0).rotated(-sides[sides.size() - 1].z) if sz.x >= sz.z \
			else Vector2(0.0, sz.z).rotated(-sides[sides.size() - 1].z)
		var n := maxi(1, ceili(along.length() / NEAR_MOST))
		for k in n:
			things.put(p.at[j] + along * ((float(k) + 0.5) / float(n) - 0.5), sides.size() - 1, p.at[j])


static func _lane_near(p: Vector2, lanes: Layouts.Buckets, widths: Array[float]) -> float:
	var best := NOT_NEAR
	for e: Array in lanes.about(p, NEAR_MOST):
		var mid: Vector2 = e[0]
		var from: Vector2 = e[2]
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, from, mid * 2.0 - from).distance_to(p) - widths[int(e[1])]
			* 0.5)
	return best


static func _thing_near(p: Vector2, things: Layouts.Buckets, sides: Array[Vector3]) -> float:
	var best := NOT_NEAR
	for e: Array in things.about(p, NEAR_MOST):
		var s := sides[int(e[1])]
		var q := (p - (e[2] as Vector2)).rotated(s.z).abs() - Vector2(s.x, s.y)
		best = minf(best, maxf(q.x, q.y) if q.x <= 0.0 and q.y <= 0.0 else q.max(Vector2.ZERO).length())
	return best


## Every name a point's law is handed: [constant HANDED], in order, then every name a layout says.
static func _names() -> PackedStringArray:
	var out := PackedStringArray(HANDED.keys())
	for k: Variant in Layouts.REGISTRY:
		for nm: Variant in ((Layouts.REGISTRY[k] as Dictionary)["names"] as Dictionary):
			if not out.has(String(nm)):
				out.append(String(nm))
	return out


## Row [param row]'s law as [Terms] takes it: `[name, formula]` each. A term its author named as a constant is named (`e`, how far
## out on an ellipse) is that term in every formula of the law, never the constant.
static func _terms_of(row: Dictionary) -> Array:
	var out: Array = []
	var own := {}
	for t: Variant in row.get("law", []):
		if t is Dictionary:
			var nm := String((t as Dictionary).get("name", ""))
			if Formula.CONSTANTS.has(nm):
				own[nm] = RegEx.create_from_string("\\b%s\\b" % nm)
			out.append([nm, String((t as Dictionary).get("formula", ""))])
	for nm: String in own:
		for t: Array in out:
			t[0] = OWN_TERM % nm if t[0] == nm else t[0]
			t[1] = (own[nm] as RegEx).sub(String(t[1]), OWN_TERM % nm, true)
	return out


const OWN_TERM := "own_%s"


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
static func _points(row: Dictionary, by_key: Dictionary, seed: int, rings := Layouts.NOT_TILED, thin: Array = [],
		share := 1.0) -> Layouts.Points:
	var lay: Dictionary = Schema.filled(row["layout"], (Layouts.SHAPES["shapes"] as Dictionary).get(
		String((row["layout"] as Dictionary).get("use", "")), {}) as Dictionary) if row["layout"] is Dictionary else {}
	var use := String(lay.get("use", ""))
	var of: Placed = by_key.get(String(lay.get("of", "")))
	var pts: Layouts.Points
	if use == "on":
		pts = _on(lay, of, seed)
	elif use == "along" and of != null:
		pts = Layouts.Points.new()
		if of.winding or String(lay.get("at", "steps")) != "steps":
			Layouts.along_winding(of.streets, lay, pts)
		else:
			Layouts.along(of.streets, float(lay.get("spacing", 1.0)), float(lay.get("side", 0.0)), pts)
		pts = Layouts.without_holes(pts, lay.get("holes", []) as Array)
	else:
		pts = Layouts.points(lay, seed, rings, thin, share)
	return pts


## Points on the things row [param of] stood, as [param lay] says (`where`: top, side or foot; `count` each).
static func _on(lay: Dictionary, of: Placed, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	if of == null:
		return out
	var where := String(lay.get("where", "top"))
	if where == "round" or where == "rim":
		return Layouts.without_holes(_round(lay, of, seed), lay.get("holes", []) as Array)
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


## Points all round the things row [param of] stood, as [param lay] says: on the ground `out` from their sides (`round`), or round
## the edge of their tops (`rim`), each facing along its side in whole steps, `gate` of the side a thing faces left open.
static func _round(lay: Dictionary, of: Placed, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	var rim := String(lay.get("where", "")) == "rim"
	var chance := Layouts._v2(lay, "count", Vector2.ONE)
	var spacing := maxf(float(lay.get("spacing", 1.0)), 0.05)
	var off := minf(float(lay.get("out", 1.0)), 0.0) if rim else float(lay.get("out", 1.0))
	var gate := float(lay.get("gate", 0.0)) if not rim else 0.0
	var dice := Roll.rng(seed, "round")
	for j in of.count():
		var own := dice.randf()
		if dice.randf() > lerpf(chance.x, chance.y, dice.randf()):
			continue
		var half := (Vector2(of.size[j].x, of.size[j].z) * 0.5 + Vector2.ONE * off).max(Vector2(0.05, 0.05))
		var yaw := deg_to_rad(of.yaw[j])
		var corners := [Vector2(-half.x, half.y), Vector2(half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y)]
		for s in 4:
			var a: Vector2 = corners[s]
			var b: Vector2 = corners[(s + 1) % 4]
			var length := a.distance_to(b)
			var n := maxi(1, roundi(length / spacing))
			for k in n:
				if out.count() >= Layouts.MOST:
					return out
				var f := (float(k) + 0.5) / float(n)
				# (the side it faces is the first: +z, its way in there)
				if s == 0 and absf(f - 0.5) < gate * 0.5:
					continue
				var local := a.lerp(b, f)
				var way := (b - a).rotated(-yaw)
				var p := of.at[j] + local.rotated(-yaw)
				out.add(p, Vector2.ZERO, rad_to_deg(atan2(way.x, way.y)), {"on_h": of.size[j].y, "up": 1.0 if rim else 0.0,
					"step": length / n, "on_own": own}, of.bottom[j] + (of.size[j].y if rim else 0.0))
				out.extent = (out.extent if out.extent.has_area()
					else Rect2(p - Vector2.ONE * 0.01, Vector2.ONE * 0.02)).expand(p)
	return out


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
