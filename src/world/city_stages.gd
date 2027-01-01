extends RefCounted
class_name CityStages

## CityStages - a city's distributions built as a chain of stages ([KeptStages]), each kept on the disk: one opened again
## unchanged is read, and a row changed builds that row and what reads it. [method DistributedPart.built] asks it.
##
## The stages of one world (of the two, where another is seen through a ribbon's back), by name:
##   member:ROW#THING#N    a member's variant: its meshes and its size. Reads its make, warps, massing and number alone.
##   flat:ROW, reach       the city's own rows worked on level ground, and how far they reach: only where the land asks it.
##   land, far, crags the land and the ribbon; the land's mountains; its cliffs. The land is keyed by how far the city reaches,
##   never by
##                         the rows that told it: a row changed leaves the land as long as the city ends where it did.
##   row:ROW where a row's copies stand: its members, the land, and the rows it reads ([method Distribution.reads_of]). drawn:ROW
##   its nodes. nestled the copies of every row that is so, grown round each other ([Nestled]). ground what lies under all of it:
##   lanes worn, roads, water, what grows on it, the ribbon's hull. seen what is worked from where everything stands: boxes, glow,
##   skyline, streets, how many.
## The show's clock ([ShowState]), the air and the sky are worked each time: quicker than opened.
##
## A FUNCTION CHANGED REMAKES THE KINDS OF STAGE THAT CAN COME TO IT ([constant BEGINS]), and what reads them: how copies are
## drawn leaves the land, the cliffs, the props and where everything stands as they were, and what no stage calls leaves all of
## it. Which it was, the log says as the city stands ([method why]).
##
## HOW MANY COPIES THERE IS ROOM FOR is the one thing a row reads of every row before it. It is taken for its own `most` and
## checked after ([method _crowded]); a city so full that it is not is worked again with each row reading all before it.
##
## Test: tests/world/city_stages_unit.gd.

const DIR := "user://cache/cities"
## Room for a dozen of the largest city, about 300 MB each: every change to the code that builds one keeps another whole.
const MOST_BYTES := 4 * 1024 * 1024 * 1024
## The scripts its code is looked for in ([CodeStamp]): the makers are looked down through, what is beside them left out.
const FROM := "res://src/world/city_stages.gd"
const MAKERS := ["DistributedPart", "Distribution", "InstancedProps", "TieredProps", "WorldTiers", "Props", "PropBuilds",
	"PropMakes", "PropPart", "CutSolid", "FaceWords", "Motions", "MeshFaces", "MadeOf", "ScenePack", "SlabGround", "Movers",
		"Bridging", "LevelGround", "Kerbside", "Gathered", "Crags", "WallSpots", "HungCloth", "LineNet", "HungLines", "Grades",
			"Traffic",
			"MadeFigure", "WaysDrawn",
			"Squares", "Approaches",
		"Rides", "FormsDrawn", "RowLights", "RowMirrors", "Bubbled", "Ebb", "Wanders", "Passes", "LivingFigures", "Cycled",
	"RoadStrips", "Heaps", "Nestled", "Poured", "PouredBake", "Undergrowth", "GroundEyes", "Skyline", "AxisSuns", "CityLights",
		"SkyField",
		"SkyLook", "AirField", "Routines", "Earshot", "Cameras"]
const BESIDE := ["Rules", "Library", "ThingLibrary", "OrnamentLibrary", "Files", "FileWatch", "Workers", "Settings", "KeptStages",
	"CodeStamp", "SunAir", "Cloudscape", "PlacedRows", "LivingRows", "DistributionsCard", "RoutinesCard", "CrowdCard", "Format",
		"FormatPart", "ShowFeed", "Episode", "EpisodePlan"]

## A KIND OF STAGE IS KEYED BY THE CODE ITS MAKING CAN COME TO ([CodeReach]): each kind (the first word of what it is made from)
## -> the functions here it begins at, its maker first; `_ready_made` where it reads what a world holds worked out before any
## stage. A maker is a function with a name of its own, never one written where it is handed over.
const BEGINS := {
	"member": ["_member"], "pour": ["_pour"], "clear": ["_clear"], "reach": ["_reach"], "land": ["_land", "_ready_made"],
		"far": ["_far"],
	"crags": ["_crags", "_ready_made"], "forms": ["_forms", "_ready_made"], "row": ["_place", "_ready_made"],
	"traffic": ["_traffic", "_ready_made"], "drawn": ["_drawn", "_ready_made"], "ground": ["_ground", "_ready_made"],
	"nestled": ["_nestled"], "drawn_nestled": ["_drawn_nestled", "_ready_made"],
	"shade": ["_shade"], "seen": ["_seen", "_ready_made"]}
## Beside what is kept, which code it was made by ([method CodeStamp.parts]), to say what changed.
const MADE_BY := "made_by"

## How far into a ribbon's ground what stands on it may reach, as a share of how thick it is.
const FOOT_IN := 0.6

## The most workers a city is built by (0: as many as there is room for).
static var threads := 0
## What stands for the code in every key ("" the code itself): a test's, whose scripts may be saved while it runs.
static var code_said := ""
static var _codes := _stamps()         # kind of stage -> its own code's stamp


## The stamp of each kind of stage ([constant BEGINS]); all of them read what is kept by [method store].
static func _stamps() -> Dictionary[String, CodeStamp]:
	var out: Dictionary[String, CodeStamp] = {}
	for kind: String in BEGINS:
		var roots: Array = [["CityStages", "store"]]
		for at: String in BEGINS[kind]:
			roots.append(["CityStages", at])
		out[kind] = CodeStamp.new(FROM, MAKERS, BESIDE, roots)
	return out


## The stamp of the stages of [param kind].
static func code_of(kind: String) -> CodeStamp:
	return _codes[kind]


## What a stage is made from ([param from], its kind first) with the code that makes its kind.
static func _by_code(from: Array) -> Array:
	if not code_said.is_empty():
		return from
	var code := _codes[String(from[0])].now()
	return from + [code if not code.is_empty() else KeptStages.UNSURE]


## The code this process runs taken note of, once its scripts are loaded, so that what is saved in the tree after leaves what it
## keeps its own ([CodeStamp]). A worker's.
static func hold() -> void:
	for kind: String in _codes:
		_codes[kind].now()


## The kind of the stage of a graph named [param name].
static func kind_of(name: String) -> String:
	var kind := name.trim_prefix("through/").get_slice(":", 0)
	return "row" if kind == "flat" else kind


