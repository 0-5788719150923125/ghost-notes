extends RefCounted
class_name MaskSession

## MaskSession - the data model for one mask-mode editing session: one imported clip (video + its extracted audio, see
## masks/README) with a timeline of markers, the points where the mask changes.
##
## A marker is a fixed-schema scalar vector (see VECTOR_FIELDS), so a session's marker list is a small matrix. Every
## marker is one layer, carrying one channel (one target color, effect, strength and pattern placement) plus its own
## transition envelope. Layers stack chronologically: a later marker adds to the earlier ones without disturbing them.
##
## The envelope's kind (see MARKER_KINDS) is which side of the anchor its transition occupies:
##   RAMP  - eases in over the `duration` seconds before the anchor, complete exactly at the marker's time.
##   DAMP  - begins at the anchor and accumulates over the `duration` seconds after it.
## A zero-length marker of either kind is an instant cut.
##
## Once in, a layer holds until one of three things ends it:
##   1. The raw checkpoint (the rebase). A full-raw marker (view_mode 2) is a canvas reset: once its transition to raw
##      has completed (at its anchor for a ramp, anchor+duration for a damp, never mid-fade), no earlier marker's layer
##      exists beyond it. The reset is pop-free because nothing is on screen, so history never crosses a raw boundary.
##   2. "restore" - draws nothing. It targets a color like a keying marker (own picker, own threshold for how wide
##      around the color it reaches, own envelope, intensity = how completely it restores) and fades out every earlier
##      layer on that color over its window.
##   3. "clear" - restore for all colors at once.
##
## Otherwise layering is additive: a later marker keying a second color stacks with the earlier work.
##
## The transition contract: every visual quantity leaving resolve() is transition-safe in one of three shapes, and
## nothing may drive a visual straight off a discrete snap:
##   1. CONTINUOUS - global keying scalars (threshold, feather, sat_floor), lerped across transition windows
##      (GLOBAL_CONTINUOUS).
##   2. PRESENCE   - which screen layers are up (view_mode): the discrete value is kept for storage and labeling, the
##      visuals consume the derived AMOUNT_FIELDS, which lerp.
##   3. LAYER      - everything a marker's channel carries (color, effect, strength, placement, coverage, contrast,
##      resonance), baked into the layer, whose envelope does the transitioning. An identity change is two layers with
##      complementary envelopes, a dissolve.
##
## The frame reads typed copies of the markers and tracks (packed rows, see resolve and [member version]): EVERY EDIT
## TELLS THE SESSION, through its own setters or changed(); a marker or track edited in place without it leaves the frame
## drawing what was there before (tests/masking/mask_frame_check.gd).

## The vector schema. Order is the contract (to_vector()/from_vector() index into it): append, never reorder or
## remove. The *_b fields are legacy from the two-channel era: stored, not consumed (a layer reads the *_a channel).
const VECTOR_FIELDS := [
	"time",             # seconds into the clip
	"kind",             # 0=ramp (eases in before the anchor) / 1=damp (accumulates after)
	"hue_a",            # THE layer's target hue, 0..1
	"hue_b",            # umbra's ACCENT hue - the color of the ghost's eyes
	"threshold",        # key distance threshold, 0..1 (global)
	"feather",          # edge softness, 0..1 (global)
	"sat_floor",        # minimum saturation to key at all, 0..1 (global)
	"swap",             # legacy, unused
	"effect_a",         # THE layer's effect id, see MASK_EFFECTS
	"effect_b",         # legacy, unused
	"intensity_a",      # THE layer's strength, 0..1
	"intensity_b",      # legacy, unused
	"duration",         # seconds the ramp (before) or damp (after) envelope takes
	"view_mode",        # which rendering is shown/exported at this point - see VIEW_MODES
	"pip_track",        # which video fills the PiP inset: 0 = the main clip (default),
	                    #   k = imported track (k-1). The V button cycles through these.
	"fx_x",             # THE layer's pattern pan X (unit UV)
	"fx_y",             # pattern pan Y
	"fx_scale",         # pattern zoom (1 = nominal)
	"fx_density",       # pattern coverage 0..1 (how much of the region the wisps consume)
	"resonance",        # 0..1 - how strongly the pattern breathes with the audio envelope
	"fx_contrast",      # 0..1 - wisp edge hardness; exponential response, 0.5 = neutral
	"fx_speed",         # drift velocity multiplier for the volumetric fields (1 = nominal)
	"fx_lag",           # echo: how far back the lagged frame reaches, seconds
	"fx_smooth",        # echo: 0 = discrete stutter, 1 = wide temporal blend (EMA-like)
	"fx_stick",         # fur: 0 = free coat everywhere (default look), 1 = strands cling
	                    #   to natural anchors (key-color concentration, tracked centroid, luminance) - see the shader's fur
	                    #   branch
	"fx_tint",          # Morph: rotates the EFFECT'S OWN palette hue (0 = natural colors).
	                    #   Decoupled from hue_a: the picker says what to mask, this says what color the effect becomes.
	# The region: where this layer acts at all, in the frame's own 0..1 UV (the same on any clip shape). Real fields, not
	# spare ones borrowed per effect: it multiplies into every layer's on-screen weight (see the shader's apply_layer),
	# so any effect can be confined. Default is the whole frame. Space separates what a color key cannot (a yellow wall
	# from a gold coin at the subject's neck).
	"reg_x0",           # region left edge, 0..1 UV
	"reg_y0",           # region top edge
	"reg_x1",           # region right edge (x1 <= x0 is normalized on read)
	"reg_y1",           # region bottom edge
	"reg_soft",         # 0..1 - how gradually the region fades out at its border,
	                    #   as a fraction of the box's smaller side; a hard cut reads as a rectangular cut.
	# The key swatch's other two components: the key itself is a hue (hue_a), and these carry the rest of the pick so a
	# reopened session shows the swatch that was set. Not in LAYER_FIELDS: no shader reads them, and a field there
	# promises that something does. Defaults are the constants the swatch was rebuilt with.
	"key_sat",          # the key swatch's saturation - display only
	"key_val",          # ...and its value
]

## Global keying environment - lerped across transition windows (contract shape 1).
const GLOBAL_CONTINUOUS := ["threshold", "feather", "sat_floor"]
## What each marker's layer carries (contract shape 3), baked at the marker's own values; only the envelope varies over
## time. A field a layer reads must be listed here, or `layer.get("threshold", 0.24)` returns the default forever
## (threshold/feather/sat_floor are also resolved as global scalars, see resolve()). intensity_b is the clown's Drip
## curve, `swap` its Smudge, hue_b umbra's accent hue (the ghost's eyes).
const LAYER_FIELDS := ["hue_a", "effect_a", "intensity_a", "intensity_b", "swap", "fx_x", "fx_y",
	"fx_scale", "fx_density", "resonance", "fx_contrast", "fx_speed", "fx_lag",
	"fx_smooth", "fx_stick", "fx_tint",
	"threshold", "feather", "sat_floor", "hue_b",
	# The region travels with the layer: a continuation marker blending into its predecessor lerps the box corners.
	"reg_x0", "reg_y0", "reg_x1", "reg_y1", "reg_soft"]

const MARKER_KINDS := ["ramp", "damp"]

## A field's index in VECTOR_FIELDS, the column the typed copies keep it in (tests/masking/mask_frame_check.gd holds
## each to its name).
const F_TIME := 0
const F_KIND := 1
const F_HUE_A := 2
const F_HUE_B := 3
const F_THRESHOLD := 4
const F_FEATHER := 5
const F_SAT_FLOOR := 6
const F_SWAP := 7
const F_EFFECT_A := 8
const F_INTENSITY_A := 10
const F_INTENSITY_B := 11
const F_DURATION := 12
const F_VIEW_MODE := 13
const F_PIP_TRACK := 14
const F_FX_X := 15
const F_FX_Y := 16
const F_FX_SCALE := 17
const F_FX_DENSITY := 18
const F_RESONANCE := 19
const F_FX_CONTRAST := 20
const F_FX_SPEED := 21
const F_FX_LAG := 22
const F_FX_SMOOTH := 23
const F_FX_STICK := 24
const F_FX_TINT := 25
const F_REG_X0 := 26
const F_REG_Y0 := 27
const F_REG_X1 := 28
const F_REG_Y1 := 29
const F_REG_SOFT := 30
const FIELD_COUNT := 33

## The most simultaneous layers the shader renders (its uniform arrays are sized to this); the oldest are dropped.
const MAX_LAYERS := 6

