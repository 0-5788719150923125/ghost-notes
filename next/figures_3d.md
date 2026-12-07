# 3D characters, acted

**Status.** A test outside the app, in `dist/karma_model/` (gitignored: keep a copy). `karma.py` builds, rigs and acts a
character in Blender; `film.py` lays paper under its renders and makes the videos. Karma is modeled from her first reference
sheets, with her face sculpted and her hair groomed, and acted through a spell in takes from different seeds. None of it is
in the app.

The aim is a cinematic show: a camera that sweeps and holds focus, motion with weight where no two moves are alike, and
detailed faces and surfaces. The app draws it live, and an export renders it heavier, through a painted filter that lets a
scene leave out what a film set would need.

## What the test holds

- **A head is a sculpt.** About thirty strokes, ellipsoids and capsules melting into one another, with a few carved away (the
  eyes' openings, the nostrils, the line between the lips). A sphere is shrunk onto them, and its color is painted per vertex
  (lips, cheeks, the shadow over each eye). The props' `sculpt` shape is the same language: strokes, `blend`, `carve` and
  `mirror`.
- **Eyes** are balls in sockets under lid shells. The opening is an almond of directions round the eye's center, so it wraps
  round the eye's outer side and the eye shows in profile. The lids blink, narrow with effort and follow the gaze up and down.
- **Hair and brows are tufts:** about 2600 tapered strands combed from the crown in clumps whose tips meet. They are long and
  lifted on top, close at the sides and nape, and the fringe is broken. Their tips lag the head.
- **The body** is pieces on one skeleton, weighted by nearness. The gown is a cloth simulation pinned at the hips and held
  softly all the way down to its skinned shape, each side of its hem weighted to the leg on that side, so it hangs in an
  A-line, tents over a stride and never wraps each leg. Blender takes a pin weight to the fourth power, so a soft hold is a
  weight near 0.65.
- **Cameras** follow the body on springs. The close keeps to the face's three-quarter side away from the striking hand and
  slides round wherever an arm would cross the line to the face.
- **An act** is key poses on a timeline. Each control runs through its keys on a monotone cubic, so it eases only where it
  turns. Each part takes its keys a few frames after the part that drives it: the hips first, the hand and fingers last, the
  eyes and head ahead. The chest, head, hands and fingers follow through on springs. A breath and the drift of a body holding
  still run under it all. A take's seed varies every key's pose and time within bounds per part, and a value held across keys
  varies once, so a planted foot stays planted.
- **What follows the body** is worked out after it: earrings swing as pendulums, the hair's tips lag, the eyes keep to a target
  with small darts, and the crow on her shoulder wobbles, holds its head steady between quick turns and opens its wings when
  shaken.

## What the app has to build on

- The Reference card's sheets (turnaround, faces, mouths): what a designer models from and is judged against.
- `FigureBuild`, `FigureBody` and `FigureFit`: a 3D figure from data, poses as data with two-bone reach, and joints that follow
  late (`data/figures/body.json`).
- Props' `sculpt`; `PropStudio` and `PropViewer` (a designer sees what it wrote as built); versions (`LibraryVersions`); the Dex
  (`ShelfUnion`); roles and makes (`PropMakes`); what a character carries (`CarriedKit`).
- Motion as keys (`Channel`, `Ease`), `Gesture`, `Acting` (beats on the words: pose, face, look), `Speech` (mouths on the
  voices) and `Coverage` (cuts off the voice).
- The Camera card (`CameraFollow`, `HeadPlan`, `Cameras`) and `FreeLook`.
- The Environment card (light, fog, dust), `ShowAudit` and `RenderAudit`, and export by Movie Maker.

## Next

1. **A character's own cards.** Its build comes from its sheet (`FigureFit`). Its head is written as a sculpt by a designer
   who renders it beside the face sheet (front, three-quarter, profile), corrects it, and takes the author's words through
   Refine. Its groom is rows: hairline, length by region, comb, clumps, tousle (knobs, never keywords). Its clothes are cloth
   pieces or skinned ones, and what it wears and carries are props on its bones. Its colors come from its sheet. A character
   is one Dex entry, with versions.
2. **One rig.** `body.json` grows the face's bones (eyes, lids, brows, jaw) and hangers (earrings, a companion's perch).
   Weights come by nearness, as a figure's pieces are weighted now. Faces are data (brows, lids, mouth shapes) beside
   `PoseBank.FACES`.
3. **A bank of actions in the Dex.** An action is key poses, their timing, each part's lag and spring, and how far a take
   may vary each; a take is a seed. An action is bound to the rig, never to one character. `Acting`'s beats place actions on
   the words, as they place a pose now, and the code times them.
4. **What follows, one engine.** Springs, pendulums, a lagging groom, cloth and a companion's habits run after the body and
   are keyed with it.
5. **Shots.** Close, insert, sweep, push and focus pull are camera rows on the Camera card, written as marks in the script as
   `look:` is, with `Coverage` cutting off the voice.
6. **Places from props.** A scene is dressed from the Dex and lit by the Environment card, under one full-frame filter (paper,
   wash and ink) that makes a sparse set read as painted.
7. **Two renders.** The app draws live on Godot's renderer; an export renders heavier.

## Open

- Whether an export leaves Godot (Blender as a `Deps` row for its render and cloth) or stays in it (Godot at its highest
  settings, with cloth from a solver of our own).
- The look: flat color and ink as the test draws it, or a painted filter over a lit render.
- How real a face should be before it looks uncanny beside a painted set.
- Whether the 2D kit (animation_study.md) waits for this or goes on beside it.
