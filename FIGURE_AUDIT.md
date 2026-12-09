# Audit: can the 3D figure tools make a high-quality figure?

Measured at `9d81ad21` on 2026-12-08, by reading the code, a live designer turn on Juno Ashvane (her figure folder under
`user://library/figures/juno-ashvane/`), and the Blender test that made Karma (`dist/karma_model/karma.py`). Nothing was changed
but this file. Where a claim is an estimate or was not verified, it says so.

## 1. Verdict

**No. The in-app designer cannot reach a high-quality figure from where it starts, however long it works.** It is not a matter
of effort, rules or model size. The designer writes a figure as a JSON list of capsule strokes (points with radii) melted into
a few smooth blobs, judges four small renders by eye, and edits the numbers again. That medium tops out at a smooth mannequin
with props stuck on. Eight versions and about 85 tool calls a turn have moved Juno from rough to slightly less rough (section
4), and every remaining gap the author lists (face, shoulders, body shape, fine detail, materials) is one the medium cannot
express.

**The Karma video is the bar the author holds up, and it was made in Blender.** `dist/karma_model/out/takes_locked.mp4` (three
seeds of one act, side by side; the logs say Blender 5.3.0) came from `karma.py`, a 2,273-line Python program run as `blender
-b --python karma.py`, written over hours by a full-effort Claude Code session. Its robe flows and folds because Blender
simulated it as cloth; its surfaces are smooth because Blender subdivided them; its head is a dense mesh shrunk onto a signed
distance field and painted per vertex; its hair is procedural tufts. None of that exists in the app. Reaching that bar in Godot
means building what Blender lent it, and "extremely high detail" is well past it.

**Three things block quality, in order of weight:**

1. **The authoring medium.** Agents place every point by hand in a static spec: no procedures, no loops, no curves sampled into
   many points, no operations on existing geometry. Karma was code; Juno is coordinates. High detail by coordinates is
   thousands of numbers no one can write blind.
2. **The geometry kernel.** A piece is one signed distance field of at most 48 strokes and 320 points, meshed on a grid of at most
   144 cells across its longest side. There is no editable mesh, no subdivision, no sculpt brush, no offset shell, no bevel, no
   boolean beyond the stroke carve, no UVs, no textures on the body, no normal maps, no cloth, no hair system.
3. **No measurement against the target.** The character's sheets are near-orthographic turnarounds: a figure could be scored
   against them silhouette by silhouette. Today the designer compares by eye, at a few hundred pixels a view.

## 2. What Karma had, and what the in-app designer has

| | Karma (Blender test) | In-app figure designer |
|---|---|---|
| How it is written | Python: functions, loops, parametric surfaces (`robe_r(z)`, `fold(z, th)`), Catmull-Rom curves | A JSON spec of strokes and points, edited as text |
| Head | Signed distance field of ellipsoids and capsules; a dense sphere shrunk onto it; carved eyes, nostrils, mouth line | The same kind of field (`Props._field_of`), meshed by surface nets at most 144 cells across |
| Smoothing | Subdivision surface modifier | None beyond the field's blend |
| Color | Per-vertex painted (lips, cheeks, shadow over the eyes); a toon shader with mottle | One flat color a piece; `marks` patches; a face picture laid on from the front |
| Eyes | Balls in sockets under lid shells that blink | Eyes, lids and jaw (`FigureFace`), with 14 face shapes as soft moves |
| Hair and brows | Procedural tufts laid along the skin, combed from the crown in clumps, tips lagging | Ten sculpt strokes (45 points): sausages of hair |
| Robe | Blender cloth simulation with a collision body, then baked | A "drape" shader that pushes cloth out over limbs; no simulation; its prop materials unseen (feedback 0011) |
| Rig | Armature, weights by distance to bones | Skeleton3D, weights by nearness (`blend` cm); the same idea |
| Acting | Monotone cubic keys, lag, springs, breath, seed variety | The same, ported (`FigureTake`); this part carried over well |
| Who made it | One full-effort session over many hours in Blender 5.3, with Bash, Read and renders at 900 px | A designer agent in a turn, often at low effort, capped at 200 calls |