## The per-layer effect registry. Ids are the contract: append, never reorder.
##
## Most effects are volumetric consuming fields (see shaders/mask_split.gdshader): the keyed footage is eaten to void
## where the drifting noise field forms a lick, rimmed with a glow in the layer's hue. Placement and coverage ride the
## fx_* fields; coverage 0 = untouched, 1 = devoured.
##
##   erase     hides the keyed region outright.
##   fire      rising domain-warped licks.
##   freeze    near-static crystalline veins.
##   smoke     soft billowing gauze.
##   restore   subtractive: draws nothing; fades out every earlier layer whose target hue lies within its own
##             `threshold` of its picked color, over its envelope, scaled by intensity. layers_at resolves it into
##             the other layers' envelopes, so the shader never sees it.
##   whisp     content-aware volumetric: its field is advected along the picture's luminance edges and placement
##             locks to the target color's mass centroid, EMA-tracked by the editor.
##   crystal   faceted glass drawn in place of the target color (voronoi facets refracting the footage). Projection
##             based like erase: no gates, no rings.
##   echo      temporal lag: the target region shows a muted, delayed echo, optionally cloned with accumulating
##             offsets into staircase "time-shapes".
##   clear     restore for every color. The shader never sees it.
##   snow      keyless: foreground vs background is decided per pixel from motion (the echo ring's two newest
##             captures) and color intensity. Contrast is Sensitivity; Pan X/Y are Wind X/Y; Gust (fx_smooth) adds
##             irregular swings.
##   fur       hair anchored on the keyed surface. Strand roots are the key color's own pixels (read by crystal's
##             aligned-fraction projection, fur_root_mass() in mask_split.gdshader); a pixel carries hair only if
##             marching upstream against the local current reaches root mass. One shared breathing current field
##             drives the swarm; the emissive is tinted by the key hue. Undulation (fx_smooth) sends waves down each
##             strand; Coil (fx_lag) spins the flow into eddies.
##   oracle    echo inverted: the region stays live and the world lags through the same kernel, so the region leads
##             the motion. Coverage adds premonitions stamped ahead along the pan; Contrast mutes the delayed world;
##             Lag is how far ahead the region leads.
##   serpent   thousands of wriggling snakes as a sparse volumetric mask. Keyless like snow; contrast is
##             luminance-inverse (bites hardest where bright). Domain-warped torus lanes host one snake each, with
##             per-lane hashes for length, speed, heading, girth, wriggle, banding and glow; a slow fbm cluster field,
##             stirred by motion, decides where the swarm lives. Fixed viridian-to-jade palette.
##   chimera   the imported track's video grafted into the main frame through a soft window riding u_anchor (keyed by
##             this marker's color, else the motion centroid). Per pixel, the side with more feature energy owns the
##             pixel. Needs an imported track (T); draws nothing without one.
##   arealight cinematic area lighting, keyless and additive-only: a rig of sources across the azimuth behind the
##             camera, each waxing on its own clock, lit along the same gradient probe whisp/freeze/crystal read.
##             One dial (Contrast, relabeled Envelope) grows the rig: a wide soft warm practical at 0, more sources
##             through a gel palette as the falloff sharpens, then point flares.
##   clown     white-face paint on a detected face. The editor fits a face model each capture tick
##             (MaskEditor._update_face_model); the shader draws in the eye-line frame (origin mid-eyes, rotated to
##             the eye axis, unit = eye distance). Coverage is Wear, Contrast is Smear, Velocity paces the smear's
##             breathing; per-element numbers come from hashes salted by the key hue. Bleed (fx_smooth) widens each
##             feature's reach; Settle (fx_lag) sets the decay of orphaned paint and the rise of new paint; Hollow
##             (fx_stick) opens a radial hole gated on brightness.
##   umbra     the subject's own silhouette thrown as a larger cast shadow beside them, read ahead of the playhead so
##             it turns its head first; never drawn on the subject. Shape comes from hosts/face/pose_track.py (a
##             MediaPipe pose pre-pass cached in user://pose_tracks: a person mask and a skeleton). The throw is a
##             similarity pinned by two point pairs (shoulder line to the ghost's anchor, eye line to its head).
##             Separation is the two skulls' half-widths added (Stand scales it), on whichever side has room. A bust,
##             not a body: the mass is a radial falloff about the eye line in the subject's own units, dissolving into
##             smoke below. Lead is a real look-ahead in seconds. Knobs: Stand, Lead, Lean, Narrow, Gaze, Wisp, Cling,
##             Depth; Coverage is Loom, Contrast is Roil, Velocity is the essence's climb, Resonance swells the loom
##             with the audio. The mass darkens rather than paints black, keeping the surface's hue and texture.
const MASK_EFFECTS := ["erase", "fire", "freeze", "smoke", "restore", "whisp", "crystal", "echo", "clear", "snow", "fur",
	"oracle", "serpent", "chimera", "arealight", "meta", "clown", "umbra", "repaint", "rain", "audio"]
const EFFECT_RESTORE := 4
const EFFECT_CRYSTAL := 6
const EFFECT_CLEAR := 8
const EFFECT_SNOW := 9
const EFFECT_FUR := 10
const EFFECT_ORACLE := 11
const EFFECT_SERPENT := 12
const EFFECT_CHIMERA := 13
const EFFECT_AREALIGHT := 14
## META: mirrors the editor workspace into the frame (the recorded product demo). Keyless, no pattern. The editor
## captures its previous frame into u_workspace only while a meta layer is live (a per-frame viewport readback); the
## layer mixes it in by its envelope. See mask_editor.gd _capture_workspace / _meta_amount_of.
const EFFECT_META := 15
const EFFECT_CLOWN := 16
const EFFECT_UMBRA := 17
## REPAINT: replace one color with another. Projection-based like erase and crystal (no keying gates, no pattern),
## but it substitutes a chosen chroma where erase subtracts (subtracting leaves gray). Its selection is an angular cone
## around the key: a replacement is all-or-nothing, and skin 28 degrees off a yellow wall must not take a share (see
## tests/masking/repaint_check.gd).
const EFFECT_REPAINT := 18
## RAIN: keyless weather in front of and behind the subject. Every drop is independent (lane, phase, speed and length
## hashed per drop); Depth sets where near rain gives way to a far sheet that falls behind the subject.
const EFFECT_RAIN := 19
## AUDIO: draws nothing; its product is sound, an EQ, compressor, delay and reverb chain on the mask bus scaled by the
## marker's envelope. See MaskAudioFx.apply.
const EFFECT_AUDIO := 20

## The control hierarchy: which panel option groups each effect consumes (the editor hides a slider that does nothing
## for the selected effect). Color and intensity are universal. Groups:
##   "keying"  - threshold/feather/colorfulness steer the volumetric mask
##   "reach"   - threshold reinterpreted: how wide around the color a restore acts
##   "pattern" - field placement/coverage/contrast/resonance
## Erase consumes no groups: it is projection-subtraction, gate-free. The trailing comment of a row is its note in
## docs/masking.md, in the shape `name (note)`.
const EFFECT_CONTROLS := {
	0: [],                        # erase
	1: ["keying", "pattern"],     # fire
	2: ["keying", "pattern"],     # freeze
	3: ["keying", "pattern"],     # smoke
	4: ["reach"],                 # restore
	5: ["keying", "pattern"],     # whisp
	6: ["pattern"],               # crystal (projection-based: no keying gates)
	7: ["pattern", "echo"],       # echo (pan=clone step, scale=step size, coverage=clones, contrast=mute)
	9: ["pattern", "snow"],       # snow (no keying group: it has no key color at all)
	8: [],                        # clear (intensity = how completely; color is meaningless)
	10: ["keying", "pattern", "fur"],  # fur (a keyed volumetric + its own tendril-dynamics knobs)
	11: ["pattern", "echo"],      # oracle (echo inverted: pan=premonition step, coverage=copies, contrast=mute, lag=lead)
	12: ["pattern"],              # serpent (keyless, like snow: contrast-driven, no color to gate on)
	13: ["pattern"],              # chimera (scale=window, pan=graft offset, coverage=dominance, contrast=interleave sharpness)
	14: ["pattern"],              # arealight (keyless; one Envelope/contrast dial)
	15: [],                       # meta (mirrors the workspace; keyless, no pattern)
	# clown (pan=layout nudge, scale=feature size, coverage=Wear, contrast=Smear, + its own Bleed/Settle/Hollow)
	16: ["pattern", "clown"],
	# umbra (keyless; coverage=Loom, contrast=Roil, + its own Stand/Lead/Lean/Narrow/Gaze/Wisp/Cling/Depth)
	17: ["pattern", "umbra"],
	# repaint (projection-based, no keying gates, no pattern: the paint color + its reach and edge smoothing)
	18: ["repaint"],
	# rain (keyless: coverage=Amount, velocity=fall speed, scale=streak length, pan=wind, contrast=Depth, + its own Squall)
	19: ["pattern", "rain"],
	# audio (draws nothing: lag=Echo time, smooth=Echo mix, density=Ambience, scale=Room, contrast=Resonance, stick=Bass)
	20: ["audio"],
}

