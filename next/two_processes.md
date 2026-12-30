# A window that never stops

**Status.** The show runs in a process of its own. The window starts a second Ghost Notes out of sight ([StageFront] here,
[StageMain] there), which builds, plays, sounds and draws the open note and sends its picture; the window keeps the list, the panels,
the transport and everything that writes. Frozen for good or ended, the stage is let go of and another goes on from where the show
was, the window's frames never more than a quarter second apart (`tests/app/stage_process_check.gd`). The Graphics panel has the
choice, on unless turned off.

**Next.** A card that is slow to make or to be told its block still holds the window as a note opens: the Episodes and camera
cards, the first score of a composed Sound (`SoundCard.score`, pure, so it can go to a worker). A note's panel is built over
frames by [Spread], a card at a time.

**For the author to judge.** Whether the picture and the sound are together by eye and ear; whether a card's change reaches the show
as soon as it did (what is not a show setting goes over as the note is saved, about a second).

## What it is for

A click, a drag, a slider and the window's close are answered at once, whatever is being built, read or drawn. What is slow may be
slow, hang or end: the window says so, lets it go and starts another.

## The processes

- **The front** - the window the author has: the notes list, the panels and their cards, the transport, the furniture. It builds no
  world, runs no show and makes no sound. It starts the other and may end it.
- **The stage** - a Ghost Notes with no window of its own in sight: the open note's show, its sound, the voice and what builds a
  world. It opens the note as the front does, read-only ([member Settings.successor]'s way), and does what it is told.

**They speak in events, never in questions.** To the stage: open a note, the note's words and blocks as a card changes them, a
setting changed, play, pause, stop, seek, the size it is shown at, a pointer or a key over the picture. From it: where the clock is,
how long the show is, what is being built and how far, ready, what it says, failed. The front shows the last it heard.

**The picture is sent, at the size it is shown at.** One window standing inside another is done another way on X11, Wayland,
Windows and macOS, and not at all by some; a socket is the same on all. 900 x 1600 at 30 pictures a second crosses in 2 ms (11 at
worst), on threads at both ends, while an export runs. Read off the graphics card without stopping it
(`RenderingDevice.texture_get_data_async`). Sound is played by the stage, so the picture is late by a frame or two and no more.

## Steps

1. **The link and who looks after the other** - done: `tests/platform/process_link_check.gd`. With the other hung for good the front's
   frames are 10 ms apart at most, and it is gone in 20.
2. **The picture** - done. Play, pause, stop and seek are shown as done at the press, the stage following.
3. **What a panel asks of the show** - done for what the panels, the inspector and the agents' tools ask: the [Director] and
   [Spectrum] answer from the last heard ([ShowAway]), and what only the show knows is asked of it and awaited ([ShowAsked]).
4. **What is done on the picture** - done: the look-over, a thing picked, the free look, the set from above.
5. **The rest that holds the front up**, found by a watch on its own frames: whatever in it takes over 30 ms goes to a worker or to
   the stage.
6. **New code without a restart** - by itself and by F5, no free memory asked for first (the fresh one is held to its own). Next:
   time the swap on a real city (`tests/app/out_of_sight_probe.sh`) and make it shorter. The
   fresh app gives way until it takes the place ([Background], niceness; [method StageFront.seldom], the card), an Assistant run
   goes on across it, and a copy is checked only for what changed (`scripts/steady_changed.py`). When on, the open app notices changed code ([NewCode]), has a copy of the checkout made and checked
   (`scripts/steady.sh`), and is replaced by one run from it at a quiet moment, its progress shown all the way; F5 does it at once. It puts a fresh window and its stage in the place of both ([Successor]), since a fresh
   stage alone would leave the panels on the old code. The Graphics panel keeps the choice of one process: that way of running is
   kept for where no process can be started, so it costs nothing to offer.

## Where it cannot be

A phone or a browser starts no processes ([method LinkedProcess.possible]): there, and where the stage ends over and over, the show
runs in the front as it does now. An export is a process of its own already.

## What is not settled

- One graphics card draws every Ghost Notes open, held to 85% of its time between them and shared by what each is for
  ([CardShare]: the one in use before an export, an export before a probe, one waiting its turn last); what one starts has 60% of the
  machine's memory at most ([method Background.within]). The stage draws 60 pictures a second at most, a show that stands still
  five, and one that plays the most it keeps to evenly ([SteadyPace]). It gives none to its own window: that made its thread wait
  for the card, frame after frame.
- The window the stage draws in is a display of its own on Linux (`xvfb-run`); on Windows and macOS a few pixels off the screens,
  tried on neither.
- Two voice hosts: the window's for auditions and the takes kept, the stage's for what is said live. Each holds its model in memory.
- Two cities in the graphics card's memory for the length of a swap.
- A city kept on disk has the stages a changed function makes made again (`CityStages.BEGINS`, `CodeReach`; the log's "a city
  stood" says which function it was; `tests/world/city_kept_probe.gd` holds that a kept one is the same).

## Work kept by what it was made from

Many workers may make things at once, in one process or several, and what each makes is kept on disk under a key made of its
inputs and the keys of what it reads. A chain of such stages is then reused up to the first thing that changed, as a prefix cache
is: a city whose ninth row changed keeps its land, its members' meshes and its first eight rows. No process waits for another;
two that want the same thing at once both make it. A city's build is the first written so; what else is slow and pure (a take's lines, a
reading's plan, pictures of props) can be kept by the same store.