## Why the stages [param g] made were made and not opened: the code of theirs that is not what those kept were made by, or what
## they are made from. "" where none was.
static func why(g: KeptStages) -> String:
	var kinds := {}
	for name in g.made:
		kinds[kind_of(name)] = true
	kinds.erase("traffic")               # (made each time)
	if kinds.is_empty() or not code_said.is_empty():
		return ""
	var was: Variant = bytes_to_var(FileAccess.get_file_as_bytes(g.folder().path_join(MADE_BY))) \
		if FileAccess.file_exists(g.folder().path_join(MADE_BY)) else null
	if not was is Dictionary:
		return "nothing is kept of the code before"
	var unsure := kinds.keys().filter(func(k: String) -> bool: return _codes[k].now().is_empty())
	if not unsure.is_empty():
		return "a file they are made by changed under the app, so nothing kept is trusted: %s" % ", ".join(unsure)
	var changed := {}
	for kind: String in kinds:
		var parts := _codes[kind].parts()
		for part: String in parts:
			if (was as Dictionary).get(part) != parts[part]:
				changed[part] = true
	var names := changed.keys()
	return "what they are made from changed, no code did" if names.is_empty() else "changed code: %s%s" % [
		", ".join(names.slice(0, 6)), " and %d more" % (names.size() - 6) if names.size() > 6 else ""]


## What [param g] made kept ([method KeptStages.keep]), with the code it was made by. A worker's.
static func keep(g: KeptStages) -> int:
	var out := g.keep()
	if code_said.is_empty() and (out > 0 or not FileAccess.file_exists(g.folder().path_join(MADE_BY))):
		var parts := {}
		for kind: String in _codes:
			if not _codes[kind].now().is_empty():
				parts.merge(_codes[kind].parts())
		Files.write_bytes(g.folder().path_join(MADE_BY), var_to_bytes(parts))
	return out


## One world being built: what [method DistributedPart.built] was handed, and what is worked from it before any stage.
class World:
	var at := ""                         # before the name of each of its stages
	var file: Variant = null
	var seed := 0
	var role := ""
	var problems := PackedStringArray()
	var notes := PackedStringArray()
	var courses: Array[Courses.Line] = []
	var sets := {}
	var rows: Array = []
	var land_spec := {}
	var tiles := 0
	var tiers := {}
	var thin: Array = []
	var forms: Array[RoundForm] = []
	var ribbon: Ribbon = null            # (as written: the land's stage has the one things are hung on)
	var variants := {}
	var members := {}                    # a variant's key -> what its stage is made from: {thing, materials, variant, safe}
	var sky := {}
	## What every row reads beside itself.
	var rows_read: Array = []
	var tight := false

	func strip() -> Rect2:
		return ribbon.strip() if ribbon != null else Rect2()

	func water() -> Variant:
		return (land_spec.get("water") as Dictionary)["level"] if land_spec.get("water") is Dictionary else null


## The worlds [param said] (each `{at, file, seed, through}`) built of [param makes]: each as [method DistributedPart.built]
## answers, by its `at`. `graph` is the [KeptStages] they were built by, to keep them with ([method KeptStages.keep]) once they
## are shown. A worker's.
static func built(said: Array, adds: Array, makes: Dictionary, role: String, tiers_key: String, own_sets: Dictionary,
		how: Dictionary, routines: Dictionary) -> Dictionary:
	MadeOf.begin()
	var worlds: Array[World] = []
	for s: Dictionary in said:
		worlds.append(_world(s, adds, makes, role, tiers_key, own_sets, how, routines if not s["through"] else {}))
	var g := _run(worlds)
	var full := worlds.filter(func(w: World) -> bool: return (g["got"] as Dictionary).has(w.at + "seen") and _crowded(w, g["got"]))
	if not full.is_empty():
		_let_go(g["got"])
		for w: World in full:
			w.tight = true
		g = _run(worlds)
	var out := {}
	for w in worlds:
		out[w.at] = _stood(w, g["got"]) if not (g["got"] as Dictionary).is_empty() else {}
	MadeOf.end()
	out["why"] = why(g["graph"])
	(g["graph"] as KeptStages).forget()
	out["graph"] = g["graph"]
	return out


static func store() -> KeptStages:
	var g := KeptStages.new(DIR, code_said if not code_said.is_empty() else "by kind")
	g.most = MOST_BYTES
	# (with no display, the engine's stand-in for a rendering server loses count of what two threads make at once)
	g.threads = threads if not DisplayServer.get_name() == "headless" else 1
	g.told = _told
	g.made_again = func(d: Variant) -> Variant: return ScenePack.made_of(d) if d is Dictionary else null
	return g


# What a stage made, told before anyone has it: its large numbers taken as they are, and what no maker told read back when it
# is kept ([method ScenePack.read_back]).
static func _told(v: Variant) -> Array:
	var pack := ScenePack.of(v)
	return [null, func() -> Variant:
		if pack.read_back():
			return pack.data()
		if not pack.wrong.is_empty():
			print("ghost: part of a city is not kept: it holds %s" % pack.wrong)
		return null]


static func _run(worlds: Array[World]) -> Dictionary:
	var g := store()
	# (what the opened ones are made of is then held by nobody: of a whole city it is gigabytes)
	var let := [0]
	g.only_opens = func() -> void:
		let[0] += 1
		MadeOf.end()
	var first: Array = []
	for w in worlds:
		for vk: String in w.members:
			g.add("%smember:%s" % [w.at, vk], _by_code(["member", vk, w.seed, w.members[vk]]), [], _member.bind(w, vk))
		if not w.land_spec.is_empty() and float(w.land_spec.get("flat", 0.0)) <= 0.0 and w.ribbon == null:
			# (the city is what its own layouts stood: a wood over every tile is not where it ends)
			var own := w.rows.filter(func(r: Dictionary) -> bool: return (r.get("tiles", []) as Array).is_empty())
			_rows(g, w, "flat:", own, false)
			g.add(w.at + "reach", _by_code(["reach"]), own.map(func(r: Dictionary) -> String: return w.at + "flat:" + String(r["key"])),
				_reach.bind(w, own))
			first.append(w.at + "reach")
	var reach: Dictionary = g.run(first) if not first.is_empty() else {}
	var wanted: Array = []
	if reach.size() == first.size():
		for w in worlds:
			wanted.append_array(_plan(g, w, float(reach.get(w.at + "reach", 100.0))))
	var got: Dictionary = g.run(wanted) if not wanted.is_empty() else {}
	for _i in int(let[0]):
		MadeOf.begin()
	g.only_opens = Callable()
	return {"graph": g, "got": got}


