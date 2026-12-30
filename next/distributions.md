# Distributions and the City

**Status.** Built (67.md has the plan and what the build changed): a distribution is many copies of a few of the set's things,
placed by a layout (`Layouts`: one, grid, blocks, scatter, spiral, rings, along, on, each region less its holes), made their
own by a law (`Distribution`, `Terms` over named numbers) and shaped by variants (a member's warps rolled, `Deforms` on the
whole thing), every copy drawn by instancing through the prop shader (`InstancedProps`: a tint, a glow, a lit share and its
own number a copy). The City is one of Table's formats (`data/formats/city.json`): its episode's plan adds the things
(`member`, `member_2`... designed as any prop is), the `distribution` step writes where they go (`rules/table/distributor.md`,
shown the look pictures), `DistributedPart` builds the whole on a worker and `CirclingPart` circles it from high above as a
tilt-shift photograph of a model; its reader is told the show is a city seen from above (`rules/table/city.md`). The first
show is Falling High (its first two episodes went up as Rising High; the note's folder keeps the brief, the rulings and the reference); its first episode is the agents' own
city of about 11,000 copies. `tests/world/city_look_probe.gd` draws a fixture city written as a designer writes one (named
parts, a glass light), or an episode's own files (`--dir`). The camera frames the box most copies stand in
(`DistributedPart.most_stand_in`), never a ground far wider than the city; a copy draws every part at rest, a see-through one
solid in its color (`InstancedProps.drawable`).

**Street things.** Everyday things are files of data/props/common/ (`PropMakes.common`: a barrel, a stall, an awning, a flag...),
copied by a row under their file's name; a row goes on walls or from wall to wall by the layouts `walls` and `across`
(`WallSpots`), and cloth moves in the one wind (`HungCloth`). Still to judge by eye: how strong a ripple reads at each size.

**Lines.** A net of lines hung between poles, houses and walls is a row of layout `strung` (`LineNet`, its kinds data/draws/lines_*.json,
none unless named; drawn by `HungLines`), and what hangs on them a row of `on_lines`. Still to judge by eye: how thick a line reads.

**Cost.** A city costs what is drawn, never how many copies: one build per variant, one draw per mesh of each, and the city
stood again only when what it is built from changes. The first episode (11,283 copies, 43 draws, 830,000 triangles, no shadow
pass) takes 5.4 ms of the graphics card at 1080x1920, 7.7 ms at the live viewer's settings at 2160 lines, and 0.4 ms of the
app's thread a frame; its build, 1.5 s on a worker as the note opens. `city_look_probe --frames=N [--graphics=1]` measures it,
each cost taken away in turn.

**Heard.** A city is heard in a field of sounds, a distribution of them (`SoundField`): the field its distributions name
(`heard.sounds`, the distributor choosing from data/draws/ `sounds_rain`, `sounds_river`, `sounds_night`, `sounds_harbor`,
`sounds_static`, or tiers of its own), else one drawn by its number; each field's tiers drawn by their own generators, a part some
episodes have and others not, every number a roll in a sane range, played by `Soundscape` (static and a city's hum among its
parts). What stands somewhere is heard from the camera (`heard.places`, `HeardSpots`), under water muffled (`heard.water`): The
Fold is the first place with them, twenty-one; unjudged by ear. What a hand puts on the Environment card is heard there too, beside the field's own or in its place; every sound there
may begin at a moment and last so long, and insects rest as much as they are told. A busy field (wind, rain, a gutter, a hum) costs about a third of a worker core, rendered ahead.

**Seen through and stood on.** What a city is seen through and stands on is its distributions' `seen`, chosen by the
distributor: its air one of the fields of data/draws/ `air_*` (low fog, fog banks, rain, clouds below, a clear night) or tiers of
its own, else one drawn by its number - each the Environment's own elements, drawn by tiers (`AirField`); its land one of the
`land_*` fields (hills, mountains, a valley, a basin, mesas, terraces, a plain) or one written for it, else level ground - a
heightfield (`Landform`) level over the city's core, its outskirts climbing it, every copy stood on the lowest of it under its
footprint and a law reading `ground` and `slope`. Low fog, clouds and showers are layers of the air (`FogLayers`): each line of
sight marched through horizontal layers on the screen, past the miniature's sheet, a layer riding the land as far as its
`follows` says, cut into patches and swirls, carried by its own wind and lit from below by the city's glow (its lights splatted
into a low texture from above). Falling High's first episode has no `seen` and is drawn low fog by its number on level ground.
The fog costs about 1.5 ms of the graphics card at 1080x1920 (its noise one fetch of a lattice of random numbers, as many steps
as a layer's depth is crossed); the land, a second pass of the layouts to find the city's reach.

**Seen in turns.** The Camera card's city cameras take turns (`Cameras.turn_starts`, `turns_at`): the overhead circling the
whole from the start, `aerial` circling a district from about a third of the show, `street` flying down one street from about two
thirds, each turn's moment drawn a little round its share by the episode's seed and flown into over its `glide`. A street is one
the copies stand along, found from their own spacing (`DistributedPart.streets`: a line of points in meters, each at the feet of
the copies near it), and the street camera rides 4 cm over it, the height of a person among towers 6 to 40 cm tall. The
miniature's sheet comes in as the eye comes down (`CirclingPart.sheet_for`), and the fog it rides in is clear near the eye,
thickening over four of the layer's depths (`fog_layers.gdshader`, `CLEAR`); however far a line of sight runs through the layers
they hide no more than their `most` (0.6), and their swirls roll on the show's clock (`rolls`). The overhead circle eases up to
its speed over 25 s and comes a fifth nearer and about a third lower over its first 90 s, still looking at the same place.

**Lit.** A city's lights are its copies' shader numbers (`CityLights`): each member's glow follows the Environment card's light
for it, live; the card's City lights element (a city's start) has a share of the lamps flicker, lit windows drawn on the
buildings' upright faces by each window's own number (floors of 1.2 cm, whole floors dark now and then, warm or cool), and beams
running down the streets, every number rolled in a range by the element's seed. A row's own `flickers` makes one light go
bad, dipping in spells with the light it throws.

