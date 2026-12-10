# A game at the table

**Status.** Built: a game master who plays live through tools that write the script and `ask` player agents, dice as real bodies
whose numbers are honest, voices over each other, a model of the land with modeled figures and a list of cameras (`GameDiorama`,
`Cameras`), and a game's pictures as a sticker book (`StickerBook`), in landscape or portrait, played as a television cartoon
plays: a page is a scene, its talk covered by the code (`Coverage`, close on whoever speaks, two in one shot for a quick
exchange), and each character's mouth saying the sound with the voice that is theirs (`Speech.shape`: a sheet of mouths and shut
eyes painted on each view's head, `PoseMaker`). Every painting of the book is looked at by the art director against its painter's
brief, word for word, and sent back with its faults before anything is cut from it (`check:<kind>:K`), and so is each sheet
of a character's poses and mouths (`PoseMaker.looker`): the show's writer looks, sent the pictures large (`TextGen.LOOK_EDGE`). A character's bank grows by need (`PoseMaker.wanted_in`, next/animation_study.md): a starter
(standing and its close) before its first episode, then what its pages stand it in, the close of each at a waist page, and at
most `asked_most` new drawings asked for by the host's pictures and the acting, each painted over guides into its bank (`poses:K`)
from its model and its nearest drawing, and kept for every later episode; what the bank holds is free. The book draws it by its
puppet (`CelPuppet`), its mouth and eyes stickers on each painting's own face, blinking, its hair and cloth in the set's air
(`SetAir`). A night made before banks keeps its sticker poses. Bodies hold and faces act: a body changes its drawing only on an
acting beat; at the `waist` angle a scene of talk is singles a frame apart, the camera cutting or travelling between them and the
place passing behind in depth (`StandApart`, `Coverage`, `Parallax`); elsewhere everyone turns to whoever spoke last, and a page
seen from a `travel` angle walks them through a walk's four drawings while its backdrop, mirrored end to end, passes behind them in parallax (the ground a stride for every two drawings,
the far side slower; the set painted as a flat side view). Where the camera is: a page's angle sets its stage (far, low,
high, overhead) and the view its people are painted from (`data/figures/views.json`, a pose keyed `pose@view`); a pose stands on
its lowest knee or foot (`FigureBody.grounded`), a seated one on a block the painter makes a crate or a step; the talk's closes go
from the waist to the head to the eyes by how long a turn is, an extreme close and a page told `tilt` turned off level. A
character drawn again starts a new bank, the last kept as a version (`PoseMaker.version_of`). What a character carries or wears on one side,
and how it is built, are read from its looks before its model is painted (`kit:K`, `CarriedKit`, `FigureFit.written`): its model's
painter is told each thing and its side, its hands empty, and every guide its poses are painted over carries the same plain shapes
on a stand-in of its proportions, a construction figure that gives the pose and never the body: its painter is told the figure's
proportions are a guess and the drawing's body is right. Once every painting is in, the art director looks at the laid pages beside the words said over
them (`page_look`, `PageLookTools`): it reads every page's staging and words, looks at stills of pages in a run or anywhere in the
night as the book lays them, and restages what misleads (its set, angle, cast and their poses, facing, depth and view, close,
effects) from what the night has drawn; what it restaged is laid over the gathered book only where the page is still as played,
and a pose or an angle it asked for that nothing has painted is painted after. An episode's references (its
characters, places, things and beats) are its own (`references.json`, the `references` step before the plan, told to every agent
after): none until the author adds one or has the writer write them from the guide (the Reference card's Write from the guide,
that step alone), each padlocked as a prop is, a new episode keeping the locked ones and having the rest written anew. The show's look is a
reference of its own kind, its sample the style alone (no one from the story, no other entry's pictures with it); every reference
picture is refined as any picture is (`PictureRefine`). What is painted after another waits for it and is painted from it
(`References.pictures_of`'s `after`, `Illustrations._waits`): a character's faces and mouths after its turnaround, a panel or a
thing after the sheets of who and where it names; what names nobody is painted side by side. The Pictures card lists them and
stands while an episode has references (`EpisodeFeed.paints`). A game whose look says `ink` is held
to black, white and flat color. Someone a page puts in `shadow` is drawn overtaken by something dark: a black aura boiling round
their outline, a band of shadow across their eyes, their eyes white slits (`CelPuppet.shadowed`). Mistakes Were Made
(`rift/animations/mistakes-were-made.md`) is told in held paintings: its demo, Juno and Karma talking in one place (LIMITED_2D.md),
waits on Karma's turnaround and a Generate.

## Next

- **A real episode end to end**, to an export. It spends painter quota, so when is the author's call.
- **The page look watched**: whether the art director catches the wrong person on screen, who faces whom, overlaps and scale,
  and restages for the story rather than for taste; whether a still a moment after a page comes up shows enough of a page whose
  talk is covered close.
- **Knocked figures.** A die that hits a figure knocks it over, and the ledger hears of it; today a figure is a post in the
  dice's way. Next once the first version is watched.
- **The diorama's walls**: figures walk through a room's walls, and dice bounce off the board alone, not what stands on it.
- **A story that leaves the board**, and the `map` tool on a board (a room inside something as its outside with a way in).
- **A march camera's room**: a camera low enough to see past the table's edge sees the dark room, built only for the head of
  the table.
- **The sticker book**: a thing held in a hand; a ground line traced on a set (the cartoon's surveyor); any
  note's pictures told this way. Running and knocked flat as rows of `data/figures/poses.json`; one pose painted again without
  the others; an insert (two fists meeting) painted as a picture of its own; the library's `cast` and `puppets` shelves one shelf.
- **A voice for each person the game master plays**, a row of the cast: until then their mouth moves with the game master's
  words only on a page close on them, since narration and a person's words share one voice.
- **A punch-up pass**: one writer over a whole scene's talk, changing no roll, choice or outcome.
- **Episodes that continue**: the sheets and what became of each character carried over (`TableEpisode.archive` plus the last
  ledger).
- **The table's paper**: sheets whose numbers visibly change; the game master's map drawn on a wet-erase mat as rooms are entered
  (`SheetWriting`).
- **A phone** plays what was baked elsewhere; it cannot bake.

## Decided

- The show never says the brand's name, invents its own world, and uses nothing outside SRD 5.2.1, carrying its CC-BY statement
  in the description wherever it uses SRD material. A wargame show invents its army and setting.
- Laughter is reactions in words, never written laughs; a synthesized room laugh only if the ear asks for one.

## Open

- Whether player agents make it funnier or mush, and whether the game master asks the table often enough (about twice a
  stretch so far, where the rules say at every real choice).
- The diorama's land, figures and camera moves, all unseen, and whether a page a minute is the right rate.
- The painter's likeness from pose to pose over a construction figure (`data/figures/mannequin.json`): whether it takes the
  drawing's body (a goblin's head, an ogre's shoulders) while keeping the figure's pose.
- Whether the coverage's timings (`Coverage`) read as a cartoon's cutting on a phone, and whether the closes' sizes
  (`StickerBook.sizes_of`) and the roll read as a director's or as noise.
- Whether the painter keeps a likeness across views and a walk's four drawings.
- Not yet tried by real agents: a set dresser's game table, a fight, a game that ends.