## Second level of the same rule, inside the "pattern" group: which individual knobs an effect reads ("scale", "pan",
## "coverage", "contrast", "velocity", "resonance"). An effect not listed shows every knob; list one only to prune.
## Audit against shaders/mask_split.gdshader when an effect changes what it consumes.
const PATTERN_KNOBS_ALL := ["scale", "pan", "coverage", "contrast", "velocity", "resonance"]
const PATTERN_KNOBS := {
	# chimera reads scale (graft zoom), pan (graft nudge), coverage (dominance) and contrast (interleave sharpness).
	13: ["scale", "pan", "coverage", "contrast"],
	# arealight reads only contrast (relabeled Envelope): one dial, not a knob per light.
	14: ["contrast"],
	# clown draws no drifting pattern (Velocity and Resonance are hidden). "pan" is also absent: fx_x and fx_y carry
	# clown controls (Edge feather and Drip width), and a second slider on a field would fight the first.
	16: ["scale", "coverage", "contrast"],
	# rain reads all but resonance: scale = streak length, pan = wind, coverage = Amount, velocity = fall speed,
	# contrast = Depth. Its own Squall is in the "rain" group on fx_smooth.
	19: ["scale", "pan", "coverage", "contrast", "velocity"],
	# umbra is absent on purpose (it shows all six): Velocity is the essence's climb, Resonance swells the loom with the
	# audio.
}

