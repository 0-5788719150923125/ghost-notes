# Seeded worlds

**Status.** Proposed, but for what is shown grayed on the Distributions card: what a world costs, counted with no graphics card
(`WorldBill`), and the numbers in the code that shape it (`ShapedBy`).

The goal: a whole world, as rich as the ones agents have written, from a number and no agent at all - and one new world made by every
CI run, which passes when the world could be built, was within its limits, and shows what it made. The method's name is research's
(research/progressive_generation.md); the way of drawing is a lottery whose tickets are chosen: every number has a least and a most,
every choice its weights, so what comes out is a surprise inside limits that are known to be good.

## What is already there

- A WORLD IS ONE FILE. `distributions.json` says its rows, courses, routines, colors, land, sky, sounds and camera ways, each with a
  schema (`Distribution.SCHEMA`), and `Distribution.problems` says what is wrong with one. Whatever writes that file makes a world.
- DRAWING IS DATA. `Draws` draws from rows of `data/draws/`: ranges, weighted choices, values that depend on others. Lands, skies,
  airs, crowds and sounds are drawn this way now; rows, courses, routines and camera ways are not.
- THINGS TO PLACE. 162 props ship in `data/props/common/`, with data's palettes, living figures, routines and clouds. Nothing has
  to be modeled for a first world.
- ONE NUMBER, THE SAME WORLD. The build is pure and seeded.

What an agent still gives is the choosing: which things belong together, how many, how large, what stands where.

## The pieces

1. **A kind of world** (`data/worlds/KEY.json`): one file for a village, a night city, a wood, a harbor. Its `gives` is a
   `distributions.json` written in `Draws`' forms. The kinds are taken from episodes that came out well: the file an agent wrote, its
   numbers opened into ranges round what they were. That is step 4 of the research note done by hand once a kind.
2. **What goes with what.** A prop says what it can be (`tags`: a dwelling, a tree, a light, ground cover) and how tall it truly is; a
   kind asks for a tag, never a name. A prop added is then in every kind it fits, and none is named twice.
3. **Limits, in three rings.** What a value may be at all (the schema's `min` and `max`). What is good for this kind (its `roll`).
   What the whole may cost (the budget). A draw outside the first is a bug, outside the third is thinned.
4. **Laws between values**, checked after the draw: a road reaches the town, nothing floats, the camera is never inside a thing, the
   middle is not empty. A draw that breaks one is drawn again from the next number of the same seed, a few times at the most, and how
   often is reported: a kind that is refused often has ranges that are too wide.
5. **The writer.** `--world KIND --seed N` writes an episode folder holding the file and its bill, and nothing of it asks an agent.

## One world in every CI run

- The seed is the run's number, so every run is another world and any one can be made again at home from its number.
- IT FAILS when the file has problems, the build errs, a law is broken past its tries, or the bill is over budget. All of these are the
  same on any machine; no time is measured.
- IT REPORTS the seed, the kind, the bill, what was drawn and refused, and a picture. A runner has no graphics card: the picture needs
  Vulkan done in software, untried here, so the first version may report numbers and a plan of the place from above.
- A NEW WORLD NEVER BLOCKS A RELEASE. A red seed says a kind is wrong, not that the commit is; it is kept in a list (`worlds/red`) that
  every run builds again until it is green, and only a listed seed that was green before stops one. A failure that cannot be told from
  chance teaches people to ignore red.
- The worlds are kept as a gallery, a row each. Looked at now and then, it is where the ranges are judged: a good one narrows a range
  round it, a dull one says what is missing.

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

## Next

- One kind, a village, from the shipped props alone, made by hand from an episode that worked; ten seeds of it looked at side by side.
- `tags` and a true height on the shipped props, checked by a unit.
- The CI job, after the tests are split over runners.
- How hard each number of "What shapes it" pulls; then the Camera and Voice cards' own.

## To judge

- Whether "What shapes it" on the Distributions card is worth its room: too many, too few, and which a person wants to move.
- Whether a world with no agent behind it can hold a story, or is a place only.
- How wide a kind may be before its worlds stop looking like one another, and how narrow before they all do.
