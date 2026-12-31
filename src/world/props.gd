extends RefCounted
class_name Props

## Props - things built from a description. A thing is a few parts, each one shape with real sizes and one material whose surface
## is procedural (with an ornament worked into it if it has one), or a group of parts, placed and repeated as one (a candelabra's
## arm, cup and taper, copied round). An agent writes the description - centimeters, the thing's base on y = 0, its front toward
## +z - and [method sanitize] makes whatever it wrote buildable; [method build] makes the meshes, in meters.
##
## Shapes, materials, plays and ornaments are registries, and their words are what an agent reads when it chooses ([method
## describe]), so the prompt and the builder cannot disagree about what exists. Geometry is built here rather than from CSG nodes
## because a part's lobes, twist and wax drips displace it as it is built.
##
## An agent draws its own curves - a lathe's profile, a tube's or a loft's path, an extrude's or a section's outline, any point of
## them rounded or kept crisp - and any part can be warped whole (bent, twisted, tapered, leaned, scaled, wobbled). It never
## writes vertices: typed by hand they come back inside out, holed and unshaded, and skip the foot and the heaps every built shape
## feeds. A smooth curve keeps a flat base and top flat ([method _lathe]).

const MAX_FLAMES := 12
## The most parts a thing has (every part in every group counted), points a profile or path has,
## copies a part makes, groups deep a part may sit, parts a thing makes in all (every copy of every
## part), and wicks one wax part has.
const MAX_PARTS := 256
const MAX_POINTS := 96
const MAX_COPIES := 96
const MAX_DEPTH := 3
## ...and the most joints that ride on one another past that (an arm, a wrist, a finger: [method deeper]).
const MAX_JOINTS := 8
const MAX_INSTANCES := 1024
const MAX_WICKS := 6
## How tall a flame burns where its part does not say (centimeters, a candle's: [constant Flame.H]), and the tallest one may
## (a part's `flame`).
const FLAME_CM := 3.0
const FLAME_MOST := 60.0
## The most lumps a thing's heaps lay together: they settle as one pile ([method _strewn]'s `settled`), and settling grows fast
## with how many there are.
const HEAP_MOST := 96
## The most triangles a thing is built of: the parts past it, in the order written, are left out. What a thing costs is its
## triangles, never how many parts it is written in.
const MAX_TRIANGLES := 400000
## The most sides a turned form is cut flat with: asked for more, it is round, turned at least twice as finely; and the materials
## nothing turned is ever cut flat in, however few it asks for - what grows, is woven, poured or melted has no flat sides.
const FLAT_SIDES := 8
const SOFT := ["wax", "leather", "fabric", "plant", "liquid", "powder", "cream", "sponge"]
## The most cross-sections a loft has.
const MAX_SECTIONS := 48
## How far apart a warped part's points may be, meters: a warp moves the points a shape has, so a long wall drawn top and bottom
## only stays straight.
const WARP_STEP := 0.005
## ...and a block of a material that gives (a sponge's foam) has its flat faces cut this far apart (meters): enough to show it
## bend over a pot's mouth, few enough to stay quick.
const GIVE_STEP := 0.008
## The largest anything may be, centimeters: a room's height - a floor lamp, a tripod, a door. A thing past it is scaled down
## whole: a number that big is a mistake in units, not a thing.
const MAX_SIZE := 300.0
## How high above the cloth a thing's FOOT is measured (meters): where it meets the cloth. A chalice's bowl is above it; its
## foot and stem are not.
const FOOT_H := 0.02
## ...and its LOW outline (meters): what a card sliding, piled or tipped on the cloth beside it runs into - a mug's belly over its
## base, a branch's arch, a lantern's cage.
const LOW_H := 0.04
## A crystal this clear or clearer is drawn as glass.
const CLEAR := 0.8

## The shapes a part can be, and what they are for.
const SHAPES := {
	"lathe": "a solid turned about the vertical axis, as on a lathe: vessels, candles, candlesticks, cups, bowls, bottles, vases, stems, bells, finials, coins. `profile`: [radius, height] points from the middle of the bottom outward and up the outside; a HOLLOW thing goes on over its rim and back down the inside to the middle of its inner floor - a bowl is [[0,0],[3,0],[6,4],[6.4,4.2],[5.8,4],[2.8,0.6],[0,0.6]]. Optional: `smooth` true curves through the points instead of joining them straight (a flat base and a flat top stay flat); a point written [radius, height, r] has its corner rounded r centimeters, and [radius, height, 0] keeps a crisp corner in a smooth profile - a foot, a rim, the edge where a lid sits; `sides` 3-8 cuts it flat-sided (6 is hexagonal), but nothing of a soft material (a plant, wax, cloth, leather, cream, powder), and 9-72 is only how finely it is turned round; `lobes` bulges round it (a scalloped bowl, a melon, a fluted column) with `lobe_depth` 0.05-0.4; `twist` in degrees from bottom to top (a twisted taper). A candle's wax has `wick` true - its flame is lit at the middle of its top, which is melted into a shallow pool - or `wicks` 2-6, set round the top (three make a triangle), or `wicks` [[x, z], ...] placing each, centimeters from the middle; and `drips` 0-1.",
	"box": "a block with rounded edges: books, boxes, tins, slabs, trays, a plinth. `size` [width, height, depth]; `round` the edges' radius; `taper` 0-0.9 narrows it toward the top.",
	"ball": "a sphere, stretched to `size` [width, height, depth]: crystal balls, beads, fruit, eggs, orbs, pebbles, tumbled stones. `lumpy` 0-1 makes it irregular like a tumbled stone or a fruit; `facets` true cuts it into flat faces like a rough, raw stone.",
	"point": "one crystal: a prism with a pointed end, standing up from its base - a tower, a single point. `radius`, `length` (the prism), `tip` (the point), `sides` (6 for quartz).",
	"cluster": "a crystal cluster: points growing out of one rough rock. `count` 3-24, `radius` (the rock), `length` [shortest, longest], `spread` (degrees the outer points lean out), `thickness` (a point's width over its length, 0.1-0.3), `base` (the rock's material, if not the crystal's).",
	"geode": "a geode broken open: a rough round rock, hollow, the hollow lined with crystal points growing in toward its middle. It lies open side up; `turn` [30, 0, 0] tips the opening toward the reader. `radius` (the rock's), `rind` (the thickness of its shell), `length` (the crystals'), `base` (the rock's material; plain gray rock if not given). The part's own material is the crystals'.",
	"ring": "a ring lying flat round the vertical axis, resting on whatever is under it: rims, rings, bangles, a coiled rope. `radius` (to the middle of the band), `thickness` (the band's), `arc` (degrees, less than 360 for an open ring). A ring with a `width` (how wide its band is, across, centimeters) is FLAT - a band with square edges, as a washer, a bezel or a ring light's face is - and its `thickness` is then how deep it is along the axis; turned [90, 0, 0] it stands upright, facing the thing's front.",
	"tube": "a round rod along a path: handles, stems, incense sticks, wands, branches, wire, a feather's quill, a pipe. `path` [[x,y,z], ...] in the thing's own space, `radius` (or `radii`, one per point, to taper or swell it). It curves through its points (`smooth` false: joined straight, every bend a crisp elbow, like a bent wire); a point written [x, y, z, r] bends round r centimeters there (a pipe's elbow), and [x, y, z, 0] is a crisp kink in a smooth path. `wall` (centimeters) makes it hollow and open at both ends: a pipe, a straw, a spout. `sides` (3-12, 12 when left out) how many it has round: 4 to 6 for what a place has hundreds of, a twig, a straw, a wire.",
	"loft": "a form swept along a path through CROSS-SECTIONS that change as it goes - what a lathe, a tube or an extrude cannot make: a spout wide at the body and narrow at its lip, a blade of a snake plant or an aloe, a cactus pad, a horn, a spoon's handle, a shell's whorl, a curling leaf with real thickness. `path` [[x,y,z], ...] as a tube's (with its corners), or none: it rises straight up `height`. `sections` [{`at` 0-1 along the path, `outline` (as an extrude's, or `points` [[x, z], ...]), `size` [width, thickness] or one number, `sides`, `scale`, `turn` (degrees about the path), `shift` [x, z]}, ...]: the form blends smoothly from each section to the next (`smooth` false: straight); a section of `size` 0 closes to a point. Width runs across the path and thickness the other way - the thing's x and z while the path runs up. An outline, size or sides written on the part itself is every section's unless it says otherwise. `wall` makes it hollow and open at both ends.",
	"coil": "a band wound round the vertical axis: an incense coil, a spring, a coiled cord, a curling tendril, a spiral of wire. `turns`, `radius` (where it starts) and `radius2` (where it ends: larger for a flat spiral), `height` (how far it climbs over all its turns; 0 lies flat), `thickness` (the band's, as a ring's).",
	"scroll": "AN ORNAMENTAL SCROLL: a band that curls into a spiral, standing upright in the thing's x-y plane and facing its front (+z), placed by its middle - what scrollwork, filigree, wrought iron, a clock's crest and feet, a mirror's frame and a bracket are made of. `kind`: volute (a tail curling into one spiral, as a fiddlehead or a column's capital; it stands, its tail below and its curl above), c (a band with a curl at each end, both curling the same way) or s (a curl at each end, curling opposite ways) - a c and an s lie along x, eye to eye. `size` (centimeters along its longest side), `curl` (how far each curl winds in, in turns: 0.5 a hook, 1.25 a scroll, 3 a tight coil), `tightness` 0-1 (how fast it closes: 0 its rings evenly spaced, 1 closing hard to a small eye, as a shell), `width` (how wide the band looks from the front, at its widest), `depth` (how deep it is front to back; as wide as it looks unless given), `taper` 0-0.95 (how much thinner it grows into each curl: 0.6 an iron scroll, 0.9 a tendril), `section` round (a wire, a cane, a tendril) or square (a bar of iron, a ribbon, a carved band), `bud` (centimeters: a ball at the eye of each curl, 0 none), `bend` (degrees the middle arches between the curls, or the tail bends before its curl; below 0 the other way) and `flip` true (winds the other way, as a mirror would). Its curls never cross themselves. Pairs of them make most ornament: copy one with `mirror` (COPIES), turn it with `turn`, and gather them in a GROUP.",
	"sheet": "a thin flat piece lying on the cloth unless turned, placed by its middle: a leaf, a petal, a feather, a page, a scrap of cloth. `outline` (leaf, petal, feather, oval or rect - or `points` [[x,z], ...] for any outline), `size` [width, length] (its length runs front to back), `bend` -1..1 (the tip curls up), `fold` 0-1 (the sides lift).",
	"cloth": "A PIECE OF CLOTH HUNG UP, thin and upright, seen from both sides and moved by the wind: a flag, a banner, washing on a line, an awning's top and its valance, bunting. `size` [width, height]; `cloth` says how it is held (CLOTH, below): held by its `side`, `at` is the top of its hoist and it goes out along +x; held any other way, `at` is the middle of its top edge. An awning is one held by its `edges`, turned [-60, 0, 0] so it comes forward as it falls. `cut` its free end: straight, swallowtail, point (a pennant, a corner of bunting) or scallop. `stripes` 2-12 upright stripes, every other one of the material `base`.",
	"bloom": "a flower head, petals in rings round a small middle: `petals`, `layers` 1-4, `radius`, `cup` 0 (open flat) to 1 (a closed bud), `width` (a petal's width over its length).",
	"crown": "LEAVES AS A MASS, and the only way to make a tree, a bush, a hedge, ivy or long grass that looks grown: hundreds of small sprays of leaves standing out of a dark broken core, resting on y = 0, its `size` [width, height, depth]. `form` \"round\" (a broad treetop, a bush), \"cone\" (a fir: skirts of boughs up to a point), \"column\" (a poplar, a clipped hedge) or \"mat\" (ivy, undergrowth, weeds: a low heap, flat beneath); `sprays` how many, 40-900 (260 a treetop of several, 500 a fir alone); `spray` how long each is (about a tenth of its width); `ragged` 0-1 how broken its outline is (0.5 a wild tree, 0.1 a clipped one). A tree is a trunk and limbs of `tube` reaching up INTO two to five crowns of different sizes, overlapping, none level with another. Its material is a `plant` with no texture, `polish` low, its `color` the leaf's own, darker than it seems it should be.",
	"strand": "something long and limp laid down or hung up: a rope, a cord, a wire, a vine, a string of beads, a chain, a string of lights. `kind` (rope, cord, wire, vine, beads or chain), `length` (centimeters along it), `thickness` (how wide it is), and how it lies, `lay`: \"coil\" (coiled down, loop piled on loop, as a rope is - `radius` the loops'), \"flemish\" (wound flat in a spiral from the middle out), \"heap\" (dropped in a loose tangle, crossing over itself - within `radius`), \"path\" (laid along `path` [[x, z], ...], centimeters from the thing's middle, its length the path's), \"hang\" (HUNG UP: from point to point of `path` [[x, y, z], ...] in the thing's own space, centimeters, sagging `sag` centimeters at the middle of each meter of a span between two points - 0 taut, stuck along them as an LED strip is; it runs straight down a side, its length the path's) or \"drape\" (laid across the table itself and over its edge - DRAPED, below). `loose` 0-1: how unkempt it lies, 0 laid neatly, 1 thrown down. A vine carries leaves - `leaf` their length (centimeters) and `leaves` their material, if not the stem's. It rests on the cloth, and on itself wherever it crosses itself (hung, it rests on nothing). `bulbs` makes it a STRING OF LIGHTS - Christmas lights, fairy lights, an LED strip: {\"every\" (centimeters between bulbs), \"size\" (a bulb's, centimeters), \"shape\" (round, a fairy light's; drop, a big Christmas bulb hanging under the wire; or chip, an LED strip's flat square facing the thing's front), \"material\" (a name, or a LIST of names the bulbs take in turn: red, green, blue and gold bulbs - a glass or plastic that glows its color), \"lit\" (0-1, how brightly they glow), \"light\" ({\"strength\" 0-8, \"reach\" centimeters, \"shadows\" true or false}: EVERY BULB THROWS ITS OWN LIGHT from its middle, in its color, casting its own shadows unless shadows is false - so strength is one bulb's, a tenth or two each on a string of a hundred; false throws none)}.",
	"bone": "a bone, lying on its side along x: `kind` \"femur\" (a thigh bone: a ball on a neck at one end, two knuckles at the other), \"long\" (an arm or leg bone, knobbed at both ends), \"rib\" (a curved, flattened bar), \"small\" (a chicken's or a small animal's - thin, knobbed, a little bent: copy it in a `heap` for a pile of them) or \"wishbone\"; `length` and `thickness` (the shaft's, centimeters). Its material is most often `bone`.",
	"skull": "a skull, resting on its jaw and facing the thing's front: `kind` \"human\", \"horned\" (a cow's, a goat's or a ram's, long-snouted, with `horns` \"straight\", \"curved\" or \"curled\", or \"none\") or \"bird\" (a long beak); `length` (centimeters, front to back - a person's is about 19). Its sockets are deep and its openings go through. It is bone, not a head: no eyes, no skin, nothing living.",
	"sculpt": "a form modeled freely, as clay is, from STROKES - for what no other shape makes: the skull or the jaw of a creature not listed, a shell, an antler, a gnarled root, a seed pod, a mushroom, a stone worn into a shape, a carved charm. `strokes` [{`points` [[x, y, z, r], ...]}, ...] in order: each stroke a rod through its points (curving through them; `smooth` false joins them straight), r its thickness there (a radius, centimeters), so it swells and narrows as it goes; one point is a ball, stretched to `size` [width, height, depth] if given and turned by `turn` [x, y, z] degrees (a lip's half, a cheek's pad, a tilted plate). Each stroke melts into what came before it, `blend` centimeters soft (0 a crisp seam); `carve` true cuts it out of what came before instead - a socket, a groove, a hollow, a hole right through, the gap under an arch. `mirror` true makes it the same on both sides of x = 0: draw only its middle and its right side. `fine` (centimeters, the part's) cuts it that finely where its thinnest stroke would cut it coarser: a lip's edge or a lid's line on a head wants 0.1. It is one surface, its hollows shut in from the light; a rod much thinner than a hundredth of the whole comes out broken. Draw it blind and you will not get it right first: look at it from every side, and put it again.",
	"mask": "A FACE WITH NO ONE IN IT, life size or any size: a mask form, a makeup artist's practice face, a mannequin's face, a milliner's block - its eyes closed, its lips closed, no hair and no ears, smooth all over, standing on its chin and facing the thing's front (+z). `size` [width, height, depth] (a person's: [15, 21, 8] - depth from its rim to the tip of its nose), `relief` 0.3-1.5 (how strongly its features stand out: 1 a person's), `thick` (its flat back's depth behind its rim, centimeters). Stand it on a stand or prop it against something: it has no foot of its own. Give it `skin` true to paint its face.",
	"tuft": "A BRUSH'S HAIRS: a bundle of fine hairs rising from y = 0 (where they leave the ferrule) to their tips, which bend as the brush is pulled and pressed and spring back as it lifts. `kind` round (a soft point), liner (long and fine), flat (a chisel edge, wide across x), fan (spread wide), dome (full and rounded - a blending or powder brush) or bud (a cotton swab's tip: short, dense and rounded, barely bending - it lays no paint, it lifts a small or faint spill of fresh paint); `length` (centimeters out of the ferrule), `width` (across, at the ferrule), `thick` (a flat or fan's thinness), `hairs` (6-140). Build a brush as a group: a `tube` handle, a short `lathe` or `loft` ferrule, and the tuft standing out of it - give the group a free `joint` and `points` {\"tip\": the tuft's end, \"grip\": the handle's} so it can be picked up and painted with. A cotton swab is a thin `tube` stick with a bud tuft at its end, built the same way.",
	"grains": "LOOSE STUFF, poured and never one piece: sand, salt, sugar, snow, ash, flour, seeds, peppercorns, ground herbs, tea, powder, gravel, beads. Drawn where it lies, `at` inside the vessel that holds it - it fills that vessel's inside from the bottom up to `fill` (0-1 of the way to its rim), capped at 240 grains without enlarging them - or on the cloth or a dish, where it lies in a little heap of `amount` grains (up to 240). `grain`: one grain's size in centimeters (0.1 sugar or flour, drawn as small clumps, to 1 a pea or a bead); its material is its look, and how it behaves - heavy or light, whether it dissolves. An empty receiving vessel needs no grains part: what is poured into it arrives from the source. It is REAL: tipped, its vessel spills it from the mouth and it falls, runs and heaps where it lands, and in a liquid it sinks, floats or dissolves.",
	"extrude": "an outline raised straight up: trays, tiles, plaques, tablets, boxes, dishes and candles of any plan - a star, a hexagon, a heart. `outline` (polygon with `sides` 3-12, star with `sides` points, circle, rect, heart, lens (pointed at both ends, as a leaf or an eye is) or drop (round behind, pointed in front) - or `points` [[x, z], ...] for any outline, which may go in and out), `size` [width, depth], `height`; optional `taper` 0-0.9 (narrower at the top), `bevel` (centimeters cut off the top edge), `wall` (centimeters: hollow, as a tray or a dish is, its floor as thick as its wall). A wax extrude takes `wick` or `wicks` as a turned candle does.",
	"solid": "A FLAT-FACED SOLID FROM ITS CORNERS: a die, a faceted gem, a lettered block, a wedge, a cobble. `points` [[x,y,z], ...] its corners, 4 to 40, in the thing's own space (what is between them is filled in: nothing hollow or dented); `bevel` how far its edges are taken back (centimeters, 0 sharp). `printed`: a list of short words or numbers, one a face, printed on it as a die's are (the first and the last on opposite faces, and so on in); `marks` middle, or corners to print them by the corners a face has (a four-sided die); `hand` the lettering's, as a `face`'s; `fill` their size, 0.6 of a face unless said; `printing` the material they are printed in.",
	"face": "A FACE THAT SHOWS SOMETHING: a flat panel, upright, facing the thing's front (+z), placed by its middle - the glass of a screen, a dial's card, a meter's scale, a label, a sticker. `size` [width, height]; `outline` rect, round (a disc or an ellipse - a round scope) or rounded (`round` its corners' radius); `turn` [-90, 0, 0] lays it face up. What it shows is the scene's, handed by the part's `name` (a terminal's `screen`, a radar's `scope`); with nothing handed it is its material - a dark glass, a white card. `lit` 0-1: how much it shines by itself (a screen, a lit dial) rather than by the room's light. `glass`, how a screen shows its picture: `curve` 0-0.3 (a tube's bulge), `lines` 0-1 (scanlines) and `line_count`, `bloom` 0-2 (a phosphor's glow round what is lit), `mono` 0-1 (black and white), `snow` 0-1, `brightness`. `text`: words printed or written on it, set as LETTERING says - a scene may hand it other words by its name, set the same way. " + FACE_WRAP,
}

## The strands: what a strand can be, and the width it is when none is given (centimeters).
const STRANDS := {"rope": {"thickness": 1.2}, "cord": {"thickness": 0.5}, "wire": {"thickness": 0.15},
	"vine": {"thickness": 0.45}, "beads": {"thickness": 0.8}, "chain": {"thickness": 0.7}}
## How a strand lies ([method _strand_line]).
const LAYS := ["coil", "flemish", "heap", "path", "drape", "hang"]
## A string of lights' bulbs ([method _bulbs]): each shape's size when none is given (centimeters); the most bulbs a strand
## carries, and the most of them that throw a light of their own (past it, every second or third bulb does, evenly).
const BULBS := {"round": {"size": 0.9}, "drop": {"size": 1.6}, "chip": {"size": 0.6}}
const BULBS_MOST := 600
const BULB_LIGHTS := 240
## The longest a strand is (centimeters), how far from the middle of the reading a draped one's path may
## run (centimeters - past the edge of the largest top), and the most points it is cut into.
const MAX_STRAND := 600.0
const DRAPE_REACH := 220.0
const STRAND_SAMPLES := 1400
## The bones: each kind's length and shaft thickness when none is given (centimeters).
const BONES := {"femur": Vector2(44.0, 2.6), "long": Vector2(30.0, 2.0), "rib": Vector2(24.0, 1.2),
	"small": Vector2(9.0, 0.6), "wishbone": Vector2(6.0, 0.35)}
## The skulls: each kind's length front to back when none is given (centimeters).
const SKULLS := {"human": 19.0, "horned": 40.0, "bird": 8.0}
## The skulls as sculpts ([method _skull]), their right halves (mirrored), centimeters, facing +z - each sized to its length when
## built: a crow's (a braincase, orbits open to the side and through a thin wall between them, a beak with its nostrils through,
## the bars under the eyes, a jaw of two thin branches), a person's (a vault, brow, cheekbones and the arches behind them standing
## free, sockets, the nose's opening, the teeth, and the jaw) and a cow's or a goat's as it is found - no jaw, long-faced, its
## sockets at the sides in raised rims.
const SKULL_FORMS := {
	"bird": [
		{"points": [[0, 2.0, -1.9]], "size": [3.0, 2.6, 3.1]},
		{"points": [[0, 2.2, -0.3]], "size": [2.7, 2.0, 2.9], "blend": 1.0},
		{"points": [[0, 2.05, 1.0, 0.72], [0, 1.8, 2.4, 0.52], [0, 1.45, 4.0, 0.32], [0, 1.12, 5.6, 0.12], [0, 0.98, 6.35, 0.03]],
			"blend": 0.5},
		{"points": [[1.1, 1.95, 0.1]], "size": [2.0, 1.9, 2.1], "carve": true, "blend": 0.15},
		{"points": [[0, 1.9, 0.3]], "size": [0.6, 0.9, 1.1], "carve": true, "blend": 0.05},
		{"points": [[0, 1.95, 2.0]], "size": [2.0, 0.32, 0.75], "carve": true, "blend": 0.05},
		{"points": [[0, 1.05, -3.0]], "size": [0.6, 0.6, 0.8], "carve": true, "blend": 0.1},
		{"points": [[1.35, 1.6, -1.25]], "size": [0.4, 0.5, 0.4], "carve": true, "blend": 0.05},
		{"points": [[0.55, 1.25, 1.6, 0.09], [0.95, 1.05, 0.2, 0.08], [1.12, 1.05, -1.25, 0.11]], "blend": 0.12},
		{"points": [[0.25, 1.35, 1.4, 0.08], [0.35, 1.25, -0.3, 0.09], [0.3, 1.35, -1.2, 0.12]], "blend": 0.12},
		{"points": [[1.1, 1.0, -1.35]], "size": [0.4, 0.5, 0.4], "blend": 0.12},
		{"points": [[0.04, 0.9, 6.0, 0.06], [0.28, 0.92, 4.2, 0.13], [0.62, 0.95, 2.2, 0.15], [0.98, 0.95, 0.2, 0.14],
			[1.15, 1.0, -1.35, 0.15]], "blend": 0.1},
	],
	"human": [
		{"points": [[0, 12.4, -1.8]], "size": [14.0, 13.2, 18.0]},
		{"points": [[0, 11.5, 4.5]], "size": [11.5, 8.5, 8.0], "blend": 2.0},
		{"points": [[0, 10.6, 8.1, 0.9], [2.6, 10.9, 7.9, 0.85], [4.6, 10.4, 7.0, 0.8]], "blend": 0.8},
		{"points": [[0, 6.6, 6.0]], "size": [9.6, 6.6, 6.2], "blend": 1.5},
		{"points": [[4.6, 7.3, 6.0]], "size": [2.6, 2.8, 3.0], "blend": 1.0},
		{"points": [[5.6, 7.2, -2.2, 0.9], [5.4, 5.6, -2.0, 0.6]], "blend": 0.8},
		{"points": [[6.4, 9.0, 3.2]], "size": [3.0, 4.0, 3.5], "carve": true, "blend": 1.0},
		{"points": [[4.9, 7.4, 5.5, 0.6], [6.2, 7.6, 2.8, 0.45], [6.5, 7.9, 0.2, 0.45]], "blend": 0.4},
		{"points": [[3.3, 8.7, 9.6, 1.95], [3.1, 8.6, 7.6, 1.75], [2.6, 8.4, 4.6, 0.9]], "carve": true, "blend": 0.4},
		{"points": [[0, 6.9, 9.8, 0.8], [0, 6.7, 7.0, 0.8], [0, 6.6, 3.5, 0.6]], "carve": true, "blend": 0.3},
		{"points": [[0, 5.9, 9.8, 1.25], [0, 5.9, 7.0, 1.15], [0, 6.0, 3.5, 0.8]], "carve": true, "blend": 0.3},
		{"points": [[6.6, 8.3, -0.9]], "size": [1.6, 0.9, 0.9], "carve": true, "blend": 0.2},
		{"points": [[0, 4.0, 7.6, 0.9], [2.2, 4.1, 6.6, 0.9], [2.8, 4.3, 4.0, 0.9]], "blend": 0.8},
		{"points": [[0.45, 3.2, 8.1]], "size": [0.8, 1.1, 0.55], "blend": 0.1},
		{"points": [[1.25, 3.25, 7.8]], "size": [0.75, 1.0, 0.55], "blend": 0.1},
		{"points": [[1.9, 3.2, 7.3]], "size": [0.75, 1.15, 0.7], "blend": 0.1},
		{"points": [[2.3, 3.3, 6.6]], "size": [0.75, 0.9, 0.75], "blend": 0.1},
		{"points": [[2.55, 3.35, 5.9]], "size": [0.75, 0.9, 0.75], "blend": 0.1},
		{"points": [[2.75, 3.4, 5.1]], "size": [0.95, 0.85, 0.95], "blend": 0.1},
		{"points": [[2.9, 3.45, 4.2]], "size": [0.95, 0.85, 0.95], "blend": 0.1},
		{"points": [[0, 1.0, 7.6, 1.0], [2.4, 1.0, 6.6, 0.9], [4.4, 1.4, 3.8, 0.8], [5.0, 1.6, 1.2, 0.85]], "blend": 0.6},
		{"points": [[0, 0.9, 7.7]], "size": [3.0, 1.8, 1.6], "blend": 0.6},
		{"points": [[5.0, 1.6, 1.2, 0.75], [5.3, 4.5, 0.6, 0.6], [5.6, 7.0, -0.3, 0.5]], "blend": 0.5},
		{"points": [[5.6, 7.4, -0.4]], "size": [1.8, 0.9, 1.0], "blend": 0.3},
		{"points": [[5.1, 4.4, 1.3, 0.45], [5.0, 6.4, 2.4, 0.3]], "blend": 0.4},
		{"points": [[0, 2.0, 7.5, 0.75], [2.3, 2.1, 6.4, 0.75], [2.8, 2.2, 4.0, 0.75]], "blend": 0.5},
		{"points": [[0.4, 2.65, 7.85]], "size": [0.7, 0.95, 0.5], "blend": 0.1},
		{"points": [[1.15, 2.65, 7.6]], "size": [0.7, 0.95, 0.5], "blend": 0.1},
		{"points": [[1.8, 2.7, 7.1]], "size": [0.7, 1.0, 0.65], "blend": 0.1},
		{"points": [[2.2, 2.75, 6.4]], "size": [0.7, 0.85, 0.7], "blend": 0.1},
		{"points": [[2.45, 2.75, 5.7]], "size": [0.7, 0.85, 0.7], "blend": 0.1},
		{"points": [[2.65, 2.8, 4.9]], "size": [0.9, 0.8, 0.95], "blend": 0.1},
		{"points": [[2.8, 2.85, 4.0]], "size": [0.9, 0.8, 0.95], "blend": 0.1},
	],
	"horned": [
		{"points": [[0, 9.5, -6.0]], "size": [12.0, 10.0, 9.0]},
		{"points": [[0, 12.0, -2.0]], "size": [17.0, 6.0, 16.0], "blend": 2.0},
		{"points": [[0, 14.3, -8.6, 2.2], [7.6, 14.0, -8.6, 2.7]], "blend": 2.0},
		{"points": [[2.8, 10.5, 2.0, 3.6], [2.6, 9.2, 12.0, 2.8], [2.0, 7.6, 20.0, 2.2], [1.3, 6.2, 27.0, 1.4]], "blend": 2.5},
		{"points": [[0, 9.0, 2.0, 3.6], [0, 7.8, 12.0, 2.8], [0, 6.4, 20.0, 2.1], [0, 5.4, 27.5, 1.3]], "blend": 2.0},
		{"points": [[5.0, 8.0, 4.0, 1.0], [4.2, 6.6, 12.0, 0.8]], "blend": 1.5},
		{"points": [[7.5, 9.5, -3.0]], "size": [3.0, 4.0, 4.0], "carve": true, "blend": 1.0},
		{"points": [[6.8, 10.8, 1.5]], "size": [3.2, 4.6, 4.6], "blend": 1.2},
		{"points": [[7.6, 10.8, 1.7]], "size": [2.6, 3.6, 3.6], "carve": true, "blend": 0.3},
		{"points": [[3.4, 4.6, 4.0, 1.0], [3.2, 4.8, 14.0, 0.9]], "blend": 1.0},
		{"points": [[0, 7.0, 30.0, 1.8], [0, 7.2, 22.0, 1.3]], "carve": true, "blend": 0.4},
		{"points": [[2.0, 6.5, -10.5]], "size": [2.2, 2.8, 2.2], "blend": 0.5},
		{"points": [[0, 7.5, -11.5]], "size": [2.6, 2.6, 3.0], "carve": true, "blend": 0.3},
	],
}
## A sculpt's limits: its strokes, the points in all of them, the cells across its longest side (at least, and at most - [method
## _cut_of]), the short pieces a smooth rod is cut into between two of its points, a grid block's cells a side ([method _grid]),
## and how many built sculpts a process keeps ([method _sculpt]).
const MAX_STROKES := 48
const MAX_SCULPT_POINTS := 320
const SCULPT_CELLS := Vector2(72.0, 144.0)
## The most cells across a sculpt's longest side cut as finely as its `fine` asks (a head's lips and lids), past
## [constant SCULPT_CELLS]'s.
const SCULPT_FINE_MOST := 320.0
const SCULPT_STEPS := 4
const SCULPT_BLOCK := 6
const SCULPT_PIECE := 2
## How much further than a block's (or a piece's) reach its middle may be from the surface before it is
## skipped: a tapered rod's field overstates its distance a little.
const SCULPT_SLACK := 1.15
## How far past a stroke its blend is reckoned to reach, in blends: an oval's field is only near a distance.
const SCULPT_REACH := 2.0
## How far apart a hung shell looks up its column, centimeters, and the most looks it takes.
const HANG_STEP := 4.0
const HANG_LOOKS := 16
## How softly a hung shell's looks up its column meet, centimeters: no terrace where one gives way to the next.
const HANG_SOFT := 3.0
## The least share left of a look going out of the top of a long hung column: it ends as good as absent.
const HANG_FADE := 0.001
## How wide a block of points [method kept_out] takes at once, centimeters.
const KEEP_BLOCK := 4.0
## The most points a path of copies (`along`) runs through.
const ALONG_POINTS := 32
## How many cells a sculpt's shell is at least thick: thinner, surface nets tear its two faces through each other.
const SHELL_CELLS := 2.5
## The most folds round a sculpt's shell.
const SHELL_FOLDS := 64
## The most planes a sculpt's shell is cut by.
const SHELL_CUTS := 8
## How wide (centimeters) a cut held to a part of a skin fades out where that part meets the rest.
const SHELL_CUT_SOFT := 1.5
## How many made surfaces are kept in a process ([method held]): sculpts, and a figure's pieces, skin and worn things.
const HELD_MOST := 512
## Where the app keeps carved sculpts between launches ([method _carved_kept]), and how many: the oldest go.
const SCULPTS := "user://sculpts"
const SCULPTS_KEPT := 200
const _CORNERS := [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1),
	Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)]
const _CUBE_EDGES := [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]
static var _kept_made := {}
## ...guarded: the set dresser's table is built on a worker thread while the show may build its own
static var _kept_lock := Mutex.new()
## Where carved sculpts are kept between launches ([method _carved_kept]), "" for nowhere: [constant SCULPTS] in the app, and
## nowhere in a process run from tests/ but where a test names a folder of its own.
static var sculpt_root := _sculpt_root()

## AN EXTRUDE's (and a loft section's) named outlines.
const EXTRUDE_OUTLINES := ["polygon", "star", "circle", "rect", "heart", "lens", "drop"]
## A SCROLL's kinds ([method _scroll]); how many times sharper a curl turns at its eye than where it begins, at tightness 0 and 1;
## and the most a scroll's spine turns between two of its points (degrees) and the longest step along it (a share of its length).
const SCROLL_KINDS := ["volute", "c", "s"]
const SCROLL_CLOSE := Vector2(1.8, 6.0)
const SCROLL_TURN_STEP := 6.0
const SCROLL_STEP := 0.02

## A WARP's numbers and their ranges (`scale` and `lean` are vectors, made safe on their own).
const WARPS := {"taper": Vector2(-1.0, 0.95), "twist": Vector2(-1080.0, 1080.0), "bend": Vector2(-270.0, 270.0),
	"bend_to": Vector2(-360.0, 360.0), "wobble": Vector2(0.0, 1.0)}

## The materials, each with its shader `code` and its defaults. `polish` is how smooth it is, `wear` how used, `pattern` how
## strong its natural pattern, `clarity` how far light goes into it, `grain` the pattern's size in centimeters. As matter
## ([Particles]): its `density` (grams a cubic centimeter: under a liquid's 1 it floats), its `strength`
## against a pestle (0 never breaks), and how many seconds a grain of it takes to `dissolve` in a liquid (0 never).
const MATERIALS := {
	"metal": {"code": 1, "polish": 0.62, "wear": 0.2, "pattern": 0.0, "clarity": 0.5, "grain": 1.5, "density": 7.8,
		"strength": 0.0, "dissolves": 0.0,
		"about": "brass, copper, bronze, silver, iron, pewter, gold; `wear` is tarnish or patina in `color2`, `pattern` a hammered surface"},
	"wax": {"code": 2, "polish": 0.2, "wear": 0.0, "pattern": 0.0, "clarity": 0.5, "grain": 2.0, "density": 0.9, "strength": 0.6,
		"dissolves": 0.0,
		"about": "candle wax - beeswax, paraffin, tallow; `clarity` how much the light glows through it"},
	"glass": {"code": 3, "polish": 0.92, "wear": 0.0, "pattern": 0.0, "clarity": 0.85, "grain": 2.0, "density": 2.5,
		"strength": 0.0, "dissolves": 0.0,
		"about": "see-through; its `color` is how deep it is - near white is clear, a light color a tint, and a DARK color (an amber medicine bottle #3a1c07, cobalt #0b1d5e, smoked glass) is hard to see through yet still translucent and its color; a low `clarity` frosts it; an ornament on glass is etched into it, but flutes and hammering are its shape, clear glass that catches the light"},
	"crystal": {"code": 4, "polish": 0.85, "wear": 0.0, "pattern": 0.2, "clarity": 0.5, "grain": 1.2, "density": 2.6,
		"strength": 1.0, "dissolves": 0.0,
		"about": "quartz, amethyst, citrine, obsidian, selenite, any mineral; `clarity` from milky 0 to water-clear 1, `pattern` banding in `color2` - curving round in rings with `rings` true (agate, malachite, onyx)"},
	"ceramic": {"code": 5, "polish": 0.6, "wear": 0.0, "pattern": 0.15, "clarity": 0.5, "grain": 1.0, "density": 2.3,
		"strength": 1.6, "dissolves": 0.0,
		"about": "glazed or bare clay - porcelain, stoneware, terracotta, faience; `polish` is the glaze, `pattern` speckle, `wear` crazing, `color2` where the glaze pools"},
	"stone": {"code": 6, "polish": 0.3, "wear": 0.1, "pattern": 0.4, "clarity": 0.5, "grain": 2.5, "density": 2.7,
		"strength": 1.4, "dissolves": 0.0,
		"about": "marble, slate, granite, soapstone, alabaster, jasper; `pattern` veins in `color2` - curving round in rings with `rings` true (banded jasper) - and `wear` flecks"},
	"wood": {"code": 7, "polish": 0.4, "wear": 0.0, "pattern": 0.55, "clarity": 0.5, "grain": 1.2, "density": 0.6,
		"strength": 0.0, "dissolves": 0.0,
		"about": "any timber, carved or turned; `pattern` its grain in `color2`, `polish` oil or varnish"},
	"paper": {"code": 8, "polish": 0.05, "wear": 0.2, "pattern": 0.0, "clarity": 0.5, "grain": 3.0, "density": 0.7,
		"strength": 0.3, "dissolves": 0.0,
		"about": "paper, card, parchment; `wear` stains in `color2`"},
	"leather": {"code": 9, "polish": 0.35, "wear": 0.3, "pattern": 0.0, "clarity": 0.5, "grain": 0.8, "density": 0.9,
		"strength": 0.0, "dissolves": 0.0,
		"about": "hide and leather bindings; `wear` scuffs in `color2`"},
	"fabric": {"code": 10, "polish": 0.3, "wear": 0.0, "pattern": 0.0, "clarity": 0.5, "grain": 2.0, "density": 0.4,
		"strength": 0.0, "dissolves": 0.0,
		"about": "cloth, velvet, silk, cord; `polish` is a velvet's sheen"},
	"bone": {"code": 11, "polish": 0.4, "wear": 0.4, "pattern": 0.0, "clarity": 0.5, "grain": 2.0, "density": 1.9,
		"strength": 1.8, "dissolves": 0.0,
		"about": "bone, ivory, horn, shell; `wear` yellows it toward `color2`"},
	"plant": {"code": 12, "polish": 0.2, "wear": 0.0, "pattern": 0.5, "clarity": 0.5, "grain": 1.0, "density": 0.35,
		"strength": 0.12, "dissolves": 0.0,
		"about": "leaves, petals, stems, herbs; `wear` dries them toward `color2`"},
	"liquid": {"code": 13, "polish": 0.95, "wear": 0.0, "pattern": 0.25, "clarity": 0.4, "grain": 1.0, "density": 1.0,
		"strength": 0.0, "dissolves": 0.0,
		"about": "what is IN a vessel - a brew, ink, oil, wine, water, honey - wet and never quite still, `pattern` its foam in `color2`; `clarity` how far you see into it, from murky or milky 0 to clear 1 - from 0.8 it is SEEN THROUGH, as clear water, tea or wine is, tinted by `color` (then without foam, ripples, boil or glow of its own), below that opaque with light in its depth; a part of its own filling the vessel to its surface (see WORKING PARTS: it boils, fills, empties, changes color and glows)"},
	"powder": {"code": 14, "polish": 0.1, "wear": 0.0, "pattern": 0.3, "clarity": 0.3, "grain": 0.5, "density": 0.6,
		"strength": 0.0, "dissolves": 3.0,
		"about": "loose fine stuff, and what is ground: snow, flour, ash, chalk, salt, sugar, pollen, ground spice, dust - matte and soft, `pattern` the sparkle of the grains that catch the light (snow, salt, sugar) in `color2`; its grains dissolve in a liquid in `dissolves` seconds (snow melts in 2, sugar in 6, salt in 10; 0 never - ash, sand)"},
	"cream": {"code": 15, "polish": 0.45, "wear": 0.0, "pattern": 0.3, "clarity": 0.4, "grain": 1.0, "density": 1.0,
		"strength": 0.0, "dissolves": 0.0,
		"about": "a soft paste in a pot or a stick - greasepaint, cream makeup, a lipstick, a balm, frosting, butter, wax polish: smooth and a little waxy, `polish` its sheen, `pattern` the swirls a finger or a brush has left in its top; what a tool is loaded with paint from"},
	"sponge": {"code": 16, "polish": 0.05, "wear": 0.2, "pattern": 0.6, "clarity": 0.3, "grain": 0.4, "density": 0.1,
		"strength": 0.0, "dissolves": 0.0,
		"about": "soft foam full of fine holes - a makeup sponge, a sea sponge, a foam wedge, a powder puff's face: matte, `pattern` how open its pores are, `wear` the paint soaked into it in `color2`; it gives where it is pressed"},
	"plastic": {"code": 17, "polish": 0.45, "wear": 0.0, "pattern": 0.0, "clarity": 0.5, "grain": 1.0, "density": 1.1,
		"strength": 0.0, "dissolves": 0.0,
		"about": "molded plastic, its color all through - a computer's case, a phone, a keyboard's keys, a knob, a toy; `polish` its sheen (satin low, glossy high), `wear` scuffs and the yellowing of age toward `color2`"},
	"gem": {"code": 18, "polish": 1.0, "wear": 0.0, "pattern": 0.5, "clarity": 0.6, "grain": 3.0, "density": 3.5,
		"strength": 1.0, "dissolves": 0.0,
		"about": "a cut or grown gemstone, deep and clear and solid: every flat face a mirror of its own color, sparks and planes far down inside it that flash as it is passed (`pattern` how many, `grain` how large, cm), dark in its depth by `clarity`. Give it flat faces: `sides` 5-8, `facets`"},
	"painted": {"code": 0, "polish": 0.5, "wear": 0.0, "pattern": 0.0, "clarity": 0.5, "grain": 1.0, "density": 1.0,
		"strength": 0.0, "dissolves": 0.0,
		"about": "lacquer, enamel or paint over anything"},
}

## The ornaments a part's surface can carry, with their shader codes.
const ORNAMENTS := {
	"bands": {"code": 1, "about": "raised rings round it, `count` of them"},
	"flutes": {"code": 2, "about": "grooves running up it, `count` round"},
	"dots": {"code": 3, "about": "a field of dots, `count` round"},
	"stars": {"code": 4, "about": "five-pointed stars, `count` round"},
	"moons": {"code": 5, "about": "crescent moons, `count` round"},
	"zigzag": {"code": 6, "about": "one zigzag band, `count` peaks round"},
	"scales": {"code": 7, "about": "overlapping scales, `count` round"},
	"spiral": {"code": 8, "about": "lines winding up it, `count` of them"},
	"lattice": {"code": 9, "about": "a diamond lattice, `count` diamonds round"},
	"hammered": {"code": 10, "about": "the dimpled face of hand-hammered metal, all over"},
}

## The ornament of its own's shader code ([Ornaments]): written by an agent, or kept in the library by name ([OrnamentLibrary]).
const ORN_OWN := 11

## The reliefs a material's surface can be worked all over with (its `texture`, [method sanitize_material]): each its shader
## `code`, its features' `size` (centimeters, the material's `texture_size` when it says none) and how `deep` its relief is at
## `bumps` 1, a share of that size.
##
## `heaves`: how far the form itself stands up and sinks with it where it is seen up close (a share of the texture's size at its
## full depth: [method heave_of]).
const TEXTURES := {
	"grit": {"code": 1, "size": 0.12, "deep": 0.5,
		"about": "fine sandy grit all over - sandstone, chalk, unglazed clay, plaster, concrete, cast iron, a rough-sawn face"},
	"pitted": {"code": 2, "size": 0.25, "deep": 0.4, "heaves": 0.4,
		"about": "small pits scattered over it, a little of `color2` in them - pumice, travertine, lava rock, old concrete, weathered bone, orange peel"},
	"cracked": {"code": 3, "size": 0.8, "deep": 0.25,
		"about": "a web of fine cracks between plates, `color2` in the cracks - dried mud, crackle glaze, old paint, aged leather, weathered rock"},
	"chipped": {"code": 4, "size": 0.9, "deep": 0.35, "heaves": 0.45,
		"about": "the shell-shaped scallops of a stone broken by striking, each rippled in rings, sharp ridges where they meet - flint, obsidian, chert, knapped or chipped stone and glass"},
	"fibers": {"code": 5, "size": 0.25, "deep": 0.4,
		"about": "raised fibers running up the part (along its height) - rough-sawn or weathered wood, bark, driftwood, bone, coarse rope and cord, dried stems"},
	"brushed": {"code": 6, "size": 0.06, "deep": 0.25,
		"about": "fine parallel scratches running up the part - brushed or worn metal, sanded wood, combed plaster"},
	"lumpy": {"code": 7, "size": 1.2, "deep": 0.3, "heaves": 0.5,
		"about": "broad soft lumps and hollows - hand-formed clay, rough-cast plaster, weathered stone, a bread crust, beaten earth"},
	"granular": {"code": 8, "size": 0.2, "deep": 0.4, "heaves": 0.6,
		"about": "packed grains, each a tiny flat facet catching the light its own way, some of them `color2` - granite, coarse salt, sugar, sandstone, galena, a geode's rind"},
	"pebbled": {"code": 9, "size": 0.25, "deep": 0.4,
		"about": "rounded bumps packed close - pebbled leather, a lizard's or a toad's skin, an orange's peel, a basketball"},
	"bricks": {"code": 10, "size": 4.0, "deep": 0.08,
		"about": "bricks laid in courses, each course shifted half a brick, the mortar sunk between them in `color2`; `texture_size` a brick's length - a wall, a hearth, a chimney, an oven"},
	"tiles": {"code": 11, "size": 2.5, "deep": 0.06,
		"about": "square tiles with sunk joints in `color2`; `texture_size` a tile's width - a floor, a hearth, a tiled box or tray"},
	"planks": {"code": 12, "size": 3.0, "deep": 0.05,
		"about": "boards side by side with seams between, each board ended at a joint of its own; `texture_size` a board's width - a floor, a crate, a door, a chest, a tabletop"},
	"rough": {"code": 13, "size": 1.0, "deep": 0.35, "heaves": 0.7,
		"about": "HEAVY ROUGHNESS at every scale at once - bumps its size, smaller ones over them, finer and finer down to grit, as a rough surface is rough all the way down: raw rock, coal, a rough casting, unglazed earthenware, a broken loaf, weathered wood"},
	"crumbled": {"code": 14, "size": 0.8, "deep": 0.3, "heaves": 0.8,
		"about": "the same at every scale, but of sharp creases and ridges, as a thing broken and crumbled is - fractured coal, shale, slate's broken edge, broken rock, crumpled paper or foil, cracked bark"},
	"rubble": {"code": 16, "size": 12.0, "deep": 0.1,
		"about": "a wall of uneven stones set in mortar (`color2`), each its own tone; `texture_size` a stone's length - a cottage's or a field's wall, a footing, a well, a cobbled yard"},
	"ashlar": {"code": 17, "size": 14.0, "deep": 0.05,
		"about": "squared blocks in level courses with tight joints (`color2`), each its own tone; `texture_size` a block's length - a castle, a church, a town wall, a bridge"},
	"shingles": {"code": 18, "size": 6.0, "deep": 0.12,
		"about": "courses of shingles, slates or flat tiles lapped up a slope, some split and uneven, the shadow under each in `color2`; `texture_size` a shingle's width - a roof, a spire, a hung wall"},
	"thatch": {"code": 19, "size": 8.0, "deep": 0.15,
		"about": "straw combed down a slope in thick coats with ragged ends, `color2` between its stalks; `texture_size` about a third of a coat's depth - a thatched roof, a hayrick, a hive"},
	"timbered": {"code": 20, "size": 60.0, "deep": 0.02,
		"about": "timber framing: posts, rails and braces in `color2` with plaster between in `color`; `texture_size` a panel's width - the wall of a timber-framed house"},
	"pantiles": {"code": 21, "size": 6.0, "deep": 0.25,
		"about": "round clay tiles in ribs running down a slope, their hollows in `color2`; `texture_size` a rib's width - a southern roof"},
	"logs": {"code": 22, "size": 10.0, "deep": 0.3,
		"about": "round timbers laid one on another, the chinks between in `color2`; `texture_size` a log's thickness - a cabin, a stockade on its side"},
	"boards": {"code": 23, "size": 7.0, "deep": 0.05,
		"about": "upright boards side by side, the gaps between in `color2`; `texture_size` a board's width - a barn, a palisade, a gate, a shed"},
	"coins": {"code": 24, "size": 2.4, "deep": 0.12,
		"about": "loose coins lying over one another at every tilt, each with a raised rim and its own tone, dark (`color2`) between them; `texture_size` a coin's width - a heap of treasure, a full chest, a pot of money"},
	"meander": {"code": 25, "size": 0.5, "deep": 0.3,
		"about": "long rounded ridges that wind and fork, narrow grooves (`color2`) between them; `texture_size` a ridge's width - a brain coral, a walnut, a morel, a maze of worm casts"},
	"struck": {"code": 26, "size": 3.0, "deep": 0.05,
		"about": "a coin's, a medal's or a token's faces as a die strikes them, laid about the middle of a flat part lying down: a device (a sun, a ship, a head, a fish, a crown, a cross, a tree, a knot and a dozen more), a ring of letters round it, a border, `color2` the dirt at their feet - EVERY COPY ITS OWN, and each of its faces, so a heap of one coin is no two alike; `texture_size` its width. Any outline: round, six-sided, square, scalloped"},
	"struck_ring": {"code": 27, "size": 3.0, "deep": 0.05,
		"about": "the same for one with a hole through its middle (a third of its width or less): four letters, petals, a wreath, pellets or waves round the hole, every copy its own"},
}
## A texture of its own's shader code ([Ornaments] `texture`): written by an agent, or kept in the library by name; the size its
## features are drawn at (centimeters a unit of its `p`) and how deep its relief is, as a texture's `size` and `deep` are.
const TEX_OWN := 15
const TEX_OWN_SIZE := 0.5
const TEX_OWN_DEEP := 0.3
## The most and least a texture's features measure, centimeters.
const TEXTURE_SIZE := Vector2(0.02, 30.0)

## The play of light a material can have - what moves in a stone, a shell or a metal as it turns, or as the flames catch it - with
## its shader code. Clear glass and crystal show only a rainbow.
const PLAYS := {
	"silk": {"code": 1, "about": "a silky band of light lying across its fibers, sliding over it as it turns; `pattern` stripes it in `color2` - tiger's eye, hawk's eye, satin spar selenite"},
	"flash": {"code": 2, "about": "broad patches that flash `color2` and the colors beside it where they catch the light, dark elsewhere - labradorite, spectrolite"},
	"fire": {"code": 3, "about": "small patches of every color, changing as it turns - opal"},
	"glitter": {"code": 4,
		"about": "tiny flakes of `color2` that sparkle in the flames - goldstone, sunstone, aventurine, the pyrite in lapis"},
	"rainbow": {"code": 5, "about": "an oily rainbow film over the surface, in patches of every hue - aura quartz, rainbow obsidian, bismuth, paua, abalone, mother of pearl; never a lens's coating (`coated`)"},
	"glow": {"code": 6, "about": "a soft light of `color2` floating under the surface - moonstone"},
	"slick": {"code": 8, "about": "wet and as dark as `color` seen straight on, turning to `color2` and the hues beside it toward its edges and in thin layers over it where a light catches it - an oil slick, a deep-sea fish's skin, a beetle's back, a crow's feathers"},
	"grown": {"code": 9, "about": "a `gem` as it comes out of the ground, uncut: its faces stepped and chipped, old breaks standing in it like sheets of foil (`pattern` how many, `grain` how far apart, cm), milky in patches toward `color2` by how little `clarity` it has, its own light gathered deep in it - raw quartz, amethyst, a cave's crystals, ice"},
	"coated": {"code": 7, "about": "an even coating that takes the glare off glass - a camera's or a projector's lens, binoculars, glasses: what it reflects faint and tinted by the angle alone, green seen straight on turning violet at its edge (`color2`, where it is a color, its hue straight on)"},
}

## A sheet's outlines: its half-width along its length, 0 at the base to 1 at the tip.
const OUTLINES := ["leaf", "petal", "feather", "oval", "rect"]
## The most fingertips (and where they just were) that press a fur at once (prop_fur.gdshader's TOUCH_MOST).
const TOUCH_MOST := 24
## The shapes told otherwise to a set dresser ([method describe]): a face shows what a scene hands it, and a table hands it
## nothing - but the words written on it ([constant FACE_WORDS]).
const SCENE_SHAPES := ["face"]
## How a face lies on a curved surface, told with it.
const FACE_WRAP := "ON A CURVED SURFACE it is laid round it by itself, words and all, as paper is wrapped on a jar - a mug's wall, a bottle, a candle, a bowl, a ball: set its middle a hair (0.02 cm) off the surface, turned to face straight out from it there, and write its `size` as it is laid out flat (a band right round a wall 4 cm in radius is 25 cm wide). `wrap` false keeps it a stiff flat card on a round thing (a tag, a nameplate); a lit or glass pane is always stiff, unless `wrap` is true."
## A face as a table's agents are told it: a label of words lying on a thing.
const FACE_WORDS := "WORDS ON A THING, as a label: a book's title on its cover or its spine, a bottle's or a jar's label, a tag, a sign, a page's heading, a box's name. `size` [width, height], standing upright facing the thing's front (+z), placed by its middle - `turn` it to lie on the surface it goes on ([-90, 0, 0] face up, on a closed book's cover; [0, 90, 0] facing the thing's right, along a spine) and set it a hair (0.02 cm) proud of that surface, its size within that face; `outline` rect, round or rounded (`round` its corners). `text` the words (a line break with \\n), set as LETTERING says: a typeface, a weight, a size on the face, an ink and an edge - or letters cut from a material, as gilt and embossing are. Its own material is the ground under the words - a paper label, the cover's own leather or cloth so the words seem printed on it. Keep the words few: a title, a name, a word or two. " + FACE_WRAP
## A face's outlines; how a screen's glass shows the picture it is handed (each number's range: [constant SHAPES] `face`). Its
## words are a [FaceWords].
const FACE_OUTLINES := ["rect", "round", "rounded"]
const GLASS := {"curve": Vector2(0.0, 0.3), "lines": Vector2(0.0, 1.0), "line_count": Vector2(60.0, 600.0),
	"bloom": Vector2(0.0, 2.0),
	"mono": Vector2(0.0, 1.0), "snow": Vector2(0.0, 1.0), "brightness": Vector2(0.2, 3.0)}
## A part's fur (`fur`, [method _sanitize_fur]): strands rooted over its mesh ([FurStrands], drawn by [constant FUR_SHADER]) -
## its `length` (cm, scaled with the thing), `density` (strands a centimeter across, at most
## [constant FurStrands.MOST] strands a part, apart from the thing's triangles), `curl` and `droop` (0-1), its `color` at the root
## and its `tip`. A furred part is pressed through its rig ([method PropRig.touch]).
const FUR := {"length": Vector2(0.2, 6.0), "density": Vector2(2.0, 40.0), "curl": Vector2(0.0, 1.0), "droop": Vector2(0.0, 1.0)}
const FUR_DEFAULTS := {"length": 1.8, "density": 9.0, "curl": 0.3, "droop": 0.25}
const FUR_SHADER := "res://shaders/prop_fur.gdshader"
## How much a face's light glints on what is glossy (Godot's own is 0.5): a lit screen is a pane, whose glint would be a broad
## soft one, never a point's.
const FACE_GLINT := 0.15
## The nearest a lettering face's panel is drawn from (meters): farther than any eye stands, so it is never drawn ([method
## bare_lettering]).
const UNSEEN := 1.0e9
## A part's light ([method _sanitize_light]): its kinds, and the most it reaches (centimeters - past the thing, as light does).
const LIGHT_KINDS := ["spot", "point"]
const LIGHT_REACH := 600.0

const _SHADER := preload("res://shaders/prop.gdshader")
## How far each part's faces are pushed out along themselves past the one before it (m, each copy of a part a step, [constant
## Tris.NUDGE_COPIES] a part): never seen - under a tenth of a millimeter at a thing's most parts, far less than any gap a
## designer leaves (a screen set a third of a millimeter proud of its housing) - but two parts' faces in one plane (trim meeting
## at a corner) never fight for the depth buffer and flicker. A face that shows a picture is pushed out past them all.
const NUDGE := 0.0000001
## A PANE ([method _pane]): how much of its surface is flat, and how square to its thinnest way that means (5 degrees)
const PANE_FLAT := 0.85
const PANE_SQUARE := 0.996
const _GLASS := preload("res://shaders/prop_glass.gdshader")
## How dark a glass's color is (1 less its brightness) from which it is deep ([method deep_glass]): about where prop_glass makes
## it more covered than seen through.
const DEEP_GLASS := 0.6
## The draw order of what is seen through solid, before hollow glass (0) whatever their distances ([method material]).
const LENS_FIRST := -1
## How hard a clear liquid bends what is behind it, of a solid glass's bend ([method material]).
const LIQUID_BEND := 0.25
static var _deep_shader: Shader = null
const _LENS := preload("res://shaders/prop_lens.gdshader")


## A thing draped across the table: one whose strand is laid `drape` - built in the table's own space and standing nowhere else.
static func draped(thing: Dictionary) -> bool:
	for p: Variant in thing.get("parts", []):
		if p is Dictionary and String((p as Dictionary).get("shape", "")) == "strand" \
			and String((p as Dictionary).get("lay", "")) == "drape":
			return true
	return false


## How many parts one thing has at most ([constant MAX_PARTS]), as who builds one is told.
static func parts_most() -> int:
	return MAX_PARTS


## The vocabulary, as an agent reads it: every shape, material and ornament with its words - and, [param working], the parts a
## scene plays (a face, a light, a part that follows what the scene feeds it: [method describe_working]) for a prop a scene works.
static func describe(working := false) -> String:
	var lines := PackedStringArray()
	lines.append("SHAPES (a part's `shape`):")
	for k: Variant in SHAPES:
		if k in SCENE_SHAPES and not working:
			lines.append("- %s: %s" % [k, FACE_WORDS])
			continue
		lines.append("- %s: %s" % [k, SHAPES[k]])
	lines.append("")
	lines.append(FaceWords.told())
	lines.append("")
	lines.append("MATERIALS: name each one used under `materials`, then give a part its name. A material is {\"kind\", \"color\", \"color2\", \"polish\", \"wear\", \"pattern\", \"clarity\", \"grain\", \"play\", \"rings\", \"texture\", \"bumps\", \"texture_size\", \"mottle\", \"weather\", \"crumble\", \"density\", \"dissolves\"} - all but kind and color optional, numbers 0-1 except grain (centimeters), texture_size (centimeters), density (grams a cubic centimeter: below 1 a loose thing of it floats on a liquid - the kind's own when left out) and dissolves (seconds a grain of it takes to dissolve or melt in a liquid - snow 2, sugar 6, salt 10; 0 never). `polish` is how smooth and shiny it is: 0 dull and matte, with no gloss at all (raw stone, chalk, bone, unfinished wood, bare clay), 1 a mirror's gloss - each kind's own when left out. Kinds:")
	for k: Variant in MATERIALS:
		lines.append("- %s: %s" % [k, String((MATERIALS[k] as Dictionary)["about"])])
	lines.append("")
	lines.append("SURFACE: what a material is like to the touch, worked all over it (on every kind but clear glass and crystal). `texture` names a relief from the list below, or a texture kept in the library by its name; `bumps` 0-1 how deep it is (0.5 when left out: 0.2 faint, 1 coarse); `texture_size` its features' size in centimeters (each texture's own when left out). Its hollows come out rougher and a little darker. `mottle` 0-1 is how unevenly it is polished: soft patches `grain` centimeters across, some duller and some glossier - few real surfaces shine evenly, so stone, wood, leather, bone and old metal want 0.2-0.5. To make a thing less shiny, lower its polish; to make it rough to the touch, give it a texture; for both, both. `weather` 0-1 is how long it has stood out of doors: broad patches bleached and stained toward `color2`, streaks run down its walls, its foot dark with damp - 0.3 to 0.6 for what is built outside. `crumble` 0-1 is how far it has decayed and is falling apart: browned rot, grain that grows finer the closer it is seen, and bites eaten in from its edges with cracks running inward, until whole sides fall away - a part of another material, a leaf's veins, is left standing as a skeleton. 0.3 to 0.9 for a dead leaf, rotten wood or old paper. `odd_stones`, on bricks, rubble or ashlar, is one or two colors a few of its stones are instead, here and there as in a wall mended over the years, and `odd_share` how many (0.05 when left out: 0.03 hardly any, 0.15 a patchwork). Textures:")
	for k: Variant in TEXTURES:
		lines.append("- %s: %s (features %s cm)"
			% [k, String((TEXTURES[k] as Dictionary)["about"]), str(float((TEXTURES[k] as Dictionary)["size"]))])
	lines.append("")
	lines.append("PLAY OF LIGHT: a material's `play` is the light that moves in it, most often a stone's, a shell's or a metal's (clear glass and crystal show only rainbow):")
	for k: Variant in PLAYS:
		lines.append("- %s: %s" % [k, String((PLAYS[k] as Dictionary)["about"])])
	lines.append("")
	lines.append("ORNAMENT: a part's surface can carry one: {\"kind\", \"count\", \"depth\" 0-1 (relief), \"color\" (paint or inlay; leave it out for relief alone), \"from\" and \"to\" (the band of the part's height it covers, 0 the bottom, 1 the top)}. Kinds:")
	for k: Variant in ORNAMENTS:
		lines.append("- %s: %s" % [k, String((ORNAMENTS[k] as Dictionary)["about"])])
	lines.append("- or the NAME of an ornament kept in the library (made by an ornament designer, and finer than any above): it is drawn as it is kept.")
	lines.append("")
	lines.append("LOOSE: a part written `loose`: true is not fixed to its thing - it lies where it is drawn, in a dish, a bowl, a jar or on the cloth, and when what holds it tips it slides, rolls and tumbles out under gravity, falls into what is below, sinks in a liquid (or floats, if it is light), and a pestle pressed into it and moved over it breaks it to pieces and to powder (metal, glass, wood and cloth never break). A loose part can also be picked up by the work like a free one, and falls from where it is let go. What lies in or on something to be poured out, tipped out or taken out is loose: crystals and stones in a dish, seeds in a pod, a coin in a bowl, a sprig on a plate. A heap's or a scatter's copies are loose unless written `loose`: false (a part that must stay put, a knob, a rivet, is never loose). For loose stuff poured in quantity - sand, salt, snow, powder - use the `grains` shape instead.")
	lines.append("")
	lines.append("COPIES: a part's `copies` repeats it - \"copies\": {\"ring\": {\"count\": 5, \"radius\": 4}} round the vertical axis through the part's `at`, which is the ring's MIDDLE: every copy stands `radius` out from it, none at it, so a row of beads round a vessel is written at the vessel's axis and never where its first bead goes (`arc` less than 360 makes it an arc, from `start` degrees: 0 the thing's right, 90 its front, 270 its back), {\"line\": {\"count\": 3, \"step\": [x, y, z]}} from its `at`, where the first stands, {\"along\": {\"count\": 12, \"points\": [[x, y, z], ...], \"closed\": false}} spaced evenly along a path through the points (from its `at`; `closed` round again to the first), each turned to look along it - rivets round a hem, buttons down a front, {\"scatter\": {\"count\": 9, \"radius\": 6}} strewn within `radius` of where it stands, never touching - on the open cloth a handful too crowded for it spreads wider, but never past the wall of what it lies in, where copies that find no room are left out (stones set out on the cloth; leaves floating on a jar's water, inside the jar's wall), or {\"heap\": {\"count\": 12, \"radius\": 3}} piled up, each resting on the ones under it (stones heaped in a dish or a shell, a pile of coins) - a thing's heaps all settle together as one pile, so seeds of three sizes are three heaped parts, never passing through each other, %d lumps in all at most - with `jitter` 0-1 so the copies differ a little (in size too, by up to a sixth); a part makes at most %d copies; or {\"mirror\": {\"axis\": \"x\"}} (or `mirror` true on the part itself): the part and its mirror image across the middle of what it is in - x left and right, z front and back - so a pair of scrolls, handles, arms or feet is drawn once, its right side, and the left is made. A copied part's `material` can be a LIST of names, which its copies take in turn: a handful of stones of five kinds, books in three bindings. A copied candle's wax lights a flame on every copy." % [HEAP_MOST, MAX_COPIES])
	lines.append("")
	lines.append("GROUPS: a part can be a GROUP instead of a shape - {\"parts\": [...], \"at\", \"turn\", \"scale\", \"copies\"} - whose own parts are placed in its space as a thing's are in the thing's, sized whole by its `scale` (1 as written); repeat the group and all of it repeats. A candelabra's arm, its cup and its taper are one group copied round in a ring; a group can hold groups, %d deep. A list of materials on a part inside a copied group goes to the group's copies in turn. Every part in every group counts toward the %d a thing may have." % [MAX_DEPTH, MAX_PARTS])
	lines.append("")
	lines.append("WARP: any part, whatever its shape, can be reshaped whole by its `warp` - {\"scale\" [x, y, z] (stretched or squashed: an oval dish is a turned bowl with scale [1, 1, 0.7]), \"taper\" -1 to 0.95 (narrower toward its top; below 0, wider), \"twist\" (degrees it turns about its upright middle from bottom to top), \"lean\" [x, z] (its top moved that many centimeters, its base kept), \"bend\" (degrees: it bows along its height until its top has turned that far, toward \"bend_to\" - 0 its right, 90 its front, 180 its left, 270 its back), \"wobble\" 0-1 (the unevenness of a thing made by hand - a hand-thrown pot, a gnarled root, a misshapen fruit; 0.1-0.3 is plenty), \"spout\" {\"toward\" degrees (0 its right, 90 its front, 180 its left, 270 its back), \"out\" centimeters, \"width\" degrees round the rim (60 a beaker's, 90 a jug's), \"depth\" centimeters down the wall it reaches, \"rise\" centimeters it lifts at the lip} - the rim pulled out at one side into a POURING LIP, the wall under it coming with it, so the vessel stays one piece: a beaker's, a jug's, a measuring cup's, a pitcher's, a gravy boat's lip. Never build a spout's lip as a separate part laid on the rim}, applied in that order. A bend is a banana's curve, a candle slumped in the heat, a horn's sweep; a whole bent rod with kinks in it is a tube's path.")
	lines.append("")
	lines.append(Rules.say("table/warps.told", {"steps": Deforms.told()}))
	lines.append("")
	lines.append(Rules.say("table/cloth.told", {"fields": HungCloth.told_fields()}))
	lines.append("")
	lines.append(Rules.say("table/bridges.told", {"fields": Bridging.told_fields()}))
	lines.append("")
	lines.append("WHERE PARTS MEET: a spout, a handle, an arm, a stem or a branch grows OUT of what it joins - start it a little inside that part, so no gap or seam of light shows. A thing has as many parts as its form needs to read as itself up close - a rim, a foot, a handle, a lid and its knob each their own - every one joined well, never small ones floating side by side. A vessel's profile carries its character - foot, belly, shoulder, neck, lip - and most stand on a flat base. A spout leaves the body wide and low and narrows as it rises to a lip about level with the rim; a handle is a rod bent round, both ends sunk into the body; a lid is its own part, sitting in or on the rim, with a knob.")
	lines.append("")
	lines.append("DRAPED: a strand laid `drape` is laid across the TABLE ITSELF, not in a thing's own space: its `path` is in the table's centimeters, from the middle of the reading (as a layer's `at`), x to the reader's right and z toward the reader. Where the path runs past the top's edge the strand rolls over the edge and hangs straight down as far as it ran past - a path ending 30 cm past the right edge hangs 30 cm down the side, to the floor at most. It is its thing's only part, its thing's `place` is not used, and it keeps clear of the middle of the cloth, where the deck and the cards go: along the back, round a corner, across one side and over an edge. The camera sees the far edge and a little of the sides; what hangs over the near edge is under the lens.")
	lines.append("")
	lines.append("FLAMES: whatever burns is the part that burns written with `wick` or `wicks`, of any material - a candle's wax, an oil lamp's spout, a torch's wrapped head, a log, a bowl of coals - and each flame stands on its top, a candle's flame %d cm tall unless the part says `flame`: how tall it burns in centimeters, up to %d, as wide as it is tall (an oil lamp's 2, a torch's 12 to 25, a brazier's or a fire's 30 and more). A thing all on fire is its burning part with several `wicks` over its top and a tall `flame`: the tongues of one fire. A thing's flames light the room together, the taller the brighter, however many it has - a candelabra's tapers, a pillar's three wicks, a dish of tea lights - up to %d on one thing." % [int(FLAME_CM), int(FLAME_MOST), MAX_FLAMES])
	lines.append("")
	lines.append(Rides.describe_moves())
	lines.append("")
	lines.append(Motions.describe_parts())
	if working:
		lines.append("")
		lines.append(describe_working())
	return "\n".join(lines)


## What a scene plays of a prop it works, as an agent reads it ([method describe]'s `working`): its faces, its lights and what
## follows the scene's feeds.
static func describe_working() -> String:
	var lines := PackedStringArray()
	lines.append("PARTS A SCENE PLAYS. A scene works this prop through its NAMED parts, never by their shapes: it shows pictures on its faces, lights its lights and feeds numbers its parts follow. Keep every `name`, every face, every light and every `runs` as written unless the author asks to change one; a part renamed or left out is a part the scene can no longer work.")
	lines.append("- A FACE (`shape` face) is where the scene shows something - a screen's picture, a dial, a label's words. Keep its `name`; its `size` may change, and its picture fills whatever size it is. Where the scene writes its own words on a face (a book's title and author), the face's `text` is a stand-in that shows how they will look: the scene's words replace it, set in the face's own LETTERING, which is yours to design.")
	lines.append("- `light` on a part: {\"kind\": %s, \"color\", \"strength\" (0-8), \"reach\" (centimeters), \"angle\" (a spot's cone, degrees), \"aim\" [x, y, z] (the way a spot points, in the part's own space; left out, down), \"at\" [x, y, z] (where it is in the part, centimeters), \"falloff\" (0.2-4), \"shadows\" true, \"soft\" (0-30: how soft its shadows' edges are), \"shade\" (0-1: how dark its shadows are)} - a lamp's bulb, the glow a screen throws on what is in front of it. It is dark until the scene lights it." % " or ".join(PackedStringArray(LIGHT_KINDS)))
	lines.append("- " + Motions.describe_follow())
	return "\n".join(lines)


# --- sanitizing -----------------------------------------------------------------------------

## Whatever an agent wrote, as something [method build] can make: every part a known shape with its numbers in range, every
## material named and known, colors colors. A part with no shape the builder knows is dropped, and a thing with no part left is
## dropped. Keys this file does not own (where a thing stands, say) are passed through for the caller to judge. [param palette]
## gives the colors an agent left out.
static func sanitize(spec: Dictionary, palette: Array) -> Dictionary:
	var pal: Array = palette if not palette.is_empty() else ["#8a6a3a", "#c9b38a", "#3a3030"]
	var mats := {}
	var raw: Dictionary = spec.get("materials", {}) if spec.get("materials") is Dictionary else {}
	var i := 0
	for k: Variant in raw:
		mats[String(k).strip_edges()] = sanitize_material(raw[k], String(pal[i % pal.size()]))
		i += 1
	var things: Array = []
	for t: Variant in (spec.get("things", []) if spec.get("things") is Array else []):
		if not (t is Dictionary):
			continue
		var thing := _sanitize_thing(t as Dictionary, mats, pal)
		if not (thing["parts"] as Array).is_empty():
			things.append(thing)
	return {"idea": _text(spec.get("idea", ""), 600), "things": things, "materials": mats}


## The textures laid of stones that can have odd ones among them (a material's `odd_stones`, at most two colors, and `odd_share`).
const LAID_STONES := ["bricks", "rubble", "ashlar"]


static func sanitize_material(m: Variant, fallback: String) -> Dictionary:
	var d: Dictionary = m if m is Dictionary else {}
	var kind := word(d.get("kind"), "").strip_edges().to_lower()
	if not MATERIALS.has(kind):
		kind = "painted"
	var base: Dictionary = MATERIALS[kind]
	var c := _color(d.get("color", ""), fallback)
	var out := {"kind": kind, "color": c,
		"color2": _color(d.get("color2", ""), "#" + Color.html(c).darkened(0.45).to_html(false)),
		"grain": _num(d.get("grain"), float(base["grain"]), 0.2, 20.0), "rings": _flag(d.get("rings"))}
	for k: Variant in ["polish", "wear", "pattern", "clarity"]:
		out[k] = _num(d.get(k), float(base[k]), 0.0, 1.0)
	# As matter: how heavy it is, and how fast it dissolves - the class's, unless the set dresser says
	out["density"] = _num(d.get("density"), float(base["density"]), 0.05, 20.0)
	out["dissolves"] = _num(d.get("dissolves"), float(base["dissolves"]), 0.0, 120.0)
	var play := String(d["play"]).strip_edges().to_lower() if d.get("play") is String else ""
	if PLAYS.has(play):
		out["play"] = play
	# Its SURFACE: a relief worked all over it, how deep and how fine; and how unevenly it is polished. Written only where it has
	# them
	var tx := _sanitize_texture(d)
	if not tx.is_empty():
		out.merge(tx)
		out["bumps"] = _num(d.get("bumps"), 0.5, 0.0, 1.0)
		var row: Dictionary = TEXTURES.get(String(tx["texture"]), {})
		out["texture_size"] = _num(d.get("texture_size"), float(row.get("size", TEX_OWN_SIZE)), TEXTURE_SIZE.x, TEXTURE_SIZE.y)
	var mottle := _num(d.get("mottle"), 0.0, 0.0, 1.0)
	if mottle > 0.0:
		out["mottle"] = mottle
	var weather := _num(d.get("weather"), 0.0, 0.0, 1.0)
	if weather > 0.0:
		out["weather"] = weather
	var crumble := _num(d.get("crumble"), 0.0, 0.0, 1.0)
	if crumble > 0.0:
		out["crumble"] = crumble
	if LAID_STONES.has(String(out.get("texture", ""))) and d.get("odd_stones") is Array:
		var odd: Array = []
		for c2: Variant in (d["odd_stones"] as Array).slice(0, 2):
			odd.append(_color(c2, c))
		if not odd.is_empty():
			out["odd_stones"] = odd
			out["odd_share"] = _num(d.get("odd_share"), 0.05, 0.0, 0.3)
	return out


## A material's texture as written in [param d]: `{texture}`, one of [constant TEXTURES]; `{texture, texture_code}` for one kept
## in the library by its name (drawn as its version used is, [method OrnamentLibrary.code_of]) or `texture_code` of its own
## ([method Ornaments.check] its `texture`) - a kept one gone from the library drawn as it was last; {} for none.
static func _sanitize_texture(d: Dictionary) -> Dictionary:
	var written := word(d.get("texture"), "").strip_edges() if d.get("texture") is String else ""
	var kind := written.to_lower()
	if TEXTURES.has(kind):
		return {"texture": kind}
	if not written.is_empty() and kind != "own":
		var kept := OrnamentLibrary.find(written, OrnamentLibrary.TEXTURE)
		if not kept.is_empty() and not String(kept["code"]).is_empty():
			return {"texture": String(kept["name"]), "texture_code": String(kept["code"])}
	var code := String(d["texture_code"]).strip_edges() if d.get("texture_code") is String else ""
	if not code.is_empty() and Ornaments.check(code, Ornaments.TEXTURE).is_empty():
		return {"texture": written if not written.is_empty() else "own", "texture_code": code}
	return {}


static func _sanitize_thing(t: Dictionary, mats: Dictionary, pal: Array) -> Dictionary:
	var out := t.duplicate(true)
	out["name"] = _text(t.get("name", "a thing"), 100)
	out["why"] = _text(t.get("why", ""), 200)
	out["parts"] = _sanitize_parts(t.get("parts"), mats, pal, 0, [MAX_PARTS])
	if draped(out):
		# a draped strand is its thing's only part ([method draped])
		out["parts"] = (out["parts"] as Array).filter(func(q: Variant) -> bool:
			return q is Dictionary and String((q as Dictionary).get("lay", "")) == "drape").slice(0, 1)
	return out


## How deep the parts of group [param d], itself [param depth] deep, are: one deeper - or, in a group on a joint, hardly: a chain
## of joints is one thing bending, up to [constant MAX_JOINTS] of them. Read as whole levels by [constant MAX_DEPTH].
static func deeper(d: Dictionary, depth: float) -> float:
	return depth + (1.0 / (MAX_JOINTS + 1) if d.get("joint") is Dictionary else 1.0)


## A list of parts made safe, a group's own parts with it ({"parts": [...]} placed, turned, sized and repeated as one), [constant
## MAX_DEPTH] groups deep at most - a group past that is dropped, with everything in it. [param budget] is how many shaped parts
## the thing has left ([constant MAX_PARTS] in all), spent as they are kept. A group left with no part is dropped.
static func _sanitize_parts(raw: Variant, mats: Dictionary, pal: Array, depth: float, budget: Array) -> Array:
	var out: Array = []
	for p: Variant in (raw if raw is Array else []):
		if int(budget[0]) <= 0:
			break
		if not (p is Dictionary):
			continue
		var d: Dictionary = p
		if d.get("parts") is Array:
			if depth >= MAX_DEPTH:
				continue
			var kids := _sanitize_parts(d["parts"], mats, pal, deeper(d, depth), budget)
			if not kids.is_empty():
				var group := {"parts": kids, "at": _vec3(d.get("at"), Vector3.ZERO, MAX_SIZE), "turn": _turn(d.get("turn")),
					"wick": false, "copies": _copies_of(d), "move": {} if _burns(kids) else Rides.sanitize_move(d.get("move"))}
				# ...sized whole about its own origin (a pile's things, each its own size: [Stacked])
				var k := _num(d.get("scale"), 1.0, 0.05, 10.0)
				if not is_equal_approx(k, 1.0):
					group["scale"] = k
				# What it does at the table ([Motions]): never a lit one's (its flame stands where it was lit)
				var gw := {} if _burns(kids) else Motions.sanitize_work(d)
				if not gw.is_empty():
					group["work"] = gw
				# a mirror image is fixed where it is made ([method _moves])
				if String((group["copies"] as Dictionary).get("kind", "")) == "mirror" and _moves([group]):
					group["copies"] = {}
				out.append(group)
			continue
		var part := _sanitize_part(d, mats, pal)
		if not part.is_empty():
			out.append(part)
			budget[0] = int(budget[0]) - 1
	return out


static func _sanitize_part(p: Dictionary, mats: Dictionary, pal: Array) -> Dictionary:
	var shape := word(p.get("shape"), "").strip_edges().to_lower()
	if not SHAPES.has(shape):
		return {}
	var out := {"shape": shape, "at": _vec3(p.get("at"), Vector3.ZERO, MAX_SIZE),
		"turn": _turn(p.get("turn")), "wick": _flag(p.get("wick"))}
	# Wicks: `wick` true is one, at the middle of the top; `wicks` a number set round the top, or each placed [[x, z], ...]
	var wicks := 1 if bool(out["wick"]) else 0
	var spots: Array = []
	if p.get("wicks") is Array:
		spots = _points2(p["wicks"], Vector2(-MAX_SIZE, -MAX_SIZE), Vector2(MAX_SIZE, MAX_SIZE)).slice(0, MAX_WICKS)
		wicks = spots.size()
	elif p.get("wicks") is float or p.get("wicks") is int:
		wicks = int(_num(p["wicks"], 1.0, 0.0, float(MAX_WICKS)))
	out["wick"] = wicks > 0
	out["wicks"] = wicks
	out["wick_spots"] = spots
	# ...and how tall each burns, where it says: a candle's flame otherwise
	if wicks > 0 and (p.get("flame") is float or p.get("flame") is int):
		out["flame"] = _num(p["flame"], FLAME_CM, 1.0, FLAME_MOST)
	# The material: a name under `materials` or one written inline - or a list of them, which the part's copies take in turn
	var names: Array = []
	for m: Variant in ((p["material"] as Array).slice(0, MAX_COPIES) if p.get("material") is Array else [p.get("material", "")]):
		names.append(_material_key(m, mats, pal))
	if names.is_empty():
		names.append(_material_key("", mats, pal))
	out["material"] = names[0]
	if names.size() > 1:
		out["materials"] = names
	match shape:
		"lathe":
			var prof := _points2(p.get("profile"), Vector2(0.0, -1.0), Vector2(MAX_SIZE * 0.5, MAX_SIZE))
			if prof.size() < 2:
				return {}
			out["profile"] = prof
			out["rounds"] = _rounds(p.get("profile"), 2)
			out["smooth"] = _flag(p.get("smooth"))
			var sides := int(_num(p.get("sides"), 0.0, 0.0, 72.0))
			if sides >= 3 and String(DataPath.at(mats, [names[0], "kind"], "")) in SOFT:
				sides = maxi(sides, FLAT_SIDES + 1)
			out["sides"] = sides if sides >= 3 else 0
			out["lobes"] = int(_num(p.get("lobes"), 0.0, 0.0, 32.0))
			out["lobe_depth"] = _num(p.get("lobe_depth"), 0.15, 0.0, 0.45)
			out["twist"] = _num(p.get("twist"), 0.0, -1080.0, 1080.0)
			out["drips"] = _num(p.get("drips"), 0.0, 0.0, 1.0)
		"box":
			out["size"] = _vec3(p.get("size"), Vector3(6, 3, 4), MAX_SIZE, 0.1)
			var s: Vector3 = out["size"]
			out["round"] = _num(p.get("round"), minf(0.3, minf(s.x, minf(s.y, s.z)) * 0.1), 0.0, minf(s.x, minf(s.y, s.z)) * 0.5)
			out["taper"] = _num(p.get("taper"), 0.0, 0.0, 0.9)
		"ball":
			var r := _num(p.get("radius"), -1.0, 0.1, MAX_SIZE * 0.5)
			out["size"] = _vec3(p.get("size"), Vector3(r, r, r) * 2.0 if r > 0.0 else Vector3(4, 4, 4), MAX_SIZE, 0.1)
			out["lumpy"] = _num(p.get("lumpy"), 0.0, 0.0, 1.0)
			out["facets"] = _flag(p.get("facets"))
		"crown":
			out["size"] = _vec3(p.get("size"), Vector3(6, 6, 6), MAX_SIZE, 0.1)
			out["form"] = String(p["form"]) if Crown.FORMS.has(String(p.get("form", ""))) else "round"
			out["sprays"] = int(_num(p.get("sprays"), 260.0, 40.0, float(Crown.LEAVES_MOST)))
			out["spray"] = _num(p.get("spray"), (out["size"] as Vector3).x * 0.11, 0.02, MAX_SIZE)
			out["ragged"] = _num(p.get("ragged"), 0.5, 0.0, 1.0)
		"point":
			out["radius"] = _num(p.get("radius"), 1.0, 0.1, 12.0)
			out["length"] = _num(p.get("length"), 5.0, 0.2, 40.0)
			out["tip"] = _num(p.get("tip"), float(out["radius"]) * 1.4, 0.0, 20.0)
			out["sides"] = int(_num(p.get("sides"), 6.0, 3.0, 12.0))
		"cluster":
			out["count"] = int(_num(p.get("count"), 7.0, 2.0, 24.0))
			out["radius"] = _num(p.get("radius"), 4.0, 0.5, 20.0)
			var ln := _points2([p.get("length")], Vector2(0.3, 0.3), Vector2(30.0, 30.0))
			var lv: Vector2 = ln[0] if not ln.is_empty() else Vector2(2.0, 6.0)
			if p.get("length") is float or p.get("length") is int:
				lv = Vector2(float(p["length"]) * 0.45, float(p["length"]))
			out["length"] = Vector2(minf(lv.x, lv.y), maxf(lv.x, lv.y)).clamp(Vector2(0.3, 0.3), Vector2(30.0, 30.0))
			out["spread"] = _num(p.get("spread"), 35.0, 0.0, 80.0)
			out["thickness"] = _num(p.get("thickness"), 0.17, 0.06, 0.4)
			var b := word(p.get("base"), "").strip_edges()
			out["base"] = b if mats.has(b) else ""
		"geode":
			var r := _num(p.get("radius"), 6.0, 1.0, 25.0)
			out["radius"] = r
			out["rind"] = _num(p.get("rind"), r * 0.18, r * 0.06, r * 0.45)
			var hollow := r - float(out["rind"])
			out["length"] = _num(p.get("length"), hollow * 0.35, 0.2, hollow * 0.55)
			# enough points to line the hollow, each standing in about its own width
			var each := pow(float(out["length"]) * 0.45, 2.0)
			out["count"] = int(_num(p.get("count"), clampf(TAU * hollow * hollow * 0.6 / each, 12.0, 90.0), 6.0, 160.0))
			var b := word(p.get("base"), "").strip_edges()
			if not mats.has(b):
				b = "geode rock"
				if not mats.has(b):
					mats[b] = sanitize_material({"kind": "stone", "color": "#7a7168", "color2": "#b3aa9c", "polish": 0.1,
						"wear": 0.5, "pattern": 0.15}, "#7a7168")
			out["base"] = b
		"extrude":
			var outline := word(p.get("outline"), "polygon").strip_edges().to_lower()
			out["outline"] = outline if EXTRUDE_OUTLINES.has(outline) else "polygon"
			# ...an outline written as its points is those points
			out["points"] = _points2(p.get("points") if p.get("points") is Array else p.get("outline"),
				Vector2(-MAX_SIZE, -MAX_SIZE), Vector2(MAX_SIZE, MAX_SIZE))
			var sz := _points2([p.get("size")], Vector2(0.2, 0.2), Vector2(MAX_SIZE, MAX_SIZE))
			out["size"] = sz[0] if not sz.is_empty() else Vector2(6.0, 6.0)
			out["height"] = _num(p.get("height"), 2.0, 0.05, MAX_SIZE)
			out["sides"] = int(_num(p.get("sides"), 6.0, 3.0, 12.0))
			out["taper"] = _num(p.get("taper"), 0.0, 0.0, 0.9)
			out["bevel"] = _num(p.get("bevel"), 0.0, 0.0, 5.0)
			out["wall"] = _num(p.get("wall"), 0.0, 0.0, 10.0)
		"ring":
			out["radius"] = _num(p.get("radius"), 3.0, 0.2, MAX_SIZE * 0.5)
			out["thickness"] = _num(p.get("thickness"), 0.4, 0.05, 10.0)
			out["arc"] = _num(p.get("arc"), 360.0, 10.0, 360.0)
			out["width"] = _num(p.get("width"), 0.0, 0.0, float(out["radius"]) * 2.0)
		"tube":
			var path := _points3(p.get("path"), MAX_SIZE)
			if path.size() < 2:
				return {}
			out["path"] = path
			out["rounds"] = _rounds(p.get("path"), 3)
			out["radius"] = _num(p.get("radius"), 0.3, 0.03, 10.0)
			var radii := PackedFloat32Array()
			if p.get("radii") is Array:
				for x: Variant in (p["radii"] as Array):
					radii.append(_num(x, float(out["radius"]), 0.0, 10.0))
			out["radii"] = radii
			out["smooth"] = _flag(p.get("smooth"), true)
			out["wall"] = _num(p.get("wall"), 0.0, 0.0, 10.0)
			var round := int(_num(p.get("sides"), 0.0, 0.0, 12.0))
			out["sides"] = round if round >= 3 else 0
		"loft":
			var path := _points3(p.get("path"), MAX_SIZE)
			out["path"] = path if path.size() >= 2 else []
			out["rounds"] = _rounds(p.get("path"), 3) if path.size() >= 2 else PackedFloat32Array()
			out["height"] = _num(p.get("height"), 10.0, 0.1, MAX_SIZE)
			out["smooth"] = _flag(p.get("smooth"), true)
			out["wall"] = _num(p.get("wall"), 0.0, 0.0, 10.0)
			out["sections"] = _sections(p)
		"coil":
			out["radius"] = _num(p.get("radius"), 2.0, 0.1, MAX_SIZE * 0.5)
			out["radius2"] = _num(p.get("radius2"), float(out["radius"]), 0.0, MAX_SIZE * 0.5)
			out["turns"] = _num(p.get("turns"), 3.0, 0.25, 20.0)
			out["height"] = _num(p.get("height"), 0.0, 0.0, MAX_SIZE)
			out["thickness"] = _num(p.get("thickness"), 0.3, 0.03, 5.0)
		"scroll":
			var sk := word(p.get("kind"), "c").strip_edges().to_lower()
			out["kind"] = sk if SCROLL_KINDS.has(sk) else "c"
			out["size"] = _num(p.get("size"), 4.0, 0.3, MAX_SIZE)
			out["curl"] = _num(p.get("curl"), 1.25, 0.25, 4.0)
			out["tightness"] = _num(p.get("tightness"), 0.5, 0.0, 1.0)
			out["width"] = _num(p.get("width"), float(out["size"]) * 0.07, 0.02, 5.0)
			out["depth"] = _num(p.get("depth"), float(out["width"]), 0.02, 10.0)
			out["taper"] = _num(p.get("taper"), 0.6, 0.0, 0.95)
			var sec := word(p.get("section"), "round").strip_edges().to_lower()
			out["section"] = sec if sec in ["round", "square"] else "round"
			out["bud"] = _num(p.get("bud"), 0.0, 0.0, 5.0)
			out["bend"] = _num(p.get("bend"), 50.0 if String(out["kind"]) != "volute" else 20.0, -180.0, 180.0)
			out["flip"] = _flag(p.get("flip"), false)
		"sheet":
			var outline := word(p.get("outline"), "leaf").strip_edges().to_lower()
			out["outline"] = outline if OUTLINES.has(outline) else "leaf"
			out["points"] = _points2(p.get("points"), Vector2(-MAX_SIZE, -MAX_SIZE), Vector2(MAX_SIZE, MAX_SIZE))
			var sz := _points2([p.get("size")], Vector2(0.2, 0.2), Vector2(40.0, 40.0))
			out["size"] = sz[0] if not sz.is_empty() else Vector2(3.0, 6.0)
			out["bend"] = _num(p.get("bend"), 0.0, -1.0, 1.0)
			out["fold"] = _num(p.get("fold"), 0.0, 0.0, 1.0)
			out["thickness"] = _num(p.get("thickness"), 0.08, 0.02, 1.0)
		"cloth":
			HungCloth.sanitize_shape(p, out, mats)
		"strand":
			var kind := word(p.get("kind"), "").strip_edges().to_lower()
			out["kind"] = kind if STRANDS.has(kind) else "cord"
			var lay := word(p.get("lay"), "").strip_edges().to_lower()
			out["lay"] = lay if LAYS.has(lay) else "coil"
			out["thickness"] = _num(p.get("thickness"), float((STRANDS[out["kind"]] as Dictionary)["thickness"]), 0.05, 5.0)
			out["length"] = _num(p.get("length"), 120.0, 5.0, MAX_STRAND)
			out["loose"] = _num(p.get("loose"), 0.3, 0.0, 1.0)
			# none given: the lay chooses one from the length ([method _strand_flat])
			out["radius"] = _num(p["radius"], 6.0, 0.5, MAX_SIZE * 0.5) if (p.get("radius") is float or p.get("radius") is int) \
				else -1.0
			var far := maxf(DRAPE_REACH, MAX_SIZE) if out["lay"] == "drape" else MAX_SIZE
			if out["lay"] == "hang":
				# (hung: its points in the thing's own space, in three dimensions)
				out["path"] = _points3(p.get("path"), MAX_SIZE)
				out["sag"] = _num(p.get("sag"), 3.0, 0.0, 60.0)
			else:
				out["path"] = _points2(p.get("path"), Vector2(-far, -far), Vector2(far, far)).slice(0, MAX_POINTS)
			if out["lay"] in ["path", "drape", "hang"] and (out["path"] as Array).size() < 2:
				out["lay"] = "heap"
			var bulbs := _sanitize_bulbs(p.get("bulbs"), mats)
			if not bulbs.is_empty():
				out["bulbs"] = bulbs
			out["leaf"] = _num(p.get("leaf"), 3.0, 0.5, 15.0)
			var lm := word(p.get("leaves"), "").strip_edges() if p.get("leaves") is String else ""
			out["leaves"] = lm if mats.has(lm) else ""
		"bone":
			var kind := word(p.get("kind"), "").strip_edges().to_lower()
			out["kind"] = kind if BONES.has(kind) else "long"
			var dl: Vector2 = BONES[out["kind"]]
			out["length"] = _num(p.get("length"), dl.x, 1.0, MAX_SIZE)
			out["thickness"] = _num(p.get("thickness"), dl.y * float(out["length"]) / dl.x, 0.1, 8.0)
		"skull":
			var kind := word(p.get("kind"), "").strip_edges().to_lower()
			out["kind"] = kind if SKULLS.has(kind) else "human"
			out["length"] = _num(p.get("length"), float(SKULLS[out["kind"]]), 2.0, 40.0)
			var horns := word(p.get("horns"), "curved").strip_edges().to_lower() if p.get("horns") is String else "curved"
			out["horns"] = horns if horns in ["straight", "curved", "curled", "none"] else "curved"
		"sculpt":
			out["strokes"] = _strokes(p.get("strokes"))
			if (out["strokes"] as Array).is_empty():
				return {}
			out["mirror"] = _flag(p.get("mirror"))
			if p.get("fine") is float or p.get("fine") is int:
				out["fine"] = _num(p["fine"], 0.0, 0.02, 5.0)
			var sh := _shell_of(p.get("shell"))
			if not sh.is_empty():
				out["shell"] = sh
		"mask":
			out["size"] = FaceForm.size_of(p.get("size"))
			out["relief"] = _num(p.get("relief"), 1.0, 0.3, 1.5)
			out["thick"] = _num(p.get("thick"), FaceForm.THICK, 0.1, 5.0)
		"tuft":
			Bristles.sanitize(p, out)
		"grains":
			out["grain"] = _num(p.get("grain"), 0.3, 0.05, 1.5)
			out["fill"] = _num(p.get("fill"), 0.4, 0.0, 1.0)
			out["amount"] = int(_num(p.get("amount"), 0.0, 0.0, 240.0))
		"solid":
			if not CutSolid.sanitize(p, out):
				return {}
			if not (out["printed"] as Array).is_empty():
				out["printing"] = _material_key(p.get("printing", {"kind": "painted", "color": "#141414"}), mats, pal)
		"face":
			var fz := _points2([p.get("size")], Vector2(0.2, 0.2), Vector2(MAX_SIZE, MAX_SIZE))
			out["size"] = fz[0] if not fz.is_empty() else Vector2(10.0, 7.5)
			var fo := word(p.get("outline"), "rect").strip_edges().to_lower()
			out["outline"] = fo if FACE_OUTLINES.has(fo) else "rect"
			out["round"] = _num(p.get("round"), 0.5, 0.0, minf((out["size"] as Vector2).x, (out["size"] as Vector2).y) * 0.5)
			out["lit"] = _num(p.get("lit"), 0.0, 0.0, 1.0)
			var glass := {}
			var gd: Dictionary = p["glass"] if p.get("glass") is Dictionary else {}
			for k: Variant in GLASS:
				if gd.has(k):
					glass[k] = _num(gd[k], 0.0, (GLASS[k] as Vector2).x, (GLASS[k] as Vector2).y)
			out["glass"] = glass
			if p.has("wrap"):
				out["wrap"] = _flag(p["wrap"])
			FaceWords.sanitize(p, out, mats)
		"bloom":
			out["petals"] = int(_num(p.get("petals"), 8.0, 3.0, 24.0))
			out["layers"] = int(_num(p.get("layers"), 2.0, 1.0, 4.0))
			out["radius"] = _num(p.get("radius"), 3.0, 0.5, 15.0)
			out["cup"] = _num(p.get("cup"), 0.4, 0.0, 1.0)
			out["width"] = _num(p.get("width"), 0.55, 0.2, 1.2)
	out["ornament"] = _sanitize_ornament(p.get("ornament"))
	out["copies"] = _copies_of(p)
	# A surface to paint ([Skins], [WorkPaint]): painted from its front (+z as it is built), one copy alone
	if p.get("skin") == true and not shape in ["grains", "strand", "tuft"]:
		out["skin"] = true
	out["warp"] = _sanitize_warp(p.get("warp"))
	# Fur over it, drawn as strands (never a strand's, grains' or a face's)
	if p.get("fur") is Dictionary and not shape in ["grains", "strand", "tuft", "face"]:
		out["fur"] = _sanitize_fur(p["fur"])
	# A light at it ([method _sanitize_light]): never a flame's (a candle's light is its flame's)
	var lt := _sanitize_light(p.get("light"))
	if not lt.is_empty() and not bool(out["wick"]):
		out["light"] = lt
	# How it moves with the ride and the wind ([Rides]): never a flame's (its light stands where it was lit), and never a strand
	# laid across the table
	out["move"] = {} if bool(out["wick"]) or word(out.get("lay"), "") == "drape" else Rides.sanitize_move(p.get("move"))
	# What it does at the table ([Motions]): its name, joint, points, states, what it runs and emits - never a flame's wax, and
	# never a strand laid across the table
	var work := {} if bool(out["wick"]) or word(out.get("lay"), "") == "drape" else Motions.sanitize_work(p)
	# A heap's or a scatter's copies lie loose unless written otherwise ([Particles]): a dish's stones, a pot's cloves, a
	# brazier's coals tumble out when what holds them tips
	if shape != "strand" and not bool(out["wick"]) \
		and String((out["copies"] as Dictionary).get("kind", "")) in ["heap", "scatter"] \
			and not (p.get("loose") is bool and p.get("loose") == false) and not work.has("joint"):
		work["loose"] = true
		work["joint"] = {"kind": "free", "axis": Vector3.UP}
	# grains and a strand are never a loose body: grains are already loose, and a strand's `loose` is how unkempt it lies
	if shape in ["grains", "strand"]:
		work.erase("loose")
		if shape == "grains":
			work.erase("joint")
	# Cloth, moved by a place's wind ([HungCloth])
	var hung := HungCloth.sanitize(p.get("cloth"), shape == "cloth") if not shape in ["grains", "strand", "tuft", "face"] else {}
	if not hung.is_empty():
		out["cloth"] = hung
	# A blade ([Particles]): what soft thing it is brought down through, it cuts
	if p.get("edge") == true and not bool(out["wick"]):
		out["edge"] = true
		if not work.is_empty():
			work["edge"] = true
	if not work.is_empty():
		out["work"] = work
	# a mirror image is fixed where it is made: nothing that moves, tumbles or is picked up is mirrored
	if String((out["copies"] as Dictionary).get("kind", "")) == "mirror" and _moves([out]):
		out["copies"] = {}
	return out


## Whether any of [param parts] (or a part in their groups) moves at the table: jointed, loose, or picked up.
static func _moves(parts: Array) -> bool:
	for q: Variant in parts:
		var w: Dictionary = (q as Dictionary).get("work", {})
		if w.has("joint") or w.has("loose") or w.has("points"):
			return true
		if (q as Dictionary).get("parts") is Array and _moves((q as Dictionary)["parts"]):
			return true
	return false


## A part's light as written ([method describe_working]): `{kind, color, strength, reach, angle, aim, at, falloff, shadows, soft,
## shade}`, or {} for none.
## A strand's bulbs as written ([constant BULBS]; [method _bulbs]), {} for none: `{every, size, shape, materials, lit, light}` -
## `materials` the names of [param mats] they take in turn (none: the strand's own), `light` how they light what is near ({}
## none; its `color` "" for the bulbs' own).
static func _sanitize_bulbs(v: Variant, mats: Dictionary) -> Dictionary:
	if not (v is Dictionary or (v is bool and v)):
		return {}
	var d: Dictionary = v if v is Dictionary else {}
	var shape := word(d.get("shape"), "round").strip_edges().to_lower() if d.get("shape") is String else "round"
	if not BULBS.has(shape):
		shape = "round"
	var names: Array = []
	for nm: Variant in (d["material"] if d.get("material") is Array else [d.get("material")]):
		if nm is String and mats.has(String(nm).strip_edges()):
			names.append(String(nm).strip_edges())
	var light := {}
	if not (d.get("light") is bool and not d["light"]):
		var ld: Dictionary = d["light"] if d.get("light") is Dictionary else {}
		light = _sanitize_light(ld)
		light["kind"] = "point"
		light["strength"] = _num(ld.get("strength"), 0.4, 0.0, 8.0)
		light["reach"] = _num(ld.get("reach"), 80.0, 1.0, LIGHT_REACH)
		light["color"] = _color(ld["color"], "#fff2dc") if ld.get("color") is String else ""
		light["shadows"] = _flag(ld.get("shadows"), true)
		light["soft"] = _num(ld.get("soft"), 2.0, 0.0, 30.0)
		light["halves"] = true
	return {"every": _num(d.get("every"), 10.0, 1.0, 100.0), "size": _num(d.get("size"),
		float((BULBS[shape] as Dictionary)["size"]), 0.2, 6.0), "shape": shape, "materials": names,
		"lit": _num(d.get("lit"), 1.0, 0.0, 1.0), "light": light}


static func _sanitize_light(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	var kind := word(d.get("kind"), "point").strip_edges().to_lower() if d.get("kind") is String else "point"
	if not LIGHT_KINDS.has(kind):
		kind = "point"
	var aim := _vec3(d.get("aim"), Vector3.DOWN, 1e6)
	return {"kind": kind, "color": _color(d.get("color", ""), "#fff2dc"), "strength": _num(d.get("strength"), 1.0, 0.0, 8.0),
		"reach": _num(d.get("reach"), 150.0, 1.0, LIGHT_REACH), "angle": _num(d.get("angle"), 45.0, 1.0, 89.0),
		"aim": aim.normalized() if aim.length() > 1e-6 else Vector3.DOWN, "at": _vec3(d.get("at"), Vector3.ZERO, MAX_SIZE),
		"falloff": _num(d.get("falloff"), 1.0, 0.2, 4.0), "shadows": _flag(d.get("shadows")),
			"soft": _num(d.get("soft"), 0.0, 0.0, 30.0),
		"shade": _num(d.get("shade"), 1.0, 0.0, 1.0)}


## Whether any of [param parts] (as written), or any part in their groups, is one a scene plays ([method describe_working]): a
## face, a light, or a part that follows what it is fed.
static func played(parts: Array) -> bool:
	for q: Variant in parts:
		if not (q is Dictionary):
			continue
		var d: Dictionary = q
		if word(d.get("shape"), "") == "face" or d.get("light") is Dictionary or (d.get("parts") is Array and played(d["parts"])):
			return true
		for law: Variant in (d["runs"] if d.get("runs") is Array else [d.get("runs")]):
			if law is Dictionary and String((law as Dictionary).get("law", "")) == "follow":
				return true
	return false


## How near two parts' boxes count as meeting, and how near a thing's foot a part rests on what the thing stands on (meters).
const ADRIFT_GAP := 0.002
## Where [method _mover_room] keeps how many moving links it left standing (no link's key is empty: each is `place#copy`).
const STILL_KEY := ""


## The parts of a thing built ([method build]) that stand adrift, in words for whoever designs it: a part, or some of its copies,
## whose box meets no other part's and rests on nothing under the thing. A box is a part's whole extent, so one adrift inside a
## hollow part is not told (a picture tells it); what is strewn, heaped or lies loose is where it is meant. Nothing of the tree.
static func adrift(built: Dictionary) -> PackedStringArray:
	var out := left_out_built(built)
	out.append_array(_adrift(built))
	return out


## What a build left out, in words: parts past [constant MAX_TRIANGLES], copies past [constant MAX_INSTANCES] and moving copies
## past [constant Rides.MAX_MOVERS]. Nothing is left out without being told.
static func left_out_built(built: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if int(built.get("over", 0)) > 0:
		out.append("LEFT OUT: %d part(s), past the %d triangles a thing may be built of - the last written go first; use fewer copies or simpler shapes."
			% [int(built["over"]), MAX_TRIANGLES])
	if int(built.get("cut", 0)) > 0:
		out.append("LEFT OUT: %d copies, past the %d copies a thing makes in all." % [int(built["cut"]), MAX_INSTANCES])
	if int(built.get("still", 0)) > 0:
		out.append("STANDS STILL: %d moving copies, past the %d a thing may move - the outermost move first (a group before the parts in it); give the move to a group of them instead (a row of leaflets, not each one)."
			% [int(built["still"]), Rides.MAX_MOVERS])
	return out


## What of [param raw] (a thing as written) the sanitizer drops: each shaped part past [constant MAX_PARTS], each group past
## [constant MAX_DEPTH] deep and each outline or path past [constant MAX_POINTS], named by its `name` or its place
## ("parts[3].parts[1]"), in words.
static func left_out(raw: Variant) -> PackedStringArray:
	var dropped := PackedStringArray()
	_left_out((raw as Dictionary).get("parts") if raw is Dictionary else null, "parts", 0, [MAX_PARTS], dropped)
	if dropped.is_empty():
		return dropped
	var shown := dropped.slice(0, 12)
	var more := "" if dropped.size() <= 12 else " and %d more" % (dropped.size() - 12)
	return PackedStringArray(["LEFT OUT: %s%s - past the %d shaped parts a thing may have, groups past %d deep, or the %d points an outline or path may have."
		% [", ".join(shown), more, MAX_PARTS, MAX_DEPTH, MAX_POINTS]])


static func _left_out(raw: Variant, at: String, depth: float, budget: Array, dropped: PackedStringArray) -> void:
	var list: Array = raw if raw is Array else []
	for i in list.size():
		if not (list[i] is Dictionary):
			continue
		var d: Dictionary = list[i]
		var where := str(d["name"]) if d.get("name") is String and not String(d["name"]).is_empty() else "%s[%d]" % [at, i]
		if d.get("parts") is Array:
			if depth >= MAX_DEPTH:
				dropped.append(where + " (too deep)")
			else:
				_left_out(d["parts"], "%s[%d].parts" % [at, i], deeper(d, depth), budget, dropped)
			continue
		if not SHAPES.has(word(d.get("shape"), "").strip_edges().to_lower()):
			continue
		if int(budget[0]) <= 0:
			dropped.append(where)
			continue
		budget[0] = int(budget[0]) - 1
		for k: String in ["points", "outline", "profile", "path"]:
			if d.get(k) is Array and (d[k] as Array).size() > MAX_POINTS:
				dropped.append("%s's %s past point %d (of %d)" % [where, k, MAX_POINTS, (d[k] as Array).size()])


static func _adrift(built: Dictionary) -> PackedStringArray:
	var groups: Array = []
	var low := INF
	for sd: Variant in built.get("solids", []):
		var xf: Transform3D = sd["xform"]
		var n: Variant = sd["holder"]
		while n is Node3D:
			xf = (n as Node3D).transform * xf
			n = (n as Node3D).get_parent()
		var box: AABB = xf * (sd["box"] as AABB)
		low = minf(low, box.position.y)
		if groups.is_empty() or not is_same((groups[-1] as Dictionary)["part"], sd["part"]):
			groups.append({"part": sd["part"], "boxes": []})
		((groups[-1] as Dictionary)["boxes"] as Array).append(box)
	var out := PackedStringArray()
	for gi in groups.size():
		var part: PropPart = (groups[gi] as Dictionary)["part"]
		if (part.work as Dictionary).has("loose") \
			or String((part.copies as Dictionary).get("kind", "")) in ["scatter", "heap"]:
			continue
		var boxes: Array = (groups[gi] as Dictionary)["boxes"]
		var apart := 0
		for b: Variant in boxes:
			var box := (b as AABB).grow(ADRIFT_GAP)
			var meets := box.position.y <= low + ADRIFT_GAP
			for gj in groups.size():
				if meets:
					break
				if gj != gi:
					for o: Variant in ((groups[gj] as Dictionary)["boxes"] as Array):
						if box.intersects(o):
							meets = true
							break
			if not meets:
				apart += 1
		if apart == 0:
			continue
		var nm := String((part.work as Dictionary).get("name", ""))
		var shape := part.shape if not part.shape.is_empty() else "part"
		var what := "\"%s\"" % nm if not nm.is_empty() else "a %s with no name" % shape
		out.append("%s touches no other part and stands on nothing" % what if boxes.size() == 1
			else "%s: %d of its %d copies touch no other part and stand on nothing" % [what, apart, boxes.size()])
	return out


## Whether any of [param parts] (as written), or any part in their groups, throws light of its own (a part's `light`).
static func has_light(parts: Array) -> bool:
	for q: Variant in parts:
		if q is Dictionary \
			and ((q as Dictionary).get("light") is Dictionary
			or (q as Dictionary).get("bulbs") is Dictionary
				and not (((q as Dictionary)["bulbs"] as Dictionary).get("light") is bool
					and not (q as Dictionary)["bulbs"]["light"])
			or ((q as Dictionary).get("parts") is Array and has_light(q["parts"]))):
			return true
	return false


## What thing [param thing] (as written or made safe) throws light by, {} where it throws none: `{burns}` - whether it is a
## flame's, whose flicker is tuned too ([method flames_written]), else a part's own light ([method has_light]). THE ONE ANSWER to
## what is listed as throwing light ([method PropSection.lit]), whichever section sets the thing down.
static func lights_of(thing: Dictionary) -> Dictionary:
	var burns := flames_written(thing) > 0
	return {"burns": burns} if burns or (thing.get("parts") is Array and has_light(thing["parts"])) else {}


## The flames a part or a thing [param p] asks for as written, every copy of it: a `wick`, or `wicks` (how many, or where each
## stands), on it or on any part in its groups.
static func flames_written(p: Dictionary) -> int:
	var n := 0
	if p.get("parts") is Array:
		for q: Variant in p["parts"]:
			if q is Dictionary:
				n += flames_written(q as Dictionary)
	elif p.get("wicks") is Array:
		n = (p["wicks"] as Array).size()
	elif p.get("wicks") is float or p.get("wicks") is int:
		n = int(p["wicks"])
	elif p.get("wick") == true:
		n = 1
	var c: Variant = p.get("copies", {})
	var count := 1
	if c is Dictionary:
		for kind: Variant in c:
			if (c as Dictionary)[kind] is Dictionary:
				count = maxi(1, int(((c as Dictionary)[kind] as Dictionary).get("count", 1)))
	return n * count


## Whether any of [param parts] (made safe), or any part in their groups, has a flame.
static func _burns(parts: Array) -> bool:
	for q: Variant in parts:
		if bool((q as Dictionary).get("wick", false)) \
			or ((q as Dictionary).get("parts") is Array and _burns((q as Dictionary)["parts"])):
			return true
	return false


## A loft's sections made safe, sorted along its path: each `{outline, points, size, sides, scale, turn, shift, at}`. A section
## names its own outline or takes the part's; a section written as a bare number is a size. One with no `at` is set between its
## neighbors, the first at 0 and the last at 1 when they have none.
static func _sections(p: Dictionary) -> Array:
	var base := _section(p, {"outline": "circle", "points": [], "size": Vector2(2.0, 2.0), "sides": 6})
	var out: Array = []
	for s: Variant in ((p["sections"] as Array).slice(0, MAX_SECTIONS) if p.get("sections") is Array else []):
		if s is Dictionary:
			out.append(_section(s as Dictionary, base))
		elif s is float or s is int:
			out.append(_section({"size": s}, base))
	if out.is_empty():
		base["at"] = 0.0
		return [base]
	var n := out.size()
	if float((out[0] as Dictionary)["at"]) < 0.0:
		out[0]["at"] = 0.0
	if n > 1 and float((out[n - 1] as Dictionary)["at"]) < 0.0:
		out[n - 1]["at"] = 1.0
	var i := 1
	while i < n:
		if float((out[i] as Dictionary)["at"]) >= 0.0:
			i += 1
			continue
		var j := i
		while float((out[j] as Dictionary)["at"]) < 0.0:
			j += 1
		var a := float((out[i - 1] as Dictionary)["at"])
		var b := float((out[j] as Dictionary)["at"])
		for k in range(i, j):
			out[k]["at"] = lerpf(a, b, float(k - i + 1) / float(j - i + 1))
		i = j
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["at"]) < float(y["at"]))
	return out


static func _section(d: Dictionary, base: Dictionary) -> Dictionary:
	var outline := word(d.get("outline"), base.get("outline", "circle")).strip_edges().to_lower()
	# ...an outline written as its points is those points
	var pts := _points2(d.get("points") if d.get("points") is Array else d.get("outline"), Vector2(-MAX_SIZE, -MAX_SIZE),
		Vector2(MAX_SIZE, MAX_SIZE))
	if pts.size() < 3:
		pts = [] if d.has("outline") else base.get("points", [])
	var size: Vector2 = base.get("size", Vector2(2.0, 2.0))
	if d.get("size") is float or d.get("size") is int:
		var s := _num(d["size"], 2.0, 0.0, MAX_SIZE)
		size = Vector2(s, s)
	else:
		var sz := _points2([d.get("size")], Vector2.ZERO, Vector2(MAX_SIZE, MAX_SIZE))
		if not sz.is_empty():
			size = sz[0]
	var shift := _points2([d.get("shift")], Vector2(-MAX_SIZE, -MAX_SIZE), Vector2(MAX_SIZE, MAX_SIZE))
	var at: Variant = d.get("at")
	return {"outline": outline if EXTRUDE_OUTLINES.has(outline) else "circle", "points": pts, "size": size,
		"sides": int(_num(d.get("sides"), float(base.get("sides", 6)), 3.0, 12.0)),
		"scale": _num(d.get("scale"), 1.0, 0.0, 10.0), "turn": _num(d.get("turn"), 0.0, -1080.0, 1080.0),
		"shift": shift[0] if not shift.is_empty() else Vector2.ZERO,
		"at": clampf(float(at), 0.0, 1.0) if (at is float or at is int) else -1.0}


## A part's warp made safe: only what it changes, each in range.
static func _sanitize_warp(w: Variant) -> Dictionary:
	if not (w is Dictionary):
		return {}
	var d: Dictionary = w
	var out := {}
	if d.get("scale") is float or d.get("scale") is int:
		var s := _num(d["scale"], 1.0, 0.1, 4.0)
		out["scale"] = Vector3(s, s, s)
	elif d.get("scale") is Array:
		out["scale"] = _vec3(d["scale"], Vector3.ONE, 4.0, 0.1)
	if out.get("scale", Vector3.ONE) == Vector3.ONE:
		out.erase("scale")
	for k: Variant in WARPS:
		var r: Vector2 = WARPS[k]
		var x := _num(d.get(k), 0.0, r.x, r.y)
		if x != 0.0:
			out[k] = x
	var lean := _points2([d.get("lean")], Vector2(-MAX_SIZE, -MAX_SIZE), Vector2(MAX_SIZE, MAX_SIZE))
	if not lean.is_empty() and lean[0] != Vector2.ZERO:
		out["lean"] = lean[0]
	if not out.has("bend"):
		out.erase("bend_to")
	# A SPOUT: its rim pulled out at one side into a pouring lip, the wall under it with it
	if d.get("spout") is Dictionary:
		var sd: Dictionary = d["spout"]
		var reach := _num(sd.get("out"), 0.6, 0.0, 6.0)
		if reach > 0.0:
			out["spout"] = {"toward": _num(sd.get("toward"), 90.0, -360.0, 360.0), "out": reach,
				"width": _num(sd.get("width"), 60.0, 15.0, 180.0), "depth": _num(sd.get("depth"), 1.2, 0.1, 12.0),
				"rise": _num(sd.get("rise"), 0.15, -3.0, 3.0)}
	return out


## A part's (or a group's) repeat: its `copies` - or a repeat written beside it ({"line": {...}} on the part itself), which is the
## same repeat.
static func _copies_of(p: Dictionary) -> Dictionary:
	var c := _sanitize_copies(p.get("copies"))
	if not c.is_empty():
		return c
	var loose := {}
	for kind: Variant in ["ring", "line", "along", "scatter", "heap"]:
		if p.get(kind) is Dictionary:
			loose[kind] = p[kind]
	# a mirror written beside the part, on anything but a sculpt, whose own `mirror` makes it one surface the same on both sides
	if String(p.get("shape", "")) != "sculpt" and (p.get("mirror") is Dictionary or p.get("mirror") == true):
		loose["mirror"] = p["mirror"]
	if loose.is_empty():
		return {}
	if p.has("jitter"):
		loose["jitter"] = p["jitter"]
	return _sanitize_copies(loose)


## How many flames [param part] lights: its wicks on every copy of it - a group's parts' on every
## copy of the group.
static func flames_of(part: Dictionary) -> int:
	var n := 0
	if part.get("parts") is Array:
		for q: Variant in part["parts"]:
			n += flames_of(q as Dictionary)
	elif part.get("wick") == true:
		n = maxi(int(part.get("wicks", 1)), 1)
	var c: Dictionary = part.get("copies", {})
	return n * (int(c.get("count", 1)) if not c.is_empty() else 1)


## [param part] standing unlit - a group with every part in it.
static func unlit(part: Dictionary) -> void:
	part["wick"] = false
	part["wicks"] = 0
	for q: Variant in (part.get("parts", []) if part.get("parts") is Array else []):
		unlit(q as Dictionary)


## The key of the material a part names: one under `materials`, one written inline (kept under a
## key of its own), or a bare kind; anything else is painted in the look's own colors.
static func _material_key(m: Variant, mats: Dictionary, pal: Array) -> String:
	if m is Dictionary:
		var key := "inline %d" % mats.size()
		mats[key] = sanitize_material(m, String(pal[mats.size() % pal.size()]))
		return key
	var name := String(m).strip_edges() if m is String else ""
	if mats.has(name) and not name.is_empty():
		return name
	if MATERIALS.has(name.to_lower()):
		var key := name.to_lower()
		if not mats.has(key):
			mats[key] = sanitize_material({"kind": key}, String(pal[mats.size() % pal.size()]))
		return key
	if not mats.has("painted"):
		mats["painted"] = sanitize_material({"kind": "painted"}, String(pal[0]))
	return "painted"


## An ornament made safe: one of [constant ORNAMENTS]; `own` with its `code` ([method Ornaments.check]); or the name of one kept
## in the library, drawn as its version used is ([method OrnamentLibrary.code_of]) - each `{kind: "own", code, name}` with the
## band and relief any ornament has. {} for none.
static func _sanitize_ornament(o: Variant) -> Dictionary:
	if not (o is Dictionary):
		return {}
	var d: Dictionary = o
	var written := word(d.get("kind"), "").strip_edges()
	var kind := written.to_lower()
	var out := {}
	if ORNAMENTS.has(kind):
		out["kind"] = kind
	elif kind == "own" and d.get("code") is String and Ornaments.check(String(d["code"])).is_empty():
		out = {"kind": "own", "code": String(d["code"]).strip_edges()}
	else:
		var kept := OrnamentLibrary.find(written, OrnamentLibrary.ORNAMENT)
		if kept.is_empty() or String(kept["code"]).is_empty():
			return {}
		out = {"kind": "own", "code": String(kept["code"]), "name": String(kept["name"])}
	out.merge({"count": _num(d.get("count"), 8.0, 1.0, 64.0),
		"depth": _num(d.get("depth"), 0.5, 0.0, 1.0), "from": _num(d.get("from"), 0.0, 0.0, 1.0),
		"to": _num(d.get("to"), 1.0, 0.0, 1.0)})
	if _is_color(d.get("color", "")):
		out["color"] = String(d["color"]).strip_edges()
	return out


static func _sanitize_copies(c: Variant) -> Dictionary:
	if not (c is Dictionary):
		return {}
	var d: Dictionary = c
	var jitter := _num(d.get("jitter"), 0.0, 0.0, 1.0)
	# a mirror: the part and its mirror image across the middle of what it is in, along x (left and right) or z (front and back)
	if d.get("mirror") is Dictionary or d.get("mirror") == true:
		var mk: Dictionary = d["mirror"] if d.get("mirror") is Dictionary else {}
		var axis := word(mk.get("axis"), "x").strip_edges().to_lower()
		return {"kind": "mirror", "count": 2, "jitter": 0.0, "axis": axis if axis in ["x", "z"] else "x"}
	for kind: Variant in ["ring", "line", "along", "scatter", "heap"]:
		if not (d.get(kind) is Dictionary):
			continue
		var k: Dictionary = d[kind]
		var out := {"kind": kind, "count": int(_num(k.get("count"), 3.0, 1.0, float(MAX_COPIES))),
			"jitter": _num(k.get("jitter"), jitter, 0.0, 1.0)}
		match kind:
			"ring":
				out["radius"] = _num(k.get("radius"), 3.0, 0.0, MAX_SIZE * 0.5)
				out["start"] = _num(k.get("start"), 0.0, -360.0, 360.0)
				out["arc"] = _num(k.get("arc"), 360.0, 10.0, 360.0)
				out["face"] = _flag(k.get("face"), true)
			"line":
				out["step"] = _vec3(k.get("step"), Vector3(2, 0, 0), MAX_SIZE)
			"along":
				var path := PackedVector3Array()
				for q: Variant in (k.get("points", []) as Array if k.get("points") is Array else []):
					if path.size() < ALONG_POINTS:
						path.append(_vec3(q, Vector3.ZERO, MAX_SIZE * 100.0))
				if path.size() < 2:
					return {}
				out["points"] = path
				out["closed"] = _flag(k.get("closed"))
				out["face"] = _flag(k.get("face"), true)
			"scatter", "heap":
				out["radius"] = _num(k.get("radius"), 4.0, 0.0, MAX_SIZE * 0.5)
		return out
	return {}


## [param v] as a word, where an agent wrote one: a string as it is, anything else (a list, a map, a number where a name goes)
## [param fallback] - never raised over, for what is made safe is whatever was written.
static func word(v: Variant, fallback: Variant = "") -> String:
	if v is String:
		return v
	if v is StringName:
		return String(v)
	return String(fallback) if fallback is String or fallback is StringName else ""


static func _num(v: Variant, fallback: float, lo: float, hi: float) -> float:
	var x := fallback
	if v is float or v is int:
		x = float(v)
	elif v is String and (v as String).is_valid_float():
		x = (v as String).to_float()
	if is_nan(x) or is_inf(x):
		x = fallback
	return clampf(x, lo, hi)


## A yes or no an agent wrote: itself when it is one, [param fallback] when it is anything else (a
## "yes" compared with true is an error, not false).
static func _flag(v: Variant, fallback := false) -> bool:
	return bool(v) if v is bool else fallback


static func _text(v: Variant, most: int) -> String:
	var s := (v as String) if v is String else ("" if v == null else str(v))
	return s.strip_edges().substr(0, most)


static func _is_color(v: Variant) -> bool:
	return v is String and Manuscript._rx("^#[0-9a-fA-F]{6}$").search((v as String).strip_edges()) != null


static func _color(v: Variant, fallback: String) -> String:
	if _is_color(v):
		return String(v).strip_edges()
	return fallback if _is_color(fallback) else "#808080"


static func _vec3(v: Variant, fallback: Vector3, lim: float, lo := -INF) -> Vector3:
	if not (v is Array) or (v as Array).size() < 3:
		return fallback
	var a: Array = v
	var out := Vector3(_num(a[0], fallback.x, -lim, lim), _num(a[1], fallback.y, -lim, lim), _num(a[2], fallback.z, -lim, lim))
	if lo > -INF:
		out = out.clamp(Vector3(lo, lo, lo), Vector3(lim, lim, lim))
	return out


static func _turn(v: Variant) -> Vector3:
	if v is float or v is int:
		return Vector3(0.0, clampf(float(v), -720.0, 720.0), 0.0)
	return _vec3(v, Vector3.ZERO, 720.0)


static func _points2(v: Variant, lo: Vector2, hi: Vector2) -> Array:
	var out: Array = []
	if not (v is Array):
		return out
	for q: Variant in (v as Array):
		if out.size() >= MAX_POINTS:
			break
		if q is Array and (q as Array).size() >= 2 and (q[0] is float or q[0] is int) and (q[1] is float or q[1] is int):
			out.append(Vector2(float(q[0]), float(q[1])).clamp(lo, hi))
	return out


## Each kept point's rounding, one for one with [method _points2] ([param dims] 2) or [method _points3] (3): the number an agent
## wrote after the point's coordinates - the radius its corner is rounded to, in centimeters, 0 a crisp corner - or -1 where it
## wrote none.
static func _rounds(v: Variant, dims: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if not (v is Array):
		return out
	for q: Variant in (v as Array):
		if out.size() >= MAX_POINTS:
			break
		if not (q is Array) or (q as Array).size() < dims:
			continue
		var a: Array = q
		if dims == 2 and not ((a[0] is float or a[0] is int) and (a[1] is float or a[1] is int)):
			continue
		out.append(clampf(float(a[dims]), 0.0, 20.0) if a.size() > dims and (a[dims] is float or a[dims] is int) else -1.0)
	return out


static func _points3(v: Variant, lim: float) -> Array:
	var out: Array = []
	if not (v is Array):
		return out
	for q: Variant in (v as Array):
		if out.size() >= MAX_POINTS:
			break
		if q is Array and (q as Array).size() >= 3:
			out.append(_vec3(q, Vector3.ZERO, lim))
	return out


# --- building -----------------------------------------------------------------------------

## How much of a draft reaches a flame lit at [param at] (a wick's top, world) on thing [param node]: all of it in the open;
## little in a chimney, a lantern or a hurricane glass - any of the thing's [param meshes] standing round the flame (its middle
## over the flame, seen from above, and wider than a wick) and rising past it, the less the higher it rises over the wick
## ([constant SHELTER]). A candelabra's stem stands beside its arms' flames, not round them, and a candle's own wax ends at its
## wick.
static func open_to_air(at: Vector3, node: Node3D, meshes: Array) -> float:
	var open := 1.0
	for m: Variant in meshes:
		if not (m is MeshInstance3D) or (m as MeshInstance3D).mesh == null:
			continue
		var xf := (m as MeshInstance3D).transform
		var up := (m as Node3D).get_parent()
		while up != null and up != node and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		var box: AABB = node.transform * xf * (m as MeshInstance3D).mesh.get_aabb()
		var half := minf(box.size.x, box.size.z) * 0.5
		var mid := box.get_center()
		if half < 0.008 or Vector2(mid.x - at.x, mid.z - at.z).length() > 0.35 * half or box.position.y > at.y:
			continue
		open = minf(open, clampf(1.0 - (box.end.y - at.y) / SHELTER.x, SHELTER.y, 1.0))
	return open


## A flame sheltered: walls round it this far over its wick (meters) keep off all of a draft they can, and that is all but this
## share of it - a chimney draws air of its own.
const SHELTER := Vector2(0.05, 0.1)


## A thing, built: `node` (its meshes, in meters: base on y = 0, centered over what it stands on, front toward +z), `size` (its
## bounds), `foot` (the convex outline of where it meets the cloth, up to [constant FOOT_H], x by z), `low` (its convex outline up
## to [constant LOW_H]: what a card on the cloth runs into), `outline` (its whole outline seen from above), `wicks` (where its
## flames are lit, in its node's own space: a node made larger carries them), `flames` (how tall each burns, in candle flames: a
## part's `flame`), `glows` (each wick's wax material, whose `flame` the table sets as the flame flickers), `meshes` (every
## MeshInstance3D in it), `movers` (what moves with the ride and the wind, [method _holder]), `sized` (how much it was made
## smaller), and what a scene plays ([PropRig]): `faces` (`{name, node, xform, part, sheet, words}` - a face's node stands at its
## middle, facing +z, its size in its `size` meta) and `lights` (`{name, node, energy}`). [param materials] are the sanitized
## materials; [param seed] varies drips, scatter, lumps and the patterns' noise. [param keep]: built where it was written, neither
## moved to stand on the origin nor made smaller - a strand draped across the table is laid in the table's own space ([method
## LayoutPlacer._drape]).
static func build(thing: Dictionary, materials: Dictionary, seed: int, keep := false, merge := false) -> Dictionary:
	var inner := Node3D.new()
	var all := PackedVector3Array()
	var wicks: Array = []
	var flames: Array = []     # how tall each wick's flame burns, in candle flames ([constant FLAME_CM])
	var glows: Array = []
	var meshes: Array = []
	# Every part, its groups opened: its geometry and every place it stands - its groups' repeats and its own together - and no
	# more of them in all than a thing may make (...a part of a material that gives - a sponge's foam - cut finely across its
	# faces, so it can bend where it is pressed)
	var gives := {}
	for nm: Variant in materials:
		if String((materials[nm] as Dictionary).get("kind", "")) == "sponge":
			gives[String(nm)] = true
	var leaves := _assemble(PropPart.list(thing.get("parts", [])), seed, [], gives)
	var budget := MAX_INSTANCES
	var tris_left := MAX_TRIANGLES
	var over := 0
	var cut := 0
	for leaf: Dictionary in leaves:
		var xs: Array = leaf["xforms"]
		cut += maxi(xs.size() - maxi(budget, 0), 0)
		leaf["xforms"] = xs.slice(0, maxi(budget, 0))
		leaf["chains"] = (leaf.get("chains", []) as Array).slice(0, maxi(budget, 0))
		budget -= xs.size()
		# ...and no more triangles than a thing may be built of: a part past them is left out whole
		var each := 0
		for e: Variant in leaf["geos"]:
			each += ((e as Dictionary)["geo"] as Tris).v.size() / 3
		var cost := each * (leaf["xforms"] as Array).size()
		if cost > tris_left:
			leaf["xforms"] = []
			leaf["chains"] = []
			over += 1
		else:
			tris_left -= cost
	# What moves ([Rides]): a node of its own for each moving copy, inside whatever moves it in turn, at rest where it was built
	# ([method _holder])
	var movers: Array = []
	var mover_at := {}
	var room := _mover_room(leaves)
	# What works ([Motions]): a node of its own for each working copy, made where its chain says
	var works: Array = []
	# What is solid, and what is poured ([WorkPhysics]): every copy of every part where it is in the node it hangs in - its own
	# box as built, and its meshes - and every grains part, which has no geometry of its own
	var solids: Array = []
	var grains: Array = []
	var skins: Array = []
	# What a scene plays ([PropRig]): each face where it shows something, and each light, built dark
	var faces: Array = []
	var lights: Array = []
	var rank := -1           # each part with geometry in turn, for how far its faces are pushed out ([constant NUDGE])
	var surfaces := _surfaces(leaves)
	# The thing's own WARPS ([Deforms]): worked on all that holds still in it as one shape, measured on the whole of it
	var warps := Deforms.sanitize(thing.get("warps"))
	var warp_frames: Array = []
	var warp_span := Vector2.ZERO
	if not warps.is_empty():
		var pts := _placed_points(leaves)
		warp_frames = Deforms.frames(pts, warps)
		if not pts.is_empty():
			warp_span = Vector2(INF, -INF)
			for q in pts:
				warp_span = Vector2(minf(warp_span.x, q.y), maxf(warp_span.y, q.y))
	for leaf: Dictionary in leaves:
		var part: PropPart = leaf["part"]
		var geos: Array = leaf["geos"]
		var xforms: Array = leaf["xforms"]
		var salt: Variant = leaf["salt"]
		if xforms.is_empty():
			continue
		rank += 1
		# (a face lying on a curved surface is bent round it, its words with it)
		var sheet: SheetWrap = _wrapped(part, xforms[0], leaves) if String(part.shape) == "face" else null
		if sheet != null:
			geos = [{"geo": _face(part, sheet)}]
		if leaf.has("grains"):
			var gch: Array = leaf["chains"]
			for ci in xforms.size():
				grains.append({"part": part, "xform": xforms[ci],
					"holder": _holder(gch[ci] if ci < gch.size() else [], inner, movers, mover_at, seed, works, room)})
			continue
		var own_box := AABB()
		for gi in geos.size():
			var gb := _bounds_of((geos[gi] as Dictionary)["geo"])
			own_box = gb if gi == 0 else own_box.merge(gb)
		if not part.cloth.is_empty():
			HungCloth.hold(geos, part.cloth)
		var held_meshes := {}     # holder -> its meshes of this part
		# A flame for every wick on the top of a candle that is not turned (a turned one's are set where its pool is, in [method
		# _lathe])
		var g0: Tris = (geos[0] as Dictionary)["geo"]
		if part.wick and g0.wicks.is_empty():
			for sp: Variant in _wick_spots(part, _top_radius(g0)):
				g0.wicks.append(Vector3(g0.top.x + (sp as Vector2).x, g0.top.y, g0.top.z + (sp as Vector2).y))
		# A list of materials is taken by the copies in turn: a mesh for each material's copies
		var names: Array = part.materials
		if names.is_empty():
			names = [part.material if not part.material.is_empty() else "painted"]
		for gi in geos.size():
			var g: Tris = (geos[gi] as Dictionary)["geo"]
			if g.v.is_empty():
				continue
			var fixed := String((geos[gi] as Dictionary).get("material", ""))
			var takers := {}
			var chains: Array = leaf["chains"]
			for ci in xforms.size():
				var nm := fixed if not fixed.is_empty() else String(names[ci % names.size()])
				var holder := _holder(chains[ci] if ci < chains.size() else [], inner, movers, mover_at, seed, works, room)
				var tk := "%s|%d" % [nm, holder.get_instance_id()]
				if not takers.has(tk):
					takers[tk] = {"name": nm, "holder": holder, "ids": []}
				((takers[tk] as Dictionary)["ids"] as Array).append(ci)
			for tk: Variant in takers:
				var nm := String((takers[tk] as Dictionary)["name"])
				var ids: Array = (takers[tk] as Dictionary)["ids"]
				var mine: Array = []
				for ci: Variant in ids:
					mine.append(xforms[ci])
				# (a part's faces pushed out a hair more than the parts before it: two parts' faces in one plane - trim meeting at
				# a corner - never fight for the depth buffer; hairs stay as they are, and a face that shows a picture is pushed
				# out past them all, below)
				var push := 0.0 if String(part.shape) == "tuft" else NUDGE * float(rank * Tris.NUDGE_COPIES + 1)
				var merged := g.placed(mine, ids, push, NUDGE)
				if not warp_frames.is_empty() and (takers[tk] as Dictionary)["holder"] == inner:
					merged = _thing_warped(merged, warps, warp_frames, warp_span)
				var m: Dictionary = materials.get(nm, sanitize_material({}, "#808080"))
				var mi := MeshInstance3D.new()
				mi.mesh = merged.mesh()
				# what it is: its part's shape and the material it is of, for a scene to ask (a rod is thin; a phone's body is
				# tinted)
				mi.set_meta("shape", String(part.shape))
				mi.set_meta("material", nm)
				# ...and, one alone, where its part stands in it - the part's own frame, which a tight box round it is square to
				if mine.size() == 1:
					mi.set_meta("xform", mine[0])
				# a face is one panel whose node stands where it is - its frame a scene shows a picture in ([PropRig]): its first
				# copy alone, the others that hang in the same node drawn beside it ([method _other_panes])
				if String(part.shape) == "face":
					# (pushed out past every other part, so it is never covered by what it is set on)
					mi.mesh = g.placed([Transform3D.IDENTITY], [0], NUDGE * float(MAX_PARTS * Tris.NUDGE_COPIES + 2)).mesh()
					mi.transform = mine[0]
					mi.set_meta("size", (part.size as Vector2) * 0.01)
				var hid := ((takers[tk] as Dictionary)["holder"] as Node3D).get_instance_id()
				if not held_meshes.has(hid):
					held_meshes[hid] = []
				(held_meshes[hid] as Array).append(mi)
				var mat := material(face_glass(m) if String(part.shape) == "face" else m, part.ornament,
					g.girth, g.height,
					hash([seed, salt, gi, nm]), _solid(part), not String(part.shape) in ["lathe", "extrude"],
						see_through(m) and _pane(g))
				# built as it starts: its own light (a face's, or a glow it starts with), which the work or a rig moves on from
				var starts: Dictionary = (part.work as Dictionary).get("start", {}) \
					if (part.work as Dictionary).get("start") is Dictionary else {}
				if starts.has("glow") or part.shape == "face":
					mat.set_shader_parameter("glow", float(starts.get("glow", part.lit)))
				if String(part.shape) == "crown":
					mat.set_shader_parameter("leafy", true)
				if not part.cloth.is_empty():
					HungCloth.told(mat, part.cloth, own_box, mine[0])
					# (what streams is as wide as it reaches any way round where it is held)
					for at: Transform3D in mine if String(part.cloth["held"]) == "side" else []:
						var reach := (own_box.end.x - g.hold.x) * at.basis.get_scale().x
						for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
							all.append(at * g.hold + way * reach)
				# (a piece that glows of its own: a string of lights' bulbs, [method _bulbs] - each with its light inside it, so
				# casting no shadow)
				if (geos[gi] as Dictionary).has("lit"):
					mat.set_shader_parameter("glow", float((geos[gi] as Dictionary)["lit"]))
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				# a part's copies each glow their own way (prop.gdshader `apart`)
				if xforms.size() > 1:
					mat.set_shader_parameter("apart", 1.0)
				# A brush's hairs bend about their root, along their length ([Bristles]): where it is in the mesh's own space
				if String(part.shape) == "tuft":
					var txf: Transform3D = mine[0]
					var up_v := txf.basis * Vector3.UP
					var tuft := {"kind": part.kind, "mm": part.width * 10.0,
						"len": float(part.length) * 0.01 * up_v.length(), "root": txf * Vector3.ZERO,
							"axis": up_v.normalized(),
						# (the way a flat one is wide: its hairs are laid across its own x)
						"across": (txf.basis * Vector3.RIGHT).normalized()}
					mat.set_shader_parameter("bristle_root", tuft["root"])
					mat.set_shader_parameter("bristle_axis", tuft["axis"])
					mat.set_shader_parameter("bristle_len", tuft["len"])
					mat.set_meta("tuft", tuft)
				mi.material_override = mat
				if not part.fur.is_empty():
					_fur(mi, merged, part.fur)
				if see_through(m):
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				# plain: a fixed part with no work, skin, face, light, glow, flame or ornament, of a material that holds still
				# ([method _merge_plain])
				if merge and _plain(part, m, (takers[tk] as Dictionary)["holder"] == inner):
					mi.set_meta("plain", merged)
				((takers[tk] as Dictionary)["holder"] as Node3D).add_child(mi)
				meshes.append(mi)
				if String(part.shape) == "face" and mine.size() > 1:
					var others := _other_panes(mi, g, mine, ids)
					((takers[tk] as Dictionary)["holder"] as Node3D).add_child(others)
					meshes.append(others)
					(held_meshes[hid] as Array).append(others)
				all.append_array(merged.v)
				if gi == 0 and part.wick:
					for xf: Variant in mine:
						for w in g.wicks:
							wicks.append((xf as Transform3D) * w)
							var tall := float(part.flame) if part.flame != null else FLAME_CM
							flames.append(tall / FLAME_CM * (xf as Transform3D).basis.get_scale().y)
							glows.append(mat)
		# A surface to paint ([WorkPaint]): its first copy, where it stands in the node it hangs in, and its own extent
		if part.skin and not held_meshes.is_empty():
			var sch0: Array = leaf["chains"]
			var sh := _holder(sch0[0] if not sch0.is_empty() else [], inner, movers, mover_at, seed, works, room)
			skins.append({"part": String((part.work as Dictionary).get("name", "")), "holder": sh,
				"meshes": held_meshes.get(sh.get_instance_id(), []), "xform": xforms[0], "box": own_box,
					"shape": String(part.shape),
				"outline": FaceForm.outline_path(part.size) if String(part.shape) == "mask" else ""})
		# A face ([method _face]): its first copy's mesh, found by its part's name, where the face stands in it, and its words
		var work_name := String((part.work as Dictionary).get("name", ""))
		var ch0: Array = leaf["chains"]
		var first := _holder(ch0[0] if not ch0.is_empty() else [], inner, movers, mover_at, seed, works, room)
		if String(part.shape) == "face" and not (held_meshes.get(first.get_instance_id(), []) as Array).is_empty():
			var fmi: MeshInstance3D = (held_meshes[first.get_instance_id()] as Array)[0]
			var rec := {"name": work_name, "node": fmi, "xform": Transform3D.IDENTITY, "part": part, "sheet": sheet,
				"lettering": _lettering(part, names, surfaces)}
			# (one told a hand is for words, and stands ready for them)
			if not part.text.is_empty() or not part.foil.is_empty() or not part.hand.is_empty():
				var label := face_words(part, Transform3D.IDENTITY, materials, hash([seed, work_name, "foil"]), sheet)
				fmi.add_child(label)
				rec["words"] = label
				bare_lettering(rec)
			faces.append(rec)
		# ...and its light, at its first copy: dark until a rig lights it
		if not part.light.is_empty():
			var ln := _light_node(part.light, xforms[0])
			# a screen lights as the broad pane it is: never a point's sharp glint on what is glossy
			if String(part.shape) == "face":
				ln.light_specular = FACE_GLINT
			first.add_child(ln)
			lights.append({"name": work_name, "node": ln, "energy": float((part.light as Dictionary)["strength"])})
		# ...and a string of lights' lights along it ([method _bulbs]), each in the color of the bulbs round it
		for e: Variant in geos:
			for at: Variant in (e as Dictionary).get("lights", []):
				var bl: Dictionary = ((part.bulbs as Dictionary)["light"] as Dictionary).duplicate()
				if String(bl["color"]).is_empty():
					var bm: Dictionary = materials.get(String((at as Array)[1]), {})
					bl["color"] = String(bm.get("color", "#fff2dc"))
				bl["at"] = ((at as Array)[0] as Vector3) * 100.0
				var bn := _light_node(bl, xforms[0])
				first.add_child(bn)
				lights.append({"name": work_name, "node": bn, "energy": float(bl["strength"])})
		var sch: Array = leaf["chains"]
		for ci in xforms.size():
			var holder := _holder(sch[ci] if ci < sch.size() else [], inner, movers, mover_at, seed, works, room)
			solids.append({"part": part, "xform": xforms[ci], "holder": holder, "box": own_box,
				"meshes": held_meshes.get(holder.get_instance_id(), [])})
	var root := Node3D.new()
	root.add_child(inner)
	if all.is_empty():
		return {"node": root, "size": AABB(), "foot": PackedVector2Array(), "low": PackedVector2Array(),
			"outline": PackedVector2Array(),
			"wicks": [], "flames": [], "glows": [], "meshes": [], "movers": [], "works": works, "solids": solids,
				"grains": grains,
				"inner": inner, "skins": skins,
			"faces": faces, "lights": lights, "triangles": 0, "over": over, "cut": cut}
	var box := AABB(all[0], Vector3.ZERO)
	for p in all:
		box = box.expand(p)
	_rest_free(inner, meshes, works, box.position.y)
	# Too big is scaled down whole: a thing past a room's height is a mistake in units
	var k := minf(1.0, MAX_SIZE * 0.01 / maxf(box.size.x, maxf(box.size.y, box.size.z))) if not keep else 1.0
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) if not keep else Vector3.ZERO
	inner.scale = Vector3(k, k, k)
	inner.position = shift * k
	var placed := PackedVector3Array()
	for p in all:
		placed.append((p + shift) * k)
	for i in wicks.size():
		wicks[i] = ((wicks[i] as Vector3) + shift) * k
		flames[i] = float(flames[i]) * k
	var size := AABB((box.position + shift) * k, box.size * k)
	if merge and wicks.is_empty():
		_merge_plain(meshes, solids)
	return {"node": root, "size": size, "foot": _foot(placed, FOOT_H), "low": _foot(placed, LOW_H), "outline": _hull(placed, INF),
		"wicks": wicks, "flames": flames, "glows": glows, "meshes": meshes, "movers": movers, "works": works, "sized": k,
			"solids": solids, "grains": grains,
		"inner": inner, "skins": skins, "faces": faces, "lights": lights, "triangles": MAX_TRIANGLES - tris_left, "over": over,
		"cut": cut, "still": int(room.get(STILL_KEY, 0))}


## Whether [param part] (of material [param m], hanging in the thing's own node when [param fixed]) may share a mesh with others
## of its material ([method _merge_plain]): fixed, with no work, skin, face, tuft, light, glow, flame or ornament, of a material
## that is not seen through and holds still (no liquid that fills, no foam that gives). Its copies come with it: what tells them
## apart is a glow's, and it has none.
static func _plain(part: PropPart, m: Dictionary, fixed: bool) -> bool:
	if not fixed or not part.work.is_empty() or part.skin or not part.light.is_empty() or part.shape == "face" or part.wick \
			or not part.fur.is_empty() or not part.bulbs.is_empty() or not part.cloth.is_empty():
		return false
	if String(part.shape) in ["face", "tuft", "grains"] or not (part.ornament as Dictionary).is_empty():
		return false
	return not see_through(m) and not String(m.get("kind", "")) in ["liquid", "sponge"]


## Fur as written, bounded ([constant FUR]): a field left out takes [constant FUR_DEFAULTS]'s.
static func _sanitize_fur(d: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in FUR:
		out[k] = _num(d.get(k), float(FUR_DEFAULTS[k]), (FUR[k] as Vector2).x, (FUR[k] as Vector2).y)
	out["color"] = _color(d.get("color", ""), "#2a2622")
	out["tip"] = _color(d.get("tip", ""), "#b8aea2")
	return out


## Mesh [param mi]'s fur, rooted over its triangles [param g] (as placed in [param mi]'s space, meters as the thing is built): its
## strands ([method FurStrands.made]) a child of it, over its own material, which is the undercoat. They hang in a one-instance
## MultiMesh, so what reads every MeshInstance3D's triangles never meets the placeholder strip. Marked `fur` for its rig; they
## cast no shadow (the part under them casts its own).
static func _fur(mi: MeshInstance3D, g: Tris, f: Dictionary) -> void:
	var shader := load(FUR_SHADER) as Shader
	var made := FurStrands.made(g.v, g.n, f)
	if shader == null or made.is_empty():
		return
	# where it parts: the top of the part, middle of its width (in its mesh's own space)
	var box := mi.mesh.get_aabb()
	var crown := Vector3(box.get_center().x, box.end.y, box.get_center().z)
	var sm := ShaderMaterial.new()
	sm.shader = shader
	sm.set_shader_parameter("roots", made["texture"])
	sm.set_shader_parameter("row", FurStrands.ROW)
	sm.set_shader_parameter("segments", FurStrands.SEGMENTS)
	sm.set_shader_parameter("width", float(made["width"]))
	sm.set_shader_parameter("fur_len", float(f.get("length", 1.8)) * 0.01)
	sm.set_shader_parameter("curl", float(f.get("curl", 0.3)))
	sm.set_shader_parameter("droop", float(f.get("droop", 0.25)))
	sm.set_shader_parameter("root_color", Color(String(f.get("color", "#2a2622"))))
	sm.set_shader_parameter("tip_color", Color(String(f.get("tip", "#b8aea2"))))
	sm.set_shader_parameter("crown", crown)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = made["mesh"]
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var hair := MultiMeshInstance3D.new()
	hair.name = "Fur"
	hair.multimesh = mm
	hair.material_override = sm
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hair.set_meta("fur", true)
	mi.add_child(hair)


## The plain meshes of a thing ([method _plain], each holding its placed geometry as `plain` until now) of one material made one
## mesh: what a thing costs to draw is then its materials, never how many parts it is written in. The first keeps its material
## (its noise seeded as that part's); the rest go, and [param meshes] and every solid's list ([param solids]) name the one left in
## their place. A table asks for it ([method build] `merge`); a scene that reads a part's own mesh (a cable's tube, a part's
## frame) does not.
static func _merge_plain(meshes: Array, solids: Array) -> void:
	var by := {}
	for mi: Variant in meshes:
		var mesh := mi as MeshInstance3D
		if mesh == null or not mesh.has_meta("plain") or mesh.mesh == null or mesh.mesh.get_surface_count() != 1:
			continue
		var key := String(mesh.get_meta("material", ""))
		if not by.has(key):
			by[key] = []
		(by[key] as Array).append(mesh)
	var into := {}
	for key: Variant in by:
		var group: Array = by[key]
		if group.size() < 2:
			continue
		var keep: MeshInstance3D = group[0]
		var joined := Tris.new()
		for i in group.size():
			joined.append((group[i] as MeshInstance3D).get_meta("plain") as Tris)
			if i > 0:
				into[group[i]] = keep
		keep.mesh = joined.mesh()
		keep.remove_meta("xform")
		keep.set_meta("shape", "merged")
	for mi: Variant in meshes:
		(mi as Node).remove_meta("plain")
	if into.is_empty():
		return
	for gone: Variant in into:
		(gone as Node).get_parent().remove_child(gone)
		(gone as Node).queue_free()
	var kept: Array = meshes.filter(func(x: Variant) -> bool: return not into.has(x))
	meshes.clear()
	meshes.append_array(kept)
	for sd: Variant in solids:
		var list: Array = (sd as Dictionary).get("meshes", [])
		var named: Array = []
		for x: Variant in list:
			var y: Variant = into.get(x, x)
			if not named.has(y):
				named.append(y)
		(sd as Dictionary)["meshes"] = named


## Light [param l] ([method _sanitize_light]) at a part standing at [param xf] (meters, in the node it hangs in): dark until a rig
## lights it ([PropRig]), so a host that plays none - a table, a prop's picture on its card - never shows it.
static func _light_node(l: Dictionary, xf: Transform3D) -> Light3D:
	var light: Light3D
	if String(l["kind"]) == "spot":
		var sp := SpotLight3D.new()
		sp.spot_range = float(l["reach"]) * 0.01
		sp.spot_angle = float(l["angle"])
		sp.spot_angle_attenuation = float(l["falloff"])
		light = sp
	else:
		var om := OmniLight3D.new()
		om.omni_range = float(l["reach"]) * 0.01
		om.omni_attenuation = float(l["falloff"])
		# (a bulb's shadow drawn in two halves, not a cube's six faces: a fifth less of the frame for a hundred of them)
		if bool(l.get("halves", false)):
			om.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		light = om
	light.name = "light"
	var aim := (xf.basis * (l["aim"] as Vector3)).normalized()
	var up := Vector3.UP if absf(aim.dot(Vector3.UP)) < 0.98 else Vector3.BACK
	# (set by its basis: a node off the tree has no global transform to look_at from)
	light.transform = Transform3D(Basis.looking_at(aim, up), xf * ((l["at"] as Vector3) * 0.01))
	light.light_color = Color.html(String(l["color"]))
	light.light_energy = float(l["strength"])
	# never in the haze: a scene's volumetric fog is worked out on a coarse grid, and a light inside a thing the camera comes
	# close to paints that grid's squares over what it looks at, shimmering as the fog's samples move
	light.light_volumetric_fog_energy = 0.0
	if bool(l["shadows"]):
		light.shadow_enabled = true
		light.shadow_bias = 0.02
		light.shadow_normal_bias = 1.0
		light.shadow_opacity = float(l.get("shade", 1.0))
		if float(l["soft"]) > 0.0:
			light.shadow_blur = ShadowFilter.blur(float(l["soft"]))
	light.visible = false
	return light


## The copies [param mine] ([param ids]) of face [param g] after the first, whose panel is [param first]: one mesh, as the first
## is but in a material of its own, so what a scene shows on the first is on that alone. A thing has so many nodes of its own
## ([constant Motions.MAX_WORKS]); the copies past them hang in one, and are drawn all the same.
static func _other_panes(first: MeshInstance3D, g: Tris, mine: Array, ids: Array) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = g.placed(mine.slice(1), ids.slice(1), NUDGE * float(MAX_PARTS * Tris.NUDGE_COPIES + 2), NUDGE).mesh()
	for k: String in ["shape", "material"]:
		out.set_meta(k, first.get_meta(k))
	out.material_override = first.material_override.duplicate() as Material
	out.cast_shadow = first.cast_shadow
	return out


## The node a copy hangs in, for its [param chain] of movers ([method _assemble], outermost first): each a node of its own under
## the one before it (the first under [param inner]), made once - at rest it is where the copy was built, and the table turns it
## about its pivot as the ride and the wind move it ([method RidePart.tick]). Listed in [param movers] as `{node, move,
## pivot and contact (the thing's space, meters, before it is sized), reach, salt, parent}` ([param at]: key to place). Past
## [constant Rides.MAX_MOVERS] a thing's copies stand as built, in the last that moves; [param room] ([method _mover_room]), where
## given, names the links that move, and one it leaves out stands in what moves it.
static func _holder(chain: Array, inner: Node3D, movers: Array, at: Dictionary, seed: int, works: Array = [],
		room := {}) -> Node3D:
	var node := inner
	var parent := -1
	for m: Variant in chain:
		var key := String((m as Dictionary)["key"])
		# A working link ([method _worker]): a node of its own, listed in [param works] as `{node, work}` - kept in [param at] as
		# -2 less its place, so a mover's own places stay what they were
		if (m as Dictionary).has("work"):
			if not at.has(key):
				if works.size() >= Motions.MAX_WORKS:
					continue
				var wn := Node3D.new()
				wn.name = "works %d" % works.size()
				node.add_child(wn)
				at[key] = -2 - works.size()
				works.append({"node": wn, "work": (m as Dictionary)["work"]})
			node = (works[-2 - int(at[key])] as Dictionary)["node"]
			continue
		if not room.is_empty() and not room.has(key):
			continue
		if not at.has(key):
			if movers.size() >= Rides.MAX_MOVERS:
				break
			var n := Node3D.new()
			n.name = "moves %d" % movers.size()
			node.add_child(n)
			at[key] = movers.size()
			movers.append({"node": n, "move": (m as Dictionary)["move"], "pivot": (m as Dictionary)["pivot"],
				"reach": (m as Dictionary)["reach"], "contact": (m as Dictionary)["contact"], "salt": hash([seed, key]),
					"parent": parent})
		parent = int(at[key])
		node = (movers[parent] as Dictionary)["node"]
	return node


## The links of [param leaves]' mover chains that move, OUTERMOST FIRST: every link at the first depth of any chain, then
## every one at the second, and so on until [constant Rides.MAX_MOVERS] - so each frond sways before any leaflet on one
## trembles. `{key: true}`, and under [constant STILL_KEY] how many were left standing ([method left_out_built]).
static func _mover_room(leaves: Array) -> Dictionary:
	var by_depth: Array[PackedStringArray] = []
	var seen := {}
	for leaf: Dictionary in leaves:
		if (leaf["xforms"] as Array).is_empty():
			continue
		for chain: Variant in leaf.get("chains", []):
			var d := 0
			for m: Variant in chain:
				if (m as Dictionary).has("work"):
					continue
				var key := String((m as Dictionary)["key"])
				if not seen.has(key):
					seen[key] = true
					while by_depth.size() <= d:
						by_depth.append(PackedStringArray())
					by_depth[d].append(key)
				d += 1
	var out := {}
	var left := 0
	for keys in by_depth:
		for key in keys:
			if out.size() < Rides.MAX_MOVERS:
				out[key] = true
			else:
				left += 1
	if left > 0:
		out[STILL_KEY] = left
	return out


## A thing's parts, groups opened: `[{part, geos, xforms, salt}]` - each shaped part with its geometry and every place it stands
## in the thing (its own repeats inside its groups', a group's copies sized - for a scatter or a heap - and jittered about their
## middles by everything in it). A heap is laid last, into whatever the other parts make of a vessel round it. [param path] is
## where these parts sit among the groups; `salt` is a part's place (the same for a part in no group).
static func _assemble(parts: Array[PropPart], seed: int, path: Array, gives := {}) -> Array:
	var out: Array = []
	var heaps: Array = []    # [place in out, rng]: laid last, into whatever they lie in ([method _walls])
	var own: Array = []      # this list's own shaped parts, whose moves are reckoned once all are laid
	for pi in parts.size():
		var part: PropPart = parts[pi]
		var here: Variant = pi if path.is_empty() else path + [pi]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed, here, "part"])
		if part.is_group():
			var inner := _assemble(part.parts, seed, path + [pi], gives)
			if inner.is_empty():
				continue
			var sized: Array = []
			var copies: Dictionary = part.copies
			if String(copies.get("kind", "")) in ["scatter", "heap"] or float(copies.get("jitter", 0.0)) > 0.0:
				for leaf: Variant in inner:
					for e: Variant in leaf["geos"]:
						sized.append({"geo": ((e as Dictionary)["geo"] as Tris).placed(leaf["xforms"])})
			var outer := _placements(part, rng, sized)
			# A moving group: each of its copies moves as one, held where its move says in the group's space
			var held := _held(part.move, inner)
			# A working group ([Motions]): each copy one node the work moves, its points where the group's `at` is
			var gwork: Dictionary = part.work
			var gbox := _leaves_box(inner) if not gwork.is_empty() else AABB()
			for leaf: Variant in inner:
				var xs: Array = []
				var cs: Array = []
				for oi in outer.size():
					var o: Transform3D = outer[oi]
					for xi in (leaf["xforms"] as Array).size():
						xs.append(o * (leaf["xforms"][xi] as Transform3D))
						var chain: Array = [] if gwork.is_empty() else [_worker(gwork, o * gbox,
							o * (outer[0] as Transform3D).affine_inverse(), "w%s#%d" % [str(here), oi])]
						if not held.is_empty():
							chain.append(_mover(held, here, oi, o))
						for m: Variant in (leaf["chains"][xi] as Array):
							var c := (m as Dictionary).duplicate()
							c["key"] = "%s/%d" % [String(c["key"]), oi]
							if c.has("work"):
								c["work"] = _moved_work(c["work"], o)
								chain.append(c)
								continue
							c["pivot"] = o * (c["pivot"] as Vector3)
							var moved := PackedVector3Array()
							for q in (c["contact"] as PackedVector3Array):
								moved.append(o * q)
							c["contact"] = moved
							chain.append(c)
						cs.append(chain)
				leaf["xforms"] = xs
				leaf["chains"] = cs
				out.append(leaf)
			continue
		# Grains are laid by the physics into whatever holds them ([WorkPhysics]): no geometry of their own, only where they are
		if String(part.shape) == "grains":
			own.append(out.size())
			out.append({"part": part, "geos": [], "xforms": _placements(part, rng, []), "salt": here, "grains": true})
			continue
		var shaped := part
		if gives.has(part.material):
			shaped = part.copy()
			shaped.gives = true
		var geos := _geometry(shaped, rng)
		if geos.is_empty():
			continue
		own.append(out.size())
		if String((part.copies as Dictionary).get("kind", "")) in ["heap", "scatter"]:
			heaps.append([out.size(), rng])
			out.append({"part": part, "geos": geos, "xforms": [], "salt": here})
			continue
		out.append({"part": part, "geos": geos, "xforms": _placements(part, rng, geos), "salt": here})
	# a thing's heaps settle together, one pile ([constant HEAP_MOST])
	var settled := {"mids": PackedVector3Array(), "wide": PackedFloat32Array(), "high": PackedFloat32Array()}
	for h: Variant in heaps:
		var leaf: Dictionary = out[h[0]]
		var at: Vector3 = (leaf["part"] as PropPart).at
		if String(((leaf["part"] as PropPart).copies as Dictionary)["kind"]) == "scatter":
			leaf["xforms"] = _placements(leaf["part"], h[1], leaf["geos"], _walls(out, h[0], at * 0.01),
				_blocks(out, at.y * 0.01))
		else:
			leaf["xforms"] = _placements(leaf["part"], h[1], leaf["geos"], _walls(out, h[0], at * 0.01), [], settled)
	# A moving part: each of its copies moves on its own, held where its move says in its own space - and a working one
	# ([Motions]) is a node of its own outside that, its points where its `at` is, each copy's moved as the copy is from the first
	for li: Variant in own:
		var leaf: Dictionary = out[li]
		var held := _held((leaf["part"] as PropPart).move, [{"geos": leaf["geos"], "xforms": [Transform3D.IDENTITY]}])
		var wk: Dictionary = (leaf["part"] as PropPart).work
		var xs: Array = leaf["xforms"]
		var cs: Array = []
		for xi in xs.size():
			var chain: Array = []
			if not wk.is_empty() and leaf.has("grains"):
				var at: Vector3 = (xs[xi] as Transform3D).origin
				chain.append(_worker(wk, AABB(at - Vector3.ONE * 0.005, Vector3.ONE * 0.01), Transform3D.IDENTITY, "w%s#%d"
					% [str(leaf["salt"]), xi]))
			elif not wk.is_empty():
				var link := _worker(wk, _leaves_box([{"geos": leaf["geos"], "xforms": [xs[xi]]}]),
					(xs[xi] as Transform3D) * (xs[0] as Transform3D).affine_inverse(), "w%s#%d" % [str(leaf["salt"]), xi])
				if String((leaf["part"] as PropPart).shape) == "sheet":
					(link["work"] as Dictionary)["sheet"] = sheet_top(leaf["part"], xs[xi])
				chain.append(link)
			if not held.is_empty():
				chain.append(_mover(held, leaf["salt"], xi, xs[xi]))
			cs.append(chain)
		leaf["chains"] = cs
	return out


## A free part rests on what is under it: each part with a free joint, drawn with air between it and the rest of its thing, is
## lowered until it first touches it - or the table's top, [param ground] - never raised, never into anything: every point of its
## own surface ([method _rest_looks]) looked at straight down onto what of the rest of its thing is under it, the least gap taken
## (a part's free parts are looked at themselves, after it, and go down with it). Only what it is drawn over is asked, in [param
## inner]'s space, before the thing is scaled; the physics takes the part where it then lies, and lays one drawn in something out
## of it ([method WorkPhysics.lay_loose]).
static func _rest_free(inner: Node3D, meshes: Array, works: Array, ground: float) -> void:
	var free: Array = works.filter(func(wd: Dictionary) -> bool:
		return String(((wd["work"] as Dictionary).get("joint", {}) as Dictionary).get("kind", "")) == "free")
	if free.is_empty():
		return
	# (each mesh of the thing once: its rays' mesh, where it stands in [param inner]'s space and the box it fills there)
	var all: Array = []
	for m: Variant in meshes:
		var mi := m as MeshInstance3D
		if mi != null and mi.mesh != null:
			var x := _in_space(mi, inner)
			all.append({"mi": mi, "x": x, "back": x.affine_inverse(), "tm": Work._ray_mesh(MeshFaces.of(mi.mesh)), "box": x
				* mi.mesh.get_aabb()})
	for wd: Variant in free:
		var wn: Node3D = (wd as Dictionary)["node"]
		var inner_free: Array = []
		for od: Variant in free:
			if od != wd and wn.is_ancestor_of((od as Dictionary)["node"]):
				inner_free.append((od as Dictionary)["node"])
		var drop := INF
		for o: Dictionary in all:
			var mi: MeshInstance3D = o["mi"]
			if not wn.is_ancestor_of(mi) or inner_free.any(func(n: Node3D) -> bool: return n.is_ancestor_of(mi)):
				continue
			if not o.has("looks"):
				o["looks"] = _rest_looks(mi.mesh)
			for q in (o["looks"] as PackedVector3Array):
				var p: Vector3 = (o["x"] as Transform3D) * q
				var gap := p.y - ground
				for u: Variant in all:
					var ub: AABB = u["box"]
					if p.x < ub.position.x or p.x > ub.end.x or p.z < ub.position.z or p.z > ub.end.z or ub.position.y > p.y \
							or wn.is_ancestor_of(u["mi"]):
						continue
					# ...from a little over it: a ray begun on the face it rests on misses that face
					var back: Transform3D = u["back"]
					var hit := Work._ray(u["tm"], back * (p + Vector3.UP * REST_ABOVE), (back.basis * Vector3.DOWN).normalized())
					if not hit.is_empty():
						gap = minf(gap, p.y - ((u["x"] as Transform3D) * (hit["position"] as Vector3)).y)
				drop = minf(drop, gap)
		if drop > REST_LEAST and drop < INF:
			var parent := wn.get_parent() as Node3D
			wn.position += (_in_space(parent, inner).basis.inverse() if parent != inner else Basis()) * (Vector3.DOWN * drop)
			# ...and what it carries down with it is where it now is, for the parts in it looked at after it
			var down := Transform3D(Basis.IDENTITY, Vector3.DOWN * drop)
			for o: Variant in all:
				if wn.is_ancestor_of(o["mi"]):
					o["x"] = down * (o["x"] as Transform3D)
					o["back"] = (o["x"] as Transform3D).affine_inverse()
					o["box"] = down * (o["box"] as AABB)


## The points of mesh [param mesh] a part is lowered by ([method _rest_free]): each of its corners once - the lowest
## [constant REST_LOOKS] where it has more, and as many again spread over the rest.
static func _rest_looks(mesh: Mesh) -> PackedVector3Array:
	var seen := {}
	var pts := PackedVector3Array()
	for q in MeshFaces.of(mesh):
		var key := Vector3i((q * 100000.0).round())
		if not seen.has(key):
			seen[key] = true
			pts.append(q)
	if pts.size() <= REST_LOOKS * 2:
		return pts
	var by_y := Array(pts)
	by_y.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var out := PackedVector3Array()
	for k in REST_LOOKS:
		out.append(by_y[k])
	var every := maxi((by_y.size() - REST_LOOKS) / REST_LOOKS, 1)
	for k in range(REST_LOOKS, by_y.size(), every):
		out.append(by_y[k])
	return out


## How many of a mesh's lowest corners [method _rest_free] looks down from at most (as many again spread over the rest), the least
## gap worth closing, and how far over each corner its ray begins (meters).
const REST_LOOKS := 600
const REST_LEAST := 0.0005
const REST_ABOVE := 0.002


## Node [param n]'s transform in [param top]'s space (one of its ancestors), composed by hand - a thing is built away from the
## tree.
static func _in_space(n: Node3D, top: Node3D) -> Transform3D:
	var x := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != top:
		if at is Node3D:
			x = (at as Node3D).transform * x
		at = at.get_parent()
	return x


## One copy's work ([Motions]), as a link in its chain ([method _holder]): `{key, work}` - its work as written with what the table
## works it from, in its parent's space (meters): `box`, `middle`, `base` (the middle of its foot, which a fill or a grow keeps),
## the joint's `pivot` and `axis`, and its `points` - [param box] where this copy is, [param d] this copy's move from the first
## (where what was written is).
static func _worker(work: Dictionary, box: AABB, d: Transform3D, key: String) -> Dictionary:
	var w := work.duplicate(true)
	var mid := box.get_center()
	w["box"] = box
	w["middle"] = mid
	w["base"] = Vector3(mid.x, box.position.y, mid.z)
	if w.get("joint") is Dictionary:
		var j: Dictionary = w["joint"]
		j["pivot"] = d * ((j["at"] as Vector3) * 0.01) if j.has("at") else mid
		j["axis"] = (d.basis * (j.get("axis", Vector3.UP) as Vector3)).normalized()
	var pts := {}
	for k: Variant in (w.get("points", {}) as Dictionary):
		pts[k] = d * (((w["points"] as Dictionary)[k] as Vector3) * 0.01)
	w["points"] = pts
	return {"key": key, "work": w}


## A copy's work ([method _worker]) moved with the group copy it is in, by [param o].
static func _moved_work(work: Dictionary, o: Transform3D) -> Dictionary:
	var w := work.duplicate(true)
	w["box"] = o * (w["box"] as AABB)
	w["middle"] = o * (w["middle"] as Vector3)
	w["base"] = o * (w["base"] as Vector3)
	if w.get("joint") is Dictionary:
		(w["joint"] as Dictionary)["pivot"] = o * ((w["joint"] as Dictionary)["pivot"] as Vector3)
		(w["joint"] as Dictionary)["axis"] = (o.basis * ((w["joint"] as Dictionary)["axis"] as Vector3)).normalized()
	var pts := {}
	for k: Variant in (w["points"] as Dictionary):
		pts[k] = o * ((w["points"] as Dictionary)[k] as Vector3)
	w["points"] = pts
	return w


## Where a moving part or group is held, in its own space (meters), from its `move` ([param move], made safe; `{}` moves nothing)
## and [param leaves] (`[{geos, xforms}]`), what it is there: where its move says (`at`), or as its kind holds it ([constant
## Rides.MOVES] `hold` - the middle of its foot, of its top, or its middle). `{move, pivot, reach, contact}`: how far it reaches
## from where it is held - a stalk's height over it, a pendulum's length to its middle, a liquid's radius, a rock's foot - which
## sets how it rings ([method Rides.responder]); and for a rock, the points it rests on (what it tips about - [method _contact]).
static func _held(move: Dictionary, leaves: Array) -> Dictionary:
	if move.is_empty():
		return {}
	var box := _leaves_box(leaves)
	if box.size == Vector3.ZERO:
		return {}
	var c := box.get_center()
	var pivot := Vector3(c.x, box.position.y, c.z)
	match String((Rides.MOVES[String(move["kind"])] as Dictionary)["hold"]):
		"top":
			pivot = Vector3(c.x, box.end.y, c.z)
		"middle":
			pivot = c
	if move.get("at") is Vector3:
		pivot = (move["at"] as Vector3) * 0.01
	var wide := maxf(box.size.x, box.size.z) * 0.5
	var reach := 0.01
	match String(move["kind"]):
		"sway", "tremble":
			reach = box.end.y - pivot.y
		"swing":
			reach = pivot.distance_to(c)
		"slosh", "needle":
			reach = wide
		"rock":
			reach = minf(box.size.x, box.size.z) * 0.5 * 0.8
	return {"move": move, "pivot": pivot, "reach": maxf(reach, 0.005),
		"contact": _contact(leaves, box.position.y) if String(move["kind"]) == "rock" else PackedVector3Array()}


## What a thing rests on: the corners of the outline, seen from above, of its points within a couple of millimeters of its lowest
## - a block's whole base, a pebble's small patch. Tipped toward a side, it turns about the point of this furthest that way
## ([method RidePart.tick]), never about its middle (a block would sink through the cloth).
static func _contact(leaves: Array, low: float) -> PackedVector3Array:
	var pts := PackedVector2Array()
	for leaf: Variant in leaves:
		for e: Variant in (leaf as Dictionary)["geos"]:
			for x: Variant in (leaf as Dictionary)["xforms"]:
				for q in ((e as Dictionary)["geo"] as Tris).v:
					var w := (x as Transform3D) * q
					if w.y < low + 0.002:
						pts.append(Vector2(w.x, w.z))
	var out := PackedVector3Array()
	for c in (Geometry2D.convex_hull(pts) if pts.size() >= 3 else pts):
		out.append(Vector3(c.x, low, c.y))
	return out


## One copy's mover ([method _held]'s [param held] at its place [param xf], the [param i]th copy of the part
## at [param here]): `{key, move, pivot and contact (where [param xf] puts them), reach}`.
static func _mover(held: Dictionary, here: Variant, i: int, xf: Transform3D) -> Dictionary:
	var contact := PackedVector3Array()
	for c in (held["contact"] as PackedVector3Array):
		contact.append(xf * c)
	return {"key": "%s#%d" % [str(here), i], "move": held["move"], "pivot": xf * (held["pivot"] as Vector3),
		"reach": held["reach"],
		"contact": contact}


## What [param leaves] cover (`[{geos, xforms}]`), each geometry's box at each of its places.
static func _leaves_box(leaves: Array) -> AABB:
	var box := AABB()
	var any := false
	for leaf: Variant in leaves:
		for e: Variant in (leaf as Dictionary)["geos"]:
			var g: Tris = (e as Dictionary)["geo"]
			if g.v.is_empty():
				continue
			var gb := AABB(g.v[0], Vector3.ZERO)
			for q in g.v:
				gb = gb.expand(q)
			for x: Variant in (leaf as Dictionary)["xforms"]:
				var xb := (x as Transform3D) * gb
				box = xb if not any else box.merge(xb)
				any = true
	return box


## What a strewn part must not lie on: the outline, seen from above, of every standing part among [param leaves] (everything but
## the strewn ones) that rises above the floor at [param floor_y], one convex hull per copy - a tablet's slab, a pedestal.
static func _blocks(leaves: Array, floor_y: float) -> Array:
	var out: Array = []
	for leaf: Variant in leaves:
		if String(((leaf["part"] as PropPart).copies as Dictionary).get("kind", "")) in ["scatter", "heap"]:
			continue
		for x: Variant in leaf["xforms"]:
			var pts := PackedVector2Array()
			for e: Variant in leaf["geos"]:
				for q in ((e as Dictionary)["geo"] as Tris).v:
					var w: Vector3 = (x as Transform3D) * q
					if w.y > floor_y + 0.002:
						pts.append(Vector2(w.x, w.z))
			if pts.size() >= 3:
				var hull := Geometry2D.convex_hull(pts)
				if hull.size() >= 4:
					out.append(hull)
	return out


## Whether a disc of [param r] at [param p] meets any of [param blocks] ([method _blocks]).
static func _blocked(p: Vector2, r: float, blocks: Array) -> bool:
	for poly: PackedVector2Array in blocks:
		if Geo.has_point(poly, p):
			return true
		for i in poly.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])) < r + 0.001:
				return true
	return false


## Where a candle's wicks stand on a top of radius [param R] (meters), from its middle: each where
## it was placed (kept on the top), or so many set round it - one in the middle, two to six on a
## ring half way out (more a little further).
static func _wick_spots(p: PropPart, R: float) -> Array:
	var out: Array = []
	var spots: Array = p.wick_spots
	if not spots.is_empty():
		for sp: Variant in spots:
			var v := (sp as Vector2) * 0.01
			if v.length() > R * 0.85:
				v = v.normalized() * R * 0.85
			out.append(v)
		return out
	var n := maxi(p.wicks, 1)
	if n == 1:
		return [Vector2.ZERO]
	var r := R * (0.5 if n <= 3 else 0.62)
	for i in n:
		var a := -PI * 0.5 + TAU * float(i) / float(n)
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


## How far a part's top reaches from its middle (meters): what of it lies within a millimeter of its
## highest point.
static func _top_radius(g: Tris) -> float:
	var r := 0.0
	for q in g.v:
		if q.y >= g.top.y - 0.001:
			r = maxf(r, Vector2(q.x - g.top.x, q.z - g.top.z).length())
	return maxf(r, 0.004)


## Whether glass [param m] is DEEP - its color dark enough that little is seen through it (prop_glass's own measure, by how dark
## the color is): drawn so its near wall hides what is behind it, its own far wall too ([method _glass_deep]).
static func deep_glass(m: Dictionary) -> bool:
	if not see_through(m) or not _is_color(m.get("color", "")):
		return false
	var c := Color.html(String(m["color"]))
	return 1.0 - (c.r * 0.299 + c.g * 0.587 + c.b * 0.114) >= DEEP_GLASS


## Hollow glass that writes depth: a deep glass's near wall, nearly opaque, hides its own far wall and what stands inside it -
## where clear glass may not (a flame inside a jar would be hidden). The glass shader with that one change, made once.
static func _glass_deep() -> Shader:
	if _deep_shader == null:
		var sh := Shader.new()
		sh.code = _GLASS.code.replace("depth_draw_opaque", "depth_draw_always")
		_deep_shader = sh
	return _deep_shader


## Whether a material is drawn see-through: glass, and crystal clear enough to see through.
static func see_through(m: Dictionary) -> bool:
	var kind := String(m.get("kind", ""))
	return kind == "glass" or (kind in ["crystal", "liquid"] and float(m.get("clarity", 0.5)) >= CLEAR)


## Whether a part is SOLID rather than a vessel: a ball, a crystal, a rod - or a turned part whose
## profile never goes back down (a hollow one climbs its outside and comes down its inside).
static func _solid(part: PropPart) -> bool:
	if String(part.shape) in ["extrude", "tube", "loft"]:
		return float(part.wall) <= 0.0
	if String(part.shape) != "lathe":
		return String(part.shape) in ["ball", "point", "cluster", "geode", "ring", "coil", "scroll", "solid"]
	var prof: Array = part.profile
	var top := -INF
	for q: Variant in prof:
		top = maxf(top, (q as Vector2).y)
		if (q as Vector2).y < top - 0.5:
			return false
	return true


## Whether a part is a pane: flat faces with next to nothing between them, [constant PANE_FLAT] of its surface square (within
## [constant PANE_SQUARE]) to its thinnest way. Parallel faces turn no line of sight, so a pane bends nothing ([param pane] of
## [method material]). Read off the normals the shader would bend by, never the part's thickness: a domed reading glass is as thin
## as a flat magnifying glass, and does bend.
static func _pane(g: Tris) -> bool:
	if g.v.is_empty() or g.n.size() != g.v.size():
		return false
	var way := Vector3.ZERO
	way[_bounds_of(g).get_shortest_axis_index()] = 1.0
	var square := 0.0
	var whole := 0.0
	for i in range(0, g.v.size() - 2, 3):
		var size := (g.v[i + 1] - g.v[i]).cross(g.v[i + 2] - g.v[i]).length()
		whole += size
		if absf(g.n[i].dot(way)) >= PANE_SQUARE and absf(g.n[i + 1].dot(way)) >= PANE_SQUARE and absf(g.n[i + 2].dot(way)) \
			>= PANE_SQUARE:
			square += size
	return whole > 0.0 and square >= PANE_FLAT * whole


## How far a surface drawn with [param mat] heaves the form under it, and how large its features are: `Vector2` (m), none ZERO.
static func heave_of(mat: ShaderMaterial) -> Vector2:
	var tex: Variant = mat.get_shader_parameter("tex")
	for row: Dictionary in TEXTURES.values() if tex != null and int(tex) > 0 else []:
		if int(row["code"]) == int(tex) and row.has("heaves"):
			var size := float(mat.get_shader_parameter("tex_size")) * 0.01
			return Vector2(size * float(row["heaves"]) * float(mat.get_shader_parameter("tex_depth")), size)
	return Vector2.ZERO


## A face's material [param m] as it is drawn with nothing handed to it: a see-through one is DARK GLASS - opaque and glossy in
## its own color, so what is behind the panel (the wall a window is laid on, a screen's own body) never shows through it, and a
## shadow falls on it as on near-black glass, all but unseen; any other as it is.
static func face_glass(m: Dictionary) -> Dictionary:
	if not see_through(m):
		return m
	# (drawn as a glossy solid: glass that cannot be seen through is drawn frosted, and pale)
	var c := Color.html(String(m.get("color", "#101418")))
	var out := m.duplicate()
	out["kind"] = "plastic"
	out["clarity"] = 0.0
	out["polish"] = maxf(float(m.get("polish", 0.95)), 0.95)
	out["color"] = "#" + c.darkened(0.35).to_html(false)
	return out


## The material for one part: the named material's look with this part's ornament, laid out for its own girth and height (so a
## motif keeps its shape on a tall vase and a squat bowl alike). A see-through material is glass for a vessel - a flame inside it
## shows - and a lens for a solid thing, which bends what is behind it unless it is a [param pane].
static func material(m: Dictionary, orn: Variant, girth: float, height: float, salt: int, solid := false, round_solid := true,
	pane := false) -> ShaderMaterial:
	var kind := String(m.get("kind", "painted"))
	var mat := ShaderMaterial.new()
	# Clear crystal is seen through: an opaque shader would make a crystal ball a pearl
	var clear := see_through(m)
	mat.shader = (_LENS if solid else (_glass_deep() if deep_glass(m) else _GLASS)) if clear else _SHADER
	# what is seen through solid (a lens: the spirit in a lamp, a crystal ball) is drawn before any hollow glass, whatever the
	# angle: it writes its depth, so what stands behind it stays hidden, and a vessel's glass round it blends over it - drawn in
	# whichever order the distances gave, the lamp's etched band came and went as it turned
	if clear and solid:
		mat.render_priority = LENS_FIRST
	# `kind` is what the work and the physics know a material by (a liquid it rinses, pours and drinks from): a clear liquid keeps
	# it, drawn through a lens or not
	if not clear or kind == "liquid":
		mat.set_shader_parameter("kind", int((MATERIALS.get(kind, MATERIALS["painted"]) as Dictionary)["code"]))
	mat.set_shader_parameter("color", Color.html(String(m.get("color", "#808080"))))
	mat.set_shader_parameter("color2", Color.html(String(m.get("color2", "#404040"))))
	for k: Variant in ["polish", "wear", "pattern", "clarity", "grain"]:
		mat.set_shader_parameter(k, float(m.get(k, 0.5)))
	if clear and solid:
		mat.set_shader_parameter("bend_y", 1.0 if round_solid else 0.0)
		# a liquid bends what is behind it far less than a ball of glass or crystal does (water's index is lower, and it stands in
		# a vessel's thin wall): bent as hard, its flat floor seen from below shifts what it rests on past its edge, and opens a
		# gap in it
		mat.set_shader_parameter("bend", 0.0 if pane else (LIQUID_BEND if kind == "liquid" else 1.0))
	mat.set_shader_parameter("seed", float(salt & 0xFFF) / 64.0)
	mat.set_shader_parameter("dims", Vector2(maxf(girth, 0.5), maxf(height, 0.5)))
	var play := String(m.get("play", ""))
	mat.set_shader_parameter("play", int((PLAYS[play] as Dictionary)["code"]) if PLAYS.has(play) else 0)
	mat.set_shader_parameter("rings", 1.0 if m.get("rings") == true else 0.0)
	# its surface: a texture worked all over it ([constant TEXTURES], or its own code) and how unevenly it is polished
	var tex := String(m.get("texture", ""))
	var tex_code := String(m.get("texture_code", ""))
	var row: Dictionary = TEXTURES.get(tex, {})
	if not row.is_empty() or not tex_code.is_empty():
		var size := float(m.get("texture_size", row.get("size", TEX_OWN_SIZE)))
		var depth := float(m.get("bumps", 0.5))
		mat.set_shader_parameter("tex", int(row["code"]) if not row.is_empty() else TEX_OWN)
		mat.set_shader_parameter("tex_depth", depth)
		mat.set_shader_parameter("tex_size", size)
		mat.set_shader_parameter("tex_relief", depth * size * 0.01 * float(row.get("deep", TEX_OWN_DEEP)))
	mat.set_shader_parameter("mottle", float(m.get("mottle", 0.0)))
	mat.set_shader_parameter("weather", float(m.get("weather", 0.0)))
	mat.set_shader_parameter("crumble", float(m.get("crumble", 0.0)))
	if m.has("odd_stones"):
		var odd: Array = m["odd_stones"]
		mat.set_shader_parameter("odd_share", float(m["odd_share"]))
		mat.set_shader_parameter("odd_a", Color.html(String(odd[0])))
		mat.set_shader_parameter("odd_b", Color.html(String(odd[-1])))
	var o: Dictionary = orn if orn is Dictionary else {}
	var own := not o.is_empty() and String(o["kind"]) == "own"
	# an ornament or a texture of its own is drawn by a variant of the shader, its body written in ([Ornaments])
	if own or (row.is_empty() and not tex_code.is_empty()):
		mat.shader = Ornaments.shader_for(mat.shader, String(o.get("code", "")) if own else "", tex_code if row.is_empty()
			else "")
	if not o.is_empty():
		mat.set_shader_parameter("orn", ORN_OWN if own else int((ORNAMENTS[String(o["kind"])] as Dictionary)["code"]))
		mat.set_shader_parameter("orn_count", float(o.get("count", 8.0)))
		mat.set_shader_parameter("orn_depth", float(o.get("depth", 0.5)))
		mat.set_shader_parameter("orn_zone", Vector2(float(o.get("from", 0.0)), float(o.get("to", 1.0))))
		if o.has("color"):
			mat.set_shader_parameter("orn_color", Color.html(String(o["color"])))
			mat.set_shader_parameter("orn_paint", 1.0)
	return mat


## Where each copy of a part goes, in the thing's space: the part turned about its own origin,
## then laid out as its copies ask, then moved to its `at`. [param geos] are the part's geometry
## ([method _geometry]), which strewn copies need the size of.
static func _placements(part: PropPart, rng: RandomNumberGenerator, geos: Array, walls := {}, blocks := [],
	settled := {}) -> Array:
	var turn: Vector3 = part.turn
	var own := Transform3D(Basis.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), deg_to_rad(turn.z))), Vector3.ZERO)
	if not is_equal_approx(part.scale, 1.0):
		own.basis = own.basis.scaled(Vector3.ONE * float(part.scale))
	var at: Vector3 = (part.at as Vector3) * 0.01
	var c: Dictionary = part.copies
	var out: Array = []
	if c.is_empty():
		return [Transform3D(Basis(), at) * own]
	var n := int(c["count"])
	var jit := float(c.get("jitter", 0.0))
	if String(c["kind"]) == "mirror":
		var flip := Vector3(-1.0, 1.0, 1.0) if String(c.get("axis", "x")) == "x" else Vector3(1.0, 1.0, -1.0)
		var placed := Transform3D(Basis(), at) * own
		return [placed, Transform3D(Basis.from_scale(flip), Vector3.ZERO) * placed]
	if String(c["kind"]) in ["scatter", "heap"]:
		return _strewn(String(c["kind"]) == "heap", n, jit, float(c["radius"]) * 0.01, own, at, _bounds(geos, own), rng, walls,
			blocks, settled)
	# A copy's jitter turns it about its own middle: about the part's origin, a rod drawn away from it would swing across the
	# thing, and a row of them splay like legs
	var pivot := _pivot(geos, own)
	for i in n:
		var xf := Transform3D.IDENTITY
		match String(c["kind"]):
			"ring":
				# round the whole circle evenly, or along an arc from one end to the other
				var arc := float(c.get("arc", 360.0))
				var a := deg_to_rad(float(c.get("start", 0.0))
					+ (arc * float(i) / float(n) if arc >= 359.9 else arc * float(i) / float(maxi(n - 1, 1))))
				var r := float(c["radius"]) * 0.01
				xf = Transform3D(Basis(Vector3.UP, -a) if bool(c.get("face", true)) else Basis(), Vector3(cos(a), 0.0, sin(a))
					* r)
			"line":
				xf = Transform3D(Basis(), (c["step"] as Vector3) * 0.01 * float(i))
			"along":
				xf = _along(c, i, n)
		if jit > 0.0:
			var s := 1.0 + rng.randf_range(-0.15, 0.15) * jit
			var turn_by := Basis(Vector3.UP, rng.randf_range(-0.45, 0.45) * jit).scaled(Vector3(s, s, s))
			xf = xf * Transform3D(Basis(), pivot) * Transform3D(turn_by, Vector3.ZERO) * Transform3D(Basis(), -pivot)
		out.append(Transform3D(Basis(), at) * xf * own)
	return out


# Copy [param i] of [param n] spaced evenly along the path of copies [param c] (`points`, centimeters from the part's `at`; round
# again to its first where `closed`): set where it falls and, where it `face`s, turned to look along the path there.
static func _along(c: Dictionary, i: int, n: int) -> Transform3D:
	var path: PackedVector3Array = (c["points"] as PackedVector3Array).duplicate()
	var closed := bool(c.get("closed", false))
	if closed:
		path.append(path[0])
	var total := 0.0
	for j in path.size() - 1:
		total += path[j].distance_to(path[j + 1])
	var want := total * float(i) / float(n if closed else maxi(n - 1, 1))
	var at := path[path.size() - 1]
	var dir := path[path.size() - 1] - path[path.size() - 2]
	for j in path.size() - 1:
		var seg := path[j].distance_to(path[j + 1])
		if want <= seg or j == path.size() - 2:
			at = path[j].lerp(path[j + 1], clampf(want / maxf(seg, 1e-6), 0.0, 1.0))
			dir = path[j + 1] - path[j]
			break
		want -= seg
	var basis := Basis()
	if bool(c.get("face", true)) and dir.length_squared() > 1e-8 and absf(dir.normalized().dot(Vector3.UP)) < 0.999:
		basis = Basis.looking_at(dir.normalized(), Vector3.UP)
	return Transform3D(basis, at * 0.01)


## The middle of a part's base, turned by [param own] as each copy is: halfway across what it
## covers seen from above, at its lowest. The origin when there is no geometry to measure.
static func _pivot(geos: Array, own: Transform3D) -> Vector3:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for e: Variant in geos:
		for q in ((e as Dictionary)["geo"] as Tris).v:
			var w := own.basis * q
			lo = Vector3(minf(lo.x, w.x), minf(lo.y, w.y), minf(lo.z, w.z))
			hi = Vector3(maxf(hi.x, w.x), maxf(hi.y, w.y), maxf(hi.z, w.z))
	if lo.x > hi.x:
		return Vector3.ZERO
	return Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)


## Strewn copies. Scattered ones never touch: each takes a spot in the circle clear of the rest, and a handful too crowded for it
## spreads wider on the open cloth - but never past the wall of what it lies in ([param walls]: a dish, a jar's water), where one
## that finds no room is left out. Heaped ones settle as a dropped handful does ([method _heaped]): on the floor while there is
## room, then in the pockets of the heap, a little tipped where they lie on others - so the floor fills before the heap rises.
static func _strewn(heap: bool, n: int, jit: float, radius: float, own: Transform3D, at: Vector3, bounds: Dictionary,
		rng: RandomNumberGenerator, walls := {}, blocks := [], settled := {}) -> Array:
	var reach := float(bounds["reach"])
	var girth := float(bounds["girth"])
	var low := float(bounds["low"])
	var tall := float(bounds["high"]) - low
	var laid: Array = []     # [where (x, z), reach]
	var mids := PackedVector3Array()   # a heap's lumps: middles, half-widths, half heights
	var wide_of := PackedFloat32Array()
	var high_of := PackedFloat32Array()
	var out: Array = []
	var flat := heap and girth >= tall * 0.5 * FLAT
	# THE THING'S OTHER HEAPS, settled already: this one comes to rest on them as on its own lumps, never through them - three
	# heaps of seeds in one dish are one pile - and lays no more than the thing's heaps have left between them ([constant
	# HEAP_MOST])
	var pre := 0
	if heap and not settled.is_empty():
		var sm: PackedVector3Array = settled["mids"]
		for k in sm.size():
			mids.append(sm[k] - at)
			wide_of.append((settled["wide"] as PackedFloat32Array)[k])
			high_of.append((settled["high"] as PackedFloat32Array)[k])
		pre = mids.size()
		n = mini(n, maxi(0, HEAP_MOST - pre))
	for i in n:
		var s := 1.0 + rng.randf_range(-0.15, 0.15) * jit
		var r := reach * s
		var hh := tall * s * 0.5
		var spot := Vector2.ZERO
		var mid := hh
		if heap:
			var rest: Variant = (_stacked(girth * s, hh, radius, mids, wide_of, high_of, walls, rng) if flat
			else _heaped(girth * s, hh, radius, mids, wide_of, high_of, walls, rng))
			if rest == null:
				continue
			var p: Vector3 = rest
			mids.append(p)
			wide_of.append(girth * s)
			high_of.append(hh)
			spot = Vector2(p.x, p.z)
			mid = p.y
		else:
			var inside := INF if walls.is_empty() else float(walls["radius"]) - r
			if inside <= 0.0:
				continue
			var wide := minf(radius, inside)
			var found := false
			for k in 240:
				if k > 0 and k % 24 == 0:
					wide = minf(wide * 1.15 + r * 0.3, inside)
				var q := Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf())
				var clear := true
				for e: Variant in laid:
					if q.distance_to(e[0]) < r + float(e[1]) + 0.001:
						clear = false
						break
				# Never through a standing part of the same thing
				if clear and not blocks.is_empty() and _blocked(Vector2(at.x, at.z) + q, r, blocks):
					clear = false
				spot = q
				if clear:
					found = true
					break
			if not found \
				and (not walls.is_empty() or (not blocks.is_empty() and _blocked(Vector2(at.x, at.z) + spot, r, blocks))):
				continue
		laid.append([spot, r])
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		# a flat lump (a coin) lies flat: a tipped disc's rim swings through its neighbors
		if mid > hh * 1.2 and not flat:
			b = Basis(Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized(),
				rng.randf_range(0.1, 0.35)) * b
		# turned and tipped about its own middle, so a tipped lump stays in the pocket it was laid in
		out.append(Transform3D(Basis(), at) * Transform3D(b, Vector3(spot.x, mid, spot.y))
			* Transform3D(Basis(), Vector3(0.0, -(low + tall * 0.5), 0.0)) * own)
	if heap and not settled.is_empty():
		var sm: PackedVector3Array = settled["mids"]
		var sw: PackedFloat32Array = settled["wide"]
		var sh: PackedFloat32Array = settled["high"]
		for k in range(pre, mids.size()):
			sm.append(mids[k] + at)
			sw.append(wide_of[k])
			sh.append(high_of[k])
		settled["mids"] = sm
		settled["wide"] = sw
		settled["high"] = sh
	return out


## Where a heaped lump comes to rest - its middle - [param a] wide and [param b] high (half sizes, meters) among the lumps already
## down ([param mids], [param wide_of], [param high_of]): on the floor where it is dropped while there is room there; then in a
## pocket of the heap ([method _pockets]) - or against the wall of the vessel it lies in ([param walls], see [method _walls]);
## then on the floor further out, as a handful spills wider, but never through a vessel's wall. Null when a vessel has no room
## left for it. Never on top of one round lump: a pebble balanced on another rolls off it.
static func _heaped(a: float, b: float, radius: float, mids: PackedVector3Array, wide_of: PackedFloat32Array,
		high_of: PackedFloat32Array, walls: Dictionary, rng: RandomNumberGenerator) -> Variant:
	# how far out its middle may lie, below the rim of what holds it
	var inside := INF if walls.is_empty() else float(walls["radius"]) - a
	var rim := INF if walls.is_empty() else float(walls["top"])
	if inside <= 0.0:
		return null
	var drop := minf(radius, inside)
	for k in 48:
		var q := Vector2.from_angle(rng.randf() * TAU) * drop * sqrt(rng.randf())
		if _free(Vector3(q.x, b, q.y), a, b, mids, wide_of, high_of):
			return Vector3(q.x, b, q.y)
	var rests: Array = []
	for rest: Vector3 in _pockets(a, b, mids, wide_of, high_of, rng):
		# below the rim, inside the wall; above it, it may lean out over the rim
		if rest.y - b >= rim or Vector2(rest.x, rest.z).length() <= inside:
			rests.append(rest)
	if not walls.is_empty():
		rests.append_array(_wall_pockets(a, b, inside, rim, mids, wide_of, high_of))
	if not rests.is_empty():
		# it drops into one of the LOW places, not always the lowest of them
		var lowest := INF
		for p: Variant in rests:
			lowest = minf(lowest, (p as Vector3).y)
		var near: Array = rests.filter(func(p: Vector3) -> bool: return p.y <= lowest + b * 0.5)
		return near[rng.randi() % near.size()]
	var wide := drop
	var q := Vector2.ZERO
	for k in 240:
		if k > 0 and k % 24 == 0:
			wide = minf(wide * 1.15 + a * 0.3, inside)
		q = Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf())
		if _free(Vector3(q.x, b, q.y), a, b, mids, wide_of, high_of):
			return Vector3(q.x, b, q.y)
	# no room anywhere: a vessel leaves it out, the open cloth takes it where it fell
	return null if not walls.is_empty() else Vector3(q.x, b, q.y)


## Where a heaped flat lump (a coin) comes to rest, sizes as in [method _heaped]. Coins are discs, not the rounded lumps [method
## _free] and [method _pockets] treat as ellipsoids, whose rims pass through each other where they overlap and which settle into
## pockets no disc fits: a coin is dropped at several places in the circle, falls to the top of the highest coin whose disc it
## overlaps (lying flat, one thickness above it), and takes the lowest of them - so the dish floor fills before the heap rises,
## and no two coins share space. Null when the vessel has no room left for it.
static func _stacked(a: float, b: float, radius: float, mids: PackedVector3Array, wide_of: PackedFloat32Array,
		high_of: PackedFloat32Array, walls: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var inside := INF if walls.is_empty() else float(walls["radius"]) - a
	var rim := INF if walls.is_empty() else float(walls["top"])
	if inside <= 0.0:
		return null
	var drop := minf(radius, inside)
	var best: Variant = null
	for k in 24:
		var q := Vector2.from_angle(rng.randf() * TAU) * drop * sqrt(rng.randf())
		var y := b
		for i in mids.size():
			var d := Vector2(q.x - mids[i].x, q.y - mids[i].z).length()
			# 1.03: a disc cut in flat sides reaches a little past its mean half-width
			if d < (a + wide_of[i]) * 1.03:
				y = maxf(y, mids[i].y + high_of[i] + b + 0.00005)
		if best == null or y < (best as Vector3).y - 1e-6:
			best = Vector3(q.x, y, q.y)
	if (best as Vector3).y - b >= rim:
		return null
	return best


## The wall round a heap, when it lies in a vessel - a dish, a bowl, a tray among the thing's other [param leaves] (the heap's
## own, [param skip], and every other strewn part left out): the nearest surface rising from the heap's floor, measured from its
## middle [param at] - `{radius, top}`, meters out and how high it stands above that floor. Empty when a line out from the middle
## in any direction meets no such surface - an open heap, on the cloth or beside a candle.
##
## The wall is what a level just above the floor cuts ([constant WALL_CUT]), each face's slice of it, and its top is where that
## wall ends going up, cut again every [constant WALL_STEP]: a wall is one tall face or many short ones (a smooth lathe's dish has
## every face of its sloped wall too short to count as one tall face alone).
static func _walls(leaves: Array, skip: int, at: Vector3) -> Dictionary:
	const RAYS := 8
	var mid := Vector2(at.x, at.z)
	# every face above the cut, bucketed by the levels it reaches across
	var cut := at.y + WALL_CUT
	var levels := int(WALL_UP / WALL_STEP) + 1
	var tris := PackedVector3Array()
	var at_level: Array = []
	at_level.resize(levels)
	for k in levels:
		at_level[k] = []
	for li in leaves.size():
		var leaf: Dictionary = leaves[li]
		if li == skip \
			or String(((leaf["part"] as PropPart).copies as Dictionary).get("kind", "")) in ["scatter", "heap"]:
			continue
		for e: Variant in leaf["geos"]:
			var g: Tris = (e as Dictionary)["geo"]
			for xf: Transform3D in leaf["xforms"]:
				for t in range(0, g.v.size() - 2, 3):
					var p0 := xf * g.v[t]
					var p1 := xf * g.v[t + 1]
					var p2 := xf * g.v[t + 2]
					var lo := minf(p0.y, minf(p1.y, p2.y))
					var hi := maxf(p0.y, maxf(p1.y, p2.y))
					if hi <= cut or lo > cut + WALL_UP:
						continue
					var k0 := maxi(0, ceili((lo - cut) / WALL_STEP))
					var k1 := mini(levels - 1, floori((hi - cut) / WALL_STEP))
					if k1 < k0:
						continue
					var n := tris.size() / 3
					tris.append(p0)
					tris.append(p1)
					tris.append(p2)
					for k in range(k0, k1 + 1):
						(at_level[k] as Array).append(n)
	var first := _wall_slice(tris, at_level[0], cut, mid, RAYS)
	var out: PackedFloat32Array = first["out"]
	for r in RAYS:
		if out[r] == INF:
			return {}
	var reach := PackedFloat32Array()
	for r in RAYS:
		reach.append(out[r] + WALL_BAND)
	# up the wall, each way, while a slice of it stands where the floor's did (or nearer: a lip turned in) - its
	# top the highest of the faces met on the way
	var tops: PackedFloat32Array = (_wall_slice(tris, at_level[0], cut, mid, RAYS,
		reach)["top"] as PackedFloat32Array).duplicate()
	var walled := PackedByteArray()
	walled.resize(RAYS)
	walled.fill(1)
	for k in range(1, levels):
		if not walled.has(1):
			break
		var up := _wall_slice(tris, at_level[k], cut + WALL_STEP * float(k), mid, RAYS, reach)
		for r in RAYS:
			if walled[r] == 0:
				continue
			if (up["out"] as PackedFloat32Array)[r] <= reach[r]:
				tops[r] = maxf(tops[r], (up["top"] as PackedFloat32Array)[r])
			else:
				walled[r] = 0
	var rim := INF
	for r in RAYS:
		rim = minf(rim, tops[r] - at.y)
	return {"radius": float(first["nearest"]), "top": rim}


## The slice of the faces [param ids] of [param tris] at height [param y]: `{out: how far each of [param rays]
## lines out from [param mid] goes before it meets the slice (INF where it meets none), top: the highest of the
## faces each meets no further out than [param reach] says, nearest: the slice's nearest point}`.
static func _wall_slice(tris: PackedVector3Array, ids: Array, y: float, mid: Vector2, rays: int,
		reach := PackedFloat32Array()) -> Dictionary:
	var out := PackedFloat32Array()
	out.resize(rays)
	out.fill(INF)
	var top := PackedFloat32Array()
	top.resize(rays)
	top.fill(-INF)
	var nearest := INF
	for n: Variant in ids:
		var ends: Array = []
		var hi := -INF
		for e in 3:
			var a := tris[n * 3 + e]
			var b := tris[n * 3 + (e + 1) % 3]
			hi = maxf(hi, a.y)
			if (a.y - y) * (b.y - y) < 0.0:
				var f := (y - a.y) / (b.y - a.y)
				ends.append(Vector2(lerpf(a.x, b.x, f), lerpf(a.z, b.z, f)))
		if ends.size() < 2:
			continue
		var u: Vector2 = ends[0]
		var w: Vector2 = ends[1]
		nearest = minf(nearest, mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, u, w)))
		for r in rays:
			var cross: Variant = Geometry2D.segment_intersects_segment(mid, mid + Vector2.from_angle(TAU * r / rays) * 10.0, u, w)
			if cross != null:
				var d := mid.distance_to(cross as Vector2)
				out[r] = minf(out[r], d)
				if not reach.is_empty() and d <= reach[r]:
					top[r] = maxf(top[r], hi)
	return {"out": out, "top": top, "nearest": nearest}


## How far rounded lumps nestle into each other: two touch where their half sizes, summed and taken
## this much of, meet - a lump's bumps sit in another's hollows.
const NESTLE := 0.9
## A lump this many times wider than it is high (a coin, a tile, a skimming stone) is flat: it can lie still across the middle of
## a single lump under it. A rounder one rolls off unless a pocket holds it.
const FLAT := 2.5
## A heap's vessel ([method _walls]): how far above the heap's floor its wall is cut to find it, how often it is cut again going
## up to find its top, how far up at most, and how far past where a line out first met it the wall may lean out and still be the
## same wall (meters).
const WALL_CUT := 0.003
const WALL_STEP := 0.004
const WALL_UP := 0.12
const WALL_BAND := 0.03


## Whether a lump [param a] wide and [param b] high with its middle at [param p] passes through none
## already down: each pair taken as touching ellipsoids, their half sizes summed ([constant NESTLE]).
static func _free(p: Vector3, a: float, b: float, mids: PackedVector3Array, wide_of: PackedFloat32Array,
		high_of: PackedFloat32Array) -> bool:
	for i in mids.size():
		var A := (a + wide_of[i]) * NESTLE
		var B := (b + high_of[i]) * NESTLE
		var d := p - mids[i]
		if (d.x * d.x + d.z * d.z) / (A * A) + d.y * d.y / (B * B) < 0.999:
			return false
	return true


## The pockets a lump can rest in: where three lumps hold it from below and its weight falls between them - the contact forces,
## each pushing it straight off the lump it touches, add up to something that holds it against gravity with every one of the three
## pushing ([method _pocket]). A flat lump may also lie across the middle of any one. Where three lumps stand too far apart to
## hold it, it falls between them to the floor - a place on the floor too. Places it would pass through another lump to reach are
## not places.
static func _pockets(a: float, b: float, mids: PackedVector3Array, wide_of: PackedFloat32Array,
		high_of: PackedFloat32Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var n := mids.size()
	var reach := PackedFloat32Array()
	var tall := PackedFloat32Array()
	for i in n:
		reach.append((a + wide_of[i]) * NESTLE)
		tall.append((b + high_of[i]) * NESTLE)
	# the lumps near enough each to hold it together with it, later ones only and in order: three hold it only where each is near
	# the other two, so a triple is looked for among one lump's near ones - the same pockets, in the same order, as every triple
	# tried
	var near: Array = []
	for i in n:
		var mine := PackedInt32Array()
		for j in range(i + 1, n):
			var d := mids[i] - mids[j]
			if d.x * d.x + d.z * d.z < (reach[i] + reach[j]) * (reach[i] + reach[j]) and absf(d.y) < tall[i] + tall[j]:
				mine.append(j)
		near.append(mine)
	for i in n:
		if a >= b * FLAT:
			var off := Vector2.from_angle(rng.randf() * TAU) * reach[i] * 0.35 * sqrt(rng.randf())
			var top := mids[i] + Vector3(off.x, tall[i] * sqrt(1.0 - off.length_squared() / (reach[i] * reach[i])), off.y)
			if top.y >= b and _free(top, a, b, mids, wide_of, high_of):
				out.append(top)
		var ni: PackedInt32Array = near[i]
		for jj in ni.size():
			var j := ni[jj]
			var nj: PackedInt32Array = near[j]
			for kk in range(jj + 1, ni.size()):
				var k := ni[kk]
				if not nj.has(k):
					continue
				var p: Variant = _pocket([mids[i], mids[j], mids[k]], [reach[i], reach[j], reach[k]], [tall[i], tall[j], tall[k]],
					b)
				if p != null and _free(p, a, b, mids, wide_of, high_of):
					out.append(p)
	return out


## The places against a vessel's wall: two lumps holding a lump from below and the wall ([param inside] meters out from the
## middle, for its middle) holding it from the side - where it stands no higher than the wall's [param rim].
static func _wall_pockets(a: float, b: float, inside: float, rim: float, mids: PackedVector3Array,
		wide_of: PackedFloat32Array, high_of: PackedFloat32Array) -> Array:
	var out: Array = []
	var n := mids.size()
	for i in n:
		var ri := (a + wide_of[i]) * NESTLE
		var ti := (b + high_of[i]) * NESTLE
		if Vector2(mids[i].x, mids[i].z).length() + ri < inside:
			continue
		for j in range(i + 1, n):
			var rj := (a + wide_of[j]) * NESTLE
			var tj := (b + high_of[j]) * NESTLE
			var d := mids[i] - mids[j]
			if Vector2(mids[j].x, mids[j].z).length() + rj < inside or Vector2(d.x, d.z).length() >= ri + rj or absf(d.y) >= ti \
				+ tj:
				continue
			var p: Variant = _pocket([mids[i], mids[j]], [ri, rj], [ti, tj], b, inside)
			if p != null and (p as Vector3).y - b < rim and _free(p, a, b, mids, wide_of, high_of):
				out.append(p)
	return out


## Where a lump touching lumps [param c] comes to rest (half sizes summed: [param A] across, [param B] up) - three of them, or two
## and a vessel's wall [param wall] meters out from the heap's middle - above them: Newton's method from above, then the contact
## forces solved for (a lump's pushing straight off its surface, the wall's straight back in) and every one required to carry a
## share. A rest under [param b] is where it falls through to the floor, and the floor there is returned for the caller to judge.
## Null when nothing holds it there.
static func _pocket(c: Array, A: Array, B: Array, b: float, wall := 0.0) -> Variant:
	var lumps := c.size()
	var p: Vector3 = Vector3.ZERO
	for m in lumps:
		p += c[m] / float(lumps)
	if wall > 0.0:
		var out := Vector2(p.x, p.z)
		out = (out if out.length() > 1e-6 else Vector2(c[0].x, c[0].z)).normalized() * wall
		p = Vector3(out.x, p.y, out.y)
	for m in lumps:
		p.y = maxf(p.y, c[m].y + B[m])
	var g := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var f := Vector3.ZERO
	for it in 24:
		for m in lumps:
			var d: Vector3 = p - c[m]
			var a2: float = A[m] * A[m]
			var b2: float = B[m] * B[m]
			f[m] = (d.x * d.x + d.z * d.z) / a2 + d.y * d.y / b2 - 1.0
			g[m] = Vector3(2.0 * d.x / a2, 2.0 * d.y / b2, 2.0 * d.z / a2)
		if wall > 0.0:
			f[2] = (p.x * p.x + p.z * p.z) / (wall * wall) - 1.0
			g[2] = Vector3(2.0 * p.x, 0.0, 2.0 * p.z) / (wall * wall)
		if absf(f.x) + absf(f.y) + absf(f.z) < 1e-5:
			break
		# the gradients as columns: transposed, they are the rows of the Jacobian
		var jt := Basis(g[0], g[1], g[2])
		if absf(jt.determinant()) < 1e-9:
			return null
		var step := jt.transposed().inverse() * -f
		if step.length() > A[0] + A[1]:
			return null
		p += step
	if absf(f.x) + absf(f.y) + absf(f.z) >= 1e-5:
		return null
	if p.y < b:
		return Vector3(p.x, b, p.z)
	# Held from below: a pocket under the side of a higher lump is a wedge, and a lump dropped on the heap from above does not get
	# in under another
	for m in lumps:
		if p.y <= c[m].y:
			return null
	# the forces: off each lump along its normal, and the wall's back toward the middle
	var held := Basis(g[0], g[1], -g[2] if wall > 0.0 else g[2])
	if absf(held.determinant()) < 1e-9:
		return null
	var w := held.inverse() * Vector3.UP
	if minf(w.x, minf(w.y, w.z)) <= 0.05 * (w.x + w.y + w.z):
		return null
	return p


## How far a part reaches from its own origin seen from above (`reach`, its farthest; `girth`, the
## mean of its half-width and half-depth), and how low and high it goes - turned by [param own] as
## each copy is before it is laid out.
static func _bounds(geos: Array, own: Transform3D) -> Dictionary:
	var reach := 0.0
	var hx := 0.0
	var hz := 0.0
	var low := INF
	var high := -INF
	for e: Variant in geos:
		for q in ((e as Dictionary)["geo"] as Tris).v:
			var w := own.basis * q
			reach = maxf(reach, Vector2(w.x, w.z).length())
			hx = maxf(hx, absf(w.x))
			hz = maxf(hz, absf(w.z))
			low = minf(low, w.y)
			high = maxf(high, w.y)
	if low > high:
		return {"reach": 0.01, "girth": 0.01, "low": 0.0, "high": 0.01}
	return {"reach": maxf(reach, 0.0005), "girth": maxf((hx + hz) * 0.5, 0.0005), "low": low, "high": maxf(high, low + 0.0005)}


## Every point of every copy of every part of [param leaves] where it stands in the thing (meters): what a thing's warps measure.
static func _placed_points(leaves: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for leaf: Dictionary in leaves:
		for e: Variant in leaf.get("geos", []):
			var g: Tris = (e as Dictionary)["geo"]
			for xf: Variant in leaf["xforms"]:
				var t: Transform3D = xf
				for q in g.v:
					out.append(t * q)
	return out


## [param t] (placed in the thing) cut into the bands thing warps [param chain] want across the thing's height [param span] and
## worked by them as the whole thing was ([param frames], [method Deforms.frames]). A new Tris, its numbers carried along.
static func _thing_warped(t: Tris, chain: Array, frames: Array, span: Vector2) -> Tris:
	var soup := Deforms.Soup.new()
	soup.at = t.v
	soup.normal = t.n
	var uv := PackedFloat32Array()
	var uv2 := PackedFloat32Array()
	for k in t.v.size():
		uv.append_array([t.uv[k].x, t.uv[k].y])
		uv2.append_array([t.uv2[k].x, t.uv2[k].y])
	soup.extra = [uv, uv2]
	soup.widths = PackedInt32Array([2, 2])
	var copied := t.copy.size() == t.v.size() * 4
	if copied:
		soup.extra.append(t.copy)
		soup.widths.append(4)
	var cut := Deforms.sliced(soup, Deforms.rows(chain), span)
	Deforms.worked(cut, chain, 0.01, frames)
	var out := Tris.new()
	out.girth = t.girth
	out.height = t.height
	out.top = t.top
	out.v = cut.at
	out.n = cut.normal
	for k in cut.count():
		out.uv.append(Vector2(cut.extra[0][k * 2], cut.extra[0][k * 2 + 1]))
		out.uv2.append(Vector2(cut.extra[1][k * 2], cut.extra[1][k * 2 + 1]))
	if copied:
		out.copy = cut.extra[2]
	return out


## The part's geometry, in its own space (meters): `[{geo, material?}]` - a cluster's rock is a second entry when it has a
## material of its own - reshaped by its warp, all of it as one.
static func _geometry(p: PropPart, rng: RandomNumberGenerator) -> Array:
	var geos := _shaped(p, rng)
	var w: Dictionary = p.warp
	if not w.is_empty() and not geos.is_empty():
		_warp(geos, w, rng.randi())
	return geos


static func _shaped(p: PropPart, rng: RandomNumberGenerator) -> Array:
	match String(p.shape):
		"lathe":
			return [{"geo": _lathe(p, rng)}]
		"box":
			return [{"geo": _box(p)}]
		"ball":
			return [{"geo": _ball(p.size as Vector3, float(p.lumpy), bool(p.facets), rng)}]
		"point":
			var g := Tris.new()
			_crystal(g, float(p.radius) * 0.01, float(p.length) * 0.01, float(p.tip) * 0.01,
				int(p.sides), Transform3D.IDENTITY, rng)
			g.measure()
			return [{"geo": g}]
		"cluster":
			return _cluster(p, rng)
		"geode":
			return _geode(p, rng)
		"ring":
			if float(p.width) > 0.0:
				return [{"geo": _flat_ring(float(p.radius) * 0.01, float(p.width) * 0.01, float(p.thickness) * 0.01,
					float(p.arc))}]
			return [{"geo": _ring(float(p.radius) * 0.01, float(p.thickness) * 0.01, float(p.arc))}]
		"tube":
			return [{"geo": _tube(p)}]
		"sheet":
			# placed by its middle, as a leaf laid down is
			var g := Tris.new()
			var mid := Vector3.ZERO if not (p.points as Array).is_empty() \
				else Vector3(0.0, 0.0, -float((p.size as Vector2).y) * 0.005)
			_sheet(g, p, Transform3D(Basis(), mid))
			g.measure()
			return [{"geo": g}]
		"cloth":
			return HungCloth.made(p)
		"bloom":
			return [{"geo": _bloom(p, rng)}]
		"crown":
			return [{"geo": _crown(p, rng)}]
		"extrude":
			return [{"geo": _extrude(p)}]
		"loft":
			return [{"geo": _loft(p)}]
		"coil":
			return [{"geo": _coil(p)}]
		"scroll":
			return [{"geo": _scroll(p)}]
		"strand":
			return _strand(p, rng)
		"bone":
			return [{"geo": _bone(p, rng)}]
		"skull":
			return _skull(p, rng)
		"sculpt":
			return [{"geo": _sculpt(p)}]
		"mask":
			return [{"geo": FaceForm.build(p)}]
		"solid":
			return CutSolid.shaped(p)
		"face":
			return [{"geo": _face(p)}]
		"tuft":
			return [{"geo": Bristles.build(p, rng)}]
	return []


## A WARP on a part's geometry [param geos], all of it as one: every point moved ([method
## _warped]), its normal turned as the surface round it was (by the inverse transpose of the
## warp's own slope there, measured), and the part's top and wicks moved with it. Heights are
## measured from the part's own bottom, and the middle it narrows, twists and leans about is the
## middle of what it covers seen from above. [param salt] seeds the wobble.
static func _warp(geos: Array, w: Dictionary, salt: int) -> void:
	var box := AABB()
	var first := true
	for e: Variant in geos:
		for q in ((e as Dictionary)["geo"] as Tris).v:
			box = AABB(q, Vector3.ZERO) if first else box.expand(q)
			first = false
	if first:
		return
	var noise: FastNoiseLite = null
	var ext := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if float(w.get("wobble", 0.0)) > 0.0:
		noise = FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.seed = salt
		noise.frequency = 1.6 / maxf(ext, 0.005)
	var frame := {"mid": Vector3(box.get_center().x, box.position.y, box.get_center().z), "h": maxf(box.size.y, 0.0005),
		"ext": ext, "noise": noise}
	var done := {}
	var e := 0.0001
	for g: Variant in geos:
		var t: Tris = (g as Dictionary)["geo"]
		for i in t.v.size():
			var q := t.v[i]
			if not done.has(q):
				# the slope of the warp here, from a step either way along each axis
				var jx := (_warped(q + Vector3(e, 0, 0), w, frame) - _warped(q - Vector3(e, 0, 0), w, frame)) / (2.0 * e)
				var jy := (_warped(q + Vector3(0, e, 0), w, frame) - _warped(q - Vector3(0, e, 0), w, frame)) / (2.0 * e)
				var jz := (_warped(q + Vector3(0, 0, e), w, frame) - _warped(q - Vector3(0, 0, e), w, frame)) / (2.0 * e)
				var jac := Basis(jx, jy, jz)
				done[q] = [_warped(q, w, frame), jac.inverse().transposed() if absf(jac.determinant()) > 1e-9 else Basis()]
			var hit: Array = done[q]
			t.v[i] = hit[0]
			var nn: Vector3 = (hit[1] as Basis) * t.n[i]
			if nn.length() > 1e-9:
				t.n[i] = nn.normalized()
		t.top = _warped(t.top, w, frame)
		for k in t.wicks.size():
			t.wicks[k] = _warped(t.wicks[k], w, frame)


## Where point [param q] goes under warp [param w], in this order: scaled about the middle of the
## part's base, narrowed (or widened) toward its top, twisted about its middle, its top leaned over,
## bent along its height toward `bend_to` as a rod is bent round a drum (each slice turned square to
## the curve, so its thickness is kept), and wobbled by a smooth field that depends only on where the
## point was (so seams and crisp corners move together and never open).
static func _warped(q: Vector3, w: Dictionary, frame: Dictionary) -> Vector3:
	var mid: Vector3 = frame["mid"]
	var h: float = frame["h"]
	var sc: Vector3 = w.get("scale", Vector3.ONE)
	var p := mid + (q - mid) * sc
	var f := (q.y - mid.y) / h
	var taper := float(w.get("taper", 0.0))
	if taper != 0.0:
		var k := 1.0 - taper * f
		p = Vector3(mid.x + (p.x - mid.x) * k, p.y, mid.z + (p.z - mid.z) * k)
	var twist := deg_to_rad(float(w.get("twist", 0.0))) * f
	if twist != 0.0:
		var r := Vector2(p.x - mid.x, p.z - mid.z).rotated(twist)
		p = Vector3(mid.x + r.x, p.y, mid.z + r.y)
	var lean: Vector2 = w.get("lean", Vector2.ZERO)
	p += Vector3(lean.x, 0.0, lean.y) * 0.01 * f
	var spout: Dictionary = w.get("spout", {})
	if not spout.is_empty():
		# pulled toward `toward` near the top, most at the middle of its width and at the very top, none `depth` below it or past
		# its width - every point there, inside and out, by as much, so the wall keeps its thickness and the lip is one piece with
		# it
		var toward := deg_to_rad(float(spout["toward"]))
		var half := deg_to_rad(float(spout["width"])) * 0.5
		var off := absf(wrapf(atan2(p.z - mid.z, p.x - mid.x) - toward, -PI, PI))
		if off < half and Vector2(p.x - mid.x, p.z - mid.z).length() > 0.0005:
			var across := pow(cos(off / half * PI * 0.5), 2.0)
			var up := 1.0 - smoothstep(0.0, float(spout["depth"]) * 0.01, mid.y + h * sc.y - p.y)
			var k := across * up
			p += Vector3(cos(toward), 0.0, sin(toward)) * float(spout["out"]) * 0.01 * k
			p.y += float(spout["rise"]) * 0.01 * k * up
	var bend := deg_to_rad(float(w.get("bend", 0.0)))
	if absf(bend) > 1e-4:
		# toward bend_to: its own x there, bent round a center that far out, back again
		var to := deg_to_rad(float(w.get("bend_to", 0.0)))
		var d := Vector2(p.x - mid.x, p.z - mid.z)
		var lx := d.x * cos(to) + d.y * sin(to)
		var lz := -d.x * sin(to) + d.y * cos(to)
		var R := h * sc.y / bend
		var phi := (p.y - mid.y) / R
		var bx := R - (R - lx) * cos(phi)
		var by := (R - lx) * sin(phi)
		p = Vector3(mid.x + bx * cos(to) - lz * sin(to), mid.y + by, mid.z + bx * sin(to) + lz * cos(to))
	var noise: FastNoiseLite = frame["noise"]
	if noise != null:
		var amp := float(w.get("wobble", 0.0)) * 0.05 * float(frame["ext"])
		p += Vector3(noise.get_noise_3dv(q), noise.get_noise_3dv(q + Vector3(31.4, 0.0, 0.0)),
			noise.get_noise_3dv(q + Vector3(0.0, 0.0, 47.3))) * amp
	return p


# --- the shapes -------------------------------------------------------------------------------

## A turned solid. The profile is joined straight (or curved through, `smooth`), closed at the axis
## top and bottom, and split into runs where it turns a corner, so a rim or a foot stays crisp and a
## belly stays smooth. Each ring of it can then be displaced as it goes round: lobes bulge it,
## twist turns it with height, and wax drips run down from the top - which is melted into a pool
## when the part carries a wick.
static func _lathe(p: PropPart, rng: RandomNumberGenerator) -> Tris:
	var pts := lathe_profile(p)
	# The pool a burning candle melts round its wicks, and where its rim is
	var rim := Vector2.ZERO
	if bool(p.wick):
		if pts.size() >= 3 and (pts[-2] as Vector2).x >= 0.002 and absf((pts[-2] as Vector2).y - (pts[-1] as Vector2).y) <= 0.002:
			rim = pts[-2]
		pts = _pool(pts)
	var twist := deg_to_rad(float(p.twist))
	var drips := float(p.drips)
	# a spout pulls the top round: finer there, up and round, so the lip is a smooth curve
	var spouted := p.warp.has("spout")
	if absf(twist) > 0.01 or drips > 0.0 or _fine(p) or spouted:
		pts = _subdivide(pts, 0.002 if spouted else 0.004)
	var y0 := INF
	var y1 := -INF
	var rmax := 0.0
	for q: Variant in pts:
		y0 = minf(y0, (q as Vector2).y)
		y1 = maxf(y1, (q as Vector2).y)
		rmax = maxf(rmax, (q as Vector2).x)
	var height := maxf(y1 - y0, 0.0005)
	var sides := int(p.sides)
	var lobes := int(p.lobes)
	var depth := float(p.lobe_depth)
	var around := sides if sides >= 3 else clampi(roundi(rmax * 100.0 * 6.0 + 16.0), 24, 72)
	if sides > FLAT_SIDES:
		around = maxi(sides, FLAT_SIDES * 2)
		sides = 0
	if spouted and sides < 3:
		around = mini(around * 2, 144)
	if lobes > 0:
		around = maxi(around, mini(lobes * 8, 160))
	# the drips: where round the top each runs, how wide, how far down, how proud
	var rtop := 0.0
	for q: Variant in pts:
		if (q as Vector2).y > y1 - height * 0.15:
			rtop = maxf(rtop, (q as Vector2).x)
	var drops: Array = []
	if drips > 0.0:
		for i in roundi(lerpf(2.0, 10.0, drips)):
			drops.append([rng.randf() * TAU, rng.randf_range(0.07, 0.17), rng.randf_range(0.12, 0.55) * (0.4 + 0.6 * drips),
				rtop * rng.randf_range(0.08, 0.15)])
	# arclength along the profile, for V
	var arc := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		arc.append(arc[i - 1] + (pts[i] as Vector2).distance_to(pts[i - 1]))
	var total := maxf(arc[arc.size() - 1], 0.0001)
	# RUNS: split where the profile turns a corner
	var runs: Array = []
	var start := 0
	for i in range(1, pts.size() - 1):
		var a: Vector2 = (pts[i] as Vector2) - (pts[i - 1] as Vector2)
		var b: Vector2 = (pts[i + 1] as Vector2) - (pts[i] as Vector2)
		if a.length() < 1e-6 or b.length() < 1e-6:
			continue
		if absf(a.angle_to(b)) > deg_to_rad(35.0):
			runs.append([start, i])
			start = i
	runs.append([start, pts.size() - 1])
	var g := Tris.new()
	var surf := func(th: float, q: Vector2, n2: Vector2) -> Vector3:
		var r := q.x
		if lobes > 0:
			r *= 1.0 - depth * 0.5 * (1.0 - cos(float(lobes) * th))
		if not drops.is_empty() and absf(n2.x) > 0.5 and r > 0.0001:
			r += _drip(drops, th, (q.y - y0) / height)
		var tt := th + twist * (q.y - y0) / height
		return Vector3(cos(tt) * r, q.y, sin(tt) * r)
	for run: Variant in runs:
		var a := int(run[0])
		var b := int(run[1])
		if b <= a:
			continue
		# each point's outward normal in the profile's plane, within its run
		var n2s: Array = []
		for j in range(a, b + 1):
			var sum := Vector2.ZERO
			if j > a:
				var d: Vector2 = (pts[j] as Vector2) - (pts[j - 1] as Vector2)
				sum += Vector2(d.y, -d.x).normalized()
			if j < b:
				var d2: Vector2 = (pts[j + 1] as Vector2) - (pts[j] as Vector2)
				sum += Vector2(d2.y, -d2.x).normalized()
			n2s.append(sum.normalized() if sum.length() > 1e-6 else Vector2(1, 0))
		var rows: Array = []      # per profile point: [positions, normals] round the circle
		for j in range(a, b + 1):
			var q: Vector2 = pts[j]
			var n2: Vector2 = n2s[j - a]
			var ps := PackedVector3Array()
			var ns := PackedVector3Array()
			for i in around + 1:
				var th := TAU * float(i % around) / float(around)
				var pos: Vector3 = surf.call(th, q, n2)
				ps.append(pos)
				var tt := th + twist * (q.y - y0) / height
				var n0 := Vector3(cos(tt) * n2.x, n2.y, sin(tt) * n2.x)
				var nrm := n0
				if (lobes > 0 or not drops.is_empty() or absf(twist) > 0.01) and q.x > 0.0005 and sides < 3:
					var e := 0.002
					var dth: Vector3 = (surf.call(th + e, q, n2) as Vector3) - (surf.call(th - e, q, n2) as Vector3)
					var qa: Vector2 = pts[maxi(j - 1, a)]
					var qb: Vector2 = pts[mini(j + 1, b)]
					var ds: Vector3 = (surf.call(th, qb, n2) as Vector3) - (surf.call(th, qa, n2) as Vector3)
					var c := ds.cross(dth)
					if c.length() > 1e-12:
						nrm = c.normalized()
						if nrm.dot(n0) < 0.0:
							nrm = -nrm
				ns.append(nrm)
			rows.append([ps, ns])
		for j in range(a, b):
			var r0: Array = rows[j - a]
			var r1: Array = rows[j - a + 1]
			var v0 := arc[j] / total
			var v1 := arc[j + 1] / total
			var h0 := ((pts[j] as Vector2).y - y0) / height
			var h1 := ((pts[j + 1] as Vector2).y - y0) / height
			for i in around:
				var p00: Vector3 = (r0[0] as PackedVector3Array)[i]
				var p10: Vector3 = (r0[0] as PackedVector3Array)[i + 1]
				var p01: Vector3 = (r1[0] as PackedVector3Array)[i]
				var p11: Vector3 = (r1[0] as PackedVector3Array)[i + 1]
				var n00: Vector3 = (r0[1] as PackedVector3Array)[i]
				var n10: Vector3 = (r0[1] as PackedVector3Array)[i + 1]
				var n01: Vector3 = (r1[1] as PackedVector3Array)[i]
				var n11: Vector3 = (r1[1] as PackedVector3Array)[i + 1]
				if sides >= 3:
					# Flat faces: the face's own normal, kept facing out
					var mid := (n00 + n10 + n01 + n11)
					var fn := (p10 - p00).cross(p01 - p00)
					if fn.length() < 1e-12:
						fn = (p11 - p01).cross(p10 - p11)
					fn = fn.normalized() if fn.length() > 1e-12 else mid.normalized()
					if fn.dot(mid) < 0.0:
						fn = -fn
					n00 = fn
					n10 = fn
					n01 = fn
					n11 = fn
				var u0 := float(i) / float(around)
				var u1 := float(i + 1) / float(around)
				g.quad(p00, p10, p11, p01, n00, n10, n11, n01, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1),
					h0, h0, h1, h1)
	g.girth = TAU * rmax * 100.0
	g.height = height * 100.0
	g.top = Vector3(0.0, (pts[-1] as Vector2).y, 0.0)
	# The wicks stand on the pool, as deep in it as it is where each stands (one in the middle is at
	# its bottom); a top with no pool has them on its top
	if bool(p.wick):
		var R := rim.x if rim.x > 0.0 else maxf(rtop, 0.004)
		var sink := minf(0.005, rim.x * 0.3) if rim.x > 0.0 else 0.0
		var top_y := rim.y if rim.x > 0.0 else (pts[-1] as Vector2).y
		for sp: Variant in _wick_spots(p, R):
			var f := minf((sp as Vector2).length() / maxf(R, 1e-6), 1.0)
			g.wicks.append(Vector3((sp as Vector2).x, top_y - sink * (1.0 - f * f), (sp as Vector2).y))
	return g


## A lathe's profile as it is turned (meters, [radius, height] from the bottom's middle round to its end): curved
## through its points as the part says, a flat base and top kept flat, and closed onto the axis at both ends - what
## [method _lathe] spins, and what a solid's field ([ShapeField]) and a vessel's inside ([Vessel]) are measured on.
static func lathe_profile(p: PropPart) -> Array:
	var pts: Array = []
	for q: Variant in (p.profile as Array):
		pts.append((q as Vector2) * 0.01)
	var rounds := _rounds_m(p, pts.size())
	var smooth := bool(p.smooth)
	# A flat base and a flat top stay flat in a smooth profile (curved through, a base sags below the cloth and a top domes up)
	if smooth and pts.size() >= 3:
		var m := pts.size()
		if rounds[1] < 0.0 and (pts[0] as Vector2).x <= 0.0002 and absf((pts[1] as Vector2).y - (pts[0] as Vector2).y) < 0.0001:
			rounds[1] = 0.0
		if rounds[m - 2] < 0.0 and (pts[m - 1] as Vector2).x <= 0.0002 \
			and absf((pts[m - 2] as Vector2).y - (pts[m - 1] as Vector2).y) < 0.0001:
			rounds[m - 2] = 0.0
	if pts.size() >= 3:
		pts = _curve(pts, rounds, smooth, 6)["pts"]
		for i in pts.size():
			pts[i] = Vector2(maxf((pts[i] as Vector2).x, 0.0), (pts[i] as Vector2).y)
	if (pts[0] as Vector2).x > 0.0002:
		pts.insert(0, Vector2(0.0, (pts[0] as Vector2).y))
	if (pts[-1] as Vector2).x > 0.0002:
		pts.append(Vector2(0.0, (pts[-1] as Vector2).y))
	return pts


## How far drip [param drops] push the wall out at angle [param th], [param yf] up the part (0..1):
## each a narrow ridge from the top down to its own length, ending in a bead.
static func _drip(drops: Array, th: float, yf: float) -> float:
	var out := 0.0
	for dd: Array in drops:
		var end := 1.0 - float(dd[2])
		if yf < end - 0.04:
			continue
		var dt := wrapf(th - float(dd[0]), -PI, PI)
		var across := exp(-pow(dt / float(dd[1]), 2.0))
		if across < 0.01:
			continue
		var s := (yf - end) / maxf(float(dd[2]), 0.01)
		var along := smoothstep(-0.08, 0.06, s) * (1.0 + 0.9 * exp(-pow(s / 0.07, 2.0)))
		out += float(dd[3]) * across * along
	return out


## A burned candle's top: the flat top of the wax melted into a shallow pool round the wick.
static func _pool(pts: Array) -> Array:
	if pts.size() < 3:
		return pts
	var last: Vector2 = pts[-1]
	var rim: Vector2 = pts[-2]
	if rim.x < 0.002 or absf(rim.y - last.y) > 0.002:
		return pts
	var depth := minf(0.005, rim.x * 0.3)
	var out := pts.slice(0, pts.size() - 1)
	for k in range(1, 7):
		var f := float(k) / 6.0
		var r := rim.x * (1.0 - f)
		out.append(Vector2(r, rim.y - depth * (1.0 - pow(r / rim.x, 2.0))))
	return out


## Points along a profile no further apart than [param step].
static func _subdivide(pts: Array, step: float) -> Array:
	var out: Array = [pts[0]]
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var n := maxi(1, ceili(a.distance_to(b) / step))
		for k in range(1, n + 1):
			out.append(a.lerp(b, float(k) / float(n)))
	return out


## A part's corner roundings in meters, one per point of its profile or path (-1 where none was
## written).
static func _rounds_m(p: PropPart, n: int) -> PackedFloat32Array:
	var src: PackedFloat32Array = p.rounds
	var out := PackedFloat32Array()
	for i in n:
		var r := src[i] if i < src.size() else -1.0
		out.append(r * 0.01 if r >= 0.0 else -1.0)
	return out


## A line through points (Vector2 or Vector3), as a profile or a path is drawn: `pts`, each one's
## place among the points it was drawn from (`src`, fractional between them, for anything given per
## point - a tube's radii) and whether it is a `corner`. A point with a rounding ([param rounds],
## the same units, -1 for none) has its corner cut by an arc that far round; one rounded 0 is a crisp
## corner. The rest are curved through when [param smooth] - a centripetal Catmull-Rom, which never
## loops or overshoots between points far apart and close together - and
## are crisp corners when not. [param steps] is how many pieces the longest span is cut into.
static func _curve(pts: Array, rounds: PackedFloat32Array, smooth: bool, steps := 8) -> Dictionary:
	var P: Array = []
	var R := PackedFloat32Array()
	var I := PackedFloat32Array()
	for i in pts.size():
		if not P.is_empty() and _span(pts[i], P[-1]) < 1e-6:
			continue
		P.append(pts[i])
		R.append(rounds[i] if i < rounds.size() else -1.0)
		I.append(float(i))
	var n := P.size()
	var ctl: Array = []
	var src := PackedFloat32Array()
	var mark := PackedByteArray()
	for i in n:
		var r := R[i]
		if i > 0 and i < n - 1 and r > 0.0:
			var la: float = _span(P[i - 1], P[i])
			var lb: float = _span(P[i + 1], P[i])
			var u: Variant = (P[i - 1] - P[i]) / la
			var v: Variant = (P[i + 1] - P[i]) / lb
			var half := acos(clampf(_dot(u, v), -1.0, 1.0)) * 0.5
			if half > 0.02 and half < PI * 0.5 - 0.02:
				# The rounding: from where an arc of radius r would leave one side to where it meets the
				# other, never more than half of either side
				var d := minf(r / tan(half), 0.5 * minf(la, lb))
				var a1: Variant = P[i] + u * d
				var b1: Variant = P[i] + v * d
				var sa := I[i] - d / la * (I[i] - I[i - 1])
				var sb := I[i] + d / lb * (I[i + 1] - I[i])
				for k in 7:
					var t := float(k) / 6.0
					ctl.append(a1 * (1.0 - t) * (1.0 - t) + P[i] * 2.0 * t * (1.0 - t) + b1 * t * t)
					src.append(lerpf(sa, sb, t))
					mark.append(0)
				continue
		ctl.append(P[i])
		src.append(I[i])
		mark.append(1 if i > 0 and i < n - 1 and (r == 0.0 or (r < 0.0 and not smooth)) else 0)
	var m := ctl.size()
	if not smooth or m < 3:
		return {"pts": ctl, "src": src, "corner": mark}
	var mean := 0.0
	for i in m - 1:
		mean += _span(ctl[i + 1], ctl[i])
	mean = maxf(mean / float(m - 1), 1e-6)
	var out: Array = []
	var os := PackedFloat32Array()
	var oc := PackedByteArray()
	var a := 0
	while a < m - 1:
		# a RUN, from corner to corner, curved through; its ends continue straight on past themselves
		var b := a + 1
		while b < m - 1 and mark[b] == 0:
			b += 1
		for i in range(a, b):
			var p0: Variant = ctl[i - 1] if i > a else ctl[a] * 2.0 - ctl[a + 1]
			var p3: Variant = ctl[i + 2] if i + 1 < b else ctl[b] * 2.0 - ctl[b - 1]
			var k_n := clampi(ceili(float(steps) * _span(ctl[i + 1], ctl[i]) / mean), 1, steps)
			for k in k_n:
				var t := float(k) / float(k_n)
				out.append(_ccr(p0, ctl[i], ctl[i + 1], p3, t))
				os.append(lerpf(src[i], src[i + 1], t))
				oc.append(mark[i] if k == 0 else 0)
		a = b
	out.append(ctl[m - 1])
	os.append(src[m - 1])
	oc.append(0)
	return {"pts": out, "src": os, "corner": oc}


## How far apart two points of a curve are, both Vector2, both Vector3 or both Vector4 (a sculpt's rod: a point and its
## radius, [method _field_of]).
static func _span(a: Variant, b: Variant) -> float:
	if a is Vector3:
		return (a as Vector3).distance_to(b)
	if a is Vector4:
		return (a as Vector4).distance_to(b)
	return (a as Vector2).distance_to(b)


## The dot product of two directions of a curve, both Vector2 or both Vector3.
static func _dot(a: Variant, b: Variant) -> float:
	return (a as Vector3).dot(b) if a is Vector3 else (a as Vector2).dot(b)


## A point [param t] (0..1) of the way from [param p1] to [param p2] on a centripetal Catmull-Rom
## curve (Barry and Goldman's form).
static func _ccr(p0: Variant, p1: Variant, p2: Variant, p3: Variant, t: float) -> Variant:
	var t1: float = sqrt(maxf(_span(p1, p0), 1e-6))
	var t2: float = t1 + sqrt(maxf(_span(p2, p1), 1e-6))
	var t3: float = t2 + sqrt(maxf(_span(p3, p2), 1e-6))
	var tt := lerpf(t1, t2, t)
	var a1: Variant = p0 * ((t1 - tt) / t1) + p1 * (tt / t1)
	var a2: Variant = p1 * ((t2 - tt) / (t2 - t1)) + p2 * ((tt - t1) / (t2 - t1))
	var a3: Variant = p2 * ((t3 - tt) / (t3 - t2)) + p3 * ((tt - t2) / (t3 - t2))
	var b1: Variant = a1 * ((t2 - tt) / t2) + a2 * (tt / t2)
	var b2: Variant = a2 * ((t3 - tt) / (t3 - t1)) + a3 * ((tt - t1) / (t3 - t1))
	return b1 * ((t2 - tt) / (t2 - t1)) + b2 * ((tt - t1) / (t2 - t1))


## A block with rounded edges, its base at y = 0: a cube's six faces, each a grid that crowds toward
## its edges, pushed onto the rounded shape (a point's nearest point on the inner box, plus the
## radius toward it), then narrowed toward the top by the taper.
static func _box(p: PropPart) -> Tris:
	var s: Vector3 = (p.size as Vector3) * 0.01
	var h := s * 0.5
	var r := minf(float(p.round) * 0.01, minf(h.x, minf(h.y, h.z)))
	var taper := float(p.taper)
	var g := Tris.new()
	var fine := _fine(p)
	var step := GIVE_STEP if bool(p.gives) and (p.warp as Dictionary).is_empty() else WARP_STEP
	var axis_samples := func(half: float) -> PackedFloat32Array:
		var out := PackedFloat32Array([-half])
		if r > 0.0001:
			for k: Variant in [0.15, 0.4, 0.7]:
				out.append(-half + r * (1.0 - cos(float(k) * PI * 0.5)) / (1.0 - cos(PI * 0.5)) * 1.0)
			out.append(-half + r)
		# a warped block is cut across its flat faces too, so it can bend - a block of a material that gives, as far apart as
		# shows it bend
		var flat := 2.0 * (half - r)
		var cuts := ceili(flat / step) if fine and flat > step else 1
		for k in range(1, cuts):
			out.append(-half + r + flat * float(k) / float(cuts))
		if r > 0.0001:
			out.append(half - r)
			for k: Variant in [0.7, 0.4, 0.15]:
				out.append(half - r * (1.0 - cos(float(k) * PI * 0.5)))
		out.append(half)
		return out
	var inner := h - Vector3(r, r, r)
	var place := func(q: Vector3) -> Array:
		var c := q.clamp(-inner, inner)
		var d := q - c
		var nrm := d.normalized() if d.length() > 1e-9 else Vector3.ZERO
		var pos := c + nrm * r if d.length() > 1e-9 else q
		var yf := (pos.y + h.y) / maxf(s.y, 1e-6)
		var k := 1.0 - taper * yf
		pos = Vector3(pos.x * k, pos.y + h.y, pos.z * k)
		return [pos, nrm]
	# each face: its normal, and the two axes it spans
	var faces := [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]
	for f: Variant in faces:
		var fn: Vector3 = f[0]
		var ua: Vector3 = f[1]
		var va: Vector3 = f[2]
		var us: PackedFloat32Array = axis_samples.call(absf(ua.dot(h)))
		var vs: PackedFloat32Array = axis_samples.call(absf(va.dot(h)))
		var grid: Array = []
		for j in vs.size():
			var row: Array = []
			for i in us.size():
				var q := fn * absf(fn.dot(h)) + ua * us[i] + va * vs[j]
				row.append(place.call(q))
			grid.append(row)
		for j in vs.size() - 1:
			for i in us.size() - 1:
				var c00: Array = grid[j][i]
				var c10: Array = grid[j][i + 1]
				var c11: Array = grid[j + 1][i + 1]
				var c01: Array = grid[j + 1][i]
				var n00: Vector3 = c00[1] if (c00[1] as Vector3) != Vector3.ZERO else fn
				var n10: Vector3 = c10[1] if (c10[1] as Vector3) != Vector3.ZERO else fn
				var n11: Vector3 = c11[1] if (c11[1] as Vector3) != Vector3.ZERO else fn
				var n01: Vector3 = c01[1] if (c01[1] as Vector3) != Vector3.ZERO else fn
				var uv := func(ii: int, jj: int) -> Vector2:
					return Vector2((us[ii] + absf(ua.dot(h))) / maxf(2.0 * absf(ua.dot(h)), 1e-6),
						(vs[jj] + absf(va.dot(h))) / maxf(2.0 * absf(va.dot(h)), 1e-6))
				var p00: Vector3 = c00[0]
				var p10: Vector3 = c10[0]
				var p11: Vector3 = c11[0]
				var p01: Vector3 = c01[0]
				g.quad(p00, p10, p11, p01, n00, n10, n11, n01, uv.call(i, j), uv.call(i + 1, j), uv.call(i + 1, j + 1),
					uv.call(i, j + 1), p00.y / s.y, p10.y / s.y, p11.y / s.y, p01.y / s.y)
	g.girth = (s.x + s.z) * 100.0
	g.height = s.y * 100.0
	g.top = Vector3(0.0, s.y, 0.0)
	return g


## A SPHERE stretched to [param size] (centimeters), resting on y = 0: smooth, LUMPY (pushed in and
## out by noise, as a stone or a fruit is) or FACETED (a coarse, jittered, flat-faced one, as a
## rough stone is). A smooth one's rings and segments are [param fine] of its full 18 by 32 (a small bead's).
static func _ball(size: Vector3, lumpy: float, facets: bool, rng: RandomNumberGenerator, fine := 1.0) -> Tris:
	var s := size * 0.01
	var rings := 6 if facets else maxi(6, roundi(18.0 * fine))
	var segs := 8 if facets else maxi(10, roundi(32.0 * fine))
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = rng.randi()
	noise.frequency = 1.6
	var jit: Array = []
	for j in rings + 1:
		var row: Array = []
		for i in segs + 1:
			row.append(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				* (0.12 if facets else 0.0))
		jit.append(row)
	var grid: Array = []
	for j in rings + 1:
		var row: Array = []
		var phi := PI * float(j) / float(rings)
		for i in segs + 1:
			var th := TAU * float(i % segs) / float(segs)
			var d := Vector3(sin(phi) * cos(th), -cos(phi), sin(phi) * sin(th))
			if facets and j > 0 and j < rings:
				d = (d + (jit[j][i % segs] as Vector3)).normalized()
			# a few broad lumps, as a tumbled stone or a fruit has, and a little unevenness over them: lumps
			# as fine as the second alone crimped the edge of a small stone like a dumpling's
			var k := 1.0 + lumpy \
				* (0.42 * noise.get_noise_3dv(d * 0.45) + 0.05 * noise.get_noise_3dv(d * 1.6 + Vector3(5.0, 0.0, 0.0)))
			row.append(Vector3(d.x * s.x * 0.5, d.y * s.y * 0.5, d.z * s.z * 0.5) * k)
		grid.append(row)
	# resting on its lowest point
	var low := INF
	for row: Variant in grid:
		for q: Variant in row:
			low = minf(low, (q as Vector3).y)
	for row: Variant in grid:
		for i in (row as Array).size():
			row[i] = (row[i] as Vector3) - Vector3(0.0, low, 0.0)
	var g := Tris.new()
	var mid := Vector3(0.0, -low, 0.0)
	var hgt := maxf(s.y * 1.3, 0.0001)
	for j in rings:
		for i in segs:
			var p00: Vector3 = grid[j][i]
			var p10: Vector3 = grid[j][i + 1]
			var p11: Vector3 = grid[j + 1][i + 1]
			var p01: Vector3 = grid[j + 1][i]
			var ns: Array = []
			for q: Variant in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
				ns.append(_grid_normal(grid, int(q[0]), int(q[1]), segs, mid))
			if facets:
				# the diagonals' cross is the quad's own normal; the two triangles' cross products
				# summed cancel on a flat quad, and what was left turned some faces inward (holes)
				var fn := (p11 - p00).cross(p01 - p10).normalized()
				if fn.dot((p00 + p11) * 0.5 - mid) < 0.0:
					fn = -fn
				ns = [fn, fn, fn, fn]
			var u0 := float(i) / float(segs)
			var u1 := float(i + 1) / float(segs)
			var v0 := float(j) / float(rings)
			var v1 := float(j + 1) / float(rings)
			g.quad(p00, p10, p11, p01, ns[0], ns[1], ns[2], ns[3], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1),
				Vector2(u0, v1),
				p00.y / hgt, p10.y / hgt, p11.y / hgt, p01.y / hgt)
	g.girth = PI * (s.x + s.z) * 50.0
	g.height = s.y * 100.0
	g.top = Vector3(0.0, s.y, 0.0)
	return g


## A grid surface's normal at row [param j], column [param i] (columns wrap), facing away from
## [param mid].
static func _grid_normal(grid: Array, j: int, i: int, segs: int, mid: Vector3) -> Vector3:
	var rows := grid.size()
	var p: Vector3 = grid[j][i]
	var a: Vector3 = grid[j][(i + 1) % segs] - grid[j][(i - 1 + segs) % segs]
	var b: Vector3 = grid[mini(j + 1, rows - 1)][i] - grid[maxi(j - 1, 0)][i]
	var n := a.cross(b)
	if n.length() < 1e-12:
		n = p - mid
	n = n.normalized()
	if n.dot(p - mid) < 0.0:
		n = -n
	return n


## One crystal point into [param g]: a prism of [param sides], each face a little off the last,
## with a pyramidal termination whose apex is a little off center, placed by [param xf].
static func _crystal(g: Tris, radius: float, length: float, tip: float, sides: int, xf: Transform3D,
		rng: RandomNumberGenerator) -> void:
	var ring: Array = []
	var off := rng.randf() * TAU
	for i in sides:
		var a := off + TAU * float(i) / float(sides)
		var r := radius * rng.randf_range(0.88, 1.12)
		ring.append(Vector2(cos(a), sin(a)) * r)
	var apex := Vector3(rng.randf_range(-0.15, 0.15) * radius, length + tip, rng.randf_range(-0.15, 0.15) * radius)
	var top_y := length
	var total := maxf(length + tip, 0.0001)
	var axis_mid := xf * Vector3(0.0, total * 0.5, 0.0)
	for i in sides:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % sides]
		var a0 := xf * Vector3(a.x, 0.0, a.y)
		var b0 := xf * Vector3(b.x, 0.0, b.y)
		var a1 := xf * Vector3(a.x, top_y, a.y)
		var b1 := xf * Vector3(b.x, top_y, b.y)
		var ap := xf * apex
		var fn := _face_n(a0, b0, a1, axis_mid)
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		g.quad(a0, b0, b1, a1, fn, fn, fn, fn, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.7), Vector2(u0, 0.7),
			0.0, 0.0, top_y / total, top_y / total)
		var tn := _face_n(a1, b1, ap, axis_mid)
		g.tri(a1, b1, ap, tn, tn, tn, Vector2(u0, 0.7), Vector2(u1, 0.7), Vector2((u0 + u1) * 0.5, 1.0),
			Vector2(top_y / total, 0.0), Vector2(top_y / total, 0.0), Vector2(1.0, 0.0))
		var bn := (xf.basis * Vector3.DOWN).normalized()
		g.tri(xf * Vector3.ZERO, b0, a0, bn, bn, bn, Vector2(0.5, 0.0), Vector2(u1, 0.0), Vector2(u0, 0.0),
			Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)


static func _face_n(a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	n = n.normalized() if n.length() > 1e-12 else Vector3.UP
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		n = -n
	return n


## A CLUSTER: points growing out of a rough rock, the middle ones longest and most upright, the
## outer ones shorter and leaning out.
static func _cluster(p: PropPart, rng: RandomNumberGenerator) -> Array:
	var R := float(p.radius) * 0.01
	var rock := _ball(Vector3(R * 200.0, R * 55.0, R * 170.0), 0.45, false, rng)
	var pts := Tris.new()
	var n := int(p.count)
	var lens: Vector2 = p.length
	var spread := deg_to_rad(float(p.spread))
	for i in n:
		var rad := R * 0.62 * sqrt(rng.randf()) * (0.2 if i == 0 else 1.0)
		var ang := rng.randf() * TAU
		var out01 := rad / maxf(R * 0.62, 0.0001)
		var length := lerpf(lens.y, lens.x, clampf(out01 * 0.75 + rng.randf() * 0.35, 0.0, 1.0)) * 0.01
		var lean := spread * out01 + rng.randf_range(-0.12, 0.12)
		# out of the rock's own surface (an ellipsoid R x 0.55 R x 0.85 R resting on the cloth), a little sunk
		var e := sqrt(maxf(0.0, 1.0 - pow(cos(ang) * rad / R, 2.0) - pow(sin(ang) * rad / (R * 0.85), 2.0)))
		var base := Vector3(cos(ang) * rad, R * 0.275 * (1.0 + e) - R * 0.06, sin(ang) * rad)
		var axis := Vector3(-sin(ang), 0.0, cos(ang))
		var xf := Transform3D(Basis(axis, -lean) if axis.length() > 0.0 else Basis(), base)
		var thick := length * float(p.thickness) * rng.randf_range(0.8, 1.2)
		_crystal(pts, thick, length * 0.72, length * 0.28, 6, xf, rng)
	pts.measure()
	var base_mat := String(p.base)
	if base_mat.is_empty():
		pts.append(rock)
		pts.measure()
		return [{"geo": pts}]
	return [{"geo": pts}, {"geo": rock, "material": base_mat}]


## A geode broken open, lying open side up: the lower half of a rough round rock, its cut face a band
## of rind round a hollow lined with crystal points growing in toward the middle - `[{geo}]` the
## lining, then the rock in its own material. The hollow follows the rock's lumps, so the rind is
## as thick all round as it was asked to be.
static func _geode(p: PropPart, rng: RandomNumberGenerator) -> Array:
	var R := float(p.radius) * 0.01
	var hollow := R - float(p.rind) * 0.01
	var L := float(p.length) * 0.01
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = rng.randi()
	noise.frequency = 1.6
	var lump := func(d: Vector3) -> float:
		return 1.0 + 0.3 * noise.get_noise_3dv(d * 1.3)
	var rings := 10
	var segs := 32
	# half a lumpy ball, from the bottom up to the cut (at y = 0 until the whole is stood up); the
	# cut stays flat, since a lump there only moves the edge in or out
	var half := func(radius: float, wobble: float) -> Array:
		var grid: Array = []
		for j in rings + 1:
			var phi := PI * 0.5 * float(j) / float(rings)
			var row: Array = []
			for i in segs + 1:
				var th := TAU * float(i % segs) / float(segs)
				var d := Vector3(sin(phi) * cos(th), -cos(phi), sin(phi) * sin(th))
				row.append(d * radius * (float(lump.call(d)) + wobble * noise.get_noise_3dv(d * 3.1 + Vector3(9.0, 0.0, 0.0))))
			grid.append(row)
		return grid
	var outside: Array = half.call(R, 0.0)
	var inside: Array = half.call(hollow, 0.03)
	var rock := Tris.new()
	var lining := Tris.new()
	for j in rings:
		for i in segs:
			for side: Variant in [[outside, rock, 1.0], [inside, lining, -1.0]]:
				var grid: Array = side[0]
				var ps: Array = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
				var ns: Array = []
				for q: Variant in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
					ns.append(_grid_normal(grid, int(q[0]), int(q[1]), segs, Vector3.ZERO) * float(side[2]))
				var hs: Array = []
				for q: Variant in ps:
					hs.append(clampf(1.0 + (q as Vector3).y / R, 0.0, 1.0))
				(side[1] as Tris).quad(ps[0], ps[1], ps[2], ps[3], ns[0], ns[1], ns[2], ns[3],
					Vector2(float(i) / segs, float(j) / rings), Vector2(float(i + 1) / segs, float(j) / rings),
					Vector2(float(i + 1) / segs, float(j + 1) / rings), Vector2(float(i) / segs, float(j + 1) / rings), hs[0],
						hs[1], hs[2], hs[3])
	# The cut face: the rind, from the rock's edge in to the hollow's
	for i in segs:
		rock.quad(outside[rings][i], outside[rings][i + 1], inside[rings][i + 1], inside[rings][i], Vector3.UP, Vector3.UP,
			Vector3.UP, Vector3.UP, Vector2(float(i) / segs, 0.0), Vector2(float(i + 1) / segs, 0.0),
				Vector2(float(i + 1) / segs, 1.0),
			Vector2(float(i) / segs, 1.0), 1.0, 1.0, 1.0, 1.0)
	# The crystals, spread evenly over the hollow (a spiral) from its bottom to a little under the
	# cut, each rooted in the wall and pointing in, toward a point under the middle of the cut
	var n := int(p.count)
	var golden := PI * (3.0 - sqrt(5.0))
	for k in n:
		var yk := -1.0 + (float(k) + 0.5) / float(n) * 0.75
		var across := sqrt(maxf(0.0, 1.0 - yk * yk))
		var th := golden * float(k) + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(th) * across, yk, sin(th) * across)
		var wall := d * hollow * float(lump.call(d))
		var aim := (Vector3(0.0, -hollow * 0.35, 0.0) - wall).normalized()
		aim = (aim + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			* 0.22).normalized()
		var length := L * rng.randf_range(0.55, 1.1)
		var basis := Basis(Quaternion(Vector3.UP, aim)) * Basis(Vector3.UP, rng.randf() * TAU)
		_crystal(lining, length * rng.randf_range(0.2, 0.3), length * 0.62, length * 0.38, 6,
			Transform3D(basis, wall - aim * length * 0.12), rng)
	var low := 0.0
	for row: Variant in outside:
		for q: Variant in row:
			low = minf(low, (q as Vector3).y)
	rock.lift(-low)
	lining.lift(-low)
	rock.measure()
	lining.measure()
	return [{"geo": lining}, {"geo": rock, "material": String(p.base)}]


## A RING lying flat round the vertical axis, resting on y = 0: a torus, or part of one - [param fine] of its full
## 64 segments round and 12 round its band (a small link's).
static func _ring(radius: float, thick: float, arc_deg: float, fine := 1.0) -> Tris:
	var g := Tris.new()
	var segs := clampi(roundi(arc_deg / 360.0 * 64.0 * fine), 8, 64)
	var tsegs := maxi(4, roundi(12.0 * fine))
	var arc := deg_to_rad(arc_deg)
	for i in segs:
		for j in tsegs:
			var corners: Array = []
			for q: Variant in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := arc * float(q[0]) / float(segs)
				var b := TAU * float(q[1]) / float(tsegs)
				var c := Vector3(cos(a), 0.0, sin(a))
				var n := c * cos(b) + Vector3.UP * sin(b)
				var pos := c * radius + n * thick + Vector3(0.0, thick, 0.0)
				corners.append([pos, n, Vector2(float(q[0]) / float(segs), float(q[1]) / float(tsegs)), pos.y
					/ maxf(thick * 2.0, 1e-6)])
			g.quad(corners[0][0], corners[1][0], corners[2][0], corners[3][0], corners[0][1], corners[1][1], corners[2][1],
				corners[3][1], corners[0][2], corners[1][2], corners[2][2], corners[3][2], corners[0][3], corners[1][3],
				corners[2][3], corners[3][3])
	g.girth = arc * radius * 100.0
	g.height = thick * 200.0
	g.top = Vector3(0.0, thick * 2.0, 0.0)
	return g


## A FLAT RING lying round the vertical axis, resting on y = 0: a band [param width] across (round the middle at [param radius])
## and [param depth] deep, its faces and edges square - a washer, a bezel, a ring light's face - or part of one ([param arc_deg]).
static func _flat_ring(radius: float, width: float, depth: float, arc_deg: float) -> Tris:
	var g := Tris.new()
	var segs := clampi(roundi(arc_deg / 360.0 * 64.0), 8, 64)
	var arc := deg_to_rad(arc_deg)
	var r0 := maxf(radius - width * 0.5, 0.0)
	var r1 := radius + width * 0.5
	for i in segs:
		var a0 := arc * float(i) / float(segs)
		var a1 := arc * float(i + 1) / float(segs)
		var c0 := Vector3(cos(a0), 0.0, sin(a0))
		var c1 := Vector3(cos(a1), 0.0, sin(a1))
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var up := Vector3(0.0, depth, 0.0)
		# its top, its bottom, its outer edge and its inner edge
		g.quad(c0 * r0 + up, c0 * r1 + up, c1 * r1 + up, c1 * r0 + up, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP,
			Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0), 1.0, 1.0, 1.0, 1.0)
		g.quad(c1 * r0, c1 * r1, c0 * r1, c0 * r0, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN,
			Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0), Vector2(u0, 0.0), 0.0, 0.0, 0.0, 0.0)
		g.quad(c0 * r1, c0 * r1 + up, c1 * r1 + up, c1 * r1, c0, c0, c1, c1,
			Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0), 0.0, 1.0, 1.0, 0.0)
		g.quad(c1 * r0, c1 * r0 + up, c0 * r0 + up, c0 * r0, -c1, -c1, -c0, -c0,
			Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0), Vector2(u0, 0.0), 0.0, 1.0, 1.0, 0.0)
	g.girth = arc * radius * 100.0
	g.height = depth * 100.0
	g.top = Vector3(0.0, depth, 0.0)
	return g


## A ROD along a path: a circle swept along it ([method _sweep]), its radius following `radii` if
## given, closed at both ends - or, with a `wall`, hollow and open, a pipe.
static func _tube(p: PropPart) -> Tris:
	var raw: Array = []
	for q: Variant in (p.path as Array):
		raw.append((q as Vector3) * 0.01)
	# (one of few sides is seen small, and its bends in as few pieces)
	var sides := int(p.sides) if int(p.sides) >= 3 else 12
	var c := _curve(raw, _rounds_m(p, raw.size()), p.smooth, 8 if sides > 7 else 3)
	if _fine(p):
		c = _densify_by(c, WARP_STEP)
	var radii: PackedFloat32Array = p.radii
	var base_r := float(p.radius) * 0.01
	var src: PackedFloat32Array = c["src"]
	var rings: Array = []
	var hollow := PackedFloat32Array()
	var wall := float(p.wall) * 0.01
	for i in src.size():
		var f := src[i]
		var k := floori(f)
		var r := lerpf(_radius_at(radii, k, base_r), _radius_at(radii, k + 1, base_r), f - float(k))
		var ring: Array = []
		for j in sides:
			var a := TAU * float(j) / float(sides)
			ring.append(Vector2(cos(a), sin(a)) * r)
		rings.append(ring)
		hollow.append(clampf(1.0 - wall / maxf(r, 1e-5), 0.1, 0.95) if wall > 0.0 else 0.0)
	var sharp := PackedByteArray()
	sharp.resize(sides)
	return _sweep(c["pts"], c["corner"], rings, sharp, hollow)


static func _radius_at(radii: PackedFloat32Array, i: int, fallback: float) -> float:
	if radii.is_empty():
		return fallback
	return maxf(radii[clampi(i, 0, radii.size() - 1)] * 0.01, 0.0002)


## A LOFT: its sections ([method _sections]) blended along its path - or straight up its height -
## and swept ([method _sweep]). Sections drawn from the same outline keep its points one for one (a
## square stays crisp); different outlines are each walked round from the same side and cut into as
## many points, so a circle becomes a star without twisting.
static func _loft(p: PropPart) -> Tris:
	var path: Array = []
	for q: Variant in (p.path as Array):
		path.append((q as Vector3) * 0.01)
	var smooth := p.smooth
	var spine: Array
	var corner: PackedByteArray
	if path.size() >= 2:
		var c := _curve(path, _rounds_m(p, path.size()), smooth, 8)
		spine = c["pts"]
		corner = c["corner"]
	else:
		spine = [Vector3.ZERO, Vector3(0.0, p.height * 0.01, 0.0)]
		corner = PackedByteArray([0, 0])
	var secs: Array = p.sections
	if secs.is_empty():
		secs = [{"outline": "circle", "points": [], "size": Vector2(2, 2), "sides": 6, "scale": 1.0, "turn": 0.0,
			"shift": Vector2.ZERO, "at": 0.0}]
	# enough rings for the sections to blend smoothly (and for a warp to bend)
	var want := maxi(24, secs.size() * 10)
	if _fine(p):
		want = maxi(want, ceili(_lengths(spine)[spine.size() - 1] / WARP_STEP) + 1)
	var d := _densify(spine, corner, want)
	spine = d["pts"]
	corner = d["corner"]
	var along := _lengths(spine)
	var total := maxf(along[along.size() - 1], 1e-6)
	# The outlines: one for one when every section is drawn from the same one
	var outs: Array = []
	var sig := {}
	for sd: Variant in secs:
		var o := _section_outline(sd as Dictionary)
		outs.append(o)
		var own := (sd["points"] as Array).size()
		sig["points:%d" % own if own >= 3 else "%s:%d" % [String(sd["outline"]), int(sd["sides"])]] = true
	if sig.size() > 1:
		for i in outs.size():
			outs[i] = _resample(outs[i], 48)
	var m := (outs[0] as Array).size()
	for o: Variant in outs:
		m = mini(m, (o as Array).size())
	var sharp := PackedByteArray()
	var first: Array = outs[0]
	for k in m:
		var a: Vector2 = first[(k - 1 + m) % m]
		var b: Vector2 = first[k]
		var c2: Vector2 = first[(k + 1) % m]
		var turn := 0.0
		if (b - a).length() > 1e-7 and (c2 - b).length() > 1e-7:
			turn = absf((b - a).angle_to(c2 - b))
		sharp.append(1 if turn > deg_to_rad(35.0) else 0)
	var ats := PackedFloat32Array()
	for sd: Variant in secs:
		ats.append(float(sd["at"]))
	var wall := float(p.wall) * 0.01
	var rings: Array = []
	var hollow := PackedFloat32Array()
	for i in spine.size():
		var s := along[i] / total
		var turn := deg_to_rad(float(_blend(ats, secs.map(func(x: Dictionary) -> float: return float(x["turn"])), s, smooth)))
		var shift: Vector2 = _blend(ats, secs.map(func(x: Dictionary) -> Vector2: return (x["shift"] as Vector2) * 0.01), s, smooth)
		var ring: Array = []
		var reach := 0.0
		for k in m:
			var q: Vector2 = _blend(ats, outs.map(func(o: Array) -> Vector2: return o[k]), s, smooth)
			ring.append(q.rotated(turn) + shift)
			reach += q.length()
		rings.append(ring)
		reach /= float(m)
		hollow.append(clampf(1.0 - wall / maxf(reach, 1e-5), 0.1, 0.95) if wall > 0.0 else 0.0)
	return _sweep(spine, corner, rings, sharp, hollow)


## A loft section's outline in meters about the path, its scale applied: drawn at a unit size of
## its own proportions and then scaled, so a section of size 0 keeps its points (all at the path).
static func _section_outline(sd: Dictionary) -> Array:
	var size: Vector2 = sd["size"]
	var big := maxf(size.x, size.y)
	var k := float(sd.get("scale", 1.0))
	var own: Array = sd.get("points", [])
	var out: Array
	if own.size() >= 3:
		out = _outline2(PropPart.of({"points": own}))
	else:
		var unit := (size / big).max(Vector2(0.02, 0.02)) if big > 1e-4 else Vector2(1.0, 1.0)
		out = _outline2(PropPart.of({"outline": sd["outline"], "size": unit, "sides": sd["sides"]}))
		k *= big
	for i in out.size():
		out[i] = (out[i] as Vector2) * k
	return out


## An outline walked round from where a line from its middle toward the back (-z) leaves it, cut
## into [param m] points evenly along its length.
static func _resample(poly: Array, m: int) -> Array:
	var n := poly.size()
	if n < 3:
		return poly
	var mid := Vector2.ZERO
	for q: Variant in poly:
		mid += q
	mid /= float(n)
	var start_i := 0
	var start_p: Vector2 = poly[0]
	var best := -1.0
	for i in n:
		var hit: Variant = Geometry2D.segment_intersects_segment(mid, mid + Vector2(0.0, -10.0), poly[i], poly[(i + 1) % n])
		if hit != null and (hit as Vector2).distance_to(mid) > best:
			best = (hit as Vector2).distance_to(mid)
			start_i = i
			start_p = hit
	var walk: Array = [start_p]
	for j in range(1, n + 1):
		walk.append(poly[(start_i + j) % n])
	walk.append(start_p)
	var lens := _lengths(walk)
	var total := lens[lens.size() - 1]
	if total < 1e-9:
		var same: Array = []
		for k in m:
			same.append(start_p)
		return same
	var out: Array = []
	var seg := 0
	for k in m:
		var want := total * float(k) / float(m)
		while seg < walk.size() - 2 and lens[seg + 1] < want:
			seg += 1
		var span := maxf(lens[seg + 1] - lens[seg], 1e-12)
		out.append((walk[seg] as Vector2).lerp(walk[seg + 1], (want - lens[seg]) / span))
	return out


## Whether part [param p]'s warp bends its shape rather than only scaling it - or it is of a material that gives, bent where it is
## pressed (a sponge laid over a pot's mouth: its broad faces must be more than one flat quad each) - then its shape is built with
## points no further apart than [constant WARP_STEP].
static func _fine(p: PropPart) -> bool:
	if bool(p.gives):
		return true
	var w: Dictionary = p.warp
	for k: Variant in ["taper", "twist", "lean", "bend", "wobble"]:
		if w.has(k):
			return true
	return false


## A curve's points ([method _curve]) no further apart than [param step], each new point's place among
## the points it was drawn from between its neighbors'.
static func _densify_by(c: Dictionary, step: float) -> Dictionary:
	var pts: Array = c["pts"]
	var src: PackedFloat32Array = c["src"]
	var corner: PackedByteArray = c["corner"]
	var out: Array = []
	var os := PackedFloat32Array()
	var oc := PackedByteArray()
	for i in pts.size() - 1:
		var n := maxi(1, ceili(_span(pts[i + 1], pts[i]) / step))
		for k in n:
			var t := float(k) / float(n)
			out.append(pts[i] + (pts[i + 1] - pts[i]) * t)
			os.append(lerpf(src[i], src[i + 1], t))
			oc.append(corner[i] if k == 0 else 0)
	out.append(pts[-1])
	os.append(src[src.size() - 1])
	oc.append(0)
	return {"pts": out, "src": os, "corner": oc}


## The distance along [param pts] to each of them.
static func _lengths(pts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		out.append(out[i - 1] + _span(pts[i], pts[i - 1]))
	return out


## A path with at least [param want] points: its longest spans cut evenly, its corners kept.
static func _densify(pts: Array, corner: PackedByteArray, want: int) -> Dictionary:
	if pts.size() >= want or pts.size() < 2:
		return {"pts": pts, "corner": corner}
	var lens := _lengths(pts)
	var step := maxf(lens[lens.size() - 1] / float(want - 1), 1e-6)
	var out: Array = []
	var oc := PackedByteArray()
	for i in pts.size() - 1:
		var n := maxi(1, ceili((lens[i + 1] - lens[i]) / step - 0.001))
		for k in n:
			out.append((pts[i] as Vector3).lerp(pts[i + 1], float(k) / float(n)))
			oc.append(corner[i] if k == 0 and i < corner.size() else 0)
	out.append(pts[-1])
	oc.append(0)
	return {"pts": out, "corner": oc}


## The value at [param s] (0..1 along a loft) of [param vals] (floats or Vector2s) given at
## [param ats]: held before the first and after the last, and between them a cubic through each
## (its slope from the neighbors on either side - a straight taper stays straight), or a straight
## line when not [param smooth].
static func _blend(ats: PackedFloat32Array, vals: Array, s: float, smooth: bool) -> Variant:
	var n := ats.size()
	if n == 1 or s <= ats[0]:
		return vals[0]
	if s >= ats[n - 1]:
		return vals[n - 1]
	var j := 0
	while j < n - 2 and s > ats[j + 1]:
		j += 1
	var h := ats[j + 1] - ats[j]
	if h < 1e-6:
		return vals[j + 1]
	var t := (s - ats[j]) / h
	if not smooth:
		return vals[j] + (vals[j + 1] - vals[j]) * t
	var slope := func(i: int) -> Variant:
		var a := maxi(i - 1, 0)
		var b := mini(i + 1, n - 1)
		return (vals[b] - vals[a]) / maxf(ats[b] - ats[a], 1e-6)
	var t2 := t * t
	var t3 := t2 * t
	return vals[j] * (2.0 * t3 - 3.0 * t2 + 1.0) + slope.call(j) * h * (t3 - 2.0 * t2 + t) \
		+ vals[j + 1] * (-2.0 * t3 + 3.0 * t2) + slope.call(j + 1) * h * (t3 - t2)


## A COIL: a band wound round the vertical axis from `radius` to `radius2`, climbing `height` over
## its turns, its underside on y = 0.
static func _coil(p: PropPart) -> Tris:
	var turns := float(p.turns)
	var r0 := float(p.radius) * 0.01
	var r1 := float(p.radius2) * 0.01
	var h := float(p.height) * 0.01
	var th := float(p.thickness) * 0.01
	var n := clampi(ceili(turns * 32.0), 12, 640)
	var spine: Array = []
	var rings: Array = []
	var ring: Array = []
	for j in 12:
		var a := TAU * float(j) / 12.0
		ring.append(Vector2(cos(a), sin(a)) * th)
	for i in n + 1:
		var f := float(i) / float(n)
		var a := TAU * turns * f
		var r := lerpf(r0, r1, f)
		spine.append(Vector3(cos(a) * r, th + h * f, sin(a) * r))
		rings.append(ring)
	var none := PackedByteArray()
	none.resize(n + 1)
	var sharp := PackedByteArray()
	sharp.resize(12)
	var hollow := PackedFloat32Array()
	hollow.resize(n + 1)
	return _sweep(spine, none, rings, sharp, hollow)


## A SCROLL ([constant SHAPES] `scroll`): a band whose spine is grown as a curve turning ever more sharply into each curl - its
## turning rising geometrically from where a curl begins to its eye, [constant SCROLL_CLOSE] times sharper there - so it winds in
## and never crosses itself: a volute (a tail bent by `bend`, then one curl), a c (a curl at each end, turning the same way, the
## middle arched by `bend`) or an s (curling opposite ways, the middle running from one curl's turn to the other's). Laid the same
## way whatever its numbers (a c or an s eye to eye along x, a volute standing with its tail below its curl), scaled to its `size`
## along its longest side, centered on its middle in the x-y plane, `flip` mirroring it; its outline round or square, `width`
## across the front and `depth` through it, thinning by `taper` into each curl; a ball at each eye where it has a `bud`.
static func _scroll(p: PropPart) -> Tris:
	var kind := String(p.kind)
	var close := lerpf(SCROLL_CLOSE.x, SCROLL_CLOSE.y, float(p.tightness))
	var bend := deg_to_rad(float(p.bend))
	# the pieces, each [length (a share of the whole), "curl" winding in / "out" winding out of an eye / "run", its sign]
	var pieces: Array = []
	match kind:
		"volute":
			pieces = [[0.3, "run", 1.0], [0.7, "curl", 1.0]]
		"s":
			pieces = [[0.32, "out", -1.0], [0.36, "run", 1.0], [0.32, "curl", 1.0]]
		_:
			pieces = [[0.32, "out", 1.0], [0.36, "run", 1.0], [0.32, "curl", 1.0]]
	# a curl turning TAU * curl in all over its length L, from k0 to k0 * close: k0 * L * (close - 1) / ln(close) = TAU * curl
	var curl_len := 0.0
	for pc: Variant in pieces:
		if String(pc[1]) != "run":
			curl_len = float(pc[0])
	var k0 := TAU * float(p.curl) * log(close) / (curl_len * (close - 1.0))
	var fine := 4000
	var du := 1.0 / float(fine)
	var heading := PI * 0.5 if kind == "volute" else 0.0
	var at := Vector2.ZERO
	var pts := PackedVector2Array([at])
	var into := PackedFloat32Array([0.0])
	var turned := 0.0
	var walked := 0.0
	var start := 0.0
	var pi_ := 0
	for i in fine:
		var u := (float(i) + 0.5) * du
		while pi_ < pieces.size() - 1 and u > start + float(pieces[pi_][0]):
			start += float(pieces[pi_][0])
			pi_ += 1
		var pc: Array = pieces[pi_]
		var v := clampf((u - start) / float(pc[0]), 0.0, 1.0)
		var k := 0.0
		var c := 0.0
		match String(pc[1]):
			"curl":
				k = k0 * pow(close, v)
				c = v
			"out":
				k = k0 * pow(close, 1.0 - v)
				c = 1.0 - v
			_:
				# a c's middle arches; an s's runs from the first curl's turn to the last's, through none
				k = bend / float(pc[0]) + (lerpf(-k0, k0, v) if kind == "s" else 0.0)
		k *= float(pc[2])
		heading += k * du
		at += Vector2(cos(heading), sin(heading)) * du
		turned += absf(k * du)
		walked += du
		if rad_to_deg(turned) >= SCROLL_TURN_STEP or walked >= SCROLL_STEP or i == fine - 1:
			pts.append(at)
			into.append(c)
			turned = 0.0
			walked = 0.0
	# laid the same way whatever it is told - a c or an s eye to eye along x, a volute standing, its tail below its curl - then
	# scaled to its size along its longest side and centered on its middle
	var reach := pts[pts.size() - 1] - pts[0]
	var lay := (PI * 0.5 if kind == "volute" else 0.0) - reach.angle()
	for i in pts.size():
		pts[i] = pts[i].rotated(lay)
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var k_size := float(p.size) * 0.01 / maxf(maxf(hi.x - lo.x, hi.y - lo.y), 1e-6)
	var mid := (lo + hi) * 0.5
	var spine: Array = []
	for q in pts:
		var w := (q - mid) * k_size
		spine.append(Vector3(-w.x if bool(p.flip) else w.x, w.y, 0.0))
	# its outline at each point: across the front and through it, thinning into a curl; which of the sweep's two axes lies in the
	# picture's plane is the one its frame starts with ([method _sweep]: the thing's x, or its z for a path that starts along x)
	var t0 := ((spine[1] as Vector3) - (spine[0] as Vector3)).normalized()
	var flat_first := absf(t0.dot(Vector3.RIGHT)) < 0.9
	var square := String(p.section) == "square"
	var m := 4 if square else 12
	var rings: Array = []
	for i in spine.size():
		var thin := 1.0 - float(p.taper) * smoothstep(0.0, 1.0, into[i])
		var across := float(p.width) * 0.005 * thin
		var through := float(p.depth) * 0.005 * thin
		var ring: Array = []
		for j in m:
			var a := TAU * (float(j) + (0.5 if square else 0.0)) / float(m)
			var q := Vector2(cos(a), sin(a))
			if square:
				q = Vector2(signf(q.x), signf(q.y))
			ring.append(Vector2(q.x * across, q.y * through) if flat_first else Vector2(q.x * through, q.y * across))
		rings.append(ring)
	var none := PackedByteArray()
	none.resize(spine.size())
	var sharp := PackedByteArray()
	sharp.resize(m)
	if square:
		sharp.fill(1)
	var hollow := PackedFloat32Array()
	hollow.resize(spine.size())
	var g := _sweep(spine, none, rings, sharp, hollow)
	# a bud at each eye
	var r := float(p.bud) * 0.005
	if r > 0.0:
		var eyes: Array = [spine[spine.size() - 1]]
		if kind != "volute":
			eyes.append(spine[0])
		for e: Variant in eyes:
			_bud(g, e, r)
	return g


## A ball of radius [param r] (meters) at [param at], onto [param g].
static func _bud(g: Tris, at: Vector3, r: float) -> void:
	var rows := 8
	var segs := 14
	var on := func(i: int, j: int) -> Vector3:
		var th := PI * float(i) / float(rows)
		var ph := TAU * float(j) / float(segs)
		return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
	for i in rows:
		for j in segs:
			var a: Vector3 = on.call(i, j)
			var b: Vector3 = on.call(i + 1, j)
			var c: Vector3 = on.call(i + 1, j + 1)
			var d: Vector3 = on.call(i, j + 1)
			var f := float(i) / float(rows)
			g.quad(at + a * r, at + b * r, at + c * r, at + d * r, a, b, c, d, Vector2(0.5, f), Vector2(0.5, f), Vector2(0.5, f),
				Vector2(0.5, f), f, f, f, f)


# --- bones --------------------------------------------------------------------------------------

## A bone lying on its side along x, resting on its knobs: a shaft swept along a slight bow, flaring at its
## ends, and the knobs of its joints - built of the rods and balls every other thing is, in its own
## proportions, so a set dresser writes a kind and a length and never draws one.
static func _bone(p: PropPart, rng: RandomNumberGenerator) -> Tris:
	var L := float(p.length)
	var r := float(p.thickness) * 0.5
	var g := Tris.new()
	var shaft := func(from: Vector3, to: Vector3, bow: Vector3, flare: float, r0 := -1.0, r1 := -1.0) -> void:
		var path: Array = []
		var radii := PackedFloat32Array()
		for i in 9:
			var u := float(i) / 8.0
			path.append(from.lerp(to, u) + bow * sin(u * PI))
			var end := pow(absf(u - 0.5) * 2.0, 4.0)
			var base := lerpf(r0 if r0 > 0.0 else r, r1 if r1 > 0.0 else r, u)
			radii.append(base * (1.0 + flare * end))
		g.append(_tube(PropPart.of({"path": path, "rounds": PackedFloat32Array(), "radius": r, "radii": radii, "smooth": true,
			"wall": 0.0})))
	match String(p.kind):
		"femur":
			shaft.call(Vector3(-0.40 * L, r, 0.0), Vector3(0.40 * L, r, 0.0), Vector3(0.0, 0.0, 0.035 * L), 0.9)
			# the knee's two knuckles, the hip's ball on its neck and the knob beside it
			_knob(g, Vector3(0.43 * L, r * 1.1, 0.85 * r), Vector3(2.3, 2.1, 2.1) * r, rng)
			_knob(g, Vector3(0.43 * L, r * 1.1, -0.85 * r), Vector3(2.3, 2.1, 2.1) * r, rng)
			shaft.call(Vector3(-0.38 * L, r, 0.0), Vector3(-0.44 * L, r * 1.2, -2.0 * r), Vector3.ZERO, 0.2, r * 1.0, r * 0.9)
			_knob(g, Vector3(-0.45 * L, r * 1.3, -2.3 * r), Vector3.ONE * 2.5 * r, rng, 0.05)
			_knob(g, Vector3(-0.42 * L, r * 1.1, 0.7 * r), Vector3(2.0, 1.7, 1.7) * r, rng)
		"long":
			shaft.call(Vector3(-0.42 * L, r, 0.0), Vector3(0.42 * L, r, 0.0), Vector3(0.0, 0.0, 0.02 * L), 0.8)
			_knob(g, Vector3(-0.45 * L, r * 1.2, 0.2 * r), Vector3.ONE * 2.3 * r, rng, 0.08)
			_knob(g, Vector3(0.45 * L, r * 1.0, 0.6 * r), Vector3(1.7, 1.6, 1.6) * r, rng)
			_knob(g, Vector3(0.45 * L, r * 1.0, -0.6 * r), Vector3(1.7, 1.6, 1.6) * r, rng)
		"rib":
			# a flattened bar bowed round in an arc, lying flat, thinning toward its end
			var path: Array = []
			var radii := PackedFloat32Array()
			var R := L * 0.62
			for i in 13:
				var u := float(i) / 12.0
				var a := lerpf(-0.95, 0.95, u)
				path.append(Vector3(sin(a) * R, r * 0.5, R - cos(a) * R * 0.9))
				radii.append(r * lerpf(1.1, 0.55, u))
			var bar := _tube(PropPart.of({"path": path, "rounds": PackedFloat32Array(), "radius": r, "radii": radii,
				"smooth": true, "wall": 0.0}))
			_xf_append(g, bar, Transform3D(Basis().scaled(Vector3(1.0, 0.5, 1.0)), Vector3.ZERO))
			_knob(g, path[0] as Vector3, Vector3(1.6, 1.0, 1.6) * r, rng)
		"wishbone":
			for side: Variant in [-1.0, 1.0]:
				shaft.call(Vector3(-0.45 * L, r, 0.0), Vector3(0.45 * L, r, side * 0.42 * L), Vector3(0.0, 0.0, side * 0.04 * L),
					0.4)
				_knob(g, Vector3(0.46 * L, r * 0.9, side * 0.43 * L), Vector3.ONE * 2.0 * r, rng, 0.2)
			_knob(g, Vector3(-0.47 * L, r * 0.9, 0.0), Vector3(2.6, 1.4, 2.2) * r, rng, 0.2)
		_:
			# a small bone - a chicken's: thin, a little bent, its knobs uneven
			var bend := rng.randf_range(-0.05, 0.05) * L
			shaft.call(Vector3(-0.42 * L, r, 0.0), Vector3(0.42 * L, r, 0.0), Vector3(0.0, 0.0, bend), 0.7)
			_knob(g, Vector3(-0.45 * L, r * 1.1, 0.0), Vector3(2.4, 2.0, 2.2) * r, rng, 0.35)
			_knob(g, Vector3(0.45 * L, r * 1.1, 0.0), Vector3(2.6, 1.9, 2.6) * r, rng, 0.3)
	_rest(g)
	return g


## A knob of bone at [param c] (centimeters), of [param size], [param lumpy] as a joint's end is.
static func _knob(g: Tris, c: Vector3, size: Vector3, rng: RandomNumberGenerator, lumpy := 0.15) -> void:
	var b := _ball(size, lumpy, false, rng)
	_xf_append(g, b, Transform3D(Basis(), c * 0.01 - Vector3(0.0, size.y * 0.005, 0.0)))


## [param g] moved to rest: its lowest point on y = 0, its middle over the origin.
static func _rest(g: Tris) -> void:
	if g.v.is_empty():
		return
	var box := AABB(g.v[0], Vector3.ZERO)
	for q in g.v:
		box = box.expand(q)
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	for i in g.v.size():
		g.v[i] = g.v[i] + shift
	g.measure()


## A skull ([constant SKULLS]), facing +z and resting on its jaw: a sculpt ([constant SKULL_FORMS]) built as an
## agent's is ([method _sculpt]) - its openings holes right through, its sockets shut in and so darkened - and
## scaled to its length; a horned one's horns swept on.
static func _skull(p: PropPart, _rng: RandomNumberGenerator) -> Array:
	var kind := String(p.kind)
	var bone := _sculpt(PropPart.of({"strokes": _strokes(SKULL_FORMS[kind]), "mirror": true}))
	var k := float(p.length) / maxf(_bounds_of(bone).size.z * 100.0, 1e-3)
	if kind == "horned" and p.horns != "none":
		for side: Variant in [-1.0, 1.0]:
			bone.append(_horn(String(p["horns"]), side))
	var out := Tris.new()
	_xf_append(out, bone, Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO))
	# resting where the bone rests
	var box := _bounds_of(out)
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	for i in out.v.size():
		out.v[i] = out.v[i] + shift
		out.uv2[i] = Vector2(clampf(out.v[i].y / maxf(box.size.y, 1e-4), 0.0, 1.0), out.uv2[i].y)
	out.measure()
	return [{"geo": out}]


## A horn on side [param side] of a horned skull's poll (written in centimeters, built in meters, before the
## skull is scaled): straight, curved up and forward, or curled round as a ram's.
static func _horn(how: String, side: float) -> Tris:
	var path: Array = []
	var radii := PackedFloat32Array()
	# started inside the poll, so no end of it shows
	var root := Vector3(side * 6.4, 14.1, -8.6)
	match how:
		"straight":
			for i in 7:
				var u := float(i) / 6.0
				path.append(root + Vector3(side * 16.0 * u, 5.0 * u, -2.0 * u))
		"curled":
			# up off the poll, back, down beside the head and round forward under the ear, as a ram's
			for i in 17:
				var u := float(i) / 16.0
				var a := u * TAU * 0.95
				var rr := lerpf(6.0, 3.2, u)
				path.append(root + Vector3(side * (1.0 + 5.0 * u), sin(a) * rr, -(1.0 - cos(a)) * rr))
		_:
			for i in 9:
				var u := float(i) / 8.0
				path.append(root + Vector3(side * 15.0 * u, 2.0 * u + 9.0 * u * u, -2.5 * u + 7.0 * u * u))
	for i in path.size():
		var u := float(i) / float(path.size() - 1)
		radii.append(lerpf(2.6, 0.25, pow(u, 0.9)))
	return _tube(PropPart.of({"path": path, "rounds": PackedFloat32Array(), "radius": 2.0, "radii": radii, "smooth": true,
		"wall": 0.0}))


static func _bounds_of(g: Tris) -> AABB:
	if g.v.is_empty():
		return AABB()
	var box := AABB(g.v[0], Vector3.ZERO)
	for q in g.v:
		box = box.expand(q)
	return box


# --- sculpt ---------------------------------------------------------------------------------------

## A SCULPT's strokes made safe ([constant SHAPES]): each {points (centimeters), radii, size (a ball's, or
## zero), turn (a ball's, degrees), carve, blend (-1: chosen from its thickness), smooth} - [constant MAX_STROKES] strokes and
## [constant MAX_SCULPT_POINTS] points in all at most. A stroke with no point is dropped.
static func _strokes(v: Variant) -> Array:
	var out: Array = []
	var left := MAX_SCULPT_POINTS
	for s: Variant in (v if v is Array else []):
		if out.size() >= MAX_STROKES or left <= 0:
			break
		if not (s is Dictionary):
			continue
		var d: Dictionary = s
		var r0 := _num(d.get("radius"), 0.5, 0.02, MAX_SIZE * 0.5)
		var pts := PackedVector3Array()
		var radii := PackedFloat32Array()
		for q: Variant in (d["points"] as Array if d.get("points") is Array else []):
			if pts.size() >= mini(MAX_POINTS, left):
				break
			if not (q is Array) or (q as Array).size() < 3:
				continue
			var a: Array = q
			if not ((a[0] is float or a[0] is int) and (a[1] is float or a[1] is int) and (a[2] is float or a[2] is int)):
				continue
			pts.append(_vec3(a, Vector3.ZERO, MAX_SIZE))
			radii.append(_num(a[3], r0, 0.02, MAX_SIZE * 0.5) if a.size() > 3 else r0)
		if pts.is_empty():
			continue
		left -= pts.size()
		var size := Vector3.ZERO
		if pts.size() == 1 and d.get("size") is Array:
			size = _vec3(d["size"], Vector3.ONE * r0 * 2.0, MAX_SIZE, 0.04)
		elif pts.size() == 1 and (d.get("size") is float or d.get("size") is int):
			size = Vector3.ONE * _num(d["size"], r0 * 2.0, 0.04, MAX_SIZE)
		var turned := _vec3(d["turn"], Vector3.ZERO, 360.0) if pts.size() == 1 and d.get("turn") is Array else Vector3.ZERO
		out.append({"points": pts, "radii": radii, "size": size, "turn": turned, "carve": _flag(d.get("carve")),
			"blend": _num(d["blend"], 0.0, 0.0, 10.0) if (d.get("blend") is float or d.get("blend") is int) else -1.0,
			"smooth": _flag(d.get("smooth"), true)})
	return out


## A sculpt, built ([constant SHAPES] `sculpt`): its strokes as one surface ([method _carved]), in meters,
## each point carrying how shut in it is (uv2.y, [method _cavity]). The same sculpt is built once in a
## process ([method held]) and carved once on this machine ([method _carved_kept]): a skull is seconds of arithmetic, and a
## table builds its things at every launch and more than once in one.
static func _sculpt(p: PropPart) -> Tris:
	var mirror := bool(p.mirror)
	var made: Variant = held(hash(["sculpt", p.strokes, mirror, p.fine, p.shell]), func() -> Variant:
		return _carved_kept(p.strokes, mirror, p.fine, p.shell))
	var g := Tris.new()
	g.append(made)
	g.measure()
	return g


## A sculpt's surface ([method _carved] of its strokes), read from where it was kept ([member sculpt_root]) or carved and kept
## there: a file named for everything it is made from - its strokes, how they are cut, and this script's own text, so a sculpt
## carved by other code is never read. Carved and not kept where there is nowhere to keep it, or no text to name it by (a build
## shipped without its scripts' text). Any thread: a file is written whole ([Files]).
static func _carved_kept(strokes: Array, mirror: bool, fine: Variant, shell: Variant) -> Tris:
	var code := (load("res://src/world/props.gd") as Script).source_code
	if sculpt_root.is_empty() or code.is_empty():
		return _carved(_field_of(strokes, mirror, fine, shell))
	var path := sculpt_root.path_join(("%s|%d" % [var_to_str([strokes, mirror, fine, shell]), code.hash()]).md5_text()
		+ ".sculpt")
	var got: Variant = bytes_to_var(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else null
	if got is Dictionary:
		var d: Dictionary = got
		var v: Variant = d.get("v")
		var n: Variant = d.get("n")
		var uv: Variant = d.get("uv")
		var uv2: Variant = d.get("uv2")
		if v is PackedVector3Array and n is PackedVector3Array and uv is PackedVector2Array and uv2 is PackedVector2Array \
				and (n as PackedVector3Array).size() == (v as PackedVector3Array).size() \
				and (uv as PackedVector2Array).size() == (v as PackedVector3Array).size() \
				and (uv2 as PackedVector2Array).size() == (v as PackedVector3Array).size():
			var g := Tris.new()
			g.v = v
			g.n = n
			g.uv = uv
			g.uv2 = uv2
			g.measure()
			return g
	var made := _carved(_field_of(strokes, mirror, fine, shell))
	if Files.write_bytes(path, var_to_bytes({"v": made.v, "n": made.n, "uv": made.uv, "uv2": made.uv2})).is_empty():
		var by_age: Array = []
		for f in DirAccess.get_files_at(sculpt_root):
			if f.ends_with(".sculpt"):
				by_age.append([FileAccess.get_modified_time(sculpt_root.path_join(f)), f])
		by_age.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		for i in by_age.size() - SCULPTS_KEPT:
			Files.remove(sculpt_root.path_join(String((by_age[i] as Array)[1])))
	return made


## Where a process keeps its carved sculpts ([member sculpt_root]): the app's folder, and none for one run from tests/.
static func _sculpt_root() -> String:
	for a in OS.get_cmdline_args():
		if a.trim_prefix("res://").begins_with("tests/"):
			return ""
	return SCULPTS


## What [param make] makes, kept by [param key] in this process ([constant HELD_MOST] at most, the oldest let go), so what is
## built again of the same things is made once: a sculpt's surface, and a figure's pieces, skins and worn things
## ([FigureBuild], [FigureWear]). A key names what the made thing is made from, in full; what is kept is never changed by a
## reader. Any thread.
static func held(key: int, make: Callable) -> Variant:
	_kept_lock.lock()
	var got: Variant = _kept_made.get(key)
	_kept_lock.unlock()
	if got != null:
		return got
	var made: Variant = make.call()
	_kept_lock.lock()
	if _kept_made.size() >= HELD_MOST:
		_kept_made.erase(_kept_made.keys()[0])
	_kept_made[key] = made
	_kept_lock.unlock()
	return made


## A sculpt's field (centimeters; below 0 inside): its strokes in order, each melted into what came before it
## (`k`, centimeters: soft as clay smoothed over, 0 a crisp seam) or, carved, cut out of it - a carve cuts only
## what came before it. A rod is a run of tapered segments (a smooth one cut short along a curve through its
## points), a ball an ellipsoid. Mirrored, it is sampled at |x|, so what is drawn on the right is drawn on the
## left too (a stroke drawn wholly on the left is moved to the right, a ball's turn mirrored with it). A ball
## turned is sampled in its own axes. [param fine]: the cell asked ([method _cut_of]). Each stroke's bounds (`box`, its right
## side when mirrored), each segment's (`lo`, `hi`) and its thinnest (`thin`) are kept for what samples it.
## A sculpt's `shell` as kept: its strokes' surface pushed out `ease` (centimeters, 0-30) and made a skin `thickness` thick
## (0.05-10), cut by up to [constant SHELL_CUTS] `cuts` - each a plane through `at` (centimeters) taking away what lies the way
## `toward` points, held where it says `near` and `far` (segments, [method _segments]) to where the skin is nearer those
## than these - its cut edges rounded by `rim` (0-5). A cloth over a body, a vase's wall. Where it says a `top`
## (centimeters up), it HANGS below it: it falls straight from whatever of its strokes stands out above, between there and the
## top, widening by `flare` (0-1, centimeters out a centimeter fallen) - a skirt over both legs, a cloth over a table. Its
## `folds` ripple its ease round its upright middle, `count` of them `depth` centimeters deep, `sharp` (0-1) how creased each
## fold's inner edge is - a skirt's pleats, hair's locks. {} for none.
static func _shell_of(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	var cuts: Array = []
	for c: Variant in (d.get("cuts", []) as Array if d.get("cuts") is Array else []):
		if not (c is Dictionary) or cuts.size() >= SHELL_CUTS:
			continue
		var toward := _vec3((c as Dictionary).get("toward"), Vector3.ZERO, 1.0)
		if toward.length_squared() < 1e-6:
			continue
		var cut := {"at": _vec3((c as Dictionary).get("at"), Vector3.ZERO, MAX_SIZE * 100.0), "toward": toward.normalized()}
		# (a cut held to a part of the skin: where it is nearer the `near` bones than the `far` ones)
		var near := _segments((c as Dictionary).get("near"))
		if not near.is_empty():
			cut["near"] = near
			cut["far"] = _segments((c as Dictionary).get("far"))
		cuts.append(cut)
	var out := {"ease": _num(d.get("ease"), 1.0, 0.0, 30.0), "thickness": _num(d.get("thickness"), 0.4, 0.05, 10.0),
		"rim": _num(d.get("rim"), 0.2, 0.0, 5.0), "cuts": cuts}
	if d.get("top") is float or d.get("top") is int:
		out["top"] = _num(d["top"], 0.0, -MAX_SIZE * 100.0, MAX_SIZE * 100.0)
		out["flare"] = _num(d.get("flare"), 0.0, 0.0, 1.0)
	if d.get("folds") is Dictionary:
		var fd: Dictionary = d["folds"]
		var count := int(_num(fd.get("count"), 0.0, 0.0, float(SHELL_FOLDS)))
		var depth := _num(fd.get("depth"), 0.0, 0.0, 10.0)
		if count > 0 and depth > 0.0:
			out["folds"] = {"count": count, "depth": depth, "sharp": _num(fd.get("sharp"), 0.5, 0.0, 1.0)}
	return out


# Segments [param v] (`[[x, y, z], [x, y, z], ...]`, a pair a segment) as a flat list of their ends, centimeters.
static func _segments(v: Variant) -> PackedVector3Array:
	var out := PackedVector3Array()
	if not (v is Array):
		return out
	for i in range(0, (v as Array).size() - 1, 2):
		out.append(_vec3((v as Array)[i], Vector3.ZERO, MAX_SIZE * 100.0))
		out.append(_vec3((v as Array)[i + 1], Vector3.ZERO, MAX_SIZE * 100.0))
	return out


# How far [param q] is from the nearest of segments [param segs] ([method _segments]); INF for none.
static func _seg_dist(q: Vector3, segs: PackedVector3Array) -> float:
	var best := INF
	for i in range(0, segs.size() - 1, 2):
		best = minf(best, q.distance_to(Geometry3D.get_closest_point_to_segment(q, segs[i], segs[i + 1])))
	return best


static func _field_of(strokes: Array, mirror: bool, fine := 0.0, shell := {}) -> Dictionary:
	var A := PackedVector3Array()
	var B := PackedVector3Array()
	var RA := PackedFloat32Array()
	var RB := PackedFloat32Array()
	var LO := PackedVector3Array()
	var HI := PackedVector3Array()
	var carve := PackedByteArray()
	var ell := PackedByteArray()
	var K := PackedFloat32Array()
	var EC := PackedVector3Array()
	var ER := PackedVector3Array()
	var EB: Array[Basis] = []
	var list: Array = []
	# (how far a shell stands off its strokes: so much further each reaches)
	var out := float(shell["ease"]) + float(shell["thickness"]) if not shell.is_empty() else 0.0
	if shell.get("folds") is Dictionary:
		out += float((shell["folds"] as Dictionary).get("depth", 0.0))
	for s: Variant in strokes:
		var pts: PackedVector3Array = (s["points"] as PackedVector3Array).duplicate()
		var radii: PackedFloat32Array = s["radii"]
		var turn: Vector3 = (s as Dictionary).get("turn", Vector3.ZERO)
		if mirror:
			var right := false
			for q in pts:
				right = right or q.x >= 0.0
			if not right:
				for i in pts.size():
					pts[i] = Vector3(-pts[i].x, pts[i].y, pts[i].z)
				turn = Vector3(turn.x, -turn.y, -turn.z)
		var e := {"carve": bool(s["carve"]), "from": A.size(), "to": A.size()}
		var box := AABB()
		var thin := INF
		var size: Vector3 = s["size"]
		if pts.size() == 1:
			var r: Vector3 = size * 0.5 if size != Vector3.ZERO else Vector3.ONE * radii[0]
			var rot := Basis.from_euler(turn * (PI / 180.0)) if turn != Vector3.ZERO else Basis.IDENTITY
			# (its bounds: the box round it turned, round again)
			var reach := Vector3(absf(rot.x.x) * r.x + absf(rot.y.x) * r.y + absf(rot.z.x) * r.z,
				absf(rot.x.y) * r.x + absf(rot.y.y) * r.y + absf(rot.z.y) * r.z,
				absf(rot.x.z) * r.x + absf(rot.y.z) * r.y + absf(rot.z.z) * r.z)
			box = AABB(pts[0] - reach, reach * 2.0)
			thin = minf(r.x, minf(r.y, r.z))
			ell.append(1)
			EC.append(pts[0])
			ER.append(r)
			EB.append(rot.transposed())
		else:
			var line: Array = []
			for i in pts.size():
				line.append(Vector4(pts[i].x, pts[i].y, pts[i].z, radii[i]))
			if bool(s["smooth"]) and line.size() >= 3:
				var curved: Array = [line[0]]
				for i in line.size() - 1:
					for st in range(1, SCULPT_STEPS + 1):
						curved.append(_ccr(line[maxi(i - 1, 0)], line[i], line[i + 1], line[mini(i + 2, line.size() - 1)],
							float(st)
							/ float(SCULPT_STEPS)))
				line = curved
			for i in line.size() - 1:
				var a: Vector4 = line[i]
				var b: Vector4 = line[i + 1]
				var pa := Vector3(a.x, a.y, a.z)
				var pb := Vector3(b.x, b.y, b.z)
				var ra := maxf(a.w, 0.02)
				var rb := maxf(b.w, 0.02)
				A.append(pa)
				B.append(pb)
				RA.append(ra)
				RB.append(rb)
				var sb := AABB(pa, Vector3.ZERO).expand(pb).grow(maxf(ra, rb))
				LO.append(sb.position)
				HI.append(sb.end)
				box = sb if i == 0 else box.merge(sb)
				thin = minf(thin, minf(ra, rb))
			e["to"] = A.size()
			ell.append(0)
			EC.append(Vector3.ZERO)
			ER.append(Vector3.ONE)
			EB.append(Basis.IDENTITY)
		var k := float(s["blend"])
		if k < 0.0:
			k = thin * (0.1 if bool(e["carve"]) else 0.3)
		K.append(k)
		carve.append(1 if bool(e["carve"]) else 0)
		# (a blend reaches past a stroke by its width where the field is a true distance; an oval's is near one, so it is
		# kept for twice that, or the field steps where the stroke is left out - a seam along its box)
		e["box"] = box.grow(k * SCULPT_REACH + out)
		e["own"] = box
		e["thin"] = thin
		list.append(e)
	# (a stroke is read inside the blend of every stroke after it: it is kept wherever the widest of those blends reaches, or
	# a block meshed without it is meshed from another field - a seam along where it was left out)
	var widest := 0.0
	var reach := PackedFloat32Array()
	reach.resize(list.size())
	for si in range(list.size() - 1, -1, -1):
		widest = maxf(widest, K[si])
		reach[si] = widest * SCULPT_REACH
		list[si]["near"] = (list[si]["own"] as AABB).grow(reach[si] + out)
	# (hung, the cloth falls below its strokes and flares out: its bounds reach down as far as it can fall, and out by the flare)
	if shell.has("top"):
		var low := float(shell["top"]) - HANG_STEP * float(HANG_LOOKS)
		for e: Dictionary in list:
			low = minf(low, (e["box"] as AABB).position.y)
		var widen := float(shell.get("flare", 0.0)) * maxf(float(shell["top"]) - low, 0.0)
		for e: Dictionary in list:
			for key: String in ["box", "near"]:
				var b: AABB = e[key]
				if b.position.y < float(shell["top"]):
					e[key] = b.grow(widen).expand(Vector3(b.position.x, low, b.position.z))
	var planes := PackedVector3Array()
	var offs := PackedFloat32Array()
	var cut_near: Array[PackedVector3Array] = []
	var cut_far: Array[PackedVector3Array] = []
	for c: Dictionary in (shell.get("cuts", []) as Array):
		planes.append(c["toward"])
		offs.append((c["toward"] as Vector3).dot(c["at"]))
		cut_near.append(c.get("near", PackedVector3Array()))
		cut_far.append(c.get("far", PackedVector3Array()))
	return {"a": A, "b": B, "ra": RA, "rb": RB, "lo": LO, "hi": HI, "carve": carve, "ell": ell, "k": K, "reach": reach,
		"ec": EC, "er": ER, "eb": EB, "strokes": list, "mirror": mirror, "fine": fine, "out": out, "shell": shell.duplicate(true),
		"mid": _mid_of(list, mirror),
		"planes": planes, "offs": offs, "cut_near": cut_near, "cut_far": cut_far}


## Sculpt fields [param fields] ([method field_of]) as one thing's surface, and points [param pts] (centimeters) kept outside it:
## each nearer than [param margin] to it, or inside it, moved out along its slope to that far - what is worn over a body never
## sinks into it. Points are taken a block of [constant KEEP_BLOCK] centimeters at a time, each from the strokes near it alone.
static func kept_out(fields: Array, pts: PackedVector3Array, margin: float) -> PackedVector3Array:
	var out := pts.duplicate()
	var groups := {}
	for i in pts.size():
		var key := Vector3i((pts[i] / KEEP_BLOCK).floor())
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		var ids: PackedInt32Array = groups[key]
		ids.append(i)
		groups[key] = ids
	var h := 0.15
	for key: Vector3i in groups:
		var ids: PackedInt32Array = groups[key]
		var box := AABB(Vector3(key) * KEEP_BLOCK, Vector3.ONE * KEEP_BLOCK).grow(margin + h)
		var nears: Array = []
		for f: Dictionary in fields:
			var nr := _near(f, box)
			if not (nr[0] as PackedInt32Array).is_empty():
				nears.append([f, nr])
		if nears.is_empty():
			continue
		var p := PackedVector3Array()
		for i in ids:
			p.append(pts[i])
		var d := _union_at(nears, p)
		for j in ids.size():
			if d[j] >= margin:
				continue
			var q := p[j]
			var g := _union_at(nears, PackedVector3Array([q + Vector3.RIGHT * h, q - Vector3.RIGHT * h, q + Vector3.UP * h,
				q - Vector3.UP * h, q + Vector3.BACK * h, q - Vector3.BACK * h]))
			var n := Vector3(g[0] - g[1], g[2] - g[3], g[4] - g[5])
			if n.length_squared() < 1e-12:
				continue
			out[ids[j]] = q + n.normalized() * (margin - d[j])
	return out


# The least of several fields at points [param p]: [param nears] each [field, its strokes near the points].
static func _union_at(nears: Array, p: PackedVector3Array) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(p.size())
	d.fill(1e9)
	for fn: Array in nears:
		var got := _sample(fn[0] as Dictionary, fn[1] as Array, p)
		for i in p.size():
			d[i] = minf(d[i], got[i])
	return d


## A sculpt's field from its strokes as written ([method _strokes]), mirrored across x where [param mirror] says: for
## [method kept_out]. {} for no stroke.
static func field_of(written: Array, mirror: bool) -> Dictionary:
	var strokes := _strokes(written)
	return _field_of(strokes, mirror) if not strokes.is_empty() else {}


# The upright middle of strokes [param list] seen from above (x, z; centimeters): x 0 where they are mirrored.
static func _mid_of(list: Array, mirror: bool) -> Vector2:
	var box := AABB()
	for i in list.size():
		var b: AABB = (list[i] as Dictionary)["box"]
		box = b if i == 0 else box.merge(b)
	var c := box.get_center()
	return Vector2(0.0 if mirror else c.x, c.z)


## Where a sculpt is, and how finely it is cut: [box (centimeters, both sides when mirrored), cell], the cell from its thinnest
## added stroke - fine enough for it, within [constant SCULPT_CELLS] across its longest side - or finer where its `fine` asks,
## within [constant SCULPT_FINE_MOST] across. A rod much thinner than a cell comes out broken ([method wrong] says so).
static func _cut_of(f: Dictionary) -> Array:
	var box := AABB()
	var any := false
	var thin := INF
	for e: Variant in f["strokes"]:
		if bool(e["carve"]):
			continue
		var b: AABB = e["box"]
		if bool(f["mirror"]):
			b = b.merge(AABB(Vector3(-b.end.x, b.position.y, b.position.z), b.size))
		box = b if not any else box.merge(b)
		any = true
		thin = minf(thin, float(e["thin"]))
	if not any:
		return [AABB(), 0.0]
	var longest := box.get_longest_axis_size()
	var cell := clampf(thin * 0.8, longest / SCULPT_CELLS.y, longest / SCULPT_CELLS.x)
	var fine := float(f.get("fine", 0.0))
	if fine > 0.0 and fine < cell:
		cell = maxf(fine, longest / SCULPT_FINE_MOST)
	# (a skin is cut fine enough to hold both its faces, within the most cells a sculpt is cut in; where that is not fine
	# enough, it is made as thick as it must be)
	var sh: Dictionary = f.get("shell", {})
	if not sh.is_empty():
		cell = maxf(minf(cell, float(sh["thickness"]) / SHELL_CELLS), minf(cell, longest / SCULPT_CELLS.y))
		sh["thickness"] = maxf(float(sh["thickness"]), cell * SHELL_CELLS)
	return [box, cell]


## The finest a sculpt part ([method _sanitize_part]) is cut, centimeters (0 for none), and each of its
## strokes' thinnest - what [method wrong] warns of before it is built.
static func sculpt_cut(p: PropPart) -> Dictionary:
	var f := _field_of(p.strokes, bool(p.mirror), p.fine, p.shell)
	var thin: Array = []
	for e: Variant in f["strokes"]:
		thin.append(INF if bool(e["carve"]) else float(e["thin"]))
	return {"cell": float(_cut_of(f)[1]), "thin": thin}


## The strokes near [param box] (centimeters): [ids, segments] - each stroke's place in the list whose bounds
## reach it, grown by the widest blend of any stroke after it (each reads it that far), and for a rod the segments of
## it that do. Mirrored, the box is folded onto the right side. The field from them equals the field of every stroke.
static func _near(f: Dictionary, box_in: AABB) -> Array:
	var box := box_in.grow(float(f.get("out", 0.0)))
	var sh: Dictionary = f.get("shell", {})
	if sh.has("top") and box.position.y < float(sh["top"]):
		var reach := float(sh.get("flare", 0.0)) * (float(sh["top"]) - box.position.y)
		box = box.grow(reach).expand(Vector3(box.position.x, float(sh["top"]), box.position.z))
	var lo := box.position
	var hi := box.end
	if bool(f["mirror"]):
		var x0 := 0.0 if lo.x <= 0.0 and hi.x >= 0.0 else minf(absf(lo.x), absf(hi.x))
		var x1 := maxf(absf(lo.x), absf(hi.x))
		lo.x = x0
		hi.x = x1
	var folded := AABB(lo, hi - lo)
	var ids := PackedInt32Array()
	var segs: Array = []
	var LO: PackedVector3Array = f["lo"]
	var HI: PackedVector3Array = f["hi"]
	var reach: PackedFloat32Array = f["reach"]
	var list: Array = f["strokes"]
	for si in list.size():
		var e: Dictionary = list[si]
		if not (e["near"] as AABB).intersects(folded):
			continue
		var mine := PackedInt32Array()
		var g := reach[si]
		for j in range(int(e["from"]), int(e["to"])):
			if LO[j].x - g <= hi.x and HI[j].x + g >= lo.x and LO[j].y - g <= hi.y and HI[j].y + g >= lo.y \
					and LO[j].z - g <= hi.z and HI[j].z + g >= lo.z:
				mine.append(j)
		if int(e["to"]) > int(e["from"]) and mine.is_empty():
			continue
		ids.append(si)
		segs.append(mine)
	return [ids, segs]


## The field at each of [param pts] (centimeters), from the strokes [param near] ([method _near]).
static func _sample(f: Dictionary, near: Array, pts: PackedVector3Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(pts.size())
	var ids: PackedInt32Array = near[0]
	var segs: Array = near[1]
	var A: PackedVector3Array = f["a"]
	var B: PackedVector3Array = f["b"]
	var RA: PackedFloat32Array = f["ra"]
	var RB: PackedFloat32Array = f["rb"]
	var carve: PackedByteArray = f["carve"]
	var ell: PackedByteArray = f["ell"]
	var K: PackedFloat32Array = f["k"]
	var EC: PackedVector3Array = f["ec"]
	var ER: PackedVector3Array = f["er"]
	var EB: Array[Basis] = f["eb"]
	var mirror := bool(f["mirror"])
	var sh: Dictionary = f.get("shell", {})
	var shelled := not sh.is_empty()
	var ease := float(sh.get("ease", 0.0))
	var half := float(sh.get("thickness", 0.0)) * 0.5
	var rim := float(sh.get("rim", 0.0))
	var planes: PackedVector3Array = f.get("planes", PackedVector3Array())
	var offs: PackedFloat32Array = f.get("offs", PackedFloat32Array())
	var cut_near: Array[PackedVector3Array] = f.get("cut_near", [] as Array[PackedVector3Array])
	var cut_far: Array[PackedVector3Array] = f.get("cut_far", [] as Array[PackedVector3Array])
	var fd: Dictionary = sh.get("folds", {})
	var fold_n := int(fd.get("count", 0))
	var fold_depth := float(fd.get("depth", 0.0))
	var fold_sharp := float(fd.get("sharp", 0.5))
	var mid: Vector2 = f.get("mid", Vector2.ZERO)
	var top := float(sh.get("top", -INF))
	var flare := float(sh.get("flare", 0.0))
	var hang := shelled and top > -INF
	for pi in pts.size():
		var q0 := pts[pi]
		if mirror:
			q0.x = absf(q0.x)
		# (hung, a point below the top is as far from the cloth as the nearest of the body straight above it, less the flare
		# for how far the cloth has fallen from there: the field at a few heights up to the top)
		# (the heights looked at are fixed under the top, so the field moves smoothly with the point: the point itself, then
		# the nearest of them above it)
		var looks := 1
		var first := 0
		var into := 1.0
		var capped := false
		if hang and q0.y < top:
			var above := ceili((top - q0.y) / HANG_STEP)
			looks = mini(above, HANG_LOOKS) + 1
			first = above - 1
			# (how far the point is into the step below the nearest height above it: that look comes in over the step, and on a
			# column longer than its looks the top one goes out over it - none all at once, which would terrace the cloth)
			into = clampf((top - HANG_STEP * float(first) - q0.y) / HANG_STEP, 0.0, 1.0)
			capped = above > HANG_LOOKS
		var best := 1e9
		for li in looks:
			var y := q0.y if li == 0 else top - HANG_STEP * float(first - (li - 1))
			var q := Vector3(q0.x, y, q0.z)
			var d := 1e9
			for ni in ids.size():
				var si := ids[ni]
				var s := 1e9
				if ell[si] == 1:
					# (an oval: [method _ell], written out - it is the hottest line a sculpt runs)
					var lq := EB[si] * (q - EC[si])
					var r: Vector3 = ER[si]
					var k1 := (lq / (r * r)).length()
					if k1 < 1e-9:
						s = -minf(r.x, minf(r.y, r.z))
					else:
						var k0 := (lq / r).length()
						s = k0 * (k0 - 1.0) / k1
				else:
					for j in (segs[ni] as PackedInt32Array):
						s = minf(s, _cone(q, A[j], B[j], RA[j], RB[j]))
				# (each melted into what came before it, or carved from it: [method _smin], written out)
				var k := K[si]
				var a := -d if carve[si] == 1 else d
				var m := minf(a, s)
				if k > 0.0:
					var h := clampf(0.5 + 0.5 * (s - a) / k, 0.0, 1.0)
					m = s + (a - s) * h - k * h * (1.0 - h)
				d = -m if carve[si] == 1 else m
			var term := d - flare * (y - q0.y)
			if li == 1:
				# (from as far off as the soft minimum ignores to none, evenly down the step)
				term += HANG_SOFT * (1.0 - into)
			if capped and li == looks - 1:
				term += HANG_SOFT * into / (1.0 - into + HANG_FADE)
			best = _smin(best, term, HANG_SOFT) if li > 0 else d
		var d := best
		var q := q0
		if shelled:
			# (the skin: as far off the surface as the ease - rippled round the middle by its folds - half the thickness either
			# way; then each cut, rounded by the rim)
			var e := ease
			if fold_n > 0:
				var wave := 0.5 - 0.5 * cos(float(fold_n) * atan2(q.z - mid.y, q.x - mid.x))
				e += fold_depth * pow(wave, 1.0 + 2.0 * fold_sharp)
			d = absf(d - e - half) - half
			for ci in planes.size():
				var cut_d := -_smin(-d, -(planes[ci].dot(q) - offs[ci]), rim)
				if ci < cut_near.size() and not cut_near[ci].is_empty():
					# (held to its part: whole where the point is nearer those bones, none where nearer the rest)
					var by := _seg_dist(q, cut_far[ci]) - _seg_dist(q, cut_near[ci])
					cut_d = lerpf(d, cut_d, smoothstep(-SHELL_CUT_SOFT, SHELL_CUT_SOFT, by))
				d = cut_d
		out[pi] = d
	return out


## The field on a grid: [param dims] points from [param origin], [param cell] apart (centimeters), sampled a
## block of [constant SCULPT_BLOCK] cells at a time from the strokes near the block alone. With [param band],
## only near the surface: a block whose middle is further from it than the block is wide is skipped, and in
## the rest only the pieces of [constant SCULPT_PIECE] cells the surface can reach are sampled - the points
## left NAN (sampled whole, a person's skull is 850,000 points). {vals,
## blocks: each sampled piece's first and last cells, six numbers a piece}.
static func _grid(f: Dictionary, origin: Vector3, cell: float, dims: Vector3i, band: bool) -> Dictionary:
	var vals := PackedFloat32Array()
	vals.resize(dims.x * dims.y * dims.z)
	vals.fill(NAN)
	var queued := PackedByteArray()
	queued.resize(vals.size())
	var blocks := PackedInt32Array()
	var cells := dims - Vector3i.ONE
	var reach := float(SCULPT_BLOCK) * cell * 0.5 * sqrt(3.0)
	var piece_reach := float(SCULPT_PIECE) * cell * 0.5 * sqrt(3.0)
	var sx := dims.x
	var sxy := dims.x * dims.y
	var per := SCULPT_BLOCK / SCULPT_PIECE
	for bz in ceili(float(cells.z) / float(SCULPT_BLOCK)):
		for by in ceili(float(cells.y) / float(SCULPT_BLOCK)):
			for bx in ceili(float(cells.x) / float(SCULPT_BLOCK)):
				var c0 := Vector3i(bx, by, bz) * SCULPT_BLOCK
				var c1 := (c0 + Vector3i.ONE * SCULPT_BLOCK).min(cells)
				var lo := origin + Vector3(c0) * cell
				var hi := origin + Vector3(c1) * cell
				var near := _near(f, AABB(lo, hi - lo).grow(cell))
				var pieces: Array = [[c0, c1]]
				if band:
					if (near[0] as PackedInt32Array).is_empty():
						continue
					# (a blend lifts the field off a distance by up to a quarter of its width, whatever the cell: so much
					# further a piece may be and still hold the surface)
					var lift := 0.0
					for si in (near[0] as PackedInt32Array):
						lift = maxf(lift, (f["k"] as PackedFloat32Array)[si] * 0.5)
					if absf(_sample(f, near, PackedVector3Array([(lo + hi) * 0.5]))[0]) > reach * SCULPT_SLACK + cell + lift:
						continue
					# the pieces of it the surface can reach
					var mids := PackedVector3Array()
					var spans: Array = []
					for pz in per:
						for py in per:
							for px in per:
								var p0 := c0 + Vector3i(px, py, pz) * SCULPT_PIECE
								if p0.x >= c1.x or p0.y >= c1.y or p0.z >= c1.z:
									continue
								var p1 := (p0 + Vector3i.ONE * SCULPT_PIECE).min(c1)
								mids.append(origin + (Vector3(p0) + Vector3(p1)) * 0.5 * cell)
								spans.append([p0, p1])
					var got := _sample(f, near, mids)
					pieces = []
					for i in spans.size():
						if absf(got[i]) <= piece_reach * SCULPT_SLACK + cell * 0.5 + lift:
							pieces.append(spans[i])
				var pts := PackedVector3Array()
				var idx := PackedInt32Array()
				for pc: Variant in pieces:
					var q0: Vector3i = pc[0]
					var q1: Vector3i = pc[1]
					for k in range(q0.z, q1.z + 1):
						for j in range(q0.y, q1.y + 1):
							for i in range(q0.x, q1.x + 1):
								var id := i + sx * j + sxy * k
								if queued[id] == 0:
									queued[id] = 1
									pts.append(origin + Vector3(i, j, k) * cell)
									idx.append(id)
					blocks.append_array([q0.x, q0.y, q0.z, q1.x, q1.y, q1.z])
				var got := _sample(f, near, pts)
				for t in idx.size():
					vals[idx[t]] = got[t]
	return {"vals": vals, "blocks": blocks}


## A sculpt's surface ([method _field_of]), meters: the field sampled on a grid ([method _cut_of], [method
## _grid]), a point in every cell the surface passes through - the middle of where it crosses the cell's edges
## - and a face across every edge it crosses, joining the four cells round that edge (surface nets: what
## marching cubes makes, without its table, and as smooth), each point then slid onto the field ([method
## _slid]). Each point's normal is its faces' together; its uv2.y how shut in it is ([method _cavity]).
static func _carved(f: Dictionary) -> Tris:
	var g := Tris.new()
	var cut := _cut_of(f)
	var cell := float(cut[1])
	if cell <= 0.0:
		return g
	var box: AABB = cut[0]
	var origin := box.position - Vector3.ONE * cell * 2.0
	var dims := Vector3i((box.size / cell).ceil()) + Vector3i(5, 5, 5)
	var grid := _grid(f, origin, cell, dims, true)
	var vals: PackedFloat32Array = grid["vals"]
	var bl: PackedInt32Array = grid["blocks"]
	var cells := dims - Vector3i.ONE
	var sx := dims.x
	var sxy := dims.x * dims.y
	var csx := cells.x
	var csxy := cells.x * cells.y
	var at := PackedInt32Array()
	at.resize(cells.x * cells.y * cells.z)
	at.fill(-1)
	var verts := PackedVector3Array()
	var surf := PackedInt32Array()          # each point's cell: i, j, k
	var cv := PackedFloat32Array()
	cv.resize(8)
	for b in range(0, bl.size(), 6):
		for k in range(bl[b + 2], bl[b + 5]):
			for j in range(bl[b + 1], bl[b + 4]):
				for i in range(bl[b], bl[b + 3]):
					var p0 := i + sx * j + sxy * k
					cv[0] = vals[p0]
					cv[1] = vals[p0 + 1]
					cv[2] = vals[p0 + sx]
					cv[3] = vals[p0 + sx + 1]
					cv[4] = vals[p0 + sxy]
					cv[5] = vals[p0 + sxy + 1]
					cv[6] = vals[p0 + sxy + sx]
					cv[7] = vals[p0 + sxy + sx + 1]
					var inside := 0
					for c in 8:
						if cv[c] < 0.0:
							inside += 1
					if inside == 0 or inside == 8:
						continue
					var ci := i + csx * j + csxy * k
					if at[ci] >= 0:
						continue
					var sum := Vector3.ZERO
					var crossings := 0
					for e in range(0, 24, 2):
						var ca: int = _CUBE_EDGES[e]
						var cb: int = _CUBE_EDGES[e + 1]
						if (cv[ca] < 0.0) == (cv[cb] < 0.0):
							continue
						var t := cv[ca] / (cv[ca] - cv[cb])
						sum += (_CORNERS[ca] as Vector3).lerp(_CORNERS[cb], t)
						crossings += 1
					at[ci] = verts.size()
					verts.append(origin + (Vector3(i, j, k) + sum / float(crossings)) * cell)
					surf.append_array([i, j, k])
	# (a skin thinner than a few cells has its two faces in one cell's reach: the grid's slope there points either way)
	if float((f.get("shell", {}) as Dictionary).get("thickness", INF)) > cell * 3.0:
		verts = _slid(f, verts, surf, origin, cell, vals, dims)
	# The faces: across each edge from a cell's first corner that the surface crosses, wound so they face out
	var quads := PackedInt32Array()
	var acc := PackedVector3Array()
	acc.resize(verts.size())
	for vi in verts.size():
		var i := surf[vi * 3]
		var j := surf[vi * 3 + 1]
		var k := surf[vi * 3 + 2]
		if i == 0 or j == 0 or k == 0:
			continue
		var p0 := i + sx * j + sxy * k
		var inner := vals[p0] < 0.0
		var ci := i + csx * j + csxy * k
		for axis in 3:
			var p1 := p0 + (1 if axis == 0 else (sx if axis == 1 else sxy))
			if is_nan(vals[p1]) or (vals[p1] < 0.0) == inner:
				continue
			# the four cells round the edge, in order about it: a, a + u, a + u + w, a + w (u, w the other axes)
			var du := csx if axis == 0 else (csxy if axis == 1 else 1)
			var dw := csxy if axis == 0 else (1 if axis == 1 else csx)
			var q := [at[ci - du - dw], at[ci - dw], at[ci], at[ci - du]]
			if q.has(-1):
				continue
			if not inner:
				q.reverse()
			quads.append_array(q)
			var n := (verts[q[1]] - verts[q[0]]).cross(verts[q[3]] - verts[q[0]]) \
				+ (verts[q[2]] - verts[q[1]]).cross(verts[q[3]] - verts[q[1]])
			for c in 4:
				acc[q[c]] += n
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for vi in verts.size():
		normals[vi] = acc[vi].normalized() if acc[vi].length() > 1e-9 else Vector3.UP
	normals = field_normals(f, verts, normals, cell * SCULPT_BLOCK, cell * 0.05)
	var cave := _cavity(f, verts, normals, cell)
	var lo_y := box.position.y
	var span := maxf(box.size.y, 1e-3)
	var pm := PackedVector3Array()
	var tv := PackedVector2Array()
	var sv := PackedVector2Array()
	for vi in verts.size():
		var p := verts[vi]
		pm.append(p * 0.01)
		tv.append(Vector2(atan2(p.x, p.z) / TAU + 0.5, (p.y - lo_y) / span))
		sv.append(Vector2(clampf((p.y - lo_y) / span, 0.0, 1.0), cave[vi]))
	# each quad as two triangles across its shorter diagonal, written straight in - wound as [method Tris.tri]
	# winds them: the quads face out, and Godot's fronts are clockwise
	var tri := PackedInt32Array()
	for qi in range(0, quads.size(), 4):
		var o := 0 if (verts[quads[qi]] - verts[quads[qi + 2]]).length_squared() \
			<= (verts[quads[qi + 1]] - verts[quads[qi + 3]]).length_squared() else 1
		var a := quads[qi + o]
		var b := quads[qi + o + 1]
		var c := quads[qi + (o + 2) % 4]
		var d := quads[qi + (o + 3) % 4]
		tri.append_array([a, c, b, a, d, c])
	for i in tri:
		g.v.append(pm[i])
		g.n.append(normals[i])
		g.uv.append(tv[i])
		g.uv2.append(sv[i])
	g.measure()
	return g


## The field [param f]'s slope at each of [param pts] (centimeters) as a normal: differences [param h] centimeters wide -
## forward, or [param central] (twice the samples, true on a curve), the points taken a block [param block] centimeters wide
## at a time from the strokes near it. Where the slope is flat or turns against [param fallback] (a skin thinner than its
## cells, its point between its two faces) that normal is kept. A surface's light then follows its strokes, not the facets of
## whatever meshed it.
static func field_normals(f: Dictionary, pts: PackedVector3Array, fallback: PackedVector3Array, block: float, h: float,
		central := false) -> PackedVector3Array:
	var out := fallback.duplicate()
	var groups := {}
	for i in pts.size():
		var key := Vector3i((pts[i] / block).floor())
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		var ids: PackedInt32Array = groups[key]
		ids.append(i)
		groups[key] = ids
	var per := 6 if central else 4
	var steps := PackedVector3Array([Vector3(h, 0, 0), Vector3(-h, 0, 0), Vector3(0, h, 0), Vector3(0, -h, 0),
		Vector3(0, 0, h), Vector3(0, 0, -h)]) if central else PackedVector3Array([Vector3.ZERO, Vector3(h, 0, 0),
		Vector3(0, h, 0), Vector3(0, 0, h)])
	for key: Vector3i in groups:
		var ids: PackedInt32Array = groups[key]
		var near := _near(f, AABB(Vector3(key) * block, Vector3.ONE * block).grow(h * 2.0))
		if (near[0] as PackedInt32Array).is_empty():
			continue
		var q := PackedVector3Array()
		q.resize(ids.size() * per)
		for t in ids.size():
			for k in per:
				q[t * per + k] = pts[ids[t]] + steps[k]
		var d := _sample(f, near, q)
		for t in ids.size():
			var o := t * per
			var g := Vector3(d[o] - d[o + 1], d[o + 2] - d[o + 3], d[o + 4] - d[o + 5]) if central \
				else Vector3(d[o + 1] - d[o], d[o + 2] - d[o], d[o + 3] - d[o])
			if g.length_squared() < 1e-14:
				continue
			g = g.normalized()
			if g.dot(fallback[ids[t]]) > 0.0:
				out[ids[t]] = g
	return out


## Points [param verts] (centimeters, each in the cell [param surf] names, three numbers a point, of the grid
## [param vals] of [param dims] points from [param origin] [param cell] apart) slid onto the field [param f]:
## one step along the grid's slope by how far off the field it is, at most half a cell. A point of surface nets
## is the middle of its cell's crossings, so a curve's points sit inside it and a crease is rounded off; slid,
## they lie on the field as it is. The field is sampled once a point, a block of [constant SCULPT_BLOCK] cells at
## a time from the strokes near it. The points slid (a packed array is a copy).
static func _slid(f: Dictionary, verts: PackedVector3Array, surf: PackedInt32Array, origin: Vector3, cell: float,
		vals := PackedFloat32Array(), dims := Vector3i.ZERO) -> PackedVector3Array:
	var by_block := {}
	for vi in verts.size():
		var key := Vector3i(surf[vi * 3], surf[vi * 3 + 1], surf[vi * 3 + 2]) / SCULPT_BLOCK
		if not by_block.has(key):
			by_block[key] = []
		(by_block[key] as Array).append(vi)
	var h := cell * 0.25
	var on_grid := not vals.is_empty()
	var sx := dims.x
	var sxy := dims.x * dims.y
	for key: Vector3i in by_block:
		var ids := PackedInt32Array(by_block[key] as Array)
		var lo := origin + Vector3(key * SCULPT_BLOCK) * cell
		var near := _near(f, AABB(lo, Vector3.ONE * cell * SCULPT_BLOCK).grow(cell * 2.0))
		if (near[0] as PackedInt32Array).is_empty():
			continue
		var per := 1 if on_grid else 4
		var pts := PackedVector3Array()
		for vi in ids:
			var v := verts[vi]
			pts.append(v)
			if not on_grid:
				pts.append_array([v + Vector3(h, 0, 0), v + Vector3(0, h, 0), v + Vector3(0, 0, h)])
		var got := _sample(f, near, pts)
		for t in ids.size():
			var vi := ids[t]
			var d := got[t * per]
			var g := Vector3.ZERO
			if on_grid:
				# the slope of the grid's corners round the point's cell, as trilinear sampling has it there
				var i := surf[vi * 3]
				var j := surf[vi * 3 + 1]
				var k := surf[vi * 3 + 2]
				var p0 := i + sx * j + sxy * k
				var u := (verts[vi] - origin) / cell - Vector3(i, j, k)
				var c := [vals[p0], vals[p0 + 1], vals[p0 + sx], vals[p0 + sx + 1], vals[p0 + sxy], vals[p0 + sxy + 1],
					vals[p0 + sxy + sx], vals[p0 + sxy + sx + 1]]
				if c.any(func(x: float) -> bool: return is_nan(x)):
					continue
				var x0 := lerpf(c[0], c[2], u.y)
				var x1 := lerpf(c[1], c[3], u.y)
				var x2 := lerpf(c[4], c[6], u.y)
				var x3 := lerpf(c[5], c[7], u.y)
				g.x = lerpf(x1 - x0, x3 - x2, u.z)
				g.y = lerpf(lerpf(c[2] - c[0], c[3] - c[1], u.x), lerpf(c[6] - c[4], c[7] - c[5], u.x), u.z)
				g.z = lerpf(lerpf(c[4], c[5], u.x) - lerpf(c[0], c[1], u.x), lerpf(c[6], c[7], u.x) - lerpf(c[2], c[3], u.x), u.y)
				g /= cell
			else:
				g = Vector3(got[t * 4 + 1] - d, got[t * 4 + 2] - d, got[t * 4 + 3] - d) / h
			var g2 := g.length_squared()
			if g2 < 1e-6:
				continue
			var step := -g * (d / g2)
			if step.length() > cell * 0.5:
				step = step.normalized() * cell * 0.5
			verts[vi] += step
	return verts


## How shut in each of [param pts] is (0 open, 1 deep in a hollow), with [param normals]: the field looked up
## a few steps out from it along its normal, on a grid three cells to one of the surface's - a point the
## surface stays close to as it steps out (a socket's floor, a groove, the hollow under an arch) sees less of
## the room. What the material darkens and takes the room's light from ([code]prop.gdshader[/code]).
static func _cavity(f: Dictionary, pts: PackedVector3Array, normals: PackedVector3Array, cell: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(pts.size())
	var cut := _cut_of(f)
	var box: AABB = cut[0]
	var c3 := cell * 3.0
	var origin := box.position - Vector3.ONE * c3 * 3.0
	var dims := Vector3i((box.size / c3).ceil()) + Vector3i(7, 7, 7)
	var vals: PackedFloat32Array = _grid(f, origin, c3, dims, false)["vals"]
	# out along the normal, then leaning 50 degrees off it four ways: a well's wall faces across the well, and
	# only a look up and down it finds the walls round it
	var steps := [[3.0, 0.2], [6.0, 0.2]]
	var leaned := [[10.0, 0.08], [20.0, 0.07]]
	for i in pts.size():
		var n := normals[i]
		var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := n.cross(t1)
		var occ := 0.0
		for st: Variant in steps:
			var h := float(st[0]) * cell
			var d := _trilinear(vals, dims, (pts[i] + n * h - origin) / c3)
			occ += float(st[1]) * clampf(1.0 - d / h, 0.0, 1.0)
		for st: Variant in leaned:
			var h := float(st[0]) * cell
			for dir: Variant in [t1, -t1, t2, -t2]:
				# against how far it would stand off a flat surface: a dome's leaning look is open
				var d := _trilinear(vals, dims, (pts[i] + (n * 0.64 + (dir as Vector3) * 0.77) * h - origin) / c3)
				occ += float(st[1]) * clampf(1.0 - d / (0.64 * h), 0.0, 1.0)
		out[i] = clampf(occ * 1.3, 0.0, 1.0)
	return out


static func _trilinear(vals: PackedFloat32Array, dims: Vector3i, g: Vector3) -> float:
	var b := Vector3i(g.floor()).clamp(Vector3i.ZERO, dims - Vector3i(2, 2, 2))
	var t := (g - Vector3(b)).clamp(Vector3.ZERO, Vector3.ONE)
	var sx := dims.x
	var sxy := dims.x * dims.y
	var p := b.x + sx * b.y + sxy * b.z
	var x00 := lerpf(minf(vals[p], 1e3), minf(vals[p + 1], 1e3), t.x)
	var x10 := lerpf(minf(vals[p + sx], 1e3), minf(vals[p + sx + 1], 1e3), t.x)
	var x01 := lerpf(minf(vals[p + sxy], 1e3), minf(vals[p + sxy + 1], 1e3), t.x)
	var x11 := lerpf(minf(vals[p + sxy + sx], 1e3), minf(vals[p + sxy + sx + 1], 1e3), t.x)
	return lerpf(lerpf(x00, x10, t.y), lerpf(x01, x11, t.y), t.z)


## The distance from [param q] to an oval of half-widths [param r] about the origin: Inigo Quilez's bound, k0 (k0 - 1) / k1
## (k0 = |q / r|, k1 = |q / r^2|), true at the surface and close to it either side - so an oval's relief and its blends
## stand where they are drawn, and a shell's ease is measured as a distance.
static func _ell(q: Vector3, r: Vector3) -> float:
	var k0 := (q / r).length()
	var k1 := (q / (r * r)).length()
	if k1 < 1e-9:
		return -minf(r.x, minf(r.y, r.z))
	return k0 * (k0 - 1.0) / k1


## The distance from [param q] to a round cone: two balls (radius [param ra] at [param a], [param rb] at [param b])
## and the cone touching both - exact (Inigo Quilez's), so a rod of them is smooth through its joints.
static func _cone(q: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ba := b - a
	var l2 := ba.dot(ba)
	var rr := ra - rb
	var a2 := l2 - rr * rr
	var pa := q - a
	if l2 < 1e-12 or a2 <= 1e-9:
		# one ball inside the other
		return minf(pa.length() - ra, (q - b).length() - rb)
	var il2 := 1.0 / l2
	var y := pa.dot(ba)
	var z := y - l2
	var x2 := (pa * l2 - ba * y).length_squared()
	var y2 := y * y * l2
	var z2 := z * z * l2
	var k := signf(rr) * rr * rr * x2
	if signf(z) * a2 * z2 > k:
		return sqrt(x2 + z2) * il2 - rb
	if signf(y) * a2 * y2 < k:
		return sqrt(x2 + y2) * il2 - ra
	return (sqrt(x2 * a2 * il2) + y * rr) * il2 - ra


static func _smin(a: float, b: float, k: float) -> float:
	if k <= 0.0:
		return minf(a, b)
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


# --- strands --------------------------------------------------------------------------------------

## A strand: its centerline as it lies ([method strand_line]), and what is built along it - a rope's twisted strands, a cord, a
## wire, a vine and its leaves, beads on a thread, a chain's links.
static func _strand(p: PropPart, rng: RandomNumberGenerator) -> Array:
	var line := strand_line(p, rng)
	var out := _strand_body(p, rng, line)
	if not out.is_empty() and not p.bulbs.is_empty():
		out.append_array(_bulbs(p, line, rng))
	return out


## What is built along a strand's centerline [param line] ([method _strand]), its bulbs apart.
static func _strand_body(p: PropPart, rng: RandomNumberGenerator, line: PackedVector3Array) -> Array:
	var t := float(p.thickness) * 0.01
	var n := line.size()
	if n < 2:
		return []
	var kind := String(p.kind)
	var none := PackedByteArray()
	none.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	var spine: Array = Array(line)
	match kind:
		"beads", "chain":
			var g := Tris.new()
			var along := _lengths(spine)
			if kind == "beads":
				# the thread, then a bead every bead's width along it
				g.append(_sweep(spine, none, _rings_of(n, t * 0.1, 8), _sharp(8), hollow))
				# A bead as fine as it is seen: a small one is a few pixels across, so a fine chain's beads are not each a whole
				# 18 by 32 sphere (the strand would pass its cap half way along)
				var bead := _ball(Vector3.ONE * t * 100.0, 0.08, false, rng,
					clampf(t / (float((STRANDS["beads"] as Dictionary)["thickness"]) * 0.01), 0.35, 1.0))
				var each := t * 1.08
				var s := each * 0.5
				while s < along[along.size() - 1] and g.v.size() < 400000:
					var at := _at_length(spine, along, s)
					_xf_append(g, bead, Transform3D(Basis(), (at[0] as Vector3) - Vector3(0.0, t * 0.5, 0.0)))
					s += each
			else:
				var R := t * 0.36
				var wire := t * 0.13
				# A link as fine as it is seen, as a bead is (a fine chain's links are not each a whole 64 by 12 ring) - and past
				# the 360 links a thick chain stops at, a fine one goes on to the strand's cap
				var fine := clampf(t / (float((STRANDS["chain"] as Dictionary)["thickness"]) * 0.01), 0.2, 1.0)
				var link := _ring(R, wire, 360.0, fine)
				link.lift(-wire)
				var pitch := (2.0 * R - wire) * 1.45
				var s := pitch * 0.5
				var k := 0
				while s < along[along.size() - 1] and (k < 360 or (fine < 1.0 and g.v.size() + link.v.size() < 400000)):
					var at := _at_length(spine, along, s)
					var tan: Vector3 = at[1]
					var side := tan.cross(Vector3.UP)
					side = side.normalized() if side.length() > 1e-4 else Vector3.RIGHT
					var up := side.cross(tan).normalized()
					# every other link stands on edge, turned a quarter round its way
					var b := Basis(tan * 1.45, up, side) if k % 2 == 0 else Basis(tan * 1.45, side, -up)
					# a flat one lies on what is under it; one on edge stands on it
					var lift := Vector3.ZERO if k % 2 == 1 else -up * (t * 0.5 - wire)
					_xf_append(g, link, Transform3D(b, (at[0] as Vector3) + lift))
					s += pitch
					k += 1
			g.measure()
			return [{"geo": g}]
		"rope":
			# Three strands laid round each other: a three-lobed section turning along it, a full turn every
			# few widths
			var rings: Array = []
			var along := _lengths(spine)
			for i in n:
				var ph := TAU * along[i] / maxf(t * 3.4, 1e-4)
				var ring: Array = []
				for j in 18:
					var a := TAU * float(j) / 18.0
					ring.append(Vector2(cos(a), sin(a)) * t * 0.5 * (0.84 + 0.16 * cos(3.0 * (a - ph))))
				rings.append(ring)
			var g := _sweep(spine, none, rings, _sharp(18), hollow)
			g.measure()
			return [{"geo": g}]
		"vine":
			var radii: Array = []
			for i in n:
				radii.append(t * 0.5 * lerpf(1.0, 0.45, pow(float(i) / float(n - 1), 2.0)))
			var rings: Array = []
			for i in n:
				rings.append(_circle(float(radii[i]), 10))
			var stem := _sweep(spine, none, rings, _sharp(10), hollow)
			stem.measure()
			var leaves := Tris.new()
			var along := _lengths(spine)
			var lf := float(p.leaf) * 0.01
			var each := lf * 0.85
			var s := each * 0.6
			var k := 0
			while s < along[along.size() - 1] - lf * 0.2 and k < 200:
				var at := _at_length(spine, along, s)
				var tan: Vector3 = at[1]
				var flat := Vector3(tan.x, 0.0, tan.z)
				var side := flat.cross(Vector3.UP).normalized() if flat.length() > 1e-3 else Vector3.RIGHT
				var sgn := 1.0 if k % 2 == 0 else -1.0
				var dir := (flat.normalized() * 0.6 + side * sgn * 0.8).normalized() if flat.length() > 1e-3 else side * sgn
				dir = (dir + Vector3.UP * rng.randf_range(-0.05, 0.12)).normalized()
				var xb := dir.cross(Vector3.UP).normalized()
				var yb := dir.cross(xb).normalized() * -1.0
				var size := Vector2(lf * 55.0, lf * 100.0) * rng.randf_range(0.8, 1.15)
				var leaf := Tris.new()
				_sheet(leaf, PropPart.of({"outline": "leaf", "points": [], "size": size, "bend": rng.randf_range(0.05, 0.3),
					"fold": rng.randf_range(0.1, 0.4), "thickness": 0.06}), Transform3D.IDENTITY)
				_xf_append(leaves, leaf, Transform3D(Basis(xb, yb, dir), (at[0] as Vector3) + side * sgn * float(radii[0]) * 0.6
					- Vector3(0.0, float(radii[0]) * 0.6, 0.0)))
				s += each * rng.randf_range(0.75, 1.25)
				k += 1
			leaves.measure()
			var own := String(p.leaves)
			if own.is_empty():
				stem.append(leaves)
				stem.measure()
				return [{"geo": stem}]
			return [{"geo": stem}, {"geo": leaves, "material": own}]
	var g := _sweep(spine, none, _rings_of(n, t * 0.5, 12 if kind != "wire" else 8), _sharp(12 if kind != "wire" else 8), hollow)
	g.measure()
	return [{"geo": g}]


## A string of lights' bulbs along strand [param p]'s centerline [param line] (meters; [method _sanitize_bulbs]): one every
## `every` centimeters from half that in, as big and shaped as it says - a round one or a drop hanging under the wire, a chip
## lying on it facing the thing's front - a piece for each material they take in turn, glowing `lit`; the first carries where the
## strand's lights stand (`lights`: `[at, material]`): one in the middle of each bulb, in its color, [constant BULB_LIGHTS] at
## most (past that, evenly among them).
static func _bulbs(p: PropPart, line: PackedVector3Array, rng: RandomNumberGenerator) -> Array:
	var b: Dictionary = p.bulbs
	var spine: Array = Array(line)
	var along := _lengths(spine)
	var total := along[along.size() - 1] if along.size() > 0 else 0.0
	var each := float(b["every"]) * 0.01
	var size := float(b["size"]) * 0.01
	var t := float(p.thickness) * 0.01
	var shape := String(b["shape"])
	var names: Array = b["materials"]
	if names.is_empty():
		names = [""]
	var dims := Vector3(size, size * 1.7, size) if shape == "drop" else Vector3(size, size, size * 0.35) if shape == "chip" \
		else Vector3.ONE * size
	var bulb := _ball(dims * 100.0, 0.0, shape == "chip", rng, clampf(size / 0.012, 0.35, 1.0))
	var geos: Array = []
	for _n: Variant in names:
		geos.append(Tris.new())
	var count := 0
	var spots: Array = []
	var s := each * 0.5
	while s < total and count < BULBS_MOST:
		var at := _at_length(spine, along, s)
		var mid: Vector3 = at[0]
		# (round and drop bulbs hang under the wire; a chip lies on it, facing the thing's front)
		mid += Vector3(0.0, 0.0, t * 0.5 + dims.z * 0.5) if shape == "chip" else Vector3(0.0, -(t * 0.5 + dims.y * 0.45), 0.0)
		_xf_append(geos[count % names.size()], bulb, Transform3D(Basis(), mid))
		spots.append([mid, String(names[count % names.size()])])
		s += each
		count += 1
	var out: Array = []
	for i in names.size():
		var g: Tris = geos[i]
		if g.v.is_empty():
			continue
		g.measure()
		var piece := {"geo": g, "lit": float(b["lit"])}
		if not String(names[i]).is_empty():
			piece["material"] = String(names[i])
		out.append(piece)
	if not out.is_empty() and not (b["light"] as Dictionary).is_empty() and not spots.is_empty():
		var lights: Array = []
		var n := mini(spots.size(), BULB_LIGHTS)
		for k in n:
			lights.append(spots[floori(float(k) * spots.size() / n)])
		(out[0] as Dictionary)["lights"] = lights
	return out


## A strand's centerline (meters): laid out flat as `lay` says ([method _strand_flat]), raised to rest on the
## cloth and on itself wherever it crosses ([method _strand_rest]) - and, draped over the table's edge, falling
## down past it ([method _draped]), when the table has given it its `ground`.
static func strand_line(p: PropPart, rng: RandomNumberGenerator) -> PackedVector3Array:
	var t := float(p.thickness) * 0.01
	if String(p.lay) == "hang":
		return _hung(p.path, float(p.sag) * 0.01, maxf(t * 0.5, 0.002))
	var flat := _strand_flat(p, rng)
	var ys := _strand_rest(flat, t)
	var out := PackedVector3Array()
	for i in flat.size():
		out.append(Vector3(flat[i].x, ys[i], flat[i].y))
	if String(p.lay) == "drape" and not p.ground.is_empty():
		out = _draped(out, p.ground, t)
	return out


## A strand hung from point to point of [param path] (centimeters, the thing's own space): between each two it sags [param sag]
## meters at the middle of each meter of the span - a parabola, as a light line hangs - across the span only, so it runs straight
## down a side. Points about [param ds] apart (meters), [constant STRAND_SAMPLES] at most.
static func _hung(path: Array, sag: float, ds: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var total := 0.0
	for i in range(1, path.size()):
		total += ((path[i] as Vector3) - (path[i - 1] as Vector3)).length() * 0.01
	var step := maxf(ds, total / float(STRAND_SAMPLES - 1))
	for i in range(1, path.size()):
		var a: Vector3 = (path[i - 1] as Vector3) * 0.01
		var b: Vector3 = (path[i] as Vector3) * 0.01
		var span := b - a
		var l := span.length()
		if l < 1e-5:
			continue
		var dir := span / l
		var down := Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
		var m := maxi(ceili(l / step), 1)
		for k in range(0 if out.is_empty() else 1, m + 1):
			var u := float(k) / float(m)
			out.append(a.lerp(b, u) + down * sag * l * 4.0 * u * (1.0 - u))
	return out


## The strand laid flat, as `lay` says - points evenly spaced along it (meters, x z).
static func _strand_flat(p: PropPart, rng: RandomNumberGenerator) -> PackedVector2Array:
	var t := float(p.thickness) * 0.01
	var L := float(p.length) * 0.01
	var loose := float(p.loose)
	var lay := String(p.lay)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = rng.randi()
	var pts := PackedVector2Array()
	var ds := maxf(t * 0.5, 0.002)
	if lay in ["path", "drape"]:
		var raw: Array = []
		var origin: Vector2 = (p.ground.get("origin", Vector2.ZERO)) if lay == "drape" \
			else Vector2.ZERO
		for q: Variant in p.path:
			raw.append(origin + (q as Vector2) * 0.01)
		var c := _curve(raw, PackedFloat32Array(), true, 12)
		var line := PackedVector2Array()
		for q: Variant in c["pts"]:
			line.append(q as Vector2)
		pts = _even(line, ds)
		# unkempt: it wanders off the line a little, as a dropped cord does
		if loose > 0.0 and pts.size() > 2:
			var along := 0.0
			var bent := PackedVector2Array()
			for i in pts.size():
				var tan := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
				var off := noise.get_noise_1d(along * 40.0) * loose * maxf(t * 3.0, 0.01)
				bent.append(pts[i] + tan.orthogonal() * off)
				along += ds
			pts = bent
		return pts
	var n := clampi(ceili(L / ds), 8, STRAND_SAMPLES)
	ds = L / float(n)
	var R := float(p.radius) * 0.01
	match lay:
		"coil":
			if R <= 0.0:
				R = clampf(0.1 * sqrt(L), t * 5.0, 0.26)
			var tail := int(float(n) * lerpf(0.06, 0.16, loose))
			var a := rng.randf() * TAU
			var mid := Vector2.ZERO
			var r := R
			var loop_left := TAU
			for i in n - tail:
				pts.append(mid + Vector2(cos(a), sin(a)) * r)
				var da := ds / maxf(r, 1e-3)
				a += da
				loop_left -= da
				if loop_left <= 0.0:
					# each loop lands a little off the last, the more so the looser it was coiled
					loop_left = TAU
					mid += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * R * 0.06 * (0.3 + loose)
					r = R * (1.0 + rng.randf_range(-0.1, 0.1) * (0.3 + loose))
			_trail(pts, a + PI * 0.5, n - pts.size(), ds, noise, loose)
		"flemish":
			var a := rng.randf() * TAU
			var r0 := t * 1.5
			var grow := t * (1.02 + loose * 0.4) / TAU
			var r := r0
			var tail := int(float(n) * 0.06)
			for i in n - tail:
				pts.append(Vector2(cos(a), sin(a)) * (r + noise.get_noise_1d(a * 3.0) * loose * t * 0.6))
				var da := ds / maxf(r, 1e-3)
				a += da
				r += grow * da
			_trail(pts, a + PI * 0.5, n - pts.size(), ds, noise, loose)
		_:
			# A TANGLE: a wandering line that turns about and back on itself inside its radius
			if R <= 0.0:
				R = clampf(0.08 * sqrt(L), t * 4.0, 0.22)
			var at := Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)) * R
			var h := rng.randf() * TAU
			var bendy := lerpf(2.0, 7.0, loose) / R
			for i in n:
				pts.append(at)
				var k := noise.get_noise_1d(float(i) * ds / R * 18.0) * bendy
				var out := at.length() / R
				if out > 0.75:
					# turned back toward the middle, the harder the further out
					var back := wrapf(atan2(-at.y, -at.x) - h, -PI, PI)
					k += signf(back) * (out - 0.75) * 14.0 / R
				h += k * ds
				at += Vector2(cos(h), sin(h)) * ds
	return pts


## A loose end running on from where the coiling stopped: [param n] more points heading [param heading].
static func _trail(pts: PackedVector2Array, heading: float, n: int, ds: float, noise: FastNoiseLite, loose: float) -> void:
	var at := pts[pts.size() - 1] if not pts.is_empty() else Vector2.ZERO
	var h := heading
	for i in n:
		h += noise.get_noise_1d(float(i) * 2.0 + 77.0) * ds * lerpf(8.0, 25.0, loose)
		at += Vector2(cos(h), sin(h)) * ds
		pts.append(at)


## [param line] cut into points [param ds] apart along it.
static func _even(line: PackedVector2Array, ds: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if line.is_empty():
		return out
	out.append(line[0])
	var carry := 0.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var seg := a.distance_to(b)
		var s := ds - carry
		while s <= seg and out.size() < STRAND_SAMPLES:
			out.append(a.lerp(b, s / maxf(seg, 1e-9)))
			s += ds
		carry = seg - (s - ds)
	if out[out.size() - 1].distance_to(line[line.size() - 1]) > ds * 0.3:
		out.append(line[line.size() - 1])
	return out


## The height each point of a strand rests at (its middle, meters): on the cloth, or over whatever of
## itself it crosses - a round section of width [param t] riding on another - and easing up and down to it
## over a few widths, never a step.
static func _strand_rest(flat: PackedVector2Array, t: float) -> PackedFloat32Array:
	var n := flat.size()
	var ys := PackedFloat32Array()
	ys.resize(n)
	if n == 0:
		return ys
	var ds := flat[0].distance_to(flat[mini(1, n - 1)]) if n > 1 else t
	var skip := ceili(1.6 * t / maxf(ds, 1e-5)) + 1
	var slope := 0.45 * ds
	var cell := maxf(t, 1e-4)
	var grid := {}
	for i in n:
		var p := flat[i]
		var y := t * 0.5
		var c := Vector2i(floori(p.x / cell), floori(p.y / cell))
		for dx: Variant in [-1, 0, 1]:
			for dz: Variant in [-1, 0, 1]:
				for j: Variant in grid.get(c + Vector2i(dx, dz), []):
					if int(j) >= i - skip:
						continue
					var d := p.distance_to(flat[int(j)])
					if d < t:
						y = maxf(y, ys[int(j)] + sqrt(t * t - d * d))
		if i > 0:
			y = maxf(y, ys[i - 1] - slope)
		ys[i] = y
		var need := y - slope
		var k := i - 1
		while k >= 0 and ys[k] < need:
			ys[k] = need
			need -= slope
			k -= 1
		if not grid.has(c):
			grid[c] = []
		(grid[c] as Array).append(i)
	return ys


## A strand draped over the table's edge: where [param line] runs past the top ([param ground]'s `sdf`, its
## outward `normal`), it rolls over the edge and hangs straight down as far as it ran past - to the floor
## (`drop` below the top) at most, and on along the floor beyond that.
static func _draped(line: PackedVector3Array, ground: Dictionary, t: float) -> PackedVector3Array:
	var sdf: Callable = ground["sdf"]
	var normal: Callable = ground["normal"]
	var drop := float(ground.get("drop", 0.7))
	var rho := 0.012 + t * 0.5
	var clear := t * 0.5 + 0.012
	var out := PackedVector3Array()
	for q in line:
		var xz := Vector2(q.x, q.z)
		var d := float(sdf.call(xz))
		if d <= -rho:
			out.append(q)
			continue
		var nn: Vector2 = normal.call(xz)
		var e := xz - nn * d
		var u := d + rho
		if u <= rho * PI * 0.5:
			var th := u / rho
			var h := e - nn * rho + nn * (rho + clear) * sin(th)
			out.append(Vector3(h.x, q.y - rho + rho * cos(th), h.y))
			continue
		var rest := u - rho * PI * 0.5
		var y := q.y - rho - rest
		var h := e + nn * clear
		if y < -drop + t * 0.5:
			# on the floor, running on out from under the table
			h += nn * (-drop + t * 0.5 - y)
			y = -drop + t * 0.5
		out.append(Vector3(h.x, y, h.y))
	return out


## [param n] circles of radius [param r], [param m] points each.
static func _rings_of(n: int, r: float, m: int) -> Array:
	var ring := _circle(r, m)
	var out: Array = []
	for i in n:
		out.append(ring)
	return out


static func _circle(r: float, m: int) -> Array:
	var ring: Array = []
	for j in m:
		var a := TAU * float(j) / float(m)
		ring.append(Vector2(cos(a), sin(a)) * r)
	return ring


static func _sharp(m: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(m)
	return b


## Where [param s] (meters along [param spine], its lengths [param along]) is: `[point, tangent]`.
static func _at_length(spine: Array, along: PackedFloat32Array, s: float) -> Array:
	var i := clampi(along.bsearch(s), 1, along.size() - 1)
	var a: Vector3 = spine[i - 1]
	var b: Vector3 = spine[i]
	var f := clampf((s - along[i - 1]) / maxf(along[i] - along[i - 1], 1e-9), 0.0, 1.0)
	var tan := (b - a).normalized() if (b - a).length() > 1e-9 else Vector3.RIGHT
	return [a.lerp(b, f), tan]


## [param src] moved by [param xf] onto the end of [param dst] (its copies' marks left off: the part's own
## placing gives them).
static func _xf_append(dst: Tris, src: Tris, xf: Transform3D) -> void:
	var nb := xf.basis.inverse().transposed()
	var flip := xf.basis.determinant() < 0.0
	for i in src.v.size():
		var j := Tris._unwound(i) if flip else i
		dst.v.append(xf * src.v[j])
		dst.n.append((nb * src.n[j]).normalized())
		dst.uv.append(src.uv[j])
		dst.uv2.append(src.uv2[j])


## A SWEEP: an outline carried along [param spine] (meters). [param rings] holds each spine point's
## outline (Vector2s in meters, as many in each, all wound the same way), drawn across the path -
## its x across, its y the other way: the thing's x and z where the path runs up; the outline's
## frame is carried along the path without twisting. [param corner] marks the path's crisp corners,
## whose rings are mitered (laid in the plane halfway between the two directions and stretched
## across it, so the rod keeps its width round the bend instead of pinching); [param sharp] marks
## the outline's own corners, kept crisp along their length. A [param hollow] above 0 is the inner
## outline's size (as a part of the outer one) there: hollow and open, a pipe - otherwise solid,
## closed at both ends. Faces' normals come from the surface itself, so a twist or a flare shades
## as it is shaped.
static func _sweep(spine: Array, corner: PackedByteArray, rings: Array, sharp: PackedByteArray,
	hollow: PackedFloat32Array) -> Tris:
	var g := Tris.new()
	var n := spine.size()
	if n < 2:
		return g
	var m := (rings[0] as Array).size()
	var dirs: Array = []
	for i in n - 1:
		var dv: Vector3 = (spine[i + 1] as Vector3) - (spine[i] as Vector3)
		dirs.append(dv.normalized() if dv.length() > 1e-9 else (dirs[-1] if not dirs.is_empty() else Vector3.UP))
	var tans: Array = []
	for i in n:
		if i == 0:
			tans.append(dirs[0])
		elif i == n - 1:
			tans.append(dirs[n - 2])
		elif i < corner.size() and corner[i] == 1 and ((dirs[i - 1] as Vector3) + (dirs[i] as Vector3)).length() > 1e-3:
			tans.append(((dirs[i - 1] as Vector3) + (dirs[i] as Vector3)).normalized())
		else:
			var dv: Vector3 = (spine[i + 1] as Vector3) - (spine[i - 1] as Vector3)
			tans.append(dv.normalized() if dv.length() > 1e-9 else dirs[i])
	# The frame: across starts as the thing's x (its z for a path that starts along x) and is carried
	var t0: Vector3 = tans[0]
	var side := Vector3.RIGHT if absf(t0.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK
	side = (side - t0 * side.dot(t0)).normalized()
	var frames: Array = []
	for i in n:
		var t: Vector3 = tans[i]
		if i > 0:
			var prev: Vector3 = tans[i - 1]
			var ax := prev.cross(t)
			if ax.length() > 1e-6:
				side = side.rotated(ax.normalized(), prev.angle_to(t))
		side = (side - t * side.dot(t)).normalized()
		frames.append([side, side.cross(t).normalized()])
	var place := func(i: int, q: Vector2) -> Vector3:
		var f: Array = frames[i]
		var off: Vector3 = (f[0] as Vector3) * q.x + (f[1] as Vector3) * q.y
		if i > 0 and i < n - 1 and i < corner.size() and corner[i] == 1:
			var w: Vector3 = (dirs[i] as Vector3) - (dirs[i - 1] as Vector3)
			if w.length() > 1e-6:
				w = w.normalized()
				var c := maxf((tans[i] as Vector3).dot(dirs[i - 1]), 0.25)
				off += w * off.dot(w) * (1.0 / c - 1.0)
		return (spine[i] as Vector3) + off
	var outer: Array = []
	var inner: Array = []
	var is_hollow := false
	for i in n:
		var ring: Array = rings[i]
		var row := PackedVector3Array()
		var row_in := PackedVector3Array()
		var mid := Vector2.ZERO
		for q: Variant in ring:
			mid += q
		mid /= float(m)
		for k in m:
			row.append(place.call(i, ring[k]))
			if hollow[i] > 0.0:
				is_hollow = true
				row_in.append(place.call(i, mid + ((ring[k] as Vector2) - mid) * hollow[i]))
		outer.append(row)
		inner.append(row_in)
	var along := _lengths(spine)
	var total := maxf(along[n - 1], 1e-6)
	var around := PackedFloat32Array([0.0])
	for k in m:
		around.append(around[k] + ((rings[0] as Array)[(k + 1) % m] as Vector2).distance_to((rings[0] as Array)[k]))
	var perim := maxf(around[m], 1e-9)
	_sweep_skin(g, outer, tans, corner, sharp, along, total, around, perim, 1.0)
	if is_hollow:
		_sweep_skin(g, inner, tans, corner, sharp, along, total, around, perim, -1.0)
	for end: Variant in [0, n - 1]:
		var t: Vector3 = (tans[end] as Vector3) * (-1.0 if end == 0 else 1.0)
		var o: PackedVector3Array = outer[end]
		var v := float(end) / float(n - 1)
		if is_hollow:
			var ins: PackedVector3Array = inner[end]
			for k in m:
				var k2 := (k + 1) % m
				g.quad(o[k], o[k2], ins[k2], ins[k], t, t, t, t, Vector2(around[k] / perim, v), Vector2(around[k + 1] / perim, v),
					Vector2(around[k + 1] / perim, v), Vector2(around[k] / perim, v), v, v, v, v)
			continue
		# The end, closed: the outline cut into triangles - or fanned from the path, one that crosses itself
		var flat := PackedVector2Array()
		for q: Variant in rings[end]:
			flat.append(q)
		var tris := Geometry2D.triangulate_polygon(flat)
		if tris.is_empty():
			for k in m:
				tris.append_array([-1, k, (k + 1) % m])
		for j in range(0, tris.size() - 2, 3):
			var pa: Vector3 = spine[end] if tris[j] < 0 else o[tris[j]]
			g.tri(pa, o[tris[j + 1]], o[tris[j + 2]], t, t, t, Vector2(0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 0.5),
				Vector2(v, 0.0), Vector2(v, 0.0), Vector2(v, 0.0))
	var big := 0.0
	for ring: Variant in rings:
		var per := 0.0
		for k in m:
			per += ((ring as Array)[(k + 1) % m] as Vector2).distance_to((ring as Array)[k])
		big = maxf(big, per)
	g.girth = maxf(big * 100.0, 0.5)
	g.height = total * 100.0
	g.top = spine[n - 1]
	return g


## One skin of a sweep, its faces turned out ([param side] 1) or in (-1): a quad between each pair of
## rings, each corner's normal from the surface round it - from one side only across a crisp corner
## of the outline or the path. UV is (round the outline, along the path), and the second UV's x is
## how far along the path, which is where an ornament's band lies.
static func _sweep_skin(g: Tris, rows: Array, tans: Array, corner: PackedByteArray, sharp: PackedByteArray,
		along: PackedFloat32Array, total: float, around: PackedFloat32Array, perim: float, side: float) -> void:
	var n := rows.size()
	var m := (rows[0] as PackedVector3Array).size()
	var at := func(i: int, k: int) -> Vector3:
		return (rows[clampi(i, 0, n - 1)] as PackedVector3Array)[(k + m) % m]
	# a corner's normal, for the face beyond it in [param di] (+1 ahead along the path, -1 behind) and
	# [param dk] (+1 the next point round, -1 the one before)
	var normal := func(i: int, k: int, di: int, dk: int) -> Vector3:
		var crisp_i := i == 0 or i == n - 1 or (i < corner.size() and corner[i] == 1)
		var a: Vector3
		if crisp_i:
			a = (at.call(i + 1, k) - at.call(i, k)) if di > 0 else (at.call(i, k) - at.call(i - 1, k))
			if a.length() < 1e-9:
				a = (at.call(i + 1, k) - at.call(i - 1, k))
		else:
			a = at.call(i + 1, k) - at.call(i - 1, k)
		var b: Vector3
		if sharp[(k + m) % m] == 1:
			b = (at.call(i, k + 1) - at.call(i, k)) if dk > 0 else (at.call(i, k) - at.call(i, k - 1))
		else:
			b = at.call(i, k + 1) - at.call(i, k - 1)
		# every outline is wound the same way, so along x round is always out (a point - a tip - faces
		# along the path, out of the end it is nearer)
		var nn := a.cross(b) * side
		if nn.length() < 1e-12:
			return (tans[i] as Vector3) * (1.0 if i * 2 >= n else -1.0)
		return nn.normalized()
	for i in n - 1:
		var v0 := along[i] / total
		var v1 := along[i + 1] / total
		for k in m:
			var u0 := around[k] / perim
			var u1 := around[k + 1] / perim
			g.quad(at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k),
				normal.call(i, k, 1, 1), normal.call(i, k + 1, 1, -1), normal.call(i + 1, k + 1, -1, -1),
					normal.call(i + 1, k, -1, 1),
				Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), v0, v0, v1, v1)


## A sheet into [param g]: its outline (a named one, or `points`), its base at the origin and its
## length along +z, a little thickness, the tip curled up by `bend` and the sides lifted by
## `fold`; placed by [param xf].
## How a sheet lifts off its flat at [param x] across it and [param z] along it from its base (meters) - a [param w] by
## [param l] sheet whose tip curls up by [param bend] and whose sides lift by [param fold]: its top is that far over its
## thickness. What [method _sheet] builds, and what words written on it lie on ([SheetWriting]).
static func sheet_lift(x: float, z: float, w: float, l: float, bend: float, fold: float) -> float:
	var t := clampf(z / maxf(l, 1e-6), 0.0, 1.0)
	var s := clampf(x / maxf(w * 0.5, 1e-6), -1.0, 1.0)
	return bend * l * 0.35 * t * t + fold * w * 0.3 * s * s


## A sheet part's top as [method _sheet] builds it, placed in its thing by [param place]: `{place (its flat's space in
## the thing's), x0 and z0 (the middle of its width and the start of its length there), w, l (meters), bend, fold, thick
## (meters), outline}` - for words written on it ([SheetWriting]).
static func sheet_top(p: PropPart, place: Transform3D) -> Dictionary:
	var sz: Vector2 = (p.size as Vector2) * 0.01
	var out := {"bend": p.bend, "fold": p.fold, "thick": p.thickness * 0.01, "outline": p.outline}
	var pts: Array = p.points
	if pts.size() >= 3:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Variant in pts:
			lo = lo.min((q as Vector2) * 0.01)
			hi = hi.max((q as Vector2) * 0.01)
		out.merge({"place": place, "x0": (lo.x + hi.x) * 0.5, "z0": lo.y, "w": hi.x - lo.x, "l": hi.y - lo.y,
			"outline": "points"})
	else:
		# placed by its middle ([method _shape]'s "sheet")
		out.merge({"place": place * Transform3D(Basis(), Vector3(0.0, 0.0, -sz.y * 0.5)), "x0": 0.0, "z0": 0.0, "w": sz.x,
			"l": sz.y})
	return out


static func _sheet(g: Tris, p: PropPart, xf: Transform3D) -> void:
	var sz: Vector2 = (p.size as Vector2) * 0.01
	var bend := float(p.bend)
	var fold := float(p.fold)
	var thick := p.thickness * 0.01
	var lift := func(x: float, z: float, w: float, l: float) -> float:
		return sheet_lift(x, z, w, l, bend, fold)
	var pts: Array = p.points
	if pts.size() >= 3:
		var poly := PackedVector2Array()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q: Variant in pts:
			var v := (q as Vector2) * 0.01
			poly.append(v)
			lo = lo.min(v)
			hi = hi.max(v)
		# Cut at its own size, as [method _extrude_face]'s is: weighed in meters, a toothed outline's small turns fall under
		# Godot's fixed epsilon and its teeth are lost
		var unit := PackedVector2Array()
		var most := maxf(maxf(hi.x - lo.x, hi.y - lo.y), 1e-6)
		for v in poly:
			unit.append((v - lo) / most)
		var tris := Geometry2D.triangulate_polygon(unit)
		var w := hi.x - lo.x
		var l := hi.y - lo.y
		var top := func(v: Vector2) -> Vector3:
			return Vector3(v.x, thick + float(lift.call(v.x - (lo.x + hi.x) * 0.5, v.y - lo.y, w, l)), v.y)
		for t in range(0, tris.size() - 2, 3):
			var a := poly[tris[t]]
			var b := poly[tris[t + 1]]
			var c := poly[tris[t + 2]]
			for side: Variant in [1.0, -1.0]:
				var pa: Vector3 = top.call(a) + Vector3(0, 0 if side > 0.0 else -thick, 0)
				var pb: Vector3 = top.call(b) + Vector3(0, 0 if side > 0.0 else -thick, 0)
				var pc: Vector3 = top.call(c) + Vector3(0, 0 if side > 0.0 else -thick, 0)
				var nn := (xf.basis * Vector3(0, side, 0)).normalized()
				var uva := (a - lo) / Vector2(maxf(w, 1e-6), maxf(l, 1e-6))
				var uvb := (b - lo) / Vector2(maxf(w, 1e-6), maxf(l, 1e-6))
				var uvc := (c - lo) / Vector2(maxf(w, 1e-6), maxf(l, 1e-6))
				g.tri(xf * pa, xf * pb, xf * pc, nn, nn, nn, uva, uvb, uvc, Vector2(1, 0) if side > 0.0 else Vector2.ZERO,
					Vector2(1, 0) if side > 0.0 else Vector2.ZERO, Vector2(1, 0) if side > 0.0 else Vector2.ZERO)
		# Its edge, all round: a slab, not a sheet of paper standing off the cloth - each side facing out by the outline's
		# winding, so a notch's sides face into the notch
		var wind := 1.0 if Geometry2D.is_polygon_clockwise(poly) else -1.0
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var ta: Vector3 = top.call(a)
			var tb: Vector3 = top.call(b)
			var out := Vector2(b.y - a.y, a.x - b.x).normalized() * -wind
			var nn := (xf.basis * Vector3(out.x, 0.0, out.y)).normalized()
			g.quad(xf * (ta - Vector3(0, thick, 0)), xf * (tb - Vector3(0, thick, 0)), xf * tb, xf * ta, nn, nn, nn, nn,
				Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), 0.0, 0.0, 1.0, 1.0)
		return
	var outline := p.outline
	var nl := 14
	var nw := 6
	var grid: Array = []
	# A FEATHER is not a leaf: one vane narrower than the other, and the whole of it curving a little
	# to the narrow side
	var narrow := 0.5 if outline == "feather" else 1.0
	var sweep := 0.06 if outline == "feather" else 0.0
	for j in nl + 1:
		var t := float(j) / float(nl)
		var hw := sz.x * 0.5 * _outline_w(outline, t)
		var row: Array = []
		for i in nw + 1:
			var s := -1.0 + 2.0 * float(i) / float(nw)
			var x := s * hw * (narrow if s < 0.0 else 1.0) - sweep * sz.y * sin(PI * t)
			var z := t * sz.y
			row.append(Vector3(x, thick + float(lift.call(x, z, sz.x, sz.y)), z))
		grid.append(row)
	# Its edge: down each side and across the base and the tip
	var rim: Array = []
	for j in nl + 1:
		rim.append(grid[j][0])
	for j in range(nl, -1, -1):
		rim.append(grid[j][nw])
	for k in rim.size() - 1:
		var a: Vector3 = rim[k]
		var b: Vector3 = rim[k + 1]
		if a.distance_to(b) < 1e-6:
			continue
		var out := Vector3(b.z - a.z, 0.0, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5 - Vector3(0.0, 0.0, sz.y * 0.5)) < 0.0:
			out = -out
		var nn := (xf.basis * out).normalized()
		g.quad(xf * (a - Vector3(0, thick, 0)), xf * (b - Vector3(0, thick, 0)), xf * b, xf * a, nn, nn, nn, nn,
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), 0.0, 0.0, 1.0, 1.0)
	for side: Variant in [1.0, -1.0]:
		for j in nl:
			for i in nw:
				var cs: Array = []
				for q: Variant in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
					var jj := int(q[0])
					var ii := int(q[1])
					var pos: Vector3 = grid[jj][ii]
					var a: Vector3 = grid[jj][mini(ii + 1, nw)] - grid[jj][maxi(ii - 1, 0)]
					var b: Vector3 = grid[mini(jj + 1, nl)][ii] - grid[maxi(jj - 1, 0)][ii]
					var nn := b.cross(a)
					nn = nn.normalized() if nn.length() > 1e-12 else Vector3.UP
					if nn.y < 0.0:
						nn = -nn
					if side < 0.0:
						pos -= Vector3(0, thick, 0)
						nn = -nn
					cs.append([xf * pos, (xf.basis * nn).normalized(), Vector2(float(ii) / nw, float(jj) / nl)])
				g.quad(cs[0][0], cs[1][0], cs[2][0], cs[3][0], cs[0][1], cs[1][1], cs[2][1], cs[3][1], cs[0][2], cs[1][2],
					cs[2][2], cs[3][2], 0.0, 0.0, 0.0, 0.0)


## A named outline's half-width at [param t] along its length, 0 at the base and 1 at the tip.
static func _outline_w(kind: String, t: float) -> float:
	match kind:
		"petal":
			return clampf(1.25 * sqrt(t) * pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.55), 0.0, 1.0)
		"feather":
			return pow(sin(PI * pow(t, 0.75)), 0.45) * (0.85 + 0.15 * t)
		"oval":
			return sqrt(maxf(0.0, 1.0 - pow(2.0 * t - 1.0, 2.0)))
		"rect":
			return 1.0
	return pow(sin(PI * t), 0.9)


## A flower head: rings of petals round a small middle, the inner rings shorter and more upright.
static func _crown(p: PropPart, rng: RandomNumberGenerator) -> Tris:
	var made := Crown.of(p.form, (p.size as Vector3) * 0.01, p.sprays, p.spray * 0.01, p.ragged, rng)
	var g := Tris.new()
	g.v = made.verts
	g.n = made.normals
	g.uv = made.uv
	g.uv2 = made.uv2
	g.measure()
	return g


static func _bloom(p: PropPart, rng: RandomNumberGenerator) -> Tris:
	var g := Tris.new()
	var R := float(p.radius)
	var cup := float(p.cup)
	var layers := int(p.layers)
	var n := int(p.petals)
	for k in layers:
		var length := R * (1.0 - 0.22 * float(k))
		var tilt := deg_to_rad(lerpf(8.0, 70.0, cup) + float(k) * lerpf(10.0, 22.0, cup))
		for i in n:
			var yaw := TAU * (float(i) + 0.5 * float(k)) / float(n) + rng.randf_range(-0.08, 0.08)
			var petal := PropPart.of({"size": Vector2(length * float(p.width), length), "bend": 0.25 - cup * 0.6, "fold": 0.35,
				"thickness": 0.05, "outline": "petal", "points": []})
			var xf := Transform3D(Basis(Vector3.UP, -yaw + PI * 0.5) * Basis(Vector3.RIGHT, -tilt),
				Vector3(0.0, 0.002 * float(k) + R * 0.04, 0.0))
			_sheet(g, petal, xf)
	var heart := _ball(Vector3(R * 0.36, R * 0.24, R * 0.36), 0.3, false, rng)
	heart.lift(R * 0.01 * 0.06)
	g.append(heart)
	g.measure()
	return g


## An outline raised straight up, resting on y = 0: its walls - round where the outline is round,
## crisp where it turns a corner - narrowed toward the top by the taper, its top edge cut back by
## the bevel, its top and its bottom. With a wall it is hollow, as a tray is: a rim round an inner
## floor as thick as the wall, the inside's walls facing in. The inside is the outline drawn smaller
## about its middle, so a star tray's wall is thinner at its points than in its notches.
static func _extrude(p: PropPart) -> Tris:
	var g := Tris.new()
	var pts := _outline2(p)
	if pts.size() < 3:
		return g
	var h := float(p.height) * 0.01
	var taper := float(p.taper)
	var wall := float(p.wall) * 0.01
	var mid := Vector2.ZERO
	for q: Variant in pts:
		mid += q
	mid /= float(pts.size())
	var reach := 0.0
	for q: Variant in pts:
		reach += (q as Vector2).distance_to(mid)
	reach = maxf(reach / float(pts.size()), 0.001)
	var bevel := 0.0 if wall > 0.0 else minf(float(p.bevel) * 0.01, minf(h * 0.5, reach * 0.4))
	# a point of the outline at height y, drawn smaller about the middle by k and by the taper there
	var ring := func(k: float, y: float) -> Array:
		var s := k * (1.0 - taper * y / maxf(h, 1e-6))
		var out: Array = []
		for q: Variant in pts:
			var v: Vector2 = mid + ((q as Vector2) - mid) * s
			out.append(Vector3(v.x, y, v.y))
		return out
	var n := pts.size()
	# along the outline, for laying out a surface's pattern round it
	var along := PackedFloat32Array([0.0])
	for i in n:
		along.append(along[i] + (pts[i] as Vector2).distance_to(pts[(i + 1) % n]))
	var perim := maxf(along[n], 1e-6)
	# a warped extrude's walls are cut into bands, so they can bend
	var bands := ceili(h / WARP_STEP) if _fine(p) else 1
	var walls := func(k: float, y0: float, y1: float, side: float) -> void:
		for b in bands:
			_extrude_wall(g, ring.call(k, lerpf(y0, y1, float(b) / bands)), ring.call(k, lerpf(y0, y1, float(b + 1) / bands)),
				along, perim, h, side)
	if wall <= 0.0:
		walls.call(1.0, 0.0, h - bevel, 1.0)
		if bevel > 0.0:
			_extrude_wall(g, ring.call(1.0, h - bevel), ring.call(1.0 - bevel / reach, h), along, perim, h, 1.0)
		_extrude_face(g, ring.call(1.0 - bevel / reach, h), 1.0, h)
		_extrude_face(g, ring.call(1.0, 0.0), -1.0, h)
	else:
		var k_in := clampf(1.0 - wall / reach, 0.15, 0.95)
		var floor_y := minf(wall, h * 0.5)
		walls.call(1.0, 0.0, h, 1.0)
		walls.call(k_in, floor_y, h, -1.0)
		_extrude_rim(g, ring.call(1.0, h), ring.call(k_in, h), h)
		_extrude_face(g, ring.call(k_in, floor_y), 1.0, h)
		_extrude_face(g, ring.call(1.0, 0.0), -1.0, h)
	g.girth = perim * 100.0
	g.height = h * 100.0
	g.top = Vector3(mid.x, h, mid.y)
	return g


## An extrude's outline in meters about its own middle, wound one way (its area positive, so an
## edge's outside is to its right): a named one at its `size`, or its own `points`.
static func _outline2(p: PropPart) -> Array:
	var out: Array = []
	var own: Array = p.points
	var half: Vector2 = (p.size as Vector2 if p.size is Vector2 else Vector2(6.0, 6.0)) * 0.005
	var n := p.sides if p.sides >= 3 else 6
	if own.size() >= 3:
		for q: Variant in own:
			out.append((q as Vector2) * 0.01)
	else:
		match p.outline if not p.outline.is_empty() else "polygon":
			"rect":
				out = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
			"circle":
				for i in 48:
					var a := TAU * float(i) / 48.0
					out.append(Vector2(cos(a) * half.x, sin(a) * half.y))
			"star":
				for i in n * 2:
					var a := -PI * 0.5 + PI * float(i) / float(n)
					var r := 1.0 if i % 2 == 0 else 0.48
					out.append(Vector2(cos(a) * half.x * r, sin(a) * half.y * r))
			"lens":
				# two arcs meeting in a point at each side: a leaf's cross-section, an eye
				for i in 48:
					var a := TAU * float(i) / 48.0
					out.append(Vector2(cos(a) * half.x, sin(a) * absf(sin(a)) * half.y))
			"drop":
				# round behind, drawn to a point toward the reader
				for i in 48:
					var a := TAU * float(i) / 48.0
					out.append(Vector2(sin(a) * pow(absf(sin(a * 0.5)), 1.4) * half.x * 1.3, cos(a) * half.y))
			"heart":
				# the heart curve, its point toward the reader
				for i in 48:
					var t := TAU * float(i) / 48.0
					var x := 16.0 * pow(sin(t), 3.0)
					var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
					out.append(Vector2(x / 16.0 * half.x, -(y + 2.5) / 14.5 * half.y))
			_:
				for i in n:
					var a := -PI * 0.5 + TAU * float(i) / float(n)
					out.append(Vector2(cos(a) * half.x, sin(a) * half.y))
	var clean: Array = []
	for q: Variant in out:
		if clean.is_empty() or (q as Vector2).distance_to(clean[-1]) > 1e-5:
			clean.append(q)
	while clean.size() > 1 and (clean[0] as Vector2).distance_to(clean[-1]) <= 1e-5:
		clean.pop_back()
	var area := 0.0
	for i in clean.size():
		var a2: Vector2 = clean[i]
		var b2: Vector2 = clean[(i + 1) % clean.size()]
		area += a2.x * b2.y - b2.x * a2.y
	if area < 0.0:
		clean.reverse()
	return clean


## A band of wall from ring [param lo] up to ring [param hi] (each a point per outline point), its
## faces turned out ([param side] 1) or in (-1): smooth across a gentle turn of the outline, crisp
## at a corner.
static func _extrude_wall(g: Tris, lo: Array, hi: Array, along: PackedFloat32Array, perim: float, h: float, side: float) -> void:
	var n := lo.size()
	var faces: Array = []
	for i in n:
		var a: Vector3 = lo[i]
		var b: Vector3 = lo[(i + 1) % n]
		var c: Vector3 = hi[i]
		var out2 := Vector3(b.z - a.z, 0.0, a.x - b.x) * side
		var fn := (b - a).cross(c - a)
		if fn.length() < 1e-12:
			fn = out2
		fn = fn.normalized()
		if fn.dot(out2) < 0.0:
			fn = -fn
		faces.append(fn)
	for i in n:
		var j := (i + 1) % n
		var na: Vector3 = faces[i]
		var nb: Vector3 = faces[i]
		if (faces[(i - 1 + n) % n] as Vector3).dot(faces[i]) > cos(deg_to_rad(35.0)):
			na = ((faces[(i - 1 + n) % n] as Vector3) + (faces[i] as Vector3)).normalized()
		if (faces[j] as Vector3).dot(faces[i]) > cos(deg_to_rad(35.0)):
			nb = ((faces[j] as Vector3) + (faces[i] as Vector3)).normalized()
		var u0 := along[i] / perim
		var u1 := along[i + 1] / perim
		var a: Vector3 = lo[i]
		var b: Vector3 = lo[j]
		var c: Vector3 = hi[j]
		var d: Vector3 = hi[i]
		g.quad(a, b, c, d, na, nb, nb, na, Vector2(u0, a.y / maxf(h, 1e-6)), Vector2(u1, b.y / maxf(h, 1e-6)),
			Vector2(u1, c.y / maxf(h, 1e-6)), Vector2(u0, d.y / maxf(h, 1e-6)), a.y / maxf(h, 1e-6), b.y / maxf(h, 1e-6),
			c.y / maxf(h, 1e-6), d.y / maxf(h, 1e-6))


## A flat face over ring [param r], facing up ([param up] 1) or down (-1): the outline cut into
## triangles, in and out as it goes - or, an outline that crosses itself, fanned from its middle.
static func _extrude_face(g: Tris, r: Array, up: float, h: float) -> void:
	var flat := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q: Variant in r:
		var v := Vector2((q as Vector3).x, (q as Vector3).z)
		flat.append(v)
		lo = lo.min(v)
		hi = hi.max(v)
	var span := (hi - lo).max(Vector2(1e-6, 1e-6))
	var nrm := Vector3(0.0, up, 0.0)
	var y := (r[0] as Vector3).y
	var hf := y / maxf(h, 1e-6)
	# Cut at its own size: Godot's ear clipping weighs each corner's turn against a fixed epsilon, which a small outline in meters
	# falls under - drawn to a unit square, every turn is weighed as it is
	var unit := PackedVector2Array()
	var most := maxf(span.x, span.y)
	for v in flat:
		unit.append((v - lo) / most)
	var tris := Geometry2D.triangulate_polygon(unit)
	if tris.is_empty():
		var c := Vector3.ZERO
		for q: Variant in r:
			c += q
		c /= float(r.size())
		for i in r.size():
			tris.append_array([-1, i, (i + 1) % r.size()])
		for t in range(0, tris.size(), 3):
			var pa: Vector3 = c if tris[t] < 0 else r[tris[t]]
			var pb: Vector3 = r[tris[t + 1]]
			var pc: Vector3 = r[tris[t + 2]]
			g.tri(pa, pb, pc, nrm, nrm, nrm, (Vector2(pa.x, pa.z) - lo) / span, (Vector2(pb.x, pb.z) - lo) / span,
				(Vector2(pc.x, pc.z) - lo) / span, Vector2(hf, 0.0), Vector2(hf, 0.0), Vector2(hf, 0.0))
		return
	for t in range(0, tris.size(), 3):
		var pa: Vector3 = r[tris[t]]
		var pb: Vector3 = r[tris[t + 1]]
		var pc: Vector3 = r[tris[t + 2]]
		g.tri(pa, pb, pc, nrm, nrm, nrm, (flat[tris[t]] - lo) / span, (flat[tris[t + 1]] - lo) / span,
			(flat[tris[t + 2]] - lo) / span, Vector2(hf, 0.0), Vector2(hf, 0.0), Vector2(hf, 0.0))


## A hollow extrude's rim: the band across its top from ring [param outer] in to ring [param inner].
static func _extrude_rim(g: Tris, outer: Array, inner: Array, h: float) -> void:
	var n := outer.size()
	for i in n:
		var j := (i + 1) % n
		g.quad(outer[i], outer[j], inner[j], inner[i], Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP,
			Vector2(float(i) / n, 0.0), Vector2(float(i + 1) / n, 0.0), Vector2(float(i + 1) / n, 1.0),
				Vector2(float(i) / n, 1.0),
			1.0, 1.0, 1.0, 1.0)


# --- faces ---------------------------------------------------------------------------------------

## A FACE: one flat panel facing +z, its middle at its origin, its outline [method face_outline]'s - a fan from the middle, its UV
## the picture's (u across from its left, v down from its top) so whatever a scene hands it stands upright on it. Laid round a
## curved surface ([method _wrapped]'s [param sheet]), the same panel bent on it.
static func _face(p: PropPart, sheet: SheetWrap = null) -> Tris:
	var s: Vector2 = (p.size as Vector2) * 0.01
	var g := Tris.new()
	var ring := face_outline(p)
	var nrm := Vector3.BACK
	var uv := func(q: Vector2) -> Vector2:
		return Vector2(q.x / s.x + 0.5, 0.5 - q.y / s.y)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		g.tri(Vector3.ZERO, Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0), nrm, nrm, nrm, uv.call(Vector2.ZERO), uv.call(a),
			uv.call(b),
			Vector2(0.5, 0.0), Vector2(a.y / s.y + 0.5, 0.0), Vector2(b.y / s.y + 0.5, 0.0))
	g.girth = (s.x + s.y) * 100.0
	g.height = s.y * 100.0
	g.top = Vector3(0.0, s.y * 0.5, 0.0)
	if sheet != null:
		var arrays := sheet.bent(g.v, g.n, g.uv)
		g.v = arrays[Mesh.ARRAY_VERTEX]
		g.n = arrays[Mesh.ARRAY_NORMAL]
		g.uv = arrays[Mesh.ARRAY_TEX_UV]
		g.uv2 = PackedVector2Array()
		for t in g.uv:
			g.uv2.append(Vector2(1.0 - t.y, 0.0))
	return g


## Face [param p], standing at [param xf], laid round the surface it is on: the sheet it is bent on ([SheetWrap]), or null where
## it stays flat - nothing of [param leaves] right behind its middle ([constant WRAP_REACH]), what is there flat, or `wrap` false.
## A pane (lit, or glass) is stiff and is laid round nothing unless its `wrap` is true, which also reaches for a surface as far
## off as half the face is long. It lies on one part, every copy of it, whatever else stands round.
static func _wrapped(p: PropPart, xf: Transform3D, leaves: Array) -> SheetWrap:
	var pane := float(p.lit) > 0.0 or not p.glass.is_empty() or not p.light.is_empty()
	if p.wrap == false or (p.wrap == null and pane) or not p.warp.is_empty() or is_zero_approx(xf.basis.determinant()):
		return null
	var size: Vector2 = (p.size as Vector2) * 0.01
	var reach := maxf(WRAP_REACH, maxf(size.x, size.y) * 0.5) if p.wrap == true else WRAP_REACH
	var back := xf.affine_inverse()
	var near := AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	var under: SheetWrap.Ground = null
	var middle: Array = []
	for leaf: Dictionary in leaves:
		var part: PropPart = leaf["part"]
		if String(part.shape) in ["face", "tuft", "strand", "grains"] or leaf.has("grains"):
			continue
		var by := false
		for e: Dictionary in leaf["geos"]:
			var box := _bounds_of(e["geo"])
			for x: Transform3D in leaf["xforms"]:
				by = by or near.intersects(back * x * box)
		if not by:
			continue
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		for e: Dictionary in leaf["geos"]:
			var g: Tris = e["geo"]
			for x: Transform3D in leaf["xforms"]:
				var to := back * x
				v.append_array(to * g.v)
				n.append_array(Transform3D(to.basis.inverse().transposed(), Vector3.ZERO) * g.n)
		var ground := SheetWrap.Ground.new(v, n)
		var hit := SheetWrap.rest(ground, reach)
		if not hit.is_empty() and (middle.is_empty() or (hit[0] as Vector3).z > (middle[0] as Vector3).z):
			under = ground
			middle = hit
	return SheetWrap.on(under, size, middle, WRAP_OFF) if under != null else null


## How far behind a face's middle a surface may be for the face to lie on it, and how far off it the face is laid (meters).
const WRAP_REACH := 0.006
const WRAP_OFF := 0.0002


## A face's outline (meters, x across and y up from its middle, counterclockwise as its front sees it): a rectangle, an ellipse,
## or a rectangle with its corners rounded `round` centimeters.
static func face_outline(p: PropPart) -> PackedVector2Array:
	var h: Vector2 = (p.size as Vector2) * 0.005
	var out := PackedVector2Array()
	match p.outline if not p.outline.is_empty() else "rect":
		"round":
			for i in 48:
				var a := TAU * float(i) / 48.0
				out.append(Vector2(cos(a) * h.x, sin(a) * h.y))
		"rounded":
			var r := minf(float(p.round) * 0.01, minf(h.x, h.y))
			for c: Variant in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
				var mid := Vector2(c.x * (h.x - r), c.y * (h.y - r))
				var a0 := atan2(c.y, c.x) - PI * 0.25
				for k in 7:
					var a := a0 + PI * 0.5 * float(k) / 6.0
					out.append(mid + Vector2(cos(a), sin(a)) * r)
		_:
			out = PackedVector2Array([Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(-h.x, -h.y)])
	return out


## Words on a face: a [FaceWords] lying on face [param part] as it stands at [param xf] (meters, in the node it hangs in), its
## letters cut from the one of [param materials] the face names as its `foil` - its nodes made as it enters the tree, since a
## thing is built off the tree on a worker. [param sheet] is what the face is laid round, where it is ([method _wrapped]).
static func face_words(part: PropPart, xf: Transform3D, materials := {}, salt := 0, sheet: SheetWrap = null) -> FaceWords:
	var foil: Material = null
	if materials.get(part.foil) is Dictionary:
		var size: Vector2 = part.size
		foil = material(materials[part.foil], {}, size.x, size.y, salt)
	return FaceWords.of(part.to_dict(), xf, foil, sheet)


## A face of the material a part beside it is of, neither lit nor glass, is LETTERING ON THAT SURFACE (a title on a book's
## cloth): once it has words its panel is drawn by no camera and the words stand on the surface itself ([method
## bare_lettering]). Its panel, the same material with its mottle and texture laid in a frame and seed of its own, would show
## as a pale box round the words.
static func _lettering(part: PropPart, names: Array, surfaces: Dictionary) -> bool:
	if float(part.lit) > 0.0 or not part.glass.is_empty() or not part.light.is_empty():
		return false
	return not names.is_empty() and surfaces.has(String(names[0]))


## The materials [param leaves]' parts other than faces are of.
static func _surfaces(leaves: Array) -> Dictionary:
	var out := {}
	for leaf: Dictionary in leaves:
		var part: PropPart = leaf["part"]
		if String(part.shape) == "face" or (leaf.get("xforms", []) as Array).is_empty() or leaf.has("grains"):
			continue
		var names: Array = part.materials
		if names.is_empty():
			names = [part.material if not part.material.is_empty() else "painted"]
		for nm: Variant in names:
			out[String(nm)] = true
		for e: Variant in leaf.get("geos", []):
			if not String((e as Dictionary).get("material", "")).is_empty():
				out[String((e as Dictionary)["material"])] = true
	return out


## Face record [param rec] ([method build]'s `faces`) with words, where it is lettering ([method _lettering]): its panel
## hidden by a visibility range no eye is ever inside of - its node, frame and words stay as they are, and a scene setting every
## mesh's layers or visibility leaves it hidden.
static func bare_lettering(rec: Dictionary) -> void:
	if not bool(rec.get("lettering", false)) or not (rec.get("node") is GeometryInstance3D):
		return
	var gi: GeometryInstance3D = rec["node"]
	gi.visibility_range_begin = UNSEEN
	gi.visibility_range_end = 0.0
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- footprints ------------------------------------------------------------------------------

## The convex outline, seen from above, of everything in [param pts] up to [param below] meters
## high - and of where the surface crosses that height, so a straight wall's outline is its own
## and not only its corners'.
static func _foot(pts: PackedVector3Array, below: float) -> PackedVector2Array:
	var flat := PackedVector2Array()
	for t in range(0, pts.size() - 2, 3):
		var tri := [pts[t], pts[t + 1], pts[t + 2]]
		for i in 3:
			var a: Vector3 = tri[i]
			var b: Vector3 = tri[(i + 1) % 3]
			if a.y <= below:
				flat.append(Vector2(a.x, a.z))
			if (a.y - below) * (b.y - below) < 0.0:
				var f := (below - a.y) / (b.y - a.y)
				var c := a.lerp(b, f)
				flat.append(Vector2(c.x, c.z))
	return Geometry2D.convex_hull(flat) if flat.size() >= 3 else PackedVector2Array()


## The convex outline of every point in [param pts] lower than [param below], seen from above.
static func _hull(pts: PackedVector3Array, below: float) -> PackedVector2Array:
	var flat := PackedVector2Array()
	for q in pts:
		if q.y <= below:
			flat.append(Vector2(q.x, q.z))
	return Geometry2D.convex_hull(flat) if flat.size() >= 3 else PackedVector2Array()


## A growing triangle list - positions, normals and both UV channels, three per triangle - with
## the part's measure (its girth and height in centimeters, for laying out ornament) and the top
## of it where a wick goes.
class Tris:
	extends RefCounted
	## How many steps a part's copies are pushed out by between its own and the next part's ([method placed]).
	const NUDGE_COPIES := 4
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	## Once placed, four floats a vertex: the middle of its copy (x, y, z) and the copy's own number
	## (0..1), which a pattern centers on and varies by ([method placed])
	var copy := PackedFloat32Array()
	## Where a candle's flames stand on it, in its own space
	var wicks := PackedVector3Array()
	var girth := 10.0
	var height := 10.0
	var top := Vector3.ZERO
	## Where it is held, for cloth ([HungCloth]): what its copies carry in place of their middles.
	var hold := Vector3.INF

	## One triangle, wound so its front faces the way its normals point (Godot draws clockwise
	## fronts): no builder's index arithmetic has to get the winding right.
	func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ta: Vector2, tb: Vector2,
			tc: Vector2, sa: Vector2, sb: Vector2, sc: Vector2) -> void:
		if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
			v.append_array([a, c, b])
			n.append_array([na, nc, nb])
			uv.append_array([ta, tc, tb])
			uv2.append_array([sa, sc, sb])
		else:
			v.append_array([a, b, c])
			n.append_array([na, nb, nc])
			uv.append_array([ta, tb, tc])
			uv2.append_array([sa, sb, sc])

	## A quad as two triangles; [param ha]..[param hd] are each corner's height up the part (0..1).
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3,
			ta: Vector2, tb: Vector2, tc: Vector2, td: Vector2, ha: float, hb: float, hc: float, hd: float) -> void:
		tri(a, b, c, na, nb, nc, ta, tb, tc, Vector2(ha, 0), Vector2(hb, 0), Vector2(hc, 0))
		tri(a, c, d, na, nc, nd, ta, tc, td, Vector2(ha, 0), Vector2(hc, 0), Vector2(hd, 0))

	func append(o: Tris) -> void:
		v.append_array(o.v)
		n.append_array(o.n)
		uv.append_array(o.uv)
		uv2.append_array(o.uv2)
		copy.append_array(o.copy)

	func lift(dy: float) -> void:
		for i in v.size():
			v[i] = v[i] + Vector3(0.0, dy, 0.0)

	## Girth, height and top from the triangles themselves, for shapes made of pieces.
	func measure() -> void:
		if v.is_empty():
			return
		var box := AABB(v[0], Vector3.ZERO)
		for q in v:
			box = box.expand(q)
		girth = PI * (box.size.x + box.size.z) * 50.0
		height = box.size.y * 100.0
		top = Vector3(box.get_center().x, box.end.y, box.get_center().z)

	## Every copy of this geometry at [param xforms], as one - each vertex carrying its copy's middle
	## and number ([member copy]; [param ids] are the copies' places among the part's own).
	func placed(xforms: Array, ids: Array = [], nudge := 0.0, step := 0.0) -> Tris:
		var out := Tris.new()
		out.girth = girth
		out.height = height
		out.top = top
		var mid := Vector3.ZERO
		if not v.is_empty():
			var box := AABB(v[0], Vector3.ZERO)
			for q in v:
				box = box.expand(q)
			mid = box.get_center() if hold == Vector3.INF else hold
		for k in xforms.size():
			var t: Transform3D = xforms[k]
			var nb := t.basis.inverse().transposed()
			# (each copy pushed out along its own faces by [param nudge] and [param step] more a copy: two copies' faces in one
			# plane never fight for the depth buffer)
			var d := nudge + step * float(k % NUDGE_COPIES) if nudge > 0.0 else 0.0
			# a mirrored copy keeps its faces turned out: each triangle wound the other way
			if t.basis.determinant() < 0.0:
				for i in v.size():
					var j := _unwound(i)
					var nj := (nb * n[j]).normalized()
					out.v.append(t * v[j] + nj * d)
					out.n.append(nj)
					out.uv.append(uv[j])
					out.uv2.append(uv2[j])
			else:
				for i in v.size():
					var ni := (nb * n[i]).normalized()
					out.v.append(t * v[i] + ni * d)
					out.n.append(ni)
				out.uv.append_array(uv)
				out.uv2.append_array(uv2)
			var c := t * mid
			var block := PackedFloat32Array([c.x, c.y, c.z,
				fposmod(float(ids[k] if k < ids.size() else k) * 0.618034 + 0.137, 1.0)])
			while block.size() < v.size() * 4:
				block.append_array(block.duplicate())
			block.resize(v.size() * 4)
			out.copy.append_array(block)
		return out

	## Vertex [param i]'s place in its triangle wound the other way: the first stays, the other two trade.
	static func _unwound(i: int) -> int:
		var r := i % 3
		return i if r == 0 else i - r + 3 - r

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var flags := 0
		if copy.size() == v.size() * 4:
			arrays[Mesh.ARRAY_CUSTOM0] = copy
			flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		MeshFaces.tell(m, v)
		MadeOf.tell(m, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
		return m


# --- a thing as it is written ---------------------------------------------------------------------------

## The rules file what is said of a set as it is written is in.
const WRITTEN := "table/as_written."


## What cannot be made of the parts of thing [param t] as written, its set's [param materials] with it: a line each.
static func wrong(t: Dictionary, materials: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not (t.get("parts") is Array) or (t["parts"] as Array).is_empty():
		out.append(Rules.say(WRITTEN + "no_parts"))
	else:
		_parts_wrong(t["parts"], materials, 0, [MAX_PARTS], "", out)
	for p in Deforms.problems(t.get("warps")):
		out.append(Rules.say(WRITTEN + "warps_wrong", {"problem": p}))
	return out


static func _parts_wrong(list: Array, materials: Dictionary, depth: float, budget: Array, path: String,
	out: PackedStringArray) -> void:
	for i in list.size():
		var where := "%s%d" % [path, i + 1]
		if int(budget[0]) <= 0:
			out.append(Rules.say(WRITTEN + "past_parts", {"part": where, "most": MAX_PARTS}))
			return
		if not (list[i] is Dictionary):
			out.append(Rules.say(WRITTEN + "not_part", {"part": where}))
			continue
		var d: Dictionary = list[i]
		if d.get("parts") is Array:
			if depth >= MAX_DEPTH:
				out.append(Rules.say(WRITTEN + "too_deep", {"part": where, "most": MAX_DEPTH}))
			else:
				_parts_wrong(d["parts"], materials, deeper(d, depth), budget, where + ".", out)
			continue
		var shape := String(d.get("shape", "")).strip_edges().to_lower()
		if not SHAPES.has(shape):
			out.append(Rules.say(WRITTEN + "not_shape", {"part": where, "shape": str(d.get("shape", ""))}))
			continue
		if shape == "lathe" \
			and _points2(d.get("profile"), Vector2(0.0, -1.0), Vector2(MAX_SIZE, MAX_SIZE)).size() < 2:
			out.append(Rules.say(WRITTEN + "lathe_short", {"part": where}))
			continue
		if shape == "tube" and _points3(d.get("path"), MAX_SIZE).size() < 2:
			out.append(Rules.say(WRITTEN + "tube_short", {"part": where}))
			continue
		if shape == "sculpt":
			var strokes := _strokes(d.get("strokes"))
			if strokes.is_empty():
				out.append(Rules.say(WRITTEN + "sculpt_bare", {"part": where}))
				continue
			# a rod thinner than the sculpt is cut comes out broken: said before it is built, with how thick to make it
			var cut := sculpt_cut(PropPart.of({"strokes": strokes, "mirror": _flag(d.get("mirror"))}))
			var thin: Array = cut["thin"]
			for si in thin.size():
				if float(thin[si]) < float(cut["cell"]) * 0.6:
					out.append(Rules.say(WRITTEN + "sculpt_thin", {"part": where, "stroke": si + 1,
						"thick": str(snappedf(float(thin[si]), 0.01)), "cell": str(snappedf(float(cut["cell"]), 0.01))}))
		var mv := PackedStringArray()
		Rides.sanitize_move(d.get("move"), mv)
		for n in mv:
			out.append(Rules.say(WRITTEN + "part_note", {"part": where, "note": n}))
		if d.get("move") != null and mv.is_empty() and (_flag(d.get("wick")) or d.get("wicks") != null):
			out.append(Rules.say(WRITTEN + "flame_still", {"part": where}))
		if d.has("warp") and not (d["warp"] is Dictionary):
			out.append(Rules.say(WRITTEN + "warp_bad", {"part": where}))
		elif d.get("warp") is Dictionary:
			for k: Variant in (d["warp"] as Dictionary):
				if not (WARPS.has(String(k)) or String(k) in ["scale", "lean"]):
					out.append(Rules.say(WRITTEN + "warp_unknown", {"part": where, "warp": String(k)}))
		budget[0] = int(budget[0]) - 1
		var names: Array = d["material"] if d.get("material") is Array else [d.get("material", "")]
		for m: Variant in names:
			if m is Dictionary:
				continue
			var nm := String(m).strip_edges() if m is String else ""
			if nm.is_empty():
				out.append(Rules.say(WRITTEN + "no_material", {"part": where}))
			elif not materials.has(nm) and not MATERIALS.has(nm.to_lower()):
				out.append(Rules.say(WRITTEN + "unknown_material", {"part": where, "material": nm}))


## What the builder cannot make of material [param m] as written.
static func material_wrong(name: String, m: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if not (m is Dictionary):
		out.append(Rules.say(WRITTEN + "material_not", {"name": name}))
		return out
	var d: Dictionary = m
	var kind := String(d.get("kind", "")).strip_edges().to_lower()
	if not MATERIALS.has(kind):
		out.append(Rules.say(WRITTEN + "material_kind", {"name": name, "kind": kind}))
	if not _is_color(d.get("color", "")):
		out.append(Rules.say(WRITTEN + "material_color", {"name": name}))
	if d.has("play") and not PLAYS.has(String(d["play"]).strip_edges().to_lower()):
		out.append(Rules.say(WRITTEN + "material_play", {"name": name, "play": str(d["play"])}))
	return out


## What cannot be made of each of [param materials] as written, by its name ([method material_wrong]).
static func materials_wrong(materials: Variant) -> Array:
	var out: Array = []
	for k: Variant in materials if materials is Dictionary else {}:
		out.append_array(material_wrong(String(k).strip_edges(), materials[k]))
	return out


## How many parts [param parts] come to, groups and all.
static func parts_in(parts: Variant) -> int:
	var n := 0
	for p: Variant in parts if parts is Array else []:
		n += parts_in((p as Dictionary)["parts"]) if (p as Dictionary).get("parts") is Array else 1
	return n
