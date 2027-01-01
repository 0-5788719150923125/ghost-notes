extends FormatPart
class_name DistributedPart

## DistributedPart - an episode's distributions drawn: the rows of its `distributions.json` ([Distribution]) worked over the
## things of the set that play its members, every copy of each drawn by instancing ([InstancedProps]) - a whole city, a wood, a
## swarm.
##
## Its members are things of the format's set in the role `member`, drawn by this part (the set's `drawn_by`): designed, kept,
## padlocked and listed as any thing of the set is, never stood by the set. A distribution names one by the key the set plays it
## under (`member`, `member_2`... in the order the episode's plan adds them); a key the set plays no make under is found by the
## plan's words for it, where a make carried from an episode before was brought for them.
##
## Built on a worker with the show held till it lands ([method ShowFeed.wait_for]; at once where pictures wait for what is built,
## [method ShowFeed.render_waits]), and again whenever the episode's file or the set's makes change; put in the format's world in
## place of what stood before. What stands answers `stood_box` (the box most of it fills, meters): what a camera circles; and
## `streets` (the streets its layouts cut, each a line along the ground, meters: [method streets_of]): what a camera goes down.
##
## IT STANDS ON ITS LAND AND IS SEEN THROUGH ITS AIR ([AirField]): the land the file's `seen.land` names ([Landform], level out
## to the city's own reach) is drawn in place of the floor and handed to fog as its heights; the air `seen.air` names (else one
## drawn by the episode's number) is handed to the format's Environment beside the note's own ([method environment_inputs]),
## with the light beneath it - what the copies glow, seen from above, blurred into pools ([method glow_of]) - which lights fog
## lying in the streets.
##
## ITS WORLD MAY BE MANY TILES (the file's `world.tiles`, [Tiles]): the rows laid over them run from tile to tile with nothing
## repeated, its land goes on past them to the horizon ([Landform], painted by land.gdshader: the fields its hedges stand between,
## the lanes its layouts cut worn into it, [method lanes_worn]), and every copy is drawn by how small it is seen ([TieredProps],
## the `tiers` setting's file of data/tiers/). A world of one tile is drawn whole, as it always is seen near. It answers
## `episode_sky`, the sky the file names ([SkyField], drawn by [SkyPart]), and `world_reach`, how far off an eye has something to
## see.
##
## ITS READER IS TOLD WHAT THE SHOW IS ([method reader_rules]): the rules its `reader` setting names, beside the show's own.
##
## Test: tests/world/distributed_part_unit.gd.

const FIELDS := {
	"file": {"label": "File", "type": "key", "default": "distributions.json",
		"blurb": "The episode's file its distributions are read from."},
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "member",
		"blurb": "The role the things it draws play on the set."},
	"reader": {"label": "Reader's rules", "type": "key", "default": "table/city.reader",
		"blurb": "What its reader is told of the show beside the show's own (a part of rules/)."},
	"floor": {"label": "Floor", "type": "color", "default": "#000000",
		"blurb": "The ground round what stands, out to the fog: matte, its color (black: no floor)."},
	"floor_reach": {"label": "Floor's reach", "type": "meters", "max": 80.0, "default": 20.0,
		"blurb": "How far the floor reaches from the middle (m)."},
	"tiers": {"label": "Tiers", "type": "ref", "to": "tiers", "default": "land",
		"blurb": "How much of a world of many tiles is drawn, by how small it is seen (data/tiers/, [WorldTiers])."},
	"air": {"label": "Air", "type": "toggle", "default": true,
		"blurb": "Whether the episode is seen through the air its distributions name (else one drawn by its number)."},
}
## The light beneath the air: its picture's pixels along a side, how far past what stands it reaches (a share of its size), and
## the blurs that spread a copy's light (pixels: near, wide) and how much of it the wide one holds.
const GLOW_GRID := 160
const GLOW_PAST := 0.35
const GLOW_BLURS := Vector2i(2, 9)
const GLOW_WIDE := 0.45
## The land's mesh: every how many of its grid points; its color where its file says none.
const LAND_EVERY := 2
## How long a piece of a street is, each end on the ground found there (cm); the cells the ground is found in, and the widest a
## copy may be and still stand on it (cm): a slab the city stands on is not its streets' ground.
const STREET_PIECE := 10.0
const GROUND_CELL := 4.0
const GROUND_WIDEST := 30.0
const LAND_COLOR := "#151922"

## Who holds the show while it is built ([method ShowFeed.wait_for]).
const WAIT_FOR := "distributed"
## A test's: built on a worker even where pictures wait for what is built.
static var away_in_tests := false
## Whether a city is built by stages kept on the disk ([CityStages]), or in one piece with nothing kept.
static var staged := true

## What stands: `{root, box, count, problems}`, {} before.
var stood := {}
var _task := -1
var _box := {}
static var _drop_lock := Mutex.new()
## What stands was built for: the episode's folder, its file's and plan's stamps, the makes and the seed.
var _for := ""
## The episode's folder its file and plan are watched in ([FileWatch]), and its seed.
var _dir := ""
var _cuts := {}                  # a hand's own of the shots it is filmed by ([Cuts])
var _passes_of := {}             # the ways they were laid over, and what came of it
var _passes := {}
var _standing: Array = []     # their rows, as the place is last built
var _still_for := ""          # what the place was last built from, less where its standing agents stand
var _agents: Array = []       # the note's small agents (the document's), those that stand drawn here ([StandingBody])
var _seed := 0
## What the note's Distributions card says of it: the author's sets of colors and how the episode's rows are tuned
## ([method DistributionsCard.scene_block]).
var _card := {}
# how a hand has the open episode's routines ([RoutinesCard])
var _routines := {}
## Something it is built from changed: built again at the next frame.
var _due := true
var _lights := CityLights.new()   # its lights as the environment has them now
var _env := {}                    # the environment as it stands (made safe)
var _bill: WorldBill = null       # what it costs to draw, and the shots that was last counted for
var _billed: ShownShots = null
var _trail: EyeTrail = null       # ...and of where the eye was, by which a copy fades from one drawing to another
var _shots := Callable()          # the shots known ahead ([ShownShots])
var _acting: Array[LivingFigures] = []      # the rows that act
var _cycling: Array[Cycled] = []            # ...and those that go round by the beat
var _mirrors: Array[MirrorGlass] = []       # ...and the faces somebody is seen in
var _state: ShowState = null      # what its materials are told of the moment
var _hangs := false               # whether a piece of its land hangs over it ([method SunReach.hung_over])
var _weather := Callable()        # the wind its cloth moves in ([HungCloth]; the format's `weather_plan`)
var _key_now := Callable()        # ...and the light that is its sun ([method SkyPart.key_light])
var _sky_now := Callable()        # the sky as it is tuned now ([method SkyPart.sky_now])
var _under: SkyLook = null


# --- what the reader is told ----------------------------------------------------------------------

## What the reader of format [param key]'s episodes is told of its show, beside the show's own rules: its `reader` setting's
## words.
static func reader_rules(key: String, _told: Dictionary = {}) -> String:
	var at := String(Format.part_settings(key, "distributed").get("reader", default_of("distributed", "reader")))
	return Rules.say(at)


## Whether format [param key] draws distributions: its episodes write them (the pipeline's `distribution` step).
static func distributes(_key: String) -> int:
	return 1


## Whether format [param key]'s place is heard with a crowd of its own people: its episodes write one (the pipeline's `crowd`
## step, [method Crowd.landed]).
static func crowded(_key: String) -> int:
	return 1


# --- the members ---------------------------------------------------------------------------------

## What the plan kept in folder [param dir] adds and its distributions place none of, by the plan's words: the things an agent was
## told of and left out. None before they are written, or while they are older than the plan they are written from.
static func left_out(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var at := dir.path_join("distributions.json")
	var plan_at := dir.path_join("plan.json")
	if dir.is_empty() or not FileAccess.file_exists(at) or not FileAccess.file_exists(plan_at) \
			or FileAccess.get_modified_time(at) < FileAccess.get_modified_time(plan_at):
		return out
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(plan_at))
	var adds: Variant = (plan as Dictionary).get("adds") if plan is Dictionary else null
	var file := DataPath.record(JSON.parse_string(FileAccess.get_file_as_string(at)))
	if adds is Array and file.get("distributions") is Array:
		for m in _unplaced(file, adds as Array):
			out.append(String(m["words"]).strip_edges())
	return out


# The members of the plan's [param adds] that distributions [param file] name nowhere.
static func _unplaced(file: Dictionary, adds: Array) -> Array[Dictionary]:
	var named := {}
	_names_in(file, named)
	var out: Array[Dictionary] = []
	for m: Dictionary in PropMakes.members_of(adds):
		if not named.has(String(m["key"])):
			out.append(m)
	return out


static func _names_in(what: Variant, into: Dictionary) -> void:
	if what is String:
		into[what] = true
	elif what is Array or what is Dictionary:
		for v: Variant in what if what is Array else (what as Dictionary).values():
			_names_in(v, into)


## The distributions a [param reply] writes, made sure of, for the episode whose plan adds [param adds], the author's
## Distributions card saying [param card] (its sets of colors may be named): the file to keep, or `{"error": why}` naming each
## problem.
##
## One set in another episode's place ([SharedPlace]) is made sure of with that place under it, in the folder [param dir]. What
## the plan adds and none of it places is asked for once more, and on the [param last] try let be: its row says so ([method
## left_out]).
static func distributions_kept(reply: String, adds: Variant, card: Variant = {}, dir: Variant = "",
	last: Variant = false) -> Dictionary:
	var d: Variant = WrittenJson.read(reply)
	if not d is Dictionary:
		return {"error": Rules.say("table/distributor.wrong", {"problems": "the reply is no JSON object"})}
	var keys := PackedStringArray()
	for m: Dictionary in PropMakes.members_of(adds if adds is Array else []):
		keys.append(String(m["key"]))
	keys.append_array(PackedStringArray(PropMakes.common().keys()))
	var home := String(dir) if dir is String else ""
	var place := SharedPlace.whole(TrueLengths.drawn(d, home), [], {}, 0, home)
	for k: String in place["makes"]:
		keys.append(k)
	var wrong := Distribution.problems(place["file"], keys, DistributionsCard.sets_of(DataPath.record(card)))
	# (one set in a place drawn by hand with no scale is in that place's own lengths, its model's)
	if TrueLengths.scale_of(d, home) == 0.0 and not (d as Dictionary).get("set_in") is Dictionary:
		wrong.insert(0, Rules.say("table/distributor.no_scale"))
	for k in _toys(d, adds):
		wrong.append(Rules.say("table/distributor.toy", {"row": k}))
	wrong.append_array(living_rows(place["file"], place["makes"], adds if adds is Array else []))
	for m in _unplaced(d, adds if adds is Array and last != true else []):
		wrong.append(Rules.say("table/distributor.left_out", {"key": m["key"], "words": m["words"]}))
	if place.has("lacks"):
		wrong.insert(0, String(place["lacks"]))
	if not wrong.is_empty():
		return {"error": Rules.say("table/distributor.wrong", {"problems": "\n".join(wrong)})}
	return d