## The panel's knobs ([SchemaForm] draws those [method knobs_for] gives), one row per marker field it sets: a type of
## `data/types.json` and only what is its own; the groups of EFFECT_CONTROLS that read it (in "pattern", only where PATTERN_KNOBS
## names its `knob`), or `effects`, the effects that do, or `not`, those that never do (a row with none is every effect's); and
## `as`, what the field is under one effect - its label, words or type. One field is one row, so no effect shows two sliders on
## one field. The editor reads and writes `kind` by name, `hue_b` as a color where its row is one, and `region`, the box.
const KNOBS := {
	"intensity_a": {"label": "Strength", "type": "fraction", "blurb": "How strongly this layer's effect applies", "as": {
		"restore": {"blurb": "How completely this restore fades out earlier layers on this color"},
		"clear": {"blurb": "How completely this clears every earlier layer"}}},
	"fx_tint": {"label": "Morph", "type": "fraction", "effects": ["fire", "freeze", "whisp", "crystal", "snow", "fur", "serpent",
		"clown", "umbra", "rain"], "blurb": "Rotates this effect's own palette hue - 0 keeps its natural colors"},
	"threshold": {"label": "Threshold", "type": "fraction", "groups": ["keying", "reach", "clown", "umbra"],
		"blurb": "How far a pixel's hue may drift from the key color and still be masked", "as": {
		"restore": {"label": "Reach", "blurb": "How wide around the picked color this restore reaches"},
		"clown": {"label": "Eye size",
			"blurb": "How far the black grows past the eye it is painted on. It keeps the eye's own shape whatever the size - it is that eye, bigger, not a bigger circle"},
		"umbra": {"label": "Stand",
			"blurb": "How far to the side of her the ghost stands. At the bottom it is almost behind her (and mostly hidden by her); wound up it steps clear onto the wall beside her"}}},
	"feather": {"label": "Feather", "type": "fraction", "max": 0.5, "groups": ["keying", "clown", "umbra"],
		"blurb": "Softness of the mask's edge - 0 is a hard cutoff", "as": {
		"clown": {"label": "Smile width",
			"blurb": "How far the painted mouth runs past the real one. At the default it IS the real mouth; wound up it goes Joker-wide, out toward the ears"},
		"umbra": {"label": "Lead", "type": "seconds", "max": 0.5, "step": 0.01,
			"blurb": "How far AHEAD of her the ghost moves. It reads the clip before the playhead does, so it turns its head before she turns hers - which is what makes it look like the thing moving her"}}},
	"sat_floor": {"label": "Min colorfulness", "type": "fraction", "groups": ["keying", "clown", "umbra"],
		"blurb": "Minimum saturation a pixel needs before it can be keyed at all", "as": {
		"clown": {"label": "Drip",
			"blurb": "How far the eye black runs DOWN the cheek. It leaves the lash line's own lower-outer corner - measured off the patch that is actually painted - so it reads as liner running rather than a shape stuck underneath"},
		"umbra": {"label": "Gaze",
			"blurb": "How hard the ghost's eyes burn. They sit on her own eyes, carried through the same throw as the rest of it, so they are always on its head - 0 is a faceless shadow"}}},
	"swap": {"label": "Smudge", "type": "fraction", "groups": ["clown", "umbra"],
		"blurb": "How far the eye black is RUBBED past its own outline, and how softly it ends - someone who has been crying and worrying at it, rather than a shape with an edge. It thins away over a band instead of stopping, and reaches further out in some places than others. 0 is already soft: a hard edge is not a setting, it is the polygon showing",
		"as": {"umbra": {"label": "Lean",
			"blurb": "How far the ghost leans out along the light - upright over her at 0, and rearing across her as it rises at 1"}}},
	"intensity_b": {"label": "Drip curve", "type": "fraction", "groups": ["clown", "umbra"],
		"blurb": "How far the run bows OUTWARD as it falls - down the outside of the cheek rather than straight past the nose. The bow grows with distance, so the run always leaves the lash line vertically whatever this is set to",
		"as": {"umbra": {"label": "Narrow", "max": 0.75,
			"blurb": "How much taller-than-wide the ghost is drawn. Her outline squeezed across its own spine - a long thin thing rather than a broad one"}}},
	"hue_b": {"label": "Steadiness", "type": "fraction", "groups": ["clown", "umbra", "repaint"],
		"blurb": "How hard the landmark track is smoothed. The smoothing is CENTERED - it weighs frames on both sides of now - so it costs no lag at any setting; raising it only rounds off genuinely fast movement. 0 is already smoothed",
		"as": {"umbra": {"label": "Eye color", "type": "color", "blurb": "The color the ghost's eyes burn - red by default"},
		"repaint": {"label": "Paint color", "type": "color",
			"blurb": "The color the keyed color BECOMES - a whole color, so black and white are both reachable. Black by default"}}},
	"fx_x": {"label": "Pan X", "type": "signed", "min": -2.0, "max": 2.0, "groups": ["pattern", "clown"], "knob": "pan",
		"blurb": "Shifts the pattern horizontally over the frame", "as": {
		"snow": {"label": "Wind X", "blurb": "Fall direction - horizontal component"},
		"rain": {"label": "Wind X", "blurb": "Fall direction - horizontal component"},
		"clown": {"label": "Edge feather", "type": "fraction",
			"blurb": "How far the coat's outer edge fades into the picture. The silhouette is a hard-edged shape underneath; without this it reads as a sticker sitting on the face rather than paint on it"}}},
	"fx_y": {"label": "Pan Y", "type": "signed", "min": -2.0, "max": 2.0, "groups": ["pattern", "clown"], "knob": "pan",
		"blurb": "Shifts the pattern vertically over the frame", "as": {
		"snow": {"label": "Wind Y", "blurb": "Fall direction - vertical component"},
		"rain": {"label": "Wind Y", "blurb": "Fall direction - vertical component"},
		"clown": {"label": "Drip width", "type": "fraction",
			"blurb": "How heavy the run is where it leaves the eye. A fraction of THIS eye's own width, so it stays in proportion however far Eye size has grown the patch. 0 is a lean streak; wound up it is a smear"}}},
	"fx_scale": {"label": "Scale", "type": "times", "min": 0.1, "max": 8.0, "log": true, "groups": ["pattern", "audio"],
		"knob": "scale", "blurb": "Zoom of the effect's pattern - 1 is nominal size", "as": {
		"audio": {"label": "Room", "type": "share",
			"blurb": "How BIG that space is, which is a different question from how wet it is - a big dry room and a small wet one sound nothing alike"}}},
	"fx_density": {"label": "Coverage", "type": "fraction", "groups": ["pattern", "audio"], "knob": "coverage",
		"blurb": "How much of the keyed region the pattern consumes - 0 untouched, 1 fully devoured", "as": {
		"crystal": {"label": "Stickiness", "blurb": "Pull toward the tracked face's edges"},
		"rain": {"label": "Amount",
			"blurb": "How much rain falls at all. Most columns are EMPTY at the bottom of the slider - that is what makes a drizzle a drizzle rather than a finer downpour"},
		"clown": {"label": "Wear",
			"blurb": "Cracks and chips in the white paint - 0 fresh coat, 1 ruined. Inside the face it MARKS the paint rather than opening it: the coat covers the outline it was given, and wear that perforates a mask just reads as the mask being broken"},
		"umbra": {"label": "Loom",
			"blurb": "How much of the ghost is drawn - a head and a collar at 0, a head, shoulders and chest at 1. Below that it dissolves into the dark, because her whole outline magnified is a wall of black with nothing in it to read"},
		"audio": {"label": "Ambience", "blurb": "How wet the sound is - how much of what you hear arrived by reflection"}}},
	"fx_contrast": {"label": "Contrast", "type": "fraction", "groups": ["pattern", "audio", "repaint"], "knob": "contrast",
		"blurb": "Edge hardness of the pattern - 0.5 is neutral", "as": {
		"snow": {"label": "Sensitivity", "blurb": "How far snow's fall reaches toward the subject"},
		"umbra": {"label": "Roil",
			"blurb": "Turbulence in the mass - how hard the currents churn inside it and how much its silhouette fluctuates"},
		"clown": {"label": "Smear",
			"blurb": "How ragged and smeared the paint is - drooping eye patches, chewed edges, the mouth dragged into a grin"},
		"rain": {"label": "Depth",
			"blurb": "Where the near sheet gives way to the far one - 0 puts all the weather BEHIND the subject (confined to the dark background), 1 brings it all in front, across the lens"},
		"arealight": {"label": "Envelope",
			"blurb": "Where along the rig's mood this sits - warm, soft, single-source practical at 0, toward cold, hard, full-spectrum multi-source at 1"},
		"audio": {"label": "Resonance",
			"blurb": "How much the repeats and the room ring rather than simply fading - it darkens the tail so it reads as a space, not as a copy"},
		"repaint": {"label": "Reach",
			"blurb": "How far into weakly colored pixels the paint carries - low keeps it to the vivid core of the color, high takes the washed-out and shadowed parts of the same wall with it"}}},
	"fx_speed": {"label": "Velocity", "type": "times", "min": 0.1, "log": true, "groups": ["pattern", "clown"],
		"knob": "velocity", "blurb": "Speed multiplier for the pattern's motion", "as": {
		"clown": {"label": "Smile curve", "type": "share",
			"blurb": "Sweeps the mouth's corners up into a grin or down into a sulk, leaving its middle where the lips are. 1.0 is the mouth as measured"}}},
	"resonance": {"label": "Resonance", "type": "fraction", "groups": ["pattern", "clown"], "knob": "resonance",
		"blurb": "Audio drive - how strongly this layer reacts to the track's live energy", "as": {
		"clown": {"label": "Evidence",
			"blurb": "How much each feature is the PICTURE rather than the outline it is drawn inside. At 0 a fixed share of every feature is the bare shape; raise it and the outline only bounds where paint may go, while the frame's own dark sockets and lip line decide what it actually lands on"}}},
	"fx_lag": {"label": "Lag", "type": "seconds", "min": 0.05, "max": 2.4, "step": 0.01, "log": true,
		"groups": ["echo", "fur", "clown", "audio", "umbra"], "blurb": "How far back the lagged frame reaches", "as": {
		"oracle": {"label": "Lead", "blurb": "How far ahead it leads"},
		"fur": {"label": "Coil", "type": "fraction", "blurb": "Eddies and spiral curl"},
		"clown": {"label": "Settle", "type": "fraction",
			"blurb": "How sticky the paint is in time - higher holds its shape through detection wobble (steadier, a touch slower to follow)"},
		"audio": {"label": "Echo time", "type": "fraction",
			"blurb": "How long between repeats - a slapback at the bottom, a room at the top"},
		"umbra": {"label": "Cling", "type": "fraction",
			"blurb": "How long the shadow-mass holds its shape - higher is heavier and slower to follow her, lower is thinner and more restless"}}},
	"fx_smooth": {"label": "Smoothing", "type": "fraction", "groups": ["echo", "snow", "fur", "clown", "rain", "audio", "umbra",
		"repaint"], "blurb": "Stutter → smear: 0 is a discrete stutter, 1 is a wide temporal blend", "as": {
		"snow": {"label": "Gust", "blurb": "0 is a steady drift, 1 is chaotic gusts"},
		"fur": {"label": "Undulation", "blurb": "Traveling waves along each strand"},
		"clown": {"label": "Bleed",
			"blurb": "How far each feature's paint may spread from the anatomy it found, and how much it softens as it travels"},
		"rain": {"label": "Squall",
			"blurb": "How unsettled the weather is. Pan sets the direction the wind blows on AVERAGE; this is how far the sheet wanders around it and how much the drops scatter off each other. 0 is a still, straight downpour"},
		"audio": {"label": "Echo",
			"blurb": "How much of the sound comes back as repeats. Two taps at unrelated spacings, so they decay into each other instead of landing as one slap"},
		"umbra": {"label": "Wisp",
			"blurb": "How readily essence tears off the top of the mass and rises away, like smoke leaving a fire"},
		"repaint": {"label": "Smoothing",
			"blurb": "How wide the edge of the paint is averaged. Compressed video stores color at quarter resolution in blocks, so a boundary keyed pixel-by-pixel comes out blocky and crawls frame to frame - raise this until it stops. Some averaging always happens; this is how much"}}},
	"fx_stick": {"label": "Stickiness", "type": "fraction", "groups": ["fur", "clown", "audio", "umbra"],
		"blurb": "0 is a free coat, 1 clings to the face/motion", "as": {
		"clown": {"label": "Hollow",
			"blurb": "Paint AROUND the eyes and mouth instead of over them - opens over a visible eyeball or teeth, closes again on a blink or a shut mouth"},
		"audio": {"label": "Bass punch",
			"blurb": "Weight AND attack together: it lifts the bottom two bands and compresses underneath them, because punchy is not more bass - it is bass whose transient survives. Lifting the bottom alone only makes a mix muddy"},
		"umbra": {"label": "Depth",
			"blurb": "How much light the mass swallows - some of the wall always survives inside it, so it deepens the shadow rather than cutting a hole"}}},
	"region": {"label": "Region", "type": "toggle", "not": ["restore", "clear"],
		"blurb": "Confine this layer to a box you drag on the video - for when the color you want gone and the color you want kept are the SAME color, and only their position tells them apart. For the clown it also tells the face detector WHERE TO LOOK, which is the fastest cure for a mask that has latched onto a wall the color of skin"},
	"reg_soft": {"label": "Region edge", "type": "fraction", "not": ["restore", "clear"],
		"blurb": "How gradually the layer fades out at the region's border - 0 is a hard rectangular cut, which reads as a rectangular cut"},
	"kind": {"label": "Kind", "type": "choice", "options": MARKER_KINDS, "labels": {"ramp": "Ramp", "damp": "Damp"},
		"blurb": "Which way this marker's change runs - ramp eases in before it, damp accumulates after"},
	"duration": {"label": "Ramp/damp span", "type": "seconds", "min": 0.05, "step": 0.01, "log": true,
		"blurb": "How long the ramp (before) or damp (after) transition takes"},
}

## The view-mode registry (see mask_editor.gd): a 2-axis matrix (main screen raw/fx x inset hidden/raw/fx) flattened
## to one discrete field, since it is a per-marker exportable choice. Append-only (indices are stored in saved
## sessions); the display order is VIEW_CYCLE in mask_editor.gd:
##   pip        - main raw, inset fx (the compare view)
##   masked     - main fx, no inset
##   raw        - main raw, no inset (the default; no shader pass)
##   pip_raw    - main raw, inset raw
##   masked_pip - main fx and inset fx
const VIEW_MODES := ["pip", "masked", "raw", "pip_raw", "masked_pip", "masked_pip_raw"]

## The untouched (no markers) preview state: view_mode "raw" (index 2), the source video with no shader pass.
const DEFAULTS := {
	# hue_b 0.0 = red (umbra's eye color)
	"kind": 0.0, "hue_a": 0.02, "hue_b": 0.0, "threshold": 0.24, "feather": 0.12,
	"sat_floor": 0.18, "swap": 0.0, "effect_a": 0, "effect_b": 0,
	"intensity_a": 1.0, "intensity_b": 0.0, "duration": 1.0, "view_mode": 2.0,
	"pip_track": 0.0,
	"fx_x": 0.0, "fx_y": 0.0, "fx_scale": 1.0, "fx_density": 0.45, "resonance": 0.0,
	"fx_contrast": 0.5, "fx_speed": 1.0, "fx_lag": 0.35, "fx_smooth": 0.0,
	"fx_stick": 0.0, "fx_tint": 0.0,
	# The whole frame (no restriction). reg_soft defaults to a hard border, since a region is a selection and the
	# effect should look the same everywhere inside it.
	"reg_x0": 0.0, "reg_y0": 0.0, "reg_x1": 1.0, "reg_y1": 1.0, "reg_soft": 0.0,
	"key_sat": 0.85, "key_val": 0.9,
}


