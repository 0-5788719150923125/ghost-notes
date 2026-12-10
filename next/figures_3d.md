# 3D characters, acted

**Status.** Put away and kept: the tools stay as they are, their entry points (the Reference card's "3D figure…", the Dex's
figures shelf) hidden behind `FigureLibrary.offered()`. A character's 3D figure is made, posed and acted in the app: a figure kept in the library with versions, made from
its Reference card entry and refined by a designer who sees it beside its sheet; posed in its view by dragging its joints; its
poses and actions kept on the Dex for every figure of its class; what it wears is props on its bones. It stays in Godot: no
Blender dependency. How it is drawn is a look chosen per figure, several kept side by side for comparison.

The aim is a cinematic show: a camera that sweeps and holds focus, motion with weight where no two moves are alike, detailed
faces and surfaces. The app draws it live; an export renders it heavier, through a painted filter that lets a scene leave out
what a film set would need.

## How it is built

- **A class of body.** `data/figures/body.json` is the humanoid: its joints (hips, spine, chest, neck, head, jaw, eyes,
  shoulders, arms, fingers, legs, toes), each its parent, the way its limb bends, how late it follows (`lag`), how far a take may
  vary it (`vary`) and its bone in Godot's `SkeletonProfileHumanoid` (`profile`), for a model taken in or handed on. Every joint's
  rest frame is the figure's own axes, so a pose or an action written for one figure of a class suits every other: a goblin
  moves as a person does, and a dragon is another class. A figure lacking a joint hangs its children from the nearest one it has
  ([method FigureBody.parent_in]), so a stand-in with sixteen joints is built and posed as before.
- **A figure** is a spec ([FigureBuild]): its class, its joints at rest, its pieces (Props' `sculpt` strokes skinned to the
  joints they name by nearness), its face (eyes, lids, a jaw and shapes made by soft moves), its colors and what it wears. It is
  kept on the library's `figures` shelf with versions ([FigureLibrary]); one made for a Reference card character starts from the
  plain body fitted to its build ([FigureFit]) and carrying its kit's places.
- **A pose** is a row as `data/figures/poses.json` writes one (turns, reaches, hands), kept on the `poses` shelf ([FigurePoses])
  beside the shipped ones; a reach is written for a body 165 cm tall and scaled to each, so it holds for long arms and short.
  Hands are shapes of their fingers (`data/figures/hands.json`).
- **An action** is key poses on a timeline, each key's ease, and how far a take may vary each key's pose and time, kept on the
  `actions` shelf ([FigureActions]). A take is an action and a seed ([FigureTake]): each key varied within its joints' `vary`,
  each joint taking its keys `lag` after the hips, run through a monotone cubic so it eases only where it turns, the chest,
  head and hands following through on springs, a breath and the drift of a body holding still under it all. It is baked at a
  fixed rate on a worker and read by time, so a scrub and an export see what the live show sees.
- **What it wears** is props from the library on its bones ([FigureWear], `data/figures/slots.json`): rigid on a bone (a hat, a
  staff, a pouch) or skinned to the joints nearest it (a gown, a coat). A figure's `wears` is a list; a thing found is put on
  and another taken off, as a doll is dressed. What a figure wears is always a prop of the library, on the Dex and worn by any
  figure: a thing written in place is kept as a prop when the figure is kept, or a new version of the prop of its name
  ([method FigureWear.kept_apart]); the view's Wears puts one on and takes one off, each a version of the figure.
- **The face**: eyes turn toward what they look at, lids blink, the jaw opens, and the mouth's shapes are named as the voice's
  visemes name them ([Visemes]: `jawOpen`, `mouthPucker`, ...), each a few soft moves of the head's surface ([FigureFace]), so a
  mouth follows the voice's phones as a likeness's does.