## The rows of [param file] that have something alive wander about as a thing of the place ([method Wanders.alive]), a line each
## (rules/table/distributor.md `alive`), its things played by [param makes] for the plan's [param adds].
static func living_rows(file: Variant, makes: Dictionary, adds: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for at in Wanders.alive(file, func(key: String) -> bool:
			var sp := PropMakes.spec("member", PropMakes.make_for(key, makes, adds), 0)
			var stuffs := {}
			for p: Variant in DataPath.at(sp, ["thing", "parts"], []) as Array:
				stuffs[DataPath.record(p).get("material", "")] = true
			# (a heap of one stuff may well be even either side)
			return stuffs.size() > 1 and Wanders.bodied(_boxes(sp))):
		out.append(Rules.say("table/distributor.alive", {"row": at[0], "thing": at[1]}))
	return out


# What each part of the thing [param sp] tells ([method PropMakes.spec]) fills as it is built.
static func _boxes(sp: Dictionary) -> Array[AABB]:
	var out: Array[AABB] = []
	var safe := Props.sanitize({"things": [sp["thing"]], "materials": sp["materials"]}, [])
	if (safe["things"] as Array).is_empty():
		return out
	var built := Props.build((safe["things"] as Array)[0], safe["materials"], 1)
	for m in InstancedProps.meshes_of(built):
		out.append((m["xform"] as Transform3D) * (m["mesh"] as Mesh).get_aabb())
	(built["node"] as Node).free()
	return out


## What is wrong with the place of the episode in folder [param dir] as it stands: what `--episode-check` says of one drawn by
## hand ([method Distribution.problems], [method living_rows]).
static func place_faults(dir: String, adds: Variant) -> Array:
	var file: Variant = TrueLengths.read(dir.path_join("distributions.json"))
	if not file is Dictionary:
		return []
	var makes := DataPath.record(DataPath.record(DataPath.record(Files.json(dir.path_join(EpisodeOwn.FILE))).get("rows")).get("set.makes"))
	var place := SharedPlace.whole(file, adds if adds is Array else [], makes, 0, dir)
	if place.has("lacks"):
		return [String(place["lacks"])]
	return Array(Distribution.problems(place["file"], PackedStringArray(), null)
		+ living_rows(place["file"], place["makes"], adds if adds is Array else []))


# The rows of reply `d` whose law says nothing of how large its copies are, though their things are designed for this episode and
# drawn as small models: in a place larger than life's own size they would stand a few centimeters tall.
static func _toys(d: Dictionary, adds: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if TrueLengths.scale_of(d) <= 1.0 or not d.get("distributions") is Array:
		return out
	var own := PropMakes.members_of(adds if adds is Array else []).map(func(m: Dictionary) -> String: return String(m["key"]))
	for r: Variant in d["distributions"]:
		var row := DataPath.record(r)
		var law: Array = row["law"] if row.get("law") is Array else []
		var members: Array = row["members"] if row.get("members") is Array else []
		if law.any(func(t: Variant) -> bool: return String(DataPath.record(t).get("name", "")) in ["w", "h", "d", "size"]) \
				or String(DataPath.record(row.get("layout")).get("use", "")) in ["strung", "across"]:
			continue
		if members.any(func(m: Variant) -> bool: return String(DataPath.record(m).get("thing", "")) in own):
			out.append(String(row.get("key", "")))
	return out


## What each distribution may be written with, as its writer is told: every layout with its numbers and the names it hands, every
## name a law is handed and every name read back; the fields of sound it may be heard in, and of air and land it may be seen
## through and stand on; the palettes of colors, and the author's own sets, as their Distributions card [param card] has them.
static func language(card: Variant = {}) -> String:
	var own: Array = []
	var theirs := DistributionsCard.sets_of(DataPath.record(card))
	for k: String in theirs:
		own.append({"key": k, "colors": ", ".join(DataPath.strings((theirs[k] as Dictionary).get("colors", []))),
			"blurb": String((theirs[k] as Dictionary).get("blurb", ""))})
	var layouts: Array = []
	for k: Variant in Layouts.REGISTRY:
		var row: Dictionary = Layouts.REGISTRY[k]
		var fields := PackedStringArray()
		for f: Variant in row["fields"]:
			var fd: Dictionary = (row["fields"] as Dictionary)[f]
			var told := "`%s` %s" % [f, String(fd.get("blurb", ""))]
			if fd.get("options") is Array:
				told += " (one of %s)" % ", ".join(PackedStringArray((fd["options"] as Array).map(
					func(o: Variant) -> String: return "`%s`" % o)))
			fields.append(told)
		var names := PackedStringArray()
		for nm: Variant in row["names"]:
			names.append("`%s` %s" % [nm, String((row["names"] as Dictionary)[nm])])
		layouts.append({"key": k, "blurb": String(row["blurb"]), "fields": "; ".join(fields), "names": "; ".join(names)})
	var handed: Array = []
	for k: Variant in Distribution.HANDED:
		handed.append({"name": k, "what": String(Distribution.HANDED[k])})
	var reads: Array = []
	for k: Variant in Distribution.READS:
		reads.append({"name": k, "what": String(Distribution.READS[k])})
	var land := Landform.told()
	var sky := SkyField.told_fields()
	var shapes := PackedStringArray()
	for sh: Dictionary in land["shapes"]:
		shapes.append("`%s` %s" % [sh["name"], sh["what"]])
	var each := func(shape: Dictionary) -> Array:
		var fields: Dictionary = shape["fields"]
		return fields.keys().filter(func(k: String) -> bool: return not (fields[k] as Dictionary).has("fields")).map(
			func(k: String) -> Dictionary: return {"name": k, "what": String((fields[k] as Dictionary).get("blurb", ""))})
	var drifts: Array = each.call(Wanders.SCHEMA)
	drifts = drifts.filter(func(f: Dictionary) -> bool: return not String(f["name"]) in ["beats", "opens"])
	var band: Dictionary = Ribbon.SCHEMA["fields"]
	var common := PropMakes.common()
	return Rules.say("table/distributor.language", {"layouts": layouts, "common": common.keys().map(func(k: String) -> Dictionary:
			return {"key": k, "line": common[k], "size": "" if is_equal_approx(PropMakes.life_of(k), 1.0)
				else Measure.number(Measure.rounded(PropMakes.life_of(k), 3))}), "course_fields": each.call(Courses.ROW),
		"road_fields": each.call(RoadStrips.SCHEMA),
			"footing_fields": each.call((Distribution.ROW["fields"] as Dictionary)["footing"]),
		"light_fields": each.call(RowLights.SCHEMA), "mirror_fields": each.call(RowMirrors.SCHEMA), "bubble_fields": each.call(Bubbled.SCHEMA),
			"ebb_fields": each.call(Ebb.SCHEMA), "laser_fields": each.call(LaserShow.SCHEMA["of"]),
			"stream_fields": each.call(VaporStream.SCHEMA["of"]), "fountain_fields": each.call(Fountain.SCHEMA["of"]),
			"jet_fields": each.call(Fountain.JET), "fall_fields": each.call(Fountain.FALL), "flicker_fields": each.call(CityLights.FAILING),
			"inside_fields": each.call(Insides.SCHEMA), "led_fields": each.call(LedWay.SCHEMA),
			"cast_fields": each.call(LedWay.CAST), "poured_fields": each.call(Poured.SCHEMA), "nestled_fields": each.call(Nestled.SCHEMA), "dark_fields": each.call(ShowState.DARK), "wander_fields": drifts,
			"cycle_fields": each.call(Cycled.SCHEMA), "cycle_moves": each.call(Cycled.MOVE),
			"act_fields": each.call(LivingFigures.SCHEMA), "figures": LivingFigures.told(),
			"form_fields": each.call(RoundForm.ROW), "pass_fields": each.call(Passes.WAY),
			"spot_fields": each.call(HeardSpots.SCHEMA), "spot_parts": HeardSpots.told(),
			"ground_fields": each.call(Aprons.PATCH), "grounds_most": Aprons.PATCHES_MOST,
			"ground_kinds": Aprons.GROUNDS.keys().map(func(k: String) -> Dictionary: return {"key": k, "what": Aprons.GROUNDS[k]["blurb"]}),
		"routines": Routines.told(), "routine_does": Routines.does_told(), "ribbon_fields": each.call(Ribbon.SCHEMA), "clime_fields": Climes.told(),
		"ribbon_pieces": each.call(Ribbon.PIECE), "ribbon_grate": each.call(band["grate"]),
			"ribbon_suns": each.call(band["suns"]),
			"eye_fields": each.call(WindowEye.SCHEMA),
		"land_rims": land["rims"],
		"land_water": land["water"], "handed": handed, "reads": reads,
		"warps": Deforms.told(), "funcs": ", ".join(PackedStringArray(Formula.FUNCS.keys())), "fields": SoundField.told(),
		"airs": AirField.told(), "cloud_fields": Cumulus.told(), "cloudscapes": Cloudscape.told(), "cloudscape_fields": Cloudscape.told_fields(), "ray_fields": SunAir.told_fields(SunAir.RAYS), "bow_fields": SunAir.told_fields(SunAir.BOW), "lands": AirField.told(AirField.LAND_PREFIX), "skies": AirField.told(SkyField.PREFIX),
		"nets": LineNet.told(), "net_fields": each.call(LineNet.FIELDS),
		"tile": roundi(Tiles.ACROSS), "tiles_most": Tiles.MOST, "sky_colors": sky["colors"], "sky_numbers": sky["numbers"],
		"land_shapes": "; ".join(shapes), "land_numbers": land["own"], "land_mounds": land["mounds"],
		"land_torn": land["torn"], "torn_colors": land["torn_colors"], "torn_most": land["torn_most"],
		"mounds_most": land["mounds_most"], "land_beyond": land["beyond"], "land_colors": land["colors"],
		"land_paint": land["paint"],
		"palettes": ColorSets.told(), "own_sets": own, "has_own_sets": not own.is_empty(), "parts_most": TieredProps.PARTS_MOST,
			"colors_most": ColorSets.MOST})


# --- standing --------------------------------------------------------------------------------------

## The box most of what stands fills (meters, [method most_stand_in]), an empty box before anything does: what a camera circles.
func stood_box() -> AABB:
	return stood.get("framed", AABB()) if not stood.is_empty() else AABB()


## The water what stands is in ([Ebb]), null for none.
func stood_ebb() -> Ebb:
	return stood.get("ebb") as Ebb


## What glows in what stands seen from above ([method glow_of]: `{image, rect}`), {} before anything stands or where nothing
## glows.
func glow_below() -> Dictionary:
	var glow: Variant = stood.get("glow") if not stood.is_empty() else null
	return glow if glow is Dictionary else {}


## What glows below seen from above, its picture ([method glow_below]'s `image`), null before anything stands.
func glow_image() -> Image:
	return glow_below().get("image") as Image


## ...and the ground it covers (m), empty before anything stands.
func glow_rect() -> Rect2:
	var r: Variant = glow_below().get("rect")
	return r if r is Rect2 else Rect2()


## How high what stands reaches over each place, smoothed ([Skyline]); null before anything stands.
func skyline() -> Skyline:
	return stood.get("skyline") as Skyline if not stood.is_empty() else null


## The streets what stands was laid along ([method streets_of]), none before anything stands.
func streets() -> Array:
	return stood.get("streets", []) if not stood.is_empty() else []


## The sky what stands is under as its file names it ([SkyField]), {} for none or before anything stands.
func episode_sky() -> Dictionary:
	return stood.get("sky", NO_SKY) if not stood.is_empty() else NO_SKY


const NO_SKY := {}


## The land what stands is on, null where there is none or before anything stands.
func land_under() -> Landform:
	return stood.get("landform") as Landform if not stood.is_empty() else null


## All of what stands as [method built] answers it, {} before anything does: the same one as long as it stands.
func what_stands() -> Dictionary:
	return stood


# The city lit as the Environment card says, its lengths what stands draws them at.
func _light_city() -> void:
	_lights.lit(Surroundings.city_lights_of(_env, stood.get("city_lights", {}), float(stood.get("scale", 0.0))),
		_env.get("lights", {}))


## The ribbon the world is bent onto, null where its ground is level.
func ribbon_under() -> Ribbon:
	return stood.get("ribbon") as Ribbon if not stood.is_empty() else null


## The stretches of the world with an hour and a weather of their own ([Climes]), null before anything stands.
func climes_over() -> Climes.Stood:
	return stood.get("climes") as Climes.Stood if not stood.is_empty() else null


## The world seen through the ribbon's back, as [method built] answers one; {} where there is none.
func world_through() -> Dictionary:
	return stood.get("through", NO_SKY) if not stood.is_empty() else NO_SKY


## How far off an eye has something to see (m): the land's reach, 0 where what stands is one tile with nothing past it.
func world_reach() -> float:
	return float(stood.get("reach", 0.0)) if not stood.is_empty() else 0.0


## The ways a camera goes through what stands ([method Passes.of]), {} for none.
## They are handed as a hand has them ([member _cuts]), the same ones until that or what stands changes; what stands is left be.
func world_passes() -> Dictionary:
	var said: Dictionary = stood.get("passes", {}) if not stood.is_empty() else {}
	if _cuts.is_empty() or not said.has("list"):
		return said
	if not is_same(said, _passes_of):
		_passes_of = said
		_passes = said.merged({"list": Thirds.over(Cuts.over(said["list"], _cuts), _cuts)}, true)
	return _passes


# A hand's own of the episode's shots, as `doc` has them where a card stands beside ([CameraList]), else as the episode keeps
# them.
func _take_shots(doc: Dictionary) -> void:
	var block := DataPath.record(doc.get(Cuts.KEY))
	var how: Variant = block.get("rows") if block.get("folder") == _dir else null
	if how == null and not _dir.is_empty():
		how = DataPath.record(EpisodeOwn.held(_dir).get("rows")).get(Cuts.TUNED)
	if DataPath.record(how) != _cuts:
		_cuts = DataPath.record(how).duplicate(true)
		_passes_of = {}


## How what stands moves over the show ([WorldMoves]), null where it stands still or before anything stands.
func world_moved() -> WorldMoves.Moved:
	return stood.get("moved") as WorldMoves.Moved if not stood.is_empty() else null


## Adds to [param city] (what stands as [method built] answers it, on the worker that built it) how it moves ([WorldMoves],
## `moved`), the line it is set on, drawn under it (`line`, [ConveyedDrawn]), and its vignettes (`vignettes`, [VignettesDrawn]),
## as [param said] (its file, read) writes them; their things played by [param makes] for the plan at [param plan], in role
## [param role].
static func moved_of(city: Dictionary, said: Variant, plan: String, makes: Dictionary, role: String, seed: int) -> void:
	var world := DataPath.record(DataPath.record(said).get("world"))
	var line := Conveyed.of(world.get("line"))
	var moved := WorldMoves.of(world.get("moves"), line)
	if moved != null:
		city["moved"] = moved
	var vignettes := Vignettes.of(world.get("vignettes"))
	if (line == null and vignettes.is_empty()) or not city.get("root") is Node3D:
		return
	var plan_d: Variant = JSON.parse_string(FileAccess.get_file_as_string(plan)) if FileAccess.file_exists(plan) else null
	var adds: Array = DataPath.record(plan_d).get("adds", []) if DataPath.record(plan_d).get("adds") is Array else []
	if line != null:
		var drawn := ConveyedDrawn.built(line, makes, adds, role, seed)
		(city["root"] as Node3D).add_child(drawn.holder)
		city["line"] = drawn
	if not vignettes.is_empty():
		var seen := VignettesDrawn.built(vignettes, makes, adds, role, seed)
		(city["root"] as Node3D).add_child(seen.holder)
		city["vignettes"] = seen


## What plays in the place of [param said] (its file, drawn) by the show's clock alone, stood in [param city] beside its rows,
## each with a `tick`: figures of light on its ground ([LaserShow]), rivers of vapor over it ([VaporStream]), its fountains
## ([Fountain]).
static func playing_of(city: Dictionary, said: Variant, seed: int) -> void:
	if not city.get("root") is Node3D:
		return
	var world := DataPath.record(DataPath.record(said).get("world"))
	var scale := TrueLengths.scale_of(said)
	var all := LaserShow.shows(world, city, seed, DataPath.record(said).get("distributions", [])) \
		+ VaporStream.streams(world, Courses.of(DataPath.record(said).get("courses", []), seed)) \
		+ Fountain.fountains(world, 1.0 / scale if scale > 0.0
		else 0.01)
	for n: Node3D in all:
		(city["root"] as Node3D).add_child(n)
	if not all.is_empty():
		city["playing"] = all


# What stands where the show's clock at [param t] has it (of a show [param length] seconds long), and its line with it.
func _move(t: float, length: float) -> void:
	if stood.is_empty() or not is_instance_valid(stood.get("root")):
		return
	var moved := world_moved()
	var pose := moved.at(t, length) if moved != null else Transform3D.IDENTITY
	if moved != null:
		(stood["root"] as Node3D).transform = pose
	var line := stood.get("line") as ConveyedDrawn
	if line != null:
		line.posed(t, length, pose)
	var vignettes := stood.get("vignettes") as VignettesDrawn
	if vignettes != null:
		vignettes.posed(t, length)
		if _state != null:
			_state.give_way(Vector2(vignettes.way.x, vignettes.way.y), vignettes.way.z, vignettes.way.w)


## How much steeper each spiral of [param file]'s cameras is flown to go over every copy of [param placed] that stands still
## ([method Passes.lifts_of]); {} where none is a spiral.
static func lifts_of(file: Variant, placed: Array[Distribution.Placed], land: Landform) -> Dictionary:
	var world: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	if not Passes.has_spiral(world):
		return {}
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	for p in placed:
		for j in p.count() if not p.moving else 0:
			var lo := Vector3((p.at[j].x - p.size[j].x * 0.5) * 0.01, p.bottom[j] * 0.01, (p.at[j].y - p.size[j].z * 0.5) * 0.01)
			lows.append(lo)
			highs.append(lo + Vector3(p.size[j].x, p.size[j].y, p.size[j].z) * 0.01)
	return Passes.lifts_of(world, lows, highs, land)


## Adds to [param out], what stands as [method built] answers it, what the round forms [param forms] of [param file] make of it,
## on its land [param land]: the ways through it, and the place its cameras go round taking in each solid form, where the file
## does not say ([method look_of]).
static func shaped(out: Dictionary, file: Variant, forms: Array[RoundForm], land: Landform) -> void:
	var world: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	if world is Dictionary:
		out["passes"] = Passes.of((world as Dictionary).get("passes"), forms, land, out.get("lanes", []),
			out.get("lifts", {}), Ebb.of(file))
		out["ebb"] = Ebb.of(file)
	if not forms.is_empty() and land == null:
		out["afloat"] = true
	for f in forms:
		for k: String in ["box", "framed"] if not f.hollow and not look_of(file).has_area() else ["box"]:
			var b: AABB = out[k]
			out[k] = b.merge(f.box()) if b.size.length() > 0.0 else f.box()


## The episode up now (its `table` block's folder and seed) or the note's makes changed: its file and plan watched, and what
## stands built again.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	# its lights as the Environment card has them, at once
	if changed.has("environment") or _env.is_empty():
		_env = Surroundings.sanitize(doc.get("environment", {}))
		_light_city()
	if changed.has(DistributionsCard.KEY):
		_card = DataPath.record(doc.get(DistributionsCard.KEY))
		_due = true
	if changed.has(RoutinesCard.KEY):
		_routines = DataPath.record(DataPath.record(doc.get(RoutinesCard.KEY)).get("rows"))
		_due = true
	if changed.has(SmallAgent.BLOCK):
		_agents = SmallAgent.list_of(doc)
		_due = true
	if changed.has(Cuts.KEY):
		_take_shots(doc)
	if not (changed.has("table") or changed.has("parts") or changed.has("format")):
		return
	var told := DataPath.record(doc.get("table"))
	# a document that says nothing of the episode (one handed again as the show is sought) leaves the city standing as it is
	if not told.has("dir"):
		return
	_seed = int(told.get("seed", _seed))
	var dir := String(told.get("dir", ""))
	if dir != _dir:
		FileWatch.unwatch("", self)
		_dir = dir
		if not dir.is_empty():
			for f: String in [String(setting("file")), "plan.json", Creatures.FILE]:
				FileWatch.watch(dir.path_join(f), self, func(_path: String) -> void:
					_due = true
					# (a standing agent moved is moved at once, paused or not; anything else waits for the show to go on)
					_restand(true))
		_take_shots(doc)
	_due = true


func took_parts() -> void:
	var who: Object = format.answerer("sky_now")
	_sky_now = Callable(who, "sky_now") if who != null else Callable()
	_key_now = Callable(who, "key_light") if who != null and who.has_method("key_light") else Callable()
	var winds: Object = format.answerer("weather_plan")
	_weather = Callable(winds, "weather_plan") if winds != null else Callable()
	var shots: Object = format.answerer("shown_shots")
	_shots = Callable(shots, "shown_shots") if shots != null else Callable()


func settings_changed() -> void:
	_due = true


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_land()
	# (a session begun while it is built has been told of no wait yet)
	if _task >= 0:
		format.feed.wait_for(WAIT_FOR, true)
		Workers.serve()
	if _due:
		_due = false
		_restand()
	var t := format.feed.whole_time() if format.feed != null else 0.0
	_move(t, format.feed.own_length() if format.feed != null else 0.0)
	_lights.tick(t)


## What stands told of the moment as this frame draws it: the eye and the sun are where parts after this one put them.
func once_placed(_delta: float) -> void:
	var t := format.feed.whole_time() if format.feed != null else 0.0
	if _trail != null:
		var shots := _shots.call() as ShownShots if _shots.is_valid() else null
		_trail.tick(t, shots)
		if shots != null and not is_same(shots, _billed):
			_count.call_deferred(shots)
	if _state != null:
		if _sky_now.is_valid():
			var sky := _sky_now.call() as SkyLook
			if not is_same(sky, _under):
				_under = sky
				_state.under(sky)
				var key := _key_now.call() as DirectionalLight3D if _key_now.is_valid() else null
				_state.cast_by(key)
				if key != null and _hangs:
					SunReach.hung_over(key)
		_shade_near(t)
		var length := format.feed.own_length() if format.feed != null else 0.0
		var through := format.feed.gone() if format.feed != null else 0.0
		var eye := format.world_camera.global_position if not _acting.is_empty() and format.world_camera != null else Vector3.ZERO
		for a in _acting:
			a.tick(t, through, eye, length)
		for c in _cycling:
			c.tick(t, format.world_camera)
		for m in _mirrors:
			m.at_time(t)
			m.tick(format.world_camera)
		for n: Node3D in stood.get("playing", []):
			n.call(&"tick", t, through)
		var blowing := _weather.call() as Weather.Plan if _weather.is_valid() else null
		_state.tick(t, through, blowing)
		ShowState.tell_lens(blowing, t, format.world_camera)


# The sun's shadows as far as the shot shown at [param t] needs them ([method SunReach.of]).
func _shade_near(t: float) -> void:
	var key := _key_now.call() as DirectionalLight3D if _key_now.is_valid() else null
	var shots := _shots.call() as ShownShots if _shots.is_valid() else null
	if key == null or shots == null or not key.shadow_enabled:
		return
	var eye := shots.eye.call(t) as EyeShot
	if eye != null:
		_state.cast_within(key, SunReach.of(eye, shots.aspect), _hangs)


# [param rows] with where each stands left out: what a move of one changes nothing else of.
static func _placeless(rows: Array) -> Array:
	var out: Array = []
	for r: Dictionary in rows:
		var c := r.duplicate(true)
		c.erase("layout")
		c["law"] = (c["law"] as Array).filter(func(l: Dictionary) -> bool: return String(l["name"]) == "size")
		out.append(c)
	return out


# Each standing agent of [param now] moved from where [param was] had it, its figure moved there at once (the place's file at
# [param path] says its scale). False where one cannot be (none built, or another agent).
func _moved_standing(was: Array, now: Array, path: String) -> bool:
	if was.size() != now.size():
		return false
	var scale := TrueLengths.scale_of(JSON.parse_string(FileAccess.get_file_as_string(path)), _dir) if not path.is_empty() \
		else 0.0
	var per := 1.0 / scale if scale > 0.0 else 1.0
	for i in now.size():
		var a: Dictionary = was[i]
		var b: Dictionary = now[i]
		if a["key"] != b["key"]:
			return false
		var at_a: Array = a["layout"]["at"]
		var at_b: Array = b["layout"]["at"]
		var laws := func(r: Dictionary, n: String) -> float:
			for l: Dictionary in r["law"]:
				if String(l["name"]) == n:
					return float(l["formula"])
			return 0.0
		var turn := deg_to_rad(float(laws.call(b, "turn")) - float(laws.call(a, "turn")))
		var by := Vector3(float(at_b[0]) - float(at_a[0]), float(laws.call(b, "lift")) - float(laws.call(a, "lift")),
			float(at_b[1]) - float(at_a[1])) * per
		if by == Vector3.ZERO and turn == 0.0:
			continue
		var acting: LivingFigures = null
		for f in _acting:
			if is_instance_valid(f) and String(f.name).begins_with(String(b["key"])):
				acting = f
		if acting == null:
			print("ghost: %s is not stood yet - the place is built again to move it" % String(b["key"]))
			return false
		acting.moved(Transform3D(Basis(Vector3.UP, turn), by))
	return true


## Built again from the episode's file as it is now, where anything it is built from changed since it last was.
func _restand(only_moves := false) -> void:
	var path := _dir.path_join(String(setting("file"))) if not _dir.is_empty() else ""
	var plan := _dir.path_join("plan.json") if not _dir.is_empty() else ""
	var set_part := format.part_by("set")
	var makes: Variant = set_part.setting("makes") if set_part != null else {}
	var was := _standing
	_standing = StandingBody.rows_of(SmallAgent.in_use(_agents, _seed) + SmallAgent.in_use(Creatures.of(_dir)))
	var stamps := [path, FileWatch.stamp(plan) if not plan.is_empty() else "", makes, _seed, _card.get("sets", {}),
		_card.get("rows", {}), _routines, _placeless(_standing)]
	var key := str([path, FileWatch.stamp(path) if not path.is_empty() else "", FileWatch.stamp(plan) if not plan.is_empty()
		else "", makes, _seed, _card.get("sets", {}), _card.get("rows", {}), _routines, _standing])
	if key == _for:
		return
	# (a standing agent only moved or turned: its figure is moved where it stands, nothing built again; while the place is still
	# being built, once it stands)
	var still := str(stamps) + str(FileWatch.stamp(path) if not path.is_empty() else "")
	if still == _still_for and _task >= 0:
		_standing = was
		_due = true
		return
	if still == _still_for and _moved_standing(was, _standing, path):
		_for = key
		_due = false
		return
	if still != _still_for and not _still_for.is_empty() and _placeless(was) == _placeless(_standing) and was != _standing:
		print("ghost: a standing agent moved, but what else the place is built from changed too - it is built again")
	if only_moves:
		_standing = was
		return
	_still_for = still
	_for = key
	if path.is_empty() or not FileAccess.file_exists(path):
		_put({})
		return
	_build(path, plan, makes if makes is Dictionary else {}, _seed)


# A SESSION'S END LETS NOTHING GO ([method FormatPart.release]): the part outlives it, and the next session is told only what
# changed, so what stands stands on and what is being built goes on being built for it. It goes with the part.
func _exit_tree() -> void:
	_let_go()
	FileWatch.unwatch("", self)


## What is being built let go, never waited for ([Workers.release]): the worker frees what it built once nobody is left to take
## it.
func _let_go() -> void:
	if _task >= 0:
		var root: Variant = null
		_drop_lock.lock()
		_box["dropped"] = true
		if _box.has("city"):
			root = (_box["city"] as Dictionary).get("root")
		_drop_lock.unlock()
		if root is Node and is_instance_valid(root):
			(root as Node).free()
		Workers.release(_task)
	_task = -1
	if format != null and format.feed != null:
		format.feed.wait_for(WAIT_FOR, false)


func _build(path: String, plan: String, makes: Dictionary, seed: int) -> void:
	if _task >= 0:
		_let_go()
	_box = {}
	var box := _box
	var role := String(setting("role"))
	var tiers := String(setting("tiers"))
	var card := _card.duplicate(true)
	var routines := _routines.duplicate(true)
	var standing := _standing.duplicate(true)
	var made := func() -> void:
		var city := built(path, plan, makes, seed, role, tiers, DataPath.record(card.get("sets")),
			DataPath.record(card.get("rows")), routines, standing)
		var said: Variant = TrueLengths.read(path)
		city["cracks"] = HeardSpots.cracks_of(said)
		moved_of(city, said, plan, makes, role, seed)
		playing_of(city, said, seed)
		city["tolls"] = Tolls.of(Soundscape.of_table({"sound": SoundField.sounds_of(said, seed,
			{Routines.TUNED: TrueLengths.tuned(routines, said)})},
			seed)["sound"], seed)
		_drop_lock.lock()
		box["city"] = city
		var gone := box.has("dropped")
		_drop_lock.unlock()
		if gone and city.get("root") is Node:
			(city["root"] as Node).free()
	if (ShowFeed.render_waits() and not away_in_tests) or not format.is_inside_tree():
		made.call()
		_task = -2
		_land()
		return
	format.feed.wait_for(WAIT_FOR, true)
	_task = WorkerThreadPool.add_task(made, true, "distributions")


## The distributions of the file at [param path] built off the tree for the episode whose plan is at [param plan], each member
## played by its make among [param makes], drawn with [param seed], the author's sets of colors [param own_sets] over its own and
## its rows and its routines as a hand has them ([param how], [method Distribution.tuned]; [param routines], [Routines]), and
## [param standing] rows of its own for the small agents that stand ([StandingBody]): `{root,
## box, count, problems}`. A worker's.
static func built(path: String, plan: String, makes: Dictionary, seed: int, role := "member", tiers_key := "land",
		own_sets: Dictionary = {}, how: Dictionary = {}, routines: Dictionary = {}, standing: Array = []) -> Dictionary:
	# (the rows of those that stand are written as the file is, in its true lengths)
	var file: Variant = TrueLengths.drawn(StandingBody.into(JSON.parse_string(FileAccess.get_file_as_string(path))
		if FileAccess.file_exists(path) else null, standing), path.get_base_dir())
	routines = TrueLengths.tuned(routines, file)
	var plan_d: Variant = JSON.parse_string(FileAccess.get_file_as_string(plan)) if FileAccess.file_exists(plan) else null
	var adds: Array = (plan_d as Dictionary).get("adds", []) if plan_d is Dictionary \
		and (plan_d as Dictionary).get("adds") is Array else []
	var place := SharedPlace.whole(file, adds, makes, seed, path.get_base_dir(), role)
	if place.has("lacks"):
		push_warning("ghost: DistributedPart - %s" % place["lacks"])
	file = place["file"]
	makes = place["makes"]
	seed = place["seed"]
	if not staged:
		return _plain(file, adds, makes, seed, role, tiers_key, own_sets, how, routines)
	# (the world seen through a ribbon's back is worked as this one is, beside it, with a number of its own)
	var other: Variant = (file as Dictionary).get("through") if file is Dictionary else null
	var worlds: Array = [{"at": "", "file": file, "seed": seed, "through": false}]
	if other is Dictionary:
		worlds.append({"at": "through/", "file": other, "seed": hash([seed, "through"]), "through": true})
	var from := Time.get_ticks_msec()
	var made := CityStages.built(worlds, adds, makes, role, tiers_key, own_sets, how, routines)
	var out: Dictionary = made[""]
	var beyond: Dictionary = made.get("through/", {})
	if (out.is_empty() or other is Dictionary and beyond.is_empty()) and not Workers.quitting:
		# (never an empty place where a city should be, and never without a word)
		CityStages.let_go(made)
		out = _plain(file, adds, makes, seed, role, tiers_key, own_sets, how, routines)
		var why := "built in one piece: the stages %s came to nothing" % ", ".join((made["graph"] as KeptStages).undone)
		(out["problems"] as PackedStringArray).append(why)
		push_warning("ghost: DistributedPart - %s" % why)
		return out
	if not beyond.is_empty() and not out.has("ribbon"):
		(beyond["root"] as Node).free()
	elif not beyond.is_empty():
		beyond["eye"] = WindowEye.of((other as Dictionary).get("eye"), beyond["lanes"] as Array, beyond.get("ribbon") as Ribbon)
		out["through"] = beyond
	var graph: KeptStages = made["graph"]
	out["graph"] = graph
	var slow := graph.took.keys()
	slow.sort_custom(func(a: String, b: String) -> bool: return int(graph.took[a]) > int(graph.took[b]))
	var why := String(made.get("why", ""))
	print("ghost: a city stood in %.1f s: %d of its stages made, %d opened; longest %s%s"
		% [(Time.get_ticks_msec() - from) * 0.001,
		graph.made.size(), graph.opened.size(), ", ".join(slow.slice(0, 4).map(func(k: String) -> String:
			return "%s %.1f s" % [k, int(graph.took[k]) * 0.001])), "; " + why if not why.is_empty() else ""])
	if graph.to_keep() > 0 or not graph.opened.is_empty():
		out["keeps"] = CityStages.keep.bind(graph)
	return out


## [method built] in one piece, nothing kept.
static func _plain(file: Variant, adds: Array, makes: Dictionary, seed: int, role: String, tiers_key: String,
		own_sets: Dictionary, how: Dictionary, routines: Dictionary) -> Dictionary:
	var out := _stood(file, adds, makes, seed, role, tiers_key, own_sets, how, routines)
	var other: Variant = (file as Dictionary).get("through") if file is Dictionary else null
	if other is Dictionary and out.has("ribbon"):
		var beyond := _stood(other, adds, makes, hash([seed, "through"]), role, tiers_key, own_sets, how, {}, true)
		beyond["eye"] = WindowEye.of((other as Dictionary).get("eye"), beyond["lanes"] as Array, beyond.get("ribbon") as Ribbon)
		out["through"] = beyond
	return out


## Distributions [param file] (parsed) built, their members played by what [param makes] holds for the plan's [param adds]; the
## rest as [method built] has it.
static func _stood(file: Variant, adds: Array, makes: Dictionary, seed: int, role: String, tiers_key: String,
	own_sets: Dictionary,
		how: Dictionary, routines: Dictionary, seen_through := false) -> Dictionary:
	var problems := Distribution.problems(file, PackedStringArray(), null, seen_through)
	var courses := Courses.of((file as Dictionary).get("courses", []) if file is Dictionary and problems.is_empty() else [], seed)
	var sets := ColorSets.of((file as Dictionary).get("colors") if file is Dictionary else null, own_sets)
	var rows := Routines.on_rows(Distribution.tuned(Distribution.rows_of(file) if problems.is_empty() else [], how),
		Routines.runs_of(file, routines))
	rows = Passes.faced(rows, DataPath.record(file).get("world"))
	var notes := PackedStringArray()
	var land_spec := AirField.land_of(file, seed, LAND_COLOR, notes)
	var tiles := Distribution.tiles_of(file)
	var tiers := WorldTiers.for_place(tiers_key, DataPath.record((file as Dictionary).get("world"))) if tiles > 0 else {}
	var thin: Array = tiers.get("thin", [])
	var world: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	var ribbon := Ribbon.of((world as Dictionary).get("ribbon")) if world is Dictionary and problems.is_empty() else null
	if ribbon != null:
		# (a camera comes near any of it, however far along it lies)
		tiers = WorldTiers.of(tiers_key).duplicate(true)
		tiers["blocks"] = RIBBON_BLOCK
		# (...and looks along it, the farthest of it in the middle of the frame: kept until it is under a pixel)
		var last: Dictionary = (tiers["draws"] as Array).back()
		last["until"] = float(last["until"]) * RIBBON_FAR
		thin = []
	var root := Node3D.new()
	root.name = "Distributed"
	var builds := {}
	var boxes := {}
	var names := {}
	var variants := Distribution.variants_of(rows)
	for vk: String in variants:
		var v: Dictionary = variants[vk]
		var choice := PropMakes.make_for(String(v["thing"]), makes, adds, role)
		var sp := PropMakes.spec(role, choice, seed) if not choice.is_empty() else {}
		if sp.is_empty():
			continue
		var thing := Distribution.left_out((sp["thing"] as Dictionary).duplicate(true), v.get("without", PackedStringArray()))
		if v.has("massing"):
			var whole := Props.sanitize({"things": [thing], "materials": sp["materials"]}, ["#ffffff"])
			if (whole["things"] as Array).is_empty():
				continue
			var as_made := Props.build((whole["things"] as Array)[0], whole["materials"], hash([seed, vk]), false, true)
			(as_made["node"] as Node).free()
			thing = Massing.of(thing, sp["materials"], (as_made["size"] as AABB).size * 100.0, v["massing"], float(v["f"]),
				hash([seed, vk, "massing"]))
		thing["warps"] = ((thing.get("warps", []) as Array) if thing.get("warps") is Array else []) + (v["warps"] as Array)
		var safe := Props.sanitize({"things": [thing], "materials": InstancedProps.drawable(sp["materials"], v.has("clear"))},
			["#ffffff"])
		if (safe["things"] as Array).is_empty():
			continue
		var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, vk]), false, true)
		if InstancedProps.meshes_of(b).is_empty():
			problems.append("%s: %s has no part a copy can draw" % [vk.get_slice("#", 0), v["thing"]])
		if thing.has("legs"):
			b["legs"] = thing["legs"]
		builds[vk] = b
		boxes[vk] = b["size"]
		if LevelGround.built(sp["materials"]):
			boxes[LevelGround.TOLD + vk] = true
			boxes[Kerbside.DOOR + vk] = Kerbside.door_of(b["size"], InstancedProps.meshes_of(b))
		if v.has("crosses"):
			boxes[Bridging.TOLD + vk] = Bridging.told_of(b["size"], InstancedProps.meshes_of(b), thing.get("bridge"))
		var holds := LineNet.holds_of(thing.get("holds"), b)
		if holds.size() > 0:
			boxes[LineNet.HOLDS + vk] = holds
		if v.has("hung_on"):
			boxes[WallSpots.TOLD + vk] = WallSpots.fronts_of(b["size"], InstancedProps.meshes_of(b))
		names[vk] = String(thing.get("name", ""))
	var land: Landform = null
	if not land_spec.is_empty():
		# (the city is what its own layouts stood: a wood over every tile is not where it ends)
		var own := rows.filter(func(r: Dictionary) -> bool: return (r.get("tiles", []) as Array).is_empty())
		land = Landform.of(land_spec, seed, city_reach(Distribution.work(own, boxes, seed)) if float(land_spec.get("flat", 0.0))
			<= 0.0 and ribbon == null else 100.0, Tiles.reach(tiles) if tiles > 0 else 0.0, courses,
			ribbon.strip() if ribbon != null else Rect2(), ribbon.least() if ribbon != null else -INF)
	var grades := Grades.cut(land, courses)
	var grown := RoadStrips.graded((file as Dictionary).get("roads") if file is Dictionary else null, rows, land, seed, courses,
		grades)
	if ribbon != null and land != null:
		ribbon.sides = land.sides(ribbon.from, ribbon.to, Ribbon.SIDES)
	var forms := RoundForm.of((world as Dictionary).get("forms") if world is Dictionary and problems.is_empty() else null, seed)
	var placed := Distribution.work(rows, boxes, seed, land, tiles, thin, sets, courses, ribbon.strip() if ribbon != null
		else Rect2(), grown, grades.bores, forms, (file as Dictionary).get("roads") if file is Dictionary else null)
	if ribbon != null:
		for i in placed.size():
			for vk: String in placed[i].copies:
				var copies: InstancedProps.Copies = placed[i].copies[vk]
				# (nothing's foot comes out of the band's back, however deep it is let into its ground: a wide flat one's
				# ends stand lower than its middle on a band that bends)
				copies.own = HungCloth.turned(copies)
				var foot := minf((boxes[vk] as AABB).position.y, 0.0) if boxes.get(vk) is AABB else 0.0
				for j in copies.count():
					var up := copies.xforms[j].basis.y.length()
					copies.xforms[j].origin.y = maxf(copies.xforms[j].origin.y, ribbon.least() * FOOT_IN * 0.01 - foot * up)
					copies.xforms[j] = ribbon.hung(copies.xforms[j]) if bool((rows[i] as Dictionary).get("outside", false)) \
						else ribbon.bent(copies.xforms[j])
	var box := AABB()
	var first := true
	var count := 0
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	var round_lows := PackedVector3Array()      # what is laid over every tile, out past the city
	var round_highs := PackedVector3Array()
	var faces := {}
	var ways := {}
	var minding := {}
	# (every row going about the streets laid first and worked together: one row's walkers mind another's cars)
	var on_streets: Array = []
	for i in placed.size() if ribbon == null else 0:
		var p: Distribution.Placed = placed[i]
		if not p.moving or p.copies.is_empty():
			continue
		var laid := Movers.laid(p.ways, p.way_up, land, p.way_wide,
			Grades.Carried.new(Distribution.spans_of(placed), grades.bores))
		laid["wide"] = p.way_wide
		laid["picture"] = ImageTexture.create_from_image(Movers.picture(laid["places"]))
		ways[p.key] = laid
		var goes := {}
		for member: Dictionary in rows[i]["members"]:
			goes[String(member["thing"])] = float(member.get("goes", 1.0))
		on_streets.append({"key": p.key, "placed": p, "moves": rows[i]["moves"], "ways": laid, "boxes": boxes, "goes": goes,
			"seed": hash([seed, p.key])})
		minding[p.key] = {}
	minding.merge(Movers.among_all(on_streets, hash([seed, "the streets"])), true)
	var look := look_of(file)
	for i in placed.size():
		var p: Distribution.Placed = placed[i]
		var row: Dictionary = rows[i]
		for msg in p.problems:
			problems.append("%s: %s" % [p.key, msg])
		for vk: String in p.copies if not (row.get("acts") is Dictionary and not p.moving) else {}:
			var shadows := bool(row.get("shadows", true))
			var far := float(row.get("far", 0.0))
			var node: Node3D
			if p.moving and ribbon != null:
				problems.append("%s: nothing goes about on a ribbon's ground: left out" % p.key)
				continue
			if p.moving:
				if not faces.has(vk):
					faces[vk] = TieredProps.faces_of(builds[vk],
						(p.copies[vk] as InstancedProps.Copies).parts.keys().slice(0, TieredProps.PARTS_MOST))
				if not ways.has(p.key):
					var laid := Movers.laid(p.ways, p.way_up, land, p.way_wide,
						Grades.Carried.new(Distribution.spans_of(placed), grades.bores))
					laid["wide"] = p.way_wide
					laid["picture"] = ImageTexture.create_from_image(Movers.picture(laid["places"]))
					ways[p.key] = laid
					var goes := {}
					for member: Dictionary in row["members"]:
						goes[String(member["thing"])] = float(member.get("goes", 1.0))
					minding[p.key] = Movers.among(p, row["moves"], laid, boxes, goes, hash([seed, p.key]))
				var others: Dictionary = minding[p.key]
				var acts := DataPath.record(row.get("acts"))
				node = Movers.drawn(faces[vk], boxes[vk], p.copies[vk], row["moves"], ways[p.key], hash([seed, vk]), shadows, far,
					LivingFigures.gait(String(acts.get("figure", ""))) if not acts.is_empty() else LeggedWalk.of(faces[vk],
						(builds[vk] as Dictionary).get("legs"), 0.01, Movers.foot_of(boxes[vk])),
						float(acts.get("ghost", 0.0)), {"picture": others["picture"], "lines": others["by"][vk]}
							if not others.is_empty() else {})
				if acts.has("with"):
					Movers.peopled(node, faces[vk], boxes[vk], p.copies[vk], row["moves"], ways[p.key], hash([seed, vk]), shadows,
						far,
						acts, {"picture": others["picture"], "lines": others["by"][vk]} if not others.is_empty() else {})
			elif tiers.is_empty():
				node = InstancedProps.drawn(builds[vk], p.copies[vk], shadows, far)
			else:
				if not faces.has(vk):
					faces[vk] = TieredProps.faces_of(builds[vk],
						(p.copies[vk] as InstancedProps.Copies).parts.keys().slice(0, TieredProps.PARTS_MOST))
				node = TieredProps.drawn(builds[vk], faces[vk], p.copies[vk], tiers, shadows, far)
			HungCloth.tell_far(node, InstancedProps.meshes_of(builds[vk]), ribbon != null)
			Wanders.tell(node, row.get("wanders"))
			var lights := RowLights.of(row.get("light"), p.copies[vk], boxes[vk]) if not p.moving else null
			CityLights.tell(node, row)
			CityLights.tell(lights, row)
			if lights != null:
				root.add_child(lights)
				RowMirrors.shown(node)
			var mirrors := RowMirrors.of(p.key, row.get("mirrors"), p.copies[vk], boxes[vk]) if not p.moving else null
			if mirrors != null:
				root.add_child(mirrors)
			var bubbles := Bubbled.of(p.key, row.get("bubbles"), p.copies[vk], boxes[vk], p.share_of(vk)) if not p.moving \
				else null
			if bubbles != null:
				root.add_child(bubbles)
			node.name = "%s %s %s" % [p.key, vk.get_slice("#", 1), vk.get_slice("#", 2)]
			# what its lights are told by: the member it plays, its make's name, its brightest copy, how many ([CityLights])
			var copies: InstancedProps.Copies = p.copies[vk]
			var brightest := 0.0
			for g in copies.glow:
				brightest = maxf(brightest, g)
			node.set_meta("member", vk.get_slice("#", 1))
			node.set_meta("built", vk)
			node.set_meta("name", names.get(vk, ""))
			node.set_meta("glow", brightest)
			node.set_meta("windows", bool(row.get("windows", tiles <= 0)))
			node.set_meta("copies", copies.count())
			var wakes := Layouts._v2(row, "wakes", Vector2.ZERO)
			if wakes.y > 0.0:
				for mat in CityLights.mats_of(node):
					mat.set_shader_parameter("copy_wakes", wakes)
			Routines.grow(CityLights.mats_of(node), row, copies)
			Routines.once(CityLights.mats_of(node), row, boxes[vk] if boxes.get(vk) is AABB else AABB())
			Routines.surge(CityLights.mats_of(node), row, (boxes[vk] as AABB).size.y if boxes.get(vk) is AABB else 1.0)
			Insides.tell(CityLights.mats_of(node), row)
			root.add_child(node)
			var going := Cycled.over(node, copies, boxes[vk], row["cycle"]) if row.get("cycle") is Dictionary else null
			if going != null:
				root.add_child(going)
		if row.get("acts") is Dictionary and not p.moving:
			var acting := LivingFigures.of(p, row, seed)
			if acting != null:
				root.add_child(acting)
		if p.lines != null and p.lines.count() > 0:
			root.add_child(HungLines.node_of(p, ribbon))
		if p.footing != null:
			var said := Distribution.Footing.said(row)
			var made := Distribution.Footing.prop(said)
			var safe := Props.sanitize(made, ["#ffffff"])
			var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, p.key, "footing"]), false, true)
			var under := InstancedProps.drawn(b, p.footing, bool(row.get("shadows", true)), float(row.get("far", 0.0))) \
				if tiers.is_empty() else TieredProps.drawn(b, TieredProps.faces_of(b, []), p.footing, tiers,
					bool(row.get("shadows", true)), float(row.get("far", 0.0)))
			(b["node"] as Node).free()
			under.name = "%s footing" % p.key
			for k: Array in [["member", "footing"], ["name", "footing"], ["glow", 0.0], ["windows", false],
					["copies", p.footing.count()]]:
				under.set_meta(String(k[0]), k[1])
			root.add_child(under)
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
		count += p.count()
	for vk: String in builds:
		((builds[vk] as Dictionary)["node"] as Node).free()
	var sky := SkyField.sky_of(file, seed, notes)
	var framed := most_stand_in(lows, highs, 0.02 if tiles <= 0 else 0.05)
	if look.has_area():
		framed = AABB(Vector3(look.position.x, framed.position.y, look.position.y),
			Vector3(look.size.x, framed.size.y, look.size.y))
	var out := {"root": root, "box": box, "framed": framed, "count": count, "problems": problems,
		"clouds": clouds_of(file), "skies": skies_of(file, seed), "sun_air": sun_air_of(file, seed),
			"scale": TrueLengths.scale_of(file),
			"fireworks": said_of(file, "fireworks"),
		"city_lights": said_of(file, "city_lights"), "air": AirField.elements_of(file, seed),
			"glow": glow_of(awake(placed, rows), framed)
			if ribbon == null else {},
		"skyline": Skyline.of(lows, highs, framed, framed.position.y, round_lows, round_highs) if ribbon == null
			else Skyline.along(ribbon, framed.size.y),
			"streets": streets_of(placed, framed.position.y, land), "lifts": lifts_of(file, placed, land)}
	out["lanes"] = out["streets"]      # (as they are worked, on level ground)
	if ribbon != null:
		out["ribbon"] = ribbon
		# (what its cameras go round is the stretch they look at, as it lies in space)
		var mid := look.get_center().y * 100.0 if look.has_area() else 0.0
		var span := look.size.y * 50.0 if look.has_area() else ribbon.width * 2.0
		out["framed"] = ribbon.box(mid - span, mid + span)
		out["box"] = ribbon.box(ribbon.from, ribbon.to)
		out["reach"] = maxf((out["box"] as AABB).size.length(), 1.0)
		out["streets"] = (out["streets"] as Array).map(func(line: PackedVector3Array) -> PackedVector3Array:
			var on := PackedVector3Array()
			for q in line:
				on.append(ribbon.point(q))
			return on)
		root.add_child(_hull_node(ribbon))
		if not ribbon.hung_suns.is_empty():
			root.add_child(AxisSuns.built(ribbon))
	for n in FormsDrawn.nodes(forms):
		root.add_child(n)
	shaped(out, file, forms, land)
	if not sky.is_empty():
		out["sky"] = sky
	var paved: Variant = (file as Dictionary).get("roads") if file is Dictionary else null
	if paved is Dictionary and ribbon == null and Schema.problems(paved, RoadStrips.SCHEMA, "roads").is_empty():
		root.add_child(RoadStrips.built(Schema.filled(paved, RoadStrips.SCHEMA) as Dictionary, placed, courses, land,
			grades.bores))
	var portals := RoadStrips.portals(grades.bores, grades.bore_wide, seed) if ribbon == null else null
	if portals != null:
		root.add_child(portals)
	if land != null:
		var ground := land_node(land, placed, seed, courses, ribbon, true, grades.bores)
		root.add_child(ground)
		var approaches := approach_node(land, placed, courses, ribbon, paved, grades.bores)
		if approaches != null:
			root.add_child(approaches)
		if float((land.spec.get("paint", {}) as Dictionary).get("lush", 0.0)) > 0.0:
			# (a paved road's footway lies past the edge its lane is cut to)
			var footway := float((paved as Dictionary).get("pavement", 0.0)) if paved is Dictionary else 0.0
			root.add_child(Undergrowth.node(land, ground.material_override as ShaderMaterial, 0.25 + footway, ribbon))
		if land.spec.has("water"):
			root.add_child(water_node(land, sky, ribbon, courses))
	if ribbon != null and land != null:
		out["bent"] = land
	if ribbon == null and land == null:
		out["slab"] = SlabGround.of(placed)
	if land != null and ribbon == null:
		out["landform"] = land
		out["land"] = {"image": land.image(), "rect": land.rect_m(), "low": land.near_low * 0.01, "high": land.near_high * 0.01}
		if tiles > 0:
			out["reach"] = land.rect.size.x * 0.005
	var state := ShowState.of(sky, seed, float((land.spec["water"] as Dictionary)["level"]) * 0.01 if land != null
		and land.spec.has("water") else 0.0)
	state.deepen(DataPath.at(file, ["seen", "dark"]))
	state.ebb = Ebb.of(file)
	var climes := Climes.stood(world, ribbon)
	out["climes"] = climes
	if ribbon == null:
		state.stands = FarShade.picture(FarShade.of(land, placed))
	state.wear(root, climes.seen)
	out["state"] = state
	out["trail"] = EyeTrail.of(root)
	out["bill"] = WorldBill.of(root)
	out["placed"] = stands_of(placed)
	problems.append_array(notes)
	out["problems"] = problems
	for msg in problems:
		push_warning("ghost: DistributedPart - %s" % msg)
	return out


