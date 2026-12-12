# History and backup

**Status.** Planned, not begun. One git repository inside the app, kept by the app, holds the history of everything a person or
an agent writes: every save is a commit, shown rolled up into readable entries with a diff, and backed up by a push. A person
never needs to know it is git.

## What keeps history now

| What | Its keeper | How much | Falls short |
| --- | --- | --- | --- |
| A note | `NoteHistory`, a whole copy a save | 300 saves | a slider's saves push the words' out |
| A note's storyboard, an episode's own things | `NoteHistory.record_data` | 300 states | the same |
| An episode's steps, its script among them | `KeptSteps`, `versions/<step>/vNNN/` | 5 (`VERSIONS_KEPT`) | the script saves itself 1.2 s after typing stops (`QuietSave`), so 5 versions can be one minute's work |
| A prop, a sound, an element, a delivery | `KeptVersions` | all | nothing: versions a person names and chooses between |
| Ctrl+Z | `UndoWalk`, `UndoCursor` | the session | nothing: it walks changes, not files |
| Masking | `MaskUndo` | 200 steps, in memory | nothing |

`NoteKept`'s Restore... lists the first three by time, each a moment and at most a line. Nothing shows a diff but Refine's
conversation (`TextRefine`), and only of the writer's own changes.

## Decided

- EVERY SAVE IS A COMMIT, AND THE ROLL-UP IS HOW HISTORY IS SHOWN, never a rewrite of it. A better way to group then regroups
  everything already saved, nothing is lost to a wrong guess, and a push is never forced (but for thinning by age, below).
- An entry is a run of saves. One ends where a Refine turn begins or ends, where Generate runs, or after a pause (15 minutes to
  start from). A setting's changes and the words' are told apart, so the words can be listed alone.
- THE REPOSITORY IS THE APP'S OWN, in its folder. It never commits to a repository a person keeps, nor touches its index.
- A NOTE IN AN OUTSIDE FOLDER IS COPIED INTO IT WHOLE AND KEPT IN STEP, with the briefs beside it, so that losing the folder, or
  the repository it is in, loses no note. The outside file is the one that is true and the copy only follows it: what another
  program changed is taken when the app sees it (at launch, as the note opens, while it is open) as a save of its own, said to be
  from outside. A file gone from outside never takes its copy away: the app says it is missing and offers to put it back, there
  or in its own notes folder.
- SOURCES ARE KEPT AND ARTIFACTS ARE NOT. A backup is what a project is made again from: close, never identical. No audio, video
  or painted picture is backed up anywhere, in git or beside it.
- Git replaces the first three keepers in the table. Ctrl+Z, a thing's versions and Masking's undo stay as they are.
- Git is one of the programs the app fetches for itself (a `Deps` row with a recipe, on every platform). With none yet, every file
  still saves, and its history begins once git is there.

## What is a source

- **Kept:** notes and the briefs and plans beside them; an episode's text steps (its plan, script, passages, designs, references,
  `own.json`) and its seed; the Dex's rows with their versions (props, sets, sounds, deliveries, environments); the prompt each
  picture was painted from; Refine's conversations.
- **Left out:** takes, pictures, clips, bakes, caches, models, exports, agents' run logs, and every token and app setting
  (`ghost.cfg`).
- The list is of what is kept, by kind, each declared by the store that writes it. What no store declares is left out, so a new
  cache never finds its way in.

## Size

Measured on a made history of 100,000 saves across 440 text files (400 passages, 40 notes of 4,000 words):

| | |
| --- | --- |
| The whole history on the disk | 72 MB: the files once 1, every change of words 17, git's own records of the saves the rest |
| One save committed | 0.02 s |
| The newest 50 saves | 0.003 s |
| Every save of one file | 0.6 s; 0.13 s with git's path filters (`commit-graph write --changed-paths`) |
| A word diff across 50,000 saves | 0.02 s |
| Every save of a note that added or took out a given word (`-S`) | 0.1 s |
| Packing (`gc`) | 5 s |
| A first backup of it all, to a local folder | 7 s |

Size goes by the number of saves, hardly by the number of notes; packing harder gains nothing. A month of real notes (2,233
saves of 26, the oldest past 300 a note already gone) is 74 MB as `NoteHistory`'s copies and 3.5 MB in git: 1.6 KB a save, twice
the made history's, so 100,000 real saves are nearer 160 MB, some years' work.

So 100,000 saves need no rewriting. What would make it slow is large files, which is the other reason artifacts stay out. Should
it ever slow: list a window of time first, then keep one index of entries beside the repository.

LATER, OLD HISTORY THINS BY AGE, as backup software does: every save for the newest days, then every entry, then so many a month,
then so many a year (the numbers to be chosen once there is a year of real history to try them on). It thins by whole entries,
each file by its own saves, so a note left alone for a year keeps its last state; a state a person put back, named or exported
from is never thinned. It is the one thing that rewrites history, so it runs rarely, into a new repository that takes the old
one's place once it reads back whole, and the backup is then replaced, not added to.

## Next

1. [ ] **More than five versions of a text step.** `VERSIONS_KEPT` by what a step is: five for a picture, hundreds for text. It
   stands alone, and stops the loss until the rest is built.
2. [ ] **The store.** One class over git through `Subprocess`: keep these files with this line and these facts (who: a hand, an
   agent's role, Generate, a change from outside; which Refine turn), list a file's saves, read one, diff two. One queue on a worker (design.md,
   contract 9), packing at `nice` while nothing plays. Outside notes copied in and followed, by the stamp `NoteStore` keeps for
   outside edits. A test gets a repository of its own (contract 17).
3. [ ] **The histories moved in**, once, each state at the moment it was kept; then `NoteHistory`'s files and the text steps'
   `versions/` go. Picture steps keep theirs.
4. [ ] **The history window.** Entries on one side, opening into their saves; the diff on the other, by words, since a paragraph
   is one long line. Put back a passage or the whole. One window for a note, a script and a thing's rows, opened from where
   Restore... is.
5. [ ] **Backup.** Push to a private GitHub repository, or to a bare repository in a folder the person names. Always a push: a
   live `.git` copied by a file syncer can be corrupted. A person signs in; the app keeps no token in a note or the history.
6. [ ] **Made again from a backup.** The proof of the rest: a fresh install given only the repository opens every note, and
   Generate makes what is missing (pictures, takes) from the kept steps without writing the script anew. A note whose outside
   folder is not on that machine opens from its copy.
7. [ ] **Notes moved home.** `rift/animations/` and the briefs beside each note into the app's own notes folder, with their history.
   The rest of that repository (books, papers, their build) stays where it is. Outside folders go on working.

## To decide

- A picture a person made or brought (a character sheet they painted, marked `imported`) cannot be made again from words. It is a
  source by the rule above and a picture by the one beside it: keep those few, or say outright that they are not backed up.
- A backup of every save holds every sentence ever typed and deleted. Push that, or push a second branch of one commit an entry,
  added to as entries end, and keep the saves on the machine.
- Two machines on one backup: whether a second may write, and what is shown when both did.
