# Copies

**Status.** Built (68.md has the plan): a note's words are its copies (`NoteCopies`): its own body, then every markdown file in
the folder beside it, each read as the note's `copies:` block says - the note's own as its script (as its brief where its words
are a show's); one beside it as a brief, a corpus or notes. The Episodes card (component `copies`) lists them (`CopiesList`), the
note's own words first, then its Direction, and under them a show's episodes (`EpisodesCard`, under no heading: the ⋯ in the card's title bar takes them off the note). One
entry is selected: a click selects it and shows below it what it is called (`NameRows`: the note's Title and Byline, an episode's
Title and Hook, a copy's name) and what else it has - a copy's Read as, who says a corpus, how often and how loud; the show's own
entry its pacing - and the next opens its editor; × to the trash, one + Add for all of them. The Copies
editor gives each copy opened a tab of its own (`ScriptWriter.open_copy`, `CopyEditor`). A note renamed takes its folder
(`NoteStore.rename`). Brief copies join the brief every agent of a show is handed, under their titles (`NoteCopies.brief_with`).
A corpus is drawn on the show's clock in shuffled rounds (`Chorus`), said in its voice beside the episode's take
(`ChorusBank`, the Pipeline row Chorus) and mixed into the reading's bed between the ears (`ChorusBed`), live and in the export.
A corpus is said by one voice or by a crowd (the copy's Said by): a distribution of voices drawn anew for each episode from a
crowd's tiers (`Crowd`, data/draws/ `crowd_block`, `crowd_park`, `crowd_room`) - dozens, most far off and quiet, a few near and
sparse - each a reader of the corpus's voice or a blend of two, a tone, a pace, a seat round the listener, a presence, a room, a
Near and a Lean, its own few lines, and its own way of speaking: turns of a few lines through an activation (steady, sigmoid,
relu, step, spike) over a slow drive of its own, never over itself (`Chorus.turns`). Each line is placed as it is said, through
the Voice card's chain into both ears (`ChorusBank.placed`, about half a second of a worker for a three-second line); a block's
crowd mixes in at about 3% of a core. A city's episode writes its own crowd (the step Crowd, `rules/table/crowd.md`): which crowd
(a city block, a park, a full room, a town square, a village) and its overheard lines of no weight, seventy to a hundred for a city, thirty to fifty for a village, said in the reader's
voice by the crowd drawn for the episode (`ChorusBank.own_crowd`). Every crowd has people passing who come close for a line and
go (its `passing` tier: a high Near and Lean), and goes down while the voices reading speak, coming back up as they pause
(`ChorusBed.DUCK`, followed from the voice it is mixed under).

## Next
- An episode's crowd on its entry of the Episodes card: its lines to read and edit, its crowd to change, and its level
  (`ChorusBank.UNDER` today).
- Heard where its crowd stands: a corpus said from a distribution's copies, its level and side from where the camera is, once
  the bed knows the camera's way (it is known before Play).
- A copy said with the voice it names inside it (a corpus per character, its voice in the file's own frontmatter) where the
  block names none.
- Chapters: a book's copies read one after another as one reading, each its chapter.
- A script copy beside the note: more than one script, each read in turn or chosen per episode.
- The Episodes card's Refine… on a copy (the conversation kept per copy).

## The author's to judge
- A crowd heard over a whole episode: how many voices, how far and quiet the murmur, how seldom the near ones speak, how
  close the passing ones come - each a roll in its crowd's file (data/draws/ `crowd_*`); how far it goes down under the voices
  and how quickly it comes back (`ChorusBed.DUCK`, `DUCK_OUT`); the lines the writer gives it.
- A corpus's every and level heard over a whole episode, said by one voice; how far to the sides its lines are said
  (`ChorusBed.SPREAD`).
- The Episodes card of a show: its episodes under its copies, one entry of them all selected, each name on its own entry.