**A world of tiles.** A place may go on past its own tile: `world.tiles` says how many tiles of 250 cm out, chosen by the
distributor (0, the one place in the dark, as Falling High's first city). What is laid over tiles (`scatter` and `fields` with a
row's `tiles`) is worked from the world's own squares and one seed, so no tile is another again and nothing ends at an edge
(`Tiles`); the land is one wide heightfield with mounds, another land beyond, and its ground painted (`Landform`); a village's
lanes wind out from a green with plots along them (`lanes`). Far things are drawn by tiers of data/tiers/`land.json`: whole,
plain, a shape, nothing, by how tall they are seen, in squares culled whole (`TieredProps`).

**Clouds.** The Environment card's Billowing clouds, or `seen.clouds` where the card does not say, stand over a flat city or
over every part of a ribbon, each above its own ground (`CumulusBand`), rain or snow under as many of them as `falls` says.

**A sky.** `seen.sky` names one of data/draws/ `sky_*` or writes one: colors, sun, clouds, haze (`SkyField`, `SkyPart`); the
sun is the set's light, and the far land fades into the horizon. The Environment card's Sky element turns, dims or changes it.

**Colors and materials.** A row's `colors` gives each named part of a member a set of colors (`ColorSets`; data/palettes/, the
file's own, the author's); a material's `texture` is rubble, ashlar, thatch, shingles, boards, timbered, pantiles, logs.

**A city grown.** Courses are lines across the whole world (`Courses`: a river cut under the land's water, a wall on its ridge, a
road), read by any law as how far aside a place is, gone along by any row. A `grown` city (`StreetGrowth`) grows its streets out
from its gates and roads, forks them, stops them where they meet and fills what is between with plots. Trees have crowns of
leaves (`Crown`), the land has water at one level, and the sky's clouds shade the land as they drift (`ShowState`, one small
picture every material reads). A sky may become another over its show (`later`).

**A coast.** A course with a `sea` has the land fall away under the water on that side of it, in cliffs and coves (`Landform`).

**The sea.** Where a land's water has a `swell`, its long waves are solved once over the land they run in on (`Swell`: the mild-slope
equation, parabolic, marched in and back; two trains, so they come in sets) and known at any moment from the show's clock: bent round
headlands, spilling over shoals, thrown back by cliffs, quiet in a bay's lee. The water rises and falls by it, is white where it
breaks, and is thrown up the rocks it strikes (`SurfSpray`).

