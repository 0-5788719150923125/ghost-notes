# Animation study

**Status.** A study under way: an original scene timed to a stretch of a TV cartoon over a tabletop game (HarmonQuest,
season 1 episode 1, 8:06 to 8:53), to find what a cartoon at the table needs before Mistakes Were Made goes on. Our scene has
its own characters, words and look; only the reference's timing, staging and cutting are studied. The measurements below are
from its frames and subtitles. Mistakes Were Made is made in limited animation from a kit (below): its machinery is built, and
the first test episode waits on the author's character sheets.

Built: the **Reference** card (beats, characters, places, each with painted pictures); the **Animation** format, a voiced
cartoon in the reading workspace (`AnimationPart`): the Reference card's characters as puppets (`KeyPuppet`, made on the
Format card by `AnimationRows`: a turnaround painted, a sheet of drawings, rigged) on its place's picture, posed from keys
(`CartoonKeys`) that generators write from the voices (`CartoonMotion`: blocking, every body facing the middle the whole
scene; listeners inclining their heads and leaning toward whoever talks; lips a drawing ahead; accents and nods; hands that
talk; a listener's business now and then; thinking before a slow answer; blinks) and covered by a camera that cuts as the
reference does (`Coverage`; a close holds its speaker's face down to the chin, on a third, open toward who they talk to).
A speaker talks with a hand by a pose every puppet shares (`PuppetBody.POSES`, blended by the keys' `pose` and `pose_mix`),
out from the body where its skin allows and in front of the chest where it would tear (`PuppetBody.torn_of`, `reach_of`:
a puppet is one skin a drawing, so a limb swung far stretches what is weighted with it). The study's note is "Four Stones":
a narrator, two adventurers and a village's keeper, with timed rests where a line wants room (`<!-- hesitation: N -->`) and
one line brought in over the last (`<!-- over: -->`).

A character's turnaround is painted over its stand-in (`TurnaroundPainter`, `StandInGuide`): five drawings the stand-in turns
through, built to the proportions its words give (`FigureFit.written`: how many heads tall, the share of its height its legs are,
how broad for its height, read by the same writer as what it carries), carrying what its words carry (`CarriedKit`, data/figures/carried.json - a writer reads the words against a list of
plain shapes, each on its own side, kept in the library by those words), so a weapon on the back stays over the same shoulder
from the front round to the back. The stand-in is a construction figure (thin limbs, a small oval for the ribs and one for the
hips): it gives the pose, the height and the head's place, never the body, and every painter over it is told its proportions are a
guess and the drawing's body is right where they differ. Every pose sheet and head guide carries the same shapes, its painter told what each is. The
Reference card says how a character is built and what it carries (Read again), shows its stand-in in 3D (Stand-in), and shows what each picture's
painter was sent beside what it made (What was sent).

A character can be a **paper doll** instead (`Doll`, `DollPuppet`; made by `DollMaker` with `--cartoon - --doll NAME`: its
pieces painted apart on three sheets - its body, four left hands, four heads that differ only in mouth and eyes - then cut and
pegged by the puppet host, rig.py `doll`, which makes its arms a person's length and its hands its forearm's size, mirrors an
open hand painted as a right one, and measures whether its clothes drape over its arms), and the Animation format plays a
character's doll wherever one is cut. Every doll shares one skeleton (`data/dolls/body.json`, `DollBody`): each piece turns at
its joint between two round caps, so a limb swings without a gap or a tear; a hand's and a face's drawings swap; a piece brought
toward the camera is drawn shorter (a pose's `near`), so an arm reaching in front hangs from an elbow by the side. A HAND IS PUT
BY INTENT: a pose says where each hand goes - in front of the body, on it, behind it, at its side - and its arm is layered for
that and for whether the doll wears a cloak over its arms (body.json `at`, `DollBody.layer_by`), with no one looking at where it
landed. Its poses are the whole body's (`data/dolls/poses.json`: the chest, head and legs with the arm, a palm brought to a
landmark of the body by two-bone IK). Its keys hold a stance and shift its weight, throw the chest before the arm and the hand
last, gesture by how a line ends (a shout a fist or a point, a question a shrug, a long line both hands), shake a held fist,
make the one shouted at recoil, and rest its arms in one of its own two habits between gestures (arms crossed, behind its back,
a hand on a hip, thumbs in its belt, clasped, or down), a one-armed rest kept while the other hand talks (`CartoonMotion`'s doll
path). `tests/stage/doll_pose_probe.gd` draws a doll in every pose. "Four Stones" plays with all three of its characters as
dolls.

A character can be held in **key poses** (`PoseBank`, `CelPuppet`; made by `PoseMaker` with `--poses NAME`), as TV cutout
animation holds a drawing. Each character has one bank, kept with its puppet in the library for every show, and it grows only by
what a show asks of it: a plain stand-in, a construction figure (`data/figures/mannequin.json`), fitted to the character's build (`FigureFit`: its width and head measured off
its drawing, its legs as its words have them) takes each
pose wanted that the bank lacks (a row of `data/figures/poses.json`; a new kind of pose is a new row) and is drawn as guides, up to
three to a sheet; the painter paints the character over its first sheet ever, then over every later sheet and its head four times
(mouth shut, open, wide, eyes shut), each with the first sheet in hand so all are in its colors (`rules/cartoon/poses.yaml`). A
pose is drawn from the view a page sees it from (`pose@view`, `data/figures/views.json`: front, profile, back, from below,
above, overhead), standing on its lowest knee or foot (`FigureBody.grounded`), a seated one on a block the painter makes a crate
or a step, its hands empty. A bank is painted from one drawing; a character drawn again starts a new bank and the last is kept
as a version beside it, taken up again if that drawing comes back (`PoseMaker.version_of`). The puppet host cuts them (rig.py `poses`): each figure a cel, and the
heads' changes stickers laid on each cel's own mouth and eyes - the face's features together first, then each sticker shifted
and stretched across as the face turns; a sticker that matches its cel poorly (a hand over the mouth, a face painted otherwise)
is left off. Generate makes them after each puppet, a row on the Pipeline card. The Animation format plays a character's poses
wherever they are cut, before its doll, and a show playing takes them as they are cut: the keys name the pose a hold shows, the
cel cuts on a change and its mouth and eyes move in the hold. "Four Stones" plays with all three as key poses. A table show's
sticker book draws its characters from the same banks (next/tabletop.md).

A character can also be a **3D figure**, so far only in a probe (`FigureBuild`, `FigureBody`; `tests/world/figure_probe.gd`, a
figure's spec in `library/figures/NAME/figure.json`): one skeleton (`data/figures/body.json`), poses as data under the dolls'
names (`data/figures/poses.json`: a hand's reach solved in three dimensions for the figure's own lengths, its elbow toward a
pole, its palm turned as the pose says), a body of sculpted pieces skinned by nearness, its painted head laid on from the
front, drawn as a print (flat color and one cut shade, gouges and hatching fixed to the body, an ink line round every piece)
and a hanging cloth lifted from inside by the arms that move into it (`drape`). Depth is the renderer's: an arm crossed in
front, or out from under a cloak, needs no layer. Its weakness is the modeling: a figure reads as 3D, wooden beside its
painted turnaround, until each one is modeled with care.

## The reference

Seven shots in 47 seconds, cut-out TV animation over a played game's voices:

| Shot | Length | What it is |
|---|---|---|
| Close on a player | 4.0 s | the tail of their line, then a new voice starts over them |
| Group, wide | 3.7 s | the party asks the village's head for leave; mostly held, mouths moving |
| Close on the head | 4.1 s | agrees, on a condition: nothing may disturb the village's great rite |
| Close on the player | 2.0 s | a dry jab: the rite runs itself |
| Three of them, waist up | 12.3 s | the head defends it, the player answers back, a third adds the punch line, the head concedes; a slow pull back the whole time, more of the party coming into frame |
| Establishing, wide | 3.8 s | the narrator turns them to a forest; a slow push |
| The forest | 2.6 s | held still |

- **Motion.** Characters move on twos (12 drawings a second): in a talking close about half the frames are held, the rest a
  mouth, an eye or a brow. A shot opens with its one big move, a head's turn and settle in its first half second, then
  stays small. The camera moves on ones, slowly, over painted backgrounds: a pull back on the group, a push on the place.
- **A talking close.** The body holds; the head tilts and settles; the mouth changes every two frames among about seven
  shapes; a blink falls mid-line; the brows move with the stress.
- **Staging.** The party stands in a row, but overlapped and staggered in depth and framed waist up, so the row reads as a
  group: only the speaker's mouth moves, the others hold with blinks.

## How the cuts meet the voices

Over 901 new voices in three whole episodes (a cut found by the picture's change, a new voice by the subtitles' change of
speaker, a cut counted as the voice's within 1.5 s):

- **The cut is almost never on the voice:** one cut in twenty is within a tenth of a second of it. The rest fall half a
  second to a second either side, before and after about as often.
- **Before the voice:** we see the next speaker hear the last line land, then answer.
- **After the voice** (a J-cut): the new voice is heard over the old shot, and the picture follows.
- **About three new voices in ten get no cut at all:** heard over the shot that is up, most in a group shot.

## What makes it feel right

From the reference and editing practice:

1. **A cut never sits on the voice.** A cut to an answer comes in the pause before it; a cut to an interruption follows its
   voice by a few frames. Lines that start and stop exactly on each cut feel robotic.
2. **A quick back-and-forth stays in the group shot.** A close is for the line that matters: the setup, the punch line,
   the reaction.
3. **Hold the listener after a punch line.** The reaction is the beat; arrested motion and a held look make the moment.
   But not every line gets a reaction shot: too many deflate the joke.
4. **A shot opens on a move** and settles; nothing freezes. Listeners blink, their eyes dart, they breathe, and parts stop
   at different times (a moving hold).
5. **The eyes lead the head**, and a blink falls on a head's turn. A turn ends with a dip of the chin.
6. **Lip sync leads the sound by a frame or two;** a closed mouth (m, b, p) holds two frames and pops open.
7. **Few poses per line**, the accents placed a little ahead of and behind the words.
8. **Cut on action** for a physical beat, mid-movement, so the cut goes unseen.
9. **Emotion, then story, then rhythm** decide a cut (Murch's order); a cut true to the moment hides a rough match.
10. **Calm voices set a calm pace:** longer holds, fewer cuts, the dryness in the held look.

## Limited animation from a kit

The reference's own kind of animation, done with care: drawings held, faces that act on the beat, a camera that moves. What is
drawn is painted once for each character before its first episode, seen whole by the author and kept; an episode paints
nothing of its cast. Agents choose beats on the words, never frames; the code turns beats into time.

**Why this kind.** Motion made between two drawings reads as strings (a rigged drawing, a paper doll), and a figure in 3D reads
as a model until each one is modeled with care; a held drawing does neither. In a talking close of the reference half the
frames are held, and the rest is a mouth, an eye or a brow. A portrait frame covers talk in singles (`Coverage`), so most of a
show made for a phone is one face, close, and a dry show lives on the held look. What loses the eye in the episodes made so far
is what limited animation spends its care on: a likeness drifting from page to page as each pose is painted when a page first
asks for it, faces with nothing on them but a mouth and a blink, and closes enlarged about three times from a whole figure.

**What moves.**
- In a hold: the mouth by the sound said; blinks; the eyes (at the speaker, away, down); the face changing expression on a
  beat; the head tilting and settling as a shot opens (the head apart, below).
- Between holds: a cut to the next drawing on a beat - the eyes first, then the head, then the body.
- The camera: `Coverage`'s cuts, a slow push or pull while a shot is up, and the director's strong shots (an extreme close, an
  insert, a far shot, a tilt).
- A walk: four drawings in profile over a backdrop passing in parallax.
- An effect on a beat: the shadow overtaking Pocket, and the like.
- Between the pages, the table: the dice, the figures and the camera, in 3D.

Nothing else moves. An arm never swings through the air and a body never turns in view: a gesture is the next drawing, a turn
a cut to another view.

**The kit** (`data/figures/kit.json`, `PoseMaker.kit_of`). Every drawing of a character, painted from its model, and nothing
outside it shown:

| Part | What | Drawings |
|---|---|---|
| Bodies, three-quarter | standing as itself, at ease, hands on hips, clasped, a hand to the chin, explaining (one hand, both), pointing, a fist, a shrug, startled, leaning in, sitting, and its own resting habits (`CartoonMotion.doll_poses`) | 13 and its own |
| Bodies, other views | standing from the front, the side and the back; a walk's four drawings in profile | 7 |
| Closes | head to hips, painted as large as the painter's sheet: three-quarter at rest and explaining, the front at rest (`bust`, `bust_talk`, poses.json's `frame`) | 3 |
| Faces | for each view a face is seen in, its mouths and its eyes shut; for each view a close is painted in, its expressions (`PoseBank.FACES`: pleased, grinning, annoyed, worried, surprised, smug, unimpressed, sad) and its looks (`PoseBank.LOOKS`: aside, down, up) | stickers |

About eighteen sheets a character: the bodies three to a sheet, each close alone, the heads, and the faces on each view's
largest head (a close's where it has one), eight copies to a sheet (`PoseMaker.FACE_GRID`). A body facing left is its
right-facing drawing mirrored. A pose wanted in a view the kit lacks shows the kit's standing drawing in that view. The game
master and the art director's look stage a page only in the kit's poses; the bank is painted from the character's model, and
the model from the turnaround its author painted on the Reference card where one names it (`TableEpisode.sheet_of`): a sheet
drawn again makes its model stale, and a model drawn again begins a new bank.

**The author sees every kit whole.** All of a character's drawings on one sheet (`kit.png` in its bank, written by rig.py
`poses`: every cel, then each view's head with each sticker laid on it): the art director looks at each painting against its
brief, and then the author, once. A drawing sent back is painted again, told what is wrong; a kit
taken is kept and frozen, and a character drawn again begins a new kit, the last kept as a version. That one look per character
is the only step a person takes, and it is where the show's quality is set.

**Acting is written in beats on the words** (`Acting`, the table's `acting` step, rules/table/acting.yaml). The writer, who
knows what each line is for, writes beats from the script: at a few words someone says, who takes which drawing of its kit,
which face and where it looks, held a while or until its next beat. Anchored to words, never to seconds, so a voice made again
keeps its acting; the code times each (the eyes first, then the pose, the face on the word). Only the kit can be named: an
unknown name is sent back to the writer once, then left out and said. `CartoonMotion` keeps the mechanics (blinks, lips,
attention, looking up before a slow answer) and stands wherever no beat is held (`Acting.over`). A close cut to one character
shows its close drawing for the pose it holds (`PoseBank.close_of`).

**The head apart.** Each body's head cut onto a layer of its own at the collar, as TV cutout animation does: the head tilts,
nods and settles while the body holds, and turns toward someone by a swap to its head from another view. A character whose neck
shows where the cut would be keeps its head painted on. Tried on one character before it is relied on.

**Two sets of mouths, where one clashes:** the mouths painted on the face at rest and again on a smiling face, each expression
naming its set.

**What it costs.** About eighteen sheets a character, once, and the repaints the looks ask for; after that an episode paints its
places, its guests and its inserts, never its cast.

**What it keeps.** The pose bank, its painter and cutter (`PoseMaker`, rig.py `poses`), `CelPuppet`, `Speech`, `Coverage` and the
sticker book are its engine, for a table show's pages and the Animation format alike. Paper dolls, the rigged drawing and the 3D figure stay as they are, with no new
work while the kit is tried; of them the 3D figure is the one whose motion costs nothing once a character is modeled, so it is
the one to come back to.

## Next

In this order, each judged before the next:

1. **The author's character sheets** on the Reference card, then a new test episode Generated: each model painted from its
   sheet, each kit painted whole, the writer's acting. The author looks at each kit's sheet (`kit.png`) before the episode.
2. **One scene of the pilot**, about thirty seconds, judged before the rest is made.
3. **The head apart:** each body's head on a layer of its own at the collar, tilting and settling while the body holds; tried
   on one character first.
4. **Two sets of mouths**, where one clashes with an expression.
5. **The kit in the Animation format:** its closes, faces and acting there as at the table.
6. **The kit's sheet on the Pipeline card**, and a drawing sent back from it.
7. **A small kit** for a guest, and one for a body that is no person (Penny, the crow).

Later, and for the techniques kept as they are:

- **A Character card:** a character's kit, voice and turnaround, each refined as a prop is, with versions.
- **A mouth for every cel where the face is painted otherwise** (a mustache over the mouth, a face turned further): its open and
  wide mouths painted on that cel's own head, so its stickers are its own.
- **Shots as data:** named shots (the group, a close, a two shot, over the shoulder, a push in), each what it frames, where on
  the thirds and how it moves; `Coverage` choosing among them, and a script mark asking for one (`<!-- shot: NAME -->`).
- **Scenes without the cast:** a place held alone (an establishing shot, an insert of a thing).
- **A turn of the camera** (a roll) for an action beat in the Animation format, as the sticker book's `tilt`.
- **An animatic:** the beats' panels held to the voices, cut by `Coverage`, played on the timeline.
- **Depth layers** in the place that part as the camera moves.
- **Paper dolls:** made on Generate after each puppet, and the rigged drawing (`KeyPuppet`, `PuppetBody.POSES`) retired once every
  character plays as a doll; three-quarter and side pieces, a turn swapping them, a hand drawn end-on for a reach at the camera,
  a piece sized by its depth; more intents (at someone, at a thing, leaning on one); a sleeve the hand comes out of (the cuff cut
  in two, its near rim over the hand); mouths by phoneme and pupils of their own; a skeleton for a body that is no person.
- **The 3D figure:** each character modeled with care, posed on twos with no easing between keys, so it reads as drawn.

## Open

- Whether limited animation reads as finished on a phone, cut against the table's 3D.
- The look is fixed by the kits: it is settled before the first is painted. A later change repaints every kit, or comes through
  a portal with a world of its own (the pilot already ends in one, into the alien world).
- Whether the eight expressions and three looks are the right ones for a dry show, and whether the head apart shows its seam.
- Whether the writer's beats are too few or too many, and whether a listener's reaction lands on the right word.
- What a character holds: the guides carry only what is worn or stowed, and every hand is painted empty. A thing held (a
  staff, a lantern, a book open in a hand) wants a shape on the hand's bone and poses that hold it; which poses, and whether a
  held thing swaps for its stowed one between shots.

- What the scene risks: "Four Stones" has no stakes yet - nothing is lost if the count comes out wrong - and a scene without
  them is forgotten however it moves.
- How much a listener does of their own: enough to be someone, never pulling the eye off the line.
- The pace: the narrator's opening hold (`AnimationRows.INTRO`), the rests in "Four Stones", which lines come in over the last;
  and its jab ("Has the count ever come out different?"), the keeper's answer over it.
