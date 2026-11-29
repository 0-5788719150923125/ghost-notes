# Every project is a note

**Status.** Built: one kind of note made of the components attached to it, the notes list and its editor, the
panel as a deck, the Format card, "+" and detach derived from the rows, Save… moving the note, portrait for full
frame and the table, and the phone shell on the desktop. Awaited: the author's eye on the Format card and the deck
in the app, and the APK on a phone.

## Next
- The note owns the clock, feeds, moments, places and seed, and hands them to its parts; each workspace still runs
  its own session underneath.
- The reading and Masking become cards on the note's own panel instead of workspaces of their own
  (next/storyboard.md).
- One window: the note's words written in the main area and its stage shown there while it plays. A note with
  components still edits its Body in a window of its own.
- Modulation: any numeric control offset by a feed or a moment within a range drawn on the control, and a few macro
  dials that each fan out to many controls. It is data on the card that consumes it: few dials, small steps, eased
  per sentence, never a switch.
- A moment named by the part that reacts to it ("the scene cuts when a card is laid" is a setting of the scenes),
  never code in the part that makes it.
- A song and a voice on one note (a song ducks under a voice), and a show with no sound (next/storyboard.md).
- Ghosted: a component that still runs (keeps time, makes moments) but is not heard or seen, so a Short timed to a
  commercial song exports silent and the song is added on the platform.
- Diff notes: a note that names its base and keeps only what it changes (settings key by key, its own body or
  none); a table episode as a diff note of its show. Start with inherit or replace.
- "+" suggestions, and a rough cost each component declares, with "+" saying when the total is past what runs.
- A note recolors a card (`color:` in its block) over its family's hue.
- A note's generated files keyed by an id in its frontmatter, so they follow a file moved outside the app
  (`NoteUpload.folder_of` hashes the path now, and Save… carries the folder).
- A file or link dropped on the notes list makes a note with that component attached; a rename from the list.
- A tile's chip naming the note's format (it says "Format" now, since `ui/` cannot read the formats).
- One desk number shared by the Letter, the Dispatch desk and the desks under the Novel, Notebook and Tablet.
- Portrait beyond full frame and the table: tidepool, cloth, two_eyes and falling_sand tuned at 9:16; the tablet's
  camera distances fitted on both axes; single-page comic, book and notebook layouts (design work of their own).
- The rest of Table's generalization (next/cards.md): a card's size and face template, more than one card held up
  at once, the recipe's wording in a show's brief, and a dealer run by a real agent (`DealerTools` exists; no
  episode step calls it).
- Once other people have notes: a version and a migration per block, and a block whose component this build lacks
  kept verbatim behind a gray card that names what is missing.

## Decided
- Notes live in a default folder and wherever the author points, behind one storage interface (list, read, write,
  watch). A database, if it comes, is an index rebuilt from the files, which stay the source of truth.
- Each component draws from the note's seed folded with its own key, so switching one off never changes another's
  draws.

## Open
- The author's eye on the Format card and on the deck (a press bringing a card whole; `PanelDeck.PEEK`, how much of
  a bar shows in a pile).
- Masking's Markers: kept pinned in the footer (the one left-side list that still scrolls of its own), or moved into
  the deck.
- The chips under a panel's heading now say much of what the piles say: keep them?
- The APK on a phone.
- Whether the Actor becomes a format rather than a component that brings its own.
- Line-level diffs in diff notes (merge conflicts; `merge3` is there), and the database's role and timing.
