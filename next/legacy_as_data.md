# Legacy scenes as data

**Status.** Group A is data, all 14 of its scenes; of Group B, orbits and voxel_blocks are; Groups C, D, F and G stay code,
since a port of any of them adds lines (below). A declared scene is its declaration alone, `data/scenes/<pick key>.json`, with
no script: the roster names it by that path, `SceneRoster.make` builds it as a plain `GhostScene` playing it through `ScenePlay`
(`src/scene/scene_play.gd`), and its `choice` and `number` read the declaration's fields; `ShowValue`
(`src/motion/show_value.gd`) is the one property model a frame reads. Each of Group A's 14 draws what its coded form drew:
against that code over 80 seeds, both behaviors, told and untold, built and after 45 frames, every layer's settings and state
are the same and every row of every table is reached (a declaration with one draw moved differs on every seed), and 78 frames
at 320x180 are byte-identical. `scene_fields_check` holds a declared scene's settings as a coded one's, and docs/scenes.md
shows its settings and layers from the declaration. Lines: the 14 scene files gone (-1,243), `GhostScene` about +110, the
player and the property model +580, the declarations 845 lines of JSON.

vapors sets a layer's member every frame: a layer step's `live`, each member a `ShowValue` the player reads and sets before the
layers move, and the music's key as a signal (`key`: the tonal center eased as a vector from none, its hue and strength read
back, so a change of key sweeps through the middle and never turns half the wheel at once). Against its coded form
(`declared_match_probe`), over 80 seeds, both behaviors, told and untold, after 45 frames every layer's settings and state are
the same (320 of 320) and the next frame is the same to the byte (320 of 320); 8 runs of 78 frames at 320x180 are byte-identical
(624 of 624); every character is reached; one draw moved, or the key eased 1% slower, differs on every seed, in state and in
pixels. Lines: the scene gone (-167), the declaration 80 lines of JSON, the player +12, the property model +16: 59 fewer.

Group B plays on the elements layer (`Layer.Elements` in `src/scene/layer.gd`): a layout (`center`, or an `iso` grid laid
`linear` or `radial`), a shape (a `harmonograph` curve from its terms, or an iso `cube` stack), each element's level a band at
its place gated by an `Activation` and followed, and its phase, swell, reach and brightness `ShowValue`s. The grammar has lists
(`repeat` with `each`, `index`, `item`), a layer named by `as` and told more by a `tell`, a moving value where a layer's row
`moves`, and `view: false`; `ShowValue` has a `mix` of values, and `tonal` and `mod` (a channel) as signals. orbits and
voxel_blocks each draw what their coded form drew (`tests/legacy/scenes/declared_match_probe.gd` against the script from git):
over 80 seeds, both behaviors, told and untold (320 builds), after 45 frames every other layer, the elements' state and the
params are the same and the next frame is the same to the byte; 8 runs of 78 frames at 320x180 are byte-identical (624 of
624); every table row is reached; one draw moved, or every moving value nudged 1%, differs on every seed, in state and in
pixels. Lines: the two scenes gone (-340), the layer +340, the player +124, the property model +45, the declarations 165
lines of JSON.

The other seven stay code: each needs more than a value per element.
- spectrum_ring: a 3D `EyeBody` core and a `Lighting` glow shared with the bars; an activation read by the mirrored band.
- harmonic_lattice: a wave traveling over the cells, the bass pushing its phase, times the energy; a hue map of sine terms, a
  chroma hue per column.
- cityscape: windows lit per cluster by a hashed band, show time and the beat - elements within elements, each reading the audio.
- fog_lights: a swirl a beat's rising edge kicks by the energy, decaying to a baseline, turning the lamps and the fog at
  different rates; each lamp's drift on a `mod` channel of its index, its brightness its band mixed with energy and beat.
- strata: each sheet's edge samples the spectrum across its columns, its value `(0.3 + loud) * (0.4 + depth)`, a parallax
  phase times its depth.
- gaussian_landscape: bumps summed into a heightfield drawn as ridgelines over a scrolling fog line - a terrain renderer.
- bloom: a sway of `sin(morph + index)` per ring, a breath of the morph, lobes sharpened by a `Nonlinear.flare` of the energy.

## The survey

44 scenes extend `GhostScene` (12,922 lines). Seven groups, by how alike they are. "Moved by" is what changes a frame.