# The stages after how far the city reaches is known: the names of those a city is stood from.
static func _plan(g: KeptStages, w: World, reach: float) -> Array:
	var world: Variant = (w.file as Dictionary).get("world") if w.file is Dictionary else null
	var band: Variant = (world as Dictionary).get("ribbon") if w.ribbon != null else null
	var paved: Variant = (w.file as Dictionary).get("roads") if w.file is Dictionary else null
	var courses: Variant = (w.file as Dictionary).get("courses") if w.file is Dictionary else null
	g.add(w.at + "land", _by_code(["land", w.land_spec, w.seed, reach, w.tiles, courses, band, paved, _grown_rows(w, paved)]), [],
		_land.bind(w, band, reach, paved))
	g.add(w.at + "far", _by_code(["far"]), [w.at + "land"], _far.bind(w))
	g.add(w.at + "crags", _by_code(["crags", courses]), [w.at + "land"], _crags.bind(w))
	if not w.forms.is_empty():
		g.add(w.at + "forms", _by_code(["forms", (world as Dictionary)["forms"], w.seed]), [],
			_forms.bind(w))
	_rows(g, w, "row:", w.rows, true)
	# (every row going about the streets worked together, so one row's walkers mind another's cars: made again each time, a
	# picture and the lines into it being quicker to work than to open)
	var moving := w.rows.filter(func(r: Dictionary) -> bool: return r.get("moves") is Dictionary)
	var reads: Array = [w.at + "land"]
	for r: Dictionary in moving:
		reads.append(w.at + "row:" + String(r["key"]))
		reads.append_array(_members_of(w, r))
		for c: Dictionary in _crossings(w, r):
			if not reads.has(w.at + "row:" + String(c["key"])):
				reads.append(w.at + "row:" + String(c["key"]))
	g.add(w.at + "traffic", _by_code(["traffic", w.seed, moving]), reads, _traffic.bind(w, moving), false)
	var nestled: Array = []
	for r: Dictionary in w.rows if w.ribbon == null else []:
		if Nestled.is_one(r) and not Poured.is_one(r) and not r.get("moves") is Dictionary:
			nestled.append(r)
	if not nestled.is_empty():
		var stays := _stays(w, nestled)
		var needs: Array = [w.at + "land"]
		for r: Dictionary in nestled + stays:
			for one: String in [w.at + "row:" + String(r["key"])] + _members_of(w, r):
				if not needs.has(one):
					needs.append(one)
		g.add(w.at + "nestled", _by_code(["nestled"]), needs, _nestled.bind(w, nestled, stays))
	var all: Array = [w.at + "land"]
	var out: Array = [w.at + "land", w.at + "far", w.at + "ground", w.at + "seen"]
	if not w.forms.is_empty():
		out.append(w.at + "forms")
	for i in w.rows.size():
		var row: Dictionary = w.rows[i]
		var key := String(row["key"])
		all.append(w.at + "row:" + key)
		out.append(w.at + "drawn:" + key)
		if row.get("acts") is Dictionary or row.get("cycle") is Dictionary:
			out.append(w.at + "row:" + key)
		if row.get("cycle") is Dictionary:
			out.append_array(_members_of(w, row))
		if Poured.is_one(row):
			var stands := _stood_on(w, key)
			var needs := [w.at + "row:" + key] + _members_of(w, row)
			for r: Dictionary in stands:
				needs.append(w.at + "row:" + String(r["key"]))
				for one: String in _members_of(w, r):
					if not needs.has(one):
						needs.append(one)
			g.add(w.at + "clear:" + key, _by_code(["clear", Poured.piece(row)]), needs, _clear.bind(w, row, stands))
		var acts := LivingFigures.digest_of(DataPath.record(row.get("acts")))
		var by := _by_code(["drawn", w.tiers, w.tiles, w.seed, row, acts])
		var maker := _drawn.bind(w, row)
		if nestled.has(row):
			by = _by_code(["drawn_nestled", w.tiers, w.tiles, w.seed, row, acts])
			maker = _drawn_nestled.bind(w, row)
		g.add(w.at + "drawn:" + key,
			by,
			[w.at + "row:" + key, w.at + "land"] + ([w.at + "traffic"] if row.get("moves") is Dictionary else [])
			+ ([w.at + "pour:" + key, w.at + "clear:" + key] if Poured.is_one(row) else [])
			+ ([w.at + "nestled"] if nestled.has(row) else [])
			+ _members_of(w, row) + _crossings(w, row).map(func(r: Dictionary) -> String: return w.at + "row:" + String(r["key"])),
				maker)
	g.add(w.at + "ground", _by_code(["ground", w.sky, paved, w.seed, courses]), all + [w.at + "crags"], _ground.bind(w, paved))
	if w.ribbon == null and not w.land_spec.is_empty():
		g.add(w.at + "shade", _by_code(["shade", FarShade.PX]), all, _shade.bind(w))
		out.append(w.at + "shade")
	g.add(w.at + "seen", _by_code(["seen", "stands", world, w.tiles, DistributedPart.look_of(w.file)]), all, _seen.bind(w))
	return out


# A stage for each of rows [param rows], named [param as_named] and its key, on the land or (not [param on_land]) level.
static func _rows(g: KeptStages, w: World, as_named: String, rows: Array, on_land: bool) -> void:
	var before := PackedStringArray()
	for row: Dictionary in rows:
		var key := String(row["key"])
		var reads := before.duplicate() if w.tight else Distribution.reads_of(row, before, rows)
		var needs: Array = [w.at + "land"] if on_land else []
		needs.append_array(_members_of(w, row))
		for k in reads:
			needs.append(w.at + as_named + k)
		if Poured.is_one(row) and on_land:
			g.add(w.at + "pour:" + key, _by_code(["pour", w.seed, Poured.pour_from(row)]), _members_of(w, row),
				_pour.bind(w, row))
			needs.append(w.at + "pour:" + key)
		# (how it nestles is worked from where it stands, and moves nothing else)
		var laid := row.duplicate()
		laid.erase("nestled")
		g.add(w.at + as_named + key, _by_code(["row", laid, w.seed, on_land, w.rows_read,
			Poured.views_from(w.file) if Poured.is_one(row) else null]), needs,
			_place.bind(w, as_named, row, reads,
			on_land))
		before.append(key)


# The rows whose streets the land is cut to: grids, and grown cities where their roads are paved.
static func _grown_rows(w: World, paved: Variant) -> Array:
	var out: Array = []
	for r: Dictionary in w.rows:
		var use := String((r["layout"] as Dictionary).get("use", "")) if r["layout"] is Dictionary else ""
		if Layouts.STRAIGHT.has(use) or use == "grown" and paved is Dictionary:
			out.append(r)
	return out


