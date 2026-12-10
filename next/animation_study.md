# Animation study

**Status.** A study under way: an original scene timed to a stretch of a TV cartoon over a tabletop game (HarmonQuest,
season 1 episode 1, 8:06 to 8:53), to find what a cartoon at the table needs before Mistakes Were Made goes on. Our scene has
its own characters, words and look; only the reference's timing, staging and cutting are studied. The measurements below are
from its frames and subtitles. Mistakes Were Made is told in held paintings (below): built; its demo episode waits on Karma's
turnaround and a Generate, then the author's judgment.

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
(mouth shut, open, wide, eyes shut), each with the first sheet in hand so all are in its colors (`rules/cartoon/poses.md`). A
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

## Held paintings, a bank that grows by need

The reference's own kind of animation, done with care: drawings held, faces that act on the word, a camera that cuts and
travels. Agents choose beats on the words, never frames; the code turns beats into time.

**Why this kind.** Motion made between two drawings reads as strings (a rigged drawing, a paper doll), and a figure in 3D reads
as a model until each one is modeled with care; a held drawing does neither. In a talking close of the reference half the
frames are held, and the rest is a mouth, an eye or a brow. A portrait frame covers talk in singles, so most of a show made for
a phone is one person from the waist up, and a dry show lives on the held look.

**A scene of talk** is one place and whoever is in it. It may open on a wide; then it is put up from the `waist` angle
(data/figures/sticker_book.json `angles`: `apart`, `parallax`), its cast standing a frame apart left to right, facing in
(`StandApart`), every one drawn by its close. There is no home shot: `Coverage` opens on the first speaker, keeps every turn on
its speaker alone, holds the single that is up through a narrator's line, and travels to the one standing next to whoever is up
in a pause long enough (`PAN_ROOM`, `PAN_TAKES`), never two travels running; the rest cut. Closes are from the waist up, a short
turn the head and shoulders, never the eyes unless the page asks. The place passes behind at its angle's `parallax`, the cast
at the middle depth (`Parallax.shift`).

**What moves.** In a hold: the mouth by the sound, blinks, the eyes, the face changing expression on a beat; hair and cloth in
the set's air (`SetAir`, data/figures/sticker_book.json `airs`, a wind mask cut with each cel, rig.py `sway_mask`,
shaders/cel_sway.gdshader). Between holds: a cut or a travel. A body changes its drawing only on an acting beat; the voices
give the face, never a gesture. The camera's slow push while a shot is up, and the strong shots where the page asks.

**The bank grows by need** (`PoseMaker.wanted_in`, data/figures/kit.json). A starter before a character's first episode:
standing and its close at rest. Then an episode paints only what it needs that the bank lacks: what its pages stand it in, the
close of each pose at a waist page (`bust_<pose>` where poses.json has one, else `bust`), and at most `asked_most` new drawings
asked for by the host's pictures (`GameTools._picture`) and the acting (a beat's `pose` and `moment`), faces never counted. An
asked drawing is painted from the model and the bank's nearest drawing, told the beat's moment (rules/cartoon/poses.md
`nearest`, `moment`), and every sheet is looked at before it is cut. A set named as a Reference place takes its painted wide
(`TableEpisode.place_of`). The demo asks about a dozen paintings: Juno's close and two face sheets, a new character's body,
heads, close and three face sheets, the place's angle.

**The author sees every bank whole.** All of a character's drawings on one sheet (`kit.png` in its bank): the art director
looks at each painting against its brief, and then the author.

## Next

In this order, each judged before the next:

1. **The demo:** Karma's turnaround painted alone on the Reference card, the guide's three paragraphs and the demo's Direction
   (LIMITED_2D.md), Generate; judge the singles, the travel, the place behind, the wind, the faces.
2. **Which way a drawing faces.** Both kept banks' three-quarter paintings face the picture's left though their guides turn
   right, so on a waist page they face out: a painted cel's facing measured, or the guide's turn and its words made one.
3. **One scene of the pilot**, about thirty seconds, judged before the rest is made.
4. **The head apart:** each body's head on a layer of its own at the collar, tilting and settling while the body holds.
5. **Two sets of mouths**, where one clashes with an expression; a mouth for every cel where the face is painted otherwise.
6. **The waist angle, the wind and the travelling camera in the Animation format.**

Later: a Character card (a character's bank, voice and turnaround, with versions); shots as data; depth layers in the place that
part as the camera moves; a cast of more than three standing apart.

## Open

- Whether held paintings read as finished on a phone, cut against the table's 3D.
- The wind's numbers (rig.py `SWAY_*`, `CelPuppet.SWAY_WAVE` and `SWAY_RATE`, the `airs` rows): hair hanging in front of the
  arms is held with the body, and a blade painted off its guide can blow.
- Whether one new drawing an episode is enough, and whether the eight expressions and three looks are the right ones for a dry
  show.
- Whether the writer's beats are too few or too many, and whether a listener's reaction lands on the right word.
- What a character holds: every hand is painted empty; a thing held wants a shape on the hand's bone and poses that hold it.
