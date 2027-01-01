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
## What they do over and over is the episode's `routines` ([Routines]): carts down a road, boats down a river, smoke off a
## chimney, lamps coming on, a far bell. [method Routines.on_rows] tells each row what is run on it before it is worked.
##
## Beside the rows, `courses` are lines across the whole world ([Courses]: a great wall, a river) that a row goes `along`, stands
## where others are `crossing`, and whose law is told by name how far aside of each a point is. `heard` names the field of sounds
## the episode is heard in ([SoundField]), and `seen` the air it is seen through ([AirField]: low fog, clouds, showers) and the
## land it stands on ([Landform], a land field of data/draws/ `land_*` or one written for it): a copy of a row not stood `on`
## another stands on the land, the lowest of it under its footprint, and its law is handed the land's height and slope there.
## Pieces laid end to end (a track, a wall, a fence) follow the land, each meeting the next at one height.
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
	## Whether some of them bend round what stood there first ([Detours]).
	var bent := false
	var street_width := 0.0
	## How large the squares where they meet are, beside what they ask ([method Squares.of]).
	var squares := 1.0
	var street_wide := PackedFloat32Array()
	## The lines a copy that moves follows ([member Layouts.Points.ways], [Movers]), and how high over the ground each runs (cm).
	var ways: Array[PackedVector2Array] = []
	var way_up := PackedFloat32Array()
	var way_wide := PackedFloat32Array()
	## What each copy that stands on a footing has under it: a box as wide, from the lowest land under it to its own foot
	## ([constant ROW] `footing`).
	var footing: InstancedProps.Copies = null

	## How many of all it placed are of variant [param vk] (a share).
	func share_of(vk: String) -> float:
		var all := 0
		for k: String in copies:
			all += (copies[k] as InstancedProps.Copies).count()
		return float((copies[vk] as InstancedProps.Copies).count()) / maxi(all, 1)
	## The paved way to each door set back from its pavement ([Kerbside]): its place at the door, then at the pavement (cm, y its
	## height), two a way, and how wide each is.
	var doorways := PackedVector3Array()
	var doorway_wide := PackedFloat32Array()
	## The ground made round each copy ([constant Aprons.SCHEMA], filled), {} for none.
	var apron := {}
	## Whether its copies move: they are no part of what stands.
	var moving := false
	## Whether it stands on a torn piece of the land, over what is under it ([method Landform.aboard]).
	var aboard := false
	## Whether it is laid over the world's tiles, or stands on or along what is: round the place, never part of it.
	var afield := false
	var problems := PackedStringArray()
	## The road's two places at the ends of each bridge among them (cm, y the road's level), and how wide each is ([Bridging]).
	var spans := PackedVector3Array()
	var span_wide := PackedFloat32Array()
	## How long the steps at each of those ends are (cm; 0 none).
	var span_steps := PackedFloat32Array()
	## Bridge [param k] among them.
	func span(k: int) -> Bridging.Span:
		var out := Bridging.Span.new()
		out.from = spans[k * 2]
		out.to = spans[k * 2 + 1]
		out.wide = span_wide[k]
		if span_steps.size() > k * 2 + 1:
			out.steps = Vector2(span_steps[k * 2], span_steps[k * 2 + 1])
		return out

	## Where the walls of what it stood are, for a row hung on them ([method WallSpots.fronts]): each variant's, and which is each
	## copy's. Empty where no row hangs on it.
	var fronts: Array[PackedFloat32Array] = []
	var front := PackedInt32Array()

	## The points a line may hold to on what it stood ([method LineNet.holds_of]), likewise; and the lines it hung itself
	## ([LineNet]), with each as a copy ([method HungLines.copies_of]).
	var holds: Array[PackedVector3Array] = []
	var hold := PackedInt32Array()
	var net: LineNet.Net = null
	var lines: InstancedProps.Copies = null

	## The ground it is, where it is loose things in heaps ([Poured]): what is on it stands on that.
	var heaps: Heaps = null

	## What it stood as [WallSpots] reads it.
	func walls() -> WallSpots.Stood:
		var out := WallSpots.Stood.new()
		out.at = at
		out.bottom = bottom
		out.size = size
		out.yaw = yaw
		out.fronts = fronts
		out.front = front
		return out

	func count() -> int:
		return at.size()


## The names every point's law is handed, beside the names its layout says ([constant Layouts.REGISTRY] `names`).
const HANDED := {
	"i": "which point, 0 first", "many": "how many points the layout made", "u": "which point, 0 the first to 1 the last",
	"x": "where it is across (m, 0 the middle)", "z": "where it is toward the viewer (m, 0 the middle)",
	"cx": "where it is across the layout, -1 its left edge to 1 its right",
		"cz": "where it is across the layout, -1 its back to 1 its front",
	"mid": "how far it is from the middle, 0 there to 1 at the layout's farthest edge",
	"lot_w": "how wide its lot is (m; 0 where the layout has no lots)", "lot_d": "how deep its lot is (m)",
	"face": "the way the layout turns it (degrees)", "base": "how high it stands (m: 0 on the floor, a roof's height on a roof)",
	"r1": "a draw of its own, 0 to 1", "r2": "another", "r3": "another", "r4": "another",
	"seed": "the episode's own number, the same for every point (0 to 999): added inside a noise, it makes this city's its own",
	"ground": "how high the land is under it (m, 0 where there is no land: the city's level)",
	"slope": "how steep the land is there (0 level, 1 at 45 degrees)",
	"away": "how far it is from the middle of the world (m)",
	"tile": "how many tiles out from the middle one it is (0 in it)",
	"lane": "how far it is from the edge of the nearest street or lane a row before it cut (m, below 0 on it; 999 where none is near)",
	"clear": "how far it is from the side of the nearest thing a row before it stood (m, below 0 inside it; 999 where none is near): `step(1, clear)` in `keep` leaves room round what stands",
	"wet": "how deep it is under the land's water (m, below 0 dry; -999 where there is no water), where the layout put it: before `dx` and `dz`",
	"off_rim": "how far it is outside the nearest crater's rim (m, below 0 in the crater; 999 where the land is not torn): `step(6, off_rim)` in `keep` leaves a crater open",
	"gather": "how thick what grows is gathered there, 0 open ground to 1 the thick of a stand: the same for every row and for the ground's paint and grass, so trees, bushes and scrub that read it stand together (how far apart the stands are: `seen.land.paint.gather`)",
	"stand": "which stand it is in, 0 to 1, the same all through it: what kind grows there (`pick` by it), how old it is",
}
## How near a lane or a thing is looked for ([constant HANDED] `lane`, `clear`): past it the name is [constant NOT_NEAR] (cm).
const NEAR_MOST := 24.0
const NOT_NEAR := 999.0
## ...in squares of so many cm, so many of them out.
const NEAR_CELL := 8.0
const NEAR_CELLS := 3
## Which of them are lengths ([TrueLengths]), and which of those read back.
const LENGTHS := ["x", "z", "lot_w", "lot_d", "base", "ground", "away", "lane", "clear", "wet", "off_rim"]
const READ_LENGTHS := ["w", "d", "h", "lift", "dx", "dz"]
## The names a law's terms are read back by, each its default where the law leaves it out.
const READS := {
	"keep": "whether it is there: kept where above 0.5 (1: every point)",
	"pick": "which member, 0 to 1 across them by their shares (a draw of its own)",
	"variant": "which variant of its member, 0 the first to 1 the last (a draw of its own)",
	"w": "how wide it is (m; its member's own width times `size`)", "d": "how deep (m)", "h": "how tall (m)",
	"size": "times its width, depth and height (1)", "lift": "how far above where it stands (m, 0)",
	"turn": "degrees turned beyond the layout's (0)", "dx": "how far moved across (m, 0)",
		"dz": "how far moved toward the viewer (m, 0)",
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
	"massing": {"type": "data", "default": null,
		"blurb": "Each variant put together anew out of blocks, in the thing's own materials ([Massing])."},
	"thing": {"type": "key", "required": true, "blurb": "The thing of the set it copies (its key)."},
	"share": {"type": "number", "min": 0.0, "max": 100.0, "default": 1.0,
		"blurb": "How much of the row it takes beside the others."},
	"variants": {"type": "whole", "min": 1, "max": VARIANTS_MOST, "default": 1, "blurb": "How many variants of it are built."},
	"goes": {"type": "number", "min": 0.05, "max": 4.0, "default": 1.0,
		"blurb": "How fast it goes beside its row's routine, where that minds the others (`passes`): 0.4 a walker the rest have to pass."},
	"without": {"type": "list", "default": [], "of": {"type": "text"},
		"blurb": "Parts of it left out here, by their names, with all that is in them: a hall `without` its crowd."},
	"long": Poured.LONG,
	"clear": {"type": "toggle", "default": false,
		"blurb": "Its glass is seen through here, as it is up close: for the few with something in them a camera comes near (elsewhere glass is drawn solid, in its own color)."},
	"warps": {"type": "list", "default": [], "of": {"type": "data"},
		"blurb": "Warps added after the thing's own in each variant ([Deforms]), a number written `{\"roll\": [lo, hi]}` drawn for each."}}}
const LAW_TERM := {"type": "record", "fields": {
	"name": {"type": "key", "required": true, "blurb": "The term's name."},
	"formula": {"type": "text", "required": true, "blurb": "Its formula, over the names handed and the terms before it."}}}
