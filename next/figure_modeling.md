# Modeling for agents: figures, props and places worth their tokens

**Status.** Designed, not built. The designer's eyes are repaired and stand as below; everything under "Next" is to do.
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

- [ ] **1. Compare.** `FigureCompare` and the `compare` tool; `reference` by view and joint; the designer's words changed
  from "judge the pictures" to "read the numbers, then look". Unit: a figure against its own render scores whole; CONTROL: its
  shoulders widened 4 cm are named in the shoulder band. Used at once on today's figures; every later step is judged with it.
- [ ] **2. A turn is one stage.** The designer's prompt by what is asked: body, head, hair, costume, look. The props' language
  (most of 61 KB) is read only by a costume turn. An ask with several parts runs as several stages in order, each to its
  gate. Generate on a Pipeline row runs them all.
- [ ] **3. The sculpt's lifts.** A ball's `turn`; a piece's `fine` (the cell it asks, past today's 144 across for a head);
  points slid onto the field. These are Props', so a prop's sculpt gains them.
- [ ] **4. The head from measures.** Karma's head as the first form, its numbers named and typed (`data/types.json`), the
  spec holding `measures` in place of strokes until the designer takes a piece over. Lids close on the ball. `measure` says
  each against the sheet's face. Judged by the author on three faces before the body follows.
- [ ] **5. The body from measures**, the same way, replacing `plain.json`'s points as where every figure starts; hands and
  feet with it. `FigureFit`'s build sets the first measures.
- [ ] **6. Shells and copies along.** `shell` as a Props shape (a region by landmarks, ease, thickness, hem, rim) and
  `copies` `along`. Juno's surcoat, pauldrons and cuisses made again as shells are the test of it.
- [ ] **7. Cloth that hangs.** A shell marked to hang is settled at build and baked with each take; the shader's push stays
  for what is not baked.
- [ ] **8. Hair from guides.**
- [ ] **9. The look.** Paint by landmark; materials for mail, weave and stitching on a shell's own UVs; ink at creases and
  edges inside the silhouette.
- [ ] **10. Weights from what made each surface.**

## For the author to judge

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