**One place, two episodes.** An episode whose plan says `set_in` stands in another's place, and adds and leaves out what it says
(`SharedPlace`).

**Ways through it.** `world.passes` writes the camera's own ways (`Passes`): along a path, down the laid street nearest a place, round a
form, each taking over where it says, by its own `transition`: flying from the one to the other in one move unless it says otherwise
(`EyeFlight`).

**Things that move and live there.** A row's `cycle` takes its copies through the same moves over and over (`Cycled`); figures stand,
lie, wander and do their `acts` (`LivingFigures`, `Wanders`), many at once in fewer faces.

**Routines.** What goes on in a place over and over is a file of data/routines/ with a contract (`Routines`): what it `does`
(travel, rise, turn, wake, ring, or fly, the small agents'), and its numbers. A file's `routines` runs them on its rows by
key; the Routines card lists them, each on or off, changed for another of its kind or tuned, and "+ Add" offers what each row can
do. What moves is drawn by the clock on the graphics card alone (`Movers`); bells are struck by `StruckBell`.
What travels may be steered by a second one (`Traffic`, `does: steer`): a point picked a way ahead, a long arc to it, a correction. One
run may be for every row with a label (`labels`, `labeled`). A row of figures walks the same way, some of them with company
(`MadeFigure`: a person of the 3D figure pipeline in a few thousand triangles).

**A ribbon.** `world.ribbon` lays the whole place on a band bent through space (`Ribbon`): everything is worked as on level
ground and bent after, land and water by their shaders, copies by their transforms. Its back is a grate that a second world, the
file's `through`, is seen through (`ThroughPart`: a stage of its own under its own sky, on a ribbon of its own where it has one,
seen by a `WindowEye`: held at one place in a street of it, drifting along, turning as the show's camera turns).
Each camera sort says which ground it is for (`Cameras.over`): the ride along a ribbon takes a turn only over one, the
district and the street only over level ground. One that circles keeps the loops out of its way (`CirclingPart.fitted`); a strip of
land's grid is closest at its middle (`Landform` `open`), and a bridge is fitted to its water: the road's level at both ends, bank to bank, its feet on the bed (`Bridging`; a prop says where its deck is, `bridge`).

**The Distributions card** (`DistributionsCard`): the crowd, each row of the open episode's city, the small agents, the color
sets and palette, an entry each.

## Next
- Water that flows: a river's current from its bed (shallow water, solved once and steady, as the swell is), a fall, the wash a
  boat leaves; and water that answers what moves in it, which needs stepping through time and so a cache by the show's clock.
- The swell carrying what floats: boats and buoys riding it (`Swell.at`), the wet of each wave left on the rock it ran up.
- Tiers for a place with no tiles, which is drawn whole at any distance (`distributed_part.gd` hands it none): light ones get away with
  it, a heavy one would not.
- Detail by the camera's path, once a city's triangles bind (about 2 million on this card): the camera's way is known before
  Play, so each copy's largest size on screen over the whole show is worked out with the build, and a copy never seen larger than
  a few pixels draws as a box in its make's colors, with no shadow; what the miniature sheet blurs needs no more. The many
  copies cost almost nothing, and the triangles go to those the camera comes near.
- The built city kept on disk, keyed by what it is built from (the file, the plan, the makes, the seed, the build's scripts),
  once a build takes more than a few seconds: a note opened again stands its city at once.
- A show's first draw may compile its shaders, a stall at Play: once traced to that, every material the city draws is drawn
  once, unseen, while the show is cued.
- A ribbon: what moves on it (routines that travel are refused there), fog, a far tail past its last piece.
- `Formula.noise2` runs -3 to 1; agents are told of `patch` (0 to 1) instead, and what is written to the old one stays.
- `path`: a thing bent along a point list (decision 2). `curve` and the rest are built.
- The Distributions card's rows with a Roll and a padlock, and a Refine that sees the place through the show's camera
  (decision 12).
- Lanes that go round a house and cross water; a river through a world of tiles; tiles made as the camera reaches them, for a
  place with no end.
- Light that spills: the glow texture the fog reads (`DistributedPart.glow_of`) read too by the land and the towers' feet - the
  colored pools of the reference. It is baked with the build, so a member's light turned down on the Environment card still
  lights the fog until the city is built again: scale its pools by member at the shader.
- Windows on the novel geometries a designer makes: today a grid in world meters on any upright face of a building member;
  next, rows of a member's own (a `windows` law per distribution: how many lit, their rhythm, a pattern's name) and windows that
  turn on and off through the night.
- Growth (Riding High): a birth time from the law, the copy grown on the graphics card from the show's clock.
- Tiers past `shadows`, `far` and `most`: `drawn: nodes` for a few whole props with their lights, a triangle cap said to the
  designer, a point tier (one glowing sprite a copy) for millions; glass seen through in a copy (drawn solid today).
- The context every agent reads says a table (`rules/table/show.md`); the City's reader rules and the brief override it today.
- The air's elements on the Environment card as a city's own, each with its Roll and padlock, as a table's are; motes (rain
  close by, snow) sized for a city seen from meters off, drawn after the miniature's sheet.