const ROW := {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "The row's name, by which a row after it stands on it."},
	"label": {"type": "text", "default": "", "blurb": "What it is called, in words."},
	"labels": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "What kind of thing it is, in labels of your own (\"driving\", \"on_foot\"), so a routine may be run on every row that has one."},
	"members": {"type": "list", "required": true, "of": MEMBER, "blurb": "The props it copies."},
	"layout": {"type": "data", "required": true, "blurb": "Where the points go ([Layouts])."},
	"law": {"type": "list", "default": [], "of": LAW_TERM, "blurb": "How each copy differs."},
	"unit": {"type": "number", "min": 0.0, "default": 1.0,
		"blurb": "What of a copy's width, height and depth its law does not say, times its thing as it is drawn; 0, in proportion to what the law says - as a place's file that names none is read ([TrueLengths])."},
	"palette": {"type": "list", "default": [], "of": {"type": "color"}, "blurb": "The colors a copy may be tinted."},
	"colors": {"type": "map", "default": {}, "of": {"type": "key"},
		"blurb": "Its parts colored apart: a part's name -> the set of colors it is drawn from ([ColorSets])."},
	"aboard": {"type": "toggle", "default": false,
		"blurb": "Where the land is `torn`, whether its copies stand on the piece that hangs over the crater and not on the ground under it. What is laid on such a row is aboard by itself."},
	"overhangs": {"type": "toggle", "default": false,
		"blurb": "Where the land is `torn`, whether its copies may stand across an edge, the crater's or the piece's, where nothing else does: water going over it, a bridge's end."},
	"faces": {"type": "record", "blurb": "Copies turned to one of the cameras, their fronts to it whatever way their layout has them: a castle's gate to the shot it is seen in. Its law's `turn` is from there.", "fields": {
		"camera": {"type": "key", "required": true, "blurb": "Which way through the place (`world.passes`) it is seen from."},
		"at": {"type": "fraction", "default": 0.5, "blurb": "How far along that way the camera is that it is turned to."},
		"path": {"type": "list", "length": true, "of": {"type": "data"}, "blurb": "The way itself, written as a way's `path`, where this place has none of that name: a thing that goes on facing where another episode's camera stood."}}},
	"footing": {"type": "record", "blurb": "For what is built on uneven ground: each copy stands level with the land at its front, so its door opens on the ground, and the gap under its other sides is walled down to the land below them. Left out, a copy stands at the lowest land under it, and a slope buries its uphill side.", "fields": {
		"texture": {"type": "choice", "options": ["rubble", "ashlar", "bricks", "planks"], "default": "rubble",
			"blurb": "What it is built of."},
		"size": {"type": "centimeters", "min": 0.05, "max": 5.0, "default": 0.5,
			"blurb": "How long one stone, brick or board of it is (m), the same under every copy however deep it goes."},
		"color": {"type": "key", "default": "",
			"blurb": "The set of colors it is drawn from ([ColorSets]); none: plain gray stone."},
		"wider": {"type": "centimeters", "max": 5.0, "default": 0.12, "blurb": "How far it stands out past the walls (m)."}}},
	"level": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
		"blurb": "For what must stand level: the most the ground may fall from one side of a copy to the other, a share of how wide it is (0.1 nearly flat). A copy on steeper ground goes to the nearest level spot, and is left out where there is none. Left out, what is built still looks for ground that falls no more than a third, and stands at the levelest there is ([LevelGround])."},
	"wild": {"type": "toggle", "default": false,
		"blurb": "That its things grew or lie loose there, whatever they are made of: coral, boulders, heaps. They stand where they come to, on a slope and across a lane too. Left out, what has leaves grows and all else is built, and looks for level ground off the roads."},
	"apron": Aprons.SCHEMA,
	"only_on": {"type": "choice", "options": ["any", "land", "water"], "default": "any",
		"blurb": "What it has to stand on where it comes to stand, moved by its law (`dx`, `dz`) and all: `water` a stack off a cliff, never one on the next headland; `land` what has no business afloat."},
	"shadows": {"type": "toggle", "default": true, "blurb": "Whether its copies cast shadows."},
	"light": RowLights.SCHEMA,
	"flickers": CityLights.FAILING,
	"insides": Insides.SCHEMA,
	"wanders": Wanders.SCHEMA,
	"acts": LivingFigures.SCHEMA,
	"mirrors": RowMirrors.SCHEMA,
	"bubbles": Bubbled.SCHEMA,
	"cycle": Cycled.SCHEMA,
	"poured": Poured.SCHEMA,
	"nestled": Nestled.SCHEMA,
	"lived": {"type": "toggle", "default": false,
		"blurb": "Whether a stretch of the streets its layout cuts is there only where something of it stands along it: with a law that keeps part of a town, its streets end where its houses do."},
	"windows": {"type": "toggle",
		"blurb": "Whether the Environment's City lights light windows up its walls: towers with none of their own (left out: in a world of one tile, where it is made many times over)."},
	"outside": {"type": "toggle", "default": false,
		"blurb": "In a world on a ribbon, whether its copies are hung on its outer face, their tops pointing out, not stood on its ground."},
	"far": {"type": "meters", "default": 0.0, "blurb": "How far away its copies stop being drawn (m; 0 never)."},
	"most": {"type": "whole", "min": 1, "max": MOST_TILED, "default": MOST, "blurb": "The most copies it places."},
	"tiles": {"type": "list", "of": {"type": "whole", "min": 0, "max": Tiles.MOST}, "default": [],
		"blurb": "The nearest and farthest tiles out a `scatter` or a `fields` is laid over (none: as large as its layout says), or a course is followed or crossed (none: all of it)."}}}
## A `distributions.json`.
const SCHEMA := {"type": "record", "fields": {
	"distributions": {"type": "list", "required": true, "of": ROW, "blurb": "The rows, in the order they are worked."},
	"routines": {"type": "list", "default": [], "of": Routines.RUN,
		"blurb": "What its rows and the place do over and over ([Routines])."},
	"colors": ColorSets.BLOCK,
	"set_in": SharedPlace.SCHEMA,
	"courses": Courses.SCHEMA,
	"roads": RoadStrips.SCHEMA,
	"world": {"type": "record", "blurb": "How far the world goes ([Tiles]).", "fields": {
		"scale": {"type": "number", "min": 0.000001, "max": 1.0e12,
			"blurb": "How many meters one meter of its model stands for: 100 a town, its streets and the country round it ([TrueLengths])."},
		"tiles": {"type": "whole", "min": 0, "max": Tiles.MOST, "default": 0,
			"blurb": "How many tiles go out from the middle one to each side (0: the middle one alone)."},
		"look": {"type": "record", "blurb": "What the cameras go round (none: what its rows of no tiles stood).", "fields": {
			"at": {"type": "vec2", "length": true, "default": [0.0, 0.0], "blurb": "Its middle (m)."},
			"size": {"type": "centimeters", "min": 20.0, "max": 3000.0, "default": 250.0,
				"blurb": "How far across it is (m)."}}},
		"ribbon": Ribbon.SCHEMA,
		"climes": Climes.SCHEMA,
		"forms": RoundForm.SCHEMA,
		"passes": Passes.SCHEMA,
		"ebb": Ebb.SCHEMA,
		"moves": WorldMoves.SCHEMA,
		"line": Conveyed.SCHEMA,
		"vignettes": Vignettes.SCHEMA,
		"lasers": LaserShow.SCHEMA,
		"streams": VaporStream.SCHEMA,
		"fountains": Fountain.SCHEMA,
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}},
	"through": {"type": "data",
		"blurb": "Another world, seen through the back of this one's ribbon: a file of distributions of its own (its rows, colors, courses, world and what it is seen under), level or on a ribbon of its own, and the `eye` that stands in it."},
	"eye": WindowEye.SCHEMA,
	"heard": {"type": "record", "blurb": "What the episode is heard in ([SoundField]).", "fields": {
		"sounds": {"type": "data", "blurb": "A field of sounds' key, or tiers of a field's parts written for it."},
		"places": {"type": "list", "of": HeardSpots.SCHEMA, "default": [],
			"blurb": "Sounds that stand somewhere in the place, heard from where the camera is ([HeardSpots])."},
		"water": HeardSpots.WATER,
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}},
	"seen": {"type": "record", "blurb": "What the episode is seen through and stands on ([AirField], [Landform]).", "fields": {
		"air": {"type": "data", "blurb": "A field of air's key, or tiers of the elements it gives written for it."},
		"land": {"type": "data", "blurb": "A land field's key, or a land written for it ({shape, height, size, ...})."},
		"clouds": {"type": "data", "blurb": "How its billowing clouds are, where the Environment card does not say ([constant Surroundings.CUMULUS_FIELDS])."},
		"sun_rays": {"type": "data",
			"blurb": "God rays through the gaps in its clouds, their dials, where the Environment card has none ([method SunAir.said])."},
		"rainbow": {"type": "data",
			"blurb": "A rainbow opposite its sun, its dials, where the Environment card has none ([method SunAir.said])."},
		"skies": {"type": "data",
			"blurb": "The whole skies of cloud over it, a list, where the Environment card has none ([method Cloudscape.said])."},
		"fireworks": {"type": "data",
			"blurb": "How its fireworks are, where the Environment card does not say ([constant Surroundings.FIREWORK_FIELDS])."},
		"city_lights": {"type": "data", "blurb": "How its city's lights are, where the Environment card does not say ([constant Surroundings.CITY_LIGHT_FIELDS])."},
		"dark": ShowState.DARK,
		"sky": {"type": "data", "blurb": "A sky's key, or one written for it ([SkyField]); none: the dark."},
		"why": {"type": "text", "default": "", "blurb": "Why, in a few words."}}}}}


## What is wrong with [param file] (a `distributions.json`, parsed), a line each: its shape, a layout or law that does not read, a
## member not among [param members] (the set's keys; none handed: not checked), a row stood on before it is written.
## [param own] are the author's sets of colors beside the file's ([method ColorSets.of]); null, and a set no one has is no problem
## here: its part keeps the color it was made in ([method work]).
##
## [param seen_through]: it is the world seen through another's back, which says where the eye in it stands.
static func problems(file: Variant, members: PackedStringArray = PackedStringArray(), own: Variant = {},
		seen_through := false) -> PackedStringArray:
	var out := Schema.problems(file, SCHEMA, "distributions")
	if not out.is_empty() or not (file is Dictionary):
		return out
	var seen := {}
	var lines := {}
	for c: Variant in (file as Dictionary).get("courses", []):
		lines[String((c as Dictionary)["key"])] = true
	out.append_array(Courses.problems((file as Dictionary).get("courses", []),
		_names() + PackedStringArray(READS.keys() + Formula.FUNCS.keys() + Formula.CONSTANTS.keys())))
	var names := _names(PackedStringArray(lines.keys()))
	var rows: Array = (file as Dictionary)["distributions"]
	if rows.is_empty():
		out.append("distributions: none written")
	out.append_array(ColorSets.problems((file as Dictionary).get("colors")))
	if not out.is_empty():
		return out
	var other: Variant = (file as Dictionary).get("through")
	if (file as Dictionary).has("eye") and not seen_through:
		out.append("eye: only the world seen through another has one")
	if other is Dictionary:
		if not ((file as Dictionary).get("world", {}) as Dictionary).has("ribbon"):
			out.append("through: another world is seen through a ribbon's back, and world.ribbon is not written")
		for k: String in ["through", "heard"]:
			if (other as Dictionary).has(k):
				out.append("through.%s: only the first world has it" % k)
		for msg in problems(other, members, own, true) if out.is_empty() else PackedStringArray():
			out.append("through: " + msg)
	var sets := ColorSets.of((file as Dictionary).get("colors"), own if own is Dictionary else {})
	var world: Dictionary = (file as Dictionary).get("world", {})
	var forms := PackedStringArray()
	for f: Dictionary in world.get("forms", []):
		forms.append(String(f["key"]))
	out.append_array(RoundForm.problems(world.get("forms"), "world.forms"))
	out.append_array(Passes.problems(world.get("passes"), forms, "world.passes"))
	out.append_array(WorldMoves.problems(world.get("moves"), "world.moves"))
	out.append_array(Conveyed.problems(world.get("line"), "world.line"))
	out.append_array(Vignettes.problems(world.get("vignettes"), "world.vignettes"))
	for i in rows.size():
		var row: Dictionary = rows[i]
		var at := "distributions[%d] (%s)" % [i, String(row["key"])]
		if seen.has(String(row["key"])):
			out.append("%s: the key is taken by a row before it" % at)
		out.append_array(Schema.problems(row["layout"], Layouts.SHAPES, at + ".layout"))
		if row.has("acts"):
			out.append_array(LivingFigures.problems(row["acts"], at + ".acts"))
		if row.has("cycle"):
			out.append_array(Cycled.problems(row["cycle"], at + ".cycle"))
		out.append_array(Poured.problems(row, at))
		var lay: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
		var of := String(lay.get("of", ""))
		var use := String(lay.get("use", ""))
		if use == "crossing" and not of.is_empty() and not lines.has(of):
			out.append("%s: what is crossed, \"%s\", is no course (%s)" % [at, of, ", ".join(PackedStringArray(lines.keys()))])
		elif use == "form" and not forms.has(of):
			out.append("%s: what it is on, \"%s\", is none of world.forms (%s)" % [at, of, ", ".join(forms)])
		elif use != "form" and not of.is_empty() and not seen.has(of) and not (use in ["along", "crossing"] and lines.has(of)):
			out.append("%s: its layout stands on \"%s\", which is not a row written before it%s" % [at, of,
				" or a course" if use == "along" else ""])
		for w: Variant in lay.get("clear", []) if lay.get("clear") is Array else []:
			if not seen.has(String(w)):
				out.append("%s.layout.clear: \"%s\" is no row written before it" % [at, w])
		for k: String in ["with", "roads", "follow"]:
			for w: Variant in lay.get(k, []) if lay.get(k) is Array else []:
				if not lines.has(String(w)) and not (k == "with" and seen.has(String(w))):
					out.append("%s.layout.%s: \"%s\" is no course%s"
						% [at, k, w, " or row written before it" if k == "with" else ""])
		if not String(lay.get("where", "")).is_empty() and use == "grown":
			var said := Formula.compile(String(lay["where"]), names)
			if not bool(said["ok"]):
				out.append("%s.layout.where: %s" % [at, String(said["error"])])
		if String(lay.get("use", "")) == "along" and of.is_empty() and (lay.get("points", []) as Array).size() < 2:
			out.append("%s: `along` follows `points` (two or more) or the streets of the row `of` names" % at)
		var rings := rings_of(row, Tiles.MOST)
		if not (row.get("tiles", []) as Array).is_empty() and not _follows(row, lines.keys()):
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
			if m.get("massing") != null:
				out.append_array(Schema.problems(m["massing"], Massing.SCHEMA, "%s.%s.massing" % [at, m["thing"]]))
			out.append_array(Deforms.problems(_drawn_warps(m.get("warps", []) as Array, 0.5)).duplicate())
		if row.get("faces") is Dictionary and Passes.faced_way(row["faces"], (file as Dictionary).get("world")).is_empty():
			out.append("%s.faces: \"%s\" is no way of world.passes with a `path`"
				% [at, (row["faces"] as Dictionary).get("camera", "")])
		if bool(row.get("aboard", false)) or use == "shelves":
			var ground: Variant = ((file as Dictionary).get("seen", {}) as Dictionary).get("land") \
				if (file as Dictionary).get("seen") is Dictionary else null
			if not (ground is Dictionary and (ground as Dictionary).has("torn")):
				out.append("%s: %s, and no land is torn (`seen.land.torn`)"
					% [at, "its layout is a crater's shelves" if use == "shelves"
					else "it stands aboard a torn piece"])
		if use == "strung":
			for msg in LineNet.problems(String(lay.get("kind", "")), lay.get("how")):
				out.append("%s.layout.%s" % [at, msg])
		seen[String(row["key"])] = true
	out.append_array(Routines.problems(file))
	out.append_array(SoundField.problems((file as Dictionary).get("heard")))
	out.append_array(HeardSpots.problems(file))
	var looks: Variant = (file as Dictionary).get("seen")
	if looks is Dictionary:
		out.append_array(AirField.problems((looks as Dictionary).get("air")))
		out.append_array(AirField.land_problems((looks as Dictionary).get("land")))
		var grounds: Variant = DataPath.at(looks, ["land", "grounds"])
		if grounds is Array:
			out.append_array(Aprons.problems(grounds, "seen.land.grounds"))
		out.append_array(SkyField.problems((looks as Dictionary).get("sky")))
		out.append_array(Cumulus.problems((looks as Dictionary).get("clouds")))
		out.append_array(Cloudscape.problems((looks as Dictionary).get("skies")))
		out.append_array(SunAir.problems(looks))
	return out


