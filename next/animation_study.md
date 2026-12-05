# Animation study

**Status.** A study under way: an original scene timed to a stretch of a TV cartoon over a tabletop game (HarmonQuest,
season 1 episode 1, 8:06 to 8:53), to find what a cartoon at the table needs before Mistakes Were Made goes on. Our scene has
its own characters, words and look; only the reference's timing, staging and cutting are studied. The measurements below are
from its frames and subtitles.

Built: the **Reference** card (beats, characters, places, each with painted pictures); the **Animation** format, a voiced
cartoon in the reading workspace (`AnimationPart`): the Reference card's characters as puppets (`KeyPuppet`, made on the
Format card by `AnimationRows`: a turnaround painted, a sheet of drawings, rigged) on its place's picture, posed from keys
(`CartoonKeys`) that generators write from the voices (`CartoonMotion`: blocking, looks, lips a drawing ahead, accents, nods,
breaths, blinks) and covered by a camera that cuts as the reference does (`Coverage`; a close holds its speaker's face down to
the chin). The study's note is "Four Stones": a narrator, two adventurers and a village's keeper, its turns tightened (`turn`)
and two lines brought in over the last (`<!-- over: -->`).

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

## Next

1. **Generate "Four Stones" and judge it:** its three characters' turnarounds and sheets, its place, the puppets rigged from
   them, then the show at its pace.
2. **An animatic:** the beats' panels held to the voices, cut by `Coverage`, played on the timeline - a way to judge the
   boards before the puppets are made.
3. **An author's keys over the generators' (`CartoonKeys.merged`):** kept beside the note, a dope sheet over the channels
   (`TimelineView`) to write them.
4. **Depth layers** in the place that part as the camera moves; a settle after each cut; eye darts.
5. A quick back-and-forth that a close cannot hold (a face too low for `CartoonMotion.CLOSE_MOST`) stays in the group shot:
   judge whether that reads, or wants a closer framing of the group.
6. The scene side by side with the reference, at its timing.

## Open

- The characters' sheets and the place as painted, judged by the author before the puppets are rigged from them.
- The pace: the narrator's opening hold (`AnimationRows.INTRO`), the rest between turns, which lines come in over the last.