- **Its view** ([FigureViewer]): the figure whole, turned in the hand; its joints are dots, and a drag on one poses it - a hand or
  a foot reaches where it is dragged, the head turns to look, any other joint turns. Its poses and actions are listed; a pose or
  an action named (Enter) goes on the Dex, and the figure shown is kept as the view is left; an action's keys are a strip under it, played with another take's seed at a press.
  Refine… is the figure's designer ([FigureDesign]), who sees it rendered from the front, the three-quarter and the side beside
  its sheet; Act… is the animator ([FigureActing]), who writes an action from words and sees its keys.

## Next

- The tools a designer models with - numbers against the sheets, a body and head from measures, costume grown from the body's
  surface, cloth, hair, the look: next/figure_modeling.md, its steps in order.

- [x] The humanoid class: body.json's joints with `profile`, `vary` and parent fallback; hands.json; slots.json.
- [x] The plain body every figure starts from (`data/figures/plain.json`), fitted to a build.
- [x] Faces of any number of shapes, each a whole pose of the face by soft moves, `sides` and `mirror`; eyes, lids and jaw; a
  slider a shape in the view, and the designer's `faces` render of its head wearing faces it names.
- [x] Kept figures, poses and actions on one Dex section ([FigureShelf]): Open…, a version before or after, Remove.
- [x] A take: varied keys, lag, monotone cubic, springs, breath, baked.
- [x] What it wears: props on bones, rigid or skinned, mirrored for the right; always a library prop, put on and taken off in
  the view.
- [x] Its view: drag posing (reach, aim, twist, mirror), poses and faces, actions and the key strip, play, another take, Key here.
- [x] Looks to compare ([FigureLook], `data/figures/looks.json`): clean cel, woodcut, soft, lit.
- [x] The Reference card's character opens its figure (3D figure…), its sheets handed to the designer.
- [x] The designer and the animator, docked in the view (Refine…, Act…), each with a render of what it wrote.
- [x] Mouths from words ([method FigureFace.spoken] over [Visemes]): Say in the view, `words` on the animator's render.
- [x] Figures in the voiced cartoon ([FigurePuppet]; the Format card's Cast at `figures`): posed from the same keys as a drawn
  puppet - its gestures and habits as the figure's poses, turned to whoever it faces, its head inclined, its blinks, its mouth
  the drawn mouth's shape on its own face as open as the voice holds the jaw.
- [x] Kept actions cued by the script (`<!-- act: wave -->`, `<!-- act: NAME, wave -->`, [CartoonMarks]): timed at the word after
  the mark, laid over the cartoon's keys, each a seeded take eased in from the keys and back.
- [x] Its eyes where the cartoon's keys look (aside, down, up; [constant FigurePuppet.LOOKS]).
- [x] The camera's shots as marks (`<!-- shot: NAME -->`, `<!-- shot: wide -->`, [CartoonMarks]): each held to the next turn
  after it, then the cartoon's coverage again ([method Coverage.marked]).
- [x] Places from props in the figures' look ([FigurePlace]; the Format card's Set at `props`): the library's props the place's
  words name, big ones in a row behind the cast, small ones on a table-high one, floor and wall colored from its picture, seen
  so the cast stands in it. An export draws the figures and the place at twice the size; an orthographic camera's ink is as wide
  as its `px` says.
- [x] The plain face's mouth opens dark (a tint along its line that the jaw stretches); the head's close framed brow to chin.
- [x] Figures on the Pipeline ([AnimationRows], a cast of figures): each character's row is its 3D figure, and Generate has the
  designer make each one not kept yet from its words and whatever sheets of it are painted.
- [x] The plain face's pass: its brows and the line of its lips are clean marks that ride its moves (a mark an oval, `ragged` 0),
  and its moves are strong enough to read in a close - a grin, a scowl, a lift of surprise, a sad brow, a one-sided smirk.
- [x] A hanging cloth in its prop's own materials under Plain: the drape in the props' shader ([method FigureWear.draped]).
- [x] The designer's closes: a joint's part of the body or a worn thing by its slot, four views two across, as large as an
  agent is shown ([method FigureStudio.framed], [method FigureStudio.worn_framed]).

## Open

- Motion learned from many takes (a model that moves a body as a person does) once the seeded takes are judged.