## [param file]'s rows with every default laid in; [] where it is not a distributions file.
static func rows_of(file: Variant) -> Array:
	if not (file is Dictionary) or not ((file as Dictionary).get("distributions") is Array):
		return []
	return stood_first(colored((Schema.filled(file, SCHEMA) as Dictionary)["distributions"] as Array))


## [param rows] with each thing set at one spot of its own (`one`) and reading nothing before it ([method reads_of]) moved
## ahead of the rest, the order among each kept: what is scattered or grown round a building reads it as standing, and a
## `clear` in its `keep` leaves room round it wherever the file wrote it.
static func stood_first(rows: Array) -> Array:
	var first: Array = []
	var rest: Array = []
	for row: Dictionary in rows:
		var lay: Variant = row.get("layout")
		var one := lay is Dictionary and String((lay as Dictionary).get("use", "")) == "one" \
			and not (lay as Dictionary).has("of")
		var alone := one and not _asks(row, "lane") and not _asks(row, "clear") and not _leads_round(row) \
			and not _keeps_off(row)
		(first if alone else rest).append(row)
	return first + rest


## [param rows] with no part left bare that another of them colors: a thing's parts are made white for their places to color
## ([constant ROW] `colors`), so a part a row says nothing of takes the set the first row to color that thing's gives it. A row
## tinted whole (`palette`) is as it says.
static func colored(rows: Array) -> Array:
	var said := {}                    # a thing -> its parts -> the set each is drawn from
	for row: Dictionary in rows:
		var own: Dictionary = row.get("colors", {})
		for m: Dictionary in row["members"]:
			said[m["thing"]] = (said.get(m["thing"], {}) as Dictionary).merged(own)
	return rows.map(func(row: Dictionary) -> Dictionary:
		var all := (row.get("colors", {}) as Dictionary).duplicate()
		if not (row.get("palette", []) as Array).is_empty() or (row["members"] as Array).size() != 1 or not all.is_empty():
			return row
		all.merge(said[((row["members"] as Array)[0] as Dictionary)["thing"]] as Dictionary)
		return row.merged({"colors": all}, true) if not all.is_empty() else row)


## [param rows] tuned as [param how] says, by their keys ([constant PlacedRows.ROW]): shown or not, how many of its copies,
## how large, how bright, its parts' sets of colors and the figure that plays it ([LivingDesign]) - each a hand's, over what the
## episode wrote. [method work] reads it (`tuned`).
static func tuned(rows: Array, how: Dictionary) -> Array:
	var out: Array = []
	for row: Dictionary in rows:
		var t: Variant = how.get(String(row["key"]))
		if not (t is Dictionary) or (t as Dictionary).is_empty():
			out.append(row)
			continue
		var now := row.duplicate()
		now["tuned"] = t
		if (t as Dictionary).get("figure") is Dictionary and row.get("acts") is Dictionary:
			now["tuned"] = (t as Dictionary).duplicate()
			(now["tuned"] as Dictionary).erase("figure")
			now["acts"] = (row["acts"] as Dictionary).merged({"figure": LivingFigures.own(t["figure"])}, true)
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
static func rings_of(row: Dictionary, most: int, courses: Array[Courses.Line] = []) -> Vector2i:
	var t: Array = row.get("tiles", [])
	var of := String((row["layout"] as Dictionary).get("of", "")) if row.get("layout") is Dictionary else ""
	if not of.is_empty() and Courses.named(courses, of) != null:
		return Vector2i(mini(int(t[0]), most), mini(int(t[1]), most)) if t.size() == 2 else Vector2i(0, most)
	if t.size() != 2 or most <= 0 or _follows(row):
		return Layouts.NOT_TILED
	return Vector2i(mini(int(t[0]), most), mini(int(t[1]), most))


## Whether row [param row] is laid on what a row before it stood, and not on one of the courses [param lines].
static func _follows(row: Dictionary, lines: Array = []) -> bool:
	if not row.get("layout") is Dictionary:
		return false
	var of := String((row["layout"] as Dictionary).get("of", ""))
	return not of.is_empty() and not lines.has(of)


## The share of its points a row laid over [param rings] with layout [param lay] keeps, thinned by [param thin], so that it makes
## no more than [param most]. On a ribbon only [param strip] of those tiles is there.
static func fitted(lay: Dictionary, rings: Vector2i, thin: Array, most: int, strip := Rect2()) -> float:
	if rings == Layouts.NOT_TILED or not ["scatter", "fields"].has(String(lay.get("use", ""))):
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
	if strip.has_area():
		var half := Tiles.reach(rings.y)
		var all := Rect2(-half, -half, half * 2.0, half * 2.0)
		n *= all.intersection(strip).get_area() / all.get_area()
	return clampf(float(most) / maxf(n, 1.0), 0.0005, 1.0)


## The variants of every member of [param rows], each `{thing, variant, warps}`: the warps added to the thing's own for it
## ([Deforms] steps, every roll drawn for the variant), `without` the parts left out of it ([method left_out]), `clear` where its
## glass is, `crosses` where it may be a bridge, `hung_on` where a row hangs on its walls, keyed `thing#variant` as [method work]
## reads their boxes.
static func variants_of(rows: Array) -> Dictionary:
	var out := {}
	var hung_on := {}
	for row: Dictionary in rows:
		var lay: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
		if String(lay.get("use", "")) in ["walls", "across", "strung"] \
				or String(lay.get("use", "")) == "on" and (lay.has("room") or String(lay.get("where", "")) in ["ridge", "over"]):
			hung_on[String(lay.get("of", ""))] = true
	for row: Dictionary in rows:
		for m: Dictionary in row["members"]:
			var n := clampi(int(m.get("variants", 1)), 1, VARIANTS_MOST)
			for v in n:
				var key := variant_key(String(m["thing"]), v, String(row["key"]))
				out[key] = {"thing": String(m["thing"]), "variant": v,
					"warps": _drawn_warps(m.get("warps", []) as Array, (v + 0.5) / n), "f": float(v) / float(maxi(n - 1, 1))}
				if row["layout"] is Dictionary and String((row["layout"] as Dictionary).get("use", "")) == "crossing":
					out[key]["crosses"] = true
				if not (m.get("without", []) as Array).is_empty():
					out[key]["without"] = PackedStringArray(m["without"])
				if bool(m.get("clear", false)):
					out[key]["clear"] = true
				if m.get("massing") is Dictionary:
					out[key]["massing"] = m["massing"]
				if hung_on.has(String(row["key"])):
					out[key]["hung_on"] = true
	return out


## Thing [param thing] (a copy of its own) with none of the parts named in [param names], nor what is in them.
static func left_out(thing: Dictionary, names: PackedStringArray) -> Dictionary:
	if not names.is_empty() and thing.get("parts") is Array:
		thing["parts"] = (thing["parts"] as Array).filter(func(p: Variant) -> bool:
			return not (p is Dictionary and names.has(String((p as Dictionary).get("name", "")))))
		for p: Variant in thing["parts"]:
			if p is Dictionary:
				left_out(p, names)
	return thing


## The key a member's variant is built and boxed under: its row's, so two rows may warp one thing their own ways.
static func variant_key(thing: String, v: int, row: String) -> String:
	return "%s#%s#%d" % [row, thing, v]


## Rows [param rows] worked with seed [param seed]: what each placed ([Placed]), in order. [param boxes] is each variant's box as
## built (meters, keyed by [method variant_key]); a member with none is left out, saying so. On [param land] (none: level) a copy
## stands where the land is lowest under it. [param sets] are the sets of colors in force ([method ColorSets.of]). In a world
## [param tiles] out (0: the middle alone), the rows laid over tiles are thinned as [param thin] says ([method Tiles.kept]).
##
## [param courses] are the lines across the world ([method Courses.of]): what rows follow, cross and are told by. On a ribbon
## nothing stands off [param strip] (cm, x then z).
static func work(rows: Array, boxes: Dictionary, seed: int, land: Landform = null, tiles := 0, thin: Array = [],
		sets: Dictionary = {}, courses: Array[Courses.Line] = [], strip := Rect2(), grown := {},
			bores: Array[PackedVector3Array] = [], forms: Array[RoundForm] = [], paved: Variant = null) -> Array[Placed]:
	var before := Before.new(tiles, courses)
	before.paved = paved
	before.bores = bores
	before.forms = forms
	before.grown = grown
	for row: Dictionary in rows:
		before.take(placed_of(row, before, boxes, seed, land, tiles, thin, sets, courses, strip))
	return before.rows


## What a row may read of the rows before it: those it is laid on or along ([member by_key]), what lanes and things are near
## ([constant HANDED] `lane`, `clear`), and how many copies there is still room for.
class Before:
	extends RefCounted
	var rows: Array[Placed] = []
	var by_key := {}
	var total := 0
	var all := MOST_ALL
	var names := PackedStringArray()
	var lanes: Layouts.Buckets = null      # the streets and what stands so far, filled where a law asks how near they are
	var things: Layouts.Buckets = null
	var things_up: Layouts.Buckets = null  # ...what stands on torn pieces apart: it is over the rest, not beside it
	var sides: Array[Vector3] = []         # ...each thing's half width, half depth and turn, as `things` numbers them
	var widths: Array[float] = []
	# what a row's city grew before the land was cut to its streets ([Layouts.Points], by key)
	var grown := {}
	var bores: Array[PackedVector3Array] = []      # the roads' own ways under the hills ([member Grades.bores])
	var forms: Array[RoundForm] = []               # the round forms of the world, for a row laid on one
	var paved: Variant = null                      # the file's `roads`, for what stands by one ([Kerbside])
	var _tiles := 0
	var _courses: Array[Courses.Line] = []

	func _init(tiles := 0, courses: Array[Courses.Line] = []) -> void:
		_tiles = tiles
		_courses = courses
		all = MOST_ALL_TILED if tiles > 0 else MOST_ALL
		var lines := PackedStringArray()
		for c in courses:
			lines.append(c.key)
		names = Distribution._names(lines)

	func take(p: Placed) -> void:
		total += p.count()
		rows.append(p)
		by_key[p.key] = p
		if lanes != null:
			Distribution._lanes_in(p, lanes, widths)
		if things != null:
			Distribution._things_in(p, things_up if p.aboard else things, sides)

	func lay_lanes() -> void:
		if lanes != null:
			return
		lanes = Layouts.Buckets.new(NEAR_CELL)
		for c in _courses:
			if float(c.spec.get("road", 0.0)) > 0.0:
				Distribution._road_in(c, lanes, widths, Tiles.reach(maxi(_tiles, ROADS_LEAST)))
		for p in rows:
			Distribution._lanes_in(p, lanes, widths)

	func lay_things() -> void:
		if things != null:
			return
		things = Layouts.Buckets.new(NEAR_CELL)
		things_up = Layouts.Buckets.new(NEAR_CELL)
		for p in rows:
			Distribution._things_in(p, things_up if p.aboard else things, sides)


