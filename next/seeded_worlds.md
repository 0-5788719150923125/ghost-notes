# Seeded worlds

**Status.** Four kinds stand (`data/worlds/`): a table set for an episode, a village, a TOWN and a GARDEN, a place with nothing built in it. A place is drawn and played by its code, `--world CODE` (`SeededWorld`,
`WorldWriter`), and filmed by scripts/film_world.py; every CI run films one of its own, 33 seconds, for the release, of any kind of place.
A town and a garden are MADE OF PARTS (below), each part drawing from ranges known to be safe. A world's title is its made-up name alone.
It is filmed while the tests run, and done before them. What a world costs (`WorldBill`) and the numbers in the code that shape it
(`ShapedBy`) are shown grayed on the Distributions card.

The goal: a whole world, as rich as the ones agents have written, from a number and no agent at all - and one new world made by every
CI run, which passes when the world could be built, was within its limits, and shows what it made. The method's name is research's
(research/progressive_generation.md); the way of drawing is a lottery whose tickets are chosen: every number has a least and a most,
every choice its weights, so what comes out is a surprise inside limits that are known to be good.

## What is already there

- A WORLD IS ONE FILE. `distributions.json` says its rows, courses, routines, colors, land, sky, sounds and camera ways, each with a
  schema (`Distribution.SCHEMA`), and `Distribution.problems` says what is wrong with one. Whatever writes that file makes a world.
- DRAWING IS DATA. `Draws` draws from rows of `data/draws/`: ranges, weighted choices, values that depend on others. Lands, skies,
  airs, crowds and sounds are drawn this way, and by a kind of world its rows, routines and camera ways; courses not yet.
- THINGS TO PLACE. 162 props ship in `data/props/common/`, with data's palettes, living figures, routines and clouds. Nothing has
  to be modeled for a first world.
- ONE NUMBER, THE SAME WORLD. The build is pure and seeded.

What an agent still gives is the choosing: which things belong together, how many, how large, what stands where.

## Made of parts, inside safe ranges

What makes two worlds differ is which pieces came together, more than any number in them.

- A PART (`data/world_parts/`, 110 of them) is one side of a place, drawn by itself: the plan of its streets (one grid, two or three or five
  grids meeting at a slant, rings among grids, old lanes with grids grown on, flowing rows, a grown town, no streets), what is built (cottages, flat roofs, town rows, towers, round huts,
  arcades), its country (meadow, fields, sand, mesas, snow, heath, terraces, valley, island, coast, river, marsh, and one in colors no country has), what stands over it (towers, or great
  trees, mushrooms, rocks or crystals), what grows, its light, what lives there, and its three looks: an opening, a middle, a close. A kind names which may stand in each place and how often; any goes with any other.
- A PLACE'S SHAPE IS DRAWN IN PIECES THAT GO WITH ANY OTHER. How far it goes: a hamlet of ten houses to a city three hundred meters out (`size`). Where it is tallest (`form_*`: one heart, a heart to
  one side, several, a high street, none, by patches, its rim) and how much of its plan is built (`edge_*`: all, a crescent, a strip, two or three places apart, ragged, round a green, thinning out): each says one
  term of the houses' law, `near` and `there`, which every stock reads. Its streets end where its houses do (`lived`).
- MONUMENTS: none, one or as many as five, in the middle, to one side, at the edge or out on the land (`monuments`, the layout `places`), open ground round each. The cameras look at what there is to see, a monument or the tallest quarter (`fx`, `fz`), never at the middle for its own sake.
- THE LAND TAKES THREE MORE: water (`water_*`: a lake, many, a river with bridges and roads, brooks, the open sea), what stands on its horizon (`far_*`: great mountains, a range at its back, downs, table mountains, nothing) and its
  weather (`weather_*`: rain, showers, snow, fog, fog banks, dust), each chosen by the country, its climate and its light, and heard. Weather is written in the part, never a file of `data/draws/`: a new `air_*` there would be drawn by episodes already made.
- THE THREE LOOKS ARE ONE WAY ROUND: an opening says the bearing it ends on (`a1`), a middle begins a drawn step past it and says its own (`a2`), a close begins from that, so no flight between them swings half round the place.
- HOW FINELY CLIFFS ARE CUT is the land's `crags`: a fifth of the finest stands in seconds where the finest takes minutes.
- TWO PARTS WRITING A ROW OF ONE KEY WRITE ONE ROW (`SeededWorld.joined`): the plan says where houses go, the stock says what they are, and neither knows the other. They agree
  on a few names only: `reach` how far a place goes, `open` how far out what grows keeps clear, `top` how high what stands is, `lot`, `floor`, `night`.
