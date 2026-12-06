# Formats as data

**Status.** Done. Every format is a definition in `data/formats/` on the plain `Format` (docs.py `check_no_format_scripts`),
assembled from generic parts by key (docs/formats.md, docs/parts.md). Where one format shows something differently, a part
answers another part's question (`Format.QUESTIONS`, `Format.answerer`). One part reaches another by its key
(`Format.part_by`), and every part hears of each document change once (`took_document`). Acts belong to `Work`, the one act
engine; a format adds members to it. Things as data, the phase that followed, is done too (step 7). What each step did is
below in a line or two, and what is left is under "Left". Git history holds the full steps and the matrix of formats and
things.

## The steps

1. **Dispatch.** Its devices are parts in `world/`, each binding to the set it is handed, taking its piece of the script,
   planning in the spine's phases and posing. Its desk is a layout recipe (`data/layouts/dispatch.json`). Each device is a
   make in a role, and its script is read by `ScriptWalk` on the definition's grammar.
2. **Studio.** Its verbs move by closed-form laws as data (`VerbLaws`), laid on a surface by the layer of the kind of thing it
   is done to (`HandLayer`). An act's motion is made by `Work.motion`. What the hands hold is posed by `Work`'s member
   `HandsWork`.
3. **The desk family** (desk, Letter, the episode desk, pop-up). It is generic parts in `world/` (`PagePart`, `Pen`, `Ink`,
   `LegalPad`, the desk's set generator). `src/letter/` is gone, and the Letter keeps only its marks' layout and its camera's arc
   (`LetterPart`).
4. **Table.** Its parts are `Work`'s members (physics, paint, sheets and ink, liquids, plumes and air, assembly, the game), all in
   `world/`. The table and its cards are `TablePart` and `CardsPart` there too, and `src/table/` keeps the show the agents
   make: the producer, its agents' tools and the episode's cards.
5. **The reading formats** (novel, notebook, tablet, comic, full, auto, likeness). Each is a definition of the book's, page
   and follower parts. The comic's pages are a layout recipe, and the tablet is a prop on the drawn desk.
6. **The rules** in docs.py: `check_framework` (a part never names another part's class, a question has one answer in a
   definition, every format whose things are props answers the show audit) and `check_no_format_scripts` (no script extends
   `Format`, and a format's folder defines no laws, verbs, act reader or scheduler).
7. **Everything else as data.** Every sound a show makes as it plays comes from one synthesizer (`Synth`), its sounds recipes
   in `data/sounds/`. What the music host makes ahead uses recipes of the same schema. Music, how words are said
   (`data/delivery/acts.json`, inflection's rules), the air (`Effects`) and motion laws (`Motions.LAWS`, `VerbLaws`) are rows a
   generic engine reads.

## Left

- The hot path: `HOT_PATH` still holds 33 functions (63 reads by name a frame), down from 554.
- Dispatch: the camera's spots as rows, then the device builders, until `src/dispatch/` is nearly empty; the hollow's own
  lights as rows of `Lights`.
- Studio: keep-out volumes folded into `value`; each act's recorded tracks posed through `Work`'s own channels.
- Table and desk: one drawing of ink for both.
- The rules: no act engine (`extends Work`) in a format's folder once `WorkActs` is members.
- The pop-up book: its paper engineer run on a real note, and a whole reading played and exported; a piece off the gutter
  through a turn, pull tabs, pieces that turn with the page. Built but not yet judged by eye on a real note: richer
  spreads, citations, the cover, the case at the spine, the gutter, paper moved by hand, the lamp's shadows, the book
  closing at the end, the picture coming into focus, and the reading camera.

## The spine

Every scripted format repeats one part, the SPINE, so a format is the spine plus a placing part and its devices. The spine
follows the heard words (`ReadingFollower`). The placing part the definition names places the acts: `rests` puts them in the
voice's rests (Dispatch), `words` on the voice's words (Studio), `gaps` a group at a time in the gaps (Table's cards), and
`beats` under a beat's words (Table's work). The spine then asks what follows from where they fell, in phases
(`SpinePart.plan_after`). It answers the fades and the black, the opening's moment and the close, and which words are shown
elsewhere and so not captioned (`shown_words()`).

## Decided

- One act engine, `Work`, assuming no table; what only one format has is a part it names, generic in what it takes.
- A definition names everything by key, never a path: agents write definitions and keep them in the Dex.
- Generic parts live in `world/`, never under a format's name.

## Open

- The Table component's name: "Table" is both the component whose agents make episodes and one of its formats.