## The keys of the rows [param row] reads of [param before] (the keys of those before it, in order): all of them where its law
## asks how near a lane or a thing is, else those its layout is laid on, round or across, and of [param rows] those whose
## streets its built things are kept off ([constant OFF_ROADS]).
##
## A crossing reads the crossings of [param rows] too: one water met by two courses is bridged once.
static func reads_of(row: Dictionary, before: PackedStringArray, rows: Array = []) -> PackedStringArray:
	if _asks(row, "lane") or _asks(row, "clear") or _leads_round(row):
		return before.duplicate()      # (a list handed on is the same list: the caller's goes on growing)
	var lay: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
	var said: Array = [String(lay.get("of", ""))]
	if _keeps_off(row):
		for r: Dictionary in rows:
			if r["layout"] is Dictionary and CUTS.has(String((r["layout"] as Dictionary).get("use", ""))):
				said.append(String(r["key"]))
	for list: String in ["with", "clear"]:
		for w: Variant in lay.get(list, []) if lay.get(list) is Array else []:
			said.append(String(w))
	if String(lay.get("use", "")) == "crossing":
		for r: Dictionary in rows:
			if r["layout"] is Dictionary and String((r["layout"] as Dictionary).get("use", "")) == "crossing":
				said.append(String(r["key"]))
	var out := PackedStringArray()
	for k in before:
		if said.has(k):
			out.append(k)
	return out


## What row [param row]'s `grown` city grows on [param land] as it is now.
static func grown_of(row: Dictionary, seed: int, courses: Array[Courses.Line], land: Landform) -> Layouts.Points:
	return _points(row, {}, _mix(seed, String(row["key"]).hash()), Layouts.NOT_TILED, [], 1.0, courses, land,
		float(_mix(seed, 0) % 1000))


## One row [param row] worked, the rest as [method work] has it: it reads of [param before] only what [method reads_of] says,
## and how many copies they have together.
static func placed_of(row: Dictionary, before: Before, boxes: Dictionary, seed: int, land: Landform = null, tiles := 0,
		thin: Array = [], sets: Dictionary = {}, courses: Array[Courses.Line] = [], strip := Rect2()) -> Placed:
	var own_seed := float(_mix(seed, 0) % 1000)
	var placed := Placed.new()
	placed.key = String(row["key"])
	var salt := placed.key.hash()
	if row["layout"] is Dictionary and String((row["layout"] as Dictionary).get("use", "")) == "strung":
		LineNet.place(row, before.by_key, boxes, _mix(seed, salt), land, sets, placed)
		return placed
	var rings := rings_of(row, tiles, courses)
	var host: Placed = before.by_key.get(String((row["layout"] as Dictionary).get("of", ""))) if row["layout"] is Dictionary \
		else null
	placed.aboard = land != null and not land.torn.is_empty() and (bool(row.get("aboard", false))
		or host != null and host.aboard)
	if placed.aboard:
		land = land.aboard()
	placed.afield = rings != Layouts.NOT_TILED or host != null and host.afield
	var most := mini(int(row.get("most", MOST)), before.all - before.total)
	var lay_of: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
	var share := fitted(lay_of, rings, thin, maxi(most, 1), strip)
	# (a patchwork of fields is the episode's, the same for every row and for the ground's paint)
	var first: Layouts.Points = before.grown.get(placed.key)
	var pts := first if first != null \
		else _points(row, before.by_key, seed if String(lay_of.get("use", "")) == "fields" else _mix(seed, salt), rings, thin,
		share, courses, land, own_seed, strip, before.bores, before.forms)
	if strip.has_area():
		pts = Layouts.within(pts, strip)
	var round_them: Detours = null
	if _leads_round(row) and not pts.streets.is_empty():
		var lay_wide := float(lay_of.get("street", 1.5))
		round_them = Detours.of(pts.streets, lay_wide, _in_the_way(before.rows, lay_wide))
		pts.streets = round_them.streets
		placed.bent = not round_them.bends.is_empty()
	if row.get("apron") is Dictionary:
		placed.apron = Schema.filled(row["apron"], Aprons.SCHEMA)
	placed.streets = pts.streets
	placed.winding = pts.winding
	placed.street_wide = pts.street_wide
	placed.squares = float(lay_of.get("squares", 1.0))
	placed.moving = row.get("moves") is Dictionary
	if placed.moving:
		placed.ways = pts.ways
		placed.way_up = pts.way_up
		placed.way_wide = pts.way_wide
	placed.street_width = float(lay_of.get("width", lay_of.get("street", lay_of.get("road", 0.0)))) \
		if not pts.streets.is_empty() else 0.0
	var use := String(lay_of.get("use", ""))
	var at_foot := use == "walls" and Layouts._v2(lay_of, "up", Vector2.ZERO) == Vector2.ZERO
	var around := use == "on" and String(lay_of.get("where", "")) == "round" or at_foot
	var grounded := land != null and (not use in ["on", "walls", "across", "on_lines", "form", "spans"] or around)
	var broken := grounded and not land.torn.is_empty() and not placed.moving
	var only := String(row.get("only_on", "any")) if land != null and land.spec.has("water") else "any"
	var level_of_water := float((land.spec["water"] as Dictionary).get("level", 0.0)) if only != "any" else 0.0
	var fronts_at := {}
	var holds_at := {}
	var made := Terms.compile(_terms_of(row), before.names)
	if not bool(made["ok"]):
		placed.problems.append(String(made["error"]))
		return placed
	var slots := before.names.duplicate()
	for t: Variant in made["code"]:
		slots.append(String((t as Array)[0]))
	# (what `keep` is worked from first: the rest is worked for the points it keeps alone)
	var parted := _parted(made["code"])
	var reads := {}
	for r: String in READS:
		reads[r] = slots.find(r) if _named(made["code"], r) else -1
	var members := _members(row, boxes, placed)
	if members.is_empty():
		return placed
	var tune: Dictionary = row.get("tuned", {})
	var many := float(tune.get("many", 1.0)) if bool(tune.get("shown", true)) else 0.0
	var larger := float(tune.get("size", 1.0))
	var unit := float(row.get("unit", 1.0))
	var brighter := float(tune.get("glow", 1.0))
	var palette: Array = row.get("palette", [])
	var apart: Array[Array] = []           # each part colored apart: its name, its set, its term, its draws' salt
	for part: Variant in row.get("colors", {}):
		var cs: ColorSets.ColorSet = sets.get(String((row["colors"] as Dictionary)[part]))
		if cs != null:
			var term := "paint_" + String(part).to_snake_case()
			apart.append([String(part), cs, slots.find(term), String(part).hash()])
	var stood_on: Footing = Footing.new(row["footing"], sets) if grounded and row.get("footing") is Dictionary \
		and not placed.moving else null
	var level := LevelGround.of(row, land, courses) if grounded else null
	var kerbside := Kerbside.of(before.paved, before.grown, placed, courses, land, before.bores) \
		if grounded and not placed.aboard and use != "crossing" else null
	var asks_lane := _asks(row, "lane")
	var asks_clear := _asks(row, "clear")
	var off_roads := _keeps_off(row) and not placed.aboard
	if asks_lane or off_roads:
		before.lay_lanes()
	var off_edge := PLOT_OFF_EDGE if PLOTTED.has(String(lay_of.get("use", ""))) else OFF_EDGE
	var widest := 0.0
	for wide in before.widths:
		widest = maxf(widest, wide)
	if asks_clear:
		before.lay_things()
	var faced := Layouts._v2(row, "faced", Vector2.INF)
	var ext := pts.extent
	var half := ext.size * 0.5
	var mid := ext.get_center()
	var reach := maxf(half.length(), 0.001)
	var lay_names: Array = []
	for k: Variant in pts.names:
		lay_names.append([slots.find(String(k)), pts.names[k]])
	var n := pts.count()
	var stepped := pts.names.has("step")
	var joined := grounded and stepped and level == null and stood_on == null and not placed.moving and _end_to_end(lay_of)
	# (a line whose own `lift` takes the land's height off, as a bridge's does, is where that puts it and never climbs the land)
	var spans_over := joined and _worked_from(made["code"], "lift", "ground")
	var points := Points.new()
	points.take(made["code"], slots, parted, reads, seed, salt, own_seed, many)
	points.pts = pts
	points.mid = mid
	points.half = half
	points.reach = reach
	points.lay_names = lay_names
	points.land = land
	points.courses = courses
	points.first_course = before.names.size() - courses.size() * 2
	points.lanes = before.lanes if asks_lane else null
	points.widths = before.widths
	points.things = (before.things_up if placed.aboard else before.things) if asks_clear else null
	points.sides = before.sides
	var bridged := pts.named("bridged")
	var open := _squares_of(before.by_key.get(String(lay_of.get("of", "")))) if use == "along" and not placed.moving else null
	var open_by := 1.0 if float(lay_of.get("side", 0.0)) < 0.0 else 0.7
	var kept := points.worked()
	for who in kept.size() / 2:
		if placed.count() >= most:
			placed.problems.append("past the most copies (%d): the rest left out" % most)
			break
		var i: int = kept[who * 2]
		var p := pts.at[i]
		var row_v: PackedFloat64Array = kept[who * 2 + 1]
		var mem: Dictionary = _pick(members, _read(row_v, reads, "pick", _draw(seed, salt, i, 5)))
		var variants: Array = mem["variants"]
		var vi := clampi(int(floor(_read(row_v, reads, "variant", _draw(seed, salt, i, 6)) * variants.size())), 0,
			variants.size() - 1)
		var vk := String(variants[vi])
		var box: AABB = boxes[vk]
		var is_built := bool(boxes.get(LevelGround.TOLD + vk, false)) and not bool(row.get("wild", false))
		var own := box.size * 100.0
		var by := unit if unit > 0.0 else _in_proportion(row_v, reads, own)
		var sz := _read(row_v, reads, "size", 1.0) * larger
		# far off it stands for the ones left out round it: as much wider as covers their ground, a little taller
		var bulk := pts.bulk[i] if i < pts.bulk.size() else 1.0
		var w := maxf(_read(row_v, reads, "w", own.x * by), 0.001) * sz * bulk
		if use == "across":
			# (from wall to wall, unless its law says how long it is)
			w = maxf(_read(row_v, reads, "w", pts.lot[i].x), 0.001)
		var h := maxf(_read(row_v, reads, "h", own.y * by), 0.001) * sz * pow(bulk, BULK_TALL)
		var d := maxf(_read(row_v, reads, "d", own.z * by), 0.001) * sz * (bulk if not stepped else 1.0)
		var yaw := pts.yaw[i] + _read(row_v, reads, "turn", 0.0)
		var at := p + Vector2(_read(row_v, reads, "dx", 0.0), _read(row_v, reads, "dz", 0.0))
		if faced != Vector2.INF:
			yaw += rad_to_deg(atan2(faced.x - at.x, faced.y - at.y)) - pts.yaw[i]
		if open != null and open.holds(at, open_by):
			continue           # (what lines a street leaves the squares clear; what stands beside it may stand at their edge)
		if use == "walls":
			# (its back to the wall, however it is turned there)
			var out_by := deg_to_rad(pts.yaw[i])
			var turned := deg_to_rad(yaw) - out_by
			at += Vector2(sin(out_by), cos(out_by)) * (absf(cos(turned)) * d + absf(sin(turned)) * w) * 0.5
		if level != null:
			at = level.spot(at, w, d, yaw, is_built)
			if at == Vector2.INF:
				continue           # (no level ground near it)
		if only != "any" and not _all_on(land, at, w, d, yaw, level_of_water, only == "water"):
			continue
		if round_them != null and round_them.meets(at, Vector2(w, d), deg_to_rad(yaw)):
			continue           # (a street bends over this ground)
		if off_roads and is_built and _read(row_v, reads, "lift", 0.0) < h \
				and _over_lane(at, Vector2(w, d), deg_to_rad(yaw), before.lanes, before.widths, widest,
					off_edge):
			continue           # (on a road or a track, or against it)
		if broken and not bool(row.get("overhangs", false)) and land.misplaced(at, w, d, yaw):
			continue           # (across a crater's rim, or the edge of a shelf)
		var span: Bridging.Span = null
		var spanned := Transform3D.IDENTITY
		if bridged[i] != 0.0 and grounded:
			var told: Vector3 = boxes.get(Bridging.TOLD + vk, Vector3(1.0, 1.0, 0.0))
			if Bridging.is_one(w, d, _named_at(pts, "over", i), told):
				if bridged[i] < 0.0:
					continue       # (no road comes to both banks there, or one is there already)
				span = _span_at(pts, i)
				var long_x := own.x > own.z if told.z > 0.0 else w > d
				var lies := Bridging.stood(span, box, told, long_x)
				var made_as := Bridging.size_of(span, told)
				placed.spans.append(span.from)
				placed.spans.append(span.to)
				placed.span_wide.append(span.wide)
				placed.span_steps.append(span.steps.x)
				placed.span_steps.append(span.steps.y)
				_steps(placed, span, made_as.x, land, Footing.new(Footing.said(row), sets), _draw(seed, salt, i, 9))
				var ends := span.deck()
				at = Vector2(ends[0].x + ends[1].x, ends[0].z + ends[1].z) * 0.5
				w = made_as.z if long_x else made_as.x
				h = made_as.y
				d = made_as.x if long_x else made_as.z
				yaw = rad_to_deg(atan2(span.way().x, span.way().y)) + (90.0 if long_x else 0.0)
				spanned = lies
		var low := land.under(at, w, d, yaw) if grounded else 0.0
		var bottom := (pts.base[i] if not (around and grounded) else 0.0) + _read(row_v, reads, "lift", 0.0) \
			+ (maxf(land.before(at, w, d, yaw), low) if stood_on != null else low)
		var stood: Footing = stood_on
		var door: Vector4 = boxes.get(Kerbside.DOOR + vk, Vector4.ZERO)
		if span == null and grounded and not placed.moving and door != Vector4.ZERO:
			var opens := _opens_at(placed, kerbside, land, door, at, Vector3(w, h, d), yaw, stood_on != null)
			if opens > bottom:
				bottom = opens
				stood = stood_on if stood_on != null else Footing.new(Footing.said(row), sets)
		elif span == null and kerbside != null and not placed.moving and _read(row_v, reads, "lift", 0.0) >= 0.0:
			var on := kerbside.over(at, maxf(w, d))
			bottom = maxf(bottom, on) if not is_nan(on) else bottom
		if span == null and stood != null and bottom - low > FOOTING_LEAST:
			stood.dug(placed, at, Vector3(w, bottom - low, d), yaw, low, _draw(seed, salt, i, 9))
		if use == "on_lines":
			bottom -= h        # (it hangs: its top is at the line)
		var climb := Vector2.ZERO
		if spans_over:
			bottom += land.height_at(p.x, p.y) - low
		elif joined and span == null:
			var ends := _ends_of(land, at, Vector2(w, d), yaw, pts.yaw[i], _named_at(pts, "step", i))
			if ends != Vector2.INF:
				bottom += (ends.x + ends.y) * 0.5 - low
				climb = Vector2.from_angle(deg_to_rad(90.0 - pts.yaw[i])) * (ends.y - ends.x) / _named_at(pts, "step", i)
		var scale := Vector3(w / maxf(own.x, 0.001), h / maxf(own.y, 0.001), d / maxf(own.z, 0.001))
		var basis := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(scale)
		if climb != Vector2.ZERO:
			# (slid up along its way, never tipped: its posts stay plumb and its ends meet the next ones')
			basis = Basis(Vector3(1.0, climb.x, 0.0), Vector3.UP, Vector3(0.0, climb.y, 1.0)) * basis
		var centre := box.get_center()
		var foot := basis * Vector3(centre.x, box.position.y, centre.z)
		var origin := Vector3(at.x * 0.01, bottom * 0.01, at.y * 0.01) - foot
		if span != null:
			bottom = (spanned * Vector3(centre.x, box.position.y, centre.z)).y * 100.0
			basis = spanned.basis
			origin = spanned.origin
		if i < pts.frames.size():
			# (it stands as the form it is on says, not on the ground: its foot there, turned about its own up)
			var f := pts.frames[i]
			var turned := deg_to_rad(yaw)
			var forward := (absf(cos(turned)) * d + absf(sin(turned)) * w) * 0.5 if pts.backed else 0.0
			basis = f.basis * Basis(Vector3.UP, turned) * Basis.from_scale(scale)
			var stands := f.origin + f.basis * Vector3(at.x - p.x, _read(row_v, reads, "lift", 0.0), at.y - p.y + forward)
			origin = stands * 0.01 - basis * Vector3(centre.x, box.position.y, centre.z)
			at = Vector2(stands.x, stands.z)
			bottom = stands.y + minf(f.basis.y.y, 0.0) * h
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
		if placed.moving:
			(placed.copies[vk] as InstancedProps.Copies).on.append(Vector2(_named_at(pts, "line", i) * float(maxi(
				pts.ways.size() - 1, 1)), _named_at(pts, "out", i)))
			var up := _read(row_v, reads, "lift", 0.0)
			if kerbside != null and up >= 0.0 and not is_nan(kerbside.over(at, maxf(w, d))):
				# (its way is the land's own height there: it goes on the paving, and beyond the road's edge on the pavement)
				up = maxf(up, RoadStrips.OVER
					+ (kerbside.kerb() if bool((row["moves"] as Dictionary).get("edge", false)) else 0.0))
			(placed.copies[vk] as InstancedProps.Copies).lift.append(up)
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
		if boxes.has(WallSpots.TOLD + vk):
			if not fronts_at.has(vk):
				fronts_at[vk] = placed.fronts.size()
				placed.fronts.append(boxes[WallSpots.TOLD + vk])
			placed.front.append(int(fronts_at[vk]))
		if boxes.has(LineNet.HOLDS + vk):
			if not holds_at.has(vk):
				holds_at[vk] = placed.holds.size()
				placed.holds.append(boxes[LineNet.HOLDS + vk])
			placed.hold.append(int(holds_at[vk]))
	if bool(row.get("lived", false)) and not placed.streets.is_empty():
		_lived_along(placed)
	return placed