What carried over is the motion and the rig. What did not is everything that made the surface: code as the medium, cloth,
subdivision, painted color and hair.

## 3. The framework as it stands

- **A figure** (`FigureBuild`, `src/world/figure_build.gd`, 639 lines) is joints at rest plus pieces. Each piece is a Props
  `sculpt` (`src/world/props.gd`, 6,182 lines): strokes of `[x, y, z, r]` points, each stroke a tapered rod or an ellipsoid,
  smooth-unioned (`blend`) or carved, optionally mirrored. Limits (`props.gd:176-182`): `MAX_STROKES` 48, `MAX_SCULPT_POINTS`
  320, `SCULPT_CELLS` 72 to 144 cells across the longest side. A rod thinner than about a hundredth of the piece breaks up.
- **The starting body** (`data/figures/plain.json`) is 7 pieces, 37 strokes, 87 points and 40 joints, fitted to a build by
  `FigureFit`. Juno's current body is 8 pieces: a torso of 7 strokes and 9 points, arms of one stroke and 6 points, legs of one
  stroke and 7 points. That is a mannequin, by construction.
- **What it wears** (`FigureWear`) is library props on bones, rigid or skinned by nearness, so armor and clothes use every Props
  shape (`lathe`, `loft`, `tube`, `extrude`, `sheet`, `sculpt`, and 20 more), capped at `MAX_PARTS` 48 parts and 400,000
  triangles a prop. A prop does not know the body's surface: a breastplate is built as free geometry and placed, never shaped
  from the torso it covers.
- **The designer's tools** (`FigureTools`, `rules/figures/designer.yaml`): `render` (four views, or one angle, or a part close,
  with or without what it wears), `faces` (the head wearing faces), `reference` (the sheets), `measure` (height, heads tall, leg
  share, breadth), plus the text's own `read`, `edit` and `write`, and `report` (feedback for the author, new on 2026-12-08).
  Nothing operates on geometry: every change is a text edit of the spec.
- **Props and sets share the kernel.** Everything said here of figure pieces holds for props and for the places figures stand
  in. A fix at the kernel lifts all three.

## 4. The live Juno turn, measured

The turn under way when this was written (`turns/1796790777_2`), asked to fix "the face, the shoulder pads, her body shape, fine
detail, materials and textures":

