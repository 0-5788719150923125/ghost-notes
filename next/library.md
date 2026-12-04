# The library and the Dex

**Status.** Built: the library (`user://library/`) holds kept props, voices, sounds, deliveries, environment elements, ornaments
and textures. It is browsed in the Dex and searched by the set dresser. The Props card, roles any make can play, props refined into
versions and agent-written surfaces are built too; a book is one make, read open or lying closed in a desk's stack (`BookMake`),
its cover the make's own: a face's words are lettered as the face says (`FaceWords`: a typeface, a size on the face, an ink and
a rim, or letters cut from one of the thing's materials and raised - gilt, blind embossing), a book says its title and author
on them, and a painted cover is a plate on its `cover` face (`CoverPlate`), the book's Props entry and its every version shown
with the note's own title, author and cover picture (`BookProps`);
and the desk itself is one prop for every desk, the Dispatch desk's and each desk format's (`DeskMake`): its top's properties
set or rolled on the Props card, the mat a thing of its own. The desk is a role too (`PropMakes` `desk`): at a desk format a kept
prop plays it, any shape, its working surface its part named `top` (`DeskMake.surface_of`) - stood with that surface where the
drawn top was, the mat laid on it, the top's outline its surface's so the packer, a hand's place and the mat keep to it
(`DeskLook._stand_desk`, `_on_surface`, `reach_in`). The desk's Choose… offers every kept prop with a `top`, and "New desk…" has an
agent design one from a few words (`MakeShelf.show`, `RoleDesign.role_row`: told and held to the role's needs); opened in 3D it is
refined into versions like any prop. A refiner sees what its answer built before the version is kept - pictures of it and each
part that touches nothing (`Props.adrift`) - and puts right once what the builder read another way than it meant
(`LibraryVersions._looked_at`). Awaiting the author's verdict on a first real Refine, the names, the
3D view, the Dex, kept voices by ear, and where the setting goes.

## Next
- Many props in one role at once. An author makes several pens, each a prop playing "pen", and a scene sets out more than one of
  them. Today a role is one slot with one make (a desk's pencils repeat the same prop), and a kept prop reaches a desk only as a
  desk thing's make.
- Books standing on a shelf. A book's make lies open or closed (`BookMake`); a format that asks for a shelf would stand it closed
  and upright, a row of them, its spine's words on a `spine` face as the cover's are on `title`. A desk's stack is one make in
  several cloths: a stack of different kept books waits on many props in one role.
- Lettering a painter makes. A face's words are type (`FaceWords`); a face that says how its lettering is painted would have
  the Pictures library paint the scene's words in that style on a plain ground, cut the ground away and show the picture on the
  face, the type standing until it lands. To judge: whether an image model spells a title reliably enough to show unread.
- Face programs. The terminal, radar, scope, phone screens and clock cards are 2D programs drawn by `DispatchScreens`. Made a
  registry any face can name (`shows: terminal`), they would let a kept terminal set on a table run.
- A table show that feeds its things, such as a television at the table showing a picture.
- The Dispatch desk's chair and the satellite monitor's arm as props. `DispatchSet` builds them today.
- One kept desk for every desk. A desk format plays a kept desk; the Dispatch desk (`DispatchDesk`, its things set at fixed
  places on `DispatchSet.DESK_W`, its `things` and its `desk` part sharing the key `desk` in `DispatchScript.makes_of`) and the
  table show's table (`TableProp`, refined by `TableRefine`) do not yet. Each would stand the make on its surface as a desk format
  does, and Dispatch's set would read the surface's size.
- A desk's surface beyond a rectangle. `surface_of` is the bounds of the `top` part seen from above: an L-shaped top's empty
  corner is packed as if it were there, and the lamp and the candles stand where the drawn desk put them, on the surface or not.
- Kinds of desk (an L-shape, a standing desk, a glass top): designed today from words; the surface above would make them sit.
- A `Keys` registry every key handler reads, with `docs.py` failing a `KEY_` handled outside it, and a Keys shelf. Today
  `KeysWindow` lists the keys by hand.
- More Dex shelves, a row each: actors, components, formats (definitions an agent writes, next/formats_as_data.md) and script
  marks.
- Whole materials: color, metal and glow written as functions, kept and worn by name.
- Painted tiles: an image model's seamless tile used as a surface's color and relief.
- Export and Import of a kept ornament or texture, as props and voices are handed on.
- A new ornament compiles its pipeline on the app's thread the first time it is drawn, and a show with many may hitch once.

## Open
- A first kept desk by eye: a "New desk…" designed, played at a letter and a desk episode, the pad, the book and the things on its
  top, its legs out of the shot.
- Where the setting goes (what a scene stands on and how it is lit). The options are a Setting group on the Props card, shelves
  of desks and lights on the Dex, or both: the note's choice on the card, the ones worth keeping on the Dex.
- A first real Refine: of a prop, the terminal, the radar and a phone - and whether the look at what it built catches what a
  person would (a second agent call each refine), or the designer wants the pictures as a tool it calls as it works.
- A prop first designed ("+ Add a prop", a role's "New…") seen as built before it is kept, as a refine is.
- The names: Props, Dex, Used; face, feed, follow.
- Kept voices by ear. The first Keep on the real voice host makes its first real sample.
- The desk's things as the prop shader draws them under the desk's lamp.
- A first ornament made with a designer from the Dex. Does the swatch show an ornament well enough? Should the set dresser reach
  for kept ornaments on its own, or only when asked? And the textures on real props at the show's distance.
- Should a refined make that drops a face its role fills still be offered? Today the scene's own make plays the role and says so.
- A kept prop that looks wrong on another table could take that table's palette (a choice on its row).
- Esc quits from anywhere without asking. Ending an export may want a second press.
- A card of its own for what a note's props wear, if the Props card's group is too little.