# The least height (cm) at which door [param door] ([method Kerbside.door_of]) of a thing [param size] at [param at], turned
# [param yaw], is clear of what it opens on: the pavement of the road it faces, its way there laid, else the land before it -
# asked only of a thing on a footing ([param footed]) or no deeper in than its law put it.
static func _opens_at(placed: Placed, kerbside: Kerbside, land: Landform, door: Vector4, at: Vector2, size: Vector3, yaw: float,
		footed: bool) -> float:
	var sill := door.y * size.y
	var p := Kerbside.place(door, at, size, yaw)
	var wide := door.z * size.x
	var met := kerbside.before(p, wide, yaw) if kerbside != null else null
	if met == null:
		return (land.before(at, size.x, size.z, yaw) if footed else land.under(at, size.x, size.z, yaw)) + Kerbside.SILL - sill
	if met.gap - door.w * size.z > Kerbside.SET_BACK:
		placed.doorways.append(Vector3(p.x, met.level, p.y))
		placed.doorways.append(Vector3(met.edge.x, met.level, met.edge.y))
		placed.doorway_wide.append(maxf(wide * 1.6, 0.6))
	return met.level + Kerbside.SILL - sill


# Whether layout [param lay] sets a piece in the middle of each step, so that pieces as long as it meet: a track, a wall, a fence.
static func _end_to_end(lay: Dictionary) -> bool:
	match String(lay.get("use", "")):
		"along":
			return String(lay.get("at", "steps")) == "between"
		"on":
			return String(lay.get("where", "")) == "round"
		"fields":
			return true
	return false


## How long a piece is beside its step, at the least and the most, to be one of a line laid end to end.
const JOINED := Vector2(0.9, 1.5)


# How high the land is where a piece at [param at], [param size] across and deep (cm) and turned [param yaw], meets the one
# before it and the one after, [param step] apart along [param way] (degrees), the lowest across its width: one height for both
# pieces that meet there. [code]Vector2.INF[/code] for one that does not reach the next, which stands level.
static func _ends_of(land: Landform, at: Vector2, size: Vector2, yaw: float, way: float, step: float) -> Vector2:
	var turned := deg_to_rad(yaw - way)
	var long := absf(cos(turned)) * size.y + absf(sin(turned)) * size.x
	if step <= 0.0 or long < step * JOINED.x or long > step * JOINED.y:
		return Vector2.INF
	var along := Vector2.from_angle(deg_to_rad(90.0 - way)) * step * 0.5
	var wide := absf(cos(turned)) * size.x + absf(sin(turned)) * size.y
	return Vector2(land.under(at - along, wide, 0.0, way), land.under(at + along, wide, 0.0, way))


# Whether the streets of row [param row] are a grid's, laid with no thought of what stands: they are led round it ([Detours]).
static func _leads_round(row: Dictionary) -> bool:
	return row["layout"] is Dictionary and String((row["layout"] as Dictionary).get("use", "")) == "blocks"


## How long the pieces are that a street is looked at in for what stands along it, how far past a thing's own side and the
## street's edge it is still along it, how long a gap in a row of them is still a street, and how short a stretch is none (cm).
const LIVED_STEP := 5.0
const LIVED_BY := 10.0
const LIVED_GAP := 60.0
const LIVED_LEAST := 28.0


# The streets of [param p] cut back to where something of it stands along them, each stretch as wide as it was.
static func _lived_along(p: Placed) -> void:
	var cell := 40.0
	var by_cell := {}
	for j in p.count():
		(by_cell.get_or_add(Vector2i((p.at[j] / cell).floor()), []) as Array).append(j)
	var streets := PackedVector2Array()
	var wide := PackedFloat32Array()
	for k in p.streets.size() / 2:
		var a := p.streets[k * 2]
		var b := p.streets[k * 2 + 1]
		var each := p.street_wide[k] if k < p.street_wide.size() else p.street_width
		var n := maxi(ceili(a.distance_to(b) / LIVED_STEP), 1)
		var from := -1
		var to := -1
		var kept: Array[Vector2i] = []
		for i in n:
			var at := a.lerp(b, (i + 0.5) / n)
			var c := Vector2i((at / cell).floor())
			var lived := false
			for x in range(c.x - 1, c.x + 2):
				for z in range(c.y - 1, c.y + 2):
					for j: int in by_cell.get(Vector2i(x, z), []):
						lived = lived or p.at[j].distance_to(at) < (maxf(p.size[j].x, p.size[j].z) + each) * 0.5 + LIVED_BY
			if not lived:
				continue
			if from >= 0 and (i - to) * a.distance_to(b) / n > LIVED_GAP:
				kept.append(Vector2i(from, to))
				from = -1
			from = i if from < 0 else from
			to = i
		if from >= 0:
			kept.append(Vector2i(from, to))
		for part in kept:
			if part.y - part.x + 1 < n and (part.y - part.x + 1) * a.distance_to(b) / n < LIVED_LEAST:
				continue
			streets.append(a.lerp(b, float(part.x) / n))
			streets.append(a.lerp(b, float(part.y + 1) / n))
			if not p.street_wide.is_empty():
				wide.append(each)
	p.streets = streets
	p.street_wide = wide