## What [param file] says of its clouds ([method Cumulus.said]).
static func clouds_of(file: Variant) -> Dictionary:
	var seen: Variant = (file as Dictionary).get("seen") if file is Dictionary else null
	return Cumulus.said((seen as Dictionary).get("clouds")) if seen is Dictionary else {}


## The skies of cloud [param file] hangs over its place ([method Cloudscape.said]), numbered by [param seed].
static func skies_of(file: Variant, seed: int) -> Array:
	var seen: Variant = (file as Dictionary).get("seen") if file is Dictionary else null
	return Cloudscape.said((seen as Dictionary).get("skies"), seed) if seen is Dictionary else []


## The sun's rays and the rainbow [param file] says are in its air ([method SunAir.said]), numbered by [param seed].
static func sun_air_of(file: Variant, seed: int) -> Dictionary:
	return SunAir.said((file as Dictionary).get("seen") if file is Dictionary else null, seed)


## What [param file] says of its fireworks or its city's lights ([param kind]), where the Environment card does not.
static func said_of(file: Variant, kind: String) -> Dictionary:
	var seen: Variant = (file as Dictionary).get("seen") if file is Dictionary else null
	return Surroundings.said_of(kind, (seen as Dictionary).get(kind)) if seen is Dictionary else {}


## What the cameras of [param file] go round (m, x then z), as its world's `look` says; no area where it says nothing.
static func look_of(file: Variant) -> Rect2:
	var w: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	var l: Variant = (w as Dictionary).get("look") if w is Dictionary else null
	if not l is Dictionary:
		return Rect2()
	var size := clampf(float((l as Dictionary).get("size", 250.0)), 20.0, 3000.0) * 0.01
	var at := Layouts._v2(l, "at", Vector2.ZERO) * 0.01
	return Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size)