# The rows whose bridges what goes about by row [param row] goes over: none for one that stands.
static func _crossings(w: World, row: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in w.rows if row.get("moves") is Dictionary else []:
		if r["layout"] is Dictionary and String((r["layout"] as Dictionary).get("use", "")) == "crossing":
			out.append(r)
	return out


static func _bores(v: Dictionary, w: World) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	out.assign(v[w.at + "land"]["bores"] as Array)
	return out


static func _members_of(w: World, row: Dictionary) -> Array:
	var out: Array = []
	for vk: String in Distribution.variants_of([row]):
		if w.members.has(vk):
			out.append("%smember:%s" % [w.at, vk])
	return out


# Whether a row of world [param w] had less room than was taken for it ([param got] the stages it was stood from).
static func _crowded(w: World, got: Dictionary) -> bool:
	if w.tight:
		return false
	var total := 0
	var all := Distribution.MOST_ALL_TILED if w.tiles > 0 else Distribution.MOST_ALL
	var counts: PackedInt32Array = got[w.at + "seen"]["counts"]
	for i in w.rows.size():
		if all - total < int((w.rows[i] as Dictionary).get("most", Distribution.MOST)):
			return true
		total += counts[i]
	return false


## The worlds [param made] ([method built]) let go.
static func let_go(made: Dictionary) -> void:
	for w: Variant in made.values():
		if w is Dictionary and (w as Dictionary).get("root") is Node:
			(w["root"] as Node).free()


static func _let_go(got: Dictionary) -> void:
	for v: Variant in got.values():
		if v is Dictionary and (v as Dictionary).has("nodes"):
			for n: Node in v["nodes"]:
				n.free()


# --- before any stage --------------------------------------------------------------------------------

static func _world(said: Dictionary, adds: Array, makes: Dictionary, role: String, tiers_key: String, own_sets: Dictionary,
		how: Dictionary, routines: Dictionary) -> World:
	var w := World.new()
	var file: Variant = said["file"]
	w.at = said["at"]
	w.file = file
	w.seed = said["seed"]
	w.role = role
	w.problems = Distribution.problems(file, PackedStringArray(), null, said["through"])
	_ready_made(w, own_sets)
	w.rows = Routines.on_rows(Distribution.tuned(Distribution.rows_of(file) if w.problems.is_empty() else [], how),
		Routines.runs_of(file, routines))
	w.rows = Passes.faced(w.rows, DataPath.record(file).get("world"))
	w.land_spec = AirField.land_of(file, w.seed, DistributedPart.LAND_COLOR, w.notes)
	w.tiles = Distribution.tiles_of(file)
	w.tiers = WorldTiers.for_place(tiers_key, DataPath.record((file as Dictionary).get("world"))) if w.tiles > 0 else {}
	w.thin = w.tiers.get("thin", [])
	var world: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	if w.ribbon != null:
		# (a camera comes near any of it, however far along it lies)
		w.tiers = WorldTiers.of(tiers_key).duplicate(true)
		w.tiers["blocks"] = DistributedPart.RIBBON_BLOCK
		# (...and looks along it, the farthest of it in the middle of the frame: kept until it is under a pixel)
		var last: Dictionary = (w.tiers["draws"] as Array).back()
		last["until"] = float(last["until"]) * DistributedPart.RIBBON_FAR
		w.thin = []
	var formed: Variant = (world as Dictionary).get("forms") if world is Dictionary else null
	w.variants = Distribution.variants_of(w.rows)
	var plays := {}                # a thing -> what it is built from
	for vk: String in w.variants:
		var thing := String(w.variants[vk]["thing"])
		if not plays.has(thing):
			var choice := PropMakes.make_for(thing, makes, adds, role)
			var sp := PropMakes.spec(role, choice, w.seed) if not choice.is_empty() else {}
			# (made safe as it is, the author's own ornaments and textures in it as they are drawn today)
			plays[thing] = {"thing": sp["thing"], "materials": sp["materials"], "safe": Props.sanitize({"things": [sp["thing"]],
				"materials": sp["materials"]}, ["#ffffff"])} if not sp.is_empty() else {}
		if not (plays[thing] as Dictionary).is_empty():
			w.members[vk] = {"play": plays[thing], "variant": w.variants[vk]}
	w.sky = SkyField.sky_of(file, w.seed, w.notes)
	w.rows_read = [w.tiles, w.thin, (file as Dictionary).get("colors") if file is Dictionary else null, own_sets,
		(file as Dictionary).get("courses") if file is Dictionary else null, w.strip(), formed]
	return w


## What of world [param w] is things and no plain data, worked from its file before any stage: a stage that reads them has the
## file's words in its key and this in its code ([constant BEGINS]).
static func _ready_made(w: World, own_sets: Dictionary) -> void:
	var file: Dictionary = w.file if w.file is Dictionary else {}
	var world := DataPath.record(file.get("world")) if w.problems.is_empty() else {}
	w.courses = Courses.of(file.get("courses", []) if w.problems.is_empty() else [], w.seed)
	w.sets = ColorSets.of(file.get("colors"), own_sets)
	w.ribbon = Ribbon.of(world.get("ribbon")) if not world.is_empty() else null
	w.forms = RoundForm.of(world.get("forms"), w.seed)


# --- the stages --------------------------------------------------------------------------------------

## A member's variant built: `{copied, size, name}` ([method InstancedProps.meshes_of]), {} where it cannot be.
static func _member(_v: Dictionary, w: World, vk: String) -> Dictionary:
	var of: Dictionary = w.members[vk]["play"]
	var v: Dictionary = w.members[vk]["variant"]
	var thing := Distribution.left_out((of["thing"] as Dictionary).duplicate(true), v.get("without", PackedStringArray()))
	if v.has("massing"):
		var whole: Dictionary = Props.sanitize({"things": [thing], "materials": of["materials"]}, ["#ffffff"])
		if (whole["things"] as Array).is_empty():
			return {}
		var as_made := Props.build((whole["things"] as Array)[0], whole["materials"], hash([w.seed, vk]), false, true)
		(as_made["node"] as Node).free()
		thing = Massing.of(thing, of["materials"], (as_made["size"] as AABB).size * 100.0, v["massing"], float(v["f"]),
			hash([w.seed, vk, "massing"]))
	thing["warps"] = ((thing.get("warps", []) as Array) if thing.get("warps") is Array else []) + (v["warps"] as Array)
	var safe := Props.sanitize({"things": [thing], "materials": InstancedProps.drawable(of["materials"], v.has("clear"))},
		["#ffffff"])
	if (safe["things"] as Array).is_empty():
		return {}
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([w.seed, vk]), false, true)
	var bridge: Variant = Bridging.told_of(b["size"], InstancedProps.meshes_of(b), thing.get("bridge")) if v.has("crosses") \
		else null
	var holds := LineNet.holds_of(thing.get("holds"), b)
	var out := _slim(b, String(thing.get("name", "")))
	if LevelGround.built(of["materials"]):
		out["built"] = true
		out["door"] = Kerbside.door_of(out["size"], out["copied"])
	if bridge != null:
		out["bridge"] = bridge
	if holds.size() > 0:
		out["holds"] = holds
	if thing.has("legs"):
		out["legs"] = thing["legs"]
	if v.has("hung_on"):
		out["fronts"] = WallSpots.fronts_of(out["size"], out["copied"])
	return out