## The layouts that set things down with no thought of the streets cut before them: what is built there stands off every one
## ([method _over_lane]). What is laid along a street, across it or at a spot written for it stands where that put it.
const OFF_ROADS := ["grid", "blocks", "scatter", "lanes", "fields", "grown", "spiral", "rings", "quarters"]
## The layouts that cut streets.
const CUTS := ["blocks", "lanes", "grown", "rings", "quarters"]
## How near a street's edge a thing's side may come (cm): on open ground so far off it that what goes by has room; on a plot a
## little over it, as eaves do and the corner of a house turned a little.
const OFF_EDGE := 1.5
const PLOT_OFF_EDGE := -0.3
## The layouts of plots, which are cut along streets of their own.
const PLOTTED := ["blocks", "lanes", "grown", "quarters"]


# Whether the built things of row [param row] are kept off the streets cut before it: none that goes about or is a figure's.
static func _keeps_off(row: Dictionary) -> bool:
	if not row["layout"] is Dictionary or row.has("wanders") or row.has("acts") or row.get("moves") is Dictionary:
		return false
	var lay: Dictionary = row["layout"]
	var use := String(lay.get("use", ""))
	return OFF_ROADS.has(use) or use == "on" and String(lay.get("where", "")) == "round"


# What of [param rows] a street [param wide] wide goes round: each thing standing on the ground wider than it.
static func _in_the_way(rows: Array, wide: float) -> Array[Detours.Thing]:
	var out: Array[Detours.Thing] = []
	for p: Placed in rows:
		if p.moving or not p.spans.is_empty():
			continue
		for j in p.count():
			var sz := p.size[j]
			if minf(sz.x, sz.z) > wide and maxf(sz.x, sz.z) <= THING_WIDEST:
				out.append(Detours.Thing.of(p.at[j], Vector2(sz.x, sz.z), deg_to_rad(p.yaw[j])))
	return out


# The crossing point [param i] of [param pts] is, as [method _crossed] told it.
static func _span_at(pts: Layouts.Points, i: int) -> Bridging.Span:
	var out := Bridging.Span.new()
	var yaw := deg_to_rad(pts.yaw[i] + _named_at(pts, "skew", i))
	var half := Vector2(sin(yaw), cos(yaw)) * _named_at(pts, "bridge_long", i) * 0.5
	var middle := Vector2(_named_at(pts, "bridge_x", i), _named_at(pts, "bridge_z", i))
	out.from = Vector3(middle.x - half.x, _named_at(pts, "road_from", i), middle.y - half.y)
	out.to = Vector3(middle.x + half.x, _named_at(pts, "road_to", i), middle.y + half.y)
	out.wide = _named_at(pts, "wide", i)
	out.water = _named_at(pts, "water_wide", i)
	out.bed = _named_at(pts, "water_bed", i)
	out.steps = Vector2(_named_at(pts, "steps_from", i), _named_at(pts, "steps_to", i))
	return out


# The steps of bridge [param span], [param wide] cm wide, each a block from the ground up.
static func _steps(placed: Placed, span: Bridging.Span, wide: float, land: Landform, by: Footing, own: float) -> void:
	by.wider = 0.0
	var yaw := rad_to_deg(atan2(span.way().x, span.way().y))
	var long := Bridging.tread(span)
	for top in Bridging.flight(span):
		var low := land.under(Vector2(top.x, top.z), wide, long, yaw)
		if top.y > low:
			by.dug(placed, Vector2(top.x, top.z), Vector3(wide, top.y - low, long), yaw, low, own)


## Every stretch the bridges among [param placed] carry a road over, its two ends each ([member Placed.spans]): a deck, and the
## steps to it.
static func spans_of(placed: Array[Placed]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in placed:
		for k in p.span_wide.size():
			var span := p.span(k)
			var ends := span.deck()
			if span.steps.x > 0.0:
				out.append_array(PackedVector3Array([span.from, ends[0]]))
			out.append_array(ends)
			if span.steps.y > 0.0:
				out.append_array(PackedVector3Array([ends[1], span.to]))
	return out


## The least gap under a copy that is walled (cm), and how far a footing goes on into the ground.
const FOOTING_LEAST := 0.05
const FOOTING_IN := 0.6


## The footings of a row ([constant ROW] `footing`): a box under each copy that needs one, [method prop] scaled to it.
class Footing:
	extends RefCounted
	var wider := 0.12
	var colors: ColorSets.ColorSet = null

	func _init(said: Dictionary, sets: Dictionary) -> void:
		wider = float(said.get("wider", 0.12))
		colors = sets.get(String(said.get("color", "")))

	## What row [param row] says of its footings; for one that says nothing, dressed stone in the first of its own colors (the
	## steps of its bridges are built so).
	static func said(row: Dictionary) -> Dictionary:
		if row.get("footing") is Dictionary:
			return row["footing"]
		var own: Dictionary = row.get("colors", {})
		return {"texture": "ashlar", "color": String(own.values()[0]) if not own.is_empty() else ""}

	## The box as a prop, a decimeter each way: its stones stay the size written however it is stretched.
	static func prop(said: Dictionary) -> Dictionary:
		var texture := String(said.get("texture", "rubble"))
		return {"things": [{"name": "footing", "parts": [{"name": "footing", "shape": "box", "size": [10.0, 10.0, 10.0],
			"round": 0.0, "material": "footing"}]}], "materials": {"footing": {"kind": "wood" if texture == "planks" else "stone",
			"color": "#efede8" if not String(said.get("color", "")).is_empty() else "#8d8880", "color2": "#77726a"
				if not String(said.get("color", "")).is_empty() else "#4d4943",
			"polish": 0.05, "texture": texture, "bumps": 0.6, "texture_size": float(said.get("size", 0.5)), "weather": 0.4}}}

	func dug(placed: Placed, at: Vector2, size: Vector3, yaw: float, low: float, own: float) -> void:
		if placed.footing == null:
			placed.footing = InstancedProps.Copies.new()
		var basis := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(Vector3(size.x + wider * 2.0, size.y + FOOTING_IN,
			size.z + wider * 2.0) * 0.1)
		placed.footing.add(Transform3D(basis, Vector3(at.x, low - FOOTING_IN, at.y) * 0.01),
			colors.drawn(own, fposmod(own * 7.31, 1.0), fposmod(own * 13.7, 1.0), fposmod(own * 29.3, 1.0)) if colors != null
				else Color.WHITE, 0.0, own)


## A row's law worked at each of its points, for those it keeps ([method worked]): what [method work] asks of a point before it
## stands anything there. Many points are worked side by side, on threads of its own that are all done before it answers.
##
## Nothing is worked that no term of the law reads: how near a lane is, how near what stands, how far aside of each course.
class Points:
	extends RefCounted
	## The fewest points worth a thread, and the most threads.
	const EACH := 1500
	const THREADS := 5
	var pts: Layouts.Points = null
	var mid := Vector2.ZERO
	var half := Vector2.ONE
	var reach := 1.0
	var lay_names: Array = []
	var land: Landform = null
	var courses: Array[Courses.Line] = []
	var first_course := 0
	var lanes: Layouts.Buckets = null
	var widths: Array[float] = []
	var widest := 0.0
	var things: Layouts.Buckets = null
	var sides: Array[Vector3] = []
	var _size := 0
	var _sift: GDScript = null
	var _run: GDScript = null
	var _reads := {}
	var _seed := 0
	var _salt := 0
	var _own := 0.0
	var _many := 1.0
	var _asked := PackedByteArray()

	## The law [param code] over [param slots], parted as [method Distribution._parted] parted it, its reads where [param reads]
	## says, for draws of [param seed] and [param salt], [param many] of its points kept.
	func take(code: Array, slots: PackedStringArray, parted: Array, reads: Dictionary, seed: int, salt: int, own: float,
			many: float) -> void:
		_size = slots.size()
		_sift = Terms.fast(parted[0], slots) if not (parted[0] as Array).is_empty() else null
		_run = Terms.fast(parted[1], slots)
		_reads = reads
		_seed = seed
		_salt = salt
		_own = own
		_many = many
		_asked.resize(slots.size())
		for t: Array in code:
			for step: Array in t[1]:
				var at := slots.find(String(step[1])) if int(step[0]) == Formula.VAR else -1
				if at >= 0:
					_asked[at] = 1

	## Each point kept: which it is, then every name's value there, one after the other. Points on stretches of street
	## ([member Layouts.Points.link]) are kept a stretch at a time: all of one where the law keeps most of it, else none, so no
	## street is left broken or running on past its last junction into nothing.
	func worked() -> Array:
		var out := _worked()
		if pts.link.size() != pts.count() or pts.count() == 0:
			return out
		var total := {}
		for l: int in pts.link:
			total[l] = int(total.get(l, 0)) + 1
		var kept := {}
		for k: int in range(0, out.size(), 2):
			var l := pts.link[int(out[k])]
			kept[l] = int(kept.get(l, 0)) + 1
		var whole: Array = []
		var had := {}
		for k: int in range(0, out.size(), 2):
			var i := int(out[k])
			var l := pts.link[i]
			if l < 0 or int(kept[l]) * 2 > int(total[l]):
				whole.append(i)
				whole.append(out[k + 1])
				had[i] = true
		for i in pts.count():
			var l := pts.link[i]
			if l >= 0 and not had.has(i) and int(kept.get(l, 0)) * 2 > int(total[l]):
				whole.append(i)
				whole.append(_value(i))
		return whole

	func _worked() -> Array:
		for w in widths:
			widest = maxf(widest, w)
		var n := pts.count()
		var threads := clampi(n / EACH, 1, mini(THREADS, maxi(OS.get_processor_count() - 2, 1)))
		if threads <= 1:
			return _stretch(0, n)
		var running: Array[Thread] = []
		for k in threads:
			var t := Thread.new()
			t.start(_stretch.bind(n * k / threads, n * (k + 1) / threads))
			running.append(t)
		var out: Array = []
		for t in running:
			out.append_array(t.wait_to_finish() as Array)
		return out

	## Every name's value at point [param i] of [param n], the law's sifting done.
	func _row(i: int, n: int) -> PackedFloat64Array:
		var p := pts.at[i]
		var v := PackedFloat64Array()
		v.resize(_size)
		v[0] = i
		v[1] = n
		v[2] = float(i) / float(maxi(n - 1, 1))
		v[3] = p.x
		v[4] = p.y
		v[5] = (p.x - mid.x) / maxf(half.x, 0.001)
		v[6] = (p.y - mid.y) / maxf(half.y, 0.001)
		v[7] = clampf(p.distance_to(mid) / reach, 0.0, 1.0)
		v[8] = pts.lot[i].x
		v[9] = pts.lot[i].y
		v[10] = pts.yaw[i]
		v[11] = pts.base[i]
		for k in 4:
			v[12 + k] = Distribution._draw(_seed, _salt, i, k)
		v[16] = _own
		if land != null and _asked[17] != 0:
			v[17] = land.height_at(p.x, p.y)
		if land != null and _asked[18] != 0:
			v[18] = land.slope_at(p.x, p.y)
		v[19] = p.length()
		v[20] = Tiles.ring(p)
		v[21] = Distribution._lane_near(p, lanes, widths, widest) if lanes != null else Distribution.NOT_NEAR
		v[22] = Distribution._thing_near(p, things, sides) if things != null else Distribution.NOT_NEAR
		v[23] = land.wet_at(p.x, p.y) if land != null and _asked[23] != 0 else Landform.DRY
		v[24] = land.off_rim(p.x, p.y) if land != null and _asked[24] != 0 else Landform.NO_SHORE
		if _asked[25] != 0 or _asked[26] != 0:
			var g := Gathered.at(p, land.gather() if land != null else Gathered.SIZE)
			v[25] = g.x
			v[26] = g.y
		for c in courses.size():
			if _asked[first_course + c * 2] != 0:
				v[first_course + c * 2] = courses[c].aside(p)
			v[first_course + c * 2 + 1] = courses[c].along(p)
		for ln: Array in lay_names:
			if int(ln[0]) >= 0:
				v[int(ln[0])] = (ln[1] as PackedFloat32Array)[i]
		if _sift != null:
			v = _sift.call(&"run", v)
		return v

	## The law's values at point [param i], kept or not.
	func _value(i: int) -> PackedFloat64Array:
		return _run.call(&"run", _row(i, pts.count()))

	func _stretch(from: int, to: int) -> Array:
		var out: Array = []
		var n := pts.count()
		for i in range(from, to):
			var v := _row(i, n)
			if Distribution._read(v, _reads, "keep", 1.0) <= 0.5 or _many < 1.0 and Distribution._draw(_seed, _salt, i, 9) \
				>= _many:
				continue
			out.append(i)
			out.append(_run.call(&"run", v))
		return out


## How far out (tiles) a road along a course is told to what stands near it, at the least: as far as the world is tiled, and as a
## layout over no tiles may reach.
const ROADS_LEAST := 8


# Whether the whole of a footprint [param w] by [param d] at [param at], turned [param yaw] degrees, is under water at [param
# level] ([param under]), or the whole of it over.
static func _all_on(land: Landform, at: Vector2, w: float, d: float, yaw: float, level: float, under: bool) -> bool:
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var p := at + (corner * Vector2(w, d) * 0.5).rotated(-deg_to_rad(yaw))
		if (land.height_at(p.x, p.y) < level) != under:
			return false
	return true


static func _named_at(pts: Layouts.Points, name: String, i: int) -> float:
	return (pts.names[name] as PackedFloat32Array)[i] if pts.names.has(name) else 0.0


## The terms of [param code] parted in two, each in its order: those `keep` is worked from, and the rest; none and all where no
## term is named so.
static func _parted(code: Array) -> Array:
	var first: Array = []
	var rest: Array = []
	if not _named(code, "keep"):
		return [first, code]
	var need := _needed(code, "keep")
	for t: Array in code:
		(first if need.has(String(t[0])) else rest).append(t)
	return [first, rest]


# The names the term [param name] of [param code] is worked from, its own and theirs in turn (a set).
static func _needed(code: Array, name: String) -> Dictionary:
	var need := {name: true}
	for i in range(code.size() - 1, -1, -1):
		if need.has(String(code[i][0])):
			for step: Array in code[i][1]:
				if int(step[0]) == Formula.VAR:
					need[String(step[1])] = true
	return need


# Whether term [param name] of [param code] is there and is worked from [param from].
static func _worked_from(code: Array, name: String, from: String) -> bool:
	return _named(code, name) and _needed(code, name).has(from)


## The road along course [param c], as far as [param far] cm out, put in [param lanes] as a street is.
static func _road_in(c: Courses.Line, lanes: Layouts.Buckets, widths: Array[float], far: float) -> void:
	widths.append(float(c.spec["road"]))
	for way in c.within(-1.0, far, 2.0):
		for k in way.size() - 1:
			lanes.put((way[k] + way[k + 1]) * 0.5, widths.size() - 1, way[k])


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
	var same := p.street_width
	for k in p.streets.size() / 2:
		var a := p.streets[k * 2]
		var b := p.streets[k * 2 + 1]
		var n := maxi(1, ceili(a.distance_to(b) * 0.5))
		if k < p.street_wide.size() and p.street_wide[k] != same:
			same = p.street_wide[k]
			widths.append(same)
		for i in n:
			# (each stretch is kept by its middle, with where it begins: the rest of it is as far the other way)
			lanes.put(a.lerp(b, (float(i) + 0.5) / float(n)), widths.size() - 1, a.lerp(b, float(i) / float(n)))


## What [param p] stood, put in [param things], each numbered by its half width, half depth and turn in [param sides].
static func _things_in(p: Placed, things: Layouts.Buckets, sides: Array[Vector3]) -> void:
	if p.moving:
		return
	for j in p.count():
		var sz := p.size[j]
		if maxf(sz.x, sz.z) > THING_WIDEST:
			continue
		sides.append(Vector3(sz.x * 0.5, sz.z * 0.5, deg_to_rad(p.yaw[j])))
		# (kept by points all over its ground, no farther apart than a square, so it is found from beside any of its sides)
		var across := Vector2(sz.x, 0.0).rotated(-sides[sides.size() - 1].z)
		var deep := Vector2(0.0, sz.z).rotated(-sides[sides.size() - 1].z)
		var nx := maxi(1, ceili(sz.x / NEAR_CELL))
		var nz := maxi(1, ceili(sz.z / NEAR_CELL))
		for a in nx:
			for b in nz:
				things.put(p.at[j] + across * ((float(a) + 0.5) / float(nx) - 0.5) + deep * ((float(b) + 0.5) / float(nz) - 0.5),
					sides.size() - 1, p.at[j])


static func _lane_near(p: Vector2, lanes: Layouts.Buckets, widths: Array[float], widest: float) -> float:
	var best := NOT_NEAR
	for r in NEAR_CELLS + 1:
		# (a stretch is kept by its middle: no part of one so many squares off is nearer than this)
		if best <= float(r - 1) * NEAR_CELL - 1.2 - widest * 0.5:
			break
		for cell in lanes.ring(p, r):
			for e: Array in cell:
				var mid: Vector2 = e[0]
				var from: Vector2 = e[2]
				best = minf(best, Geometry2D.get_closest_point_to_segment(p, from, mid * 2.0 - from).distance_to(p)
					- widths[int(e[1])] * 0.5)
	return best


# Whether the edge of a street of [param lanes] comes nearer than [param off] cm to any of the ground [param size] (x, z) about
# [param at], turned [param turn] (rad): the whole of it is asked, where the law's `lane` is told of its middle alone.
static func _over_lane(at: Vector2, size: Vector2, turn: float, lanes: Layouts.Buckets, widths: Array[float],
		widest: float, off: float) -> bool:
	var half := size * 0.5
	# (a stretch is kept by its middle, and is as long as [method _lanes_in] and [method _road_in] cut it)
	var far := half.length() + widest * 0.5 + maxf(off, 0.0) + 1.2
	for r in ceili(far / NEAR_CELL) + 1:
		for cell in lanes.ring(at, r):
			for e: Array in cell:
				var mid: Vector2 = e[0]
				if mid.distance_to(at) > far:
					continue
				var a := ((e[2] as Vector2) - at).rotated(turn)
				var b := (mid * 2.0 - (e[2] as Vector2) - at).rotated(turn)
				if _aside_of(half, a, b) < widths[int(e[1])] * 0.5 + off:
					return true
	return false


# How far the stretch from [param a] to [param b] is from a rectangle about 0, [param half] its half sides: 0 where they meet.
static func _aside_of(half: Vector2, a: Vector2, b: Vector2) -> float:
	var corners := [half, Vector2(half.x, -half.y), -half, Vector2(-half.x, half.y)]
	var best := minf((a.abs() - half).max(Vector2.ZERO).length(), (b.abs() - half).max(Vector2.ZERO).length())
	for k in 4:
		var c: Vector2 = corners[k]
		if best <= 0.0 or Geometry2D.segment_intersects_segment(a, b, c, corners[(k + 1) % 4]) != null:
			return 0.0
		best = minf(best, Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c))
	return best


