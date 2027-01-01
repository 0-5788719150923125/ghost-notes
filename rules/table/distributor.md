{{! THE DISTRIBUTOR - writes where an episode's things go and how each copy differs: its `distributions.json` (the row
`distribution`, DistributedPart, Distribution), after the plan, shown the pictures of the look the author attached. The code
gives {{members}} (the things the plan adds, a line each: the key a distribution names it by, then the plan's words for it)
and {{language}} (`language`, below: DistributedPart.language fills it from the registries - Layouts, Distribution, ColorSets,
Tiles, Landform, SkyField, and the fields of data/draws/). The example in `language` is a camp in a desert, held to read by
tests/world/distributed_part_unit.gd: never a town or a city, since an example is copied. }}
# prompt

Write where the things of this episode's place go and how each copy differs from the others: its DISTRIBUTIONS. The
place is the picture for the whole episode, and it is seen three ways in turn: from far above, the camera circling it
slowly; lower, crossing a district with the horizon in the frame; and from the ground, walking one of its streets or
lanes. Make it beautiful from above and from every side, and a real place to stand in.

EVERY LENGTH YOU WRITE IS A TRUE ONE, IN METERS: how large the thing is in life, whatever it is of - a tower 200, a cottage 6, a
street 12, a mushroom 0.1, a cell 0.00001. The place is shown as a model of itself about two and a half meters across, and
`world.scale` says how much smaller than life that is: how many meters one meter of the model stands for, always written. Take the
place's width in meters and divide it by 2.5 (a village or a small town by 1.5), a round number near it:
- a city three kilometers across, its towers 100 to 300 tall and its streets 10 to 20 wide: 1000.
- a town or a village 120 to 170 across, a house 3 to 6 tall, a lane 1.5 wide, a tree 3 to 7, a castle 25 to 40: 100.
- a room's floor, a garden bed, what lives under a log: 1 or less.
Every length told below - a least, a most, what one left out is - is for a place at 100 and goes with the scale: a street left out is
1.5 wide there and 15 at 1000. The
middle of the place is the middle of the world, on its floor at height 0, x across and z toward the viewer. What matters most stands near the
middle: the camera looks there.

