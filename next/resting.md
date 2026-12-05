# Where a thing rests

**Status.** One rest for every placement (`Resting`, `src/world/resting.gd`): a thing stands on the highest surface under its
foot - the set's ground (a floor, a table's top, a desk's) or another thing's top - found, never written.

- **The table** (`LayoutPlacer`): a thing whose `at` puts its foot wholly over a top that holds it rests on that top as though
  its `on` named it (`LayoutPlacer.stand_at`, `_holding`); written over anything else it is moved aside, its reason naming
  what was there. `on` stays the dresser's choice; a pile stands `TableLook.STACK_MOST` (6) high.
- **A set** (`SetPart`: the Studio, Dispatch, a desk a generator dresses): each generator hands its tops (`ground`) and its floor
  height (`floor`); `Resting.rest_set` rests each thing a note's place moves, each a hand set down (`settle`, the desk's
  `placed`) and each that stood on one of those. Moved over another, a thing climbs a top that holds its foot (its middle on
  it, and half its corners or the very thing it stood on) and slides to the nearest clear spot from one that does not, or from
  anything rising through it (cut to the height it would stand at). What stood on a moved thing goes with it, turned with it.
  A thing stood in the air (a microphone on its stand) keeps its height, never below what is under it. A set written by hand
  lifts out of the floor whatever stands in it; a room is marked `ground` and never rests nor is rested on.
- **Up is a lift** over what a thing rests on (`data/facets/moved.json`, 0 to 150 cm): a note's Up below it reads as none.
- **The dresser** is told whether each thing's top holds what is set on it, how wide, deep and high (`Resting.top_of`), and the
  plan says what rests on what; its rule asks it to build the piles the reader would keep.
- **Motion and audit:** an act's path keeps a held thing over the ground (`KeepOut.box_ground`, the `ground` volume of
  `ThingTrack`; the Studio's hands lay it on), and `ShowAudit` finds a thing `sunk` in a surface a set answers
  (`audit_surfaces`, laid in the world by `RigSamples`), one as deep from its first frame said as built.

## Next

- **A floor round the chair.** The card table's recipe has no floor to dress (`data/layouts/table.json`): past the top is a
  painted room. Its floor is already ground for resting (`TableSet` hands it, `Tables.HIGH` down); a floor pile needs a floor
  zone round the chair in the recipe, the lens's check of what is seen there (most of it out of the shot), the chair as a
  thing, and the painted room matched where the floor shows. Then the dresser's rule can ask for piles on the floor too.
- **The card table in the show audit.** It answers no `audit_things`, so `sunk` reaches the Studio and Dispatch alone; the table
  has its own body audit (`episode_bake_probe.gd --audit`, "through the table").
- **The desk's own laying out** (`DeskLook._placed`) stands what it draws on the top by its own rules; only what a hand placed
  rests through `Resting`.
- **Its cost.** A Studio set with four things placed stands in about 1.5 s: each spot the slide search tries is looked under
  against every thing near it (`Resting._rest_at`; a shape's flat faces binned once, `BIN`, the rings spaced by distance,
  `SLIDE_GROW`). A set with many more things moved wants the things themselves binned by where they stand.

## Open

- The author's eye on a dressed table with piles, and on a thing moved onto another by hand.
- A Studio episode whose places pushed a thing below its surface (a camera's Up set negative to sit it into its tripod) now
  stands it on that surface: its framing may differ from what was approved.
