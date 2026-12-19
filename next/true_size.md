# True size

**Status.** Not begun. Every length is stored in centimeters of a model: a city's tower is 20 cm, a village's town house 14. What scale the model is at is written nowhere.

**Next.** Step 1, when the author says to begin.

**Decided.** Lengths are stored in meters. What is in the air is as large as it truly is, by default, in whatever world it is in. Nothing is marked as oversized: a thing's own size multiplier already says it.

**For the author to judge.** The sizes shown in the settings, at step 3, before any file is converted; the sky over a new city once its eagles and clouds are true.

## What it is for

A thing is the size it is. An apple is 8 cm in a kitchen, in a city and on a planet, and whatever places it needs to know nothing else. The same numbers reach from a cell to the universe. A person reads each in the unit that suits it: mm, cm, m, km, lightyears.

## What is stored, what is read, what is drawn

Three things that are one today:

- **Stored: the true length**, one unit everywhere, a 64-bit number.
- **Read: the unit that suits it**, chosen as it is shown, never written down.
- **Drawn: the stage**, a few meters across whatever it holds. The graphics card works in 32-bit numbers, and the fog, shadows, blur, physics and `near` / `far` are tuned to that size, so the stage keeps it.

A place has a **scale**: how many true meters one stage meter stands for. Stage = true / scale, worked in one place as a thing is set on the stage. A tabletop is 1. Estimated from what stands in them, Rising High's night city (671212) is about 1000, its village (130507) and its ribbon (368564) about 90.

## The unit: meters

The lightyear is one of the units shown. A 64-bit number of meters goes to about 1.8e308, and the observable universe is 8.8e26 across, so no size runs out of room. Every unit has the same 16 or so figures; what differs is what Godot does with very small numbers. Measured in 4.7.2:

| | An apple is | Written by `JSON.stringify` and read back | `is_equal_approx(apple, 200 m tower)` |
|---|---|---|---|
| Meters | 0.08 | exact | false |
| Lightyears | 8.456e-18 | 0 | true |
| A share of the universe, 0 to 1 | 8e-29 | 0 | true |
| Its place on a log scale, 0 to 1 | 0.5468 | exact to 13 figures | false |

- **Lightyears can be made to work**: every writer at full precision (1 of about 265 `JSON.stringify` calls asks for it), every comparison by ratio, no snapping to a fixed step, no bare `SpinBox`. One place missed turns a length to 0 with no error. An agent would also write and check `8.456e-18` where it knows `0.08`.
- **Dividing by the largest size** moves every number further toward 0, so it has the same fault, more of it.
- **The log scale holds up**, and is what a control and a camera's zoom travel along. It is a poor thing to store: it has no 0 and no negative, two lengths cannot be added on it, and its ends could never be moved without changing every file.
- Meters have a limit too: lengths under 10 micrometers compare as equal by `is_equal_approx`, so comparing by ratio (`Measure.same`) is needed at the small end in any unit.

## Where 0 to 1 and -1 to 1 belong

- **0 to 1, by ratio: how a size is chosen.** A slider over a length moves along the log scale, so a millimeter and a kilometer are both a short drag away.
- **-1 to 1: where a thing is in its place.** A place is a **frame**: a true size, a middle, and what is in it at -1 to 1 of that size, negative to the left, below and behind. The frame's numbers go to the stage. They are worked out, not stored: what is stored is the true distance from the frame's middle, so a place made larger leaves its apples alone.
- **Frames stand in frames**: a room in a street in a city on a planet. No single number can place an apple in the universe, in any unit: at its edge, the gap between one 64-bit number and the next is about 200 billion meters. Each frame's positions are only as large as the frame, so each keeps its precision.

## Props

A prop's parts are drawn in units of its own, and the prop says how much one of them truly is (`unit`, meters). Nothing inside a prop is rewritten, its bounds (`Props.MAX_SIZE`, 300) hold, and a cell and a galaxy are made by the same maker.

- A life-size thing (data/props/common/) is drawn in centimeters: `unit` 0.01.
- The village's town house, drawn 14 tall, takes 0.9 and is 12.6 m.
- A copy's size in a place is its true size. The everyday things' `size` of 0.011 goes: a barrel is a barrel. A `size` other than 1 then means larger or smaller than life, and is the one place that is said.
- A row of copies says its range: "town house, 11 to 15 m tall".

## What is in the air

