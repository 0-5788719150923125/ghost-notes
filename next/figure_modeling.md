# Modeling for agents: figures, props and places worth their tokens

**Status.** Built: every step under "Next" is in, each with what is left of it named; the author judges the form head, Juno's shells, skirt and hair, and the crease ink (below).
Measurements are `FIGURE_AUDIT.md`'s, checked against the code, Juno's turns and Karma's script; where this note disagrees
with it, "What the evidence says" gives the reason. This note is for 3D figures first; the kernel is Props', so each step
lifts props and the places figures stand in too.

**The designer's eyes, as they stand.**

- `render`'s `frame` is a joint, and frames that joint's part of the body round the middle of its bone (the head whole, a
  forearm, a chest out to its shoulders: `FigureStudio.framed`). A worn thing is framed by `worn`, its slot's key
  (`FigureStudio.worn_framed`). Five slot keys are also joints (`head`, `neck`, `hand_r`, `shoulder_r`, `foot_r`): one
  argument for both hid the joint behind whatever was worn there.
- A close is four views two across, 784 px each, and an angle is one picture 1568 px square: a sheet's longest side stays
  within what an agent is shown whole (`TextGen.LOOK_EDGE`). A strip four across reaches it at 390 px a view. Faces are 520 px.
- A color written on a vertex is drawn as written (`figure_cel.gdshader`'s `written`): a worn thing in a drawn look, a hanging
  cloth, a tint, an eye, a place's props. A mesh hands its colors on as they are, and the shader took them for linear light, so
  `#a3b9cf` drew as `#d0dde6` - every one of them paler than written, the lightest near white.
- A hanging cloth takes its prop's own materials under Plain: the drape is in every modeled thing's shader
  (`prop_common.gdshaderinc`), told the limbs the cloth lies over with each pose (`FigureWear.draped`).

## What the evidence says

1. **The field is not the ceiling. Karma's head is the app's sculpt.** `karma.py`'s `head_sdf` is 35 ellipsoids and capsules
   joined by smooth unions and carved for the eyes, nostrils and mouth: the same field `Props._field_of` makes, in the same
   order of operations. What it has that a sculpt lacks is small: an ellipsoid turned (the lip's two halves), an eye's opening
   as a shape of its own, points slid onto the field after meshing, a mouth line 0.9 mm thin (a head cut 144 cells across has
   1.7 mm cells). Juno's head is 13 strokes and 23 points; Karma's was written by name (the cranium, the cheekbone, the brow)
   by a session that saw it at 900 px and ran for hours. The gap is who writes the numbers and what they see, not the kernel.
2. **Karma is a nearer bar than it looks, and not the far one.** Beside its own sheet (`turnaround_vs_sheet.png`) Karma is a
   plain figure: a smooth gown, a simple face, tufted hair. What reads as quality in `takes_locked.mp4` is motion, a robe that
   swings, a clean face and an ink line. The motion is ported. The far bar is the sheets: layered armor with rims and rivets,
   mail, straps, folds, waved hair, a drawn line inside the silhouette. Most of that distance is costume built on the body's
   surface and a surface look, not denser geometry.
3. **Agents cannot place coordinates by eye, and should not be asked to.** Juno's eight turns are 381 tool calls, 251 of them
   edits of numbers, for a mannequin with slabs hung on it. A walking pose shows why worn things fail: a surcoat written as
   free geometry round the plain body tears at the belt, and plates sit where a guess put them. Nothing an agent wrote knows
   where the body's surface is.
4. **Little of Blender is wanted.** Karma called Blender for subdivision, cloth, an armature and three primitives; the rest
   of its 2,273 lines are functions that make geometry from a few named numbers (`robe_r(z)`, `fold(z, th)`, `tufts`). That is
   what a Props shape already is: a generator in code, a row of numbers in data. The work is more generators that know the
   body, not a mesh editor.
5. **Cloth is small here.** Karma's robe is 1,450 points pinned softly to its skinned shape, colliding with the body only.
   `Particles` already holds bending sheets by links (`make_soft`). The audit's "few thousand lines" is a general cloth.
6. **A sheet shows a face at 40 px.** The turnaround is 1536 px for five figures; the second sheet (six busts) shows the face
   at about 250 px. A designer told to match the sheets needs them cut up and set beside its own render at the same framing.

## What a figure needs, stage by stage

| Stage | What quality needs | Agents do well | Agents do badly | So the tool is |
|---|---|---|---|---|
| Base body | Proportions, the masses under the skin (ribcage, pelvis, shoulder girdle, calves), hands, feet | Choosing numbers that mean something: shoulder breadth, waist, bust, muscle, softness | Inventing anatomy as points | A body made from measures, in code |
| Head | The skull's planes, lids that close on a ball, lips with an edge, ears | The same: jaw, cheekbone, nose bridge and tip, eye size, spacing and tilt, lip fullness | Features by blind strokes | A head from measures; `moves` for the character |
| Hair | A mass with a hairline, locks that part and wave | A dozen guide curves, a count, a wave | Hundreds of strands | Guides filled into locks |
| Costume, soft | Layers that fit with ease, hems, openings, folds, a hang | Naming a region, an ease, a length, a cut | Fitting by coordinates | A shell grown from the body's surface, then settled as cloth |
| Costume, hard | Plates shaped to the body, thickness, rims, rivets, straps | The same, with a count along an edge | Free plates set by guess | The shell with thickness and a rim; copies along its edge |
| Props | A weapon, a buckle, a pouch | Props' language as it is | - | As now, with the kernel's lifts |
| Look | Color by region, painted detail, material response, line | Naming regions and colors read off the sheet | Painting by coordinates | Paint by landmark; materials for mail, weave, stitching; inner lines |
| Rig | Clean bends at shoulder and hip | Nothing to do | Weights | Automatic, from what made each surface |

## Which tools agents need

An agent can call an operation with numbers, read numbers back and look at a picture about 1.5 megapixels large. It cannot
drag a brush or judge a centimeter in a render.

- **Needed, in order of worth:** numbers against the sheet (a silhouette's distance by height, a region's color); a base that
  starts plausible and is steered by measures; placement relative to the body (a region, a landmark, a distance out) in place
  of free coordinates; copies along a path or an edge; thickness, rim and bevel as a part's own fields; cloth that settles
  without being asked.
- **Not needed:** brushes on a dense mesh (a `move` is already a grab by numbers, and no agent aims one well), vertex and
  edge editing, loop cuts, a lattice (measures do it), hand unwrapping, weight painting, retopology, a modifier stack.
- **Automatic, never a tool:** smoothing, the density of a mesh, weights, UVs.

## The kernel

**Keep the field and the shapes; add generators that know the body. No mesh editor, no modeling language.**

- **Not A (a half-edge mesh with operations and a stack).** It is the largest build and rebuilds the tools a person uses. An
  agent driving it still types coordinates. An offset, a boolean and a bevel are hard on a mesh and nearly free on a field:
  a shell is the body's field at a distance, a carve is a carve, an edge rounds by the blend it is clipped with.
- **B, on the field.** A base body and head are fields made from measures (`FigureBase`: strokes written by code that knows
  where a ribcage goes, as `head_sdf` knows a cheekbone). Costume is shells of that field. Everything stays one kernel, in
  one unit, built on a worker and kept by `Props.held`. A base mesh taken from outside would need its license, its topology
  and a mesh offset; the field base needs none.
- **C only as far as the data rules already go.** A designer never writes a program. Where a form's number changes along it
  (a gown's radius by height, its folds round it), the field takes the one value notation, `{"formula": ...}` over the names
  its row lists (`t` along, `a` around), compiled by `Formula`. Karma's `fold` is such a formula. Loops and repeats are
  `copies`; anything richer is a new shape in code.
- **What is new and free** stays the sculpt, with its lifts, and every Props shape. A new class of body (a dragon) is a new
  base in code beside its joints; until it has one it is sculpted as now.

## Measuring against the sheets

`compare`, a designer's tool and a function a test can call (`FigureCompare`, pure, on a worker):

1. **The sheet is cut once into its views**: figures on white are columns of ink with gaps between them; each view's mask is
   what is not paper. Which way each faces is the turnaround's order (front, three-quarter, side, three-quarter back, back),
   kept with the sheet so the author can correct it.
2. **The figure is drawn as a mask** square-on from the same side, dressed as the sheet is, scaled so crown and soles meet.
3. **Numbers by height.** In bands from the soles up, each view's left and right edge against the sheet's, in centimeters of
   this figure: "front, 138 to 146 cm: 4 cm narrower on its left, 5 on its right" reads as a pauldron too small. Bands are
   named by the joint beside them. The five worst are said; the rest on request.
4. **One score a view** (the masks' overlap), and the last score, so a turn sees whether a change helped.
5. **Color by region.** The sheet's middle color in each band against the render's, as hex: a skirt drawn white is said in
   one call.
6. **A picture**: the sheet's outline laid over the render, and beside it the sheet's own crop at the render's framing.
   `reference` takes a view and a joint the same way, so a face is seen at the sheet's own pixels beside the figure's.

Limits it states itself: a painted sheet is not a true projection and its views disagree by a little, so front and side lead
and a band within a tolerance is right; a pose differs (arms out); a bare body is judged by proportion (heads tall, shoulder
to head, leg share, read off the front mask as `FigureFit.measured` reads them), never by a dressed silhouette.

**Churn stops by rule in the tool's words:** a render says the score and the last one; three in a row that move nothing end the
stage with a `report` of what could not be reached, which is the author's and the next session's evidence.

## The 80/20 bet, sized

Lines are estimates of typed GDScript, unverified until built.

| What Blender gives | Here | Lines | Risk |
|---|---|---|---|
| Subdivision surfaces | Not built: a field is cut as fine as a piece asks (`fine`), its points slid onto the field | 100 | Low |
| Solidify, shrinkwrap | `shell`: the body's field at a distance, clipped to a region, with thickness | 350 | Middling: a smooth union bends distance, so it steps along the gradient |
| Bevel | A clip's blend; a rim as a tube along a shell's edge | 100 | Low |
| Booleans | The sculpt's carve; a shell's clips | 50 | Low |
| Array on a curve | `copies` `along` a path or a shell's edge | 150 | Low |
| Cloth | Sheets by links as `Particles` holds them: pinned to the skinned shape, kept out of the body's field, settled at build and baked with a take on a worker | 700 | The most: speed (about 10 to 30 s a take at 1,500 points, estimated), layers |
| Hair | Guides filled into locks of ribbons, as `FurStrands` lays fur | 300 | Middling: the look |
| Automatic weights | Each generated stroke names its bone; nearness smoothed over the surface | 150 | Low |
| UV unwrap | None: a generated part carries its own (around, along); materials read rest space | 50 | Low |
| Vertex and texture paint | Paint by landmark, per vertex; later a sheet's view laid on from its side once `compare` has registered it | 200, 300 | Middling |
| Freestyle lines | Crease and edge ink in the figure's shader | 150 | Middling |
| (none: MakeHuman is an add-on) | `FigureBase`: body and head from measures | 900 | The most work; judged by eye |
| (none) | `FigureCompare` | 400 | Low |

About 4,000 lines against a program of millions: the bet holds, because the work wants a narrow slice and the field makes
the hard parts of that slice easy.

**Where Blender's maturity is not matched, plainly:** cloth on cloth and cloth on itself (layers here keep out of the layer
beneath by its field and their order, which may show in an extreme pose); free editing of any mesh; sculpting by hand;
unwrap and bake. None is on the path above. **No piece is better done by a headless Blender**: every one Karma used is in
the table at a few hundred lines, and a second kernel in another process would put shells, weights and the look in two
places.

## Next

Each step ends with the app working and the designer able to use what it added in its next turn.

- [x] **1. Compare.** `Turnaround` (`src/render/`, `data/turnaround.json`) reads any sheet and measures any render against it;
  `FigureCompare` renders a figure from each view's side and names bands by joint and side; the `compare` tool, `reference` by
  view and joint, and the designer's words to "read the numbers, then look". A side view's side is the one its feet point, one
  side for the whole sheet. Units: `turnaround_unit`, `figure_compare_unit`; looking: `tests/world/figure_compare_probe.gd`.
  Left: the view order kept with the sheet for the author to correct (the designer passes `views` today), and the sheet's crop
  beside the overlay (`reference` gives it).
- [x] **2. A turn is one stage.** The stages are data (`data/figures/stages.json`: body, head, hair, costume, look, a `gate`
  where `compare` judges one); the designer enters each with the `stage` tool, which says that stage's words (designer.yaml
  `stages`), so the system prompt stays fixed and the session resumes (8 k characters with tools, 52 k before: the props'
  language is the costume stage's alone). An ask with several parts, and Generate, go through the stages in order; a stage's
  compares count apart for the churn rule. Unit: `figure_stages_unit`.
- [x] **3. The sculpt's lifts.** A ball's `turn` (degrees, mirrored with it); a part's or a piece's `fine` (the cell asked, to
  `Props.SCULPT_FINE_MOST` 320 across); every meshed point slid onto the field (one step along the grid's slope by one sample
  of the field: a build 8% longer). Props' own, so a prop's sculpt has them too. Unit: `sculpt_lifts_unit`.
- [x] **4. The head from measures.** A form (`FigureForm`, `src/stage/`, `data/figures/forms/`) is a piece's strokes, binds,
  tints, marks and face shapes written in formulas over its typed measures (each a range, a default and a `roll`), the joints
  and what it derives. `head.json` is Karma's head on the eye joint with the plain head's face laid on its landmarks, 16
  measures. A piece says `"form": "head"` with `measures` and a `seed` (an unset measure drawn inside its roll) and no
  strokes until the designer takes it over; the build, `FigureFit` (a fitted head's lengths scale) and the wear's girths read it
  expanded. The head stage lists the measures (`stages.json`'s `form`); `measure` says what each piece drew. The sculpt's band
  now widens by the blends near a block and reckons a stroke's reach at twice its blend, or a blended surface came out with
  holes. Unit: `figure_form_unit`. Left: `measure` against the sheet's own face (a face is 40 px on a sheet; `reference`
  with `joint` "head" is how it is judged today).
- [x] **5. The body from measures.** The plain body's pieces are forms (`torso`, `neck`, `arms`, `hand`, `legs`, `feet`): each
  point anchored on a chain of joints (where along it, and its offset off it), its widths, depths and thicknesses named
  measures - so the strokes follow the joints wherever a build sets them, and at their defaults give back the old strokes
  (within 0.002 cm). A build sets a form piece's first measures (`FigureFit`, by how the piece fits); a piece's `fit`,
  `bones`, `mirror` and `side` come from its form (`FigureForm.field`). The body stage lists every body form's measures; a
  name of a form's own hiding a joint's is a fault. Unit: `figure_form_unit`. Left: the plain head stays its own strokes
  until the author has judged the form head (then `plain.json`'s head says `"form": "head"`); the body forms are the plain
  body's few masses, and finer anatomy (the collarbones, the knee's cap) is more strokes in the same forms.
- [x] **6. Shells and copies along.** A sculpt's `shell` (Props): its strokes' surface pushed out by `ease` and made a skin
  `thickness` thick, cut by planes, its cut edges rounded by `rim` - a vase's wall as well as a coat. A worn thing's `shell`
  part (`FigureWear.shelled`) is that sculpt over the plain body's pieces it names (`over`), cut at joints along their bones
  (`at`, `past`, `keep`, `tilt`; a cut on one side made on both), fitted to each body with the rest of the thing. Every
  skinned wear, fitted, is then kept off the body's own field (`Props.kept_out`, `FigureWear.KEPT_OFF`): where a body is
  fuller than its girths say, the thing is pushed out over it, not sunk. `copies` `along` a path of points, each turned to
  look along it. Juno's surcoat, pauldrons and cuisses as shells: `dist/scratch/compare/juno_both.png`. Unit:
  `sculpt_shell_unit`. Left: a skirt is the hang's (step 7) - a shell over both legs is two tubes; worn things are kept off
  the body, not off each other (an outer layer is kept off by its own ease).
- [x] **7. Cloth that hangs.** A shell with a `top` hangs below it (Props; a worn shell's `hang` joint and `hang_past`): a
  point below is as far from the cloth as the nearest of its strokes straight above, looked at on fixed heights
  (`HANG_STEP`, `HANG_LOOKS`) met softly (`HANG_SOFT`), widening by `flare` - one cloth over both legs, a cloth over a
  table. A skin is never under `SHELL_CELLS` cells thick (the cell made fine enough for it within the sculpt's cap, the skin
  thickened past it), or surface nets tear its faces through each other. Worn in the skirt slot it moves by the drape
  shader's push over the legs. Juno's hung skirt: `dist/scratch/compare/juno_plainmat.png`. Unit: `sculpt_shell_unit`.
  Left: cloth baked with each take (spring chains under the hem, settled per take on a worker) - the shader's push is all
  the motion today; a hung skirt builds in about 20 s, once per body.
- [x] **8. Hair from guides.** Hair is a shell in the `hair` slot (skinned to the head, neck and chest): over "head", hung
  from the crown down to a cut at its length, the face left open by a cut `facing` "front", its locks a shell's `folds`
  (Props: its ease rippled round its upright middle, `count`, `depth`, `sharp` - a skirt's pleats as well). Juno's hair so:
  `dist/scratch/compare/juno_hair.png`. Unit: `sculpt_shell_unit`. Left: locks that part and fall apart (strands on guide
  curves, as `FurStrands` lays fur); worn things kept off each other (her hair passes through her pauldrons); a hung shell
  over the head builds in about 40 s, once per body.
- [x] **9. The look.** Paint by landmark: a tint's, a mark's or a bind's `at` may be `{"joint", "off"}`, laid on that
  joint's place on each figure (`FigureForm`, `LAID`), so paint follows the body through builds and measures (unit:
  `figure_form_unit`). Ink at creases: each point's concavity (`FigureBuild.creases`, UV2.y) inks the cel shader's
  `crease` inside the outline in the piece's own dark - a look's setting (`looks.json`: clean 0.8, woodcut 0.9, soft 0.5;
  `dist/scratch/compare/crease_both.png`; unit: `stroke_bones_unit`). Left: materials for mail, weave and stitching on a
  shell's own UVs (a shell has none: its textures are the props' triplanar ones); creases on worn things (their surfaces
  take the cel shader without the concavity).
- [x] **10. Weights from what made each surface.** A stroke may name its `bone` (`FigureBuild.stroke_bones`): a point made
  mostly by it follows that bone (its mirror on a mirrored piece's right), its share falling away where another stroke is
  as near, over the piece's `blend`; other points keep their weights by distance. The body forms name the deltoid's
  (`upper_arm_l`), the heel's and arch's (`foot_l`) and the toes' (`toes_l`). Unit: `stroke_bones_unit`. Left: the head
  form's strokes name none (the jaw's binds already move the mouth and chin).

## For the author to judge

- **The form head's faces** (`dist/scratch/compare/faces_form.png`, three seeds in `seeds_all.png`): Karma's head with the
  plain face on it. If it is the head figures start from, `plain.json`'s head says `"form": "head"`. Bodies from three
  seeds: `dist/scratch/compare/bodies.png`.

- **The tints and eyes of kept figures are darker now**, as their hexes say: they were tuned by eye under the paler
  drawing. Juno's and the plain face's want a look; so do a cartoon's places, whose props now take their true colors.
- **The designer's effort.** A figure stage is a long build. Recommended: a figure job runs at high effort whatever the
  note's Designer is set to for chat. The Agents card is the author's.
- **The field base or a base mesh.** Recommended: the field, for one kernel. A mesh from outside (MakeHuman's is said to be
  CC0; not verified) starts nearer a person and costs a mesh offset, its own weights and a dependency of data.
- **Formulas in a shape's numbers** (the kernel, C): the one value notation reaching into Props. Recommended: yes, for
  `loft` and `shell` only, once step 6 shows a form that needs it.
- **Cloth's wait.** A take with cloth bakes for some seconds more on a worker. Play never waits on it: the shader's push
  shows until the bake lands. Whether that swap is acceptable to watch is the author's.
- **A sheet laid onto the model** (paint, later): it uses the author's sheets as paint. Only with their say.
- **Sculpt and part caps for figures** (`MAX_STROKES` 48, `MAX_PARTS` 48): a generated base and a shell with rivets are
  counted as what they cost in triangles. Recommended: yes.
- **Blender.** Not proposed.