## Where every row of [param placed] that stands has its copies: `{key: {at, bottom, size, yaw}}`, as [Distribution.Placed] has
## them.
static func stands_of(placed: Array[Distribution.Placed]) -> Dictionary:
	var out := {}
	for p in placed:
		if not p.moving:
			out[p.key] = {"at": p.at, "bottom": p.bottom, "size": p.size, "yaw": p.yaw}
	return out


## The streets the layouts of [param placed] cut, each a line along the ground (meters): a point every [constant STREET_PIECE],
## each as high as the lowest copy standing near it (none near: [param floor_y]), so a street over a hill climbs it.
##
## Streets that wind ([member Distribution.Placed.winding]) are each one line from end to end, on [param land] where there is one.
static func streets_of(placed: Array[Distribution.Placed], floor_y: float, land: Landform = null) -> Array:
	var low := {}
	for p in placed:
		for j in p.count():
			if maxf(p.size[j].x, p.size[j].z) > GROUND_WIDEST:
				continue
			var c := Vector2i(floori(p.at[j].x / GROUND_CELL), floori(p.at[j].y / GROUND_CELL))
			low[c] = minf(float(low.get(c, INF)), p.bottom[j])
	var out: Array = []
	for p in placed:
		if p.winding:
			for way in Layouts.chains(p.streets):
				var line := PackedVector3Array()
				for q in way:
					line.append(Vector3(q.x * 0.01, land.height_at(q.x, q.y) * 0.01 if land != null else floor_y, q.y * 0.01))
				out.append(line)
			continue
		# (one bent round what stands in its way is one street still)
		for way in Layouts.chains(p.streets):
			var qs := PackedVector2Array([way[0]])
			for k in way.size() - 1:
				var n := maxi(1, ceili(way[k].distance_to(way[k + 1]) / STREET_PIECE))
				for i in n:
					qs.append(way[k].lerp(way[k + 1], float(i + 1) / float(n)))
			var line := PackedVector3Array()
			for q in qs:
				var c := Vector2i(floori(q.x / GROUND_CELL), floori(q.y / GROUND_CELL))
				var y := INF
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						y = minf(y, float(low.get(c + Vector2i(dx, dz), INF)))
				line.append(Vector3(q.x * 0.01, y * 0.01 if y < INF else floor_y, q.y * 0.01))
			out.append(line)
	return out