**A. Layer compositions** (14 scenes, 1,280 lines; all declared). A seeded composition of [Layer](../docs/layers.md)s: a `Scheme` mood, a
regime table's row (a choice or a plain pick), rolls and fields, then `add_layer` in order. A frame is `tick`, `drift_view`,
`update_layers`; the motion is the layers' own (energy, beat, bands, their clocks).

| Scene | Lines | Layers |
|---|---|---|
| motes | 63 | bed, fog, dust |
| fireflies | 64 | bed, fog, dust, fireflies |
| fog_bank | 67 | bed, fog x1-4 |
| fog_volume | 67 | bed, stars, volumetric, fog |
| bubbles | 75 | bed, surface, kelp, dust, bubbles |
| aurora | 76 | bed, stars, aurora x1-2 |
| fire | 76 | bed, fire, fog |
| underwater | 80 | bed, surface, rays, kelp, bubbles, dust |
| clouds | 85 | bed, stars, volumetric, fog |
| starfield | 105 | bed, fog, cosmos, volumetric, stars, planet, flare |
| petals | 113 | bed, dust, petals x1-2, veil |
| rainfall | 115 | bed, fog, rain, veil, flare |
| snowfall | 127 | bed, volumetric, snow, veil |
| vapors | 167 | bed, stars, vapor, dust; the music's key eased into the vapor each frame (`live`) |

**B. Elements mapped from the spectrum** (9 scenes, 1,537 lines; orbits and voxel_blocks declared). N seeded elements laid out (a ring, a grid, rows, a stack,
concentric), each element's height, scale, hue, spin or brightness a function of a band by its index, energy, beat and show
time, drawn as a simple shape.

| Scene | Lines | Draws | Moved by | Builds on |
|---|---|---|---|---|
| spectrum_ring | 199 | bars round a ring | each band, energy, beat, a seeded spin | EyeBody, Activation, Lighting |
| harmonic_lattice | 179 | a grid of cells | band by column, a bass-pushed wave, chroma hue | Activation, Lighting, wobble |
| voxel_blocks | 169 | iso cube stacks | band per column | Activation |
| cityscape | 170 | rows of rectangles, windows | band per building, beat | rain, snow, stars layers |
| fog_lights | 154 | glowing orbs under fog blobs | a slice of the spectrum each, energy | ModBank |
| strata | 169 | stacked waveform sheets | bands plus a traveling sine, parallax | TriBatch, ModBank |
| gaussian_landscape | 173 | ridgelines of gaussian bumps | band per bump, a scrolling fog line | snow, stars layers |
| bloom | 153 | superformula rosettes | beat, energy, treble through a curve | Nonlinear |
| orbits | 171 | harmonograph curves | bass and mid per axis, chroma hue | - |

**C. Particles with their own motion** (2 scenes, 251 lines): embers (144: sparks on a `ParticleSystem`, wind, a spring home, a
twinkle phase, a beat lighting a subset) and snowflakes (107: crystal plates tumbling per band on a `FlowField`).

**D. Growth on `Filament`** (3 scenes, 980 lines): filaments (424: lightning, neural, thread lives on a curl-noise field),
rooted_growth (385: roots grow, hold, retire and regrow on staggered cycles, the beat surging the front), furry (171: tufts
leaned toward light spots and away from dark ones).

**E. The-point bodies on a timeline** (3 scenes, 417 lines): prism (58), prism_split (144: tension on energy until the bond snaps),
two_prisms (215: six phases over `phase_span`, morph in and out). Their 3D kin (eye, two_eyes, eye_prism, prism_swarm) extend
`Scene3D` and are not in this survey.

**F. Mechanisms and fixed structures** (4 scenes, 1,564 lines): clockwork (580: meshing gear trains, an escapement on the beat),
projection (235: a tumbling point cloud binned to a density map), rocks (268: `Mesh3D` stones, a oneshot crumble), wallpaper
(481: a motif under a symmetry group, not in the rotation).

**G. Simulations and programs** (9 scenes, 6,893 lines): chladni (645, plate and grains), cloth (1,071), contour_map (1,227),
falling_sand (522), murmuration (816, boids), tidepool (988, a wave field), metropolis (282), glyphs (838, a script written
stroke by stroke), fractal_zoom (504, a shader). Each runs a state of its own, mostly on a worker.

## The declaration

