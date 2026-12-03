# Open work - the pop-up book and what it raised

Read `CLAUDE.md` first. Work in this session's own tree, no agents unless asked (memory: agents cost a day here). Land small,
tested steps the author can watch after a restart; say when a change adds a `class_name` (the editor scan must run before the
app's next launch, or it boots broken). Test the real thing: `tests/format/popup_app_probe.gd` plays the author's note on main,
`tests/format/book_look_probe.gd --eye x,y,z --look x,y,z` photographs the book up close.

The author's note: `/home/crow/repos/rift/papers/cut-it-out/cut-it-out.md` (READ-ONLY), its design
`~/.local/share/godot/app_userdata/ghost/readings/cut-it-out-8e1b6af1/popup.json`.

Uncommitted at hand-off (tested): `src/world/bound_book.gd`, `src/world/popup_part.gd`, `tests/format/popup_check.gd`,
`tests/format/popup_camera_check.gd` - the pieces cut to the wedge between their pages, the cut-outs casting their own shadows,
the leaf's quarter-circle roll into the gutter (`BoundBookPart.leaf_rise` mirrors `LEAF_SHADER` line for line), the gutter's tone,
the gutter block's dark top, the floor's fade one gradient, the open book's spine strip.

## In order of priority

1. ✅ DONE - **The spine: the two boards are still not bound.** Seen from the side as the cover opens (the closed and opening book), the
   front board swings on its own and nothing joins it to the back: no cloth spine across the back of the book. `BoundBookPart`
   hangs the front board off `_pivot` at x 0; the make's `spine` part (`data/props/bound_book.prop.json`) is hidden while open,
   and `_join_boards` (a cylinder at the joint, the boards' cloth) only rounds the joint seen from the head and foot while open.
   What is wanted: a real case - a spine panel of the boards' cloth across the back, the depth of the page block, hinged to both
   boards, that bends as the front board swings (closed: a flat back with the title's spine; open: flat under the gutter).
   Render the cover opening from the side and the open book from the head before and after.

2. ✅ DONE (but for the hairline crack at the spine as a leaf lifts, still open) - **The gutter done as a printer would.** A floor picture printed across the spread (`PopupPart.book_draw_image`, `span`) is
   cut in half and each half printed on its page's own leaf so it folds into the crease with the paper - any shade on the paper
   then lies on it exactly as on the white page. Check today's leaf mapping (`LEAF_SHADER`: UV across the leaf by arc length) does
   that already for what is drawn into the page texture; if the picture still reads as laid over, find what differs (the page
   target's resolution near the gutter, the `tap` filter, the leaf's mesh density over `CURL_INTO`) and fix it at the source.
   Then drop the painted band (`GUTTER_TONE`/`GUTTER_DEEP`) if the roll's own lighting carries it. Also: a hairline black crack
   at the spine as a leaf lifts (was red; now the gutter block's dark top shows through) - acceptable, better gone.

3. ✅ DONE - **Add a prop: the whole Dex, and agents to make new ones.** The Props card's "+ Add a prop" offers only `DeskLook.THINGS`. Offer
   every kept prop in the library (`ThingLibrary`, `LibraryProps`) to stand on the desk, placed by the desk's packer like any thing,
   kept in the desk rows; and a "New prop..." that prompts an agent to design one, as Refine does (`PropRefine`,
   `LibraryVersions.refine`, `RefineDock`), kept in the library and set on the desk. Adding a tower candle once crashed the app;
   the `LateLabel`/`MeshFaces` fixes should hold - confirm with the probe.

4. ✅ DONE - **Move and rescale each paper piece by hand.** Each layer of a spread (scenery, floor, cut-outs) gets fields on its Pictures
   card or Props entry: its place (`x`, `z`), its size (`size`/`scale`), its folds' turn - written into the note's design
   (`PopupDesign`, `popup.json`). A piece always rests on its page: clamp so nothing can be pushed through the paper or off it (feet
   on the page, depth within it, height at least a floor). The author's case: a pillar on scene 1 stood far too small.

5. ✅ DONE - **The desk's seed onto the Props card, reversible.** Remove `Seed` from the Format card (`DeskLookPart`'s row) and rebuild it on
   the Props card as the Sound card's code is (`BlockCode`: reversible, never a hash): every prop's settings (turn, place, size,
   make, top, mat) held in the code, so a hand-set value changes the code and the code reproduces it; Roll draws again only what is
   not pinned. Recorded in `next/formats_matrix.md` ("A desk's seed and its things' settings").

6. **The proportion regeneration.** The engineer's rules now say: scale first and kept, true sizes by kind, sparse spreads fixed by
   composition only (`rules/popup/engineer.yaml`). The author was to Delete all on the Pictures card and ⟳ "The spreads made in
   layers". Confirm the design came back with `kind`/`sizes`/`scale`, and the soldiers, pots and trees are true to each other.

7. **The hot path.** `HOT_PATH` (`scripts/autodoc/maps.py`, `check_hot_path`) holds ~215 functions read by name each frame; it only
   shrinks. Type them away in batches (`scratchpad/hot_regen.py` regenerates the list), as the matrix's "hot path's remaining rows"
   says.

8. **The desk and its mat as real props, refined and made by agents.** Today the desk's top is set by properties alone (`DeskMake`
   on the Props card's "The desk": made, color, boards, inlay) and the mat is a layer of the top (`DeskLook.mat_layer`), neither
   kept in the library nor refined into versions. Make them props in roles any make can play, as the book became (`PropMakes`,
   `ThingLibrary`, refine and versions, the Dex): ask an agent for "a fancy stone desk" and play it, or one day an L-shaped desk or
   one with a hutch - so the desk is a thing of any shape, its working surface (where the pad, the book and the things stand) said by
   the make, not a slab the code draws. The same for the table show's table and the Dispatch desk, one kept desk (next/library.md
   already names this step). The desk's packer and lights must read the make's surface and size.

9. **Smaller items.**
   - The camera is lazy now (`popup.json` `follow`, `read_near` 0.88, `turn_near` 0.75, `PageDrift.across_words`, `page_k`);
     portrait passes its checks only with `TALL_SLACK` 0.08 - judge portrait by eye before any portrait video.
   - The book's Props preview now matches the scene (no session cloth); the tea lights' saucer lit by its flames (`Flame.NEAR_WIDE`).
   - Commit what is uncommitted (above), then watch CI (`gh run watch`); the music session's files are its own.
   - Update `next/formats_matrix.md` and `next/roadmap.md` as each item lands.

## Done since, from reports while testing (uncommitted, tested)

- A thing placed by hand holds every other thing where it stands; Across and Depth are each set and unset on their own; a hand
  reaches the whole desk top; a placed thing stands where it is put, the open book or not (`DeskRows.set_thing_axis`).
- A library prop refined, or another of its versions used, dresses a playing desk again (`ThingLibrary.stamp`).
- The Dex's desk shelf shows the whole library, a prop already set out saying so.
- A paused show is looked over with the mouse in every format seen through a camera (`Format.look_over`, `StageLook`).
- Light shafts: Area, Across and Depth for where the beams land; Width to 12.
- A cut-out sized by hand stands as tall as its feet have page for, past what folds flat; asked for more, the card says why and
  which way it has more room. Each layer's Props entry shows its painting.
- The library no longer cuts what a part says three groups deep (`ThingLibrary.DEEP`): a line of copies kept `{}` built as three
  stray copies. Props refined before this keep the cut data: refine once more, or use the first version.
