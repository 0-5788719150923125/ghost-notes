# Modeling for agents: figures, props and places worth their tokens

**Verdict.** The figures look poor because of how the app makes them, not because of the engine, the look, or a limit on what
data can describe. Karma's head, made part by part with plain arithmetic and no Blender, drawn by the app's own cel and ink
shaders, stands at the bar (`dist/fable/20_head_test.png`, row 2 beside row 1). The app's head form at Karma's own measures has
Karma's skull to within a millimeter and none of its face (row 3): the port carried the one part that is a sculpt and left out
the eleven that are not. Each of those parts is a named algorithm over a few dozen numbers. So the direction is a pipeline of
named makers driven by data, one maker for each kind of part, and the first step is that head built in the app.

**Status.** Put away and kept: the makers stay as they are, the 3D figure's entry points hidden behind
`FigureLibrary.offered()`. The named makers under "Next" are built, each with a unit whose control fails and a picture
(`dist/fable/21_wrap_head.png` to `29_face_numbers.png`): the head as a wrap with its opening, lids and lashes; the head whole
with tufts, a cap, ears and paint; the sculpt's field made whole; long hair hung on guides; garments; plates in worn layers;
the body as lofts and the hand as a palm and fingers; and `face`, a face's numbers against the sheet. Causes 1 to 13 and 15 to
17 and 20 below have a maker or a fix. The designer's stages offer them: the hair stage lists the hair styles
(data/figures/hair.json) and the costume stage the garments and plates (data/figures/garments.json), each with the measures
a piece sets (`FigureForm.style_measures`; a hair style's on the head piece, `"hair": {style, color, measures}`). Left: the
designer's turns (steps 4 and 9), which are the author's to start, and these, seen on Juno built from the makers
(`dist/fable/wrap/juno_makers.png`; garments in cloth and plates in metal, their styles' `material`, in the Plain look):

- Long hair is ribbons: under the lit look each shows as a flat strip, and past 3 cm off the head (where `volume` stops) the
  ribbons part into a frizz. A mane standing well off the head (Juno's sheet) wants locks with thickness, not more ribbons.
- A hung shell bridges between the legs only through its soft minimum (`Props.HANG_SOFT`), which also widens it a little
  past its `flare` down a long fall. A garment hangs by a hull and has neither; a hung shell could take the same hull.
- The torso meets the legs in a crease at the groin and under the seat: two lofts, two meshes.

**The designer's eyes, as they stand.**

- `render`'s `frame` is a joint, and frames that joint's part of the body round the middle of its bone (the head whole, a
  forearm, a chest out to its shoulders: `FigureStudio.framed`). A worn thing is framed by `worn`, its slot's key
  (`FigureStudio.worn_framed`). Five slot keys are also joints (`head`, `neck`, `hand_r`, `shoulder_r`, `foot_r`): one
  argument for both hid the joint behind whatever was worn there.
- A close is four views two across, 784 px each, and an angle is one picture 1568 px square: a sheet's longest side stays
  within what an agent is shown whole (`TextGen.LOOK_EDGE`). A strip four across reaches it at 390 px a view. Faces are 520 px.
- A color written on a vertex is drawn as written (`figure_cel.gdshader`'s `written`): a worn thing in a drawn look, a hanging
  cloth, a tint, an eye, a place's props.
- A hanging cloth takes its prop's own materials under Plain: the drape is in every modeled thing's shader
  (`prop_common.gdshaderinc`), told the limbs the cloth lies over with each pose (`FigureWear.draped`).
- `face` reads a face's numbers: the designer marks the sheet's crown, eyes, mouth and chin and the face's width at the eyes
  and the mouth in a picture's pixels, and hears each in this head's centimeters beside its own, with the head form's measures
  that would match (`FigureCompare.face_numbers`).

## What makes the figures look as they do

One cause a line, with where it lives. Its kind in brackets: **code** (the implementation), **medium** (one field and one
mesher asked to make every part), **content** (the forms and specs a figure starts from), **agent** (the designer's working
conditions). Numbers are measured on the head form at Karma's measures unless said.

The face:

1. **[medium] A figure's piece is only ever a sculpt** (`FigureBuild._surface`): a lid's edge, a lash, a brow, hair, an ear's
   rim, a lip's line have no maker, so each is a stroke melted into the skin, a flat mark, or absent.
2. **[code] The eye's opening is a ball carved out, 33 by 24 mm** (`head.json`, "eye opening"), where Karma's is an almond 24
   by 11 mm cut by direction from the eye's middle (`karma.py` `margin`, `eye_open`): a round stare.
3. **[code] The lid is one cap of a sphere with a level edge; no lower lid, no lash** (`FigureFace.lid`). Karma's lids are two
   shells whose edges are the almond's own curve, each with a lash tube along it.
4. **[content] Brows are two flat ovals and the head has no hair** (`head.json` `marks`). Karma's brows are 150 tufts a side,
   its hair a cap and 2,600 tufts combed in clumps (`build_brows`, `build_hair`, `tufts`).
5. **[medium] The ear is one oval blended into the head's field** (`head.json`, "ear", blend 0.6): a flap. Karma's is its own
   parts on the skin - a shell, a rim tube, a lobe (`build_ears`).
6. **[medium] The mouth is a tint, a mark and a carve 0.9 mm wide in 2 mm cells.** Karma's is lips painted by their distance
   to the lip's own ovals, a line tube and a dark inside (`skin_colors`, `build_head`).
7. **[content] Paint is four oval tints.** Karma's is a color at every point from functions of where the point is
   (`skin_colors`).
8. **[content] The form's defaults are the plain head's, not Karma's**: chin 13.6 cm under the eyes against 11.05 (mouth to
   chin 45% longer), crown 11.2 against 9.6, mouth 4.4 wide against 3.76. The head the pictures show was never Karma's.
9. **[content] The neck is 4.5 to 5.6 cm in radius and its round end stands inside the head, wider than the jaw**
   (`neck.json`): a ring under the chin. Karma's neck is 2.65 to 3.1 cm.

The sculpt's kernel (`src/world/props.gd`; every sculpted prop has these too):

10. **[code] A block is meshed from a field that is not the strokes' field.** `Props._near` keeps a stroke for a block by the
    stroke's own blend, yet a stroke is read inside the blend of every stroke after it. The cranium, first and so with no
    blend of its own, is left out of every block its box does not reach: 9% of the head's points lie on a field up to 5.4 mm
    off the true one (row 5, red). It shows as dashed seams round the nose and brow and scars down the cheek. A thin skin torn
    at a block's border is the same fault (expected of shells, not measured on one).
11. **[code] An oval's field is not a distance** (`Props._ell` scales by its shortest radius; its slope on the surface falls to
    0.2). With Karma's strokes in Karma's order the surface stands 0.8 mm proud on average and 2.4 mm at the cheekbones and
    the mouth's corners: relief flattens and blends swell. A shell's `ease` and `thickness` are counted in this field, so both
    vary with it.
12. **[medium] One even grid for every part.** At 2 mm cells a head is 82,534 triangles spent evenly; Karma's is 52,082 with
    1 mm edges at the mouth and 4 mm at the back. At 1 mm cells the build is 33 s and 330,728 triangles; finer meets the cap
    (400,000) and nothing is made.
13. **[code] Normals come from the net's faces and a point is slid one capped step** (`Props._carved`, `_slid`): against the
    field's own slope they are off by a median 6.8 degrees on the nose (a tenth of them by over 26) and 2.0 on the lips (a
    tenth by over 15). Karma's mesh is within 0.4 of its field on the lips. A cel look's one hard shade edge draws that noise.

The body:

14. **[content] The torso is seven balls and a shoulder rod joined by blends 3 to 5 cm wide; each arm and each leg is one rod
    of six radii** (`data/figures/forms/`): no collarbone, pelvis or knee, round sections everywhere. Karma's body is the same
    grade (tubes by station radii, `build_body`) and is never seen: a robe covers it. Juno's sheets show a face, hands and
    costume. The bare body is not where the bar is.

Costume and hair:

15. **[medium] A shell is the body's surface pushed out** (`_sample`: `absf(d - e - half) - half`): it has the body's shape and
    no cut of its own - no panel, seam, hem or opening - so a surcoat reads as a leotard; it carries no UVs for a weave or
    mail; and a skin must be 2.5 cells thick (`SHELL_CELLS`), so it is thickened or slow (20 to 40 s).
16. **[medium] A hung shell is a cone under its top, and its folds are one cosine round its upright middle** (`_sample`,
    `folds`): the same ripple at every height. As a skirt it is a cone; as hair it is fluted columns.
17. **[medium] Hair is one skin.** Nothing lays tufts or locks on a figure; `FurStrands` lays fur on props only.
18. **[content] What Juno wears is free geometry written round the plain body**: slabs and tubes placed by coordinates.

The designer:

19. **[agent] Juno was made by typing coordinates**: 251 of 381 tool calls are edits of numbers, under a 52,000-character
    prompt, with no number read back from the sheet. The pictures of forms, shells and hair are of specs written by hand and
    of form defaults and seeds, not of a designer's turn.
20. **[agent] `compare` scores silhouettes and region colors.** Nothing gives a number for a face; a face is judged by eye
    alone.

**Which it is.** Mostly the implementation, and inside it one choice of medium: every part made from one field by one mesher.
Then the starting content. The engine, the shaders and the look are not at fault: row 2 is drawn by them. The agent's working
conditions are untested rather than failed.

**The two views.** That a pipeline taking inputs can produce the humanoid a script produces holds: row 2 is such a pipeline's
output, and its inputs are numbers. That forms made old shapes measurable without making them better is right. That base
anatomy is the ceiling is wrong for these characters: Karma's body is tubes, and what is missing is the face's parts, hair and
costume, none of which has a maker. That bounded knobs cannot pass the base is true only while every knob scales the strokes
of one sculpt; knobs over part makers reach Karma, because that is what Karma's script is.

## The test: Karma's head in the app

`dist/fable/20_head_test.png`: (1) Karma in Blender; (2) Karma's head made by numpy alone and drawn in Godot by
`figure_cel.gdshader` and `figure_ink.gdshader` - 25 parts, 115,892 points, built in 5.9 s; (3) the head form at Karma's
measures, built by `FigureBuild`; (4) the form as shipped; (5) cause 10 in red. Scratch: `dist/fable/test2/` (`karma_np.py` the
field and the wrap, `karma_parts.py` every part, `render.gd` the camera and light of Karma's own face views, `probe.gd` and
`seam.gd` the kernel's measures).

- **Can the pipeline as built reproduce the head at the bar? No.** It reproduces the skull: the form's skin lies 0.86 mm from
  Karma's on average over the face (1.7 mm at the 95th point in a hundred). Rows 3 and 4 are what the rest comes to.
- **What the port lost** is causes 2 to 9: the opening, the lids and lashes, the brows, the hair, the ears, the mouth, the
  paint, and Karma's own measures and neck.
- **What the kernel lacks, exactly**: a mesher that puts points where a form asks and takes its normals from the field (12,
  13); a true distance for an oval (11); a cull that keeps the field whole (10); an opening cut by direction, not by a stroke
  (2); and everything that is not a skin - shells that follow a curve, tufts rooted on a surface, a tube along a line, paint as
  a function of place (1, 3 to 7).
- **Nothing it lacks needs Blender or a program written for one character.** Each part in row 2 is a function of a few dozen
  numbers: the skin is a ball of directions, dense toward the face, drawn in onto the field along rays; a lid is a strip of a
  sphere between the opening's curve and a height; a tuft is a ribbon from a root on the skin, combed along a direction.

## The direction: named makers, driven by data

**A figure's piece is a list of parts, each made by a named maker from a typed row of numbers; a form writes those numbers as
formulas over its measures. The sculpt is one maker among them, the one for what is new and free.**

- **Against the bar.** Karma is this already: a dozen makers (`shrink`, `tube`, `loft`, `tufts`, `ellipsoid`, `torus`) called
  with numbers. A port that keeps the makers and moves the numbers to data loses nothing; the port that was made kept the
  numbers of one maker and lost the others.
- **Thousands of characters.** A maker improved once lifts every figure that uses it, and a figure is a few hundred numbers
  that a seed can draw and a fit can scale. A program kept with each figure is a thousand private kernels: none improves
  another, each breaks alone when the engine or the kernel moves, and nobody reads them.
- **Agents as authors.** An agent chooses well among numbers that mean something (an eye's width and tilt, a hairline's
  height, a hem's length) and badly among coordinates; a program is coordinates with more ways to be wrong. Writing a maker is
  hours of writing, rendering and looking, as Karma's session spent them. That work belongs to development, once for a kind
  of part, under a test - not to each character's turn.
- **No dependencies.** Every maker is arithmetic on packed arrays in GDScript, on a worker, kept by `Props.held`. Programs as
  data need a whitelist, a child process and a way to stop one: new machinery with nothing in the look to show for it.
- **What an agent can see and judge.** A knob that moves one named thing is judged in one render and, where it has one, one
  number from `compare`. A program's effect is whatever it does.
- **Where freedom is wanted, it is a formula.** A number that changes along a part (a gown's radius by height, its folds round
  it, a lid's edge by angle) is written in the one value notation, compiled by `Formula`, over the names its row lists.
  Karma's `robe_r`, `fold` and `margin` are such formulas.
- **What this costs, plainly.** A kind of part with no maker (a wing, a mane of tentacles) waits for one, written in the repo
  with its test; until then it is a sculpt. The catalog grows by code, a part at a time.

| Maker | Makes | Karma's | In the app | An agent sets |
|---|---|---|---|---|
| wrap | A skin over a form's field: points where the form asks, normals from the field | `shrink`, `sphere_dirs` | none (the sculpt's grid) | measures; where it is dense |
| opening | A hole in a wrap by direction from a middle | `eye_open`, `margin` | none (a carved ball) | width, height above and below, tilt |
| lids | Shells between an opening's curve and a height, a lash along each | `build_eyes` | one level cap | how open, lash weight |
| ball | An eye with its iris | `build_eyes` | `FigureFace.ball` | iris, pupil, colors |
| tufts | Ribbons rooted on a surface, combed and clumped | `tufts` | `FurStrands` for props | a line or region of roots, length, comb, count |
| tube, loft | A rod by station radii; a form through sections | `tube`, `loft` | Props' `tube`, `loft` | stations, sections |
| garment | A surface round the body by height and angle, with a neckline, a hem, folds and thickness | `surface`, `robe_r`, `fold` | none (a shell) | lengths, ease, fullness, folds |
| plate | A patch of the surface under it, pushed out, thick, with a rim | none | none (a shell) | the region, ease, thickness, rim |
| paint | A color at each point from its place | `skin_colors` | tints by oval | regions and colors |
| sculpt | Anything new and free | `head_sdf`'s strokes | Props' sculpt | strokes |

## What a figure needs, stage by stage

| Stage | What quality needs | Agents do well | Agents do badly | So the maker is |
|---|---|---|---|---|
| Base body | Proportions and a silhouette under the costume; hands; feet | Choosing numbers that mean something: shoulder breadth, waist, bust | Inventing anatomy as points | Forms over measures: tubes and lofts by station, judged by `compare` |
| Head | The skull's planes, lids that close on a ball, lips with an edge, ears | The same: jaw, cheekbone, nose, eye size, spacing and tilt, lip fullness | Features by blind strokes | wrap, opening, lids, ball, paint; `moves` for the character |
| Hair | A mass with a hairline, locks that part and wave | A hairline, a dozen guides, a count, a wave | Hundreds of strands | A cap and tufts or locks on guides |
| Costume, soft | Layers that fit with ease, hems, openings, folds, a hang | Naming a region, an ease, a length, a cut | Fitting by coordinates | garment, settled as cloth |
| Costume, hard | Plates shaped to the body, thickness, rims, rivets, straps | The same, with a count along an edge | Free plates set by guess | plate; copies along its edge |
| Props | A weapon, a buckle, a pouch | Props' language as it is | - | As now |
| Look | Color by region, painted detail, material response, line | Naming regions and colors read off the sheet | Painting by coordinates | paint; materials on a made part's own UVs; inner lines |
| Rig | Clean bends at shoulder and hip | Nothing to do | Weights | Automatic: a made part names its bone |

## Which tools agents need

An agent can call an operation with numbers, read numbers back and look at a picture about 1.5 megapixels large. It cannot
drag a brush or judge a centimeter in a render.

- **Needed, in order of worth:** numbers against the sheet (a silhouette's distance by height, a region's color); a base that
  starts plausible and is steered by measures; placement relative to the body (a region, a landmark, a distance out) in place
  of free coordinates; copies along a path or an edge; thickness, rim and bevel as a part's own fields; cloth that settles
  without being asked.
- **Not needed:** brushes on a dense mesh (a `move` is already a grab by numbers, and no agent aims one well), vertex and
  edge editing, loop cuts, a lattice (measures do it), hand unwrapping, weight painting, retopology, a modifier stack, a
  language to write programs in.
- **Automatic, never a tool:** smoothing, the density of a mesh, weights, UVs.

## Measuring against the sheets

`compare`, a designer's tool and a function a test can call (`FigureCompare`, pure, on a worker):

1. **The sheet is cut once into its views**: figures on white are columns of ink with gaps between them; each view's mask is
   what is not paper. Which way each faces is the turnaround's order (front, three-quarter, side, three-quarter back, back).
2. **The figure is drawn as a mask** square-on from the same side, dressed as the sheet is, scaled so crown and soles meet.
3. **Numbers by height.** In bands from the soles up, each view's left and right edge against the sheet's, in centimeters of
   this figure: "front, 138 to 146 cm: 4 cm narrower on its left, 5 on its right" reads as a pauldron too small. Bands are
   named by the joint beside them. The five worst are said; the rest on request.
4. **One score a view** (the masks' overlap), and the last score, so a turn sees whether a change helped.
5. **Color by region.** The sheet's middle color in each band against the render's, as hex.
6. **A picture**: the sheet's outline laid over the render. `reference` takes a view and a joint the same way, so a face is
   seen at the sheet's own pixels beside the figure's.

Limits it states itself: a painted sheet is not a true projection and its views disagree by a little, so front and side lead
and a band within a tolerance is right; a pose differs (arms out); a bare body is judged by proportion (heads tall, shoulder
to head, leg share, read off the front mask as `FigureFit.measured` reads them), never by a dressed silhouette.

**Churn stops by rule in the tool's words:** a render says the score and the last one; three in a row that move nothing end the
stage with a `report` of what could not be reached, which is the author's and the next session's evidence.

## Built, and what holds

- **`compare`, `Turnaround`, `reference`** - hold. Left: the view order kept with the sheet for the author to correct (the
  designer passes `views`); a polished metal under Plain shows the studio's reflections (`StudioLook`, at most about 0.6 of
  its color), so a sheet's pale painted steel is matched only by a low `polish`. Units: `turnaround_unit`,
  `figure_compare_unit`; looking: `tests/world/figure_compare_probe.gd`.
- **Stages** (`data/figures/stages.json`, the `stage` tool, rules/figures/designer.md `stages`) - hold: a fixed prompt of 8,000
  characters, each stage's words read on entering it. Unit: `figure_stages_unit`.
- **Forms** (`FigureForm`, `data/figures/forms/`) - the shape holds: typed measures with a range, a default and a `roll`,
  formulas over measures and joints, a `seed`, paint and binds laid on landmarks (`{"joint", "off"}`). What a form writes
  widens from strokes to parts. Unit: `figure_form_unit`.
- **The body forms** (`torso`, `neck`, `arms`, `hand`, `legs`, `feet`) - hold as the body under a costume: the trunk, arms
  and legs are lofts, the hand a palm and finger rods (step 8). `plain.json`'s head is the form head (step 2).
- **The makers** (`FigureParts`: `wrap`, `opening`, `lids`, `tufts`, `cap`, `loft`, `garment`, `plate`) - hold, each a row of
  numbers in data (forms, data/figures/hair.json, data/figures/garments.json) and a unit (steps 1 to 8). Worn things are made
  in `layer` order, each kept off those below (`worn_layer`), a thing in a slot among them where it says its `layer`; a
  form's centimeters measure moves it by about its amount (`figure_form_unit`).
- **`face`** (`FigureCompare.face_numbers`) - holds for marks the designer reads; nothing reads them off a sheet by itself.
  Unit: `face_numbers_unit`.
- **The sculpt's lifts** (a ball's `turn`, `fine`, the slide) - hold for props. Unit: `sculpt_lifts_unit`.
- **Shells, the hang, `folds`, `copies` `along`, `Props.kept_out`** (`FigureWear.shelled`) - hold for a thick wall (a vase, a
  bowl, a cloth over a table) and for keeping a worn thing off a body; a garment, a plate and hair have makers of their own.
  Unit: `sculpt_shell_unit`.
- **Crease ink** (`FigureBuild.creases`, the cel shader's `crease`) and **weights by stroke** (`FigureBuild.stroke_bones`) -
  hold. Left: creases on worn things. Unit: `stroke_bones_unit`.

## Next

Each step ends with the app working, a unit with a control that fails, and one picture under `dist/fable/` for the author. A
step's picture uses the camera and light of `dist/fable/test2/render.gd`, so each sets beside row 1 and row 2.

- [x] **1. Karma's face on the form head.** A day. `wrap` as a maker: a ball of directions, cut finer inside the cones a form
  names (the face, each eye, the mouth, the nose's tip), each point drawn in along its ray onto the form's field read from
  every stroke, its normal the field's slope. `opening`: the eye's hole cut by direction from the eye joint, its curve four
  numbers and a tilt. `lids`: an upper and a lower shell from that curve, a lash along each, built open and shut and blended
  between by `FigureFace` as a blink. The mouth's inside and line; lips painted by their distance to the lip strokes. The
  form's defaults become Karma's measures; `neck.json` ends under the jaw at Karma's radius. Reference to port:
  `dist/fable/test2/karma_np.py`, `karma_parts.py`.
  **Test** (`head_wrap_unit`): every point within 0.05 mm of the field and its normal within a degree of the field's slope;
  edges under 1.2 mm at the mouth and over 3 mm at the back; the opening as wide and high as its measures. Control: the
  sculpt's own mesh of the same strokes fails the normals.
  **Picture**: the form head, bald, in Karma's three views beside row 2: same eyes, lids, lips and shade.
  **Built** (`FigureParts.wrap`, `opening`, `lids`; `head_wrap_unit`; `21_wrap_head.png`): edges are measured across the
  rays, since where the skin turns along a ray (under a lip) a triangle stands as a wall as deep as the turn. The lids blink
  by their joint's turn (`FigureFace.lid_turn`).
- [x] **2. The head whole.** `tufts` on a figure (ribbons rooted on a wrap along a line or inside a region, combed, clumped,
  kept off the skin), a hair cap under them, the ear as its own parts on the skin, paint as Karma's `skin_colors` has it. The
  face's `moves` carry every part by its root. `plain.json`'s head says `"form": "head"`.
  **Test**: every tuft's root on the skin and no ribbon inside it; a blink and a jaw open leave no gap between lid and ball;
  the 14 face shapes still move the measures they name. Control: tufts laid without the skin pass through it.
  **Picture**: row 2 made by `FigureBuild`, and its faces sheet (`FigureStudio.faces`).
  **Built** (`head_whole_unit`; `22_head_whole.png`, `23_head_faces.png`): hair styles are rows of data/figures/hair.json
  over the head form's names; the face's moves grow with the head's roundness (`round_k`).
- [x] **3. The sculpt's field made whole.** `Props._near` keeps a stroke wherever any later stroke's blend can read it;
  `Props._ell` a true distance; a sculpt's normals from its field. Every sculpted prop changes a little.
  **Test**: on the head's strokes, the field a block is meshed from equals the field of all strokes at every point (`probe.gd`
  as a unit; control: today's cull). **Picture**: row 5 with no red, and three library props before and after.
  **Built** (`sculpt_field_unit`; `24_sculpt_field.png`): a stroke is kept for a block as far as any later stroke's blend
  reads it, and a sculpt's normals are its field's slope (`Props.field_normals`). **Left:** `Props._ell` stays Quilez's
  bound. A true distance to an oval is an iterative solve in the sculpt's hottest line, a few times its cost for blends that
  swell a little less (judged below).
- [ ] **4. Juno's head, by the designer.** The first turn an agent makes with these tools: the head and hair stages on the
  form head, against the faces sheet, with `reference` at the head and a `report` of what it could not reach. This is the
  test of agents as authors; what it cannot reach names the next knob or maker.
  **Test**: a number for a face in `compare` - the eye line, mouth and chin by height and the face's width at each, read off
  the sheet's front bust. **Picture**: Juno's head in three views beside `dist/fable/02_juno_sheet_faces.jpg`'s crop.
  **Built: the number** (`face`, `FigureCompare.face_numbers`; `face_numbers_unit`; `29_face_numbers.png`, the form head
  above and refit below by the measures `face` gives for marks read off the front bust). The designer marks the bust with
  its eyes: reading landmarks off a painted face would take a face model. **Left: the turn.** It is a conversation in the
  app that keeps a new version of Juno in the author's library, so the author starts it (Juno's Refine); probes are
  read-only.
- [x] **5. Long hair.** Locks on guides: a hairline and a few guide curves a form writes from measures (length, part, wave),
  filled into ribbons that clump, fall under their weight and stay off the head and shoulders.
  **Test**: no lock inside the head, the body or a worn plate, in rest and in a turned head. **Picture**: Juno's hair, front
  and back, beside the sheet.
  **Built** (`tufts`' `hang`, the `long` style; `hair_unit`; `28_hair.png`): each clump's guide follows the skin the way it
  was combed for its `hold`, then falls, leaning out by `spread`, kept off the skin, the body and the worn layers, and waved.
  Each tuft rides its guide, widened by `fan`, and lies flat to what is nearest under it. Hung hair rides what it lies on
  (`FigureBuild.resting_weights`): a lock on a shoulder goes as the shoulder does, one by the face as the head.
- [x] **6. A garment.** A surface of its own round the body: rings by height, each point as far out as the body there plus an
  ease, a fullness and folds written as formulas of height and angle; a neckline, openings and a hem with thickness; UVs
  round and along. Pinned softly to its skinned shape and settled as `Particles` holds a sheet (`make_soft`), kept out of the
  body's field. Karma's robe first, then Juno's surcoat and skirt.
  **Test**: nowhere inside the body in rest, a stride and a raised arm; its hem at the height asked; the same garment on
  three seeded bodies. Control: the garment unfitted sinks into a fuller body. **Picture**: both garments in a stride.
  **Built** (`FigureParts.garment`; `garment_unit`; `26_garments.png`): a garment rides its bones (`FigureBuild.garment_weights`:
  leg bones act only below its `hang`) and is pushed over the limbs it drapes by the drape shader, its inside to the limb's
  round less its thickness. **Left:** settling as `Particles` holds a sheet (`make_soft`); the shader's drape and its CPU twin
  stand in, and nothing yet swings.
- [x] **7. Plates.** A patch of the surface under it (the body's, or a garment's) between cuts, pushed out by an ease, made
  thick with a rim, as a mesh with UVs; rivets and straps as `copies` `along` its edge; layers kept off each other in order.
  **Test**: thickness and ease as asked within a tenth at every point; no plate through the layer under it. **Picture**:
  Juno's pauldron and cuisse in a close, beside the sheet.
  **Built** (`FigureParts.plate`, `worn_layer`; `plate_unit`; `27_plates.png`): a plate is lames, each laid over the last,
  charted round a bone or as a ball round a joint. Worn things are made in their `layer` order, each kept off the outsides
  of those below. A lame rides up over an edge under it (`ride`) and bridges a hollow (`bridge`), and its rivets are `copies`
  along its edges. Straps can be `copies` of shape `slab`; none is written yet.
- [x] **8. Hands and the body's stations.** Limbs and torso as lofts through sections that are not round (a forearm, a calf, a
  ribcage), hands as Karma's are (a palm and finger tubes on their joints), each at its form's measures.
  **Test**: `FigureFit.measured` on three seeded bodies inside a person's ranges; fingers curl without passing through the
  palm. **Picture**: three bodies and a hand in two poses.
  **Built** (`FigureParts.loft`; `body_lofts_unit`; `25_body_stations.png`): each loft's field, which a worn thing is kept
  off, is ovals overlapping two to a station, each sized by its neighbors so it neither thins between them nor overshoots a
  taper.
- [ ] **9. Juno whole, by the designer**, stage by stage, with `compare` and its churn rule.
  **Picture**: her turnaround and a pose beside the sheet, and the designer's `report`.
  **Left: the turn**, as for step 4: it waits on the author starting it, its tools built.

## For the author to judge

- **Starting the designer's turns** (steps 4 and 9): each keeps a new version of Juno; the one she has stays among her
  versions.
- **Juno's long hair** (`28_hair.png`): it falls behind the shoulders, where the sheet lays a few locks over the pauldrons.
  That is the comb (`part`, `fall`) and the hang's `spread`. Its mass is the next maker: locks with thickness.
- **The plates' look** (`27_plates.png`): the pauldron's lames as cuffs round the arm and its cap a dome. The sheet's flare
  more; a lame's `ease` formula of `u` is where a flare is written.

- **Row 2 as the bar** (`dist/fable/20_head_test.png`): it is Karma's head without Blender's subdivision, its Freestyle line
  or its light. If that is short of picture 05 in a way that matters, the look is a step before the head.
- **`Props._ell` as a true distance** (step 3): every sculpted prop's blends swell less and its relief sharpens. Recommended:
  yes, judged on the three props' before and after.
- **Formulas in a maker's numbers**: the one value notation reaching into a part's stations, folds and edges. Recommended: yes.
- **Whether a designer may ask for a maker.** Recommended: its `report` names the part it could not make; a maker is written
  in the repo, never in a turn.
- **The tints and eyes of kept figures are as dark as their hexes say**: they were tuned by eye under a paler drawing. Juno's
  and the plain face's want a look; so do a cartoon's places.
- **The designer's effort.** A figure stage is a long build. Recommended: a figure job runs at high effort whatever the
  note's Designer is set to for chat. The Agents card is the author's.
- **Cloth's wait.** A take with cloth bakes for some seconds more on a worker. Play never waits on it: the shader's push
  shows until the bake lands. Whether that swap is acceptable to watch is the author's.
- **A sheet laid onto the model** (paint, later): it uses the author's sheets as paint. Only with their say.
- **Sculpt and part caps for figures** (`MAX_STROKES` 48, `MAX_PARTS` 48): a made part is counted as what it costs in
  triangles. Recommended: yes.
- **Blender.** Not proposed.