static func _thing_near(p: Vector2, things: Layouts.Buckets, sides: Array[Vector3]) -> float:
	var best := NOT_NEAR
	for r in NEAR_CELLS + 1:
		if best <= float(r - 2) * NEAR_CELL:
			break
		for cell in things.ring(p, r):
			for e: Array in cell:
				var s := sides[int(e[1])]
				var q := (p - (e[2] as Vector2)).rotated(s.z).abs() - Vector2(s.x, s.y)
				best = minf(best, maxf(q.x, q.y) if q.x <= 0.0 and q.y <= 0.0 else q.max(Vector2.ZERO).length())
	return best


## Every name a point's law is handed: [constant HANDED], in order, then every name a layout says, then two a course of [param
## lines]: its own name, how far aside of it the point is (cm: below 0 to its left as it runs, above 0 to its right), and that
## with `_at`, how far along it.
static func _names(lines: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var out := PackedStringArray(HANDED.keys())
	for k: Variant in Layouts.REGISTRY:
		for nm: Variant in ((Layouts.REGISTRY[k] as Dictionary)["names"] as Dictionary):
			if not out.has(String(nm)):
				out.append(String(nm))
	for k in lines:
		out.append(k)
		out.append(k + "_at")
	return out


## Row [param row]'s law as [Terms] takes it: `[name, formula]` each. A term its author named as a constant is named (`e`, how far
## out on an ellipse) is that term in every formula of the law, never the constant; and so is one named as what only another
## layout says of its points, so that a layout may say more without a law written before it being refused.
static func _terms_of(row: Dictionary) -> Array:
	var lay: Dictionary = row["layout"] if row.get("layout") is Dictionary else {}
	var said: Dictionary = (Layouts.REGISTRY.get(String(lay.get("use", "")), {}) as Dictionary).get("names", {})
	var others := {}
	for k: Variant in Layouts.REGISTRY:
		others.merge((Layouts.REGISTRY[k] as Dictionary).get("names", {}) as Dictionary)
	var out: Array = []
	var own := {}
	for t: Variant in row.get("law", []):
		if t is Dictionary:
			var nm := String((t as Dictionary).get("name", ""))
			if Formula.CONSTANTS.has(nm) or others.has(nm) and not (said.has(nm) or HANDED.has(nm) or READS.has(nm)):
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


# How many times its own size [w, h, d] (cm) a copy is that its law says some of: as many as it says, on the whole. 1 with none
# said.
static func _in_proportion(row_v: PackedFloat64Array, reads: Dictionary, own: Vector3) -> float:
	var sum := 0.0
	var n := 0
	for said: Array in [["w", own.x], ["h", own.y], ["d", own.z]]:
		if int(reads.get(said[0], -1)) >= 0:
			sum += _read(row_v, reads, said[0], 0.0) / maxf(float(said[1]), 0.001)
			n += 1
	return sum / n if n > 0 else 1.0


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
		share := 1.0, courses: Array[Courses.Line] = [], land: Landform = null, own_seed := 0.0,
			strip := Rect2(), bores: Array[PackedVector3Array] = [], forms: Array[RoundForm] = []) -> Layouts.Points:
	var lay: Dictionary = Schema.filled(row["layout"], (Layouts.SHAPES["shapes"] as Dictionary).get(
		String((row["layout"] as Dictionary).get("use", "")), {}) as Dictionary) if row["layout"] is Dictionary else {}
	var use := String(lay.get("use", ""))
	var of: Placed = by_key.get(String(lay.get("of", "")))
	var pts: Layouts.Points
	var course := Courses.named(courses, String(lay.get("of", "")))
	if use == "on":
		pts = _on(lay, of, seed)
	elif use == "on_lines":
		pts = Layouts.without_holes(LineNet.points(lay, of.net if of != null else null, seed), lay.get("holes", []) as Array)
	elif use in ["walls", "across"]:
		pts = Layouts.Points.new()
		if of != null:
			pts = WallSpots.on_walls(lay, of.walls(), seed) if use == "walls" else WallSpots.across(lay, of.walls(), seed)
		pts = Layouts.without_holes(pts, lay.get("holes", []) as Array)
	elif use == "scatter" and strip.has_area() and rings != Layouts.NOT_TILED:
		pts = Layouts.Points.new()
		Tiles.scattered(rings.x, rings.y, float(lay.get("spacing", 1.0)), seed, thin, share, pts, strip)
		pts = Layouts.without_holes(pts, lay.get("holes", []) as Array)
	elif use == "along" and course != null:
		pts = Layouts.Points.new()
		Layouts.along_ways(course.within(Tiles.reach(rings.x - 1) if rings.x > 0 else -1.0, Tiles.reach(rings.y),
			float(lay.get("spacing", 1.0)) if String(lay.get("at", "steps")) == "between" else Courses.STEP), lay, pts,
				PackedFloat32Array(), float(course.spec.get("road", 0.0)))
		pts = Layouts.without_holes(Layouts.strayed(pts, lay, seed), lay.get("holes", []) as Array)
	elif use == "crossing":
		pts = Layouts.without_holes(_crossed(lay, course, courses, by_key, rings, land, strip, bores),
			lay.get("holes", []) as Array)
	elif use == "shelves":
		var which := int(lay.get("which", 0))
		pts = Layouts.without_holes(Layouts.shelves(lay, land.torn[which] if land != null and which < land.torn.size() else null),
			lay.get("holes", []) as Array)
	elif use == "form":
		pts = RoundForm.points(lay, RoundForm.named(forms, String(lay["of"])), seed)
	elif use == "spans":
		# (drawn by what they join, so each row laid on them has the same)
		pts = Spans.points(lay, Spans.ways(lay, of.at, of.bottom, of.size, hash([of.key, of.count()])) if of != null
			else [] as Array[Spans.Way],
			land.height_at if land != null else func(_x: float, _z: float) -> float: return 0.0)
		pts = Layouts.without_holes(pts, lay.get("holes", []) as Array)
	elif use == "rounds":
		pts = Layouts.rounds(lay, _round_what(lay, of, land), seed)
	elif use == "along" and of != null:
		pts = Layouts.Points.new()
		if not of.winding and not of.bent and of.street_wide.is_empty():
			# a grid's streets, cut at every junction: each stretch between two is laid, kept and dropped whole
			pts.tying = true
			Layouts.along_winding(Layouts.cut_at_crossings(of.streets), lay, pts, of.street_wide, of.street_width)
		elif of.winding or of.bent or not of.street_wide.is_empty() or String(lay.get("at", "steps")) != "steps":
			# (streets each of a width of its own are several plans' in one place: a ring among them is many short pairs, one
			# street)
			Layouts.along_winding(of.streets, lay, pts, of.street_wide, of.street_width)
		else:
			Layouts.along(of.streets, float(lay.get("spacing", 1.0)), float(lay.get("side", 0.0)), pts)
		pts = Layouts.without_holes(Layouts.strayed(pts, lay, seed), lay.get("holes", []) as Array)
	else:
		pts = Layouts.points(lay, seed, rings, thin, share, _site(lay, courses, land, own_seed) if use == "grown" else null)
	return pts