## Is this marker's region an actual restriction, or the default whole frame? One place, since the panel, the
## on-screen box and the shader push must agree.
static func has_region(m: Dictionary) -> bool:
	return float(m.get("reg_x0", 0.0)) > 0.001 or float(m.get("reg_y0", 0.0)) > 0.001 \
		or float(m.get("reg_x1", 1.0)) < 0.999 or float(m.get("reg_y1", 1.0)) < 0.999


## The rows of the knobs effect [param id] reads (KNOBS), each as the effect means it - its `as` under the effect's name over
## it, an `as` naming a type starting from that type - in KNOBS' order.
static func knobs_for(id: int) -> Dictionary:
	var effect: String = MASK_EFFECTS[id]
	var consumed: Array = EFFECT_CONTROLS.get(id, [])
	var knobs: Array = PATTERN_KNOBS.get(id, PATTERN_KNOBS_ALL)
	var out := {}
	for key: String in KNOBS:
		var row: Dictionary = KNOBS[key]
		var groups: Array = row.get("groups", [])
		var shown := groups.is_empty()
		for g: String in groups:
			shown = shown or consumed.has(g) and (g != "pattern" or knobs.has(row["knob"]))
		if row.has("effects"):
			shown = (row["effects"] as Array).has(effect)
		if not shown or (row.get("not", []) as Array).has(effect):
			continue
		var own: Dictionary = (row.get("as", {}) as Dictionary).get(effect, {})
		var r := row.duplicate()
		r.erase("as")
		if own.has("type"):
			for k: String in Types.INHERITED:
				r.erase(k)
		r.merge(own, true)
		out[key] = r
	return out

## Moves with every change to the markers or the tracks, and the typed copies the frame reads are built again when it
## has: assigning `markers`, `tracks` or `video_path` moves it, and an edit in place calls changed() (as add_marker,
## remove_marker, move_marker, set_field and set_track_field do). Never worked out from the contents.
var version := 0

var video_path := "":   # which tracks continue the main clip: a typed copy reads it
	set(v):
		video_path = v
		changed()
var audio_path := ""
var source_path := ""     # the original file this session was prepared from
var duration := 0.0
var markers: Array = []:   # Array[Dictionary], sorted by "time"; each has all VECTOR_FIELDS
	set(v):
		markers = v
		changed()

## Primary-clip trim (in/out points, seconds into video_path/audio_path). clip_out of -1 means uncut (full duration).
## Never read by the timeline's own pixel mapping (see MaskTimeline._visible_span/timeline_extent): dragging a trim
## handle must not rescale the ruler it is dragged against.
var clip_in := 0.0
var clip_out := -1.0

## The main clip's audio level, 0 or 1 (the toggle on its lane). Tracks carry their own "volume"; all audio plays
## together, each gated by its own 0/1 (see MaskTracks.sync / _play).
var main_volume := 1.0

## The main clip's fade envelope (seconds): audio and video ramp in over the first `main_fade_in` and out over the
## last `main_fade_out`. Tracks carry their own "fade_in"/"fade_out". A lane edge has two handles, the trim point and
## the fade boundary (see TrackLane / _apply_clip_fade).
var main_fade_in := 0.0
var main_fade_out := 0.0

## Where the playhead was, in seconds, so reopening a session lands back there.
var playhead := 0.0

## Timeline zoom/pan (see TimelineView), persisted with the playhead.
var timeline_zoom := 1.0
var timeline_view_start := 0.0

## Secondary tracks (picture-in-picture overlays), see mask_editor.gd's "Import track" flow. Each: {video_path,
## duration, clip_in, clip_out, offset (seconds on the master timeline where clip_in lands), x, y, w, h (normalized
## 0..1 screen position/size), muted}. The primary clip (video_path/audio_path/duration/clip_in/clip_out above) is
## not in this array: it is track 0 implicitly.
var tracks: Array = []:
	set(v):
		tracks = v
		changed()

# The typed copies, built from the markers and tracks at `version` (see _ensure_typed).
var _typed_version := -1
var _count := 0
var _rows := PackedFloat64Array()      # marker i's VECTOR_FIELDS value f at i * FIELD_COUNT + f, the markers' order
var _track_count := 0
var _track_offset := PackedFloat64Array()
var _track_in := PackedFloat64Array()
var _track_out := PackedFloat64Array()
var _track_fade_in := PackedFloat64Array()
var _track_fade_out := PackedFloat64Array()
var _track_continues := PackedByteArray()   # 1 where the track is on the main clip's own video_path
# Scratch the resolve reuses: the markers a continuation took over, the blended values of the layer drawn, and one
# frame per depth of the windows' recursion.
var _consumed := PackedByteArray()
var _blend := PackedFloat64Array()
var _depth_frames: Array[Frame] = []

## LAYER_FIELDS as VECTOR_FIELDS indices.
static var _layer_at := _indices_of(LAYER_FIELDS)
## DEFAULTS as a typed row (time 0).
static var _default_row := row_of(DEFAULTS)


## One frame's resolved state, typed: what resolve() makes of the timeline at one moment, in fields and packed arrays.
class Frame:
	extends RefCounted
	var view_mode := 2.0
	var pip_track := 0.0
	var main_fx := 0.0
	var inset_show := 0.0
	var inset_fx := 0.0
	var threshold := 0.0
	var feather := 0.0
	var sat_floor := 0.0
	## The layers drawn, oldest first, at most MAX_LAYERS: layer k's value of VECTOR_FIELDS[f] at
	## k * FIELD_COUNT + f (LAYER_FIELDS only), its envelope at env[k].
	var count := 0
	var vals := PackedFloat64Array()
	var env := PackedFloat64Array()


## The markers or tracks changed in place: the typed copies are built again on the next read.
func changed() -> void:
	version += 1


## Set one field of marker `m`.
func set_field(m: Dictionary, field: String, value: float) -> void:
	m[field] = value
	changed()


## Move marker `m` to time `t`, keeping the markers sorted.
func move_marker(m: Dictionary, t: float) -> void:
	m.time = t
	markers.sort_custom(func(a: Variant, b: Variant) -> Variant: return a.time < b.time)
	changed()


## Set one field of track `i`.
func set_track_field(i: int, field: String, value: Variant) -> void:
	tracks[i][field] = value
	changed()


## A marker (or DEFAULTS, or a layer dictionary) as one typed row in VECTOR_FIELDS order, a missing field at its
## default: for a caller holding a dictionary where the frame holds rows.
static func row_of(m: Dictionary) -> PackedFloat64Array:
	var row := PackedFloat64Array()
	row.resize(FIELD_COUNT)
	row[F_TIME] = float(m.get("time", 0.0))
	for f in range(1, FIELD_COUNT):
		row[f] = float(m.get(VECTOR_FIELDS[f], DEFAULTS.get(VECTOR_FIELDS[f], 0.0)))
	return row