- Fog as soft as the miniature where it blurs: the layers are drawn sharp over the blur.
- The Mobile renderer: nothing in the look needs Forward+; run it there with the phone shell.
- Heard from where things stand: a field's parts and a crowd's voices at copies of a distribution (a fountain in the square,
  voices on the busy streets), near and far as the camera circles, once the bed knows the camera's way.
- The field on the Environment card, each part an element with its Roll and padlock, as a table's sound is.
- A crowd of figures.

- **Flocks and small creatures** are built and unjudged (small_agents.md); what is left of them is there: a squirrel going up a
  tree.
- **A fifth episode, "Substrate"** - one chip floating alone in space as a city, static living on it: drafted in
  dist/ep5/direction.md, for the note's Direction once "Undercarriage" is made. It asks for wires that arch between two places (a
  row of arches: `Courses` run on the ground), points of light that run a lane and wait (a Routine), and static (Agents card).

**Left of the ways.** A course's road is graded and bored (`Grades`), ways end somewhere and meet in squares (`Squares`, `WaysDrawn`).
A grown city's high streets are cut no
deeper than a cutting, and climb what is steeper. A ribbon's grid
of streets is graded too, and stops being cut where the land is steeper than a street goes. A road never goes round a hill.

## The author's to judge

- Skies of cloud (the Environment's Cloudscape, data/cloudscapes/): five kinds, three of them over Arcadia Bay; what each costs a
  frame at full size beside a whole city. They cast no shadow on the land yet, only the sky's own pattern does.
- How soon a heavy prop's plain drawing hands over to its far shape (`TieredProps.for_weight`): it keeps thousands of triangles down to a
  few dozen pixels, which is most of what a full frame costs over a whole town.
- The sun in the air (`SunAir`: the Environment's Sun rays and Rainbow, or an episode's `seen.sun_rays`, `seen.rainbow`): how bright the rays
  stand round Arcadia Bay's castle, and its rainbow over the bay, whose pass looks west for it.
- What lives in Arcadia Bay: crows along the ridges and the wires that go up together and settle, rooks in the fields, gulls on
  the bay; deer, a stag and rabbits under the castle (data/living/), a squirrel across the street.
- Rain and snow at every distance, in Learning Fields' stretches of weather and on the card.
- A multitude of winds under Arcadia Bay, and its surf.
- The city of gold on Arcadia Bay's hanging ground (`dist/gold/city.py` writes it): where the gold takes over from the dark stone, the
  creepers climbing and the red flowers opening through the show, the roots under it, the castle facing its vista, the one
  great mountain and the hills.
- Wetware (episode 4): the hall of brains, its low aisle between the racks, the roof from outside.
- The ghost's visits while a show plays (`GhostVisit`, `--ghost-visit` for one at once): how rare, how long, how far behind the cards. On a phone
  (`PhoneGhost`): how rare, how dim through a card, and how he runs on a real device.
- Seven places drawn by hand, each in its own light: Arcadia Bay's way in from the country and its coast, Arkham, Savannah Cabanas,
  Panopticon, Innerstanding, Vitamin R, Tre of Life, and U-TOE-PIA with nobody speaking.
- U-TOE-PIA's one spiral out: its pace, how soon it leaves the microscopic, whether where it ends is far enough, how rich a thing
  is at each size it is passed at, OPEN on the shop's door and its O that all but never lights, whether the beetles, mites and
  flies move as such things do and are few enough, the fine motes near the ground, the night against the cheese's yellow. Substrate's small parts and Second Six's kelp, jellies and walkers, each drawn in its thing's proportions.
- The ways: how large the squares are (a `grown` city's `squares`), how deep a road is cut before it has a tunnel (`Grades.CUT`), the
  portals' look, how low a bridge over shallow water sits.
- The suns down a ribbon's coil (`world.ribbon.suns`, [AxisSuns]): their size, their color, how far apart, how brightly they light the ground.
- The inked world and the lens flare (the Look card's Ink contours, Ink hatching, Ink and Lens flare; `WorldLook`): how heavy, how close,
  how far up the flare's dial; a Miniature's blur lies under the ink, so with much of it the color runs past the lines.
- Leaves cut at the pixel (`Crown`, shaders/foliage.gdshaderinc): how fine they are (its `LEAF_PX`), how ragged a fir's boughs, how dark
  a crown is inside. Next, the same for grass and moss on the land, whose blades are still geometry.
- What grows close to the ground (`Undergrowth`): how thick, how tall, its flowers, on level land and along a ribbon.
- The camera going with the story (`StoryPlaces`, `Cameras.story_turns`): which camera a new pair gets, and how quickly it
  comes to them.
- A flight from one shot to the next (the Camera card's "Fly there", `EyeFlight`): how quick, how far it bends past what stands between.
- Episodes of one, two or three small stories (data/draws/vignettes.json): how often each is drawn, whether they cross.
- Second Six, led by its lantern fish (`LedWay`; cuts between ten ways): how lazily it swims (`PropBody.sways`, how its
  lamp swings: `LedWay.SWINGS`, `DIES`), how still the camera is beside it (`LedWay.EASES`, `TURNS`), the avenue of glass towers and
  its empty halls (`Insides` `halls`), its silence, how thick the coral is and how it surges, how black the descent is, how fast its light opens on the hoard
  and how far that is seen; the winding road pressed through the gold. It draws about three times what is drawn easily.
- "Learning Fields Hypothesis": the other world's street through the grate (how bright, how thick the bars, how fast it goes by), the rides along the ribbon, the stars.
- Arcadia Bay at dawn: how dark it begins, the lamps and windows waking, the traffic, the bells' loudness.
- The routines as they come: how fast carts and boats go, how thick the smoke, how far a driver drifts (`drives_by_hand`).
- Arcadia Bay's street: the two walking toward us, the spiders beside them, the sign to Falling; how rough its roads are (the roads'
  `rough`), the stones beside them, the railway and its train (no smoke yet: what rises cannot travel); the lawn, beds and springs round
  the castle's golden quarter, their water going over the edge.
- The second episode: the village, its colors and stone, the land out to the mountains, the sky; how much the miniature's blur
  hides of the far land.
- The Distributions card: whether the crowd, the rows, the small agents and the colors belong together as they are laid out.
- The first city against the reference: density, the towers' slenderness and their faint glow, the lights' size and bloom,
  the blur.
- The camera's height, distance and speed (the Camera card's Circling row) for a portrait video; the three turns and where
  they fall, the district's height, the street at 4 cm (the towers' flat faces up close, the fog it is in).
- Whether the voices over a city hold for just under three minutes (a Short).
- The low fog over the first city and the plain past it: how thick, how pale, how much the city's glow lights it; the hills
  as the distributor chooses them; how much it rolls, and its Most hidden (0.6) from the district and the street.
- City lights on Falling High: the flicker, the windows' size and glow in the street, the beams' speed and count; the overhead
  camera's ease and descent (Eases in 25 s, Nearer 0.2, Lower 0.35 over 90 s).

**Left for a render.** An export could draw every copy at its nearest tier however far off it stands, paying in time for what live
play cannot: the tiers' distances (`data/tiers/`, `RaptorCoat.TIERS`) scaled by one number the exporter sets.