- 85 tool calls: 64 edits, 16 renders, 2 reads, 1 reference, 1 faces, 1 report. One render failed on JSON the agent broke.
- 25 model messages, about 42,000 output tokens, about 17,800 of them thinking. The system prompt alone is 61 KB (most of it the
  props' whole language), the prompt 16 KB.
- 8 versions kept so far. Her bare body (`look_04.jpg`) is a smooth mannequin with tube limbs, ball feet and sausage hair; dressed
  (`look_18.jpg`) the armor reads as cylinders and slabs, and the skirt is near white whatever its material says.
- Its head close-up (`look_15.jpg`) shows the halo and the crown, not the face: see defect 1 below.

The agent is doing what it can. 64 edits in one turn is the medium's cost: each is a copy of numbers out of a long text and back.

## 5. Defects found (fix these first; they waste turns today)

1. **`render frame: "head"` frames the halo, not the face.** `FigureStudio.framed` looks the name up among worn things first, and
   Juno wears her sun ring in the `head` slot, so the joint is never reached. Any slot key that is also a joint name (`head`,
   `neck`, `chest`, a hand's) collides. The designer has been told to judge the face close, and cannot.
2. **A thing worn in the `skirt` slot draws near white** whatever its material (feedback/0011, reported by the agent itself).
   Drape slots are drawn in the figure's shader only, so a drape never takes its prop's materials (`next/figures_3d.md` lists it).
3. **Close-ups are small.** A part close is four views on one strip (2240 x 560 for the head): each view about 500 px tall.
4. **Effort.** The note's Designer is often set to low effort. Low is right for a chat; a figure turn is a long build. Whether
   the Designer's default (or a figure job's) should be higher is a question for the author.

## 6. Standard 3D tooling we lack

What a person with Blender, ZBrush or Maya reaches for, and whether we have it. "Agent-usable" means an agent can drive it by
a call and judge the result, not that a person can.

| Tool | What it is for | Have it? |
|---|---|---|
| Editable mesh (vertices, edges, faces) | Every other operation below acts on one | No: geometry is only ever regenerated from a field or a shape row |
| Extrude, inset, loop cut, bevel | Hard surfaces: armor plates, buckles, rims, panel lines | No (Props `extrude` is a 2D outline pushed straight) |
| Subdivision surfaces | Smooth, dense surfaces from a light cage | No |
| Sculpt brushes on a dense mesh (draw, inflate, crease, flatten, smooth, pinch, grab) | Anatomy, faces, folds, wear | No (planned in `next/figures_3d.md`) |
| Offset and shell from a surface | Clothes and armor that fit the body under them | No: worn things never see the body's surface |
| Booleans (union, difference, intersect) | Cutouts, sockets, engraving | Only `carve` within one sculpt |
| Symmetry | Draw one side | Yes (`mirror`, `side`) |
| Curves: sweep a profile along a path, lathe, loft | Straps, rims, trims, tubes | Yes, in Props (`tube`, `lathe`, `loft`, `coil`) |
| Arrays and scatter along a curve or surface | Rivets, scale mail, chain mail, stitches | No (each rivet is a part, against `MAX_PARTS` 48) |
| Lattice and cage deform | Reshape a whole part at once (a broader shoulder, a longer face) | No |
| A parametric human base (morph targets for build, age, sex, features) | A good body from the first turn | No: `plain.json` is 87 hand-placed points |
| UV unwrapping | Textures that hold still on a surface | No (the face picture is laid on from the front) |
| Texture painting and projection from a reference | Painted detail: freckles, leather grain, tooling on metal | No; the Painter makes pictures, never onto a model |
| Normal and height maps (baked from detail) | Fine detail without triangles | No |
| Materials per region of a body piece | Lips, nails, eyes, skin variation | `marks` only |
| Cloth simulation | Skirts, cloaks, sleeves that hang and fold | No (the drape shader pushes cloth out of limbs only) |
| Hair: guide curves with strands or cards | Hair, brows, fur | No for figures (Props has `strand` and `tuft` for brushes and fur) |
| Weight painting | Clean bends at shoulders and hips | No: weights only by nearness |
| Retopology and decimation | A light mesh that animates, from a heavy sculpt | No |
| Reference planes and silhouette overlay | Matching a turnaround sheet | No: the sheet is only looked at |

## 7. What would hinder high quality even with more tools

- **One agent, one text, everything at once.** Body, face, hair, armor, cloth and materials live in one spec, edited by one
  designer in one turn. A studio splits these (base body, head, hair, costume, props, look), each with its own tools and
  checks, and builds outward from a finished base.
- **No base worth refining.** Every figure starts from a mannequin of 87 points. A high-quality, well-topologized base (a body
  and a head with proper edge flow, morphable by meaning: shoulder width, bust, jaw, brow) would put every figure near
  "plausible" before the first turn, and let the designer spend its turn on the character.
- **The spec as the only handle.** Even with a mesh kernel, if the agent can change geometry only by rewriting the spec, it
  will rewrite thousands of numbers. Agents need operations (call `offset_shell(region: torso, thickness: 0.4)`, `bevel`,
  `scatter rivets along edge`) whose results are kept, versioned and re-run, not raw coordinates.
- **Judging by eye.** Without a number for "how far from the sheet", a turn cannot tell progress from churn, and burns tokens
  on both. The sheets give a front, three-quarter, side and back: an overlay and a silhouette distance per region would turn
  "the shoulders are wrong" into "the left pauldron is 3 cm too narrow".
- **Resolution in the wrong place.** A field meshed to a fixed cell count spends triangles evenly. Faces, hands and armor edges
  need them where detail is; a torso does not.
- **Constraints the next session must respect** (the author's standing calls): everything stays in Godot (on Blender, see the
  next section); every dependency costs and must earn its place; no heavy local models; engine-native first; agents' words live in
  `rules/` only; nothing heavy runs on the app's thread; every test is read-only. The small-core direction (`next/small_core.md`,
  and `AUDIT.md` at the repo root) warns against an inner platform: a new notation per engine. A procedural modeling language
  for agents risks exactly that, and must be argued for, not assumed.

