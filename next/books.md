# Writing and print

**Status.** Built: a note takes a Book by "+", and is written, covered and made ready to print in the app. Its chapters are the
markdown files beside it (`NoteCopies`, read as a chapter, a page or the back cover), listed on the card of its words, titled
Chapters there; each opens in the editor with the marks a page has and a Refine of its own, whose writer is handed the book's brief
(the note's own words and each brief beside them). The Book card (`BookCard`) sets the page, the type and the cover, and shows the
cover of each binding as the book stands; Generate makes an EPUB, and for each printed binding its pages (XeLaTeX, of the TeX the
app fetches) and its cover's sheet, a PDF of shapes. Covers are designs in `data/covers/`, bindings rows in `data/bindings/`.
design.md, "Book", has the rules.

A note takes a Paper the same way, for one document: an essay, a paper with its references, a report, a story. Its own words are the
paper, its briefs what it was written for; the Paper card says how long it is as an assignment asks, and sets its style (Essay,
APA 7, Amendment, Story: `data/papers/`) and its title block; Generate makes a Word file and a PDF. design.md, "Paper".

## Decided

- A CHAPTER IS A FILE BESIDE THE NOTE, not a note: a book is one thing on the notes list, with one brief, one history and one
  folder, and any editor opens its chapters. A chapter to be heard or shown is read by a note of its own.
- A BINDING IS THE EDITION'S SHAPE: which chapters it holds is each chapter's Printed in.
- A work already set by another build stays with that build: another typesetter breaks its lines and pages elsewhere, so its pages'
  number and its cover's sheet are set by hand on the binding.
- A PAPER IS ONE TEXT, its own note, and may be a show too: a Voice reads the same words.
- NOTHING FROM A REAL MANUSCRIPT ENTERS THIS REPO: no titles, passages or paths, in code, tests or notes. Fixtures are made.

## Next

1. [ ] **The writer across a book.** Refine on one chapter while it can read the others (a tool that lists them and reads one).
2. [ ] **A book heard.** Its chapters read one after another by a voice, each its chapter: the `main` slot says today that a note is
   one or the other.
3. [ ] **What a paper cannot hold yet.** Footnotes, tables and pictures; pages painted under their words; an OpenDocument file; an
   ebook of a story.
4. [ ] **Chapters moved by dragging**, and their list folded by part, for a book of many.
5. [ ] **A picture on a cover painted here** (`ImageGen`): today it is a file chosen. Pictures inside a chapter.
6. [ ] **An editor of the author's own** on a chapter's file: a change from outside is taken in already; a button that opens it.

## The author's to judge

- The names: Contents, Episodes, Chapters. The second design (Plate). The pages' look beside a book printed before.
- The paper styles, opened in Word itself: they are measured here in LibreOffice.
- Whether the editor is enough for hours of prose: spelling, and a page with nothing else on it.
- TinyTeX has no build for Windows on ARM, so print is missing there; the EPUB and the covers are not.