## How far the city [param placed] reaches from its middle (cm), to the corners of the box most of its copies stand in - never the
## one far larger than the rest.
static func city_reach(placed: Array[Distribution.Placed]) -> float:
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	for p in placed:
		if p.afield:
			continue
		for j in p.count():
			var half := Vector3(p.size[j].x, 0.0, p.size[j].z) * 0.5
			var at := Vector3(p.at[j].x, 0.0, p.at[j].y)
			lows.append(at - half)
			highs.append(at + half)
	var box := most_stand_in(lows, highs)
	return Vector2(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z))).length() * 1.05


## The cliffs of [param land] ([Crags]); null with none, or where it is laid on [param ribbon].
static func crags_of(land: Landform, courses: Array[Courses.Line], ribbon: Ribbon) -> Crags:
	var paint: Dictionary = land.spec.get("paint", {}) if land != null else {}
	# (what is cut smooth has no crags: its holes are drawn)
	return Crags.of(land, courses) if ribbon == null and not paint.is_empty() and float(paint["pores"]) < 0.5 else null


## The land [param land] as it is drawn: its mesh, lit as the scene is, in its colors - painted ([constant Landform.PAINT]) with
## the lanes what [param placed] stood along and the fields of the episode numbered [param seed], where it says how. A worker's.
##
## The roads along [param courses] are worn as the lanes are.
##
## On [param ribbon] it is bent onto it. Without [param mountains] they are the caller's to stand ([method ranged]).
static func land_node(land: Landform, placed: Array[Distribution.Placed] = [], seed := 0, courses: Array[Courses.Line] = [],
		ribbon: Ribbon = null, mountains := true, bores: Array[PackedVector3Array] = [],
			cliffs: Variant = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Land"
	var paint: Dictionary = land.spec.get("paint", {})
	var crags := crags_of(land, courses, ribbon)
	node.mesh = land.mesh(LAND_EVERY if land.wind <= 0.0 else 1, crags)
	if ribbon != null:
		node.mesh = ribbon.wrapped(node.mesh as ArrayMesh)
	# (a wide land's far mountains would keep a low sun off the place, as far out as shadows are drawn)
	if land.wind > 0.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if paint.is_empty():
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1.0
		mat.metallic_specular = 0.1
		node.material_override = mat
		_torn_in(node, land)
		return ranged(node, land.ranges.meshes(land, ribbon)) if mountains and land.ranges != null else node
	var mat := ShaderMaterial.new()
	mat.shader = LAND_SHADER
	var ground := Color.html(String(paint.get("ground", land.spec["color"])))
	var otherwise := {"ground": ground, "ground2": ground.lightened(0.08), "rock": Color("#77726a"), "high": ground,
		"path": ground.lerp(Color("#8a7252"), 0.75), "field": ground.lerp(Color("#c2a860"), 0.6),
		"field2": ground.lerp(Color("#6f8040"), 0.5), "field3": ground.lerp(Color("#6b5236"), 0.6),
			"growth": ground.darkened(0.45),
		"litter": ground.lerp(Color("#3a2c1a"), 0.7).darkened(0.35), "shore": Color("#6f6248")}
	for k: String in otherwise:
		mat.set_shader_parameter(k, Color.html(String(paint[k])) if paint.has(k) else otherwise[k])
	mat.set_shader_parameter("broad_size", float(paint["broad"]))
	mat.set_shader_parameter("gather", land.gather())
	mat.set_shader_parameter("bent", ribbon != null)
	for k: String in ["steep", "high_from", "worn", "field_size", "field_from", "field_to", "field_share", "furrows", "lush",
		"shade_under", "grain", "pores"]:
		mat.set_shader_parameter(k, float(paint[k]))
	mat.set_shader_parameter("field_salt", Layouts.parcel_salt(seed))
	mat.set_shader_parameter("wet", land.spec.has("water"))
	for near: bool in [true, false]:
		var worn := lanes_worn(placed, float(paint["path_width"]), courses, near, float(paint["streets"]),
			bores, land)
		if not worn.is_empty():
			_pictured(mat, "lanes" if near else "lanes_far", worn["image"], worn["rect"])
	var small := cover_of(placed, true)
	if not small.is_empty():
		_pictured(mat, "cover_near", small["image"], small["rect"])
	if float(paint["shade_under"]) > 0.0:
		var shade := cover_of(placed)
		if not shade.is_empty():
			_pictured(mat, "cover", shade["image"], shade["rect"])
	var grounds: Array = land.spec.get("grounds", [])
	var made := Aprons.of(placed, Aprons.patches(grounds, false), Aprons.lines_of(placed, courses)) if ribbon == null else {}
	if not made.is_empty():
		_pictured(mat, "grounds", made["image"], made["rect"])
		mat.set_shader_parameter("grounds_kind", mat.get_shader_parameter("grounds"))
	node.material_override = mat
	_torn_in(node, land, Aprons.of([] as Array[Distribution.Placed], Aprons.patches(grounds, true), []))
	if crags != null:
		# (near enough that their shadows are the place's own)
		var stood: Array[Mesh] = cliffs if cliffs is Array[Mesh] else crags.meshes(land)
		for m in stood:
			var part := MeshInstance3D.new()
			part.name = "Crag"
			part.mesh = m
			part.material_override = mat
			node.add_child(part, true)
	return ranged(node, land.ranges.meshes(land, ribbon)) if mountains and land.ranges != null else node


# Where [param land] is torn, the craters and the pieces over them ([TornLand]) in land [param node]: its own paint on what is
# ground, what people made of it aboard them ([param made], [method Aprons.of]), their earth on what hangs under. They cast
# shadows, the land round them or not.
static func _torn_in(node: MeshInstance3D, land: Landform, made := {}) -> void:
	var meshes := land.torn_meshes()
	for k in meshes.size():
		if meshes[k] == null:
			continue
		var part := MeshInstance3D.new()
		part.name = "%s %d" % [["Crater", "Turf", "Earth"][k % 3], k / 3]
		part.mesh = meshes[k]
		part.material_override = node.material_override
		if k % 3 == 1:
			if made.is_empty():
				ScenePack.tell_itself(part, "trodden", 0.0)
			else:
				# (its own grounds, and none of the lanes and the shade that are the land's under it)
				var own := (node.material_override as ShaderMaterial).duplicate() as ShaderMaterial
				for k2: String in ["lanes_rect", "lanes_far_rect"]:
					own.set_shader_parameter(k2, Vector4.ZERO)
				_pictured(own, "grounds", made["image"], made["rect"])
				own.set_shader_parameter("grounds_kind", own.get_shader_parameter("grounds"))
				part.material_override = own
		if k % 3 == 2:
			var mat := ShaderMaterial.new()
			mat.shader = TORN_SHADER
			var spec := land.torn[k / 3].spec
			var paint: Dictionary = land.spec.get("paint", {})
			var otherwise := TornLand.OTHERWISE.merged({"turf": paint.get("ground", land.spec["color"]),
				"stone": paint.get("rock", TornLand.OTHERWISE["stone"])}, true)
			for c: String in TornLand.COLORS:
				mat.set_shader_parameter(c, Color.html(String(spec.get(c, otherwise[c]))))
			mat.set_shader_parameter("thick", float(spec["thick"]))
			part.material_override = mat
		node.add_child(part)


## The land [param node] with its mountains [param meshes] ([method Ranges.meshes]) on it, in its own paint.
static func ranged(node: MeshInstance3D, meshes: Array[Mesh]) -> MeshInstance3D:
	for m in meshes:
		var part := MeshInstance3D.new()
		part.mesh = m
		part.material_override = node.material_override
		part.cast_shadow = node.cast_shadow
		node.add_child(part)
	return node


## All that is the land [param land] itself, in the order it is stood: its ground without its mountains, what grows on it and the
## water in it; its roads [param paved] as the file says them.
static func ground_nodes(land: Landform, placed: Array[Distribution.Placed], seed: int, courses: Array[Courses.Line],
		ribbon: Ribbon, paved: Variant, sky: Dictionary, bores: Array[PackedVector3Array] = [],
			cliffs: Variant = null) -> Array[Node3D]:
	var ground := land_node(land, placed, seed, courses, ribbon, false, bores, cliffs)
	var out: Array[Node3D] = [ground]
	var approaches := approach_node(land, placed, courses, ribbon, paved, bores)
	if approaches != null:
		out.append(approaches)
	if float((land.spec.get("paint", {}) as Dictionary).get("lush", 0.0)) > 0.0:
		# (a paved road's footway lies past the edge its lane is cut to)
		var footway := float((paved as Dictionary).get("pavement", 0.0)) if paved is Dictionary else 0.0
		out.append(Undergrowth.node(land, ground.material_override as ShaderMaterial, 0.25 + footway, ribbon))
	if land.spec.has("water"):
		out.append(water_node(land, sky, ribbon, courses))
	return out


## The roads' surface between their bridges and where they go on ([Approaches]), in the land's own path color; null with none.
static func approach_node(land: Landform, placed: Array[Distribution.Placed], courses: Array[Courses.Line], ribbon: Ribbon,
		paved: Variant, bores: Array[PackedVector3Array]) -> Node3D:
	var paint: Dictionary = land.spec.get("paint", {})
	if paint.is_empty():
		return null
	var spec: Dictionary = {}
	if paved is Dictionary and ribbon == null and Schema.problems(paved, RoadStrips.SCHEMA, "roads").is_empty():
		spec = Schema.filled(paved, RoadStrips.SCHEMA)
	var earth := Color.html(String(paint["path"])) if paint.has("path") \
		else Color.html(String(paint.get("ground", land.spec["color"]))).lerp(Color("#8a7252"), 0.75)
	return Approaches.built(Approaches.of(placed, courses, land, bores, spec, LANES_FAR), land, ribbon, spec, earth)


## Picture [param image] of the ground over [param rect] (m), handed to [param mat] as [param name] and where it lies as [param
## name]`_rect`.
static func _pictured(mat: ShaderMaterial, name: String, image: Image, rect: Rect2) -> void:
	var texture := ImageTexture.create_from_image(image)
	MadeOf.tell(texture, image)
	mat.set_shader_parameter(name, texture)
	mat.set_shader_parameter(name + "_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))


## The water lying in [param land] (its `water`), under [param sky]: one sheet at its level, out to the land's edge. A worker's.
static func water_node(land: Landform, sky: Dictionary, ribbon: Ribbon = null,
	courses: Array[Courses.Line] = []) -> MeshInstance3D:
	var water: Dictionary = land.spec["water"]
	var node := MeshInstance3D.new()
	node.name = "Water"
	var reach := land.rect.size.x * 0.005
	var plane := PlaneMesh.new()
	plane.size = Vector2(reach, reach) * 2.0
	node.mesh = plane
	var swell := Swell.of(land, courses) if ribbon == null and land.torn_at(0.0, 0.0) == null else null
	if ribbon != null:
		node.mesh = ribbon.wrapped(ribbon.sheet(float(water["level"])))
	else:
		node.position.y = float(water["level"]) * 0.01
		if swell != null:
			node.mesh = _sea(reach, swell)
			var spray := SurfSpray.node(swell, 0.0)
			if spray != null:
				node.add_child(spray)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	var heights := Image.create_from_data(land.grid, land.rows, false, Image.FORMAT_RF, land.whole().to_byte_array())
	var texture := ImageTexture.create_from_image(heights)
	MadeOf.tell(texture, heights)
	mat.set_shader_parameter("heights", texture)
	mat.set_shader_parameter("reach", reach)
	mat.set_shader_parameter("torn", not land.torn.is_empty())
	if ribbon != null:
		mat.set_shader_parameter("bent", true)
		mat.set_shader_parameter("strip", Vector4(land.rect.position.x, land.rect.position.y, land.rect.size.x, land.rect.size.y)
			* 0.01)
		mat.set_shader_parameter("open", land.open)
	mat.set_shader_parameter("wind", maxf(land.wind, 0.001))
	if swell != null:
		var shown: Array[Texture2D] = []
		for img in swell.pictures():
			shown.append(ImageTexture.create_from_image(img))
			MadeOf.tell(shown[-1], img)
		mat.set_shader_parameter("swells", true)
		mat.set_shader_parameter("swell_level", float(water["level"]))
		mat.set_shader_parameter("swell_a", shown[0])
		mat.set_shader_parameter("swell_b", shown[1])
		mat.set_shader_parameter("swell_marks", shown[2])
		mat.set_shader_parameter("swell_from", swell.from)
		mat.set_shader_parameter("swell_way", swell.way)
		mat.set_shader_parameter("swell_cell", swell.cell)
		mat.set_shader_parameter("swell_turns", Vector2(swell.ks[0], swell.ks[1]))
		mat.set_shader_parameter("swell_rates", Vector2(swell.rates[0], swell.rates[1]))
	for k: String in Landform.WATER_COLORS:
		if water.has(k):
			mat.set_shader_parameter(k, Color.html(String(water[k])))
	mat.set_shader_parameter("murk", float(water["murk"]))
	mat.set_shader_parameter("waves", float(water["waves"]))
	if not sky.is_empty():
		mat.set_shader_parameter("sky", Color.html(String(sky["horizon"])).lerp(Color.html(String(sky["top"])), 0.15))
		mat.set_shader_parameter("sky_top", Color.html(String(sky["top"])))
	node.material_override = mat
	return node


# The sea [param reach] (m) to each side: fine where [param swell] runs, so that it rises and falls there, and four wide pieces
# round that.
static func _sea(reach: float, swell: Swell) -> ArrayMesh:
	const STEP := 0.06
	var box := Rect2(swell.from * 0.01, Vector2.ZERO)
	for c: Vector2i in [Vector2i(swell.many.x, 0), Vector2i(0, swell.many.y), swell.many]:
		box = box.expand(swell.place(c.x, c.y) * 0.01)
	box = box.intersection(Rect2(-reach, -reach, reach * 2.0, reach * 2.0))
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	var lay := func(of: Rect2, nx: int, nz: int) -> void:
		var first := verts.size()
		for j in nz + 1:
			for i in nx + 1:
				verts.append(Vector3(of.position.x + of.size.x * i / nx, 0.0, of.position.y + of.size.y * j / nz))
		for j in nz:
			for i in nx:
				var k := first + j * (nx + 1) + i
				index.append_array(PackedInt32Array([k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]))
	lay.call(box, maxi(ceili(box.size.x / STEP), 1), maxi(ceili(box.size.y / STEP), 1))
	var to := box.end
	for side: Rect2 in [Rect2(-reach, -reach, reach * 2.0, box.position.y + reach),
		Rect2(-reach, to.y, reach * 2.0, reach - to.y),
			Rect2(-reach, box.position.y, box.position.x + reach, box.size.y),
				Rect2(to.x, box.position.y, reach - to.x, box.size.y)]:
		if side.has_area():
			lay.call(side, 1, 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var up := PackedVector3Array()
	up.resize(verts.size())
	up.fill(Vector3.UP)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	return out


## What [param ribbon] is made of: the metal of its edges, and its outer face, its back (the node named `Back`), dark until
## another world is seen through it ([ThroughPart]). A worker's.
static func _hull_node(ribbon: Ribbon) -> Node3D:
	var node := Node3D.new()
	node.name = "Hull"
	var parts := ribbon.hull()
	var metal := Color.html(String(ribbon.spec["metal"]))
	var edges := MeshInstance3D.new()
	edges.name = "Edges"
	edges.mesh = parts["edges"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = metal
	mat.metallic = 0.35
	mat.roughness = 0.42
	edges.material_override = mat
	node.add_child(edges)
	var back := MeshInstance3D.new()
	back.name = "Back"
	back.mesh = parts["back"]
	var window := ShaderMaterial.new()
	window.shader = BACK_SHADER
	window.set_shader_parameter("metal", metal)
	var grate: Dictionary = Schema.filled(ribbon.spec.get("grate", {}), (Ribbon.SCHEMA["fields"] as Dictionary)["grate"])
	for k: String in ["cell", "bar", "deep"]:
		window.set_shader_parameter(k, float(grate[k]))
	back.material_override = window
	node.add_child(back)
	return node


## How thickly what [param placed] stood covers the ground, as a picture over the country near it: each copy darkens the ground it
## stands on and a little past it. `{image, rect}` (a byte a pixel; meters), {} with nothing stood. [param small] pictures only
## what is under [constant COVER_LEAST], over the box they stand in, its pixels as fine as half the least of them (to
## [constant COVER_FINEST]): what lives on the ground of a world made small keeps off its pebbles by it (`cover_near`).
static func cover_of(placed: Array[Distribution.Placed], small := false) -> Dictionary:
	var half := COVER_REACH * 100.0
	var mid := Vector2.ZERO
	if small:
		var box := Rect2()
		var least := INF
		for p in placed:
			for j in p.count() if not p.moving and not p.aboard else 0:
				var w := maxf(p.size[j].x, p.size[j].z)
				if w > 0.0 and w < COVER_LEAST:
					box = Rect2(p.at[j], Vector2.ZERO) if least == INF else box.expand(p.at[j])
					least = minf(least, minf(p.size[j].x, p.size[j].z))
		if least == INF:
			return {}
		mid = box.get_center()
		half = minf(minf(maxf(box.size.x, box.size.y) * 0.5 + COVER_LEAST,
			maxf(least * 0.5, COVER_FINEST) * COVER_PX * 0.5), half)
	var px := half * 2.0 / float(COVER_PX)
	var data := PackedByteArray()
	data.resize(COVER_PX * COVER_PX)
	var any := false
	for p in placed:
		if p.moving or p.aboard:
			continue
		for j in p.count():
			var w := maxf(p.size[j].x, p.size[j].z)
			var at := p.at[j] - mid
			if (w >= COVER_LEAST) == small or w <= 0.0 or w > Distribution.THING_WIDEST or absf(at.x) > half \
					or absf(at.y) > half:
				continue
			any = true
			var c := (at + Vector2.ONE * half) / px
			# (a small thing is marked to its longer side: a creature keeps off all of it, a jagged corner too)
			var r := (maxf(p.size[j].x, p.size[j].z) if small else minf(p.size[j].x, p.size[j].z)) * 0.5 / px + 0.35
			for y in range(maxi(floori(c.y - r), 0), mini(ceili(c.y + r), COVER_PX)):
				for x in range(maxi(floori(c.x - r), 0), mini(ceili(c.x + r), COVER_PX)):
					data[y * COVER_PX + x] = 255
	if not any:
		return {}
	# (spread by the engine's own shrinking and stretching: a blur in a pass each way would cost a second)
	var image := Image.create_from_data(COVER_PX, COVER_PX, false, Image.FORMAT_L8, data)
	image.resize(COVER_PX / 2, COVER_PX / 2, Image.INTERPOLATE_TRILINEAR)
	image.resize(COVER_PX, COVER_PX, Image.INTERPOLATE_CUBIC)
	return {"image": image, "rect": Rect2((mid - Vector2.ONE * half) * 0.01, Vector2.ONE * half * 0.02)}


const LAND_SHADER := preload("res://shaders/land.gdshader")
const TORN_SHADER := preload("res://shaders/torn_earth.gdshader")
const BACK_SHADER := preload("res://shaders/ribbon_back.gdshader")
## How long the blocks are that what stands on a ribbon is drawn together in (m).
const RIBBON_BLOCK := 2.5
## How small what stands on a ribbon is still drawn, beside a level land's least.
const RIBBON_FAR := 0.33
## How far into a ribbon what stands on it may be let, a share of how thick the band is.
const FOOT_IN := 0.6
const WATER_SHADER := preload("res://shaders/land_water.gdshader")
## The cover's picture ([method cover_of]): how far it reaches each way (m), its pixels along a side, and the least thing that
## covers anything (cm).
const COVER_REACH := 10.0
const COVER_PX := 1024
const COVER_LEAST := 0.9
## The finest a pixel of the small things' cover is (cm).
const COVER_FINEST := 0.01
## The lanes' picture: its pixels along its longer side at most, the finest a pixel is (cm), and how far past a lane's edge it
## tells the distance (cm); the least half width of a lane, in pixels.
const LANES_PX := 2560
const LANES_FINE := 0.3
const LANES_PAST := 3.0
## ...of the two pictures of a wide world, how far the near one reaches each way and the other (cm).
const LANES_NEAR := 430.0
const LANES_FAR := 2600.0
const LANES_LEAST := 0.8


## How far each place is from the edge of the nearest winding lane [param placed] cut or road along one of [param courses], or of
## a square where they meet (cm, below 0 on it, [constant LANES_PAST] at the most), each lane [param width] cm wide (0: as its
## layout cut it), as a float picture over the box they fill - the straight streets of a grid too, [param streets] times as wide
## as they were cut (0: never) - no farther than [constant LANES_NEAR] each way where [param near], else [constant LANES_FAR]:
## `{image, rect}` (meters), {} with none; and none but the near one where that holds them all. What of them is drawn on [param
## land] is [WaysDrawn]'s.
static func lanes_worn(placed: Array[Distribution.Placed], width := 0.0, courses: Array[Courses.Line] = [], near := true,
		streets := 0.0, bores: Array[PackedVector3Array] = [], land: Landform = null) \
		-> Dictionary:
	var most := LANES_NEAR if near else LANES_FAR
	var bounds := Rect2(-most, -most, most * 2.0, most * 2.0)
	var drawn := WaysDrawn.of(placed, courses, land, width, streets, bores, LANES_FAR)
	# each stretch: its ends, and half its width
	var ends := PackedVector2Array()
	var halves := PackedFloat32Array()
	var box := Rect2()
	var past := false
	for i in drawn.ways.size():
		var way := WaysDrawn.plain(drawn.ways[i])
		for k in way.size() - 1:
			var a := way[k]
			var b := way[k + 1]
			past = past or maxf(absf(a.x), absf(a.y)) > LANES_NEAR
			if bounds.has_point(a) or bounds.has_point(b):
				box = box.expand(a).expand(b) if not ends.is_empty() else Rect2(a, Vector2.ZERO).expand(b)
				ends.append(a)
				ends.append(b)
				halves.append(drawn.wide[i] * 0.5)
	if ends.is_empty() or not near and not past:
		return {}
	box = box.grow(LANES_PAST + 30.0)
	if box.size.x > most * 2.0 + 80.0 or box.size.y > most * 2.0 + 80.0:
		box = box.intersection(bounds.grow(LANES_PAST + 30.0))
	var px := maxf(maxf(box.size.x, box.size.y) / float(LANES_PX), LANES_FINE)
	var nx := ceili(box.size.x / px)
	var nz := ceili(box.size.y / px)
	var data := PackedFloat32Array()
	data.resize(nx * nz)
	data.fill(LANES_PAST)
	var reach := minf(LANES_PAST, maxf(px * 1.5, 1.6)) if not near or past else LANES_PAST
	for k in halves.size():
		# (never thinner than the picture can hold whole)
		var half := maxf(halves[k], px * LANES_LEAST)
		var grow := half + reach
		var a := ends[k * 2]
		var b := ends[k * 2 + 1]
		var lo := ((a.min(b) - Vector2.ONE * grow - box.position) / px).floor()
		var hi := ((a.max(b) + Vector2.ONE * grow - box.position) / px).ceil()
		var d := b - a
		var l2 := maxf(d.length_squared(), 1e-6)
		for j in range(maxi(int(lo.y), 0), mini(int(hi.y), nz)):
			for i in range(maxi(int(lo.x), 0), mini(int(hi.x), nx)):
				var q := box.position + Vector2(float(i) + 0.5, float(j) + 0.5) * px
				var off := q.distance_to(a + d * clampf((q - a).dot(d) / l2, 0.0, 1.0)) - half
				if off < data[j * nx + i]:
					data[j * nx + i] = off
	for q in drawn.places:
		var far := q.size * (1.0 + Squares.UNEVEN) + reach
		var lo := ((q.at - Vector2.ONE * far - box.position) / px).floor()
		var hi := ((q.at + Vector2.ONE * far - box.position) / px).ceil()
		for j in range(maxi(int(lo.y), 0), mini(int(hi.y), nz)):
			for i in range(maxi(int(lo.x), 0), mini(int(hi.x), nx)):
				var to := box.position + Vector2(float(i) + 0.5, float(j) + 0.5) * px - q.at
				var off := to.length() - Squares.edge(q, to)
				if off < data[j * nx + i]:
					data[j * nx + i] = off
	return {"image": Image.create_from_data(nx, nz, false, Image.FORMAT_RF, data.to_byte_array()),
		"rect": Rect2(box.position * 0.01, Vector2(nx, nz) * px * 0.01)}


## Those of [param placed] that shine for most of the show: a row ([param rows]) woken past its middle ([Routines]'
## `windows_wake`) lights no mist before that.
static func awake(placed: Array[Distribution.Placed], rows: Array) -> Array[Distribution.Placed]:
	var asleep := {}
	for row: Dictionary in rows:
		if Layouts._v2(row, "wakes", Vector2.ZERO).x > 0.5:
			asleep[String(row["key"])] = true
	return placed.filter(func(p: Distribution.Placed) -> bool: return not asleep.has(p.key))


## The light beneath the air of the city [param placed], seen from above over [param framed] and past it: each copy's own light
## (its glow in its tint, more for a wider thing) spread into pools, its brightest made 1 - `{image, rect}` (linear colors, a
## float picture; meters), {} where nothing glows.
static func glow_of(placed: Array[Distribution.Placed], framed: AABB) -> Dictionary:
	if framed.size.x <= 0.0 or framed.size.z <= 0.0:
		return {}
	var grow := Vector2(framed.size.x, framed.size.z) * GLOW_PAST
	var rect := Rect2(Vector2(framed.position.x, framed.position.z) - grow, Vector2(framed.size.x, framed.size.z) + grow * 2.0)
	var n := GLOW_GRID
	var r := PackedFloat32Array()
	var g := PackedFloat32Array()
	var b := PackedFloat32Array()
	for a: PackedFloat32Array in [r, g, b]:
		a.resize(n * n)
	var any := false
	for p in placed:
		for j in mini(p.count(), p.glow.size()):
			var lit := p.glow[j]
			if lit <= 0.0:
				continue
			var at := (Vector2(p.at[j].x, p.at[j].y) * 0.01 - rect.position) / rect.size * float(n - 1)
			if at.x < 0.0 or at.y < 0.0 or at.x > float(n - 1) or at.y > float(n - 1):
				continue
			var c := p.tint[j].srgb_to_linear()
			var w := lit * maxf(sqrt(p.size[j].x * p.size[j].z), 0.5)
			var k := int(at.y) * n + int(at.x)
			r[k] += c.r * w
			g[k] += c.g * w
			b[k] += c.b * w
			any = true
	if not any:
		return {}
	var out := PackedFloat32Array()
	out.resize(n * n * 3)
	var near: Array = []
	var wide: Array = []
	for a: PackedFloat32Array in [r, g, b]:
		near.append(_blurred(a, n, GLOW_BLURS.x))
		wide.append(_blurred(near[near.size() - 1], n, GLOW_BLURS.y))
	var lums := PackedFloat32Array()
	lums.resize(n * n)
	for k in n * n:
		for ch in 3:
			out[k * 3 + ch] = lerpf((near[ch] as PackedFloat32Array)[k], (wide[ch] as PackedFloat32Array)[k], GLOW_WIDE)
		lums[k] = out[k * 3] * 0.2126 + out[k * 3 + 1] * 0.7152 + out[k * 3 + 2] * 0.0722
	lums.sort()
	var top := maxf(lums[int(float(lums.size() - 1) * 0.98)], 1e-6)
	for k in out.size():
		out[k] /= top
	return {"image": Image.create_from_data(n, n, false, Image.FORMAT_RGBF, out.to_byte_array()), "rect": rect}


## [param a] (an [param n] by [param n] picture) blurred by a box [param r] pixels each way, twice over.
static func _blurred(a: PackedFloat32Array, n: int, r: int) -> PackedFloat32Array:
	var cur := a
	for _pass in 2:
		var tmp := PackedFloat32Array()
		tmp.resize(n * n)
		for y in n:
			var s := 0.0
			for x in range(-r, n + r):
				if x + r < n:
					s += cur[y * n + clampi(x + r, 0, n - 1)] if x + r >= 0 else 0.0
				if x - r - 1 >= 0:
					s -= cur[y * n + x - r - 1]
				if x >= 0 and x < n:
					tmp[y * n + x] = s / float(2 * r + 1)
		var out := PackedFloat32Array()
		out.resize(n * n)
		for x in n:
			var s := 0.0
			for y in range(-r, n + r):
				if y + r < n and y + r >= 0:
					s += tmp[(y + r) * n + x]
				if y - r - 1 >= 0:
					s -= tmp[(y - r - 1) * n + x]
				if y >= 0 and y < n:
					out[y * n + x] = s / float(2 * r + 1)
		cur = out
	return cur


## The box most copies stand in (meters), from each copy's lowest corner [param lows] and highest [param highs]: on each axis from
## past the lowest [param trim] share of the lows to short of the highest share of the highs, so that one thing far bigger than
## the rest (a ground under the whole city) is not what is framed. Every copy where there are too few to leave one out.
static func most_stand_in(lows: PackedVector3Array, highs: PackedVector3Array, trim := 0.02) -> AABB:
	var n := mini(lows.size(), highs.size())
	if n == 0:
		return AABB()
	var cut := int(trim * float(n))
	var lo := Vector3()
	var hi := Vector3()
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	a.resize(n)
	b.resize(n)
	for axis in 3:
		for i in n:
			a[i] = lows[i][axis]
			b[i] = highs[i][axis]
		a.sort()
		b.sort()
		lo[axis] = a[cut]
		hi[axis] = maxf(b[n - 1 - cut], a[cut])
	return AABB(lo, hi - lo)


## What the worker built, once it has: put in the format's world in place of what stood before.
func _land() -> void:
	if _task == -1 or (_task >= 0 and not WorkerThreadPool.is_task_completed(_task)):
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	format.feed.wait_for(WAIT_FOR, false)
	_put(_box.get("city", {}))


# What the city costs to draw along the shots [param shots], counted on a worker whenever they are others.
func _count(shots: ShownShots) -> void:
	var length := format.feed.whole_length() if format.feed != null else 0.0
	if _bill == null or shots == null or is_same(shots, _billed) or length <= 0.0 or Graphics.exporting():
		return
	_billed = shots
	var eyes := WorldBill.eyes(shots, length)
	var bill := _bill
	var aspect := shots.aspect
	var more := {"dir": dir_shown(), "budget": int(WorldTiers.of(String(setting("tiers"))).get("budget", 0))}
	Workers.release(WorkerThreadPool.add_task(func() -> void:
		var worst := bill.worst(eyes, aspect)
		if worst != null:
			_billed_as.call_deferred(worst.told().merged(more)), false, "count a city"))


static func _billed_as(told: Dictionary) -> void:
	WorldTiers.bill = told
	print("ghost: a city costs %s; %s" % [WorldBill.line(told), told["by"]])


## The folder of the episode whose city stands.
func dir_shown() -> String:
	return _dir


func _put(city: Dictionary) -> void:
	if not stood.is_empty() and is_instance_valid(stood.get("root")):
		(stood["root"] as Node).queue_free()
	var keeps: Variant = city.get("keeps")
	city.erase("keeps")
	stood = city
	format.placed = int(city.get("count", 0))
	_state = city.get("state") as ShowState
	var under := land_under()
	_hangs = under != null and not under.torn.is_empty()
	_acting.clear()
	_cycling.clear()
	_mirrors.clear()
	if not city.is_empty():
		_mirrors = RowMirrors.opened(city["root"] as Node)
		HeardSpots.cracked(_mirrors, city.get("cracks", PackedVector4Array()))
		for n in (city["root"] as Node).find_children("* acting", "", false, false):
			if n is LivingFigures:
				_acting.append(n)
		for n in (city["root"] as Node).find_children("* cycled", "", false, false):
			if n is Cycled:
				_cycling.append(n)
	if _state != null:
		_state.tolls = city.get("tolls") as Tolls
	_trail = city.get("trail") as EyeTrail
	_bill = city.get("bill") as WorldBill
	_billed = null
	WorldTiers.bill = {}
	_under = null
	if not city.is_empty() and format.world_root != null:
		format.world_root.add_child(city["root"])
		_lights.laid(city["root"], city.get("streets", []), _seed)
		_light_city()
	_lay_floor()
	var env := format.part_by("environment")
	if env != null and env.has_method("redress"):
		env.call("redress")
	# (shown: kept for the next start, on a worker nobody waits for)
	if keeps is Callable and KeptStages.writable():
		Workers.release(WorkerThreadPool.add_task(keeps as Callable, false, "keep a city"))


# --- what is round it ------------------------------------------------------------------------------

## What it hands the format's Environment ([EnvironmentPart]): the elements of the air its episode is seen through, and for fog
## lying in layers ([FogLayers]) the land, the light beneath, the light falling on it and the world's own fog; nothing before
## anything stands.
func environment_inputs(doc: Dictionary = {}) -> Dictionary:
	if stood.is_empty():
		return {}
	var stage := {"layer_light": layer_light(format.world_env, format.world_root)}
	if format.world_env != null and format.world_env.fog_enabled:
		stage["air_fog"] = _air_fog()
	if _state != null:
		stage["state"] = _state.texture
	if stood.get("ebb") is Ebb:
		stage["ebb"] = stood["ebb"]
	if not SkyField.changes_in(DataPath.record(stood.get("sky")).get("later")).is_empty():
		stage["lit_by"] = _layers_lit
	if stood.get("land") is Dictionary:
		stage["land"] = stood["land"]
	if stood.get("glow") is Dictionary and not (stood["glow"] as Dictionary).is_empty():
		stage["glow"] = stood["glow"]
	# (as the author has it: the block's word where a card stands beside, else what the episode keeps)
	var block := DataPath.record(doc.get("environment"))
	var how: Variant = block.get(AirField.HERE)
	if how == null and not _dir.is_empty():
		how = DataPath.record(EpisodeOwn.read(_dir).get("rows")).get(AirField.TUNED)
	var air := AirField.under(AirField.tuned(stood.get("air", []), how), stood.get("sky", {}))
	return {"elements": air if bool(setting("air")) else [], "stage": stage}


# The world's own fog: its color (linear) and how thick it is (per meter).
func _air_fog() -> Color:
	var env := format.world_env
	if env == null or not env.fog_enabled:
		return Color(0.0, 0.0, 0.0, 0.0)
	var f := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
	return Color(f.r, f.g, f.b, SkyField.thickness(env))


# The light on its fog's layers now, and the world's own fog ([FogLayers] `lit_by`).
func _layers_lit() -> Array:
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if nodes != _suns_of or _suns.any(func(s: Variant) -> bool: return not is_instance_valid(s)):
		_suns_of = nodes
		_suns = suns_under(format.world_root)
	return [light_of(format.world_env, _suns, Color.BLACK), _air_fog()]


# The suns of its world, looked for again only where a node was made or freed since: the whole tree is walked for them.
var _suns: Array[DirectionalLight3D] = []
var _suns_of := -1


## Every sun under [param root].
static func suns_under(root: Node) -> Array[DirectionalLight3D]:
	var out: Array[DirectionalLight3D] = []
	if root != null:
		out.assign(root.find_children("*", "DirectionalLight3D", true, false))
	return out


## The light falling on what lies in the air of a world seen through [param env] with its lights under [param root]: its ambient,
## and each sun's color at its strength by how high it stands (linear), no more than [constant LAYER_LIGHT_MOST]; [param none]
## where there is no light at all.
static func layer_light(env: Environment, root: Node, none := Color.WHITE) -> Color:
	return light_of(env, suns_under(root), none)


## ...with its suns [param suns] in hand.
static func light_of(env: Environment, suns: Array[DirectionalLight3D], none := Color.WHITE) -> Color:
	var out := Color(0.0, 0.0, 0.0)
	if env != null:
		var a := env.ambient_light_color.srgb_to_linear()
		out += Color(a.r, a.g, a.b) * env.ambient_light_energy
	for sun in suns:
		if not sun.visible:
			continue
		var up := maxf(sun.global_transform.basis.z.y, 0.0)
		var c := sun.light_color.srgb_to_linear()
		out += Color(c.r, c.g, c.b) * sun.light_energy * up
	var lum := out.get_luminance()
	if lum <= 0.0:
		return none
	var share := minf(1.0, LAYER_LIGHT_MOST / lum)
	return Color(out.r * share, out.g * share, out.b * share)


## The most light mist is lit by, however strong the sun: never brighter than the sky it is seen against.
const LAYER_LIGHT_MOST := 0.5


var _floor: MeshInstance3D = null


## The floor round what stands (`floor`), a plain matte plane at the bottom of what stands, under it all; none where it stands on
## a land of its own, a ribbon or a round form with no land under it (`afloat`: open sky on every side).
func _lay_floor() -> void:
	var own := stood.has("land") or stood.has("ribbon") or stood.has("afloat")
	var color := as_color(setting("floor"))
	if _floor != null and is_instance_valid(_floor):
		_floor.visible = not own
	if color == Color.BLACK or format.world_root == null or own:
		return
	if _floor == null or not is_instance_valid(_floor):
		_floor = MeshInstance3D.new()
		_floor.name = "Floor"
		var plane := PlaneMesh.new()
		_floor.mesh = plane
		var mat := StandardMaterial3D.new()
		mat.roughness = 1.0
		mat.metallic_specular = 0.1
		_floor.material_override = mat
		_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		format.world_root.add_child(_floor)
	var reach := float(setting("floor_reach"))
	(_floor.mesh as PlaneMesh).size = Vector2(reach, reach) * 2.0
	(_floor.material_override as StandardMaterial3D).albedo_color = color
	var box := stood_box()
	var all: AABB = stood.get("box", AABB()) if not stood.is_empty() else AABB()
	_floor.position = Vector3(box.get_center().x, all.position.y - 0.0005, box.get_center().z) if box.size.length() > 0.0 \
		else Vector3(0.0, -0.0005, 0.0)