## 8. Paths, with what each costs (not chosen; that is the next session's work)

- **A. A real mesh kernel in Godot.** A half-edge mesh with the standard operations (extrude, inset, bevel, loop cut, subdivide,
  offset, boolean via SDF or mesh), sculpt brushes on a dense mesh, and operations kept as a replayable list (a modifier stack)
  so a figure is its operations, not its vertices. The largest build; the most general (props and sets gain it too).
- **B. A parametric base plus fitted layers.** A shipped base body and head (morph targets by meaning), clothes and armor made as
  offsets of its surface regions with thickness, bevel and trim, scattered details along edges, and projection painting from the
  sheets for color. Narrower than A, and fastest to visible quality for humanoids; needs a base mesh whose license allows it.
- **C. Procedural authoring for agents.** Let the designer write geometry as a short program (loops, curves, sampled functions)
  in a safe, bounded language, as Karma was written. Agents are strongest at code. The risk is the inner platform `AUDIT.md`
  warns of, and a sandbox to keep (never `Expression`; `src/table/formula.gd` is the safe evaluator today).
- **D. Better judging alone.** Silhouette overlay and distance per region against the sheets, larger close-ups, and a part-by-part
  pipeline. Cheap, and worth doing under any path; on today's kernel it makes churn visible but cannot remove the ceiling.
- **E. Blender as a backend.** The author is very hesitant. If it ever came, it would be a headless, standalone Blender
  fetched at runtime like every other dependency (`Deps`), never a hard requirement. The author's bet is that it is not needed:
  that Godot can reproduce something like 80% of the Blender functionality this work needs in about 20% of its code. Test that
  bet before proposing E.
- **F. Out of bounds unless the author reopens it:** generative image-to-3D models.

A mix is likely: D now, then B or A, with C judged against the small-core rules.

### The 80/20 bet: how much of Blender did Karma actually use?

Counted from `karma.py`: of Blender itself it called the subdivision surface modifier (twice), cloth simulation with a collision
body, an armature modifier, a Bezier-curve smoothing modifier, four `bmesh` operators (create a cube, a UV sphere and an
icosphere; triangulate; subdivide edges), two calls to render, and Eevee for the toon look. Everything else that made the
figure was its own Python: the head's signed distance field and the sphere shrunk onto it, tubes, lofts, tori and Catmull-Rom
curves, the tufts of hair, per-vertex color, weights by distance to bones, and all of the acting. So Karma leaned on a small
slice of Blender, and most of that slice is well understood and bounded to build:

