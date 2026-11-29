# Cards

**Status.** Built: a show drawn from a deck or a box (the tarot first, any deck a brief lists or a producer invents), planned,
painted and read by agents at a table they build, dress and light, played as a pure function of show time; a table show can be
framed 9:16. Awaited from the author: a packed, lit table from a real set dresser run, judged by eye; the first rooms painted for
the tilted backdrop; a portrait episode exported and watched on a phone.

## Next

- **`flip` in the plan.** A face-down card turned up where it lies: a producer field for it and a rule telling the reader when
  it may name the card. `TableActions` already plays `flip`.
- **The dealer's tools take the staging fields** (`comes`, `lies`, `on`, `then`); `DealerTools` only places and flips.
- **Pick-a-pile episodes**: three piles, one chosen.
- **A card reading at 9:16.** The deck and a spread are laid out for the dressed 16:9 frame (`CardTable.DRESSED`), so a
  three-card spread's sides fall outside a portrait view, and the room's picture is sized for the dressed width.
- **Tools for the reader and the producer**: the reader's `check_passage` (its word range, the move phrases, what earlier
  episodes said), the producer reading an earlier episode whole; Bedrock as a writer that takes tools (Converse tool use).
- **The light**: a cloud's edge crossing the table (the sun's light shaped in each table shader's own `light()`); a screen for
  a lamp (a street lamp through a window's bars at night - screens are the sun's alone); rain running down a window; water's
  caustics; lightning's own shadows (a second directional light); the camera opening up under a cloud as an automatic exposure
  would; a card held up in a thing's shade lit as shaded.
- **Wind**: a tablecloth's hanging edge stirred by a gust. The cards stay put, so the reading stays readable.
- **Free form**: a rounding on an extrude's or a sheet's own outline (a rounded tray); a loft whose path is a coil (a conch's
  whorl); a warp on a crystal bending its flat faces.
- **What the set dresser makes heard**: a boat's timbers creaking with the swell, birdsong with the light's birds, a crowd or
  a market's murmur, thunder with its lightning, the sea's size following the wind.
- **The cloth's painted depth** (`image:height`): alignment checked finer than 96 px, and painters other than Codex.

## Surroundings round the table (an idea, not decided)

For shows whose cameras leave the table's head: past a game's table they see a void, and the room is one backdrop seen from
the head alone. The author wants a place round the whole table - a room first, later anything. Ruled out by the author: a place
built of geometry and props, and a box of four painted walls as the answer.

- **The tiled painting** (leading): an agent writes a layout as data (walls, openings, big shapes; outdoors the ground, tree
  lines, sky); its blockout is rendered from the table's middle into about 24 overlapping windows, each painted from its guide
  with its painted neighbors as references (no backend takes a mask), joined on the sphere and cast back onto the blockout, so a
  wall stands at its distance as a camera circles. Made once and kept in the Library like a prop. Risks: windows that disagree,
  guides followed loosely, light against the table's own, the poles; about 24 painter calls a place.
- **Splats**: not pursued unless views that agree can be had another way (next/likeness.md has a rasterizer).
- **Captured from a game's window**: a panorama first (the view turned by measured mouse steps, frames laid on a sphere, no
  camera to solve), splats from structure from motion later. The rights are the author's call.

## Open

- The brief's own examples and the year and hour dice still pull producers toward formulas (a period piece of that year, the
  reader stating the hour): keep, soften or drop them.
- Whether 60 looks carry a set dresser's table of 40 things, and a pile that moves with the work.
- Whether image models follow the backdrop's tilted view.
- A portrait episode on a phone. TikTok's cover and its length limits for drafts are next/upload.md's.
- Which surroundings route, if any.