A cloud, an eagle, a burst of fireworks: its default, its roll and its bounds are true lengths, the same in every world. An eagle is about 0.9 m long, so over a city at 1000 it is a speck or not seen at all, and that is right. An author who wants it seen makes that one larger.

Today's defaults were chosen by eye in model centimeters, and stand for a different size at each scale: an eagle's 30 is 27 m at 90 and 300 m at 1000. Each is written again from the real thing: its length, how high it goes, how fast.

The episodes already made keep what they show. A value an element leaves to its default or its seed is written down as drawn, by the migration, before the defaults change.

## Steps

Each leaves the app whole, and Rising High's three episodes looking as they did.

1. **`Measure`** (`core/`, pure): a true length to words and back. Steps through nm, µm, mm, cm, m, km, AU and ly, to three figures; reads "12 m", "2.3 km" or a bare number in the unit shown; compares by ratio; a length to 0 to 1 on the log scale and back. *Done when* a unit test takes lengths from 1e-9 to 1e27 m through words, JSON and a note's YAML, each back within its rounding, and its control (lightyears through the plain writer) fails.
2. **A place says its scale.** `world.scale` in `distributions.json`, written by the distributor and 1 where nothing says. The three episodes are given theirs, each checked against its doors, barrels and storeys.
3. **The form shows true sizes.** A `length` type in `data/types.json`; `SchemaForm` shows it by `Measure`, its slider by ratio where its least is above 0, its unit held still through a drag. Speeds and `x, z` places get types of their own (`speed`, `place`): they are a bare `number` and `vec2` today. "(cm)" leaves the labels and about 180 blurbs; what an agent is told gets its unit from the type. Storage is still the model's, so this step can be judged and turned back.
4. **Props take `unit`.** Every kept prop, shipped prop and episode's own; captions, the viewer and the Dex by `Measure`.
5. **Storage turns true.** One migration, below, and the defaults of what is in the air made true ("What is in the air"). `centimeters` goes from `data/types.json`; `meters` becomes `length`.
6. **The agents' words.** `rules/table/distributor.md` stops describing a model at one to a thousand and asks for real sizes; the designers', dressers' and refiners' rules follow (25 files name centimeters). Agents may write a unit (`"14 m"`), read once where it enters. A short table of known sizes (a door, a storey, a car, an oak) is told to them, and what they write is checked against it: a 140 m town house is sent back.
7. **Frames.** A place within a place, and a camera that travels between them: the next frame built before it is reached, the stage's origin and scale handed over where the two pictures agree. This is what reaches cells and galaxies; it waits for a show that needs it.

## The migration (step 5)

Run once over the repository's data and the author's own files, every file kept as a version first, with no reader left behind for the old form.

- **Plain lengths** are multiplied by the place's scale / 100. A roll's bounds and step are multiplied alike, so a seed lands on the same step.
- **Laws** are formulas full of model numbers (`lerp(28, 40, r2)`, `patch(x * 0.02, z * 0.02)`), and which of those are lengths cannot be told by looking. Each is wrapped instead: the length names it reads (`x`, `lot_w`, `ground`) divided by the factor, the length it gives back (`w`, `h`, `lift`) multiplied by it. So each name in `HANDED`, `READS` and the layouts' `names` must first say by type whether it is a length; today its words do. New laws are written in true lengths.
- **Digests.** `steps.json` knows a step by its file's digest, so a migrated file reads as changed and what follows from it as stale. The migration writes the digests again, or Generate would remake finished episodes.
- **Not touched:** shaders, physics and the cameras' engine, which get stage numbers as now. About 560 lines in `world/` multiply or divide by 100, some of them percentages: each length among them is either the one conversion or is wrong, and is read by hand.

**Held by** every copy's transform in the three episodes, before and after, within a thousandth of its size; the same seeds drawing the same numbers; a tabletop episode baked the same (`episode_bake_probe.gd --series`).

## Traps

- `Vector3` is 32-bit: its `length()` is infinite past about 1.8e19 m (2,000 lightyears) and loses figures below about 1e-19. True positions are 64-bit numbers until they are in a frame.
- `str()` writes at most 14 decimals, and `SchemaForm._trim` snaps to 0.0001.
- Things fall at the stage's pace. At 90 a true fall is far slower on the stage, so physics in a large place needs its scale told, or it looks like a toy.
- Some things are stretched to read from above (far woods at twice their size), so their true sizes will read large. That is what they are, not a fault in the conversion.
