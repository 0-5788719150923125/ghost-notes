# Writing and print

**Status.** Proposed, not begun. Ghost Notes as a place to write something long and take it all the way to paper: the same
manuscript is drafted, refined with an agent, heard in voices, performed on screen, and set as a book, an ebook or a document to
hand in. The typesetting half exists as scripts outside this repo; what is general in it is made again here, as parts of the app.

## Why here

- The words are already a note: markdown, with marks (`Manuscript`, `ScriptMarks`) a printed page leaves out. One source is both
  performed and printed, and no copy is kept in step with another.
- What a writer wants from an agent is mostly built: Refine (`WriterChat`, `TextRefine`), who does which job (the Agents card),
  standing guidance (`Direction`), and what a story must stay true to (`References`).
- Every outside program is already a `Deps` row the app fetches for itself, so a person installs no typesetter by hand.
- Hearing a draft read aloud in a cast of voices, beside the editor it was written in, is what other writing tools lack.

## What is missing

- **Print.** `Exporter` makes video. Nothing sets a page for paper.
- **A work of many parts.** A note is one file; a book is many, in an order, with front matter, editions, and parts held back from
  an edition.
- **History to trust.** `NoteHistory` keeps 300 saves a note, and a slider's saves push the words' out (history.md).

## Proposed

- A PART IS AN ORDINARY NOTE, AND A WORK IS A NOTE THAT LISTS THEM. A chapter keeps its own voices, pictures, format and history,
  and opens alone. The work holds the order, the title and byline, the front matter and the editions.
- AN EDITION IS DATA: its format (a binding, an ebook, a handed-in document), its trim and margins, and which parts it holds. A
  house style is a row in `data/`, never code.
- PRINT LEAVES OUT WHAT IS FOR THE SHOW. One reading of the marks says what each is on paper: most are dropped, a delivery mark
  keeps its words, and a picture is printed only where an edition asks for it.
- NO OFFICE SUITE. The page is set by TinyTeX, which the app fetches now for formulas; ebooks and Word files by pandoc, a new
  `Deps` row run as a program of its own (it is GPL).
- A COVER IS A PICTURE WITH TYPE OVER IT, and a print wrap is arithmetic on the trim, the paper and the page count. An art style
  made for one book stays with that book.
- A work already set by another build stays with that build: another typesetter breaks its lines and pages elsewhere.
- NOTHING FROM A REAL MANUSCRIPT ENTERS THIS REPO: no titles, passages or paths, in code, tests or notes. Fixtures are made.

## Next

1. [ ] **One note to paper.** A Print card on a note: a PDF and a Word file from its Body, in one or two house styles, made on a
   worker. It proves the typesetting before anything about books is decided. If it feels bolted on, stop here.
2. [ ] **History** (history.md, its store and window), before a long work is trusted to the app.
3. [ ] **The work.** The note that lists its parts: ordered, added, taken off, opened; front matter; a count of words.
4. [ ] **Editions and ebooks.** Which parts an edition holds, its trim and margins, and an EPUB that passes `epubcheck`.
5. [ ] **The agent across a work.** Refine on one part while it can read the others, the work's `References` and its `Direction`.
6. [ ] **Covers and wraps**, sized from the page count of the last build.

## To decide

- Whether writing is a face of Ghost Notes or a smaller app made from the same core. The first needs nothing new; the second waits
  on the small core (small_core.md).
- Whether the editor is enough for hours of prose: spelling, find and replace, a page with nothing else on it, and a long text's
  speed.
- Page numbers in the words ("forty pages ago") need a second pass over the set page: worth having, or left out.
- TinyTeX has no build for Windows on ARM, so print is missing there.