| Blender piece Karma used | What it would take in Godot (an estimate, unverified) |
|---|---|
| Subdivision surface | Catmull-Clark on a quad or half-edge mesh: a few hundred lines |
| Cloth simulation with collision | Position-based dynamics (distance and bending constraints, collision with the body's capsules or SDF), baked on a worker per take: the largest piece, a few thousand lines, and the one with the most risk |
| Armature and skinning | Already built (`Skeleton3D`, `FigureBuild`'s weights) |
| `bmesh` primitives, triangulate, subdivide | Trivial over a mesh type of our own |
| Mesh shrunk onto an SDF | Already close: Props' field and surface nets; a projection step onto the field is small |
| Eevee toon render | Already built (the figure's shaders, `FigureLook`) |

The tools Karma did not need but high detail will (sculpt brushes, offset shells, bevels, booleans, UVs and projection
painting, hair from guide curves, normal maps; section 6) are each a bounded piece in Godot as well. The next session should
size these properly, and say plainly if any piece is one where Blender's maturity cannot reasonably be matched.

## 9. Brief for the next session (Fable)

You are auditing and then designing the 3D figure tooling of Ghost Notes, a Godot 4.7 app (typed GDScript) whose agents make
3D characters, props and scenes for voiced cartoons. The author wants tooling capable of producing novel figures, props and
scenes to an extremely high level of detail, made by agents in the app, so that agents stop burning tokens on designs that cannot
succeed from their starting place. Treat this file as a starting point and a set of measurements, not as conclusions: check
them, disagree where the evidence says so, and reach your own view.

**Read first:**

- `CLAUDE.md` (the map and the rules for working here), then `docs/design.md`'s sections for Props, figures and agents
  (`python docs.py --who FigureBuild` names them), and `AUDIT.md` (the small-core audit: its warning about inner platforms
  applies to any modeling language you propose).
- `next/figures_3d.md` (what is built and what is next), `src/world/figure_build.gd`, `figure_wear.gd`, `figure_studio.gd`,
  `figure_tools.gd`, `figure_face.gd`, and in `src/world/props.gd` the sculpt (`_field_of`, `_carved`, `_cut_of`) and the
  shapes catalog (`SHAPES`).
- `rules/figures/designer.yaml` (what the designer is told) and `rules/agents/tools.yaml` (what every agent is told, including the
  new `report` tool).
- `dist/karma_model/karma.py` (the Blender test, its header first) and its renders in `dist/karma_model/out/`: watch
  `takes_locked.mp4` (the author's reference for the quality wanted) and compare `turnaround_vs_sheet.png` with Juno's renders.
- Juno's figure: `~/.local/share/godot/app_userdata/ghost/library/figures/juno-ashvane/` - `versions.json` (every version of
  her spec), `turns/*/` (each designer turn: `system.txt`, `prompt.txt`, `tools.jsonl`, the pictures it was shown as
  `look_NN.jpg`, the first two being her sheets).
- **`feedback/`** (in the repo root): the author's reports and, new, the agents' own (`"from": "agent"` in the record).
  `feedback/0011.json` is the figure designer reporting that the skirt slot ignores materials. Read them all; more may land
  while you work, and they are the agents telling you what they lacked.

**Consider for yourself:**

1. What would a figure of the quality the author wants need, from base body to final surface? Work it out as a studio would
   (base, head, hair, costume, props, look) and say which stages agents can do well, and with what.
2. Which standard tools (section 6) matter most for agents in particular, who cannot drag a brush but can call an operation,
   read numbers and look at pictures? Which are a person's tools that agents do not need?
3. Which kernel: a mesh with operations (A), a parametric base with fitted layers (B), procedural authoring (C), or a mix? Weigh
   each against the constraints in section 7 and against props and scenes, which share the kernel.
4. How should a turn measure its progress against the sheets, so that churn is visible and stops?
5. What should be built first so the next designer turn is worth its tokens, and what is the order after?
6. Test the author's 80/20 bet (section 8): that Godot can reproduce about 80% of the Blender functionality this work needs in
   about 20% of its code. Size each piece it would take. If you conclude a headless Blender fetched at runtime (`Deps`) is the
   better path for some piece, say so with the evidence; the author is very hesitant, and the call is theirs.
7. Where any other standing call (few dependencies, no heavy models) blocks a path you believe is right, say so plainly with the
   evidence, and leave the call to the author.

**Produce:** a design document in `next/` (the repo's convention: a Status, a Next and what the author still has to judge),
with the defects in section 5 fixed or listed first, and a build order whose every step leaves the app working and an agent able
to use it at once. Keep to the repo's rules while you work: git writes are the author's, compile_check after every GDScript edit
(the author runs the app from this tree), every test read-only, agents' words in `rules/` only, no em dashes.