- SEVERAL PLANS IN ONE PLACE is a layout like any other, `quarters` (`Quarters`), which an agent's city may use too.
- THE SAFE RANGES (`data/safe/`, `SafeRanges`): what a drawn world may be and still hold together, a file an area (streets, buildings, ground, plants, light, cameras), each range with a word on what goes
  wrong outside it. A part says `{"safe": "streets.lane"}`, or the upper end of it, and never a number of its own where a range is there. Widened there, it is wider in every world.
- A PLANTING IS HELD TO SO MANY COPIES by its spacing: over a wider ground it stands farther apart and larger, its pattern whole. The caps follow what a copy costs (a mushroom ten thousand triangles, a clump of flowers fifteen, a palm or a round hut thirty and more).
- A CODE GIVEN OUT GOES ON BEING READ while its kind draws as it did: a kind's version is of its text, its parts' and the ranges they name; one that draws the same places with other words says so (`same_as`).
  So a range changed makes the town's and the garden's older codes another build's.

Left: the village as parts of the town, once its codes may lapse; other plans (a harbor, a hill town over a ramp, a crater's shelves); small agents and living figures as parts; music.

## The pieces

1. **A kind of world** (`data/worlds/KEY.json`): one file for a village, a night city, a wood, a harbor. Its `gives` is a
   `distributions.json` written in `Draws`' forms. The kinds are taken from episodes that came out well: the file an agent wrote, its
   numbers opened into ranges round what they were. That is step 4 of the research note done by hand once a kind.
2. **What goes with what.** A prop says what it can be (`tags`: a dwelling, a tree, a light, ground cover) and how tall it truly is; a
   kind asks for a tag, never a name. A prop added is then in every kind it fits, and none is named twice.
3. **Limits, in three rings.** What a value may be at all (the schema's `min` and `max`). What is good for this kind (its `roll`).
   What the whole may cost (the budget). A draw outside the first is a bug, outside the third is thinned.
4. **Laws between values** (`holds`), checked after the draw, and how many of a row must have found room (`stands`): a draw that
   breaks one is drawn again from the seed's next number, eight at the most, and what was refused is said. Where one value follows
   from another it is drawn from it, so a law is a guard and seldom refuses. The camera is never inside a thing: its way aside is planned ahead (`EyeRoom`).
   WHAT IS DRAWN: where everything stands; how large the houses, trees, hedges, tower and mills are, each village's own scale and each
   copy's within it; the colors, a set by the style and season, shifted in hue, strength and lightness (`shifted`, [Draws]) and mixed
   in other shares; the soil and crops; the sky, its hour and air; which looks the camera takes, in what order, how long each and
   from where; and the sounds, which follow the season, the hour, the wind, the mills and the tower's bell. Where two must agree
   (snow and its birds, wind and the mill's sails) one is drawn from the other.
5. **The writer.** `--world CODE` writes a folder: the place, its take (the place heard, no voice), the show's settings,
   and what was drawn, refused and counted (`world.json`). Nothing of it asks an agent, or a graphics card.

## One world in every CI run

- The seed is the run's id, hashed, and any one can be made again by its code, which the release says: pasted on the notes list, or
  `ghost-notes -- --world CODE`, it is drawn and played; `scripts/film_world.py all --world CODE --dir DIR` films it. The same build draws the same
  place on any machine, to the byte; another build may not.
- FILMED ON THE PROCESSOR (Mesa's lavapipe), 1920 x 1080: triangles are the cost there and pixels are cheap (four times as many take
  1.4 times as long), so a kind says the most it may have (`triangles`), far things are drawn at their lightest
  (`--graphics detail=3`), and the picture is drawn larger and scaled down. Twelve runners share the 792 frames, after a minute or so
  of shaders compiled, which the runner's cache keeps. Each begins a few frames before its share and leaves them out (`LEAD`), and
  a place's first picture is drawn as its later ones are (tests/world/first_picture_check.gd): no join shows.
- A NEW WORLD NEVER BLOCKS A RELEASE. A red one says a kind is wrong, not that the commit is: its jobs are `continue-on-error`, and
  the release carries the last one's film. Left: a list of red seeds every run builds again until green.
- WHERE IT IS SEEN: the run's artifact `world`, and the release: `ghost-notes-world.mp4`, and a moving picture of it on the
  release's page (GitHub plays no release's mp4 in place).
- Left: a gallery, a row each. Looked at now and then, it is where the ranges are judged: a good one narrows a range round it, a dull
  one says what is missing.
- To try: a macOS runner has a graphics card of a kind (Metal, paravirtual). If Forward+ runs on it, one runner films it all.

## Seeing what there is

The same rows must be open to a person, or no one can set a range well.

- EVERY VALUE IS SHOWN, changeable or not. What a card does not offer is shown grayed, with who set it: a person, an agent, the seed, or
  its default. The schema already holds every field with its words, so the grayed rows are read from it and nobody writes them.
- WHAT AN AGENT WAS TOLD is one click from what it made. Each job keeps it already (`jobs/NAME/system.txt`, `prompt.txt`); no panel
  opens them.
- THE NUMBERS IN THE CODE ARE SEEN WHERE THEY ACT, under "What shapes it", beneath "What it costs": on the Distributions card now,
  the other cards once it is judged there. A file of data/shaping/ a card names each number, says what it does and when it acts;
  the number itself is read from the code (`ShapedBy`), so nothing is written twice.
    - WHEN: only a number that is acting now. A land of hills says nothing of blocks. That is what keeps the list short.
    - WHICH: chosen by hand for now. Left: HOW HARD EACH PULLS - how much the picture or the bill changes when it is moved a tenth -
      measured, shown beside it, and the strongest ten a card kept by it.
    - WHAT IT LEADS TO: a grayed number a person keeps wanting to move is a setting nobody made yet, and one with a pull of nothing
      need not be a number. Both lists are the ranges a seeded world is drawn from.
- WHAT A THING COSTS stands beside it: the bill's lines, grayed, on the Distributions card.
- One rule holds it: nothing is told to an agent that a person cannot find in the app.

## In the app

A world's code is pasted on the notes list (the number sign; left empty, a world nobody has seen), drawn by a second Ghost Notes with
no window (a table's at once), and kept as a note: a show in its kind's format with one episode, whole, with nobody asked and no voice needed (`CodeDialog`, `WorldNote`).
Its entry shows how it was made - its code, its seed, the build and every value drawn - and copies the code again.

- Left: A CODE THAT CARRIES WHAT A HAND CHANGED. The code is of the world as drawn. What the note changes since (a row tuned, a color, a
  prop moved, words) is small - some fifty characters each - and could follow the twelve, so that "Copy code" gives the world as it
  stands. A code is for copying, never for storing: the note stays the readable one (small_core.md).
- Left: a show an agent made is no seed's. Its place and plan are some twenty thousand characters: a file to hand over, not a code.

## Can a person without AI do it?

The bar for every show type (design.md, Principles). What each asks of an agent once it has a plan, measured by giving each the
smallest plan there is and reading what steps are left:

- **City**: its place. Done: a seed draws it.
- **Studio**, **Study**: nothing. The plan is all that is missing.
- **Desk**: nothing. Its format carries its own set.
- **Table**: its cloth, its room and its table. Done: a seed draws the table, bare of paintings.

"+" offers a show with no agent installed. An episode with nothing made has "Write it yourself" on its entry: its plan is the smallest there
is, its set is drawn from its number where a kind of `data/worlds/` is for its format, and an empty script opens. NONE OF IT IS CODE FOR A
TABLE: the pipeline's rows say what stands in place of asking (`stands` of `plan` and `table`), and a kind says which `format` and `step` it
draws (`SeededWorld.drawn`). A place begun so is not stood and counted first,
as one pasted by its code is. With an agent installed later, remaking the set asks it.

Left:

1. More of what an empty script can hold in a person's hands: a beat of work at the table, a card laid.
2. THE VOICE WITH NOTHING INSTALLED. A reading nobody speaks in needs none (`ReadingPanel.can_say`). The formant voice is made in the app
   too, and is still offered only once the voices' own program is up.

## Whole episodes from a number

The number goes on past the place: the sequence, the cuts and the ways between them, the music, the words, and what is heard, all of
it drawn, and the whole episode played, exported and made again by its code.

What a seed draws of an episode now, and what it does not:

- DRAWN: the place, its sky, weather and hour, its field of sounds, its colors, three looks and the ways between them; a table's set.
- NOT DRAWN: how many shots and what each is for; when to cut, dissolve or fly; anybody to follow; music (`Composer` makes songs, no
  kind asks it for one); a word said or shown; the title's look.

**A show is a description that can always be said more fully.** The idea is from possibility semantics (Ding and Holliday,
"Possibilities and Actuality", https://arxiv.org/abs/2612.41398, after Humberstone, 1981): what is possible is given as partial
descriptions ordered by refinement, each open to being refined, and no fully specified world has to be there first. As a way of
building:

- WHAT IS SAID IS KEPT, WHAT IS LEFT OPEN IS DRAWN. An agent's whole episode, a person's three lines and an empty note are one kind of
  thing, said more or less fully. A padlock is the same idea on one thing.
- EACH PART DRAWS FROM A NUMBER OF ITS OWN, made from the show's number and the part's name (its place in the show, never the order it
  was drawn in). So saying one thing more, or adding a shot, changes nothing else that was drawn.
- A DRAW MAY BE LOOKED INTO LATER: a house is a box until a camera goes in, and its rooms are drawn then from the house's number. The
  same house has the same rooms whoever looks, whenever.
- WHAT IS MISSING IS DRAWN IN ITS PLACE. A scene that names something from outside (a recording, a picture, a prop, a Stream, a voice)
  says what it is for as well as what it is. Where the thing is not there, one is drawn for the same purpose, and the episode says which
  were: a voice nobody has is another reader, a prop is another of its kind, a Stream is a field of sounds.

What the paper does not give: a proof that there are no possible worlds. It shows that a picture without them is consistent, by
answering an argument (Fine's) that there must be some. Nor does this app show it: that what was made was possible is
granted by both sides, and one code played by one build is as fully specified as anything here gets. The part that is
like the paper is the third point above: a world that can be looked into further without end has no last, complete description. Whether
that is worth writing up is a question for research/, once such a world stands.

Steps, each useful alone:

1. The number by name carried up to a whole episode. `Draws` already draws each of a file's `gives` by a generator of its own (its
   salt, the seed, its name); a shot, a song and a thing in a room need the same, named by where they are in the show. Checked by a
   unit: one thing said more, all else the same to the byte.
2. A SEQUENCE AS PARTS (`data/world_parts/`): shots with a purpose (arrive, look closer, follow, turn away, leave), their lengths and
   the ways between them, drawn into the storyboard an agent writes, with laws for what may follow what.
3. Music from the same number, its sections landing on the sequence's.
4. Somebody to follow: a small agent of the Dex, its way through the place, the camera's `follow` of it.
5. What is missing drawn in its place, for one kind of thing first (a prop), and said on its card.
6. Words, last and hardest: a pattern of a few lines filled from lists, or none. A show with no words is whole.

Beyond shows: a scene that is a description, a number and laws is also what a game's level is, and what a simulator is given when a robot
is trained over many varied rooms. The things here are solid and stand by physics only where a format asks (`ThrownBake`, `Swell`), so
that is a direction and no step yet.

To judge: whether an episode nobody wrote holds a person for a minute, by watching ten of them; which of the six steps does the most for
it.

## Worlds blended

Two unlike scenes in one: a small city on a table, a terminal working in a street. What is there for it, and what is not:

- A KIND IS MADE OF PARTS within one step of one format (above). Left: a kind that lays another kind in its place, each its own step: one code, each
  one's number taken from it and its name.
- A CITY ON A TABLE. The city is a part of a format like any other (`DistributedPart`), so it can be a row of a table's
  `data/formats/table.json`. To find out: its scale from a place's meters to a tabletop's centimeters, its sky and air left off, its light
  the table's, and what it costs there (`WorldBill`), which the table's camera, always near, sees at its finest.
- A THING THAT WORKS, ANYWHERE. A screen or a clock is worked by `FacePlaysPart`, which only a desk's format has: elsewhere a clock is a
  black box, so a drawn table brings none. The part in a table's and a city's format is the first step, and the smallest.

## Next

- The town's and the garden's seeds looked at side by side, `data/safe/` set by them.
- Not drawn yet: which props a kind is made of (it names them; waits for `tags`), people and birds about, the title's look.
- `tags` and a true height on the shipped props, checked by a unit: a prop is modeled at a size of its own, so a kind says every
  height itself.
- Music: a song composed from the same number, under the place.
- How hard each number of "What shapes it" pulls; then the Camera and Voice cards' own.

## To judge

- Whether "What shapes it" on the Distributions card is worth its room: too many, too few, and which a person wants to move.
- Whether a world with no agent behind it can hold a story, or is a place only.
- How strange a strange country's colors may be, and how often one comes.
- Which plans, countries and pairings are dull: a part's weight in its kind is one number.
