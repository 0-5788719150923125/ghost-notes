# Bespoke code into data

**Status.** Planned. Ghost Notes is meant to be a framework that makes things, as Blender is: Blender has no desk or hands in
its code, only the tools to make them, driven by data. Much of `src/` is the opposite: particular things written as code. This
note is the plan for turning them into data on generic engines, one family at a time, until the code that names a particular
thing is gone. Its first step collects that code in one place, `src/legacy/`, so what is left to rework is visible and only
shrinks.

## The problem

- **Things written as code.** A desk (dressed, lit, its pen and the paces the pen keeps, its pages, books, letters and the
  pop-up book), Studio's hands and the sounds they make, the table (its plan, set, cards, deck, dice, a game, the sticker
  book) and Dispatch's devices are each code we maintain. Each reaches only its own show, and none can be made by a person or
  an agent: a new desk, game or device is a new script.
- **It hides among the generic.** `world/` is the engine (`Work`, `Props`, the physics, paint, liquids, lights, wind, the pen's
  engine, the spine) and, beside it, about 83 bespoke scripts (44k lines): the desk's family 43, the table's 29, the hands'
  11. Beyond `world/`: `table/` (33 scripts, 20k lines), `dispatch/` (9, 5k), the desk's and the pop-up book's rows in `row/`,
  and book-only pieces in `format/`. Together about a fifth of `src/`.
- **A folder per family is not the answer.** A `desk/` or `hands/` folder gives bespoke code a permanent home; the aim is that
  it has none.

**What counts as bespoke.** Code that names a thing a person could make with the framework (a desk, a pen, a card, a die, a
phone, a terminal) or one show's world, where a mechanism belongs (a solver, a layout, a synth, a pose, a camera). By that
test the 3D figures (`FigureBuild` builds any figure from data) and the Environment card are not bespoke, and neither are
the product's features (the reading, Likeness, Masking, the voice) - though a part of one that names a thing is.

## The approach

1. **Collect it in `src/legacy/`.** One stack folder for every bespoke script, its tests beside it in `tests/legacy/`, so
   "what is bad and needs reworking" is one place, browsable and counted. In the stack it sits above `world/` (it names the
   engine) and below `table/`, `row/`, `dispatch/` and `app/` (they name it). New work never goes there, and docs.py holds it
   to shrinking: a ledger of its scripts, where a row added fails and a row gone is deleted (as `HOT_PATH`'s list only
   shrinks).
   - **The inventory is measured, not guessed.** docs.py's reference graph says, for each candidate, what names it: the generic
     engine must name nothing in `legacy/`. Where it does, either the script is generic in truth and stays (the pen's engine:
     `PenWay`, `PenPlan`, `PenPace`; the table as a prop, `TableProp`; the parts that read the spine), or the engine's
     reference is cut first, as a method declared on the base (`WorkMember.sounds_in` replaced `WorkSounds` asking for the
     game and the assembly by name).
   - **Known knots.** The pen part and its paces are one tangle: `DeskPace` holds the `PenPart` and reads its private state,
     `EpisodePace` extends `DeskPace`, and the engine's `ReadPace` names `EpisodePace`. They move together, or the paces become
     data first (step 2's first family).
   - **Tests follow what they test.** Each moved test goes to the highest folder it names, so `check.sh --for` runs it when
     that folder changes. Tests in `tests/world/` are exempt from the typing rules (`project.godot`'s `directory_rules`);
     one moving into a typed folder is typed first.
   - **The move in one pass.** A list of moves, then every path (`src/…`, `tests/…`, `res://…`, in code, data, rules, shaders,
     notes) and every docs.py key (`folder/name`) rewritten by it, each `.uid` beside its script, the editor scan for the
     class cache (a stale one is a grey screen), `compile_check` and the moved tests. Applied while no session and no app has
     the moved files open; the sessions sharing the tree are told first.
2. **Each family into data, one at a time.** For a family: name the generic engine that should make it (one that exists -
   `Props` and roles, `SetPart`, `Layout`, the Environment, `Work` and its acts, `PropRig`, `Synth`'s recipes - or a new
   generic primitive), write its data (a definition in `data/`, its schema checked by docs.py), make the family from that
   data, hold the result to the legacy version (the same show at the same seed), then delete the legacy scripts. Each family
   deletes more than it adds. Proposed owners, smallest first:

   | Family | Its generic owner |
   | --- | --- |
   | The pen's four paces (desk, episode, read, letter) | One rule for keeping time with the voice, its numbers in data |
   | The desk (`DeskKit`, `DeskLook`, `DeskLight`) | A set recipe: props in roles, laid out by `Layout`, lit by the Environment |
   | Pages, books, letters, the pop-up book | A sheet prop with written layers (`WorkWriting`) and a typesetting recipe |
   | Hands and their sounds | A figure's limbs acting through `Work`'s acts; sounds from the physics' contacts |
   | Cards, the deck, dice, a game | Props with faces; a seeded order of props; rigid bodies and a notation; rules as data |
   | The table's world (`TablePart`, its plan, its set) | A set like any other |
   | Dispatch's devices (terminal, phones, radar, printer, receiver) | Props with screens and sound recipes |

3. **Done when `src/legacy/` holds none of it**, and no script outside it names a desk, a pen, hands, a card, a die or a
   device.

## Next

Step 1: the inventory from docs.py's graph (a candidate list per family, what names each, the knots), the stack folder and its
ledger, then the move.

## Open

- **Where the line falls** for the agents' pipelines named after their first show: the table's producer (`TableProducer`,
  `TablePlan`, its tools), Dispatch's format, the cartoon. Generic producers under a show's name, or bespoke?
- **`table/` and `dispatch/`**: into `legacy/` whole in step 1, or as their families are made from data? They are already
  apart from the engine, so moving them shows them as legacy but makes nothing more generic.
- **The folder's name** (`legacy/bespoke/`, `legacy/things/`) and whether `legacy/` itself is the folder.
- **The order** of the families after the paces.
- **The bar for "the same"**: the same frames at the same seed, or judged by eye where the generic version differs and is
  better.
