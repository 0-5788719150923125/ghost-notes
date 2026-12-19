# A window that stays

**Status.** A fresh Ghost Notes takes the running one's place by itself ([Successor], F5 or touching `dist/fresh`): it starts out of
sight, opens the note, builds the show, goes to the moment reached and puts its window over the old one's. What is still to come is
the window that never changes at all.

## What it is for

The author keeps Ghost Notes open while its code changes, and is never stopped by it: not by a build, not by a compile, not by a
clone that breaks.

## The window and its clones

- **The window** - one small process, as little code as can be: a frame on the screen. It builds nothing, loads no note and runs no
  show, so nothing in it can be slow. It knows which clone it shows, and what each has said of itself.
- **A clone** - the whole of Ghost Notes as it is now: panels, transport, show and sound. One is shown; another may be getting ready
  behind it, or be let go.

**They speak in events, never in questions.** A clone says what happened, over a local socket (`UDSServer`): started, opening,
building (how far), ready, failed (why), busy (an export, an agent), gone. The window reads what has come each frame and never waits
for an answer; a clone that says nothing holds nothing up.

**The clones' picture is never copied.** A frame of 2880 x 1600 is 18 MB; read back, handed over and sent up again sixty times a
second it would cost the window what it is there to save. A clone draws on its own window, which the compositor lays over the frame's.

## What is proven, and what is not

- The taking over, its blockers and its letting go: `tests/app/successor_probe.sh`.
- A clone started with `--wid <the frame's window>` is made a child of it, and stands at its own place on the SCREEN: on a display with
  no window manager it is not inside the frame but over it. Whether KWin keeps it with the frame as that is moved, minimized or sent to
  another desktop is not known: `kwin_wayland --virtual --xwayland` is the place to find out, away from the author's screen.

## Steps

1. **A built world kept on disk** (done: `DistributedPart.staged`). `CityStages` over `KeptStages` makes a city in stages,
   each kept under a key of what it was made from and the code that made it (`CodeStamp`); Rising High's episodes come out equal
   to the plain build on a display, made and opened (`tests/world/city_kept_probe.gd`). A city is kept once it is shown, so one let go
   for another before that is not. Left: a script saved makes every stage of every city anew, since all share one `CodeStamp`; a
   stamp for each kind of stage (members, land, rows, drawn) would keep the rest.
2. **The frame**, with one clone over it, under a KWin of its own: moved, sized, minimized, full screen, focus, a menu, a dialog.
3. **The socket** in place of the files [Successor] speaks by, and the swap as the frame showing another clone.
4. **A clone getting ready yields**: less of the processor and the graphics card than the one shown, until it is shown.

## What is not settled

- Two cities in the graphics card's memory for the length of a swap.
- Windows and macOS: one process, as now.

**Next.** Step 2; a stamp for each kind of stage if a build after a saved script is still felt.

## Work kept by what it was made from

Many workers may make things at once, in one process or several, and what each makes is kept on disk under a key made of its
inputs and the keys of what it reads. A chain of such stages is then reused up to the first thing that changed, as a prefix cache
is: a city whose ninth row changed keeps its land, its members' meshes and its first eight rows. No process waits for another;
two that want the same thing at once both make it. A city's build is the first written so; what else is slow and pure (a take's lines, a
reading's plan, pictures of props) can be kept by the same store.