# What a copy is drawn from of built prop [param b], its nodes let go.
static func _slim(b: Dictionary, name: String) -> Dictionary:
	var out := {"copied": InstancedProps.meshes_of(b), "size": b["size"], "name": name}
	(b["node"] as Node).free()
	return out


## `{land, ribbon}`, each null where there is none.
static func _land(_v: Dictionary, w: World, band: Variant, reach: float, paved: Variant = null) -> Dictionary:
	var ribbon := Ribbon.of(band) if band != null else null
	var land: Landform = null
	if not w.land_spec.is_empty():
		land = Landform.of(w.land_spec, w.seed, reach, Tiles.reach(w.tiles) if w.tiles > 0 else 0.0, w.courses,
			ribbon.strip() if ribbon != null else Rect2(), ribbon.least() if ribbon != null else -INF)
	var grades := Grades.cut(land, w.courses)
	var grown := RoadStrips.graded(paved, w.rows, land, w.seed, w.courses, grades)
	if ribbon != null and land != null:
		ribbon.sides = land.sides(ribbon.from, ribbon.to, Ribbon.SIDES)
	return {"land": land, "ribbon": ribbon, "bores": grades.bores, "bore_wide": grades.bore_wide, "grown": grown}


# How far the city's own rows [param own] reach.
static func _reach(v: Dictionary, w: World, own: Array) -> float:
	return DistributedPart.city_reach(_placed(v, w.at + "flat:", own))


# The land's mountains.
static func _far(v: Dictionary, w: World) -> Array[Mesh]:
	var land: Landform = v[w.at + "land"]["land"]
	var out: Array[Mesh] = []
	if land != null and land.ranges != null:
		out = land.ranges.meshes(land, v[w.at + "land"]["ribbon"])
	return out


# Its cliffs.
static func _crags(v: Dictionary, w: World) -> Array[Mesh]:
	var land: Landform = v[w.at + "land"]["land"]
	var steep := DistributedPart.crags_of(land, w.courses, v[w.at + "land"]["ribbon"])
	var out: Array[Mesh] = []
	if steep != null:
		out = steep.meshes(land)
	return out


static func _forms(_v: Dictionary, w: World) -> Dictionary:
	return {"nodes": FormsDrawn.nodes(w.forms)}


static func _shade(v: Dictionary, w: World) -> Dictionary:
	return FarShade.of(v[w.at + "land"]["land"], _placed(v, w.at + "row:", w.rows))


static func _place(v: Dictionary, w: World, as_named: String, row: Dictionary, reads: PackedStringArray, on_land: bool) \
		-> Distribution.Placed:
	var before := Distribution.Before.new(w.tiles, w.courses) if on_land else Distribution.Before.new()
	if on_land:
		before.grown = v[w.at + "land"]["grown"]
		before.bores = _bores(v, w)
		before.forms = w.forms
		before.paved = (w.file as Dictionary).get("roads") if w.file is Dictionary else null
	for k in reads:
		before.take(v[w.at + as_named + k])
	var boxes := {}
	for vk: String in Distribution.variants_of([row]):
		var m: Dictionary = v.get("%smember:%s" % [w.at, vk], {})
		if not m.is_empty():
			boxes[vk] = m["size"]
			if m.has("built"):
				boxes[LevelGround.TOLD + vk] = true
				boxes[Kerbside.DOOR + vk] = m["door"]
			if m.has("bridge"):
				boxes[Bridging.TOLD + vk] = m["bridge"]
			if m.has("fronts"):
				boxes[WallSpots.TOLD + vk] = m["fronts"]
			if m.has("holds"):
				boxes[LineNet.HOLDS + vk] = m["holds"]
	if not on_land:
		return Distribution.placed_of(row, before, boxes, w.seed)
	var land: Landform = v[w.at + "land"]["land"]
	var out := Distribution.placed_of(row, before, boxes, w.seed, land, w.tiles, w.thin, w.sets, w.courses, w.strip())
	if Poured.is_one(row):
		Poured.laid(row, out, v[w.at + "pour:" + String(row["key"])], boxes, w.sets, w.seed, Poured.seen_of(w.file, w.seed), land)
	return out


# How the pieces of poured row [param row] lie ([method Poured.settled]).
static func _pour(v: Dictionary, w: World, row: Dictionary) -> Array:
	var things: Array = []
	for m: Dictionary in row["members"]:
		things.append(v.get("%smember:%s" % [w.at, Distribution.variant_key(String(m["thing"]), 0, String(row["key"]))], {}))
	return Poured.settled(row, things, w.seed)


# The rows that stand on what row `key` is.
static func _stood_on(w: World, key: String) -> Array:
	var out: Array = []
	for r: Dictionary in w.rows:
		var lay := DataPath.record(r.get("layout"))
		if String(lay.get("use", "")) == "on" and String(lay.get("of", "")) == key:
			out.append(r)
	return out


# Which pieces of poured row [param row] pass through what stands among them, rows [param stands] with it ([method
# Poured.crossed]).
static func _clear(v: Dictionary, w: World, row: Dictionary, stands: Array) -> Dictionary:
	var p: Distribution.Placed = v[w.at + "row:" + String(row["key"])]
	var faces := {}
	var stood: Array = []
	for of: Distribution.Placed in [p] + _placed(v, w.at + "row:", stands):
		for vk: String in of.copies:
			faces[vk] = TieredProps.faces_of(v["%smember:%s" % [w.at, vk]])["verts"]
			if of != p:
				for xf in (of.copies[vk] as InstancedProps.Copies).xforms:
					stood.append([vk, xf])
	return Poured.crossed(p.copies, stood, faces, Poured.piece(row) * 0.01)


# The rows that rows [param nestled] are grown round and that stay as they stand.
static func _stays(w: World, nestled: Array) -> Array:
	var said := {}
	for r: Dictionary in nestled:
		for key: Variant in (r["nestled"] as Dictionary).get("round", []):
			said[String(key)] = true
	return w.rows.filter(func(r: Dictionary) -> bool: return said.has(String(r["key"])) and not nestled.has(r))


