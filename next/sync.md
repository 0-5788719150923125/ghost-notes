# One repository, every platform

**Status.** Built: every note is listed on every platform, gray where it has parts that platform cannot run
(`Components.out_of_reach`, from `Capabilities`); the desktop's history is sent to a private repository in SHA-256
(`HistoryBackup`); a phone joins that repository with a token of the person's (`PhoneLink`, `LinkedNotes`, `GitHub`), shows the
desktop's notes, copies and episodes beside its own and writes their words; the desktop takes those in by itself
(`HistoryArrivals`). Held by a phone and a desktop in one test over a stand-in GitHub, and tried on copies of the author's own
history. No phone has run it, and nothing has been put into the real repository by GitHub's web interface.

## Next

1. **On the phone.** `scripts/build.sh --install android`, joined to the real repository, a passage changed and seen on the desktop.
2. **A second desktop.** Its settings and made things still wait for a person ("Take in what is there"), and only what is missing
   is written: a changed plan, a changed setting need rules of their own.
3. **The web.** An export preset and the Compatibility renderer, opening the phone's shell, which can join as a phone does (GitHub
   answers any origin). In a browser any script on the page could read the token: kept for the session unless asked. Then which parts
   can run there, a row of `Capabilities` at a time.

## To judge

- Whether a gray note reads as "waits for a desktop" or as "broken".
- Whether a passage with its marks showing (`<!-- speaker: Warm -->`) is pleasant to write in on a phone, or wants them drawn as chips.
- Whether making the token is easy enough, or a sign-in page (an OAuth app of the author's own) is worth it.
