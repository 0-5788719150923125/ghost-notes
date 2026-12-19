# One repository, every platform

**Status.** Built: every note is listed on every platform, gray where it has parts that platform cannot run
(`Components.out_of_reach`, from `Capabilities`), its words open to writing; the desktop's history is sent to a private
repository in SHA-256 (`HistoryBackup`, `Git.rehash`). Not built: anything coming back by itself, and any connection from a
phone or a browser.

## Next

1. **The desktop takes in what changed elsewhere.** Fetched as ghost starts, as its window is come back to and on a quiet
   interval. A note only the other side changed is written; one both changed keeps both, the other's beside it as a copy, and
   says so. A note open with words not yet written is never replaced. `HistoryBackup.take_in` joins the histories and
   `bring_back` writes only what is missing: a changed note is the new part.
2. **A phone connects.** GitHub's web API in place of git: the tree of `main`, the notes' files, then a blob, a tree, a commit
   and the branch moved, never forced. It reads a SHA-256 repository, and answers a browser (it allows any origin). Notes and
   their briefs alone; a phone commits as the desktop does (`Kept:`, `By:`, `At:`).
3. **The sign-in.** A fine-grained token for that one repository, kept in the app's own storage. In a browser any script on
   the page could read it: kept for the session unless asked.
4. **The web.** An export preset and the Compatibility renderer, opening the phone's shell; then which parts can run there, a
   row of `Capabilities` at a time.

## To judge

- Whether a gray note reads as "waits for a desktop" or as "broken".