# The copies of rows [param nestled] grown round each other and round rows [param stays] ([method Nestled.settled]).
static func _nestled(v: Dictionary, w: World, nestled: Array, stays: Array) -> Dictionary:
	var land: Landform = v[w.at + "land"]["land"]
	var rows := {}
	var stands: Array = []
	var faces := {}
	for p in _placed(v, w.at + "row:", nestled + stays):
		for vk: String in p.copies:
			if not faces.has(vk):
				faces[vk] = TieredProps.faces_of(v["%smember:%s" % [w.at, vk]])["verts"]
	for p in _placed(v, w.at + "row:", nestled):
		rows[p.key] = p.copies
	for p in _placed(v, w.at + "row:", stays):
		stands.append(p.copies)
	return Nestled.settled(rows, stands, faces, Callable() if land == null else func(at: Vector3) -> float:
		return land.height_at(at.x * 100.0, at.z * 100.0) * 0.01)


# [method _drawn] of a row as it nestles.
static func _drawn_nestled(v: Dictionary, w: World, row: Dictionary) -> Dictionary:
	var as_was: Distribution.Placed = v[w.at + "row:" + String(row["key"])]
	var p := Distribution.Placed.new()
	for of in as_was.get_property_list():
		if int(of["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			p.set(of["name"], as_was.get(of["name"]))
	p.copies = v[w.at + "nestled"][p.key]
	var with := v.duplicate()
	with[w.at + "row:" + p.key] = p
	return _drawn(with, w, row)


# The ways of each row of [param moving] that goes about, laid, and how its copies go among all the others ([method
# Movers.among_all]): `{key: {ways, others}}`.
static func _traffic(v: Dictionary, w: World, moving: Array) -> Dictionary:
	var land: Landform = v[w.at + "land"]["land"]
	var out := {}
	if v[w.at + "land"]["ribbon"] != null:
		return out
	var on_streets: Array = []
	for row: Dictionary in moving:
		var p: Distribution.Placed = v[w.at + "row:" + String(row["key"])]
		if not p.moving or p.copies.is_empty():
			continue
		var ways := Movers.laid(p.ways, p.way_up, land, p.way_wide, Grades.Carried.new(Distribution.spans_of(
			_placed(v, w.at + "row:", _crossings(w, row))), _bores(v, w)))
		ways["wide"] = p.way_wide
		var lines := Movers.picture(ways["places"])
		ways["picture"] = ImageTexture.create_from_image(lines)
		MadeOf.tell(ways["picture"] as Texture2D, lines)
		var boxes := {}
		var goes := {}
		for k: String in p.copies:
			boxes[k] = v["%smember:%s" % [w.at, k]]["size"]
		for member: Dictionary in row["members"]:
			goes[String(member["thing"])] = float(member.get("goes", 1.0))
		out[p.key] = {"ways": ways, "others": {}}
		on_streets.append({"key": p.key, "placed": p, "moves": row["moves"], "ways": ways, "boxes": boxes, "goes": goes,
			"seed": hash([w.seed, p.key])})
	var minding := Movers.among_all(on_streets, hash([w.seed, "the streets"]))
	for key: String in minding:
		out[key]["others"] = minding[key]
	return out


static func _placed(v: Dictionary, as_named: String, rows: Array) -> Array[Distribution.Placed]:
	var out: Array[Distribution.Placed] = []
	for r: Dictionary in rows:
		out.append(v[as_named + String(r["key"])])
	return out


## Row [param row]'s nodes, what is wrong with it and which of its members cannot be drawn: `{nodes, problems, bare}`.
static func _drawn(v: Dictionary, w: World, row: Dictionary) -> Dictionary:
	var p: Distribution.Placed = v[w.at + "row:" + String(row["key"])]
	var land: Landform = v[w.at + "land"]["land"]
	var ribbon: Ribbon = v[w.at + "land"]["ribbon"]
	var nodes: Array[Node3D] = []
	var problems := PackedStringArray()
	var shadows := bool(row.get("shadows", true))
	var far := float(row.get("far", 0.0))
	var ways := {}
	var others := {}
	if Poured.is_one(row):
		var under := Poured.ground(row, p, v[w.at + "pour:" + String(row["key"])], w.sets, w.seed, Poured.seen_of(w.file, w.seed),
			land)
		if under != null:
			nodes.append(under)
	# (what acts is stood as the place is: it keeps bones, which no stage does)
	if row.get("acts") is Dictionary and not p.moving:
		return {"nodes": nodes, "problems": problems, "bare": PackedStringArray()}
	for vk: String in p.copies:
		var m: Dictionary = v["%smember:%s" % [w.at, vk]]
		if p.moving and ribbon != null:
			problems.append("%s: nothing goes about on a ribbon's ground: left out" % p.key)
			continue
		var copies: InstancedProps.Copies = p.copies[vk]
		if Poured.is_one(row):
			copies = Poured.without(copies, v[w.at + "clear:" + String(row["key"])][vk])
			if copies.count() == 0:
				continue
			for m_of: Dictionary in row["members"]:
				if vk == Distribution.variant_key(String(m_of["thing"]), 0, String(row["key"])):
					far = Poured.far_of(row, float(m_of["long"][1]))
					shadows = bool(row.get("shadows", true)) and Poured.casts(row, m_of)
		if ribbon != null:
			copies = _hung(copies, m["size"], ribbon, bool(row.get("outside", false)))
		var asked := copies.parts.keys().slice(0, TieredProps.PARTS_MOST)
		var node: Node3D
		if p.moving:
			if ways.is_empty():
				var streets: Dictionary = (v[w.at + "traffic"] as Dictionary).get(String(row["key"]), {})
				ways = streets.get("ways", {})
				others = streets.get("others", {})
			var acts := DataPath.record(row.get("acts"))
			var faces := TieredProps.faces_of(m, asked)
			var gait: LivingFigures.Gait = LivingFigures.gait(String(acts.get("figure", ""))) if not acts.is_empty() \
				else LeggedWalk.of(faces, m.get("legs"),
				0.01, Movers.foot_of(m["size"]))
			node = Movers.drawn(faces, m["size"], copies, row["moves"], ways, hash([w.seed, vk]), shadows, far, gait,
				float(acts.get("ghost", 0.0)), {"picture": others["picture"], "lines": others["by"][vk]} if not others.is_empty()
					else {})
			if acts.has("with"):
				Movers.peopled(node, faces, m["size"], copies, row["moves"], ways, hash([w.seed, vk]), shadows, far, acts,
					{"picture": others["picture"], "lines": others["by"][vk]} if not others.is_empty() else {})
		elif w.tiers.is_empty():
			node = InstancedProps.drawn(m, copies, shadows, far)
		else:
			node = TieredProps.drawn(m, TieredProps.faces_of(m, asked), copies,
				Poured.tiers_for(w.tiers) if Poured.is_one(row) else w.tiers, shadows, far)
		HungCloth.tell_far(node, m["copied"], ribbon != null)
		Wanders.tell(node, row.get("wanders"))
		var lights := RowLights.of(row.get("light"), copies, m["size"]) if not p.moving else null
		CityLights.tell(node, row)
		CityLights.tell(lights, row)
		if lights != null:
			nodes.append(lights)
			RowMirrors.shown(node)
		var mirrors := RowMirrors.of(p.key, row.get("mirrors"), copies, m["size"]) if not p.moving else null
		if mirrors != null:
			nodes.append(mirrors)
		var bubbles := Bubbled.of(p.key, row.get("bubbles"), copies, m["size"], p.share_of(vk)) if not p.moving else null
		if bubbles != null:
			nodes.append(bubbles)
		node.name = "%s %s %s" % [p.key, vk.get_slice("#", 1), vk.get_slice("#", 2)]
		# what its lights are told by: the member it plays, its make's name, its brightest copy, how many ([CityLights])
		var brightest := 0.0
		for glow in copies.glow:
			brightest = maxf(brightest, glow)
		node.set_meta("member", vk.get_slice("#", 1))
		node.set_meta("built", vk)
		node.set_meta("name", m["name"])
		node.set_meta("glow", brightest)
		node.set_meta("windows", bool(row.get("windows", w.tiles <= 0)))
		node.set_meta("copies", copies.count())
		var wakes := Layouts._v2(row, "wakes", Vector2.ZERO)
		if wakes.y > 0.0:
			for mat in CityLights.mats_of(node):
				mat.set_shader_parameter("copy_wakes", wakes)
		Routines.grow(CityLights.mats_of(node), row, copies)
		Routines.once(CityLights.mats_of(node), row, m["size"] if m.get("size") is AABB else AABB())
		Routines.surge(CityLights.mats_of(node), row, (m["size"] as AABB).size.y if m.get("size") is AABB else 1.0)
		Insides.tell(CityLights.mats_of(node), row)
		nodes.append(node)
	if p.lines != null and p.lines.count() > 0:
		nodes.append(HungLines.node_of(p, ribbon))
	if p.footing != null:
		var safe := Props.sanitize(Distribution.Footing.prop(Distribution.Footing.said(row)), ["#ffffff"])
		var b := _slim(Props.build((safe["things"] as Array)[0], safe["materials"], hash([w.seed, p.key, "footing"]), false,
			true),
			"footing")
		var under := InstancedProps.drawn(b, p.footing, shadows, far) if w.tiers.is_empty() \
			else TieredProps.drawn(b, TieredProps.faces_of(b, []), p.footing, w.tiers, shadows, far)
		under.name = "%s footing" % p.key
		for k: Array in [["member", "footing"], ["name", "footing"], ["glow", 0.0], ["windows", false],
				["copies", p.footing.count()]]:
			under.set_meta(String(k[0]), k[1])
		nodes.append(under)
	var bare := PackedStringArray()
	for vk: String in Distribution.variants_of([row]):
		var m: Dictionary = v.get("%smember:%s" % [w.at, vk], {})
		if not m.is_empty() and (m["copied"] as Array).is_empty():
			bare.append("%s: %s has no part a copy can draw" % [p.key, vk.get_slice("#", 1)])
	return {"nodes": nodes, "problems": problems, "bare": bare}


# [param copies] as they hang on [param ribbon], outside it or in: their own, what they were placed as left alone.
static func _hung(copies: InstancedProps.Copies, box: AABB, ribbon: Ribbon, outside: bool) -> InstancedProps.Copies:
	var out := InstancedProps.Copies.new()
	for k: String in ["tint", "parts", "glow", "own", "lit", "on", "lift"]:
		out.set(k, copies.get(k))
	out.own = HungCloth.turned(copies)
	# (nothing's foot comes out of the band's back, however deep it is let into its ground: a wide flat one's ends stand lower
	# than its middle on a band that bends)
	var foot := minf(box.position.y, 0.0)
	for xf in copies.xforms:
		xf.origin.y = maxf(xf.origin.y, ribbon.least() * FOOT_IN * 0.01 - foot * xf.basis.y.length())
		out.xforms.append(ribbon.hung(xf) if outside else ribbon.bent(xf))
	return out


## What lies under the city, in the order it is stood: `{nodes, image}`, the land's own picture with it.
static func _ground(v: Dictionary, w: World, paved: Variant) -> Dictionary:
	var land: Landform = v[w.at + "land"]["land"]
	var ribbon: Ribbon = v[w.at + "land"]["ribbon"]
	var placed := _placed(v, w.at + "row:", w.rows)
	var nodes: Array[Node3D] = []
	if ribbon != null:
		nodes.append(DistributedPart._hull_node(ribbon))
		if not ribbon.hung_suns.is_empty():
			nodes.append(AxisSuns.built(ribbon))
	if paved is Dictionary and ribbon == null and Schema.problems(paved, RoadStrips.SCHEMA, "roads").is_empty():
		nodes.append(RoadStrips.built(Schema.filled(paved, RoadStrips.SCHEMA) as Dictionary, placed, w.courses, land,
			_bores(v, w)))
	var portals := RoadStrips.portals(_bores(v, w), v[w.at + "land"]["bore_wide"], w.seed) if ribbon == null else null
	if portals != null:
		nodes.append(portals)
	if land != null:
		nodes.append_array(DistributedPart.ground_nodes(land, placed, w.seed, w.courses, ribbon, paved, w.sky, _bores(v, w),
			v[w.at + "crags"]))
	return {"nodes": nodes, "image": land.image() if land != null and ribbon == null else null}


static func _seen(v: Dictionary, w: World) -> Dictionary:
	var land: Landform = v[w.at + "land"]["land"]
	var ribbon: Ribbon = v[w.at + "land"]["ribbon"]
	var placed := _placed(v, w.at + "row:", w.rows)
	var look := DistributedPart.look_of(w.file)
	var box := AABB()
	var first := true
	var counts := PackedInt32Array()
	var problems: Array[PackedStringArray] = []
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	var round_lows := PackedVector3Array()      # what is laid over every tile, out past the city
	var round_highs := PackedVector3Array()
	for p in placed:
		problems.append(p.problems)
		for j in p.count() if not p.moving else 0:
			var lo := Vector3((p.at[j].x - p.size[j].x * 0.5) * 0.01, p.bottom[j] * 0.01, (p.at[j].y - p.size[j].z * 0.5) * 0.01)
			var b := AABB(lo, Vector3(p.size[j].x, p.size[j].y, p.size[j].z) * 0.01)
			box = b if first else box.merge(b)
			first = false
			# (what is laid over every tile is round the place, never the place itself)
			if not p.afield if not look.has_area() else look.has_point(p.at[j] * 0.01):
				lows.append(b.position)
				highs.append(b.end)
			elif not look.has_area():
				round_lows.append(b.position)
				round_highs.append(b.end)
		counts.append(p.count())
	var framed := DistributedPart.most_stand_in(lows, highs, 0.02 if w.tiles <= 0 else 0.05)
	if look.has_area():
		framed = AABB(Vector3(look.position.x, framed.position.y, look.position.y),
			Vector3(look.size.x, framed.size.y, look.size.y))
	var streets := DistributedPart.streets_of(placed, framed.position.y, land)
	var out := {"counts": counts, "stands": DistributedPart.stands_of(placed), "problems": problems, "box": box, "framed": framed,
		"lanes": streets, "streets": streets,
		"lifts": DistributedPart.lifts_of(w.file, placed, land),
		"glow": DistributedPart.glow_of(DistributedPart.awake(placed, w.rows), framed) if ribbon == null else {},
		"skyline": Skyline.of(lows, highs, framed, framed.position.y, round_lows, round_highs) if ribbon == null
			else Skyline.along(ribbon, framed.size.y)}
	if ribbon == null and land == null:
		out["slab"] = SlabGround.of(placed)
	if ribbon != null:
		# (what its cameras go round is the stretch they look at, as it lies in space)
		var mid := look.get_center().y * 100.0 if look.has_area() else 0.0
		var span := look.size.y * 50.0 if look.has_area() else ribbon.width * 2.0
		out["framed"] = ribbon.box(mid - span, mid + span)
		out["box"] = ribbon.box(ribbon.from, ribbon.to)
		out["streets"] = streets.map(func(line: PackedVector3Array) -> PackedVector3Array:
			var on := PackedVector3Array()
			for q in line:
				on.append(ribbon.point(q))
			return on)
	return out


# --- stood from them ---------------------------------------------------------------------------------

static func _stood(w: World, got: Dictionary) -> Dictionary:
	var land: Landform = got[w.at + "land"]["land"]
	var ribbon: Ribbon = got[w.at + "land"]["ribbon"]
	var seen: Dictionary = got[w.at + "seen"]
	var root := Node3D.new()
	root.name = "Distributed"
	var problems := w.problems
	var count := 0
	for r: Dictionary in w.rows:
		problems.append_array(got[w.at + "drawn:" + String(r["key"])]["bare"] as PackedStringArray)
	for i in w.rows.size():
		var key := String((w.rows[i] as Dictionary)["key"])
		var drawn: Dictionary = got[w.at + "drawn:" + key]
		for msg: String in seen["problems"][i]:
			problems.append("%s: %s" % [key, msg])
		problems.append_array(drawn["problems"] as PackedStringArray)
		var cycle: Variant = (w.rows[i] as Dictionary).get("cycle")
		for n: Node3D in drawn["nodes"]:
			root.add_child(n)
			if cycle is Dictionary and n.has_meta("built"):
				var vk := String(n.get_meta("built"))
				var going := Cycled.over(n, (got[w.at + "row:" + key] as Distribution.Placed).copies[vk],
					got[w.at + "member:" + vk]["size"], cycle)
				if going != null:
					root.add_child(going)
		count += int(seen["counts"][i])
		if (w.rows[i] as Dictionary).get("acts") is Dictionary and not (w.rows[i] as Dictionary).get("moves") is Dictionary:
			var acting := LivingFigures.of(got[w.at + "row:" + key], w.rows[i], w.seed)
			if acting != null:
				root.add_child(acting)
	for n: Node3D in got[w.at + "ground"]["nodes"]:
		root.add_child(n)
		if n.name == &"Land":
			DistributedPart.ranged(n as MeshInstance3D, got[w.at + "far"] as Array[Mesh])
	if not w.forms.is_empty():
		for n: Node3D in got[w.at + "forms"]["nodes"]:
			root.add_child(n)
	var out := {"root": root, "box": seen["box"], "framed": seen["framed"], "count": count,
		"clouds": DistributedPart.clouds_of(w.file), "skies": DistributedPart.skies_of(w.file, w.seed),
		"sun_air": DistributedPart.sun_air_of(w.file, w.seed),
			"scale": TrueLengths.scale_of(w.file),
		"fireworks": DistributedPart.said_of(w.file, "fireworks"), "city_lights": DistributedPart.said_of(w.file, "city_lights"),
			"air": AirField.elements_of(w.file, w.seed),
			"glow": seen["glow"], "skyline": seen["skyline"],
		# (`lanes` the streets as they are worked, on level ground)
		"streets": seen["streets"], "lanes": seen["lanes"], "lifts": seen["lifts"]}
	# (where every row's copies stand: what lives on the ground goes round them, [GroundLife])
	out["placed"] = seen["stands"]
	if ribbon != null:
		out["ribbon"] = ribbon
		out["reach"] = maxf((out["box"] as AABB).size.length(), 1.0)
	if not w.sky.is_empty():
		out["sky"] = w.sky
	DistributedPart.shaped(out, w.file, w.forms, land)
	if ribbon != null and land != null:
		out["bent"] = land
	if seen.has("slab"):
		out["slab"] = seen["slab"]
	if land != null and ribbon == null:
		out["landform"] = land
		out["land"] = {"image": got[w.at + "ground"]["image"], "rect": land.rect_m(), "low": land.near_low * 0.01,
			"high": land.near_high * 0.01}
		if w.tiles > 0:
			out["reach"] = land.rect.size.x * 0.005
	var state := ShowState.of(w.sky, w.seed, float((land.spec["water"] as Dictionary)["level"]) * 0.01 if land != null
		and land.spec.has("water") else 0.0)
	state.deepen(DataPath.at(w.file, ["seen", "dark"]))
	state.ebb = Ebb.of(w.file)
	var climes := Climes.stood((w.file as Dictionary).get("world") if w.file is Dictionary else null, ribbon)
	out["climes"] = climes
	state.stands = FarShade.picture(got.get(w.at + "shade", {}))
	state.wear(root, climes.seen)
	out["state"] = state
	out["trail"] = EyeTrail.of(root)
	out["bill"] = WorldBill.of(root)
	problems.append_array(w.notes)
	out["problems"] = problems
	for msg in problems:
		push_warning("ghost: DistributedPart - %s" % msg)
	return out
