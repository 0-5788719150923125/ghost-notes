# History and backup

**Status.** Built, not yet lived with. One git repository of the app's own (`user://history/saves.git`) holds every save of
everything a person or an agent writes, shown rolled up into entries with a word-by-word diff (the Body card's and the Script
window's History...), each text's versions stepped through under its editor, side by side with
the current one (Body, Script and Direction), and sent to a private repository or a folder (Setup, backup...). What it is and how it works:
`docs/history.md`; the rule it is held to: design.md, "Every save is kept".

## Decided

- EVERY SAVE IS A COMMIT, AND THE ROLL-UP IS HOW HISTORY IS SHOWN, never a rewrite of it.
- A note in an outside folder is copied in and kept in step; the outside file is the true one, and a file gone never takes its
  copy away. No repository a person keeps is ever written.
- SOURCES ARE BACKED UP AND ARTIFACTS ARE NOT: a project is made again from what was written, close, never identical. A picture a
  person painted or brought is an artifact by this rule, and is not backed up.
- A backup holds every save. One is never forced; two machines on one backup are joined, both histories whole.
- `NoteHistory`'s copies stay, 60 a note, and a text step's versions, 40: what Ctrl+Z walks at once, with no program run.

## Size

100,000 made saves across 440 text files are 72 MB, the newest 50 listed in 0.003 s and a whole file's in 0.6 s. Real notes run
1.6 KB a save, so 100,000 of those are nearer 160 MB, some years' work. The first import, 6,246 states of 3,292 files, is 15 MB
and takes 20 s beside the open app. Size goes by the number of saves, hardly by the number of notes.

## Next

- [ ] **The diff written in**: it is read only, so no history forks.
- [ ] **Old history thins by age**, as backup software does: every save for the newest days, then every entry, then so many a month,
  then so many a year (the numbers once there is a year of real history to try them on). Whole entries, each file by its own
  saves, so a note left alone keeps its last state; one put back, named or exported from is never thinned. The one thing that
  rewrites history: rarely, into a new repository that takes the old one's place once it reads back whole, the backup replaced.
- [ ] **A thing's history in the window**: a prop's, a sound's and a delivery's texts are kept, and only their named versions are
  shown (their cards).
- [ ] **What was asked, beside what it changed**: an agent's entry names its role; the words of the turn are in its conversation.

## To judge

- The versions under the Body's and the Script's editors (`TextVersions`): whether a run of saves with no 15 minute pause is the
  right size for one step back.
- The roll-up on real days: a 15 minute pause ends an entry (`HistoryRoll.PAUSE_S`).
- The notes of `rift/animations/`, brought home: opened and played from here, and the copies left there then the author's to
  remove.