static func _indices_of(fields: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for key: Variant in fields:
		out.append(VECTOR_FIELDS.find(key))
	return out


## Build the typed copies when `version` has moved since they were built.
func _ensure_typed() -> void:
	if _typed_version == version:
		return
	_typed_version = version
	_count = markers.size()
	_rows.resize(_count * FIELD_COUNT)
	for i in _count:
		var m: Dictionary = markers[i]
		var b := i * FIELD_COUNT
		_rows[b + F_TIME] = float(m.time)
		for f in range(1, FIELD_COUNT):
			_rows[b + f] = float(m.get(VECTOR_FIELDS[f], DEFAULTS.get(VECTOR_FIELDS[f], 0.0)))
	_consumed.resize(_count)
	_blend.resize(FIELD_COUNT)
	_track_count = tracks.size()
	_track_offset.resize(_track_count)
	_track_in.resize(_track_count)
	_track_out.resize(_track_count)
	_track_fade_in.resize(_track_count)
	_track_fade_out.resize(_track_count)
	_track_continues.resize(_track_count)
	for i in _track_count:
		var tr: Dictionary = tracks[i]
		_track_offset[i] = float(tr.get("offset", 0.0))
		_track_in[i] = float(tr.get("clip_in", 0.0))
		_track_out[i] = float(tr.get("clip_out", 0.0))
		_track_fade_in[i] = float(tr.get("fade_in", 0.0))
		_track_fade_out[i] = float(tr.get("fade_out", 0.0))
		_track_continues[i] = 0 if tr.get("video_path", "") != video_path else 1


## Whether the typed copies are what the markers and tracks hold now: false after an edit in place that never called
## changed() (tests/masking/mask_frame_check.gd's control).
func typed_is_current() -> bool:
	_ensure_typed()
	var fresh := MaskSession.new()
	fresh.video_path = video_path
	fresh.markers = markers
	fresh.tracks = tracks
	fresh._ensure_typed()
	return fresh._rows == _rows and fresh._track_offset == _track_offset and fresh._track_in == _track_in \
		and fresh._track_out == _track_out and fresh._track_fade_in == _track_fade_in \
		and fresh._track_fade_out == _track_fade_out and fresh._track_continues == _track_continues


## The clip end for playback clamping and the export stop: clip_out if trimmed, else the full duration.
func effective_clip_out() -> float:
	return clampf(clip_out if clip_out > 0.0 else duration, 0.0, duration)


## Where playback (live preview and export) stops: effective_clip_out(), extended to cover any track scheduled to run
## past it (e.g. MaskTracks._split_main's tail, appended as a track at the same offset). Clamped to `duration`: the
## master clock is the main clip's own decode position (see MaskTracks.sync), so it cannot pass its full length.
func content_end() -> float:
	_ensure_typed()
	var extent := effective_clip_out()
	for i in _track_count:
		var span: float = maxf(0.0, _track_out[i] - _track_in[i])
		extent = maxf(extent, _track_offset[i] + span)
	return minf(extent, duration)


## Index of the track that is a continuation of the main clip (same source video_path, produced by splitting the main
## clip, see MaskTracks._split_main/_split_track) whose [offset, offset+span) window covers master time `t`, or -1.
## A track on a different file is a PiP inset (see MaskTracks.sync), never a continuation. Each continuation has its
## own player (MaskTracks.runtime) that mask_editor.gd seeks and renders full-screen while it owns `t`, from its own
## `t - offset + clip_in`, so picture visibility does not depend on `offset == clip_in`.
func continuation_track_at(t: float) -> int:
	_ensure_typed()
	for i in _track_count:
		if _track_continues[i] == 0:
			continue
		var offset := _track_offset[i]
		var span: float = maxf(0.0, _track_out[i] - _track_in[i])
		if span > 0.0 and t >= offset and t < offset + span:
			return i
	return -1


## Track `i`'s place on the master timeline, its kept length (clip_out - clip_in) and its fades, typed.
func track_offset(i: int) -> float:
	_ensure_typed()
	return _track_offset[i]


func track_span(i: int) -> float:
	_ensure_typed()
	return _track_out[i] - _track_in[i]


func track_fade_in(i: int) -> float:
	_ensure_typed()
	return _track_fade_in[i]


func track_fade_out(i: int) -> float:
	_ensure_typed()
	return _track_fade_out[i]


## Whether some source (the main clip's kept range, or a continuation track right after it) has valid picture at `t`.
func main_visible_at(t: float) -> bool:
	return t < effective_clip_out() or continuation_track_at(t) != -1


## Whether a continuation track (same video_path as the main clip) claims audio ownership at `t`, so
## mask_editor.gd's _apply_main_fade mutes the main clip's audio in favor of that track's own player. Only true while
## the track is a genuine continuation: `offset` equal to its `clip_in`, so its source position (t - offset + clip_in)
## is `t` itself and it would duplicate main's audio. Once dragged apart it plays a different moment of the source,
## and main keeps playing so the two mix.
func track_owns_audio_at(t: float) -> bool:
	var i := continuation_track_at(t)
	if i == -1:
		return false
	return absf(_track_offset[i] - _track_in[i]) < 0.05


## The ruler's total extent in seconds: at least `duration` (the primary clip's untrimmed length), extended to cover
## any track that runs past it, plus a fixed overflow margin so a handle dragged near the boundary never forces a
## rescale mid-drag.
func timeline_extent() -> float:
	var extent := duration
	for t: Dictionary in tracks:
		var span: float = maxf(0.0, float(t.get("clip_out", 0.0)) - float(t.get("clip_in", 0.0)))
		extent = maxf(extent, float(t.get("offset", 0.0)) + span)
	return extent + maxf(5.0, extent * 0.12)


## A new marker at `t`, seeded from the previous marker's values (or DEFAULTS before the first), so it continues the
## same layer: the continuation rule in layers_at dissolves the predecessor through this marker's envelope. `kind_id`
## indexes MARKER_KINDS.
func add_marker(t: float, kind_id: int = 0) -> Dictionary:
	var prev: Variant = null
	for mm: Variant in markers:
		if mm.time <= t:
			prev = mm
	var src: Dictionary = prev if prev != null else DEFAULTS
	var m := {}
	for key: Variant in VECTOR_FIELDS:
		m[key] = src.get(key, DEFAULTS.get(key, 0.0))
	m.time = t
	m.kind = float(kind_id)
	markers.append(m)
	markers.sort_custom(func(a: Variant, b: Variant) -> Variant: return a.time < b.time)
	changed()
	return m


func remove_marker(m: Dictionary) -> void:
	var i := markers.find(m)
	if i >= 0:
		markers.remove_at(i)
		changed()


## Shortest distance between two hues on the wrapped 0..1 circle.
static func hue_dist(a: float, b: float) -> float:
	var d := absf(a - b)
	return minf(d, 1.0 - d)


## The derived per-screen-layer presence amounts (0..1) a view mode implies. view_mode is stored discrete, but what
## transitions on screen is each surface's presence, blended through transition windows (contract shape 2).
const AMOUNT_FIELDS := ["main_fx", "inset_show", "inset_fx"]

static func mode_amounts(view_mode_val: Variant) -> Dictionary:
	var id := int(view_mode_val)
	return {
		"main_fx": 1.0 if (id == 1 or id == 4 or id == 5) else 0.0,          # masked, masked_pip, masked_pip_raw
		"inset_show": 1.0 if (id == 0 or id == 3 or id == 4 or id == 5) else 0.0,  # pip, pip_raw, masked_pip, masked_pip_raw
		"inset_fx": 1.0 if (id == 0 or id == 4) else 0.0,                   # pip, masked_pip (5 = fx main + RAW pip)
	}


## mode_amounts' three amounts, typed, into frame `f`.
static func _amounts_into(f: Frame, view_mode_val: float) -> void:
	var id := int(view_mode_val)
	f.main_fx = 1.0 if (id == 1 or id == 4 or id == 5) else 0.0
	f.inset_show = 1.0 if (id == 0 or id == 3 or id == 4 or id == 5) else 0.0
	f.inset_fx = 1.0 if (id == 0 or id == 4) else 0.0


## Index of the latest full-raw marker whose transition to raw has completed by `t` (-1 if none): at its anchor for a
## ramp, anchor+duration for a damp. Cutting only after completion keeps the reset pop-free (presence is already zero).
## A later marker becomes resolve()'s governing `cur` from its arrival, so if one takes the screen back to masked/pip
## before the raw damp completes, main_fx never reaches 0 and a rebase from the raw marker's arithmetic alone would
## erase a stack still fully visible. A raw marker is only superseded, never doubled back to, so checking for one
## later marker starting before `done` suffices.
func _barrier_index(t: float) -> int:
	var idx := -1
	for i in _count:
		var b := i * FIELD_COUNT
		if int(_rows[b + F_VIEW_MODE]) != 2:
			continue
		var done: float = _rows[b + F_TIME]
		if int(_rows[b + F_KIND]) == 1:
			done += maxf(0.001, _rows[b + F_DURATION])
		if t < done:
			continue
		var superseded := false
		for j in range(i + 1, _count):
			if _rows[j * FIELD_COUNT + F_TIME] < done:
				superseded = true
				break
		if not superseded:
			idx = i
	return idx


## The own in-envelope at `t` of the marker at row base `b`: 0 before its window, easing to 1 across it, 1 after.
## Closed form, no recursion.
##   ramp: rises over [time - duration, time]     damp: rises over [time, time + duration]
func _envelope(b: int, t: float) -> float:
	var d: float = maxf(0.001, _rows[b + F_DURATION])
	var anchor: float = _rows[b + F_TIME]
	if int(_rows[b + F_KIND]) == 0:
		return clampf((t - (anchor - d)) / d, 0.0, 1.0)
	return clampf((t - anchor) / d, 0.0, 1.0)


## Field `f` of the layer being drawn: the marker row at base `b`, or the blended values when `b` is -1.
func _drawn(b: int, f: int) -> float:
	return _rows[b + f] if b >= 0 else _blend[f]


## Whether the marker at row base `bj` is close enough to the drawn layer `b` (see _drawn) in scale and placement to be
## the same instance keyframed again, not an unrelated burst sharing an effect and hue. Loose (50% scale tolerance, a
## real pan radius): it rejects only wholesale reconfigurations.
func _same_instance(b: int, bj: int) -> bool:
	var scale_a := maxf(0.05, _drawn(b, F_FX_SCALE))
	var scale_b := maxf(0.05, _rows[bj + F_FX_SCALE])
	var scale_ratio: float = maxf(scale_a, scale_b) / minf(scale_a, scale_b)
	var pos_a := Vector2(_drawn(b, F_FX_X), _drawn(b, F_FX_Y))
	var pos_b := Vector2(_rows[bj + F_FX_X], _rows[bj + F_FX_Y])
	return scale_ratio <= 1.5 and pos_a.distance_to(pos_b) <= 0.15


## The layer stack at time `t` into frame `out`, chronological (oldest first: the shader applies them in order). Each
## layer bakes its marker's LAYER_FIELDS; only its envelope varies over time.
##
## Layering is additive: an applying marker never touches earlier layers. Only a RESTORE marker (effect ==
## EFFECT_RESTORE) closes earlier layers, every one whose target hue lies within its own `threshold` of its picked
## color, by (1 - restore_env * restore intensity) over its window. Restores compose multiplicatively and never appear
## as drawn layers. Fully-out layers are dropped; beyond MAX_LAYERS the oldest go.
func layers_at(t: float, out: Frame) -> void:
	_ensure_typed()
	var total := 0
	# The raw checkpoint: layers exist only back to the latest completed transition into full raw (the rebase).
	var start := _barrier_index(t) + 1
	# Continuation partners are merged into the chain that claimed them, so the outer loop must not emit them again.
	_consumed.fill(0)
	for i in range(start, _count):
		if _consumed[i] == 1:
			continue
		var bi := i * FIELD_COUNT
		var e := int(_rows[bi + F_EFFECT_A])
		if e == EFFECT_RESTORE or e == EFFECT_CLEAR:
			continue   # they act on other layers; they draw nothing
		var env := _envelope(bi, t)
		if env <= 0.0005:
			continue
		# `cur` is the row of the field values actually drawn: the marker's own, until a continuation partner takes over
		# (-1: the blend of the two).
		var cur := bi
		for j in range(i + 1, _count):
			var bj := j * FIELD_COUNT
			var ej := int(_rows[bj + F_EFFECT_A])
			if ej == EFFECT_CLEAR:
				env *= 1.0 - _envelope(bj, t) * clampf(_rows[bj + F_INTENSITY_A], 0.0, 1.0)
				continue
			# Continuation: a later marker with the same effect on the same color is the same channel keyframed again and
			# takes over its predecessor through its own envelope, as one layer with interpolated field values drawn once.
			# Two layers with complementary envelopes would be wrong for fire/freeze/smoke/whisp: they add an emissive
			# body on top of an already-suppressed color, suppression compounds sub-additively (two 44%/56% consumes eat
			# less than one 100% consume) while the emissive sums to 100%, so the footage under the glow flares up
			# mid-crossfade. Hue alone is a weak signal (fire's natural hue is ~0.02, so two default fire bursts match),
			# so the pattern's placement must also agree: scale within 50% and pan within a small radius. Genuine
			# continuations (seeded by add_marker's copy-the-predecessor, then tweaked a little) satisfy this.
			if ej == e and hue_dist(_drawn(cur, F_HUE_A), _rows[bj + F_HUE_A]) <= 0.02 and _same_instance(cur, bj):
				var f := _envelope(bj, t)
				if f <= 0.0005:
					continue   # the partner hasn't started rising yet - cur stands as-is
				_consumed[j] = 1
				if f >= 0.9995:
					cur = bj   # fully handed off - the partner IS the layer now
				else:
					for k in _layer_at:
						_blend[k] = lerpf(_drawn(cur, k), _rows[bj + k], f)
					cur = -1
				continue
			if ej != EFFECT_RESTORE:
				continue
			var reach: float = maxf(0.02, _rows[bj + F_THRESHOLD])
			if hue_dist(_drawn(cur, F_HUE_A), _rows[bj + F_HUE_A]) <= reach:
				env *= 1.0 - _envelope(bj, t) * clampf(_rows[bj + F_INTENSITY_A], 0.0, 1.0)
		if env <= 0.0005:
			continue
		if out.env.size() <= total:
			out.env.resize(total + 1)
			out.vals.resize((total + 1) * FIELD_COUNT)
		var lb := total * FIELD_COUNT
		for k in _layer_at:
			out.vals[lb + k] = _drawn(cur, k)
		out.env[total] = env
		total += 1
	var drop := maxi(0, total - MAX_LAYERS)
	if drop > 0:
		for k in MAX_LAYERS:
			var to := k * FIELD_COUNT
			var from := (k + drop) * FIELD_COUNT
			for f in _layer_at:
				out.vals[to + f] = out.vals[from + f]
			out.env[k] = out.env[k + drop]
	out.count = total - drop


## The resolved state at time `t` into frame `out`, read from the typed copies: the global keying scalars (lerped
## through transition windows), the discrete view_mode and its derived presence AMOUNTS (lerped), and the layers from
## layers_at(). Everything a consumer needs to draw the frame. want_layers=false skips the O(markers^2) layers: the
## recursive calls that resolve the source state a transition window blends from read only the globals, amounts and
## pip_track.
func resolve(t: float, out: Frame, want_layers := true) -> void:
	_ensure_typed()
	_resolve(t, out, want_layers, 0)


## The frame the windows' recursion at `depth` resolves into.
func _frame_at_depth(depth: int) -> Frame:
	while _depth_frames.size() <= depth:
		_depth_frames.append(Frame.new())
	return _depth_frames[depth]


## Field `f` of marker `i`, DEFAULTS' before the first (-1).
func _field(i: int, f: int) -> float:
	return _rows[i * FIELD_COUNT + f] if i >= 0 else _default_row[f]


func _resolve(t: float, out: Frame, want_layers: bool, depth: int) -> void:
	out.count = 0
	if _count == 0:
		out.threshold = _default_row[F_THRESHOLD]
		out.feather = _default_row[F_FEATHER]
		out.sat_floor = _default_row[F_SAT_FLOOR]
		out.view_mode = _default_row[F_VIEW_MODE]
		out.pip_track = _default_row[F_PIP_TRACK]
		_amounts_into(out, out.view_mode)
		return
	var cur_i := -1
	var nxt_i := -1
	for i in _count:
		if _rows[i * FIELD_COUNT + F_TIME] <= t:
			cur_i = i
		elif nxt_i == -1:
			nxt_i = i

	# DEFAULTS (not markers[0]) before the first marker: its discrete values must not leak backward.
	out.view_mode = _field(cur_i, F_VIEW_MODE)
	# pip_track is a discrete source selector: it does not blend (the inset's visibility does, via the amounts below).
	out.pip_track = _field(cur_i, F_PIP_TRACK)
	_amounts_into(out, out.view_mode)
	out.threshold = _field(cur_i, F_THRESHOLD)
	out.feather = _field(cur_i, F_FEATHER)
	out.sat_floor = _field(cur_i, F_SAT_FLOOR)

	# Ramp window: the approaching marker's stage (view_mode) is up from the window's start while its presence amounts
	# and the global scalars ease in. The source is what was active as the window opened, recursed and nudged strictly
	# earlier (querying the exact boundary would resolve this same window again, forever).
	var appr := nxt_i if nxt_i != -1 else (0 if cur_i == -1 else -1)
	if appr != -1 and int(_rows[appr * FIELD_COUNT + F_KIND]) == 0:
		var ab := appr * FIELD_COUNT
		var d: float = maxf(0.001, _rows[ab + F_DURATION])
		var span_start: float = _rows[ab + F_TIME] - d
		if t >= span_start and t <= _rows[ab + F_TIME]:
			var src := _frame_at_depth(depth + 1)
			_resolve(span_start - 0.001, src, false, depth + 1)
			var f := (t - span_start) / d
			_ease_globals(out, src, ab, f)
			out.view_mode = _rows[ab + F_VIEW_MODE]
			_ease_presence(out, src, ab, f)

	# Damp window: the just-passed marker's globals and presence accumulate from the prior state toward its own;
	# f clamps at 1.
	if cur_i != -1 and int(_rows[cur_i * FIELD_COUNT + F_KIND]) == 1 and t >= _rows[cur_i * FIELD_COUNT + F_TIME]:
		var cb := cur_i * FIELD_COUNT
		var d: float = maxf(0.001, _rows[cb + F_DURATION])
		# If cur interrupted an earlier damp-to-raw marker's trail (its window still open when cur arrived), that fade
		# keeps counting down on its own clock and cur does not start accumulating until it is done. Otherwise a long
		# fade to raw would read as complete until the next anchor, then reverse and rebuild.
		var start_t: float = _rows[cb + F_TIME]
		var pb := -1   # the row of prev, when gated - see below
		if cur_i > 0:
			var prev := (cur_i - 1) * FIELD_COUNT
			if int(_rows[prev + F_KIND]) == 1 and int(_rows[prev + F_VIEW_MODE]) == 2:
				var prev_done: float = _rows[prev + F_TIME] + maxf(0.001, _rows[prev + F_DURATION])
				if prev_done > start_t:
					start_t = prev_done
					pb = prev
		# While gated (t before start_t), prev's own damp-to-raw is mid-flight: ride that curve. cur is prev's immediate
		# successor arriving before prev's trail finishes, so prev never becomes the real barrier (see _barrier_index's
		# supersession check); treating it as already raw would pop presence to zero.
		if pb != -1 and t < start_t:
			var pf := clampf((t - _rows[pb + F_TIME]) / maxf(0.001, _rows[pb + F_DURATION]), 0.0, 1.0)
			var psrc := _frame_at_depth(depth + 1)
			_resolve(_rows[pb + F_TIME] - 0.001, psrc, false, depth + 1)
			_ease_globals(out, psrc, pb, pf)
			_ease_presence(out, psrc, pb, pf)
			if want_layers:
				layers_at(t, out)
			return
		# `src` is the state at the moment cur may start accumulating. When gated, that is prev's own fully-arrived values
		# (resolving start_t - 0.001 would re-enter this same window: infinite recursion).
		var src := _frame_at_depth(depth + 1)
		if pb != -1:
			src.threshold = _rows[pb + F_THRESHOLD]
			src.feather = _rows[pb + F_FEATHER]
			src.sat_floor = _rows[pb + F_SAT_FLOOR]
			src.pip_track = _rows[pb + F_PIP_TRACK]
			_amounts_into(src, _rows[pb + F_VIEW_MODE])
		else:
			_resolve(start_t - 0.001, src, false, depth + 1)
		var f := clampf((t - start_t) / d, 0.0, 1.0)
		_ease_globals(out, src, cb, f)
		# The same pip_track pop-guard as the ramp window: the initial pass set pip_track to cur's value, wrong while its
		# inset presence has not accumulated past what was showing before.
		_ease_presence(out, src, cb, f)

	if want_layers:
		layers_at(t, out)


## The global keying scalars eased from `src`'s toward the marker at row `b`'s by `f`.
func _ease_globals(out: Frame, src: Frame, b: int, f: float) -> void:
	out.threshold = lerpf(src.threshold, _rows[b + F_THRESHOLD], f)
	out.feather = lerpf(src.feather, _rows[b + F_FEATHER], f)
	out.sat_floor = lerpf(src.sat_floor, _rows[b + F_SAT_FLOOR], f)


## The presence amounts eased from `src`'s toward those of the marker at row `b`'s view by `f`, and pip_track: it picks
## which video fills the inset, a hard content swap, not a blend. Swapping at window open would show the wrong source at
## the old side's opacity, so whichever side has the greater inset presence owns the content, and the swap lands only
## once the other side has faded past it.
func _ease_presence(out: Frame, src: Frame, b: int, f: float) -> void:
	var id := int(_rows[b + F_VIEW_MODE])
	var dst_main := 1.0 if (id == 1 or id == 4 or id == 5) else 0.0
	var dst_show := 1.0 if (id == 0 or id == 3 or id == 4 or id == 5) else 0.0
	var dst_fx := 1.0 if (id == 0 or id == 4) else 0.0
	out.pip_track = _rows[b + F_PIP_TRACK] if dst_show >= src.inset_show else src.pip_track
	out.main_fx = lerpf(src.main_fx, dst_main, f)
	out.inset_show = lerpf(src.inset_show, dst_show, f)
	out.inset_fx = lerpf(src.inset_fx, dst_fx, f)


## The resolved state at time `t` as a Dictionary (see resolve): the globals, view_mode, pip_track, the AMOUNT_FIELDS
## and "layers", each a layer's LAYER_FIELDS and "env". For a caller off the frame (the feedback descriptor, the view
## cycle); the frame reads resolve().
func at_time(t: float, want_layers := true) -> Dictionary:
	if markers.is_empty():
		var d0 := DEFAULTS.duplicate()
		d0.merge(mode_amounts(d0.get("view_mode", 2.0)))
		d0["layers"] = []
		return d0
	var f := Frame.new()
	resolve(t, f, want_layers)
	var out := {"view_mode": f.view_mode, "pip_track": f.pip_track, "main_fx": f.main_fx, "inset_show": f.inset_show,
		"inset_fx": f.inset_fx, "threshold": f.threshold, "feather": f.feather, "sat_floor": f.sat_floor}
	if want_layers:
		var layers := []
		for k in f.count:
			var layer := {"env": f.env[k]}
			for n in LAYER_FIELDS.size():
				layer[LAYER_FIELDS[n]] = f.vals[k * FIELD_COUNT + _layer_at[n]]
			layers.append(layer)
		out["layers"] = layers
	return out


## This marker's active span: [time-duration, time] for a ramp, [time, time+duration] for a damp. Exposed so the
## timeline can draw the span without re-deriving the math.
func marker_span(m: Dictionary) -> Vector2:
	var d: float = maxf(0.001, float(m.get("duration", 1.0)))
	var anchor: float = float(m.time)
	var is_damp: bool = int(m.get("kind", 0.0)) == 1
	return Vector2(anchor, anchor + d) if is_damp else Vector2(anchor - d, anchor)


## Flatten a marker to its scalar vector, in VECTOR_FIELDS order.
static func to_vector(m: Dictionary) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	for key: Variant in VECTOR_FIELDS:
		v.append(float(m.get(key, DEFAULTS.get(key, 0.0))))
	return v


## Rebuild a marker dictionary from a vector produced by to_vector().
static func from_vector(v: PackedFloat32Array) -> Dictionary:
	var m := {}
	for i in VECTOR_FIELDS.size():
		m[VECTOR_FIELDS[i]] = v[i] if i < v.size() else DEFAULTS.get(VECTOR_FIELDS[i], 0.0)
	return m


func to_dict() -> Dictionary:
	return {
		"source_path": source_path, "video_path": video_path, "audio_path": audio_path,
		"duration": duration, "clip_in": clip_in, "clip_out": clip_out, "tracks": tracks,
		"main_volume": main_volume, "main_fade_in": main_fade_in, "main_fade_out": main_fade_out,
		"playhead": playhead, "timeline_zoom": timeline_zoom, "timeline_view_start": timeline_view_start,
		"vector_fields": VECTOR_FIELDS, "markers": markers,
	}


func save(path: String) -> bool:
	return Files.write_text(path, JSON.stringify(to_dict(), "\t")).is_empty()


static func load(path: String) -> MaskSession:
	if not FileAccess.file_exists(path):
		return null
	var fa := FileAccess.open(path, FileAccess.READ)
	var raw: Variant = JSON.parse_string(fa.get_as_text())
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var parsed: Dictionary = raw
	var s := MaskSession.new()
	s.source_path = String(parsed.get("source_path", ""))
	s.video_path = String(parsed.get("video_path", ""))
	s.audio_path = String(parsed.get("audio_path", ""))
	s.duration = float(parsed.get("duration", 0.0))
	s.clip_in = float(parsed.get("clip_in", 0.0))
	s.clip_out = float(parsed.get("clip_out", -1.0))
	s.main_volume = float(parsed.get("main_volume", 1.0))
	s.main_fade_in = float(parsed.get("main_fade_in", 0.0))
	s.main_fade_out = float(parsed.get("main_fade_out", 0.0))
	s.playhead = float(parsed.get("playhead", 0.0))
	s.timeline_zoom = float(parsed.get("timeline_zoom", 1.0))
	s.timeline_view_start = float(parsed.get("timeline_view_start", 0.0))
	for t: Variant in parsed.get("tracks", []):
		s.tracks.append(t)
	for m: Variant in parsed.get("markers", []):
		s.markers.append(m)
	s.markers.sort_custom(func(a: Variant, b: Variant) -> Variant: return a.time < b.time)
	s.changed()
	return s