## The squares where the streets of row [param of] meet; null with no streets.
static func _squares_of(of: Placed) -> Squares.Open:
	if of == null or of.streets.is_empty():
		return null
	var ways := Layouts.chains(of.streets)
	var wide := PackedFloat32Array()
	var k := 0
	for way in ways:
		wide.append(maxf(of.street_wide[k] if k < of.street_wide.size() else of.street_width, 0.5))
		k += way.size() - 1
	return Squares.Open.new(Squares.of(Squares.Net.new(ways, wide), of.squares))


## The places a `rounds` goes round: each thing row [param of] stood, or its `at` (x, z and how high the ground is there, cm).
static func _round_what(lay: Dictionary, of: Placed, land: Landform) -> PackedVector3Array:
	var out := PackedVector3Array()
	if of == null:
		var at := Layouts._v2(lay, "at", Vector2.ZERO)
		out.append(Vector3(at.x, at.y, land.height_at(at.x, at.y) if land != null else 0.0))
		return out
	for j in of.count():
		out.append(Vector3(of.at[j].x, of.at[j].y, of.bottom[j]))
	return out


## The points where [param course] is crossed as layout `crossing` [param lay] says, as far out as [param rings] goes.
static func _crossed(lay: Dictionary, course: Courses.Line, courses: Array[Courses.Line], by_key: Dictionary, rings: Vector2i,
		land: Landform = null, strip := Rect2(), bores: Array[PackedVector3Array] = []) -> Layouts.Points:
	var out := Layouts.Points.new()
	if course == null:
		return out
	var inner := Tiles.reach(rings.x - 1) if rings.x > 0 else -1.0
	var outer := Tiles.reach(rings.y)
	out.extent = Rect2(-outer, -outer, outer * 2.0, outer * 2.0)
	var with: Array = lay.get("with", [])
	var apart := float(lay.get("apart", 0.0))
	# (what a row before it bridged already, where two waters are one)
	var spans: Array[Bridging.Span] = []
	for k: String in by_key:
		var was: Placed = by_key[k]
		for j in was.span_wide.size():
			spans.append(was.span(j))
	for w in with.size():
		var other := Courses.named(courses, String(with[w]))
		var row: Placed = by_key.get(String(with[w]))
		var wide := PackedFloat32Array()
		var ways: Array[PackedVector2Array] = []
		if other != null:
			ways = other.within(-1.0, outer, 4.0)
			for _k in ways.size():
				wide.append(float(other.spec.get("road", 0.0)))
		elif row != null:
			ways = Layouts.chains(row.streets)
			var k := 0
			for way in ways:
				wide.append(row.street_wide[k] if k < row.street_wide.size() else row.street_width)
				k += way.size() - 1
		for i in ways.size():
			for m: Array in Courses.crossings(course, ways[i]):
				var p: Vector2 = m[0]
				var way: Vector2 = m[1]
				# (a road over water is set where its bridge is: bank to bank along the road itself)
				var over: Bridging.Span = null
				var bridged := 0.0
				if land != null and wide[i] > 0.0 and float(course.spec.get("cut", 0.0)) > 0.0 and land.wet_at(p.x, p.y) > 0.0:
					over = Bridging.across(ways[i], p, wide[i], land, strip, bores)
					if over != null and String(lay.get("uneven", "steps")) != "slope":
						Bridging.levelled(over, ways[i], land, strip, bores)
					for was in spans:
						over = null if over != null and over.beside(was) else over
					bridged = 1.0 if over != null else -1.0
				if over != null:
					# (its law is asked over the water, which the bridge's own middle may be off)
					p = over.over
					way = over.way()
				var far := maxf(absf(p.x), absf(p.y))
				var near := false
				for q in out.count():
					near = near or out.at[q].distance_to(p) < apart and (out.names["bridged"] as PackedFloat32Array)[q] >= 0.0
				if near or far <= inner or far > outer:
					continue
				if over != null:
					spans.append(over)
				var h := course.heading(course.along(p))
				var right := Vector2(-h.y, h.x)
				var along := way
				if way.dot(right) < 0.0:
					way = -way
				var yaw := rad_to_deg(atan2(right.x, right.y))
				out.add(p, Vector2.ZERO, yaw, {"with": float(w) / float(maxi(with.size() - 1, 1)), "wide": wide[i],
					"span": land.span_at(p, way) if land != null else 0.0,
					"over": land.span_at(p, right) if land != null else 0.0,
					"skew": wrapf(rad_to_deg(atan2(way.x, way.y)) - yaw, -180.0, 180.0), "bridged": bridged,
					"road_from": _road_end(over, along, way, false), "road_to": _road_end(over, along, way, true),
					"water_wide": over.water if over != null else 0.0, "water_bed": over.bed if over != null else 0.0,
					"bridge_long": over.long() if over != null else 0.0,
					"steps_from": _steps_at(over, along, way, false), "steps_to": _steps_at(over, along, way, true),
					"bridge_x": over.middle().x if over != null else 0.0, "bridge_z": over.middle().y if over != null else 0.0})
	return out


# How high the road is (cm) at the end of crossing [param over] a thing turned to run [param way] has before it ([param last]) or
# behind it, [param along] the way the crossing itself runs.
static func _road_end(over: Bridging.Span, along: Vector2, way: Vector2, last: bool) -> float:
	if over == null:
		return 0.0
	return over.to.y if last == (along.dot(way) >= 0.0) else over.from.y


# How far its steps run there, likewise.
static func _steps_at(over: Bridging.Span, along: Vector2, way: Vector2, last: bool) -> float:
	if over == null:
		return 0.0
	return over.steps.y if last == (along.dot(way) >= 0.0) else over.steps.x


## The ground a `grown` city ([param lay]) grows on: where its `where` lets a street run, the land and the courses.
static func _site(lay: Dictionary, courses: Array[Courses.Line], land: Landform, own_seed: float) -> StreetGrowth.Site:
	var s := StreetGrowth.Site.new()
	s.land = land
	s.courses = courses
	var size := Layouts._v2(lay, "size", Vector2.ONE)
	s.box = Rect2(Layouts._v2(lay, "at", Vector2.ZERO) - size * 0.5, size)
	var where := String(lay.get("where", ""))
	if where.is_empty():
		return s
	var lines := PackedStringArray()
	for c in courses:
		lines.append(c.key)
	var names := _names(lines)
	var made := Terms.compile([["may", where]], names)
	if not bool(made["ok"]):
		return s
	var slots := names.duplicate()
	slots.append("may")
	var run := Terms.fast(made["code"], slots)
	var gathers := where.contains("gather") or where.contains("stand")
	s.across = ceili(size.x / s.cell)
	var deep := ceili(size.y / s.cell)
	s.open.resize(s.across * deep)
	var first := names.size() - courses.size() * 2
	var v := PackedFloat64Array()
	v.resize(slots.size())
	for j in deep:
		for i in s.across:
			var p := s.box.position + Vector2(float(i) + 0.5, float(j) + 0.5) * s.cell
			v[3] = p.x
			v[4] = p.y
			v[16] = own_seed
			v[19] = p.length()
			if land != null:
				v[17] = land.height_at(p.x, p.y)
				v[18] = land.slope_at(p.x, p.y)
				v[23] = land.wet_at(p.x, p.y)
				v[24] = land.off_rim(p.x, p.y)
			if gathers:
				var g := Gathered.at(p, land.gather() if land != null else Gathered.SIZE)
				v[25] = g.x
				v[26] = g.y
			for c in courses.size():
				v[first + c * 2] = courses[c].aside(p)
				v[first + c * 2 + 1] = courses[c].along(p)
			var got: PackedFloat64Array = run.call(&"run", v)
			s.open[j * s.across + i] = 1 if got[slots.size() - 1] > 0.5 else 0
	return s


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
	var room := float(lay.get("room", 0.0)) if where == "top" else 0.0
	var stood := of.walls() if (room > 0.0 or where == "over") and of.heaps == null else null
	if where == "over" and stood != null:
		stood.lay()
	var ridges: Array[PackedVector3Array] = []
	if where == "ridge":
		for told in of.fronts:
			ridges.append(WallSpots.ridge(told))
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
					if stood != null:
						var roof := NAN
						for _t in WallSpots.TRIES:
							roof = WallSpots.roof_at(stood, j, local, room)
							if not is_nan(roof):
								break
							local = Vector2((dice.randf() - 0.5) * sz.x, (dice.randf() - 0.5) * sz.z)
						if is_nan(roof):
							continue
						base = of.bottom[j] + roof
				"ridge":
					var line := ridges[of.front[j]] if j < of.front.size() and of.front[j] < ridges.size() \
						else PackedVector3Array()
					if line.is_empty():
						continue
					var spot := line[dice.randi() % line.size()]
					local = Vector2(spot.x * sz.x, spot.z * sz.z)
					base += spot.y * sz.y
				"over":
					local = Vector2((dice.randf() - 0.5) * sz.x, (dice.randf() - 0.5) * sz.z)
					var there := c + local.rotated(-yaw)
					var lies := of.heaps.height_at(there.x, there.y) if of.heaps != null else WallSpots.over(stood, there)
					if is_nan(lies):
						continue
					base = lies
				"middle":
					pass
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
