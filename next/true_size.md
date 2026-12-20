# True size

**Status.** Places and what is in the air are true, stored in meters and shown in the unit that suits them. Rising High's ten places name their scale (below). A prop is drawn in centimeters and says how much one of them truly is (`unit`), and is shown at its true size.

**Next.** Nothing until a show needs it (Left).

**Decided.** Lengths are stored in meters. What is in the air is as large as it truly is, by default, in whatever world it is in. Nothing is marked as oversized: a thing's own size multiplier already says it.

**For the author to judge.** The scale of each place and the size of each shipped thing, read off its drawing and not told by anyone; how the settings read; the sky over a new city, its eagles, clouds, fireworks and windows now true.

## The scales

How many true meters a meter of the model is. A wrong one changes what the sizes read, never the picture; it is changed by writing the file's lengths again at another (`TrueLengths.drawn`, then `written`), never by editing the number alone.

| Place | Scale | | Place | Scale |
|---|---|---|---|---|
| 671212, Dystopia | 1000 | | 285613, Savannah | 12 |
| 130507, Arcadia Bay | 100 | | 417358, Innerstanding | 10 |
| 368564, Learning Fields | 100 | | 122446, U-TOE-PIA | 0.2 |
| 946027, Panopticon | 100 | | 618253, Vitamin R | 0.01 |
| 559871, Tre of Life | 100 | | 734190, Arkham | 65 |

Each place's file says the clouds, fireworks and city lights it was made with (`seen`), so its sky is the one it had.

## What it is for

A thing is the size it is. An apple is 8 cm in a kitchen, in a city and on a planet, and whatever places it needs to know nothing else. The same numbers reach from a cell to the universe. A person reads each in the unit that suits it: mm, cm, m, km, lightyears.

## What is stored, what is read, what is drawn

Three things, each its own:

- **Stored: the true length**, one unit everywhere, a 64-bit number.
- **Read: the unit that suits it**, chosen as it is shown, never written down.
- **Drawn: the stage**, a few meters across whatever it holds. The graphics card works in 32-bit numbers, and the fog, shadows, blur, physics and `near` / `far` are tuned to that size, so the stage keeps it.

A place has a **scale**: how many true meters one stage meter stands for. Stage = true / scale, worked in one place as a file is read (`TrueLengths`). A tabletop is 1.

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

A prop's parts are drawn in centimeters of its own, and it says how much one of them truly is (`unit`, meters, kept by each version beside its parts: `ThingLibrary.unit_of`). It changes nothing that is built, so no picture, hash or finished step knows of it. Nothing inside a prop is rewritten, its bounds (`Props.MAX_SIZE`, 300) hold, and a cell and a galaxy are made by the same maker.

- One that says nothing is drawn life-size: 0.01.
- What is designed for a place is a centimeter to the meter: `unit` 1 (`PropMakes.ROLES`, `member`).
- A thing of data/props/common/ drawn larger or smaller than life says its own, and a distributor is told the `size` at which it is as large as life. Those numbers are estimates.
- A prop refined is as large as the version it came from.
- A copy's size in a place is its true size, said by its row's law. A `size` other than 1 then means larger or smaller than life, and is the one place that is said.
- A row of copies says its range: "town house, 11 to 15 m tall".

## What is in the air

A cloud, an eagle, a burst of fireworks: its default, its roll and its bounds are true lengths, the same in every world. An eagle is about 0.9 m long, so over a city at 1000 it is a speck or not seen at all, and that is right. An author who wants it seen makes that one larger.

A real cloud stands 450 m up, so over a village it is out of the frame. A place that wants one seen says it lower and smaller (`seen.clouds`).

## Left

1. **The agents' words** beyond a place: the designers', dressers' and refiners' rules say centimeters, which is what a prop is drawn in and what a tabletop's things are. What a distributor writes is not checked against known sizes (a door, a storey, a car).
2. **A tabletop's own lengths** (fog, flames, cameras' feel) are stored in centimeters and shown by `Measure`; they become `length` with the first thing that needs them to.
3. **Frames.** A place within a place, and a camera that travels between them: the next frame built before it is reached, the stage's origin and scale handed over where the two pictures agree. This is what reaches cells and galaxies; it waits for a show that needs it.

## Laws

Laws are formulas full of model numbers (`lerp(28, 40, r2)`, `patch(x * 0.02, z * 0.02)`), and which of those are lengths cannot be told by looking. `Resized` writes one again for another scale by what each name in it is (`x`, `lot_w`, `ground` lengths, `r1`, `mid` not), dividing what it reads and multiplying what it gives back. New laws are written in true lengths.

## Traps

- `Vector3` is 32-bit: its `length()` is infinite past about 1.8e19 m (2,000 lightyears) and loses figures below about 1e-19. True positions are 64-bit numbers until they are in a frame.
- `str()` writes at most 14 decimals, and `SchemaForm._trim` snaps to 0.0001.
- Things fall at the stage's pace. At 90 a true fall is far slower on the stage, so physics in a large place needs its scale told, or it looks like a toy.
- Some things are stretched to read from above (far woods at twice their size), so their true sizes will read large. That is what they are, not a fault in the conversion.