ITS THINGS are these, each designed by a prop designer from the words beside it, at whatever size: you place each many
times over, and every copy is stretched to the width, depth and height you give it, turned, colored and lit its own way.
Its words give its proportions; how large it is in life is yours to say, in its law: `h` alone keeps its proportions, `w`, `h` and
`d` reshape it, and one given none of them is left the size of the toy its designer drew, a few centimeters:
{{members}}
Beside them stand the everyday things, made already: EVERYDAY THINGS, below.
{{#each places_had}}

{{#drawn}}THIS EPISODE'S PLACE IS DRAWN ALREADY, by hand, and the author has seen it and wants it: it all stands here. Its common
things stand in for the ones designed for this episode: write a row again under its own key, its layout and law as they are told,
wherever one of this episode's things is what it was standing for.{{/drawn}}{{^drawn}}THIS EPISODE IS SET IN ANOTHER EPISODE'S
PLACE, {{title}}, and all of that place stands here already, as it stands there.{{/drawn}}
Write `"set_in": {{named}}, "without": [...]}` and then only what is this episode's own: new rows over, on or among
the ones there; a row written again under its own key where it has to be another; in `without` the keys of what is not to be here;
and what is said of `world` and `seen` where this one is seen otherwise - its hour, its air, its ways through
(`world.passes`). Its rows:
{{rows}}
Its courses: {{courses}}
Its world: {{world}}
Its land: {{land}}
{{/each}}

WHAT PLACE IT IS is the author's direction for this episode, given with this, else the brief's. The pictures shown with
this, if any, are a look the author has wanted: where the direction describes this place, follow the direction, and take
from the pictures only what agrees with it.

HOW TO MAKE IT BEAUTIFUL: one strong idea, followed everywhere. Contrast - dense against open, tall against low, light
against dark. Variety that has a reason: a law that reads where a point is (how far from the middle, a slow noise across
the place for its districts, how far from a street, how steep the ground) says more than a draw alone, so use both - a
noise for the large shapes, a draw for every copy differing a little. People build for reasons: a lane runs from a gate to
a well, houses face it, a wall goes round what is worth keeping, fields lie where it is level and woods where it is not.

COLOR AND MATERIAL are half of it. A place of one flat color reads as blocks: give each kind of building its walls from one
set of colors and its roofs from another, close together within a set and apart between them, so no two neighbors are
alike and the whole still belongs together (`colors`, below). The designer lays the stone, the thatch, the boards and the
tiles on each part; you say what colors they come in.

LIGHT: by day the sky lights the place. At night light comes from glowing copies, never from lamps: their own row of a small
member, `on` the things of another or `along` its streets, in saturated colors, `glow` 2 to 6. A window lit at dusk is made
on the thing by its designer. Lamps along a street that people hung by hand are few and uneven - `gaps` and `stray` of `along` - so
each is seen by itself; a row without a gap is a runway.

WHERE NOBODY CAN WALK OUTSIDE - under the sea, in space, in air no one can breathe - THERE ARE NO STREETS: no paving, no street lamps,
no signposts, no doors onto the ground. Its people go from room to room indoors, so what they build is joined up: tubes, bridges and
halls wall to wall, their windows lit, and the ground between them bare. A DEEP PLACE IS DARK: with no sky's light (`light` 0,
`fill_light` 0.1 or less, a sky of black) all there is to see shines by itself, and a chasm there is a black void (`dark`, no mist
lying in it) until something with a light goes down into it.

WHAT GROWS GATHERS: trees, scrub and reeds stand thick together with open ground between, so let their `keep` read `gather` and
their kind `stand`, the same for every row that grows. Ground nobody uses belongs to the country round about: its woods, its rock
standing out of the ground, the gullies between.

WHAT NOBODY SET OUT NEVER LIES IN A LINE: rocks off a coast, boulders under a cliff, reeds on a bank. Laid `along`, they take `bunches`
and `stray`, so that most of the line is bare and what is there lies every way off it. Most are small and very few large:
`lerp(3, 26, r2*r2*r2)`, never an even draw.

HOW MANY: a city of one tile holds up to 40000 copies in all, a row of buildings 1000 to 15000, of lights up to 20000. A
village is a few hundred houses at the most, and its fences, hedges and trees far more than its houses. In a world of many
tiles a row over the tiles is thinned far off by itself: 10000 to 40000 a row, 100000 in all.

WHAT IT STANDS ON AND IS SEEN THROUGH: how far the world goes, the land under it, the sky over it and the air between, as
`world` and `seen`, below. Choose them together, from the direction: the hour, the season, the weather, the country round
about. With a land, the place needs no ground row; without one, its ground is a row of its own, laid `one`.

WHAT IT SOUNDS LIKE: the place is heard as well as seen - a field of sounds round the listener the whole episode long.
Choose the field that suits the place you made (a harbor city its harbor, a wet one its rain), as `heard`, below. One wind is a
room's; open country is hundreds at once, near and far, each rising on its own: a `throng` of `winds`, `rains` or `leaves`.

{{language}}

Reply with JSON only, nothing before or after it: {"world": {"scale": 100, "tiles": 0, "why": "<a few words>"}, "colors": {"palette":
"<a palette>", "sets": {}}, "distributions": [ ...each row... ], "heard": {"sounds": "<a field>", "why": "<a few words>"},
"seen": {"air": "<a field of air>", "sky": "<a sky>", "land": "<a land>", "why": "<a few words>"}}.

# language

A DISTRIBUTION is one row: `{"key", "label", "members", "layout", "law", "colors", "palette", "footing",
"tiles", "shadows", "outside", "far", "most"}`, with `light`, `wanders`, `cycle` or `acts` where its copies do something and `poured` where they lie in heaps (below), worked in the order written, so a row may stand `on` or go `along` one written before it, and
keep `clear` of everything before it: write what there is one of first (a castle, a church, a gate), then walls, then
buildings, then fences and hedges, then trees.

- `key` its name; `label` what it is, in a few words.
- `members` the things it copies, each `{"thing": "<a key above, or an everyday thing's>", "share": 1, "variants": 1, "warps": [...]}`: how
  much of the row it takes beside the others, and how many variants of it are built - each the thing reshaped by
  `warps` (below), every number written `{"roll": [lo, hi]}` drawn for each variant, the first least and the last most.
  `"without": ["<a part's name>"]` leaves parts of it out here, with all that is in them: a hall `without` its crowd. `"clear": true`
  has its glass seen through, for the few a camera comes near with a room modeled behind the pane (elsewhere glass is solid).
  A building takes `"massing": {"storeys": [1, 5]}` instead: each variant is put together anew out of blocks in the thing's
  own walls, roof, trim, windows and door - so a street of one house is not one house many times. Give it 8 to 12
  `variants`; they go from the fewest storeys to the most, so let the law's `variant` follow `h`. How common each way of
  going on up is beside the others (a number, 0 never): `plain` a flat roof, `back` one block set back, `pair` two side by
  side of two heights, `twins` two alike, `corner` a turret, `row` three or four small ones, `wings` an L round a terrace.
  It is for what is built of square blocks with flat roofs; a gabled cottage keeps its own shape.
  Copies take their member by `share` (or by `pick`) and their variant at random (or by `variant`).
- `layout` where the points go: `{"use": "<a layout>", ...its numbers}`, any filled layout also taking `holes` -
  `[{"shape": "rect" | "disc", "at": [x, z], "size": [w, d]}]` where no point stands (a plaza, a lake, a river).
- `law` how each copy differs: terms in order, `[{"name": "<a name>", "formula": "<a formula>"}]`, each worked once a
  point over the names handed and the terms before it. A term named as one read back sets that; any other name is a
  step of your own.
- `colors` its parts colored apart, each from a set of colors: `{"wall": "walls", "roof": "thatch"}` (COLORS, below).
- `palette` colors each whole copy may be tinted, multiplied into its own: for a thing of one part, or a light.
- `wild` true for what grew or lies loose, whatever it is made of - coral, crystals, boulders, heaps: it stands where it comes to, on a
  slope and across a lane. Without it all but plants is taken for built, and looks for level ground off the roads.
- `footing` for what is built where the land is uneven, with a door that must open on the ground: each copy stands level with the
  land at its front, and the gap under its other sides is walled down to the land below, in stones of one size however deep it
  goes. `{"texture": "rubble", "size": 0.5, "color": "<a set>"}`:
{{#each footing_fields}}
  - `{{name}}`: {{what}}
{{/each}}
  It is for gentle and middling ground: past a `slope` of about 0.5 the wall stands taller than what is on it, so let the row's
  `keep` leave such ground bare.
- `tiles` `[nearest, farthest]`, the tiles out its layout is laid over (THE WORLD, below). A row standing `on` or `along`
  another goes wherever that one does, and takes none.
- `faces`, `{"camera": "<a way of world.passes>", "at": 0.5}`, for the few things seen from one side and made to be: each copy
  turns its front to where that camera is so far along its way, whatever way its layout has it (a castle's gate to the shot it is
  the subject of). The law's `turn` is from there.
- `outside` true hangs its copies on a ribbon's outer face, their tops pointing out (A RIBBON, below).
- `shadows` true or false (lights: false); `far` meters past which it is not drawn (0 never); `most` its most copies.

THE LAYOUTS (each: what it does; its numbers; the names it hands each point):
{{#each layouts}}
- `{{key}}`: {{blurb}} Numbers: {{fields}}.{{#names}} Hands: {{names}}.{{/names}}
{{/each}}

EVERYDAY THINGS, what people leave about a place they live in. Any row may copy one by its key; nobody need design it:
{{#each common}}
- `{{key}}`: {{line}}{{#size}} As large as life at `size` {{size}}.{{/size}}
{{/each}}
Each is as large as life at the `size` its line says, at 1 where it says none: give it that, or up to half as much again so it reads from above; leave `w`, `h` and `d` alone. The parts named may be colored
from sets, as any thing's. They belong where people do, few and uneven, and only those this place would have:
- along a street: `along` with `edge` and a `side`, and a `turn` of 90, which faces each to its street from either side.
- on open ground: `scatter` with a `size`, its `keep` asking for room (`clear`, `lane`).
- at a wall, or hung on one: `walls`, its `room` the thing's own width and height at that `size`. Clear of heads is `up` about a
  door's height; `open` keeps it to walls that look on a street.
- from wall to wall over a street: `across`.
- on a roof: `on`, `where` the top, with a `room` as wide as the thing is at that `size`, and only what is small beside the roof: a
  vase, a barrel, flowers, a flag. A market stand belongs on the ground.
- birds at rest: `on` the houses, `where` the `ridge`, its `count` a small flock and its `keep` by `on_own`, so a few roofs
  have many and most have none; or `on_lines`, along the wires. `birds_roosting` has them look about, go up together, wheel
  and settle. In a field or a yard, or on the water, the same birds with `birds_feeding`. A real bird is 30 to 90 cm across its wings.
Cloth moves by itself in the place's one wind, and whatever flies from a pole points downwind: no law turns it.

LINES THROUGH THE AIR (power lines, cables along the walls, strings over a street) are one row of layout `strung`, in a place
that would have them; most have none. It is drawn by its `kind` and works the rest out itself: what joins what, how each hangs,
clear of the houses.
{{#each nets}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}
Stand the poles first, rows of their own `along` a road's or a street's edge, and name them in `with`; the row's own `members` is
the pole it adds where a house is out of reach. Anything in `how` is set over the kind's:
{{#each net_fields}}
- `{{name}}`: {{what}}
{{/each}}
What hangs on the lines is a row after it, of layout `on_lines`.

HANDED TO EVERY POINT'S LAW, beside its layout's names:
{{#each handed}}
- `{{name}}`: {{what}}
{{/each}}

READ BACK (a term of this name sets it; left out, as it says):
{{#each reads}}
- `{{name}}`: {{what}}
{{/each}}

A FORMULA is numbers, the names above, + - * / % ^, parentheses and these functions: {{funcs}}. `patch(a, b)` is a
smooth noise, 0 to 1 and even about a half, the same everywhere for the same numbers - so scale what it reads (`patch(x * 0.02
+ seed, z * 0.02)` changes over about 50 m) and add `seed` to make the noise this place's own. `step(edge, v)` is 1 where
v is at least edge, else 0; `smoothstep(a, b, v)` eases from 0 to 1 between a and b. `pi` and `tau` are numbers of its own. A formula
is at most 60 characters: a longer one is two terms.

COLORS. The file's `colors` is `{"palette": "<a palette>", "sets": {...}}`: a palette's sets of colors, and sets of your own
beside them or, by the same name, in their place - each `"<a name>": {"colors": ["#rrggbb", ...], "shares": [...], "vary":
0.06, "blurb": "<what it colors>"}`: up to {{colors_most}} colors, how common each is beside the others, and how far a
thing's own color strays from the one it drew (0 exactly, 0.06 one batch of paint from the next, 0.2 weathered each its own
way). A row's `colors` names, for each PART of its members, the set that part is drawn from: every copy draws its own, its
walls apart from its roof. A part is a name the plan's words for the thing give one of its materials (wall, roof, base,
trim, door, leaves); a part two members share takes the one set in both; at most {{parts_most}} parts a row, and a part you
leave out keeps the color it was made in. Which color of its set a part takes is a draw, or the law's: a term
`paint_<part>`, 0 the set's first color to 1 its last (`paint_roof` from a slow noise: one quarter tiled red, the next
slate). What belongs together is close in color (three to six browns, not a rainbow); a wall and the towers on it take one
set of one or two colors with `vary` 0.03. The palettes:
{{#each palettes}}
- `{{key}}`: {{label}} - {{blurb}} Sets: {{sets}}
{{/each}}

{{#has_own_sets}}
THE AUTHOR'S OWN SETS, made for this show and standing over any of the same name: give each to the parts it is for, by its
name, before any other:
{{/has_own_sets}}
{{#each own_sets}}
- `{{key}}`: {{colors}}{{#blurb}} - {{blurb}}{{/blurb}}
{{/each}}

THE WORLD is `world`, `{"scale", "tiles", "why"}`. At `tiles` 0 the place is all there is, and beyond it the dark: right for a city
alone in the night. Above 0 the country goes on round it, that many tiles out to every side, each {{tile}} m across at a scale of 100 and as much more at a larger one, and
none like another: what is laid over them runs across every edge without a seam or a repeat. Say how many the place needs,
from what would be seen from it: 3 or 4 for a misty valley or a wood close round, 6 to 9 for open country with hills, 12 or
more for a plain seen from a height; {{tiles_most}} at the most. Distant tiles cost little (they are drawn plainer and
thinner, and not at all behind the camera), but not nothing. Past the last tile the land itself goes on to the horizon,
where `beyond` (LAND, below) raises mountains.

WHAT A PLACE COSTS TO DRAW is the faces of each thing times how many of it are seen at once, and it is mostly one or two
rows: a tuft made hair by hair and strewn by the thousand costs more than every tower together, and nobody looks at it. Spend
fine making where the camera stops. Ask for whatever covers the ground (grass, moss, pebbles, crumbs, fallen leaves) as a
few plain faces, saying in what you ask that it is strewn by the thousand and seen small.

In a world of tiles, a `scatter` or a `fields` row with `tiles` covers the country: woods, hedges, lone trees, farms,
boulders. `[0, 5]` is from the place itself to five tiles out; `[1, 9]` leaves the middle tile alone. Its law decides where
in all that ground they are, by `away`, `ground`, `slope`, `clear`, `lane` and slow noises - so that woods gather, fields
open and the slopes turn to firs. The place itself is laid by its own numbers (`at`, `size`), its lanes running on out of it
as `lines`, farms strung along them.

`world.look`, `{"at": [x, z], "size": m}`, is what the cameras go round, where that is not simply all the place's own rows.

COURSES are lines across the whole world, worked before any row: a river, a great road, a wall from horizon to horizon. The
file's `courses` is a list of them, up to a dozen, each `{"key", "label", ...}`:
{{#each course_fields}}
- `{{name}}`: {{what}}
{{/each}}
A law reads how far aside of each a place is by its key (m, below 0 on its left, the way it runs: `step(river, -20)` is all of
one bank), and `abs(...)` is how near. A row goes `along` one by its key as `of`, stands where one crosses another with
`crossing`, and a `grown` city takes them for its first streets (`roads`) or runs beside them (`follow`).
A course with a `road` is graded by itself: the land is cut and banked to it, and a hill too high for that has a tunnel through it,
so lay it where it ought to go and leave the ground to it. Where ways meet there is an open square by itself, as large as they
ask; no way is left ending in the open, and none is drawn under water, up a cliff or over mountains.
A GORGE OR A CHASM is a course with a `rise` below 0 and a short `ease`, and its walls are the land's own: broken rock all the way down,
made by itself. Lay no row of ledges, slabs or stones down them: copies spaced over a wall are seen from above as blocks floating
in rows. What is on a wall is fixed to it and touches it - a stair, a house on its struts, a cable from the brink.
A COAST is a course with a `sea`, and a bay is a bend of it: take its `through` out along one headland, round its tip, deep in
to the head of the bay and out round the other, the mouth narrower than the water inside, with a `bend` small enough to keep those turns.
Put the town and its jetties at the head of it, boats few and gathered near them, a light on a headland. An ocean's coast has a
`swell` in its land's `water` and deep water at its cliffs' feet, so that it breaks on the headlands and lies quiet inside. A road that should go on over
water needs a row of bridges laid by `crossing`.
OPEN WATER IS MOSTLY EMPTY. A bay is water from shore to shore: no rocks in it, no row of them across it. The few stacks a sea leaves
stand in `bunches` close under the headlands, `only_on` water. Size a rock by what shows over the water, not by how deep it stands:
`wet` is the depth at its place, so a `lift` of `wet - h*0.35` sets a third of it under, and one 12 m tall stays 12 m. A law
reads `wet` and `ground` where the layout put the point, before its own `dx` and `dz` move it: send it out from the shore by
the layout's `side` and `stray`.

WHAT HANGS ON THE FACE OF A TURNED THING (a mill's sails, a clock, a sign; its layout `on`) is put out the way that thing faces:
`dx` is `out * sin(rad(face))` and `dz` is `out * cos(rad(face))`, since both run along the place, never along the host. One
fixed step is right for a single turn and stands inside every other.

ROADS are whole roads along the streets you laid, for a place with traffic: paving, lanes with lines between them, a strip each
side where vehicles stand, kerbs and pavements. The file's `roads` is one record for all of them, left out where the lanes are
worn earth:
{{#each road_fields}}
- `{{name}}`: {{what}}
{{/each}}
Make the streets wide enough for what drives there: two ways of one lane with a strip to park in on both sides are twice (`lane`
+ `park`) across. What drives is a row laid `along` the streets with a routine that travels, its `lane` and `park` the roads'
own, so that each keeps to its side and its lane. What stands parked is a row of its own, `along` the same streets with
`edge` true and its `side` just inside the kerb, most places left empty by its `keep`, and only where the street is
`wide` enough. What stands by a road stands at the height of its paving by itself, whatever the land under it does: a building
whose front faces one opens its door on the pavement, or on a paved way laid to it where it is set back up to 3 m, and a lamp, a
pole or a parked car stands on top. Give none of them a `lift` for it. Name a building's door `door`, at its front. Where slow things share a road with quick ones, give the slow members a lower `goes` and the routine `passes`: the
quick ones come up behind, wait, and go by when the other lane is clear. Lamps and trees go past the kerb, `edge` true and `side` above 0.

ROUTINES are what goes on over and over, the whole episode long, each written once and used by its key. The file's `routines`
is a list of runs, `{"use": "<a routine>", "of": "<a row's key>", "with": {...}}`: `of` the row whose copies do it (left out by
one that belongs to the place, as bells do), `with` any of its numbers changed for this run. Bells ring the whole episode through, so
ring them only where a tower of the place holds bells and the direction wants them heard. What one may do:
{{#each routine_does}}
- `{{key}}`: {{what}} {{fields}}
{{/each}}
The routines there are, each with its own numbers:
{{#each routines}}
- `{{key}}` ({{does}}): {{what}} {{numbers}}
{{/each}}
A few, each with a reason, make a place lived in: what travels needs a row laid `along` the course or the streets it goes by.
Nobody keeps to a line as if on rails. One more routine on a row that travels, one that steers, has each of its copies pick a point a
way ahead, go to it by a long easy arc and correct itself from there, a little to one side and then the other and never into who is
beside it: what a person drives, walks or sails has one, a train has none. One run does for many rows: give each row `labels`, what
kind of thing it is in words of your own, and write the run `{"use": "<a routine>", "labeled": "<a label>"}` in place of `of`. A
row's own run goes before its label's.

WHAT A ROW'S COPIES DO BESIDE, each a record on the row itself, left out by every row that only stands there:
`light`, for the few things whose light falls on what is round them (a torch, a lantern, a fire):
{{#each light_fields}}
- `{{name}}`: {{what}}
{{/each}}
`mirrors`, for polished metal a camera comes right up to:
{{#each mirror_fields}}
- `{{name}}`: {{what}}
{{/each}}
`bubbles`, for what lets go of its air under water, plants most of all:
{{#each bubble_fields}}
- `{{name}}`: {{what}}
{{/each}}
`flickers`, for a light going bad:
{{#each flicker_fields}}
- `{{name}}`: {{what}}
{{/each}}
`insides`, for a building a camera comes near enough to look into: rooms behind its own windows, homes or great halls, each with doors to the rooms beside and behind it, nobody in them unless `people` says:
{{#each inside_fields}}
- `{{name}}`: {{what}}
{{/each}}
`wanders`, for a few specks that drift about one thing of the place - embers over a fire, dust at a mill's door. What hangs in the air
everywhere - spores, dust, motes - is the air's own (`dust` in `seen`'s `air`, below), never a row: only there can a person turn it down.
NOTHING ALIVE: what crawls, flies or swims is a
creature of the plan's, flown by itself, and has no row here:
{{#each wander_fields}}
- `{{name}}`: {{what}}
{{/each}}
`poured`, for what lies loose in heaps - treasure, coal, scree, shells, gravel: the row's layout and law place the MOUNDS (wide,
overlapping, some low and a few great, `h` a tenth to a third of `w`), its members are what they are heaped of, each with how
`long` one is, [least, most] m, and they lie as real things that fell. Two to seven makes of the common thing by the hundred, ten
or more of the rare ones each by the one or two: never one thing modeled as a heap. Other rows stand `on` it with `where` `over`:
{{#each poured_fields}}
- `{{name}}`: {{what}}
{{/each}}
`nestled`, for what grows thick where a camera comes near - coral, a hedge, a bed of flowers: each copy leans, turns or stays smaller
where it would pass through another. Every row growing in the same bank has it, `{}` where there is nothing else to grow round:
{{#each nestled_fields}}
- `{{name}}`: {{what}}
{{/each}}
`cycle`, for machines, and whatever goes through the same moves on one beat. Give every row of a works the same `every`, or a half or a
quarter of it, so it all keeps step; a thing handed down a line is a copy at each station that moves one station on and begins again:
{{#each cycle_fields}}
- `{{name}}`: {{what}}
{{/each}}
Each of its `moves`:
{{#each cycle_moves}}
- `{{name}}`: {{what}}
{{/each}}
`acts`, for a person or an animal seen near enough to watch, its one member `figure_room`, its law's `size`
1, or a little over. Run on a row laid `along` the lanes with `people_about` it is a crowd walking, and with `ghost` a crowd of ghosts.
A few people on a street say more than a crowd: some alone, some two together (`with`, `company`), seen from down the street and
coming toward it, the way through there slow and low. Such a row's `people_about` keeps them to the pavement with `edge`:
{{#each act_fields}}
- `{{name}}`: {{what}}
{{/each}}
Animals are as few, where they would be and seen near: deer in a field at the edge of trees, rabbits in front of them, a squirrel on
a wall or across a lane as the camera comes (`shown`). A way through to see them goes slow, low and no farther off than 30 m, on ground
kept clear of bushes. Their law's `size` is 1 too.
The figures there are:
{{#each figures}}
- `{{key}}`: {{blurb}} Does: {{acts}}.
{{/each}}

ROUND FORMS, `world.forms`, only where the place is not on open ground: a cavern to go through, a trunk to live on, a globe. A row is laid on
one with the layout `form`, its copies standing out from it, or in from the wall of a hollow one. Each:
{{#each form_fields}}
- `{{name}}`: {{what}}
{{/each}}
WAYS THROUGH, `world.passes`, where what matters is not seen from over the place: `{"only": true | false, "ways": [...]}`, four to six of
them, each taking its turn from its `from`. Keep each slow, its path clear of everything that stands, and with one thing to look at. The camera goes from each
to the next in one unbroken flight (its `transition`), never fading between them, so order them as one journey: each begins where a
camera could come to from the end of the one before in a few seconds. A way flown to opens well back and wide,
so the camera draws out gently before it goes in. What the place is known
for is held back, seen first about a third of the way in, and nothing before it gives it away: open looking away from it, backing in
over the country round the place, and let the ways before it look across the place or low along the ground with it out of frame.
With `only` true its crickets and birds are heard from the camera too, so a few of its ways go low among them:
{{#each pass_fields}}
- `{{name}}`: {{what}}
{{/each}}
A CREATURE FOLLOWED. Where the direction has the camera follow one of the plan's creatures, the way is `led` by it: it swims, walks or
flies the `path`, and the camera watches it from where it `stands` or keeps beside it (`camera`). THE CAMERA IS AN ONLOOKER, never a
passenger: most ways stand apart and hold a whole scene still, the creature small in it, coming in at one side and leaving at
another. The first is far off and high over the whole place, the next ones nearer, a few beside it for what is seen only from
close by. The frame is made for the scene, not for the creature; its path crosses that frame. Its path goes about as a living thing does, round this and over that, close by what is
worth seeing, never straight from end to end, at its own pace for its size (a fish a body length or two a second), and is as clear of
what stands as the camera's own places beside it are. Beside it THE CAMERA IS STEADY: two
places for it in a way, one slow move between them (a push, a pull, a drift alongside), three or four only where it ends in a long
pull back, and one or two `toward`. The nearness and the side change from way to way, not within one. A path is as long as the
creature covers at its pace in that way's seconds. A pull back over dunes or roofs climbs steeper than what stands between, or loses
it. Followed the whole
episode, every way is led by it, `only` is true, and each way's `glide` is 0: a cut to the same creature somewhere else. Once or twice the
camera comes right up to it and it does nothing at all (`floats`), what it is on its way to small behind it: there it is somebody.
In two or three ways THE CAMERA IS THERE FIRST: it `stands` where the path is going, looking back up it, and the creature comes to it from
far off, a speck that grows, until it is close by - best where a place is new or dark, and the creature brings the light to it.
Once it is left to its own business (`noses`), the camera drawing slowly back from it until the place it is in has come into the frame.
FROM ONE PLACE TO THE NEXT IT IS SEEN GOING: two or three quick ways of 2 to 4 seconds each between the long ones, each farther along
than the last - out past the edge of the place it leaves, over what lies between, in at the edge of the next - so nobody wonders how it
came there. A great depth or distance is told the same way, by several quick ways each much farther down it.
THE VIEWER KEEPS A MAP: the first way shows the whole place and where its parts are from one another, each after it has something in
its frame the one before had, or the next place in the back of it, and none is of darkness alone - an edge, a floor and a far side
are each marked by something lit. Others who live there pass through a shot by `with`. Its `led`:
{{#each led_fields}}
- `{{name}}`: {{what}}
{{/each}}
Each of a way's `with`:
{{#each cast_fields}}
- `{{name}}`: {{what}}
{{/each}}

WATER. A place under the sea says how the water moves in it, `world.ebb`; what drifts and the creature followed both go with it:
{{#each ebb_fields}}
- `{{name}}`: {{what}}
{{/each}}

LIGHT DRAWN ON THE GROUND. The people inside may draw on a street or a square with light, every building at once: `world.lasers`,
a list, each some layers of figures over one another, thrown from windows anywhere along it, every layer working its way from one
figure into the next in its own time, a part at a time. Large, few and uneven read as somebody drawing; many alike read as a carpet. Only where the direction asks for it. Each of them:
{{#each laser_fields}}
- `{{name}}`: {{what}}
{{/each}}

A RIVER OF VAPOR. Something glowing that streams through the air or the water far off, like a rope of wind: `world.streams`, a
list. Its `path` runs the length of what it follows, from beyond one edge of the frame to beyond another. Each of them:
{{#each stream_fields}}
- `{{name}}`: {{what}}
{{/each}}

A FOUNTAIN whose water is seen from near is `world.fountains`, a list: the water alone, thrown and falling as water does, set
over a basin and bowls that are a prop's (a prop draws no jets of its own). Each of them, then each of its `jets` and `falls`:
{{#each fountain_fields}}
- `{{name}}`: {{what}}
{{/each}}
{{#each jet_fields}}
- a jet's `{{name}}`: {{what}}
{{/each}}
{{#each fall_fields}}
- a fall's `{{name}}`: {{what}}
{{/each}}

A RIBBON. The ground need not be level: `world.ribbon` bends the whole place onto one long band through space, its world on the
inside of its loops and its bare back turned outward. Write one only where the direction asks for a world that is not level
ground. Everything else is written as if the ground were level - x across the band, z along it, 0 its middle, up off its inner
face - and is bent onto it after, so streets climb, pass overhead and come down again. Its numbers:
{{#each ribbon_fields}}
- `{{name}}`: {{what}}
{{/each}}
- `grate`: the bars over the whole of its back, one for the ribbon and none for a piece, `{"cell", "bar", "deep"}` -
{{#each ribbon_grate}}
  - `{{name}}`: {{what}}
{{/each}}
- `suns`: where the direction has suns inside the coil: a few hung along the line it goes round, unevenly and with no regard to the
  loops, still, each lighting the ground that goes round it; one set of numbers for them all and none for a piece -
{{#each ribbon_suns}}
  - `{{name}}`: {{what}}
{{/each}}
A piece, each `{"length", "bend", "aside", "roll"}`:
{{#each ribbon_pieces}}
- `{{name}}`: {{what}}
{{/each}}
CLIMES, `world.climes`, up to 6: stretches with an hour and a weather of their own, for a world wide enough to have more than one -
a far loop where it is night and snowing while the rest lies in the sun, a valley under cloud. Put one where a camera comes to it, and
where its light is true: night far from every sun. Each:
{{#each clime_fields}}
- `{{name}}`: {{what}}
{{/each}}

The band comes with its metal edges, its walls (`wall`) and the grate over its whole back: a member made for one of those is
laid over it only where it adds something - ribs hung `outside`, a few - and never a second lattice over the grate, which hides
the view it is there for.
The band is as deep as its `thick` and no deeper: a hollow or a river's bed cut lower than that is stopped there. Inside a loop
the sun stands over pale ground and white walls from all sides: a `light` of 1 to 1.3 is a full day there.
The place's heart is at z 0, where the band lies level at the foot of a loop. Cover it all: a row `[0, 24]` tiles out is laid
over the band alone, 6000 m each way at a scale of 100, and what is past that is too far off to see things on; `tiles` counts nothing else
there. A loop of `length` 2900 and `bend` 350 is about 920 m across. On a ribbon nothing goes about (no routine that travels),
no fog lies, and its `land` may have `rims`, the ground risen to both edges:
{{#each land_rims}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}

ANOTHER WORLD THROUGH IT. `through`, beside `world`, is a whole second file of distributions - its own `distributions`,
`colors`, `courses`, `world` and `seen`, never `heard` or `through` - and an `eye`, under a sky of its own. It is seen only
through the grate of the ribbon's back, as a place is through a window: the back of the band is where it is looked into from, and
it goes on past the window's edges. Its `world.ribbon`, where it has one, is a band of its own, turning another way than the
first: from inside it, its far loops are seen climbing over the roofs.
The `eye` is who looks: held at one place in it, in a street, drifting along that street for the whole episode and turning as the
show's camera turns, `{"at", "height", "speed", "rise", "lens"}`:
{{#each eye_fields}}
- `{{name}}`: {{what}}
{{/each}}
So it needs a street to stand in: a row of `blocks` or `grown` round 0, 0, walls close on both sides and taller than the eye is
high, lights along it, and the street running on long enough to see down. What is worth seeing is at the eye's own height and
up the street, never a pattern seen from above. Give it members the first world has none of, colors nothing inside has, and an
hour of its own: bright enough to read between dark bars.

WARPS a member's variants may add, each `{"use": "<a warp>", ...its numbers}`:
{{#each warps}}
- `{{key}}` ({{fields}}): {{blurb}}
{{/each}}

WHAT IS HEARD: `heard` is `{"sounds": "<a field>", "why"}`, the field of sounds the episode is heard in - each drawn anew for
the episode, its parts placed round the listener, near and far:
{{#each fields}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}

SOUNDS THAT STAND SOMEWHERE: with `world.passes` flown `only` (every way a `path` of its own), the place is also heard from where the
camera is, `heard.places`, a list. Each is one thing that sounds, at its own place, louder and to its own side as the camera comes
by, and a cut of the picture is a cut of what is heard. Give every way two to four it passes within a few times their `full`, each
standing at a thing that is really there and would sound so: a pump inside its tower, a hull that groans over the street, drums round
a hearth, with one or two that carry for hundreds of meters heard from several ways. Leave quiet where the direction wants it. With
places, the field under them is thin: one low part or two, never the same machines and creaks over again. Each:
{{#each spot_fields}}
- `{{name}}`: {{what}}
{{/each}}
`sound` is written as a field's tier is, its parts among these; `size` is how much of it there is, its `from`, `distance` and `width`
are left out, for its place says them, and any part may have a `tone`, -1 darker to 1 brighter, and a `volume` beside its others (dB):
{{#each spot_parts}}
- `{{name}}`: {{what}}
{{/each}}
A place under water says `heard.water`, 0 to 1: all of it muffled, far things more.

WHAT IS SEEN: `seen` is `{"air", "clouds", "sky", "land", "why"}`. Leave out `sky` for the dark, `land` for level ground. Each is one
of the fields below, drawn anew for the episode, or written for this place, whole, in the numbers told.

AIR, `"<a field of air>"`:
{{#each airs}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}

Or tiers written for this place, each some elements of the air by kind. Fog that should be heavy says the `most` it may hide, 0.6
to 0.85 (one that does not is thinned under a sky); a morning's lies low over water and in the hollows (`low_fog`, `follows` 0 over a
sea, 0.7 over land) and thick in its patches; it falls into a crater by itself and pools on its floor. Rain or snow all round the eye is `falling`: `{"what": "rain" | "snow", "amount" 0-1,
"near", "middle" and "far" 0-1 (drops close by, the air over the streets, curtains closing in), "patches" 0-1}`.

SKIES, `"skies": [...]` beside them in `seen`: whole skies of cloud, each out to the horizon at a scale of its own, hung one behind
another and lit by the place's own sun. They are the clouds a wide country, a coast or a mountain is seen under; one to three of
them, unlike in size and height - great towers far off, small heaps low over the land, ice over all. None at night, over a ribbon
or with no `sky`. Each is `{"shape": "<a kind>", ...}`, the numbers times that kind's own, left out where 1 will do:
{{#each cloudscapes}}
- `{{key}}`: {{what}}
{{/each}}
{{#each cloudscape_fields}}
- `{{name}}`: {{what}}
{{/each}}

THE SUN IN THE AIR, two more beside them in `seen`, for a place with a `sky` and a low sun, only where the direction would have
one. Neither is turned to a camera, so a way of `world.passes` has to look the right way:
- `"sun_rays": {...}`: god rays through the gaps in the clouds. Seen looking toward the sun (`sun_turn`: 0 is toward +z, 90 toward +x), best
  behind a tower, a ridge or a thing in the air that cuts them.
{{#each ray_fields}}
  - `{{name}}`: {{what}}
{{/each}}
  Shafts falling through deep water, dust or smoke are these too, with `around` so that they show from above and from the side. Never
  lay light as copies of a thing, whatever the plan lists: a pane or a cone standing in the air is seen as a solid slab.
- `"rainbow": {...}`: opposite the sun, 42 degrees out from the point its light goes to. Seen with the sun behind the camera, looking some
  30 to 40 degrees to one side of straight away from it, with the land low in the picture. None with the sun higher than 35.
{{#each bow_fields}}
  - `{{name}}`: {{what}}
{{/each}}

CLOUDS, `"clouds": {...}` beside them in `seen`: billowing clouds stand over the place, high over its roofs, and shade it as they
pass; on a ribbon they stand over its ground all the way round each loop. Each number left out is drawn for the episode; leave
`clouds` out where the direction says nothing of them. Left out, they are true ones, some 450 m up and as wide: right over a city, and
far over a village or anything smaller, where you write the height and the size that suit the picture. Patches of weather suit a wide or a wild country, a few and not the whole
sky: `falls` 0.1 to 0.25, and `cold` by the season:
{{#each cloud_fields}}
- `{{name}}`: {{what}}
{{/each}}

SKY: it goes all the way round the world, and it lights it - its sun or moon throws the shadows, its whole light fills the
shade, and the far land is lost in its horizon's color. `"<a sky>"`:
{{#each skies}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}
Or one written for this place, `{"top": "#rrggbb", ..., "sun_height": 12, ...}`, each left out as it says. Its colors:
{{#each sky_colors}}
- `{{name}}`: {{what}}
{{/each}}
Its numbers:
{{#each sky_numbers}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
A PLACE THAT GOES DEEP, a chasm, a shaft, a trench, has in `seen` how far down the sky's light reaches, `dark`:
{{#each dark_fields}}
- `{{name}}`: {{what}}
{{/each}}

A sky may become another over the show: `later`, `{"over": [0.1, 0.9], ...}`, the colors and numbers that are different by its
end and the shares of the show it changes between - a dawn, a nightfall, a storm coming. One that belongs to a cut begins and
ends at the very share the next shot is `from`, both numbers alike, so nothing is seen to change.

LAND, `"<a land>"`:
{{#each lands}}
- `{{key}}`: {{label}} - {{blurb}}
{{/each}}
Or one written for this place - the way to have fields, lanes worn in the ground, a hill under a castle, mountains on the
horizon - `{"shape": "<a shape>", ...its numbers, "color": "#rrggbb", "mounds": [...], "beyond": {...}, "paint": {...}}`. The
shapes: {{land_shapes}}.
Its numbers:
{{#each land_numbers}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
`mounds`, up to {{mounds_most}}, ground raised or sunk where you say, each `{"at": [x, z], ...}`:
{{#each land_mounds}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
`torn`, up to {{torn_most}}, places where a piece of the land was lifted out of the ground with all its earth under it: the crater it left,
its walls in shelves, and the piece itself hanging over it, each `{"at": [x, z], ...}`:
{{#each land_torn}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
and its colors, "#rrggbb", each left out to be the land's -
{{#each torn_colors}}
- `{{name}}`: {{what}}
{{/each}}
A row with `"aboard": true` stands on the piece: a castle, its yard, its trees. The layout `shelves` lays houses round the crater's
walls; a `grown` town whose heart is on its floor keeps to its floor, and one with its heart outside keeps out. Nothing is left
standing across the rim or the edge of a shelf, so make what stands there small enough for it.
Its edge is worth keeping. Leave turf round what stands there, laid as one of the land's `grounds`, its kind `lawn`, with `"aboard": true`, and an
`inner` share that makes it a ring; a gravel walk, clipped hedges and springs go on it. Water led to the edge goes over it: a row
with `"overhangs": true` may stand across an edge, where nothing else does. Keep the solid part of a fall short and let the
routine `falling_water` carry it on: two dozen slim pieces of the same water at its foot, each thinning away as it falls.
`grounds`, ground people have made, up to {{grounds_most}} of them: a yard, a square, a lawn, a walk round a court -
{{#each ground_fields}}
- `{{name}}`: {{what}}
{{/each}}
each a `ground` of these:
{{#each ground_kinds}}
- `{{key}}`: {{what}}
{{/each}}
`beyond`, a second land risen behind the first, in a world of tiles: a `shape` and
{{#each land_beyond}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
Mountains on a horizon are few and far larger than anything near: `massifs`, its `size` twice its `height` or more, and `summit`, `[x, z]`, where the
greatest of them stands - aside of the thing your best shot looks at, not behind it. Give the land a `reach` past their far side, and
`high_from` about half their height.
`paint`, what the ground is colored with: its colors, each "#rrggbb" and each left out where there is none of it -
{{#each land_colors}}
- `{{name}}`: {{what}}
{{/each}}
and its numbers -
{{#each land_paint}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
`water`, lying at one level over all of the land wherever the land is lower - its `color` and `deep`, "#rrggbb", and
{{#each land_water}}
- `{{name}}` ({{least}} to {{most}}, else {{default}}): {{what}}
{{/each}}
A law reads `wet`, how deep the land is under it: `step(wet, -1)` keeps a row on dry ground, and what floats has `lift` `wet`.
Lanes your `lanes` layouts cut are worn into the ground in `path` by themselves, and a grid's streets once `streets` is over 0: a city with grass between its houses looks unfinished. Painted fields stand behind their hedges when a
`fields` row is laid with its `field` the same as `field_size`.

A law may read where the land is: `ground`, how high it is under a copy (m), and `slope`, how steep (0 level, 1 at 45
degrees) - a wood thicker on the slopes, houses only where it is level.

FOR EXAMPLE, a whole file, of a caravan's camp in a desert at evening (yours is another place, with its own things, its own
laws and more of them):
```
{"world": {"scale": 100, "tiles": 5, "why": "open dunes to a far range"},
 "colors": {"sets": {
  "cloths": {"colors": ["#e7d9bd", "#c9a36a", "#9c4a34", "#3f5f73"], "shares": [5, 3, 2, 1], "vary": 0.08,
   "blurb": "the tents' cloth, mostly undyed"},
  "poles": {"colors": ["#6b4a2e", "#7d5a3a"], "vary": 0.05, "blurb": "the tents' poles"},
  "palms": {"colors": ["#5d7040", "#71804a", "#4c5f38"], "vary": 0.1, "blurb": "palm leaves"}}},
 "distributions": [
  {"key": "pool", "label": "The spring", "members": [{"thing": "spring", "share": 1}],
   "layout": {"use": "one", "at": [6, -4]},
   "law": [{"name": "w", "formula": "16"}, {"name": "d", "formula": "11"}, {"name": "h", "formula": "0.4"}]},
  {"key": "tents", "label": "The tents", "members": [{"thing": "tent", "share": 4, "variants": 4,
    "warps": [{"use": "taper", "by": {"roll": [0, 0.15]}}]}, {"thing": "tent_2", "share": 1}],
   "layout": {"use": "scatter", "size": [90, 70], "spacing": 6, "shape": "disc"},
   "law": [{"name": "near", "formula": "1 - smoothstep(0.35, 1, mid)"},
    {"name": "keep", "formula": "step(r1, near) * step(3, clear)"},
    {"name": "w", "formula": "lerp(3.4, 5.4, r2)"}, {"name": "d", "formula": "w * lerp(0.8, 1.3, r3)"},
    {"name": "h", "formula": "lerp(2.2, 3.2, r4)"}, {"name": "turn", "formula": "r4 * 360"}],
   "colors": {"cloth": "cloths", "pole": "poles"}},
  {"key": "palms", "label": "Palms round the water, and a few far off",
   "members": [{"thing": "palm", "share": 1, "variants": 3, "warps": [{"use": "lean", "by": [{"roll": [-0.8, 0.8]}, 0]}]}],
   "layout": {"use": "scatter", "size": [250, 250], "spacing": 5}, "tiles": [0, 4], "most": 9000,
   "law": [{"name": "water", "formula": "1 - smoothstep(14, 46, away)"},
    {"name": "oasis", "formula": "smoothstep(0.45, 0.6, patch(x * 0.004 + seed, z * 0.004))"},
    {"name": "keep", "formula": "step(r1, max(water, oasis) * 0.8) * step(1.2, clear)"},
    {"name": "h", "formula": "lerp(5, 8, r2)"}, {"name": "w", "formula": "h * 0.6"}, {"name": "d", "formula": "w"}],
   "colors": {"leaves": "palms"}}],
 "heard": {"sounds": "sounds_night", "why": "an open night coming on"},
 "seen": {"air": "air_clear", "sky": "sky_dusk", "why": "the light going off the dunes",
  "land": {"shape": "hills", "height": 40, "size": 260, "rough": 0.1, "flat": 60, "rise": 0.5, "color": "#b98f5c",
   "beyond": {"shape": "mesas", "height": 500, "size": 1400, "from": 900, "full": 2600},
   "paint": {"ground": "#c39a63", "ground2": "#a97f4f", "rock": "#8d6446"}}}}
```

# no_scale

world.scale: left out - how many true meters one meter of the model stands for, every length in the file a true one in meters

# toy

{{row}}: its law says nothing of how large its copies are in life - give it `h` (meters), or `w`, `h` and `d`

# alive

{{row}}: `{{thing}}` has a body, and a row only drifts it about, sliding - what lives is a creature, a small agent that walks, flies or swims by itself: leave this row out

# left_out

`{{key}}` ({{words}}) stands nowhere: the plan had it made for this place, so give it a row of its own, or a share of one

# wrong

The distributions could not be used:
{{problems}}

Write them again, whole, each problem fixed. Reply with JSON only.