A declaration is a row (`label`, `blurb`) with `framing`, `fields` (what an entry may tell it: a number with a type and a range,
or a choice among a table), `tables` (each `{blurb, rows}`), `steps` in order, `view` (the camera's drift) and `params`. A step
is a `let` (a value with a name) or a `layer` (a key, its `set`, and `when`, `chance`, `repeat`, `live`). From `motes.json`:

```json
{"let": "air", "pick": "airs"},
{"layer": "dust", "set": {
	"hue": {"vary": 0.6},
	"count": {"roll": {"of": "air.count"}, "type": "count"},
	"shaft_x": {"field": "beam"}}}
```

Every draw happens where it is written, in the order written, so a scene ported this way keeps its seed's show. An unknown name
(a layer, a layer's setting, a let, a table, a field, a mood, a signal) is an error that names it. The grammar is the header of
`src/scene/scene_play.gd`.

## One property model

A property's value has one of four sources, and the player reads it by one call, `ShowValue.at(now)`, whatever the source:

- **A constant** - and what a build works out once, which becomes one: a seeded `roll` (whole by its type), a `field` an entry
  may tell, a `pick` of a table's row, a `chance`, a `scheme` and its `vary` and `hue_at`, `of` a let, `if`.
- **A signal** - an audio feature, one band, or show time, through a mapping (`times`, `over`, `plus`, `wrap`, `min`, `max`);
  `smooth` eases it, `sum` makes it a phase. A loop is a signal: show time with a `period`. The music's key (`key`) is a hue and
  a strength, eased as a vector and read unmapped.
- **A Channel of keys** - authored, holds and jumps as written (`src/motion/channel.gd`, untouched). Told to `repeat`, the value
  reads the channel at show time taken round; the keys know nothing of loops.

The legacy scenes are continuous, looping, signal-driven motion; the cartoon is keys, holds and poses timed to dialogue. Both are
the same property with a different source, so the cartoon can later play through the same player.

What each group needs:

| Group | Sources |
|---|---|
| A | constants and build draws only (the layers move themselves); vapors one signal into a layer's member each frame (`live`) |
| B | signals per element (a band by the element's index, energy, beat eased, a phase summed, the scene's organic `mod`) |
| C | signals, and motion integrated by a particle primitive |
| D | build draws, a beat signal, and each root's grow, hold and retire as a Channel told to repeat |
| E | Channels on the scene's span: phases, holds and a snap - the cartoon's model, battle-tested here |
| F, G | build draws and signals into a primitive's settings; the algorithm stays code |

## What the player covers, and what each group needs

| Group | The player | New primitive | Lines removed (est.) |
|---|---|---|---|
| A | 14 of 14 declared | vapors: a layer step's `live` members, and the music's key as a signal | 1,243 |
| B | 2 of 9 declared: orbits, voxel_blocks | the elements layer (`center` and `iso` layouts, a harmonograph and an iso cube); a `mix`, `tonal` and `mod` as signals. The other seven need more (Status) | 340 so far |
| C | no: stays code | a particles layer on `ParticleSystem` and `FlowField` | none: a port adds lines |
| D | no: stays code | a filament layer (`Filament` moves down from `legacy/geometry`) | none: a port adds lines |
| E | no | keys on the scene's span, a key that fires once, morph rows | ~270 |
| F | no: stays code | none: they keep their algorithm and lose their tables and glue | none: a port adds lines |
| G | no: stays code | none, as F | none: a port adds lines |

## Why C, D, F and G stay code

Each of these scenes is its algorithm: its build draws are made inside it (a spark's home by its form, a tuft grown by
`Filament.grow` from the seed, a gear train laid out as it goes) and its frame is code that no mapping says. A port keeps the
same show only by moving the algorithm whole into a layer, and what it can drop is the scene's glue - its `extends`, `tick`,
`drift_view`, `update_layers`, `queue_redraw`, `begin_draw`, `render_kind` and `framing` lines, 6 to 11 a scene; its fields
and tables move to JSON line for line and its doc header to the layer's banner. What it adds, in its cheapest form: the layer's
own (its banner, class, `FIELDS` and `_init`, about 8 lines), the declaration's own (its label, blurb, framing, view, the step
and its params, about 10), and about 4 lines for each setting an entry may tell and each mood drawn before the algorithm (a
`FIELDS` row, a read, the line handing it on: a layer cannot call the scene's `choice` and `number`). More beside: a layer
sees `half` and `u`, never the scene's `mod`, `wobble`, `_life`, `size` or `view`, so a scene reading them hands each on too;
and a layer's making draws once from the scene's seed (`Layer.Base`), where none of these scenes draws, so the same show
needs `Layer.Base` to skip that draw for it.

| Scene | Group | Lines | Glue dropped | Settings and moods handed | A port adds at least | Net |
|---|---|---|---|---|---|---|
| embers | C | 144 | 7 | 7 | 46 | +39 |
| snowflakes | C | 107 | 10 | 1 | 22 | +12 |
| filaments | D | 424 | 6 | 3 | 30 | +24 |
| rooted_growth | D | 385 | 8 | 3 | 30 | +22 |
| furry | D | 171 | 9 | 1 | 22 | +13 |
| clockwork | F | 580 | 7 | 7 | 46 | +39 |
| projection | F | 235 | 8 | 8 | 50 | +42 |
| rocks | F | 268 | 7 | 2 | 26 | +19 |
| wallpaper | F | 481 | 8 | 7 | 46 | +38 |
| chladni | G | 645 | 10 | 8 | 50 | +40 |
| cloth | G | 1,071 | 11 | 7 | 46 | +35 |
| contour_map | G | 1,227 | 11 | 7 | 46 | +35 |
| falling_sand | G | 522 | 10 | 8 | 50 | +40 |
| murmuration | G | 816 | 10 | 6 | 42 | +32 |
| tidepool | G | 988 | 11 | 6 | 42 | +31 |
| metropolis | G | 282 | 7 | 2 | 26 | +19 |
| glyphs | G | 838 | 11 | 7 | 46 | +35 |
| fractal_zoom | G | 504 | 8 | 8 | 50 | +42 |

Across the 18 the glue is 159 lines, the most any port could remove; ported each costs 12 to 42 more than it removes. No common layer
would hold more: Group D's three share only `Filament.grow` and `draw_growing` (already a primitive), Group C's two nothing;
their colors, cycles, launches and looks are each their own.

## The 3D scenes

14 scenes extend `Scene3D` (5,434 lines): a `Lens3D` camera over meshes projected and depth-sorted on the 2D path. Five groups.

| Group | Scenes (lines) | Moved by | What data could hold |
|---|---|---|---|
| The-point bodies | eye (99), two_eyes (177), eye_prism (222), prism_swarm (264) | `EyeBody` and `PrismBody` on phases, morphs between scenes | a cast and a track of verbs, as `stage` plays them: Group E's move, on the same keys |
| The data stage | stage (312) | the storyboard entry's `cast:`, `track:` and `camera:` | already a player of data; the one the-point bodies would move onto |
| Worlds on terrain | terrain (154), terrain_city (436), spires (450), canopy (1,126) | a `Field` recipe for the land; a swarm-grown city, lofted spires, trees grown by `Branch3D` | the land's six recipes as rows; what stands on it is an algorithm each |
| The spectrum in 3D | planes (243), wire_solid (132), neural_field (745) | bands per plane, a solid's turn and glow, an activation network | planes as Group B's elements under a `Lens3D`, wire_solid as a solid, lens and scheme; neural_field's routing is an algorithm |
| A ride and a fracture | tunnel_run (698), shatter_glass (376) | a track integrated from seeded curvatures; `Geo.fracture` shards on the beat | nothing a mapping says: code |

The-point bodies go with Group E onto the cartoon's keys. Planes and wire_solid wait on Group B's elements layer taking a 3D lens.
Terrain's recipes as rows would trade about as many lines of JSON as they remove, so they earn a row only once an agent writes
worlds. The rest stay code, as Groups C, D, F and G do.

## Next

1. Group E with the cartoon: the first keys both read.
2. The rest of Group B, where a scene's need is a primitive worth having (Status says what each needs).
3. Groups C, D, F and G stay code until a primitive two of them would play byte for byte appears.

## For the author

- Whether the value grammar stays small enough to read (`of`, `roll`, `field`, `pick`, `chance`, `scheme`, `vary`, `hue_at`, `if`,
  `is` and the mapping) or reads as a language ("data is never a programming language").
- A `when` holds on any number but zero, so underwater's dust comes with any silt (its code asked for more than 0.01; its table
  has none between).
- Whether a port keeps the coded scene's exact draws, as now, or may re-roll once for a cleaner order.
- A session's first declared scene builds about 40 ms slower (the player compiled, the declaration read), on a cut.
- Groups B (the seven left), C, D, F and G stay code (a port adds lines). Whether any is made again as a new show (not byte
  for byte, so the same seed plays another) or retired; wallpaper (481 lines) is not in the rotation.
