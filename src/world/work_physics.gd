extends WorkMember
class_name WorkPhysics

## WorkPhysics - what is in things, and what happens to it: a member of a format's work ([Work], [WorkMember];
## next/table_physics.md), made and joined by the member that wants it (the table's at its first thing). On every set it joins:
##
##   - every liquid in a hollow part keeps its volume in that part's inside ([Vessel]) and its surface
##     level in the set's space; it sloshes as its vessel is carried, turns as it is stirred, pours over
##     the rim where it stands above it (a weir's flow, its stream parcels falling under gravity) and
##     rings where anything enters it ([member ripples]);
##   - every grains part is laid into the inside it is drawn in, and every loose part is a body of
##     spheres ([Particles]), asleep on what holds it until something tips, jolts, strikes or presses it;
##   - every other part of every thing is a solid ([ShapeField]) that moves as its thing or part moves;
##   - every free part and loose thing starts out of what is round it, laid as a hand lays it ([method lay_loose]).
##
## Baked, and played as a function of time: the world is stepped once over show time at [constant FPS]
## and kept frame by frame ([member frames]); a picture looks its moment up. A new plan ([method replan])
## is baked again from the last checkpoint before the first act it moved. In the app and a render the
## bake runs on a thread of its own, with a twin of the work's kinematics (the same data, nothing that
## touches a node) handed each new plan; a render and a preview wait for the bake, a live picture never
## does. A set stood again over the same set takes what the last one baked ([method carry], [method
## adopt]) as far as the two plans agree. A preview bakes on a worker ([method bake_until], [method halt]).
##
## The two threads share nothing that either writes: a Godot Dictionary or Array written on one thread
## while another reads it can be moved under the read (a key added for the first time is such a write),
## and a packed array held in a Dictionary is the same array, never a copy. The app's thread reads only
## the frames, under the lock (made whole and never written again, every array in one its own), what was
## made before the bake's thread began (every key the bake finds later is there from the build, empty),
## and its own: the work's channels and copies of the solids ([member Work._solids_ref]), the
## picture's lumps and textures ([member _drawn_mm], [member _wave_tex]), the sprinkles as it knows them
## ([member _sprinkles_drawn], [member _sprinkles_seen]), its timings ([member drawn_profile]). The twin
## is the work's own ([method Work.twin]), handed the plan as the work and its members declare it ([constant
## Work.PLAN_FIELDS], [method WorkMember.work_plan_fields]), the entries copies of its own ([method Work.plan_state]). Probe it
## played as the app plays it: tests/world/episode_bake_probe.gd `--live`.
##
## What it reads of the work is the work's own data (its things and acts, [member Work.materials], [member Work.node], a spot
## [method Work.spot]) and what its members answer (where it bakes, [method Work.solves_here]; what a law's tool meets, [method
## WorkMember.work_meets]), never a format's.
##
## The world is the set's, never the acts': every free part and every movable thing is a body, dormant
## until taken up ([RigidParts]); nothing a frame does looks at a later act further than a hand's pause
## ([method _held_aloft]); so a new draft ([method rebind]) is baked again only from the first moment it
## changes ([method replan]).

## The bake's frames a second, how far ahead of the picture a live bake runs (seconds), and how often it
## keeps a checkpoint (frames) - with how many it keeps beside the first: the latest [constant
## CHECKS_NEAR] one after another (a live bake's horizon), the older spread out, so a plan changed far
## back goes back a few seconds, never to the start.
const FPS := 60
const HORIZON := 20.0
const CHECK_EVERY := 60
const CHECKS_KEPT := 40
const CHECKS_NEAR := 24
## How long after an act its report looks (seconds): what it set falling has landed ([method report]).
const REPORT_AFTER := 1.0
## A part let go further than this from where its act left it (meters) is said so ([method report]).
const LET_GO_OFF := 0.01
## ...and one held back further than this from where its hand has it (meters, [method report]).
const HELD_BACK := 0.01
## A bake carried to another table is taken up to this long before the first moment the plans differ
## (seconds): a solid may move a frame or two either side of its stretch ([method _may_move], [method
## _moves_at]).
const CARRY_MARGIN := 0.25
## How long before its first act a past is baked from (seconds, [member _t0]).
const PAST_LEAD := 1.0
## How far past the last frame baked a live show may run before the log says what is in things is behind (seconds).
const OUTRUN := 0.5
## A live show waits for the bake ([method behind]): from when the bake is less than WAIT_UNDER ahead of
## it until it is WAIT_AHEAD ahead again (seconds) - a stall that bakes a stretch, never one a frame.
const WAIT_UNDER := 0.05
## A part's seat ([method _seat]): what of its thing it touches as built, this near (meters); held this
## near it and this little turned from how it sat, it never meets it; let go this near and this little
## turned, it sits as built.
const SEAT_TOUCH := 0.003
const SEAT_REACH := 0.03
const SEAT_TURN := 0.6
const SEAT_NEAR := 0.015
const SEAT_TILT := 0.35
## ...and one that comes to rest this near its seat by itself (meters, radians) is in it, and welded there.
const SEAT_SNUG := 0.002
const SEAT_SNUG_TILT := 0.05
## ...and a move carries it with its seat that begins and ends with it seated and never takes it further
## from it on the way than this (meters, radians): two hands' bows and sways apart, never a cork drawn
## out and put back.
const SEAT_RIDE := Vector2(0.03, 0.5)
const WAIT_AHEAD := 3.0
## Two holds of a thing less than this apart (seconds) are one: a hand never lets go between one move and the next.
const HOLD_GAP := 0.25
## Held up between moves ([method work_held_up]): how long a hand's unsteadiness takes to come on after a move and to die away
## before the next (seconds).
const HOLD_IN := 0.6
## How far over what is under it a thing a move leaves may be before `act` says it is left in the air (meters, [method
## _aloft_said]).
const ALOFT_GAP := 0.02
## A pinch falls from what holds it: a sprinkle naming a thing the same act moves falls within this much of it (meters), or `act`
## says how far off it falls ([method _sprinkles_said]).
const PINCH_NEAR := 0.03
## What holds up a loose thing woken where it lies ([method _host_under]): a surface facing up this near its spheres, past their
## radius (meters).
const HOST_NEAR := 0.003
## How far down from a place a report looks for what it lies on (meters): a thing's middle stands a few
## centimeters over it - and how far over a vessel what lies on it or in it may stand (meters, [method
## _mover_box]).
const LOOK_DOWN := 0.04
const ON_IT := 0.04
## The longest a hand holds a thing in the air between its moves (seconds), when let go there it would
## fall: a pause - a mortar held over the pot while the other hand puts the pestle back, never the 15 s
## of words before a stir - past it, it is set down where it is ([method _held_aloft]). Too short, a
## mortar held over a cauldron is set down on its rim and tumbles.
const HOLD_MOST := 3.0
## A hand never lets go where what it holds would come down badly ([method _lands_ill]). Past a pause,
## let go, it must not tumble: turned past [constant LAND_TILT] and come down past [constant LAND_DROP],
## tried for [constant LAND_TRIAL] seconds, and not standing in a vessel at the end (a ladle turns as far
## coming to lean on a pot's rim, and comes down a centimeter). Otherwise the hand goes on holding it -
## for its next move if that comes within [constant HOLD_ILL] seconds, and while one is still to come -
## or puts it back where it last rested, over [constant BACK_TIME] seconds.
const LAND_TILT := 0.44
const LAND_DROP := 0.03
const LAND_TRIAL := 3.0
const HOLD_ILL := 8.0
const BACK_TIME := 1.6
## How far a hand putting a thing back lifts it on the way (meters).
const BACK_LIFT := 0.03
## A hand done with a thing whose lowest point is this far under a vessel's rim (meters) lets it lean in that vessel
## ([method _stands_in]).
const STANDS_IN := 0.025
## Let go, would it fall ([method _would_fall])? Tried for [constant LAND_TRIAL] seconds; it falls when
## its lowest point goes further down than FALL_LEAST (meters) - a ladle put back on its rest settles a
## millimeter; a jar a carry left 4 cm over the table, or a feather held up to be shown, falls.
const FALL_LEAST := 0.02
## The least a thin thing's spheres rest at over the table and the solids (meters, [member Particles.rc]).
const CONTACT_LEAST := 0.0004
## A frame's word for a loose thing yet to be a body ([method _wake_loose]), where 1 is one whole and 0
## one broken - and for one lying again where it came to rest ([method _rest_loose]).
const LYING := 2
const RESTED := 3
## A loose thing asleep this long (seconds), whole and held by nothing, lies again where it came to rest, its spheres freed.
const RELEASE_AFTER := 2.0
## What a blade cuts: loose things of these kinds of material ([constant Props.MATERIALS]) - a root, a
## candle, a sheet of paper, cloth, leather ([method Particles._cut_through]).
const CUTS := ["plant", "wax", "paper", "leather", "fabric"]
## What a sheet of gives as it is met ([method Particles.make_soft]): a feather, a leaf, a page, a rag - never a scale of bone or
## a leaf of beaten metal.
const BENDS := ["plant", "paper", "fabric"]
## ...and a soft thing shorter than this (meters) is too small to slice: a seed, a petal.
const SLICE_LEAST := 0.03
## The most grains one grains part is laid as: excess fill is omitted, never represented by larger grains.
const GRAINS_MOST := 240
## How many loose things the plan never names keep room for a body all the same ([method _wakes_of]).
const LOOSE_SPARE := 4
## The liquids: the most vessels a table's are reckoned in; the first sloshing mode's root (an upright
## cylinder's, w0^2 = g xi / R tanh(xi h / R)), how much of a slosh a period loses, how long a swirl
## lasts (seconds), how hard a tool turns it; how long a stream's parcel may fall (seconds).
const LIQUID_MOST := 40
const XI := 1.8412
const SLOSH_DAMP := 0.05
const SWIRL_LIFE := 3.0
const SWIRL_PULL := 3.0
const PARCEL_LIFE := 2.5
## ...looked along its way a frame at a time in steps of this (meters): half a thin wall ([method _solid_on_way]).
const PARCEL_STEP := 0.0015
## A stream drawn: its thinnest and thickest (meters).
const STREAM_R := Vector2(0.0004, 0.004)
## Ripples and splashes: how high a ring rises for what struck it (meters a kilogram-meter-a-second, and
## its least and most); a splash's drops - one for every SPLASH_MASS (kilograms) of the thing that
## entered, if it entered faster than SPLASH_SPEED (meters a second), thrown up at SPLASH_UP of that
## speed, no more than DROPS_EACH: a stone dropped from a hand's height throws a few a centimeter or two,
## and a resin tear, a slip or a pinch of anything none; how long a splash's drops fly at most (seconds),
## and how many drops are drawn at once.
const RING_GAIN := 6.0
const RING := Vector2(0.0002, 0.0025)
const SPLASH_MASS := 0.002
const SPLASH_SPEED := 0.5
const SPLASH_UP := 0.35
const DROPS_EACH := 8
const DROP_LIFE := 0.7
const DROPS := 64
## How many of the table's first frames draw the copies that have the GPU build what a stream and the
## drops need ([method _drawn_nodes]) before they are freed: a frame or two can pass before a table's
## first is drawn.
const WARM_TICKS := 4
## A solid's surface, by its kind of material ([constant Props.MATERIALS]): its friction, static and
## kinetic, against what rests on it - met with that thing's own as their geometric mean. Polished metal
## and glass are slick: a resin tear dropped on a bronze pestle lying across its mortar slides off it
## into the bowl, where stone and cloth hold it.
const SURFACES := {"metal": Vector2(0.35, 0.25), "glass": Vector2(0.35, 0.25), "crystal": Vector2(0.35, 0.25),
	"ceramic": Vector2(0.45, 0.35), "bone": Vector2(0.4, 0.3), "wax": Vector2(0.4, 0.3), "stone": Vector2(0.6, 0.45),
	"wood": Vector2(0.5, 0.4), "paper": Vector2(0.6, 0.5), "leather": Vector2(0.6, 0.5), "fabric": Vector2(0.7, 0.55),
	"plant": Vector2(0.6, 0.5), "powder": Vector2(0.7, 0.55)}
const SURFACE_ELSE := Vector2(0.5, 0.4)
## How deep what falls into a liquid dents its surface for the ring it makes ([member ripples]' `size`) - the dent's
## depth, a share of it.
const DENT := 0.8
## A bubble this big (meters, its radius) breaking rings a liquid's surface ([Boil]): a simmer's are smaller, and only drawn.
const BUBBLE_RINGS := 0.002
## How a liquid stirs ([method _agitation]): the least of any, and how much a radian a second of its swirl adds.
const AGITATION_LEAST := 0.2
const AGITATION_SWIRL := 0.25
## A tool's vortex ([method _liquids_step]): as a share of the surface's radius, the least its core is.
const SWIRL_CORE := 0.25
## The most bubbles a liquid's surface is drawn with at once ([method _draw_liquids]): the biggest.
const BUBBLES_DRAWN := 16
## A grain drawn: how much larger than its sphere its lump is, so a heap reads whole.
const LUMP := 1.25
const GRAVITY := 9.81
## A hinge that hangs swings ([method _find_swings]): its weight hangs below its pivot at least this far
## (meters), no further to the side than below; its pivot's own drag (a share of its swing lost a
## second), how much of its speed it keeps off a stop, its substeps a frame; still below this (radians a
## second, and radians a second squared of what pulls it) for this long (seconds), it rests - and how
## fine a part's mass is sampled at most (cells along a side).
const SWING_HANG := 0.0005
const SWING_DAMP := 0.8
const SWING_BOUNCE := 0.25
const SWING_STEPS := 4
const SWING_STILL := Vector2(0.004, 0.02)
const SWING_REST := 0.5
const MASS_CELLS := 24
## A free part or a loose thing built deeper than LAY_DEEP in what is round it (meters) is laid out of it ([method lay_loose]):
## deeper than any fit a set dresser makes (a cork in its neck). It is lifted LAY_STEP at a time until it is in nothing deeper
## than LAY_TOUCH, then lowered back to that within LAY_FINE - sunk into what it stands on, it comes out within LAY_MOST; one that
## does not is through something (a vial through a rack's bar drawn with no holes), the set dresser's, and is left as built. Met
## by at most LAY_POINTS of its surface and of each solid round it.
const LAY_DEEP := 0.002
const LAY_STEP := 0.002
const LAY_TOUCH := 0.0003
const LAY_FINE := 0.0001
const LAY_MOST := 0.02
const LAY_POINTS := 240
## What stands in a liquid raises it ([method _level_of]): a body's matter met by at most this many
## points, and a moving vessel's inside by every this many of its own.
const MATTER_POINTS := 300
const INSIDE_STEP := 4

const _LIQUID := preload("res://shaders/prop_liquid.gdshader")
## A liquid this clear is seen through (prop_liquid_clear.gdshader), and clouds as what is rinsed in it
## builds up (the painter's rinse water). A brew, ink or wine below it keeps the opaque body.
const CLEAR_LIQUID := 0.5
const _LIQUID_CLEAR := preload("res://shaders/prop_liquid_clear.gdshader")

## What it does in the work ([WorkMember]): each thing taken, every loose thing laid out of what it was built in before the rest
## stand, built from it all, planned and bound again as the acts are, drawn as far as each moment, and let go with the set.
func work_took(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	take(ti, t, b, node, first)


func work_build_first(_sound: Dictionary) -> void:
	lay_loose()


func work_built() -> void:
	build()
	for n in notes:
		work.notes.append(n)


func work_planned() -> void:
	replan()


func work_rebound() -> void:
	rebind()


func work_tick(t: float, solver: bool) -> void:
	if solver:
		tick(t)


func work_clear() -> void:
	clear()


func work_moves(key: int) -> bool:
	return _rigid_of.has(key)


## Where the bake has thing [param ti] - a rigid body - while the acts are not being checked and the bake is not behind.
func work_solved_thing(ti: int, t: float) -> Variant:
	return thing_pose_of(ti, t) if not work._planned and not _outran_ch(["t%d:pose" % ti], t) else null


## Where the bake has free part [param wi], held or let go (a loose thing, or a part the work picks up).
func work_solved_part(wi: int, t: float) -> Variant:
	var w: Dictionary = (work.works[wi] as Dictionary)["w"]
	return pose_of(wi, t) if not _outran(wi, t) and not (work._planned and not bool(w.get("loose", false))) else null


func work_fill(wi: int, t: float) -> float:
	return liquid_volume(wi, t)


func work_token() -> Variant:
	return _outrun


## Where a hinge is, as the physics has swung it (as it was made where it has not).
func work_swing(wi: int, t: float) -> Variant:
	var s: Variant = swing_of(wi, t)
	return float(s) if s != null else float(work.swings[wi])


## A part posed: a sheet bent as it lies, a loose thing ground to pieces drawn as its pieces, and what it had it as kept for the
## next frame to ask whether anything of it changed ([method Work._settled]).
func work_pose_part(wi: int, t: float, kept: float) -> void:
	var wk: Dictionary = work.works[wi]
	var w: Dictionary = wk["w"]
	var node: Node3D = wk["node"]
	if bool(w.get("loose", false)) and bends(wi):
		_bend_sheet(wi, bend_of(wi, t) if not _outran(wi, t) and not work._planned else null)
	if node.visible and bool(w.get("loose", false)) and not whole(wi, t):
		node.visible = false
	_drawn_of[wi] = [pose_of(wi, t) if (_rigid_of.has(wi) or _loose_of.has(wi)) else null, kept > 1e-9,
		whole(wi, t) if _loose_of.has(wi) else true]


func work_tick_after(t: float) -> void:
	draw_liquids(t)


## Whether what the physics has part [param wi] as is as it was last drawn ([method WorkMember.work_settled]).
func work_settled(wi: int, t: float) -> bool:
	var was: Array = _drawn_of.get(wi, [])
	if was.is_empty():
		return false
	if _rigid_of.has(wi) or _loose_of.has(wi):
		var bp: Variant = pose_of(wi, t)
		if typeof(bp) != typeof(was[0]) or (bp is Transform3D and not (bp as Transform3D).is_equal_approx(was[0])):
			return false
		if _loose_of.has(wi) and whole(wi, t) != bool(was[2]):
			return false
		# ...and a sheet's bend, its pose still
		if bends(wi):
			return false
	if (liquid_volume(wi, t) > 1e-9) != bool(was[1]):
		return false
	return true


## A thing a move left touching nothing, held up there as a hand holds it ([method Work._aloft]): its touching found once, where
## nothing drifts.
func work_held_up(ch: String, e: Dictionary, next: Dictionary, t: float) -> Variant:
	if _steady or bool((e["track"] as Dictionary).get("down", false)):
		return 0.0
	var key := ch + str(((e["end"] as Transform3D).origin * 1000.0).round())
	if not work._aloft_of.has(key):
		# its touching found where nothing drifts - nor asks again while it is found
		work._aloft_of[key] = false
		_steady = true
		work._aloft_of[key] = work._aloft(ch, e["end"], float(e["s1"]))
		_steady = false
	if not bool(work._aloft_of[key]):
		return 0.0
	var up := smoothstep(0.0, HOLD_IN, t - float(e["s1"]))
	if not next.is_empty():
		up *= smoothstep(0.0, HOLD_IN, float(next["s0"]) - t)
	return up


## SHEET [param wi] bent by [param off] ([method WorkPhysics.bend_of]), its meshes made ready the first time it is asked.
func _bend_sheet(wi: int, off: Variant) -> void:
	if not sheet_bends.has(wi):
		var list: Array = []
		var node: Node3D = (work.works[wi] as Dictionary)["node"]
		var built: Transform3D = loose_built(wi) * work._world_of(node).affine_inverse()
		var skin: Dictionary = loose[int(_loose_of[wi])]["surface"]
		var stack: Array = [node]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			var mi := n as MeshInstance3D
			if mi != null and mi.mesh != null:
				var bend := SheetBend.of(mi, built * work._world_of(mi), sheet_points(wi), skin)
				if bend != null:
					list.append(bend)
		sheet_bends[wi] = list
	for b: Variant in (sheet_bends[wi] as Array):
		(b as SheetBend).apply(off)


## The work this is a member of - held weakly: the work holds this, and two RefCounted that hold each
## other are never freed - and the twin of its kinematics the bake reads ([method Work.twin]).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var twin: Work
## What it had each part as when it was last drawn (work -> [its pose, its fill, whether whole], [method work_settled]), and each
## sheet that bends -> its meshes' [SheetBend]s, made as it is first drawn (what is written on the sheet bends with them).
var _drawn_of := {}
var sheet_bends := {}
var _steady := false          # while a thing's touching is found ([method work_held_up]): nothing drifts
## A probe that plays as the app plays (tests/world/episode_bake_probe.gd `--live`): the bake on a
## thread of its own, as a live show's is, though a test's process waits on the caller's ([method ShowFeed.render_waits]).
static var threaded := false
var _work_ref: WeakRef = null
var sim := Particles.new()
## The parts the work picks up, as rigid bodies ([method _make_rigid]), and each one's work -> its body.
var rigid := RigidParts.new()
var _rigid_of := {}

# [{field, owner ("t"/"w"), oi, local (the owner's node -> the part's space), box, thing, wi, shown (a work whose `shown` says it
# is there)}]
var solids: Array = []
var liquids: Array = []       # [{solid, vessel, wi, node, mat, name, thing, color, built_v, full_v, plugs, made}]
var grains: Array = []        # [{name, thing, wi, ids, mm, solid}]
var loose: Array = []         # [{wi, thing, body, n0, name, mm}]
var _matter := {}             # a table material's name -> its matter row in [member sim]
var _vessel_of := {}          # solid -> its liquid
var _loose_of := {}           # work -> its loose entry
var _bo_n := 0                # how many points the sheets that bend have, all told: what a frame keeps of each ([method bend_of])
var _lying_at := {}           # a cell of Particles.AWAKE_CELL -> the loose entries that lie near it, as built
var _hold_spans := {}         # loose work -> the stretches the work holds it, this plan ([method _held_at])
var _with_seat_of := {}       # a part's move and its seat -> whether the move carries it with its seat ([method _with_seat])
var _wet_ids: Variant = null  # this frame's spheres in each liquid ([method _wet_now]); null as built

var frames: Array = []        # {x, r, alive, bp, bi, liq, hit} a frame
var parcels: Array = []       # [{t0, p, v, vol, from, t1, into}]
var ripples: Array = []       # [{t, liquid, at, size}]
var pieces: Array = []        # [{li, body, D, planes, key}]: each piece a blade cut, as it was cut ([method _cut])
var _piece_at := {}           # body -> its latest piece
var _piece_nodes := {}        # a piece's key -> its node, made the first time it is drawn
var splashes: Array = []      # [{t, at, color, size, k}]
var breaks: Array = []        # [{t, at, size}]: each piece broken off, as it breaks (the work heard hears it)
var _liq: Array = []          # the liquids' own state as it is baked
# a held move (a loose thing's, a rigid part's) -> it re-based on where the physics had it as it began
var _held := {}
# [{wi, pivot, axis, c, m, i0, hung: [{wi, at, m}], own: {solid: true}, under: {solid: hung k}, a, w, ...}]
var _swing: Array = []
var _swing_at := {}           # a swinging hinge's work -> its place in [member _swing]
var _ck: Array = []           # checkpoints
var _k := 0                   # frames baked
var _runs_seen: Array = []    # the plan last baked
var _chan_seen := {}          # ...its channels ([method replan])
var _owner_pose := {}         # "t3"/"w7" -> [last t, its pose]
var _intervals := {}          # "t3"/"w7" -> [[s0, s1], ...] when it may move
var _spans: Variant = null    # every stretch anything on the table may move in, in order (Vector2s), once a plan
var _sprinkles: Array = []    # [{act, track, grains, owner, key, done}] - the bake's: every key made with it, only written after
# [{grains, wi, spots (its host's space as built), host, mi, done}] - grains a work brings later ([method _reveal_step])
var _reveals: Array = []
var _reveal_chs := {}         # ...the `grow` channels that bring them, which the bake reads ([method replan])
var _sync := true
var _thread: Thread = null
var _lock := Mutex.new()
var _sem: Semaphore = null
var _quit := false
var _want := 0.0
var _pending: Variant = null
var _root: Node3D
var _drawn: Variant = null    # the frame last drawn
var _streams: Array = []      # [ImmediateMesh nodes]
var _drops: MultiMeshInstance3D = null
var _clear_at := 0.0          # where the bake was restarted from
## Where the bake begins in show time (seconds, never after 0): its first frame's moment. A reading
## started mid-way (a scrub) places what was done before its first words at times before 0 ([method
## BeatsPart.place]), and the bake begins there, so what is in things on the first frame shown is what
## those acts left, never as it was built.
var _t0 := 0.0
var _layout := 0              # what this table's physics is made of, as a number ([method _layout_of])
var _carried: Variant = null  # a bake from a table stood before, until the first plan is taken ([method adopt])
var _halt := false              # a bake given up ([method halt])
var _outrun := false            # a live show past the last frame baked, as last said
var _behind := false            # a live show waiting for the bake ([method behind])
var notes := PackedStringArray()
## A probe's: whether each stepped frame's cost is kept by section ([method _spent]), and what it came to.
var profiling := false
var profile := {}
## ...and the picture's own, drawn on the app's thread ([method tick]): kept apart, since the bake's
## thread writes [member profile] as it steps while the picture draws.
var profiling_drawn := false
var drawn_profile := {}
var _liquid_of_work := {}     # work -> the liquid it is ([method liquid_volume])
var _woke := PackedInt32Array()     # the bodies woken so far, in the order they woke: what a frame keeps ([method _record])
# body -> its place in [member _woke], or -1 - the bake's own: anyone else reads a frame's `wk`
var _rank_of := PackedInt32Array()
var _drawn_parts: Array = []  # the frame's particles as last drawn: [alive, owner, broken, cut, body, places, radii]
## What the picture draws with, its own ([method _drawn_tables]): a lump owner (a grain set, or 1000 + a
## loose thing) -> its MultiMesh, and each loose thing's work. The bake's thread writes into the grains'
## and loose things' own Dictionaries as it goes, so the app's thread reads none of them, and none of
## the twin's ([member twin]): only the frames, under the lock.
var _drawn_mm := {}
var _loose_wi := PackedInt32Array()
## The sprinkles as the app's thread knows them ([method _drawn_tables]): each one's key, act and
## track, copied as the acts are taken up - what [method replan] reads, never the bake's own.
var _sprinkles_drawn: Array = []
## When each sprinkle fell in the plan last handed over (its key -> its stretch, [method replan]): the
## app's thread's own - the sprinkle's Dictionary is the bake's, which writes how much of it has fallen as it goes
var _sprinkles_seen := {}
# liquid -> [its ripples' texture, the frame's bytes it was last written from] ([method _wave_texture])
var _wave_tex := {}
var _liq_views: Array = []        # by liquid, as a frame draws it ([LiquidView], [method _liquid_view])


## What a baked frame draws on the liquids' surfaces ([method _draw_liquids]), typed - made with the frame, as its `surf`: each
## liquid's sixteen numbers (the frame's `liq`), the rings running on it (where each began, the table's space, when and how
## big), its ripples' heights as bytes (null at rest), its dip and whether it is sunk under another.
class Surfaces:
	var liq := PackedFloat32Array()
	var ring_at: Array = []       # by liquid: PackedVector3Array
	var ring_t: Array = []        # ...PackedFloat64Array
	var ring_size: Array = []     # ...PackedFloat64Array
	var waves: Array = []
	var dips := PackedVector2Array()
	var sunk := PackedByteArray()

	static func of(liq_now: PackedFloat32Array, rings: Array, waves_now: Array, dips_now: PackedVector2Array,
			sunk_now: PackedByteArray) -> Surfaces:
		var out := Surfaces.new()
		out.liq = liq_now
		out.waves = waves_now
		out.dips = dips_now
		out.sunk = sunk_now
		for list: Variant in rings:
			var at := PackedVector3Array()
			var t := PackedFloat64Array()
			var size := PackedFloat64Array()
			for rd: Variant in list:
				at.append((rd as Dictionary)["at"])
				t.append(float((rd as Dictionary)["t"]))
				size.append(float((rd as Dictionary)["size"]))
			out.ring_at.append(at)
			out.ring_t.append(t)
			out.ring_size.append(size)
		return out


## A liquid as a frame draws it: its nodes (the inside it is drawn as, made as it is first poured), whether it was made with its
## thing, its ripples and the work it is in, and how hard that boils it ([Boil]).
class LiquidView:
	var L: Dictionary = {}
	var nodes: Array = []
	var made := false
	var waves: SurfaceWaves = null
	var wi := -1
	var boil_ch := ""
	var boil_at: Callable
# a stream and the drops drawn at nothing's size as the table stands, then freed ([method _drawn_nodes])
var _warm: Array = []
var _warm_ticks := 0
var _turn_of: Array = []      # each particle's own turn, drawn ([method _draw_particles])
## Where the last plan taken up began to be baked again (seconds of show): what a new plan cost.
var resumed_at := 0.0
## What [method lay_loose] found built in something: `[{wi, deep (meters), in (what, in words), laid (false: through it, left as
## built), moved (meters)}]` - the set dresser's to hear.
var laid: Array = []
## How far ahead of the picture a live bake runs (seconds): [constant HORIZON] while the show plays and,
## while it is paused, as far as its format asks ([method work_reach]).
var reach := HORIZON


# --- what is on the table -------------------------------------------------------------------------------

## THING [param ti] ([param t] as made safe, [param b] as [method Props.build] built it, standing as [param node]), its
## works numbered from [param first]: its solids, liquids, grains and loose parts, kept.
func take(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	var wnode := {}
	for k in (b.get("works", []) as Array).size():
		wnode[((b["works"] as Array)[k] as Dictionary)["node"]] = first + k
	var mats: Dictionary = work.materials
	for s: Variant in b.get("solids", []):
		var sd: Dictionary = s
		var part: Dictionary = sd["part"]
		var own := _owner_of(sd["holder"], node, wnode)
		var local: Transform3D = (own["local"] as Transform3D) * (sd["xform"] as Transform3D)
		var entry := {"part": part, "owner": own["owner"], "oi": own["oi"], "local": local, "box": sd["box"], "thing": ti,
			"wi": own.get("wi", -1), "meshes": sd.get("meshes", []), "holder": sd["holder"], "xform": sd["xform"],
				"loose": own.get("loose", -1)}
		if _is_liquid(part, mats):
			entry["liquid_part"] = true
		# A BLADE ([method Particles._cut_through]): what it comes down through, it cuts
		if bool(part.get("edge", false)):
			entry["edge"] = true
		solids.append(entry)
	for g: Variant in b.get("grains", []):
		var gd: Dictionary = g
		var own := _owner_of(gd["holder"], node, wnode)
		var gwi := int(own.get("wi", -1))
		grains.append({"part": gd["part"], "owner": own["owner"], "oi": own["oi"], "local": (own["local"] as Transform3D)
			* (gd["xform"] as Transform3D),
			"thing": ti, "wi": gwi,
				"name": String(((gd["part"] as Dictionary).get("work", {}) as Dictionary).get("name", "grains")),
			"holder": gd["holder"]})


## EVERY FREE PART AND LOOSE THING STARTS OUT OF WHAT IS ROUND IT, whatever the set dresser wrote (a pestle's head built through
## its mortar's floor): called as the work is built ([method Work.build]), before anything is measured from where the parts
## stand. One built deeper than [constant LAY_DEEP] in a solid or the table's top is laid as a hand lays it: lowered from above
## where it was written to where it first meets what is under it, then - a part the work picks up - let go there ([method
## RigidParts.trial]), so it rests in the bowl, leaning where it leans, never in its wall; one that would tumble from there stays
## as it was lowered. Its node is moved, and all it holds with it. The same table is laid the same; what is laid, or left through
## something, is said in the log.
func lay_loose() -> void:
	# ...each solid's field, and where it stands as built (from the nodes: nothing has been measured from them yet)
	var at: Array = []
	for sd: Variant in solids:
		var d: Dictionary = sd
		if bool(d.get("liquid_part", false)):
			at.append(null)
			continue
		if not d.has("field"):
			d["field"] = ShapeField.of(d["part"], d["box"])
		var owner: Node3D = (work.things[int(d["thing"])] as Dictionary)["node"] if String(d["owner"]) == "t" \
			else (work.works[int(d["oi"])] as Dictionary)["node"]
		at.append(work._world_of(owner) * (d["local"] as Transform3D))
	# ...a thing's parts in the order they hang: one laid carries what is in it before that is looked at
	for wi in work.works.size():
		var wk: Dictionary = work.works[wi]
		if String(wk["kind"]) != "free":
			continue
		var wn: Node3D = wk["node"]
		# ...what moves with it (all that hangs in it), what of that is its own (not a free part in it, which is looked at
		# itself), and what is round it: every other solid near it as built - never a liquid, a loose thing (which gives) or one
		# not yet shown
		var inner: Array = []
		for o in work.works.size():
			if o != wi and String((work.works[o] as Dictionary)["kind"]) == "free" \
				and wn.is_ancestor_of((work.works[o] as Dictionary)["node"]):
				inner.append((work.works[o] as Dictionary)["node"])
		var moved := PackedInt32Array()
		var own := PackedInt32Array()
		var mine := AABB()
		for si in solids.size():
			if at[si] == null:
				continue
			var holder: Node = (solids[si] as Dictionary)["holder"]
			if holder == wn or wn.is_ancestor_of(holder):
				moved.append(si)
				if not inner.any(func(n: Node3D) -> bool: return n == holder or n.is_ancestor_of(holder)):
					var b: AABB = (at[si] as Transform3D) * ((solids[si] as Dictionary)["box"] as AABB)
					mine = b if own.is_empty() else mine.merge(b)
					own.append(si)
		if own.is_empty():
			continue
		# ...as far up as it may be lifted
		var reach := mine.grow(0.004)
		reach.size.y += LAY_MOST
		var round := PackedInt32Array()
		for si in solids.size():
			var d: Dictionary = solids[si]
			if at[si] == null or moved.has(si) or int(d["loose"]) >= 0 or not _shown_as_built(d):
				continue
			if ((at[si] as Transform3D) * (d["box"] as AABB)).intersects(reach):
				round.append(si)
		var deep := _lay_depth(own, round, at, Transform3D.IDENTITY)
		if float(deep["deep"]) <= LAY_DEEP:
			continue
		# Lowered from above: lifted a step at a time until it is clear, then back down to where it meets what is under it
		var lo := 0.0
		var hi := LAY_STEP
		while hi <= LAY_MOST and float(_lay_depth(own, round, at, Transform3D(Basis.IDENTITY, Vector3.UP * hi))["deep"]) \
			> LAY_TOUCH:
			lo = hi
			hi += LAY_STEP
		if hi > LAY_MOST:
			print("ghost: %s is built %.1f mm into %s and is not clear of it within %.0f cm over it (through it, or in its wall): left as built" % [work._part_label(wi),
				float(deep["deep"]) * 1000.0, _lay_label(int(deep["in"])), LAY_MOST * 100.0])
			laid.append({"wi": wi, "deep": float(deep["deep"]), "in": _lay_label(int(deep["in"])), "laid": false, "moved": 0.0})
			continue
		while hi - lo > LAY_FINE:
			var mid := (lo + hi) * 0.5
			if float(_lay_depth(own, round, at, Transform3D(Basis.IDENTITY, Vector3.UP * mid))["deep"]) > LAY_TOUCH:
				lo = mid
			else:
				hi = mid
		var lay := Transform3D(Basis.IDENTITY, Vector3.UP * hi)
		# ...and let go there, a part the work picks up: it comes to rest as it would (a loose thing's spheres settle it once
		# woken)
		if not bool((wk["w"] as Dictionary).get("loose", false)):
			var rest: Variant = _lay_trial(wi, own, round, at, lay)
			if rest != null:
				lay = (rest as Transform3D) * lay
		print("ghost: %s is built %.1f mm into %s: laid as a hand lays it, %.1f mm from where it was written"
			% [work._part_label(wi),
			float(deep["deep"]) * 1000.0, _lay_label(int(deep["in"])), _lay_span(own, at, lay) * 1000.0])
		laid.append({"wi": wi, "deep": float(deep["deep"]), "in": _lay_label(int(deep["in"])), "laid": true,
			"moved": _lay_span(own, at, lay)})
		var parent := work._parent_world(wn)
		wn.transform = parent.affine_inverse() * (lay * work._world_of(wn))
		for si in moved:
			at[si] = lay * (at[si] as Transform3D)


## Whether solid [param d] is there as built: what is not yet shown (a part hidden until an act brings it) meets nothing.
func _shown_as_built(d: Dictionary) -> bool:
	var wi := int(d.get("wi", -1))
	if wi < 0:
		return true
	return float((((work.works[wi] as Dictionary)["w"] as Dictionary).get("start", {}) as Dictionary).get("shown", 1.0)) > 0.5


## How deep solids [param own], moved [param m] from where [param at] has them, stand in solids [param round] or the table's top -
## and how deep each of those stands in them, so a thin rim between their points is met: `{deep (meters), in (the solid it is
## deepest in; -1 the table)}`. [constant LAY_POINTS] points of each at most.
func _lay_depth(own: PackedInt32Array, round: PackedInt32Array, at: Array, m: Transform3D) -> Dictionary:
	var deep := 0.0
	var deep_in := -1
	var mine := AABB()
	var own_x: Array = []
	var own_inv: Array = []
	for k in own.size():
		var xf: Transform3D = m * (at[own[k]] as Transform3D)
		own_x.append(xf)
		own_inv.append(xf.affine_inverse())
		var b := xf * ((solids[own[k]] as Dictionary)["box"] as AABB)
		mine = b if k == 0 else mine.merge(b)
	var round_inv: Array = []
	var round_box: Array = []
	for si in round:
		round_inv.append((at[si] as Transform3D).affine_inverse())
		round_box.append(((at[si] as Transform3D) * ((solids[si] as Dictionary)["box"] as AABB)).grow(0.002))
	for k in own.size():
		var spts := ((solids[own[k]] as Dictionary)["field"] as ShapeField).surface_points()
		var every := maxi(1, spts.size() / LAY_POINTS)
		for j in range(0, spts.size(), every):
			var p: Vector3 = (own_x[k] as Transform3D) * spts[j]
			if -p.y > deep:
				deep = -p.y
				deep_in = -1
			for r in round.size():
				if not (round_box[r] as AABB).has_point(p):
					continue
				var dd := -float(((solids[round[r]] as Dictionary)["field"] as ShapeField).sample((round_inv[r] as Transform3D)
					* p).x)
				if dd > deep:
					deep = dd
					deep_in = round[r]
	for r in round.size():
		var si := round[r]
		var sd: Dictionary = solids[si]
		var xf: Transform3D = at[si]
		if not (round_box[r] as AABB).intersects(mine.grow(0.002)):
			continue
		var spts := (sd["field"] as ShapeField).surface_points()
		var every := maxi(1, spts.size() / LAY_POINTS)
		for j in range(0, spts.size(), every):
			var p: Vector3 = xf * spts[j]
			if not mine.grow(0.002).has_point(p):
				continue
			for k in own.size():
				var lp: Vector3 = (own_inv[k] as Transform3D) * p
				if not ((solids[own[k]] as Dictionary)["box"] as AABB).grow(0.002).has_point(lp):
					continue
				var dd := -float(((solids[own[k]] as Dictionary)["field"] as ShapeField).sample(lp).x)
				if dd > deep:
					deep = dd
					deep_in = si
	return {"deep": deep, "in": deep_in}


## Free part [param wi] (its solids [param own] where [param at] has them, moved [param lay]) let go among solids [param round] as
## they stand, for [constant LAND_TRIAL] seconds ([method RigidParts.trial] on a body of its own, nothing else moving): the motion
## it comes to rest by, from there - or null where it would end in something.
func _lay_trial(wi: int, own: PackedInt32Array, round: PackedInt32Array, at: Array, lay: Transform3D) -> Variant:
	var world: Array = []
	for si in solids.size():
		var sd: Dictionary = solids[si]
		var xf: Transform3D = Transform3D.IDENTITY if at[si] == null \
			else ((lay * (at[si] as Transform3D)) if own.has(si) else (at[si] as Transform3D))
		world.append({"field": sd.get("field"), "box": sd["box"], "xf": xf, "xf0": xf, "xf00": xf, "inv": xf.affine_inverse(),
			"wbox": (xf * (sd["box"] as AABB)).grow(0.001), "moving": false, "jolt": 0.0, "dt": 1.0 / float(FPS), "wpts": null,
				"wpts_xf": Transform3D(),
			"on": own.has(si) or round.has(si), "mu": _surface_friction(String((sd["part"] as Dictionary).get("material", "")))})
	var xfs: Array = []
	var masses: Array = []
	for si in own:
		xfs.append((world[si] as Dictionary)["xf"])
		masses.append(_mass_at(solids[si], (world[si] as Dictionary)["xf"]))
	var made := _made_body(own, xfs, masses)
	if made.is_empty():
		return null
	var scratch := RigidParts.new()
	scratch._solids = world
	scratch._top = 0.0
	var bi := scratch.add(wi, own, xfs, float(made["m"]), made["i"], made["c"], made["pts"], (world[own[0]] as Dictionary)["mu"],
		-1, Transform3D.IDENTITY)
	var tr := scratch.trial(bi, LAND_TRIAL, 1.0 / float(FPS))
	var end: Transform3D = tr["pose"]
	# ...where it comes to rest there: never tumbling away, as a hand lets go of nothing that would ([method _lands_ill]), nor
	# into anything
	if bool(tr["falling"]) or float(tr["turned"]) > LAND_TILT or float(_lay_depth(own, round, at, end * lay)["deep"]) > LAY_DEEP:
		return null
	return end


## How far any point of solids [param own] (where [param at] has them) goes moved [param m] (meters).
func _lay_span(own: PackedInt32Array, at: Array, m: Transform3D) -> float:
	var most := 0.0
	for si in own:
		var xf: Transform3D = at[si]
		var b: AABB = (solids[si] as Dictionary)["box"]
		for k in 8:
			var p := xf * b.get_endpoint(k)
			most = maxf(most, (m * p).distance_to(p))
	return most


## What a part is laid out of, in words: a solid's label, or the table's top.
func _lay_label(si: int) -> String:
	return _solid_label(si) if si >= 0 else "the table's top"


## Whether [param part] is of the liquid material.
static func _is_liquid(part: Dictionary, mats: Dictionary) -> bool:
	var m: Variant = mats.get(String(part.get("material", "")))
	return m is Dictionary and String((m as Dictionary).get("kind", "")) == "liquid"


## Where a part hanging in [param holder] is carried from: its nearest working node (a work of the
## thing) or the thing's own [param node] - and its place in that node's space.
func _owner_of(holder: Node3D, node: Node3D, wnode: Dictionary) -> Dictionary:
	var xf := Transform3D.IDENTITY
	var n: Node = holder
	var loose_wi := -1
	var owner := {}
	while n != null and n != node:
		if wnode.has(n) and owner.is_empty():
			var wi := int(wnode[n])
			owner = {"owner": "w", "oi": wi, "wi": wi, "local": xf}
		if wnode.has(n) and bool(((work.works[int(wnode[n])] as Dictionary)["w"] as Dictionary).get("loose", false)):
			loose_wi = int(wnode[n])
		if owner.is_empty():
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	if owner.is_empty():
		owner = {"owner": "t", "oi": -1, "local": xf}
	owner["loose"] = loose_wi
	return owner


## Everything ready, once every thing stands and the acts are found ([method Work.build]): the
## twin, the solids' fields, the vessels and their liquids, the grains laid, the loose bodies made - and,
## in the app, the bake's thread.
func build() -> void:
	_root = work.node
	for i in solids.size():
		(solids[i] as Dictionary)["oi"] = int((solids[i] as Dictionary)["thing"]) if String((solids[i] as Dictionary)["owner"]) \
			== "t" else int((solids[i] as Dictionary)["oi"])
	for g: Variant in grains:
		(g as Dictionary)["oi"] = int((g as Dictionary)["thing"]) if String((g as Dictionary)["owner"]) == "t" \
			else int((g as Dictionary)["oi"])
	_make_twin()
	# The solids: every part but a liquid, a loose thing's own, or a part of nothing (an empty mesh)
	var kept: Array = []
	var liquid_parts: Array = []
	var loose_parts := {}
	for s: Variant in solids:
		var sd: Dictionary = s
		if bool(sd.get("liquid_part", false)):
			liquid_parts.append(sd)
			continue
		if int(sd["loose"]) >= 0:
			if not loose_parts.has(int(sd["loose"])):
				loose_parts[int(sd["loose"])] = []
			(loose_parts[int(sd["loose"])] as Array).append(sd)
			continue
		# (made already where a loose part was laid out of what it was built in, [method lay_loose])
		if not sd.has("field"):
			sd["field"] = ShapeField.of(sd["part"], sd["box"])
		# ...its surface's points made now, before any bake runs beside the picture: both ask them
		# ([RigidParts] as a body meets it, the work as a plan sets a thing down by it), so they are not
		# first made on two threads at once ([method ShapeField.surface_points])
		(sd["field"] as ShapeField).surface_points()
		sd["mu"] = _surface_friction(String((sd["part"] as Dictionary).get("material", "")))
		sd["rest"] = _pose_owner(sd, 0.0) * (sd["local"] as Transform3D)
		# A tube is thin by its diameter, however far its path bends. Other shapes must be thin in two dimensions.
		var sz: Vector3 = (sd["box"] as AABB).size * (sd["rest"] as Transform3D).basis.get_scale()
		var sides := [sz.x, sz.y, sz.z]
		sides.sort()
		sd["thin"] = float(sides[1]) < Particles.THIN_TOOL
		var field: ShapeField = sd["field"]
		if field.kind == "capsules":
			var widest := 0.0
			for rad in field.caps_r:
				widest = maxf(widest, rad)
			var scale := (sd["rest"] as Transform3D).basis.get_scale() * field.scale
			sd["thin"] = widest * 2.0 * maxf(scale.x, maxf(scale.y, scale.z)) < Particles.THIN_TOOL
		sd["shown_ch"] = "w%d:shown" % int(sd["wi"]) if int(sd["wi"]) >= 0 else ""
		kept.append(sd)
	solids = kept
	# ...whose fields the work and its twin set things down by ([method Work._foot])
	work._solids_ref = solids
	twin.adopt_plan({"_solids_ref": solids})
	for si in solids.size():
		var sd: Dictionary = solids[si]
		sd["xf"] = sd["rest"]
		sd["xf0"] = sd["rest"]
		sd["xf00"] = sd["rest"]
		sd["inv"] = (sd["rest"] as Transform3D).affine_inverse()
		sd["wbox"] = ((sd["rest"] as Transform3D) * (sd["box"] as AABB)).grow(0.001)
		sd["moving"] = false
		sd["jolt"] = 0.0
		sd["dt"] = 1.0 / float(FPS)
		sd["on"] = true
		# ...and every key the bake finds later, empty: its points where it stands ([RigidParts]), its
		# matter and its mass - a key first given on the bake's thread moves the Dictionary under any read
		# on the app's, so none is given after now
		sd["wpts"] = null
		sd["wpts_xf"] = Transform3D()
		sd["matter_pts"] = null
		sd["mass"] = null
	_make_liquids(liquid_parts)
	# ...and the vessels a pour finds its lip and its mouth by ([method Work._pour_plan])
	work._liquids_ref = liquids
	twin.adopt_plan({"_liquids_ref": liquids})
	_make_loose(loose_parts)
	_make_grains()
	_find_swings()
	_make_rigid()
	_built_displaced()
	_find_sprinkles()
	_frames_reset()
	_layout = _layout_of()
	_drawn_tables()
	_drawn_nodes()
	# ...and the work's own solids, each a copy: what it sets things down by and lifts them over is how
	# each was built (its field, where it stood), while the bake writes into its own as it goes - the
	# points it meets a body by, its mass - keys a solid never had
	var own: Array = []
	for sd: Variant in solids:
		own.append((sd as Dictionary).duplicate())
	work._solids_ref = own
	# (where its members say: a set built aside to be played bakes on its own thread as one built where it stands does)
	_sync = work.solves_here() or (ShowFeed.render_waits() and not threaded)
	if not _sync:
		_sem = Semaphore.new()
		_thread = Thread.new()
		_thread.start(_run)


## The same set, other acts ([method Work.rebind]): nothing of the world is built again - it is
## the set's - only what the acts decide is taken up again: the twin's view of the acts (what the work hands as
## bound, [method Work.plan_state]), the sprinkles (kept by name), and every answer kept for the last
## plan. What was baked stays; the plan the work hands next ([method replan]) is baked again from the first
## moment it changes.
func rebind() -> void:
	twin.adopt_plan(work.plan_state(["bound"]))
	_find_sprinkles()
	_drawn_tables()
	_intervals = {}
	_owner_pose = {}
	_hold_spans = {}
	_with_seat_of = {}
	_spans = null


## The picture's own tables ([member _drawn_mm]), made as the grains and loose things are, before any bake runs beside it.
func _drawn_tables() -> void:
	_drawn_mm = {}
	for gi in grains.size():
		_drawn_mm[gi] = ((grains[gi] as Dictionary)["mm"] as MultiMeshInstance3D).multimesh
	_loose_wi = PackedInt32Array()
	for li in loose.size():
		_drawn_mm[1000 + li] = ((loose[li] as Dictionary)["mm"] as MultiMeshInstance3D).multimesh
		_loose_wi.append(int((loose[li] as Dictionary)["wi"]))
	_sprinkles_drawn = []
	for sp: Variant in _sprinkles:
		_sprinkles_drawn.append({"key": (sp as Dictionary)["key"], "act": (sp as Dictionary)["act"],
			"track": (sp as Dictionary)["track"]})


## The twin of the work's kinematics ([method Work.twin]): the same things, works, acts and plan, each member's own part of it
## (the show's tuning too: the bake paces its hands as the live show does); its own depth; nothing in it touches a node.
func _make_twin() -> void:
	twin = work.twin()


## The pose of the node solid [param sd] hangs from at show time [param t], by the twin.
func _pose_owner(sd: Dictionary, t: float) -> Transform3D:
	if String(sd["owner"]) == "t":
		return twin._thing_world(int(sd["oi"]), t)
	return twin._work_world(int(sd["oi"]), t)


## The liquids: each liquid part in the inside of the hollow part of its thing that holds it - drawn
## from now on as that inside, cut at its surface - and every other hollow part a liquid can be poured
## or dipped into, empty.
func _make_liquids(parts: Array) -> void:
	var mats: Dictionary = work.materials
	var vessels := {}         # solid -> Vessel
	var order: Array = []
	for si in solids.size():
		var f: ShapeField = (solids[si] as Dictionary)["field"]
		if f.hollow() and not bool((work.things[int((solids[si] as Dictionary)["thing"])] as Dictionary)["lit"]):
			order.append(si)
	# those holding a liquid or grains first, then those that move, then the rest - as many as are reckoned
	var rank := func(si: int) -> int:
		var sd: Dictionary = solids[si]
		var holds := 0
		for lp: Variant in parts:
			if int((lp as Dictionary)["thing"]) == int(sd["thing"]):
				holds = 2
		for g: Variant in grains:
			if int((g as Dictionary)["thing"]) == int(sd["thing"]):
				holds = maxi(holds, 2)
		# ...or loose things: a jar's lumps ride it only as its inside (one left out of the vessels
		# reckoned would have its lumps left behind as it was carried)
		if int(sd["wi"]) >= 0:
			for c in work.works.size():
				if int(work._parent_work.get(c, -1)) == int(sd["wi"]) \
					and bool(((work.works[c] as Dictionary)["w"] as Dictionary).get("loose", false)):
					holds = 2
					break
		# ...then a thing's parts (a mortar, a vial, a jar), then the hollows of whole things - the
		# table's alone, never what an act moves: ranked with the parts, a whole thing's hollow could take
		# a part's inside
		if String(sd["owner"]) == "w":
			holds = maxi(holds, 1)
		return holds
	# ...ties by where each stands in the list: the same table reckons the same insides
	var key := {}
	for si: Variant in order:
		key[si] = int(rank.call(si)) * 100000 - int(si)
	order.sort_custom(func(a: int, b: int) -> bool: return int(key[a]) > int(key[b]))
	for si: Variant in order.slice(0, LIQUID_MOST):
		var v := Vessel.of((solids[si] as Dictionary)["field"])
		if v != null:
			vessels[si] = v
	# each liquid part in its vessel: the smallest inside that holds its middle
	var taken := {}
	for lp: Variant in parts:
		var ld: Dictionary = lp
		var best := -1
		var best_v := INF
		for si: Variant in vessels:
			var sd: Dictionary = solids[si]
			if int(sd["thing"]) != int(ld["thing"]) or taken.has(si):
				continue
			var vs: Vessel = vessels[si]
			var into_part := _in_part(ld, sd, (ld["box"] as AABB).get_center())
			if vs.contains(into_part) and vs.volume < best_v:
				best = si
				best_v = vs.volume
		if best < 0:
			notes.append("the liquid in \"%s\" is in no vessel's inside: it stays as it was drawn"
				% String((work.things[int(ld["thing"])] as Dictionary)["name"]))
			continue
		taken[best] = true
		_add_liquid(best, vessels[best], ld, mats)
	for si: Variant in vessels:
		if not taken.has(si) and liquids.size() < LIQUID_MOST:
			_add_liquid(si, vessels[si], {}, mats)


## Point [param p] of part [param from] (its own space) in part [param to]'s own space - both of one thing, as they stand.
func _in_part(from: Dictionary, to: Dictionary, p: Vector3) -> Vector3:
	var a := _pose_owner(from, 0.0) * (from["local"] as Transform3D)
	var b := _pose_owner(to, 0.0) * (to["local"] as Transform3D)
	return b.affine_inverse() * (a * p)


## A liquid in vessel [param si] ([param vs]): the liquid part [param ld] drawn in it (its meshes rebuilt
## as the inside, its material turned to [code]prop_liquid[/code] - the same material, so the work's
## tint, glow and boil still reach it), or none yet - an inside a pour or a dip may fill.
func _add_liquid(si: int, vs: Vessel, ld: Dictionary, mats: Dictionary) -> void:
	var sd: Dictionary = solids[si]
	var scale := absf((sd["rest"] as Transform3D).basis.determinant())
	var full := vs.volume * scale
	var entry := {"flow": _flow_of(si, vs, scale), "solid": si, "vessel": vs, "wi": -1, "nodes": [], "mats": [],
		"thing": int(sd["thing"]), "name": "", "full_v": full,
		"built_v": 0.0, "color": Color(0.5, 0.5, 0.6), "plugs": [], "made": not ld.is_empty()}
	var v0 := 0.0
	if not ld.is_empty():
		entry["wi"] = int(ld["wi"])
		entry["name"] = String(((ld["part"] as Dictionary).get("work", {}) as Dictionary).get("name", "liquid"))
		var m: Variant = mats.get(String((ld["part"] as Dictionary).get("material", "")))
		if m is Dictionary:
			entry["color"] = Color.html(String((m as Dictionary).get("color", "#5060a0")))
		# As full as it was drawn: the share of the inside under its top, upright
		var top := _in_part(ld, sd,
			Vector3((ld["box"] as AABB).get_center().x, (ld["box"] as AABB).end.y, (ld["box"] as AABB).get_center().z))
		var up := ((sd["rest"] as Transform3D).basis.inverse() * Vector3.UP).normalized()
		var share := vs.share_under(up, top.dot(up))
		entry["built_v"] = share * full
		var start: Dictionary = ((ld["part"] as Dictionary).get("work", {}) as Dictionary).get("start", {})
		v0 = share * full * float(start.get("fill", 1.0))
		for mi: Variant in ld["meshes"]:
			var mesh := mi as MeshInstance3D
			if mesh == null:
				continue
			mesh.mesh = _inside_mesh(vs, mesh, sd)
			var mat := mesh.material_override as ShaderMaterial
			if mat != null:
				_liquid_shader(mat)
				_cavity_uniforms(mat, vs, mesh, sd)
				(entry["mats"] as Array).append(mat)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(entry["nodes"] as Array).append(mesh)
			# As it stands before a frame is baked (a set dresser's picture, the first moment): its surface where it was drawn
			if mat != null:
				var c_w := (sd["rest"] as Transform3D) * vs.surface_middle(up, vs.level(up, share))
				var mw := work._world_of(mesh)
				mat.set_shader_parameter("surface_at", mw.affine_inverse() * c_w)
				mat.set_shader_parameter("surface_up", (mw.basis.transposed() * Vector3.UP).normalized())
			mesh.visible = v0 > 1e-9 or share * full * float(start.get("fill", 1.0)) > 1e-9
	# Stoppered: a part of its thing across its mouth, that a work can take away (or that never goes)
	for pj in solids.size():
		if pj == si or int((solids[pj] as Dictionary)["thing"]) != int(sd["thing"]):
			continue
		var pd: Dictionary = solids[pj]
		var c := _in_part(pd, sd, (pd["box"] as AABB).get_center())
		var r_top := vs.radius_at(vs.top_y - 0.001) if vs.field.kind == "lathe" else 0.0
		if absf(c.y - vs.top_y) < 0.012 and Vector2(c.x, c.z).length() < maxf(r_top, 0.003) and (pd["box"] as AABB).size.y < 0.04:
			(entry["plugs"] as Array).append(pj)
	entry["v0"] = v0
	# where an empty inside's liquid is drawn, kept apart: the bake's thread writes the solids, never these
	entry["holder"] = sd["holder"]
	entry["xform"] = sd["xform"]
	entry["rest"] = sd["rest"]
	entry["waves"] = SurfaceWaves.of(vs)
	_vessel_of[si] = liquids.size()
	liquids.append(entry)
	_liq.append({"v": v0, "d": Vector2.ZERO, "dd": Vector2.ZERO, "swirl": 0.0, "angle": 0.0, "c1": Vector3.INF, "c2": Vector3.INF,
		"color": entry["color"], "f": -1.0, "hit": Vector4.ZERO, "w": (entry["waves"] as SurfaceWaves).fresh(), "dipped": -1,
			"core": 0.0, "was": Vector2(-1.0, 0.0)})


## The inside handed to a liquid's shader ([method Vessel.shader_tables]): [param mesh]'s space carried
## into vessel [param vs]'s own (solid [param sd]'s part space, [method _mesh_in_vessel]), its tables.
func _cavity_uniforms(mat: ShaderMaterial, vs: Vessel, mesh: MeshInstance3D, sd: Dictionary) -> void:
	var tb := vs.shader_tables()
	var to_vessel := _mesh_in_vessel(mesh, sd)
	mat.set_shader_parameter("cavity_xf", Projection(to_vessel))
	mat.set_shader_parameter("cavity_scale", tb["scale"])
	mat.set_shader_parameter("cavity_pivot", tb["pivot"])
	mat.set_shader_parameter("cavity_y", tb["y"])
	mat.set_shader_parameter("cavity_mid", tb["mid"])
	mat.set_shader_parameter("cavity_r", tb["r"])
	mat.set_shader_parameter("cavity_a", tb["a"])
	mat.set_shader_parameter("cavity_known", true)


## [param mesh]'s space in vessel solid [param sd]'s part space - the two move together, so it is taken
## through the node the solid hangs from as it stands now, never against the solid as built: an inside
## made as a vessel is first filled, away from where it was built, would be drawn that far off.
func _mesh_in_vessel(mesh: MeshInstance3D, sd: Dictionary) -> Transform3D:
	var on: Node3D = (work.things[int(sd["oi"])] as Dictionary)["node"] if String(sd["owner"]) == "t" \
		else (work.works[int(sd["oi"])] as Dictionary)["node"]
	return (sd["local"] as Transform3D).affine_inverse() * work._world_of(on).affine_inverse() * work._world_of(mesh)


## The inside of [param vs] as a mesh in [param mesh]'s own space (the vessel [param sd]'s part space carried there).
func _inside_mesh(vs: Vessel, mesh: MeshInstance3D, sd: Dictionary) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spec := vs.part_spec()
	var geos := Props._shaped(spec, rng)
	if geos.is_empty():
		return mesh.mesh as ArrayMesh
	var g: Props.Tris = (geos[0] as Dictionary)["geo"]
	if vs.field.kind == "extrude":
		g.lift(vs.floor_y)
	# the vessel's part space -> this mesh's space
	var to := _mesh_in_vessel(mesh, sd).affine_inverse()
	var nb := to.basis.inverse().transposed()
	for i in g.v.size():
		g.v[i] = to * vs.warp_point(g.v[i])
		g.n[i] = (nb * g.n[i]).normalized()
	return g.mesh()


## The grains: each part's grains laid into the inside of the hollow part of its thing it is drawn in, from
## its floor up to its `fill` - or, in none, heaped where it is drawn - as close as spheres pack, each resting on
## what is under it ([method _laid]). Grains keep their written size: a capped bed is shallower, never sparser.
## Their shared budget leaves room for the loose things the plan can wake ([method _loose_room]). One not there at
## the start (`grow`, `fill` or `shown` none) is laid as the work brings it, a layer at a time ([method _reveal_step]).
func _make_grains() -> void:
	var mats: Dictionary = work.materials
	_wakes_of()
	var reserved := _loose_room()
	for gi in grains.size():
		var g: Dictionary = grains[gi]
		var part: Dictionary = g["part"]
		var mi := _matter_of(String(part.get("material", "")), mats)
		var at_w := _pose_owner(g, 0.0) * (g["local"] as Transform3D)
		var host := -1
		var vs: Vessel = null
		for li in liquids.size():
			var sd: Dictionary = solids[int((liquids[li] as Dictionary)["solid"])]
			if int(sd["thing"]) != int(g["thing"]):
				continue
			var p := (sd["rest"] as Transform3D).affine_inverse() * at_w.origin
			var cand: Vessel = (liquids[li] as Dictionary)["vessel"]
			if cand.contains(p) and (vs == null or cand.volume < vs.volume):
				vs = cand
				host = int((liquids[li] as Dictionary)["solid"])
		var rad := clampf(float(part.get("grain", 0.3)) * 0.005, Particles.POWDER, Particles.SPHERE.y)
		g["radius"] = rad
		var budget := mini(GRAINS_MOST, maxi(0, (sim.room() - reserved) / (grains.size() - gi)))
		var spots := PackedVector3Array()
		if vs != null:
			var xf: Transform3D = (solids[host] as Dictionary)["rest"]
			var up := (xf.basis.inverse() * Vector3.UP).normalized()
			spots = _pack(vs, rad, vs.level(up, float(part.get("fill", 0.4))), up, xf, gi, budget)
		else:
			var n := clampi(int(part.get("amount", 0)) if int(part.get("amount", 0)) > 0 else 60, 1, budget)
			spots = _heap(at_w.origin, rad, n, gi) if budget > 0 else PackedVector3Array()
		var host_xf: Transform3D = (solids[host] as Dictionary)["rest"] if host >= 0 else Transform3D.IDENTITY
		var m: Variant = mats.get(String(part.get("material", "")))
		g["solid"] = host
		g["ids"] = PackedInt32Array()
		g["mm"] = _lumps(spots.size(), m if m is Dictionary else {}, gi)
		var start: Dictionary = (part.get("work", {}) as Dictionary).get("start", {})
		if float(start.get("grow", 1.0)) <= 0.001 or float(start.get("fill", 1.0)) <= 0.001 or float(start.get("shown", 1.0)) \
			<= 0.5:
			# ...brought later, by its work: laid then where it would lie now, in what holds it as that stands then
			var local := PackedVector3Array()
			for p in spots:
				local.append(host_xf.affine_inverse() * p)
			_reveals.append({"grains": gi, "wi": int(g["wi"]), "spots": local, "host": host, "mi": mi, "done": 0})
			if int(g["wi"]) >= 0:
				_reveal_chs["w%d:grow" % int(g["wi"])] = true
			reserved += spots.size()
			continue
		var ids := PackedInt32Array()
		for p in spots:
			var i := sim.add(p, rad, mi, gi, host, host_xf)
			if i >= 0:
				ids.append(i)
		g["ids"] = ids


## Particle slots kept for the loose things not yet awake that the plan can wake ([member loose]' `wakes`): grain beds and
## sprinkles never take their room.
func _loose_room() -> int:
	var count := 0
	for L: Variant in loose:
		if int((L as Dictionary)["body"]) < 0 and bool((L as Dictionary).get("wakes", true)):
			count += ((L as Dictionary)["spheres"] as PackedVector3Array).size()
	return count


## Which loose things the plan can wake (each one's `wakes`): one an act takes up, or whose thing - or what it lies on or in - an
## act moves, aims at or names as a place; and the [constant LOOSE_SPARE] largest of the rest, for what a passing tool or a spill
## stirs. A table built before any act is planned keeps room for all of them.
func _wakes_of() -> void:
	var named := {}
	var moved := {}
	for a: Variant in work.acts:
		for tr: Variant in (a as Dictionary)["tracks"]:
			var d: Dictionary = tr
			if d.has("_wi"):
				moved[int(d["_wi"])] = true
				named[int((work.works[int(d["_wi"])] as Dictionary)["thing"])] = true
			if d.has("_ti"):
				named[int(d["_ti"])] = true
			_names_in(d, named, 0)
	var rest: Array = []
	for li in loose.size():
		var L: Dictionary = loose[li]
		var on := _host_at((L["box"] as AABB).get_center(), int(L["thing"]))
		var wakes: bool = work.acts.is_empty() or moved.has(int(L["wi"])) or named.has(int(L["thing"])) \
			or (on >= 0 and named.has(int((solids[on] as Dictionary)["thing"])))
		L["wakes"] = wakes
		if not wakes:
			rest.append(li)
	rest.sort_custom(func(a: int, b: int) -> bool:
		return ((loose[a] as Dictionary)["spheres"] as PackedVector3Array).size() \
			> ((loose[b] as Dictionary)["spheres"] as PackedVector3Array).size())
	for k in mini(LOOSE_SPARE, rest.size()):
		(loose[int(rest[k])] as Dictionary)["wakes"] = true


## Every thing a track names in its words ([param v], `thing`, `to`, `into`, `press`, a key's `at`...): "name" or "name/part" or
## "name.point" - into [param named], by its number.
func _names_in(v: Variant, named: Dictionary, depth: int) -> void:
	if depth > 4:
		return
	if v is String:
		var head := String(v).get_slice("/", 0).get_slice(".", 0)
		var ti := work._thing_named(head)
		if ti < 0:
			ti = work._thing_named(String(v))
		if ti >= 0:
			named[ti] = true
	elif v is Dictionary:
		for k: Variant in v:
			if not String(k).begins_with("_"):
				_names_in((v as Dictionary)[k], named, depth + 1)
	elif v is Array:
		for e: Variant in v:
			_names_in(e, named, depth + 1)


## A BED of grains of [param rad] (meters) in vessel [param vs]'s inside (its part posed [param xf], the table's space), from its
## floor up to [param s] along [param up] (its part space): at most [param most], laid where they rest ([method _laid]).
func _pack(vs: Vessel, rad: float, s: float, up: Vector3, xf: Transform3D, salt: int, most: int) -> PackedVector3Array:
	var inv := xf.affine_inverse()
	var scale := xf.basis.get_scale()
	var least := minf(scale.x, minf(scale.y, scale.z))
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var mid := Vector3.ZERO
	for p in vs.points:
		var q := xf * p
		lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
		hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
		mid += p
	if vs.points.is_empty():
		return PackedVector3Array()
	mid /= float(vs.points.size())
	# ...no layer laid above the level: its height where the inside's middle meets it
	hi.y = minf(hi.y, (xf * (mid + up * (s - mid.dot(up)))).y + rad)
	# ...how far a grain is clear of the floor and walls, and whether it is in the inside, under the level
	var gap := func(p: Vector3) -> float:
		return vs.field.sample(inv * p).x * least - rad
	var room := func(p: Vector3) -> bool:
		var local := inv * p
		return vs.contains(local) and local.dot(up) <= s - rad * 0.3
	return _laid(lo, hi, (lo + hi) * 0.5, INF, rad, most, salt, gap, room)


## How much wider than touching a bed's grains are laid, as a share of a grain's radius - each set off its place by as much again,
## so no two are ever in one another ([method _laid]).
const BED_SLACK := 0.04
## ...what counts as touching, as a share of a grain's radius: a grain within it of three below rests in their hollow.
const BED_TOUCH := 0.15
## ...and the slope of a heap's side (its rise over its run): what a poured heap stands at.
const HEAP_SLOPE := 0.6
## ...and how far under the lowest place a grain may be laid at it is looked down for a floor (meters).
const BED_DOWN := 0.05


## GRAINS LAID WHERE THEY REST: spheres of [param rad] in layers as close as they pack, each in the hollows of the one under it,
## within the box [param lo]-[param hi] (the table's space) and a cone of [param slope] about [param mid] (INF: none) - the lowest
## layer first, the nearest [param mid] first, at most [param most]. Each is lowered until it meets the floor or a wall ([param
## gap]: how far a sphere there is clear of them, meters) or the grains laid before it, and kept only where [param room] says it
## may be and it rests: on a floor, or in the hollow of three grains, or of two and a wall.
func _laid(lo: Vector3, hi: Vector3, mid: Vector3, slope: float, rad: float, most: int, salt: int, gap: Callable,
	room: Callable) -> PackedVector3Array:
	var out := PackedVector3Array()
	if most <= 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([salt, "grains"])
	var pitch := rad * 2.0 * (1.0 + BED_SLACK)
	var row := pitch * sqrt(3.0) * 0.5
	var rise := pitch * sqrt(2.0 / 3.0)
	var touch := rad * (2.0 + BED_TOUCH)
	var layer := 0
	while out.size() < most:
		var y := lo.y + rad + float(layer) * rise
		if y > hi.y:
			break
		# ...this layer's places, in the hollows of the last: the nearest the middle first
		var shift := Vector2(pitch * 0.5, row / 3.0) if layer % 2 == 1 else Vector2.ZERO
		var reach := INF if is_inf(slope) else (hi.y - lo.y) / slope - (y - lo.y) / slope
		var places: Array = []
		var nz := int(ceil((hi.z - lo.z) / row)) + 1
		var nx := int(ceil((hi.x - lo.x) / pitch)) + 1
		for iz in nz:
			for ix in nx:
				var p := Vector3(lo.x + float(ix) * pitch + (pitch * 0.5 if iz % 2 == 1 else 0.0) + shift.x, y + rad, lo.z
					+ float(iz) * row + shift.y)
				var d := Vector2(p.x - mid.x, p.z - mid.z).length()
				if d <= reach:
					places.append([d, p])
		if places.is_empty():
			layer += 1
			continue
		places.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for pl: Variant in places:
			if out.size() >= most:
				break
			var p: Vector3 = (pl as Array)[1]
			var jit := rng.randf() * TAU
			p += Vector3(cos(jit), 0.0, sin(jit)) * (rad * BED_SLACK * rng.randf())
			if float(gap.call(p)) < 0.0:
				continue
			# ...down until it meets the floor or a wall
			var clear := p.y
			var met := false
			for _k in 256:
				var g := float(gap.call(p))
				if g <= 0.0:
					var below := p.y
					for _j in 12:
						p.y = (below + clear) * 0.5
						if float(gap.call(p)) < 0.0:
							below = p.y
						else:
							clear = p.y
					p.y = clear
					met = true
					break
				clear = p.y
				p.y -= maxf(g, rad * 0.25)
				# (an inside's lowest sample stands half a cell over its floor: looked for well below it)
				if p.y < lo.y - BED_DOWN:
					break
			if not met:
				continue
			# ...and onto the grains laid before it
			for q in out:
				var across2 := Vector2(p.x - q.x, p.z - q.z).length_squared()
				if across2 < 4.0 * rad * rad:
					p.y = maxf(p.y, q.y + sqrt(4.0 * rad * rad - across2))
			if float(gap.call(p)) < -rad * 0.01 or not bool(room.call(p)):
				continue
			if not _rests(p, out, rad, touch, gap):
				continue
			out.append(p)
		layer += 1
	return out


## Whether a grain of [param rad] at [param p] rests: on a floor ([param gap] meets something straight under it), or within [param
## touch] of three of [param laid] below its middle, or of two and a wall.
static func _rests(p: Vector3, laid: PackedVector3Array, rad: float, touch: float, gap: Callable) -> bool:
	if float(gap.call(p + Vector3(0.0, -rad * BED_TOUCH, 0.0))) < -rad * 0.05 and float(gap.call(p)) < rad * BED_TOUCH:
		return true
	var under := 0
	for q in laid:
		if q.y < p.y and q.distance_squared_to(p) < touch * touch:
			under += 1
	return under >= 3 or (under >= 2 and float(gap.call(p)) < rad * BED_TOUCH)


## A HEAP of [param n] spheres of [param rad] about [param at] (the table's space): a cone as a poured heap lies, laid where they
## rest ([method _laid]) on what is under [param at].
func _heap(at: Vector3, rad: float, n: int, salt: int) -> PackedVector3Array:
	# ...as wide as n packed grains stand at its slope: a cone's volume, pi r^3 slope / 3, over a grain's, packed
	var across := pow(float(n) * 4.0 * rad * rad * rad / (0.6 * HEAP_SLOPE), 1.0 / 3.0) + rad * 2.0
	var lo := Vector3(at.x - across, at.y, at.z - across)
	var hi := Vector3(at.x + across, at.y + across * HEAP_SLOPE + rad * 2.0, at.z + across)
	var gap := func(p: Vector3) -> float: return p.y - rad - at.y
	var room := func(_p: Vector3) -> bool: return true
	return _laid(lo, hi, at, HEAP_SLOPE, rad, n, salt, gap, room)


## The loose things: each loose work's parts the spheres that will fill them - a body of them once
## anything comes to it ([method _wake_loose]), till then lying as it was built.
func _make_loose(parts: Dictionary) -> void:
	var mats: Dictionary = work.materials
	for wi: Variant in parts:
		var list: Array = parts[wi]
		var n0: Transform3D = work._rest.get("w%d:pose" % int(wi), Transform3D.IDENTITY)
		var spheres := PackedVector3Array()
		var mat_name := ""
		var rad := Particles.SPHERE.y
		var longest := 0.0
		for sd: Variant in list:
			var box: AABB = (sd as Dictionary)["box"]
			var xf := n0 * ((sd as Dictionary)["local"] as Transform3D)
			var size: Vector3 = box.size * xf.basis.get_scale()
			rad = minf(rad, Particles.sphere_for(size))
			longest = maxf(longest, maxf(size.x, maxf(size.y, size.z)))
			if mat_name.is_empty():
				mat_name = String(((sd as Dictionary)["part"] as Dictionary).get("material", ""))
		# spaced wider in what no blade will cut ([constant Particles.BODY_SPREAD]): not soft, or too small to slice
		var m0: Variant = mats.get(mat_name)
		var soft := String((m0 as Dictionary).get("kind", "") if m0 is Dictionary else "") in CUTS
		var spread := 1.0 if soft and longest >= SLICE_LEAST else Particles.BODY_SPREAD
		# A sheet rests at its own thickness ([member Particles.rc]), its spheres a layer close enough that
		# what it lies across meets it
		var contact := 0.0
		var bends := false
		for sd: Variant in list:
			var box: AABB = (sd as Dictionary)["box"]
			var xf := n0 * ((sd as Dictionary)["local"] as Transform3D)
			var f := ShapeField.of((sd as Dictionary)["part"], box)
			if f.kind == "sheet":
				contact = maxf(contact, maxf(f.thick * 0.5 * xf.basis.get_scale().y, CONTACT_LEAST))
				spread = 1.0
				# ...and one of what gives bends ([method Particles.make_soft]): a body of one part, as a heap's copies are not
				bends = list.size() == 1 and String((m0 as Dictionary).get("kind", "") if m0 is Dictionary else "") in BENDS
		for sd: Variant in list:
			var box: AABB = (sd as Dictionary)["box"]
			var xf := n0 * ((sd as Dictionary)["local"] as Transform3D)
			var f := ShapeField.of((sd as Dictionary)["part"], box)
			var local_rad := rad / maxf(xf.basis.get_scale().x, 1e-4)
			spheres.append_array(Particles.fill_shape(f, box, local_rad, xf, Particles.SOFT_MOST if bends
				else Particles.BODY_MOST, spread))
		if spheres.is_empty():
			continue
		# A sheet casts its changing shape itself, before the table cuts static shadow twins.
		if bends:
			for sd: Variant in list:
				for mesh: Variant in (sd as Dictionary)["meshes"]:
					(mesh as MeshInstance3D).set_meta("shadow_own", true)
		var mi := _matter_of(mat_name, mats)
		var li := loose.size()
		var box := AABB(spheres[0], Vector3.ZERO)
		for p in spheres:
			box = box.expand(p)
		var m: Variant = mats.get(mat_name)
		var surface := {}
		if bends:
			var verts := PackedVector3Array()
			var triangles := PackedInt32Array()
			var indices := {}
			for sd: Variant in list:
				for mesh: Variant in (sd as Dictionary)["meshes"]:
					var node := mesh as MeshInstance3D
					var xf := work._world_of(node)
					for q in MeshFaces.of(node.mesh):
						var p := xf * q
						var key := Vector3i((p * 1000000.0).round())
						if not indices.has(key):
							indices[key] = verts.size()
							verts.append(p)
						triangles.append(int(indices[key]))
			surface = SheetBend.binding(verts, spheres)
			surface["triangles"] = triangles
			surface["vertices"] = verts
		loose.append({"wi": int(wi), "thing": int((work.works[int(wi)] as Dictionary)["thing"]), "body": -1, "n0": n0,
			"built": n0,
			"spheres": spheres, "box": box.grow(rad), "mi": mi, "full": false,
			"name": work._part_label(int(wi)),
				"mm": _lumps(Particles.BODY_MOST * 6, m if m is Dictionary else {}, 500 + li, true),
			"rad": rad, "contact": contact,
			# ...every key the bake gives it as it wakes and comes to rest, as it is before then: none given after now
			"calm": 0.0, "rest": null, "rest_host": -1, "rest_hxf": null, "rest_hrel": null, "rest_up": null, "mass": 0.0,
			"soft": bends, "surface": surface, "rest_off": null, "bo_at": _bo_n})
		if bends:
			_bo_n += spheres.size()
		_loose_of[int(wi)] = li
	_lying_cells()


## The cells of what is awake each loose thing lying would be near ([method _wake_near_loose]), where it lies.
func _lying_cells() -> void:
	_lying_at = {}
	for li in loose.size():
		var L: Dictionary = loose[li]
		var near := (L["box"] as AABB).grow(float(L["rad"]) + Particles.AWAKE_CELL)
		var lo := Particles._cell(near.position, Particles.AWAKE_CELL)
		var hi := Particles._cell(near.end, Particles.AWAKE_CELL)
		for cx in range(lo.x, hi.x + 1):
			for cy in range(lo.y, hi.y + 1):
				for cz in range(lo.z, hi.z + 1):
					var cell := Vector3i(cx, cy, cz)
					if not _lying_at.has(cell):
						_lying_at[cell] = []
					(_lying_at[cell] as Array).append(li)


## A loose thing comes to be a body, at show time [param t], where the work has it then: once the work
## holds it, its holder moves, or a moving solid or anything awake comes near it. Lying untouched it
## costs nothing; only the loose things that matter at a time are made bodies, as the solver holds a
## limited number. Whether it became one.
func _wake_loose(li: int, t: float) -> bool:
	var L: Dictionary = loose[li]
	if int(L["body"]) >= 0:
		return true
	var spheres: PackedVector3Array = L["spheres"]
	# ...room for it, now: what has come to rest gives its spheres back ([method _rest_loose]), so one turned away is asked again
	if sim.room() < spheres.size():
		if not bool(L["full"]):
			print("ghost: %s lies as it was built: the physics holds no more" % String(L["name"]))
		L["full"] = true
		return false
	L["full"] = false
	# ...from where it came to rest, as what holds it stands now - or where the work has it
	var now := twin._work_world(int(L["wi"]), t)
	if L.get("rest") != null:
		var hs := int(L["rest_host"])
		now = ((solids[hs] as Dictionary)["xf"] as Transform3D) * (L["rest_hrel"] as Transform3D) if hs >= 0 and hs \
			< solids.size() else L["rest"]
	var moved := now * (L["built"] as Transform3D).affine_inverse()
	var at := PackedVector3Array()
	var mid := Vector3.ZERO
	for p in spheres:
		at.append(moved * p)
		mid += moved * p
	mid /= float(spheres.size())
	var host := _host_under(at, float(L["rad"]))
	var host_xf: Transform3D = (solids[host] as Dictionary)["xf"] if host >= 0 else Transform3D.IDENTITY
	var bi := sim.add_body(at, float(L["rad"]), int(L["mi"]), 1000 + li, host, host_xf, float(L.get("contact", 0.0)))
	if bi < 0:
		L["full"] = true
		return false
	(sim.bodies[bi] as Dictionary)["through"] = _lies_through(at, host)
	L["body"] = bi
	L["n0"] = now
	L["rest"] = null
	L["calm"] = 0.0
	# ...a sheet that bends, bent as it lay
	if bool(L["soft"]):
		sim.make_soft(bi)
		# The body's rest is where it wakes, while the mesh binding is measured where it was built.
		var skin: Dictionary = (L["surface"] as Dictionary).duplicate()
		var bias := PackedVector3Array()
		for p in (skin["bias"] as PackedVector3Array):
			bias.append(moved.basis * p)
		skin["bias"] = bias
		(sim.bodies[bi] as Dictionary)["surface"] = skin
		if L["rest_off"] != null:
			var bd: Dictionary = sim.bodies[bi]
			var ids: PackedInt32Array = bd["ids"]
			var off: PackedVector3Array = bd["off"]
			var lay: PackedVector3Array = L["rest_off"]
			for k in mini(ids.size(), lay.size()):
				off[k] = moved.basis * lay[k]
				sim.x[ids[k]] = moved * (spheres[k] + lay[k])
			bd["off"] = off
	return true


## What comes near a loose thing yet to be a body makes it one ([method _wake_loose]): a moving solid -
## its holder carried, a pestle brought to it - or anything awake.
func _wake_near_loose(t: float) -> void:
	# what moves, and the lying things in the cells of what is awake ([member _lying_at]): the rest are never looked at
	var moving: Array = []
	var any_moving := false
	for si in solids.size():
		var sd: Dictionary = solids[si]
		if not bool(sd["moving"]):
			continue
		any_moving = true
		# ...a part the work picks up only held, or going somewhere: settling, it stirs nothing ([constant RigidParts.STIRS])
		if sd.has("body"):
			var b: Dictionary = rigid.bodies[int(sd["body"])]
			if b["held"] == null and float(b.get("stir", 0.0)) < RigidParts.STIRS:
				continue
		moving.append([si, (sd["wbox"] as AABB).grow(0.01)])
	var near_awake := {}
	for cell: Variant in sim.awake_cells:
		for li: Variant in _lying_at.get(cell, []):
			near_awake[li] = true
	if not any_moving and near_awake.is_empty():
		return
	for li in loose.size():
		var L: Dictionary = loose[li]
		if int(L["body"]) >= 0:
			continue
		var box: AABB = L["box"]
		# One lying again goes where what holds it goes, unwoken - unless it tips or jolts under it ([method _rest_loose])
		var hs := int(L.get("rest_host", -1)) if L.get("rest") != null else -1
		if hs >= 0 and hs < solids.size():
			var hd: Dictionary = solids[hs]
			box = ((hd["xf"] as Transform3D) * (L["rest_hxf"] as Transform3D).affine_inverse()) * box
			if bool(hd["moving"]) \
				and ((hd["xf"] as Transform3D).basis.y.normalized().angle_to(L["rest_up"] as Vector3) > Particles.WAKE_TILT \
					or float(hd.get("jolt", 0.0)) > Particles.WAKE_JOLT):
				_wake_loose(li, t)
				continue
		var near := near_awake.has(li) and sim.awake_in(box)
		if not near:
			for e: Variant in moving:
				if int((e as Array)[0]) != hs and ((e as Array)[1] as AABB).intersects(box):
					near = true
					break
		if near:
			_wake_loose(li, t)


## A loose thing at rest lies again: a body asleep [constant RELEASE_AFTER] seconds, whole, held by nothing, in no liquid and none
## of it dissolved (made again it would be whole), gives its spheres back (the solver holds a limited number), its place kept
## where it came to rest as what it rests on holds it - and anything coming to it makes it a body again there ([method
## _wake_loose]).
func _rest_loose(dt: float) -> void:
	var moved := false
	for li in loose.size():
		var L: Dictionary = loose[li]
		var bi := int(L["body"])
		if bi < 0:
			continue
		var b: Dictionary = sim.bodies[bi]
		var ids: PackedInt32Array = b["ids"]
		if not bool(b["intact"]) or b["held"] != null or _piece_at.has(bi) or ids.is_empty() or not sim.body_asleep(bi) \
				or sim.wet[ids[0]] >= 0 or b.has("share"):
			L["calm"] = 0.0
			continue
		L["calm"] = float(L.get("calm", 0.0)) + dt
		if float(L["calm"]) < RELEASE_AFTER:
			continue
		var pose := sim.body_pose(bi) * (L["n0"] as Transform3D)
		var hs := sim.host[ids[0]]
		# ...held by what it is AT: a sleeper's host found through its neighbors can be a jar carried off without it
		if hs >= 0 and hs < solids.size():
			var hd: Dictionary = solids[hs]
			if (hd["field"] as ShapeField).sample((hd["inv"] as Transform3D) * (sim.bodies[bi] as Dictionary)["c"]).x \
				> float(L["rad"]) * 2.0 + 0.01:
				hs = -1
		var hxf: Transform3D = (solids[hs] as Dictionary)["xf"] if hs >= 0 and hs < solids.size() else Transform3D.IDENTITY
		if bool(L["soft"]):
			L["rest_off"] = _bent_built(L, b)
		L["rest"] = pose
		L["rest_host"] = hs if hs < solids.size() else -1
		L["rest_hxf"] = hxf
		L["rest_hrel"] = hxf.affine_inverse() * pose
		L["rest_up"] = hxf.basis.y.normalized()
		L["mass"] = _body_mass(bi)
		var box := AABB()
		var first := true
		var moved_by := pose * (L["built"] as Transform3D).affine_inverse()
		for p in (L["spheres"] as PackedVector3Array):
			box = AABB(moved_by * p, Vector3.ZERO) if first else box.expand(moved_by * p)
			first = false
		L["box"] = box.grow(float(L["rad"]))
		for i in ids:
			if sim.alive[i] == 1:
				sim.alive[i] = 0
				sim.asleep[i] = 0
		# ...and its body lets go of them: the solver gives a dead sphere's place to the next made, and a
		# body still naming the spheres it gave back would shape-match the next thing made in them toward
		# its own old shape
		b["ids"] = PackedInt32Array()
		b["rest"] = PackedVector3Array()
		b.erase("links")
		L["body"] = -1
		L["calm"] = 0.0
		moved = true
	if moved:
		_lying_cells()


## How sheet [param L], body [param b], is bent, from as it was built: what a frame keeps ([method bend_of]).
func _bent_built(L: Dictionary, b: Dictionary) -> PackedVector3Array:
	var back := ((L["n0"] as Transform3D) * (L["built"] as Transform3D).affine_inverse()).basis.inverse()
	var out := PackedVector3Array()
	for q in (b["off"] as PackedVector3Array):
		out.append(back * q)
	return out


## The solid a thing at [param p] (the table's space) rests on or in, where the solids are now: a vessel's inside that
## holds it, else the nearest solid within a few centimeters - of [param ti] first - else -1 (the table).
func _host_at(p: Vector3, ti: int) -> int:
	for li in liquids.size():
		var sd: Dictionary = solids[int((liquids[li] as Dictionary)["solid"])]
		if ((liquids[li] as Dictionary)["vessel"] as Vessel).contains((sd["xf"] as Transform3D).affine_inverse() * p):
			return int((liquids[li] as Dictionary)["solid"])
	var best := -1
	var bd := 0.03
	for si in solids.size():
		var sd: Dictionary = solids[si]
		if not (sd["wbox"] as AABB).grow(0.03).has_point(p):
			continue
		var d := (sd["field"] as ShapeField).sample((sd["inv"] as Transform3D) * p).x - (0.01 if int(sd["thing"]) == ti else 0.0)
		if d < bd:
			bd = d
			best = si
	return best


## What a loose thing whose spheres are at [param at] (the table's space, [param rad] across) lies in or on, where the solids are
## now - what its spheres sleep on, and go with: the inside more than half of them are in; else what holds them up - a solid whose
## surface under them faces up, within a few millimeters, the one under the most of them - unless one rests on the table's top,
## which no hand moves; else -1 (the table). Never the jar it lies beside, nor the vial whose neck a curl lies round.
func _host_under(at: PackedVector3Array, rad: float) -> int:
	if at.is_empty():
		return -1
	var count := {}
	for p in at:
		for li in liquids.size():
			var si := int((liquids[li] as Dictionary)["solid"])
			if ((liquids[li] as Dictionary)["vessel"] as Vessel).contains(((solids[si] as Dictionary)["xf"] as Transform3D).affine_inverse() * p):
				count[si] = int(count.get(si, 0)) + 1
				break
	var best := -1
	for si: Variant in count:
		if int(count[si]) * 2 > at.size() and (best < 0 or int(count[si]) > int(count[best])):
			best = int(si)
	if best >= 0:
		return best
	var reach := rad + HOST_NEAR
	var under := {}
	for p in at:
		if p.y < reach:
			return -1
		for si in solids.size():
			var sd: Dictionary = solids[si]
			if not (sd["wbox"] as AABB).grow(reach).has_point(p):
				continue
			var f: Vector4 = (sd["field"] as ShapeField).sample((sd["inv"] as Transform3D) * p)
			if f.x < reach and ((sd["xf"] as Transform3D).basis * Vector3(f.y, f.z, f.w)).normalized().y > Particles.CARRIED:
				under[si] = int(under.get(si, 0)) + 1
	for si: Variant in under:
		if best < 0 or int(under[si]) > int(under[best]):
			best = int(si)
	return best


## The vessels a loose thing whose spheres are at [param at] lies through, as it is woken - a sphere in an inside it is not in
## (not [param host], what it lies in): a curl fallen against a vial with an arc through its wall. It meets them not at all until
## it is clear of them ([method Particles._clear_through]), so lifted, the vial goes out of it, never off with it.
func _lies_through(at: PackedVector3Array, host: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for li in liquids.size():
		var si := int((liquids[li] as Dictionary)["solid"])
		if si == host or out.has(si):
			continue
		var vs: Vessel = (liquids[li] as Dictionary)["vessel"]
		var inv := ((solids[si] as Dictionary)["xf"] as Transform3D).affine_inverse()
		for p in at:
			if vs.contains(inv * p):
				out.append(si)
				break
	return out


## How a solid of table material [param name] holds what rests on it: its surface's own friction, static and kinetic
## ([constant SURFACES]), met with a particle's own ([Particles]).
func _surface_friction(name: String) -> Vector2:
	var m: Variant = work.materials.get(name)
	return SURFACES.get(String((m as Dictionary).get("kind", "")) if m is Dictionary else "", SURFACE_ELSE)


## The matter row of table material [param name] ([param mats]): its class's, or what the set dresser wrote.
func _matter_of(name: String, mats: Dictionary) -> int:
	if _matter.has(name):
		return int(_matter[name])
	var m: Dictionary = mats.get(name, {}) if mats.get(name) is Dictionary else {}
	var row: Dictionary = Props.MATERIALS.get(String(m.get("kind", "painted")), Props.MATERIALS["painted"])
	var fr := Particles.FRICTION
	if String(m.get("kind", "")) in ["powder", "plant"]:
		fr = Vector2(0.6, 0.45)
	elif String(m.get("kind", "")) in ["glass", "crystal", "metal"]:
		fr = Vector2(0.45, 0.3)
	var i := sim.add_matter(float(m.get("density", row["density"])), float(row["strength"]),
		float(m.get("dissolves", row["dissolves"])), fr,
		String(m.get("kind", "")) in CUTS)
	_matter[name] = i
	return i


## A MultiMesh of [param n] lumps of material [param m] (its own look, [method Props.material]): how
## grains and the pieces of a broken thing are drawn.
func _lumps(n: int, m: Dictionary, salt: int, faceted := false) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([salt, "lump"])
	var kind := String(m.get("kind", "powder"))
	var g: Props.Tris = Props._ball(Vector3(2.0, 1.7, 2.0), 0.45, faceted or kind in ["crystal", "stone", "ceramic"], rng)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = maxi(n, 1)
	mm.visible_instance_count = 0
	mm.mesh = g.mesh()
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Props.material(m if not m.is_empty() else Props.sanitize_material({"kind": "powder"}, "#e8e8ee"), {},
		6.0, 2.0, salt)
	_root.add_child(node)
	return node


## The sprinkles of the acts: grains let fall from a point ([constant Motions.LAWS] `sprinkle`) - each a
## grains part of its own, made here on the table's thread, so what falls is drawn as its material.
func _find_sprinkles() -> void:
	var mats: Dictionary = work.materials
	# ...each kept by its act's name and track, never by where it is in the list: acts written again (a
	# puppeteer's next `act`) find their own, a new one is added at the end, and one taken out is let fall
	# no more - the grains and checkpoints already made keep their places ([method rebind])
	var by_key := {}
	for si in _sprinkles.size():
		by_key[String((_sprinkles[si] as Dictionary)["key"])] = si
		(_sprinkles[si] as Dictionary)["act"] = -1
	for ai in work.acts.size():
		var tracks: Array = (work.acts[ai] as Dictionary)["tracks"]
		for k in tracks.size():
			var tr: Dictionary = tracks[k]
			if String(tr["law"]) != "sprinkle":
				continue
			var key := "%s#%d" % [String((work.acts[ai] as Dictionary)["name"]), k]
			if by_key.has(key) \
				and _same_value(JSON.stringify((_sprinkles[int(by_key[key])] as Dictionary)["track"]), JSON.stringify(tr)):
				(_sprinkles[int(by_key[key])] as Dictionary)["act"] = ai
				continue
			if by_key.has(key):
				key += "@%d" % _sprinkles.size()
			var mname := String(tr.get("material", ""))
			var m: Variant = mats.get(mname)
			var gi := grains.size()
			grains.append({"name": "%s let fall" % (mname if not mname.is_empty() else "grains"), "thing": -1, "wi": -1,
				"ids": PackedInt32Array(),
				"solid": -1, "mm": _lumps(int(tr.get("amount", 24)), m if m is Dictionary else {}, 900 + gi)})
			_sprinkles.append({"act": ai, "track": tr, "grains": gi, "owner": gi, "key": key, "done": 0})
			# its matter made now, never as its first grain falls: a checkpoint restored on another table names it
			_matter_of(mname, mats)


# --- the plan ---------------------------------------------------------------------------------------------

## Whether the bake reads channel [param ch]: a pose, a joint's angle or offset, whether a part is there, a fill.
static func _bakes(ch: String) -> bool:
	return ch.ends_with(":pose") or ch.ends_with(":angle") or ch.ends_with(":offset") or ch.ends_with(":shown") \
		or ch.ends_with(":fill")


## The first moment a channel's moves [param b] differ from what they were, [param a] ([method replan]):
## where the first move that is not the same begins - or, the same move from the same place and the same
## start whose place goes by its time alone ([method _length_free]), ending elsewhere, where the sooner
## end is. INF: nothing differs.
func _changed_from(a: Array, b: Array) -> float:
	for k in maxi(a.size(), b.size()):
		if k >= a.size():
			return float((b[k] as Dictionary)["s0"])
		if k >= b.size():
			return float((a[k] as Dictionary)["s0"])
		var ea: Dictionary = a[k]
		var eb: Dictionary = b[k]
		var s0 := minf(float(ea["s0"]), float(eb["s0"]))
		# ...and what it does: an act written again (a puppeteer's next `act`) keeps its name and its time and moves otherwise
		if String(ea.get("act", ea["i"])) != String(eb.get("act", eb["i"])) or int(ea.get("order", -1)) \
			!= int(eb.get("order", -1)) \
				or not is_equal_approx(float(ea["s0"]), float(eb["s0"])) \
					or not is_equal_approx(float(ea["t0"]), float(eb["t0"])) \
				or not _same_value(ea.get("from"), eb.get("from")) or ea.get("track") != eb.get("track"):
			return s0
		var slopes_same: bool = ea.get("_m", PackedVector3Array()) == eb.get("_m", PackedVector3Array())
		if is_equal_approx(float(ea["s1"]), float(eb["s1"])) and is_equal_approx(float(ea["t1"]), float(eb["t1"])) \
			and slopes_same:
			continue
		if slopes_same and _length_free(ea["track"]):
			return minf(float(ea["s1"]), float(eb["s1"]))
		return s0
	return INF


## Whether two values a channel starts a move from are the same: a pose, a number or a color.
static func _same_value(x: Variant, y: Variant) -> bool:
	if x is Transform3D and y is Transform3D:
		return (x as Transform3D).is_equal_approx(y)
	if (x is float or x is int) and (y is float or y is int):
		return is_equal_approx(float(x), float(y))
	return x == y


## Whether a move's place goes by its time alone, never by how long its act is: a round or an aim gone
## round by its period, a swing, a turn, a clock - over its whole act, with no formula that might read
## its length.
static func _length_free(tr: Dictionary) -> bool:
	if not String(tr.get("law", "")) in ["circle", "aim", "swing", "turn", "clock"]:
		return false
	var w: Variant = tr.get("between")
	if w is Vector2 and not (w as Vector2).is_equal_approx(Vector2(0.0, 1.0)):
		return false
	for part: Variant in [tr, tr.get("tip", {}), tr.get("grip", {})]:
		var d: Dictionary = part
		if d.has("keys") or d.has("rub"):
			return false
		for key: Variant in ["period", "lift", "radius", "amount", "rate", "start", "roll"]:
			if d.get(key) is String:
				return false
	return true

## A new plan ([method Work._timelines]): handed to the twin, and baked again from the first moment
## it changes what is baked - never from where an act it moved began. A live reading hands one over with
## each sentence, and a stir that runs as long as its words leave it has a new end every time. Only the
## channels the bake reads count (where things and parts are, their joints, whether a solid is there, a
## fill - never a brew's boil or a tint), entry by entry, and a move whose place goes by its time alone
## (a round, a swing) and only ends elsewhere is changed from where the sooner end is.
func replan() -> void:
	var from := INF
	var old: Dictionary = _chan_seen
	var now_chan: Dictionary = work._chan
	for ch: Variant in now_chan:
		if _bakes(String(ch)) or _reveal_chs.has(ch):
			from = minf(from,
				_hold_changed(String(ch), old.get(ch, []), now_chan[ch], _changed_from(old.get(ch, []), now_chan[ch])))
	for ch: Variant in old:
		if not now_chan.has(ch) and (_bakes(String(ch)) or _reveal_chs.has(ch)):
			from = minf(from, _changed_from(old[ch], []))
	# ...and when each sprinkle falls, against when it fell in the plan before (the app's own list of
	# them, [member _sprinkles_seen]: a sprinkle's Dictionary is the bake's, which writes into it as it falls)
	for sp: Variant in _sprinkles_drawn:
		var sd: Dictionary = sp
		var was: Vector2 = _sprinkles_seen.get(String(sd["key"]), Vector2(INF, INF))
		var now := _sprinkle_span_in(sd, work.runs)
		if not now.is_equal_approx(was) and not (is_inf(now.x) and is_inf(was.x)):
			from = minf(from, minf(was.x, now.x))
		_sprinkles_seen[String(sd["key"])] = now
	_runs_seen = (work.runs as Array).duplicate(true)
	_chan_seen = now_chan
	var job := {"plan": work.plan_state(["planned"]), "from": from}
	_lock.lock()
	if _pending != null and float((_pending as Dictionary)["from"]) < from:
		job["from"] = (_pending as Dictionary)["from"]
	_pending = job
	_lock.unlock()
	if _sem != null:
		_sem.post()


## ...or sooner, where a change at [param f] on channel [param ch] (plans [param a], then [param b]) has
## the hand hold what the move before it left, which the last plan had it let go of ([method
## _holds_across]): its next move brought within a pause - baked again from that move's end. Never the
## other way: what the last plan held a pause longer than this one would is a thing that hovered a
## moment, and going back for it would make the show wait while the bake went back over what it had
## shown. A move placed where a hold already stood in for it ([method _to_come]) turns nothing.
func _hold_changed(ch: String, a: Array, b: Array, f: float) -> float:
	if f == INF:
		return f
	var last: Dictionary = {}
	for e: Variant in b:
		if float((e as Dictionary)["s1"]) <= f:
			last = e
	if last.is_empty():
		return f
	var was: Dictionary = {}
	for e: Variant in a:
		if float((e as Dictionary)["s0"]) > float(last["s1"]):
			was = e
			break
	var now: Dictionary = {}
	for e: Variant in b:
		if float((e as Dictionary)["s0"]) > float(last["s1"]):
			now = e
			break
	var to_come := _to_come_in(ch, last)
	return minf(f, float(last["s1"])) if _holds_across(last, now, to_come) and not _holds_across(last, was, to_come) else f


## [method _to_come] by the work's acts, for a plan on the app's thread ([method replan]): whether an act
## after [param last]'s moves channel [param ch] at all - placed or not, as the bake's twin asks it of
## what it was handed.
func _to_come_in(ch: String, last: Dictionary) -> bool:
	for ai in range(int(last.get("i", -1)) + 1, work.acts.size()):
		for tr: Variant in (work.acts[ai] as Dictionary)["tracks"]:
			if String((tr as Dictionary).get("_ch", "")) == ch:
				return true
	return false


## Show time at bake frame [param k].
func _t_of(k: int) -> float:
	return _t0 + float(k) / float(FPS)


## The bake frame at show time [param t] (the one it lies in).
func _k_of(t: float) -> int:
	return int(floor((t - _t0) * float(FPS) + 1e-6))


## The plan handed over taken up: the twin's, and the bake gone back to the last checkpoint before what
## it moved. Where each held move began ([member _held]) is kept: what the plan changed lies past the
## bake, or the bake goes back to a checkpoint, which holds its own. Begun again from where the thing is
## by then, a move's way and turn would be taken twice.
func _take_plan() -> void:
	_lock.lock()
	var job: Variant = _pending
	_pending = null
	_lock.unlock()
	if job == null:
		return
	twin.adopt_plan((job as Dictionary)["plan"])
	_intervals = {}
	_owner_pose = {}
	_hold_spans = {}
	_with_seat_of = {}
	_spans = null
	# ...from the first act, before 0 where it is ([member _t0]): an earlier past is baked from as built -
	# what was done before the first act changed nothing
	var first := 0.0
	for r: Variant in twin.runs:
		first = minf(first, float((r as Dictionary)["t0"]))
	var origin := minf(floor((first - PAST_LEAD) * float(FPS)) / float(FPS), 0.0) if first < 0.0 else 0.0
	if origin < _t0:
		_t0 = origin
		_carried = null
		_restore(_ck[0])
		_lock.lock()
		frames.resize(0)
		_lock.unlock()
	if _carried != null:
		var c: Dictionary = _carried
		_carried = null
		if _take_carried(c):
			resumed_at = _t_of(_k)
			return
	var from := float((job as Dictionary)["from"])
	if from == INF:
		return
	if _t_of(_k) > from:
		var ck: Dictionary = _ck[0]
		for c: Variant in _ck:
			if _t_of(int((c as Dictionary)["k"])) <= from:
				ck = c
		_restore(ck)
	resumed_at = _t_of(_k)
	# ...and what was baked past the change is gone: kept, it would be the last plan's, drawn as this
	# one's and counted as baked (what lies between the checkpoint and the change is baked again the same)
	_lock.lock()
	var keep := maxi(_k, _k_of(from))
	if frames.size() > keep:
		frames.resize(keep)
	_lock.unlock()


func _frames_reset() -> void:
	frames = []
	_k = 0
	_ck = []
	parcels = []
	ripples = []
	splashes = []
	breaks = []
	pieces = []
	_piece_at = {}
	_runs_seen = (work.runs as Array).duplicate(true)
	_chan_seen = work._chan
	_woke = PackedInt32Array()
	_rank_of.resize(rigid.bodies.size())
	_rank_of.fill(-1)
	_checkpoint()


func _checkpoint() -> void:
	var liq: Array = []
	for s: Variant in _liq:
		liq.append((s as Dictionary).duplicate(true))
	_ck.append({"k": _k, "sim": sim.snapshot(), "liq": liq, "np": parcels.size(), "nr": ripples.size(), "ns": splashes.size(),
		"npc": pieces.size(),
		"sprinkled": _sprinkles.map(func(s: Dictionary) -> int: return int(s.get("done", 0))),
		"sprinkled_ids": _sprinkles.map(func(s: Dictionary) -> PackedInt32Array: return (grains[int(s["grains"])] as Dictionary)["ids"]),
		"revealed": _reveals.map(func(r: Dictionary) -> int: return int(r["done"])),
		"revealed_ids": _reveals.map(func(r: Dictionary) -> PackedInt32Array: return (grains[int(r["grains"])] as Dictionary)["ids"]),
		"held": _held.duplicate(true), "loose": loose.map(func(L: Dictionary) -> Array: return [L["body"], L["n0"], L["full"], L.get("rest"),
			L.get("rest_host", -1), L.get("rest_hrel"), L["box"], L.get("calm", 0.0), L.get("rest_hxf"), L.get("rest_up"),
				L.get("mass", 0.0), L.get("rest_off")]),
		"swing": _swing.map(func(s: Dictionary) -> Array: return [s["a"], s["w"], s["rest"], s["still"], s["sig"], s.get("b1"), s.get("b2")]),
		"rigid": rigid.snapshot(), "body_solids": _body_solids(), "woke": _woke.size()})
	if _ck.size() > CHECKS_KEPT + 1:
		# Thinned: of all but the first and the latest few, the one whose going leaves the shortest gap goes, the older on a tie
		var drop := 1
		var least := 1 << 62
		for i in range(1, _ck.size() - CHECKS_NEAR):
			var gap := int((_ck[i + 1] as Dictionary)["k"]) - int((_ck[i - 1] as Dictionary)["k"])
			if gap < least:
				least = gap
				drop = i
		_ck.remove_at(drop)


## Each rigid body's solids as they stand: solid -> [xf, xf0, xf00, moving, jolt, stirs, presses] ([method _restore]).
func _body_solids() -> Dictionary:
	var out := {}
	for si in solids.size():
		var d: Dictionary = solids[si]
		if d.has("body"):
			out[si] = [d["xf"], d["xf0"], d["xf00"], d["moving"], d["jolt"], d.get("stirs", false), d.get("presses", false)]
	return out


func _restore(ck: Dictionary) -> void:
	_k = int(ck["k"])
	sim.restore(ck["sim"])
	# ...each swinging hinge as it was, before its solids are put where it had them
	var sw: Array = ck.get("swing", [])
	for k in mini(sw.size(), _swing.size()):
		var s: Dictionary = _swing[k]
		var was: Array = sw[k]
		s["a"] = was[0]
		s["w"] = was[1]
		s["rest"] = was[2]
		s["still"] = was[3]
		s["sig"] = was[4]
		s["b1"] = was[5]
		s["b2"] = was[6]
		s["moved"] = false
		twin.swung[int(s["wi"])] = rad_to_deg(float(s["a"]))
	# ...and each rigid body where it was, and the bodies woken by then the only ones a frame keeps
	rigid.restore(ck.get("rigid", []))
	var nw := mini(int(ck.get("woke", 0)), _woke.size())
	for j in range(nw, _woke.size()):
		_rank_of[_woke[j]] = -1
	_woke.resize(nw)
	_posed_now()
	_liq = []
	for s: Variant in ck["liq"]:
		_liq.append((s as Dictionary).duplicate(true))
	var t := _t_of(_k)
	parcels = parcels.filter(func(p: Dictionary) -> bool: return float(p["t0"]) < t)
	for p: Variant in parcels:
		if float((p as Dictionary)["t1"]) >= t:
			(p as Dictionary)["t1"] = INF
			(p as Dictionary)["into"] = -2
	ripples = ripples.filter(func(r: Dictionary) -> bool: return float(r["t"]) < t)
	splashes = splashes.filter(func(s: Dictionary) -> bool: return float(s["t"]) < t)
	_lock.lock()
	breaks = breaks.filter(func(b: Dictionary) -> bool: return float(b["t"]) < t)
	_lock.unlock()
	pieces = pieces.slice(0, int(ck.get("npc", 0)))
	_piece_at = {}
	for k in pieces.size():
		_piece_at[int((pieces[k] as Dictionary)["body"])] = k
	var done: Array = ck["sprinkled"]
	var done_ids: Array = ck.get("sprinkled_ids", [])
	for i in _sprinkles.size():
		(_sprinkles[i] as Dictionary)["done"] = int(done[i]) if i < done.size() else 0
		# ...and the grains each had let fall by then, which the solver's own were restored to
		if i < done_ids.size():
			(grains[int((_sprinkles[i] as Dictionary)["grains"])] as Dictionary)["ids"] = done_ids[i]
	var shown: Array = ck.get("revealed", [])
	var shown_ids: Array = ck.get("revealed_ids", [])
	for i in _reveals.size():
		(_reveals[i] as Dictionary)["done"] = int(shown[i]) if i < shown.size() else 0
		(grains[int((_reveals[i] as Dictionary)["grains"])] as Dictionary)["ids"] = shown_ids[i] if i < shown_ids.size() \
			else PackedInt32Array()
	# Where the work held each loose thing from, as it was: begun again, a carry under way would be held
	# from where the thing was at the checkpoint
	_held = (ck.get("held", {}) as Dictionary).duplicate(true)
	# ...and which loose things were bodies by then, each from where it became one
	var lb: Array = ck.get("loose", [])
	for li in loose.size():
		var L: Dictionary = loose[li]
		var was: Array = lb[li] if li < lb.size() else [-1, L["built"], false]
		L["body"] = int(was[0])
		L["n0"] = was[1]
		L["full"] = bool(was[2])
		if was.size() > 10:
			L["rest"] = was[3]
			L["rest_host"] = was[4]
			L["rest_hrel"] = was[5]
			L["box"] = was[6]
			L["calm"] = was[7]
			L["rest_hxf"] = was[8]
			L["rest_up"] = was[9]
			L["mass"] = was[10]
		L["rest_off"] = was[11] if was.size() > 11 else null
	_lying_cells()
	_ck = _ck.filter(func(c: Dictionary) -> bool: return int(c["k"]) <= _k)
	# The solids where they were two frames and one before - the next frame moves them on to this one, as
	# a bake from the start would have - and what each is to meet there (a solid at rest is never reckoned
	# again until it moves)
	# ...a body's own as they were, and the two frames before: begun again with them standing still, what
	# rode a carried jar would be carried otherwise than a bake from the start carries it
	var kept: Dictionary = ck.get("body_solids", {})
	for si in solids.size():
		var d: Dictionary = solids[si]
		if d.has("body"):
			var bx := rigid.motion(int(d["body"])) * (d["rest"] as Transform3D)
			var was: Array = kept.get(si, [bx, bx, bx, false, 0.0, false, false])
			d["xf"] = was[0]
			d["xf0"] = was[1]
			d["xf00"] = was[2]
			d["inv"] = (d["xf"] as Transform3D).affine_inverse()
			d["wbox"] = ((d["xf"] as Transform3D) * (d["box"] as AABB)).grow(0.001)
			d["moving"] = was[3]
			d["jolt"] = was[4]
			d["stirs"] = was[5]
			d["presses"] = was[6]
			d["on"] = _shown(d, t)
			continue
		d["xf0"] = _pose_owner(d, maxf(t - 2.0 / float(FPS), _t0)) * (d["local"] as Transform3D)
		d["xf"] = _pose_owner(d, maxf(t - 1.0 / float(FPS), _t0)) * (d["local"] as Transform3D)
		d["xf00"] = d["xf0"]
		d["inv"] = (d["xf"] as Transform3D).affine_inverse()
		d["wbox"] = ((d["xf"] as Transform3D) * (d["box"] as AABB)).grow(0.001)
		d["moving"] = false
		d["jolt"] = 0.0
		d["on"] = _shown(d, t)
	_clear_at = t


## A bake from a table stood before ([method carry]), taken up as far as it was baked on the plan just
## taken - the checkpoint before the first moment the two differ - or false, the bake begun as it would
## be: its table not this one, or nothing of it before that moment.
func _take_carried(c: Dictionary) -> bool:
	if int(c["layout"]) != _layout or not is_equal_approx(float(c.get("t0", 0.0)), _t0):
		return false
	var upto := minf(_changed_at(c["plan"], _plan_of()) - CARRY_MARGIN, _t_of(int(c["k"])))
	var ck: Dictionary = {}
	for x: Variant in c["ck"]:
		var xd: Dictionary = x
		if _t_of(int(xd["k"])) <= upto and (ck.is_empty() or int(xd["k"]) > int(ck["k"])):
			ck = xd
	if ck.is_empty() or int(ck["k"]) <= _k:
		return false
	_lock.lock()
	frames = (c["frames"] as Array).slice(0, int(ck["k"]))
	_lock.unlock()
	# ...the bodies in the order they woke there, which its frames are kept by ([method _record])
	_woke = (c.get("woke", PackedInt32Array()) as PackedInt32Array).duplicate()
	_rank_of.fill(-1)
	for j in _woke.size():
		_rank_of[_woke[j]] = j
	parcels = c["parcels"]
	ripples = c["ripples"]
	splashes = c["splashes"]
	breaks = c.get("breaks", [])
	pieces = c.get("pieces", [])
	_ck = (c["ck"] as Array).duplicate()
	_restore(ck)
	return true


## What this bake has made, for a set stood again over the same set ([method adopt]; a preview):
## its frames, checkpoints and what fell, the plan it was baked on, and what it is made of - or what it
## was handed itself and has not yet taken up.
func carry() -> Dictionary:
	if _carried != null:
		return _carried
	_lock.lock()
	var out := {"layout": _layout, "t0": _t0, "k": _k, "frames": frames.slice(0, _k), "ck": _ck.duplicate(),
		"woke": _woke.duplicate(), "parcels": parcels.duplicate(),
		"ripples": ripples.duplicate(), "splashes": splashes.duplicate(), "breaks": breaks.duplicate(),
			"pieces": pieces.duplicate(), "plan": _plan_of()}
	_lock.unlock()
	return out


## A bake [param c] another table made ([method carry]), taken up with the first plan as far as the plans agree.
func adopt(c: Dictionary) -> void:
	_carried = c


## A bake given up: [method bake_until] stops, and what is asked after is as far as it got - for a
## preview given back while it baked on a worker.
func halt() -> void:
	_halt = true


## The plan the twin holds, as the bake reads it: each channel's entries in order - where each begins,
## and a hash of all it holds (its track, stretch, ends, slopes) - each sprinkle's the same, and what
## every act together decides from the start (what is moved and what is soft: a part an act will move
## rides its thing no longer, [method Work._work_world]).
func _plan_of() -> Dictionary:
	var chan := {}
	for ch: Variant in twin._chan:
		var list: Array = []
		for e: Variant in twin._chan[ch]:
			var d: Dictionary = (e as Dictionary).duplicate()
			d.erase("i")
			list.append([float(d["s0"]), hash(d)])
		chan[ch] = list
	var sprinkled: Array = []
	for s: Variant in _sprinkles:
		var sp := _sprinkle_span(s)
		sprinkled.append([sp.x, hash([(s as Dictionary)["track"], sp])])
	# ...and nothing the acts decide for the whole show: what they move is in their channels, and the
	# world is the table's, never the acts' ([method _goes]) - what is soft the work's clearance reads
	# (a heap a pestle goes into), never the bake
	return {"chan": chan, "sprinkles": sprinkled, "all": 0}


## The first moment two plans ([method _plan_of]) differ - 0 when they differ from the start, INF when never.
static func _changed_at(a: Dictionary, b: Dictionary) -> float:
	if int(a["all"]) != int(b["all"]):
		return 0.0
	var at := _first_unlike(a["sprinkles"], b["sprinkles"])
	var chans := {}
	for ch: Variant in a["chan"]:
		chans[ch] = true
	for ch: Variant in b["chan"]:
		chans[ch] = true
	for ch: Variant in chans:
		at = minf(at, _first_unlike((a["chan"] as Dictionary).get(ch, []), (b["chan"] as Dictionary).get(ch, [])))
	return at


## Where two lists of `[begins, hash]` first part: the earlier beginning of the first pair unlike, or INF.
static func _first_unlike(x: Array, y: Array) -> float:
	for j in maxi(x.size(), y.size()):
		if j < x.size() and j < y.size() and x[j] == y[j]:
			continue
		var t := INF
		if j < x.size():
			t = minf(t, float((x[j] as Array)[0]))
		if j < y.size():
			t = minf(t, float((y[j] as Array)[0]))
		return t
	return INF


## What this table's physics is made of, as a number: its solids, liquids, grains, loose things and
## sprinkles as built, the solver as it stands, and what the work's channels rest at and run by. Two
## tables alike in it bake alike under one plan - and no node or object is in it, whose hash would be
## its own.
func _layout_of() -> int:
	var sol: Array = []
	for sd: Variant in solids:
		var d: Dictionary = sd
		sol.append([d["part"], d["box"], d["rest"], d["local"], d["thing"], d["wi"], d["owner"], d["oi"]])
	var liq: Array = []
	for L: Variant in liquids:
		var d: Dictionary = L
		liq.append([d["solid"], d["wi"], d["name"], d["thing"], d["full_v"], d["built_v"], d["made"], d["plugs"], d["v0"]])
	var gr: Array = []
	for g: Variant in grains:
		var d: Dictionary = g
		gr.append([d["name"], d["thing"], d["wi"], d["ids"], d.get("radius", 0.0), d["solid"]])
	var lo: Array = []
	for L: Variant in loose:
		var d: Dictionary = L
		lo.append([d["wi"], d["thing"], d["body"], d["n0"], d["rad"]])
	var spr: Array = []
	for s: Variant in _sprinkles:
		spr.append((s as Dictionary)["track"])
	return hash([sol, liq, gr, lo, spr, sim.snapshot(), sim.matter, _liq, twin._rest, twin._runs_of, twin.spot("work"),
		twin.since,
		FPS,
		_rigid_of.keys(), _swing_at.keys()])


# --- the bake ---------------------------------------------------------------------------------------------

## The bake's thread: frames as far ahead of the picture as [member _want], the plan taken up as it comes.
func _run() -> void:
	while true:
		_sem.wait()
		if _quit:
			return
		while not _quit:
			_take_plan()
			_lock.lock()
			var want := _want
			_lock.unlock()
			if _t_of(_k) > want:
				break
			_bake_frame()


## Baked on the caller's thread through show time [param t] (a render, a test - and a preview, on a worker
## of its own while the app's thread waits) - or as far as it got when [method halt]ed.
func bake_until(t: float, breathe := false) -> void:
	_take_plan()
	var last := int(ceil((maxf(t, _t0) - _t0) * float(FPS)))
	while _k <= last and not _halt:
		_bake_frame()
		# ...and on a worker, a moment given up a frame, as a set built aside breathes
		if breathe:
			OS.delay_usec(0)


func _bake_frame() -> void:
	var f := _frame(_k)
	_lock.lock()
	if _k < frames.size():
		frames[_k] = f
	else:
		frames.append(f)
	_lock.unlock()
	_k += 1
	if _k % CHECK_EVERY == 0:
		_checkpoint()


## Frame [param k]: the solids where the plan has them, the liquids, what is held, a step of the grains
## and loose things, and what it all comes to - or, when nothing moves and nothing is moving, the frame before.
func _frame(k: int) -> Dictionary:
	var t := _t_of(k)
	var dt := 1.0 / float(FPS)
	var busy := _flowing()
	for i in sim.n:
		if sim.alive[i] == 1 and sim.asleep[i] == 0:
			busy = true
			break
	for s: Variant in _liq:
		if (s as Dictionary)["d"] != Vector2.ZERO or absf(float((s as Dictionary)["swirl"])) > 0.005:
			busy = true
		# ...and a stream's landing dying away: kept by a quiet frame, its last bubbles went on to the end of the show
		if ((s as Dictionary)["hit"] as Vector4).w > 0.0:
			busy = true
		# ...and its surface still moving
		if bool(((s as Dictionary)["w"] as Dictionary)["on"]):
			busy = true
	busy = busy or _sprinkling(t) or _revealing(t) or _liquid_fills(t) or _swinging() or rigid.busy() or _rings_boiling(t)
	if profiling:
		_why(t)
	# Nothing moves and nothing is moving: the frame before, with nothing reckoned
	if not busy and not _may_move(t) and k > 0 and k - 1 < frames.size():
		return frames[k - 1]
	var c0 := Time.get_ticks_usec() if profiling else 0
	# ...what swings by its weight first: where it has swung to is where its solids are
	_swings_step(t, dt)
	busy = _solids_at(t) or busy
	_spent("solids", c0)
	# ...or what the work holds of the loose things and of the parts it picks up: carried, it moves though nothing else does
	if not busy:
		for L: Variant in loose:
			if _held_at(int((L as Dictionary)["wi"]), t):
				busy = true
				break
	if not busy:
		for b: Variant in rigid.bodies:
			if _held_at(int((b as Dictionary)["wi"]), t):
				busy = true
				break
	if not busy and k > 0 and k - 1 < frames.size():
		return frames[k - 1]
	# ...and what the work picks up, held or let go, among the solids where they are now
	var c := Time.get_ticks_usec() if profiling else 0
	if not rigid.bodies.is_empty():
		_rigid_step(t, dt)
	c = _spent("rigid", c)
	_parcels_step(t, dt)
	c = _spent("parcels", c)
	var world := _liquids_step(t, dt)
	c = _spent("liquids", c)
	_wake_near_loose(t)
	_held_step(t, dt)
	_sprinkle_step(t, dt)
	_reveal_step(t)
	c = _spent("held", c)
	sim.step(dt, world)
	c = _spent("particles", c)
	_events(t)
	_rest_loose(dt)
	c = _spent("events", c)
	var rec := _record(t)
	_spent("record", c)
	return rec


## Why a frame is stepped, counted by each reason that holds ([member profiling]).
func _why(t: float) -> void:
	var why := PackedStringArray()
	for i in sim.n:
		if sim.alive[i] == 1 and sim.asleep[i] == 0:
			why.append("grain or loose awake")
			break
	for s: Variant in _liq:
		if (s as Dictionary)["d"] != Vector2.ZERO or absf(float((s as Dictionary)["swirl"])) > 0.005:
			why.append("liquid sloshing")
		if ((s as Dictionary)["hit"] as Vector4).w > 0.0:
			why.append("stream landing")
		if bool(((s as Dictionary)["w"] as Dictionary)["on"]):
			why.append("surface waves")
	if _flowing():
		why.append("stream falling")
	if _sprinkling(t):
		why.append("sprinkling")
	if _liquid_fills(t):
		why.append("liquid filling")
	if _swinging():
		why.append("swinging")
	if rigid.busy():
		why.append("rigid busy")
	if _rings_boiling(t):
		why.append("boiling")
	if _may_move(t):
		why.append("an act may move")
	for w in why:
		profile["why: " + w] = int(profile.get("why: " + w, 0)) + 1
	profile["frames asked"] = int(profile.get("frames asked", 0)) + 1


## A frame's cost by what took it, while [member profiling] (a probe's): microseconds by section, and the frames stepped.
func _spent(section: String, since: int) -> int:
	if not profiling:
		return 0
	var now := Time.get_ticks_usec()
	profile[section] = int(profile.get(section, 0)) + now - since
	return now


## Whether a stream is still falling.
func _flowing() -> bool:
	for i in range(_recent(_t_of(_k)), parcels.size()):
		if float((parcels[i] as Dictionary)["t1"]) == INF:
			return true
	return false


## The first of the parcels that may still be falling at [param t]: made no longer ago than one lives.
## They are made in the order of their time, so the ones before it are all done; only the last few are
## looked at.
func _recent(t: float) -> int:
	var i := parcels.size()
	while i > 0 and float((parcels[i - 1] as Dictionary)["t0"]) >= t - PARCEL_LIFE - 0.1:
		i -= 1
	return i


## Whether anything on the table may move at [param t]: within a stretch of any act that carries, turns or takes away a
## thing or a part (or a frame either side of one) - or while a hinge swings.
func _may_move(t: float) -> bool:
	if _swinging() or rigid.busy():
		return true
	if _spans == null:
		var all: Array = []
		for ch: Variant in twin._chan:
			var c := String(ch)
			if not (c.ends_with(":pose") or c.ends_with(":shown") or c.ends_with(":angle") or c.ends_with(":offset")):
				continue
			for e: Variant in twin._chan[ch]:
				all.append(Vector2(float((e as Dictionary)["s0"]) - 0.1, float((e as Dictionary)["s1"]) + 0.1))
		all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var merged: Array = []
		for v: Variant in all:
			if not merged.is_empty() and (v as Vector2).x <= (merged.back() as Vector2).y:
				merged[merged.size() - 1] = Vector2((merged.back() as Vector2).x,
					maxf((merged.back() as Vector2).y, (v as Vector2).y))
			else:
				merged.append(v)
		_spans = merged
	for v: Variant in _spans:
		if t < (v as Vector2).x:
			return false
		if t <= (v as Vector2).y:
			return true
	return false


## Each solid where the plan has it at [param t]: whether any moved.
func _solids_at(t: float) -> bool:
	var any := false
	var dt := 1.0 / float(FPS)
	for sd: Variant in solids:
		var d: Dictionary = sd
		# A rigid body's own are where it is ([method _rigid_step])
		if d.has("body"):
			d["on"] = _shown(d, t)
			continue
		var key := ("t%d" if String(d["owner"]) == "t" else "w%d") % int(d["oi"])
		var pose: Transform3D
		if _moves_at(key, d, t):
			pose = _cached_pose(key, d, t)
		else:
			pose = _cached_pose(key, d, NAN)
		var xf := pose * (d["local"] as Transform3D)
		d["xf00"] = d["xf0"]
		d["xf0"] = d["xf"]
		d["xf"] = xf
		var moved := not (xf as Transform3D).is_equal_approx(d["xf0"])
		d["moving"] = moved
		d["dt"] = dt
		if moved or not (d["xf0"] as Transform3D).is_equal_approx(d["xf00"]):
			d["inv"] = xf.affine_inverse()
			d["wbox"] = (xf * (d["box"] as AABB)).grow(0.001)
			var a := (xf.origin - 2.0 * (d["xf0"] as Transform3D).origin + (d["xf00"] as Transform3D).origin) / (dt * dt)
			d["jolt"] = Particles.jolt_of(a)
		else:
			d["jolt"] = 0.0
		d["on"] = _shown(d, t)
		any = any or moved
	return any


## Whether solid [param d] is there to meet at [param t]: a part a work takes away (a stopper drawn out)
## is not, and neither is one not yet brought, whatever has been heard of the act that brings it - no act
## on it yet is what it started as, never "there" (a live plan not yet holding the act that brings a
## cork would otherwise stand it unseen in a vial's neck).
func _shown(d: Dictionary, t: float) -> bool:
	var ch := String(d["shown_ch"])
	return ch.is_empty() or float(twin.value(ch, t)) > 0.5


## Whether the node [param key] may move at [param t]: within a stretch of its own channels' - its pose,
## its joint's - or those of each part it is a part of, or its thing's; or as a hinge it hangs from swings.
func _moves_at(key: String, d: Dictionary, t: float) -> bool:
	for k: Variant in d.get("swings", []):
		if bool((_swing[int(k)] as Dictionary)["moved"]):
			return true
	for k: Variant in d.get("bodies", []):
		if bool((rigid.bodies[int(k)] as Dictionary)["moved"]):
			return true
	if not _intervals.has(key):
		var chs: Array = []
		if String(d["owner"]) == "t":
			chs = ["t%d:pose" % int(d["oi"])]
		else:
			var c := int(d["oi"])
			while c >= 0:
				chs.append_array(["w%d:pose" % c, "w%d:angle" % c, "w%d:offset" % c, "g%d:pose" % int(twin._group_of.get(c, -1))])
				c = int(twin._parent_work.get(c, -1))
			chs.append("t%d:pose" % int((twin.works[int(d["oi"])] as Dictionary)["thing"]))
		var spans: Array = []
		for ch: Variant in chs:
			for e: Variant in twin._chan.get(ch, []):
				spans.append(Vector2(float((e as Dictionary)["s0"]) - 0.05, float((e as Dictionary)["s1"]) + 0.05))
		_intervals[key] = spans
	for s: Variant in _intervals[key]:
		if t >= (s as Vector2).x and t <= (s as Vector2).y:
			return true
	return false


func _cached_pose(key: String, d: Dictionary, t: float) -> Transform3D:
	if is_nan(t):
		if _owner_pose.has(key):
			return (_owner_pose[key] as Array)[1]
		t = _t_of(_k)
	var p := _pose_owner(d, t)
	_owner_pose[key] = [t, p]
	return p


## The liquids a frame on: their levels, sloshes, swirls and what pours over their rims - and the world the grains meet.
func _liquids_step(t: float, dt: float) -> Dictionary:
	var lw: Array = []
	var cw := Time.get_ticks_usec() if profiling else 0
	_wet_ids = _wet_now()
	_spent("liquid: wet", cw)
	for li in liquids.size():
		var L: Dictionary = liquids[li]
		var S: Dictionary = _liq[li]
		var sd: Dictionary = solids[int(L["solid"])]
		var vs: Vessel = L["vessel"]
		var xf: Transform3D = sd["xf"]
		var binv := xf.basis.inverse()
		var scale := absf(xf.basis.determinant())
		# What the work fills or empties it by, as if by magic (a `to` on its fill)
		var wi := int(L["wi"])
		if wi >= 0 and twin._chan.has("w%d:fill" % wi):
			var f := float(twin.value("w%d:fill" % wi, t))
			if float(S["f"]) >= 0.0:
				S["v"] = float(S["v"]) + (f - float(S["f"])) * float(L["built_v"])
			S["f"] = f
		S["v"] = clampf(float(S["v"]), 0.0, float(L["full_v"]))
		# ...and its color as the work tints it: what is poured or dipped out of it carries the color it is now
		if wi >= 0 and twin._chan.has("w%d:tint" % wi):
			var tint: Variant = twin.value("w%d:tint" % wi, t)
			if tint is Color:
				S["color"] = tint
		# An empty one, at rest: nothing in it to level, slosh, turn or pour - only where it is (most of a
		# table's insides are empty)
		if float(S["v"]) <= 1e-10 and (S["d"] as Vector2) == Vector2.ZERO and (S["dd"] as Vector2) == Vector2.ZERO:
			S["c1"] = Vector3.INF
			S["c2"] = Vector3.INF
			S["q"] = 0.0
			S["swirl"] = 0.0
			S["n"] = Vector3.UP
			S["c"] = xf.origin
			if bool((S["w"] as Dictionary)["on"]):
				S["w"] = (L["waves"] as SurfaceWaves).fresh()
			lw.append({"vessel": vs, "xf": xf, "inv": sd["inv"], "n": Vector3.UP, "c": xf.origin, "axis": xf.origin, "swirl": 0.0,
				"volume": 0.0, "solid": int(L["solid"])})
			continue
		# A liquid at rest stays at rest: its vessel still, its surface level, calm and unwaved, nothing
		# pouring from it, filling it or ringing it, nothing moving or awake in it - its last frame's
		# answer, nothing reckoned (most of a table's liquids stand in bottles nobody touches, next/table_work.md).
		if _calm(li, t):
			lw.append(S["lw"])
			continue
		var cl := Time.get_ticks_usec() if profiling else 0
		var up := (binv * Vector3.UP).normalized()
		var s := _level_of(li, up, xf, scale)
		cl = _spent("liquid: level", cl)
		var c_l := vs.surface_middle(up, s)
		var c_w := xf * c_l
		# SLOSH: the surface's tilt, a damped oscillator at its first mode driven by how its middle is pushed about
		var c1: Vector3 = S["c1"]
		var c2: Vector3 = S["c2"]
		var a := Vector3.ZERO
		if c1 != Vector3.INF and c2 != Vector3.INF:
			a = (c_w - 2.0 * c1 + c2) / (dt * dt)
		S["c2"] = c1
		S["c1"] = c_w
		var R := maxf(vs.surface_radius(up, s) * pow(scale, 1.0 / 3.0), 0.003)
		var hd := maxf(vs.depth(up, s) * pow(scale, 1.0 / 3.0), 0.001)
		var w0 := sqrt(GRAVITY * XI / R * tanh(XI * hd / R))
		var d: Vector2 = S["d"]
		var dd: Vector2 = S["dd"]
		var drive := Vector2(a.x, a.z) / GRAVITY
		for sub in 2:
			var h := dt * 0.5
			var acc := -2.0 * SLOSH_DAMP * w0 * dd - w0 * w0 * (d - drive)
			dd += acc * h
			d += dd * h
		d = d.limit_length(0.35)
		# ...and a vessel with part of its rim under a liquid has that liquid's surface ([method _dips]): nothing of its own to
		# slosh
		if (d.length() < 1e-5 and dd.length() < 1e-4) or int(S["dipped"]) >= 0:
			d = Vector2.ZERO
			dd = Vector2.ZERO
		S["d"] = d
		S["dd"] = dd
		var n_w := (Vector3.UP + Vector3(d.x, 0.0, d.y)).normalized()
		cl = _spent("liquid: slosh", cl)
		# A tool in it turns it
		for sj in solids.size():
			var o: Dictionary = solids[sj]
			if not bool(o["moving"]) or sj == int(L["solid"]) or float(S["v"]) <= 1e-9:
				continue
			var ob: AABB = o["wbox"]
			var q := Vector3(ob.get_center().x, ob.position.y + minf(ob.size.y * 0.15, 0.01), ob.get_center().z)
			if (q - c_w).dot(n_w) > 0.0 or not vs.contains(sd["inv"] * q):
				continue
			var q0 := ((o["xf0"] as Transform3D) * (o["inv"] as Transform3D)) * q
			var vq := (q - q0) / dt
			var rel := Vector3(q.x - c_w.x, 0.0, q.z - c_w.z)
			if rel.length() > 0.002:
				# ...as a vortex about where it goes ([member Particles] `core`): turned as one about the axis
				# by a tool at the middle's speed over its nearness to the axis, a whole surface would go round
				# at the tool's speed over a small radius
				var core := maxf(rel.length(), R * SWIRL_CORE)
				var target := rel.cross(vq).y / (core * core)
				S["swirl"] = lerpf(float(S["swirl"]), target, minf(1.0, SWIRL_PULL * dt))
				S["core"] = lerpf(float(S["core"]), core, minf(1.0, SWIRL_PULL * dt))
		S["swirl"] = float(S["swirl"]) * exp(-dt / SWIRL_LIFE)
		S["angle"] = float(S["angle"]) + float(S["swirl"]) * dt
		cl = _spent("liquid: swirl", cl)
		# Over the rim where it stands above it - unless something stoppers it
		var sealed := false
		for pj: Variant in L["plugs"]:
			sealed = sealed or bool((solids[int(pj)] as Dictionary)["on"])
		S["q"] = 0.0
		if not sealed and float(S["v"]) > 1e-10 and int(S["dipped"]) < 0:
			var n_l := (binv * n_w).normalized()
			var of := vs.overflow(n_l, c_l.dot(n_l))
			var q := float(of["q"]) * scale
			var out := minf(q * dt, float(S["v"]))
			var k := int(of["at"])
			var lip := xf * vs.lip[k] if k >= 0 else xf.origin
			# ...unless its lip is under another liquid: sunk in it, it is that liquid, full, and nothing pours
			if out > 1e-12 and _under_liquid(lip, li) < 0:
				S["v"] = float(S["v"]) - out
				S["q"] = out / dt
				var way := (xf.basis * (vs.lip[k] - vs.rim[k])).normalized()
				way = Vector3(way.x, minf(way.y, 0.0), way.z).normalized()
				var head := maxf(float(of["head"]), 0.0) * pow(scale, 1.0 / 3.0)
				var carried := (lip - ((sd["xf0"] as Transform3D) * vs.lip[k])) / dt
				parcels.append({"t0": t, "p": lip, "v": way * sqrt(GRAVITY * head * 0.667) + carried, "vol": out, "from": li,
					"t1": INF,
					"into": -2, "color": S["color"]})
		cl = _spent("liquid: rim", cl)
		# Its surface moved by what crosses it ([SurfaceWaves])
		_waves_step(li, binv * Vector3.UP, s, dt, t)
		cl = _spent("liquid: waves", cl)
		S["lw"] = {"agit": _agitation(li, t, float(S["swirl"])), "flow": L["flow"], "t": t, "core": float(S["core"]),
			"vessel": vs, "xf": xf, "inv": sd["inv"], "n": n_w, "c": c_w, "axis": c_w, "swirl": S["swirl"], "volume": S["v"],
			"solid": int(L["solid"]), "waves": L["waves"], "w": S["w"], "dip": _dip(li), "r2": R * R * 0.5}
		lw.append(S["lw"])
		S["r2"] = R * R * 0.5
		S["n"] = n_w
		S["c"] = c_w
		# A surface under another liquid's is none: a ladle's bowl under the brew is the brew there, and its
		# own surface, drawn under the brew's, would show through it as a second, broken one
		var over := _under_liquid(c_w + Vector3.UP * 0.001, li)
		S["sunk"] = over >= 0 and float((liquids[over] as Dictionary)["full_v"]) > float(L["full_v"])
		_spent("liquid: sunk", cl)
	var cd := Time.get_ticks_usec() if profiling else 0
	_dips(dt)
	_spent("liquid: dips", cd)
	var vessels: Array = []
	for L: Variant in liquids:
		vessels.append({"solid": int((L as Dictionary)["solid"]), "vessel": (L as Dictionary)["vessel"]})
	return {"solids": solids, "liquids": lw, "top": 0.0, "vessels": vessels}


## How liquid [param li] stirs at [param t], its boil and its swirl, 0 to 1 ([method Particles.current]) - never still: the least
## [constant AGITATION_LEAST], what the air and a table do.
func _agitation(li: int, t: float, swirl: float) -> float:
	var wi := int((liquids[li] as Dictionary)["wi"])
	var boil := 0.0
	if wi >= 0:
		var ch := "w%d:boil" % wi
		if twin._chan.has(ch) or float(twin._rest.get(ch, 0.0)) > 0.0:
			boil = float(twin.value(ch, t))
	return clampf(AGITATION_LEAST + (1.0 - AGITATION_LEAST) * sqrt(Boil.share(boil)) + absf(swirl) * AGITATION_SWIRL, 0.0, 1.0)


## How liquid in solid [param si] moves, drawn once from where it stands ([method Particles.current]):
## `[kx, kz, phase, speed]` for each of two current's waves and two swell's - each as long as the vessel's
## own size makes it, so a current comes round in half a minute and a swell in about two seconds.
func _flow_of(si: int, vs: Vessel, scale: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["liquid flow", si])
	var wide := maxf(sqrt(vs.volume * scale / (PI * maxf((vs.top_y - vs.floor_y) * pow(scale, 1.0 / 3.0), 1e-4))), 0.005)
	var out := PackedFloat32Array()
	for m in 4:
		var long := wide * rng.randf_range(2.2, 3.6) if m < 2 else wide * rng.randf_range(1.6, 2.6)
		var a := rng.randf_range(0.0, TAU)
		var k := TAU / long
		var period := rng.randf_range(24.0, 38.0) if m < 2 else rng.randf_range(1.7, 2.8)
		out.append_array([cos(a) * k, sin(a) * k, rng.randf_range(0.0, TAU), TAU / period * (1.0 if rng.randf() < 0.5 else -1.0)])
	return out


## Whether liquid [param li] is at rest at [param t] ([method _liquids_step]): it has been reckoned
## before; its vessel has not moved these two frames; its surface is level and calm (no slosh, no swirl,
## no wave) and nothing pours from it, lands in it or rings it boiling; the work fills it by no `to` now;
## and nothing moving stands in its vessel's room, nor anything awake in it.
func _calm(li: int, t: float) -> bool:
	var S: Dictionary = _liq[li]
	var L: Dictionary = liquids[li]
	# ...and holds what it held when it was last reckoned: a ladle held still under its surface fills from it, and its level falls
	if not S.has("lw") or float(S["v"]) <= 1e-10 or not is_equal_approx(float(S["v"]), float((S["lw"] as Dictionary)["volume"])):
		return false
	var si := int(L["solid"])
	var sd: Dictionary = solids[si]
	if bool(sd["moving"]) or not (sd["xf"] as Transform3D).is_equal_approx(sd["xf0"]) \
		or not (sd["xf0"] as Transform3D).is_equal_approx(sd["xf00"]):
		return false
	if (S["d"] as Vector2) != Vector2.ZERO or (S["dd"] as Vector2) != Vector2.ZERO or absf(float(S["swirl"])) > 1e-4 \
			or float(S["q"]) > 0.0 or bool((S["w"] as Dictionary)["on"]) or ((S["hit"] as Vector4).w > 0.0):
		return false
	var wi := int(L["wi"])
	if wi >= 0:
		for e: Variant in twin._chan.get("w%d:fill" % wi, []):
			if t >= float((e as Dictionary)["s0"]) - 0.05 and t <= float((e as Dictionary)["s1"]) + 0.05:
				return false
		var ch := "w%d:boil" % wi
		if (twin._chan.has(ch) or float(twin._rest.get(ch, 0.0)) > 0.0) and Boil.radii(float(twin.value(ch, t))).y \
			>= BUBBLE_RINGS:
			return false
	# ...nothing comes to it: no moving solid in its vessel's room, nothing awake in it
	var room: AABB = (sd["wbox"] as AABB).grow(0.01)
	for o: Variant in solids:
		if bool((o as Dictionary)["moving"]) and ((o as Dictionary)["wbox"] as AABB).intersects(room) and o != sd:
			return false
	var wet: Variant = (_wet_ids as Dictionary).get(li) if _wet_ids is Dictionary else null
	if wet is PackedInt32Array:
		for i in (wet as PackedInt32Array):
			if i < sim.n and sim.asleep[i] == 0:
				return false
	for i in range(_recent(t), parcels.size()):
		if float((parcels[i] as Dictionary)["t1"]) == INF:
			var pp: Vector3 = _parcel_at(parcels[i], t - float((parcels[i] as Dictionary)["t0"]))
			if room.grow(0.05).has_point(pp):
				return false
	return true


## Liquid [param li]'s level along [param up] (its vessel's own space, posed [param xf], [param scale]
## its volume's): the surface that leaves under it the liquid and what stands in it - each body's own
## matter, each vessel's whole inside whether it is full or not (what is in it is in the column, and the
## air in it holds the liquid out), the loose things' and the grains' spheres - less what stood in it as
## it was built, so it stands as the set dresser drew it. A ladle dipped leaves the brew where it was, a
## stone dropped in raises it, and what is lifted out takes its share with it. Over its rim, it stands
## above it, and pours.
func _level_of(li: int, up: Vector3, xf: Transform3D, scale: float) -> float:
	var L: Dictionary = liquids[li]
	var vs: Vessel = L["vessel"]
	var full := maxf(float(L["full_v"]), 1e-12)
	var v := float((_liq[li] as Dictionary)["v"])
	var s := vs.level(up, v / full)
	var under := _displacers(li)
	if (under[0] as PackedFloat32Array).is_empty() and float(L.get("d0", 0.0)) == 0.0:
		return s
	for k in 2:
		var y := (xf * vs.surface_middle(up, s)).y
		var want := v + _under(under, y) - float(L.get("d0", 0.0))
		s = vs.level(up, clampf(want / full, 0.0, 1.0))
		if want > full:
			var r := maxf(vs.surface_radius(up, s), 0.002)
			s += (want - full) / maxf(scale, 1e-9) / (PI * r * r)
	return s


## What stood in each liquid as it was built, under its surface as drawn (`d0`, cubic meters): it stands
## where the set dresser drew it, and whatever comes or goes after moves it ([method _level_of]).
func _built_displaced() -> void:
	_wet_ids = null
	for li in liquids.size():
		var L: Dictionary = liquids[li]
		if float(L["v0"]) <= 1e-10:
			continue
		var sd: Dictionary = solids[int(L["solid"])]
		var vs: Vessel = L["vessel"]
		var xf: Transform3D = sd["rest"]
		var up := (xf.basis.inverse() * Vector3.UP).normalized()
		var y := (xf * vs.surface_middle(up, vs.level(up, float(L["v0"]) / maxf(float(L["full_v"]), 1e-12)))).y
		L["d0"] = _under(_displacers(li), y)


## What stands in liquid [param li]'s inside, wherever its surface is: `[heights, volumes]` (the table's
## space; meters, cubic meters) of the points of each body's matter ([method _matter_points]), of each
## moving vessel's inside ([member Vessel.points], every [constant INSIDE_STEP]-th) and of the loose
## things' and grains' spheres, that lie within it.
func _displacers(li: int) -> Array:
	var L: Dictionary = liquids[li]
	var own := int(L["solid"])
	var sa: Dictionary = solids[own]
	var box: AABB = sa["wbox"]
	var inv: Transform3D = sa["inv"]
	var vs: Vessel = L["vessel"]
	var hs := PackedFloat32Array()
	var ws := PackedFloat32Array()
	# ...a body that has not stirred is the solid it was before it was one, and stood as the liquid was
	# built ([method _dormant]), so only the bodies stirred are asked, not every solid on the table
	var stirred := PackedInt32Array()
	for rb: Variant in rigid.bodies:
		if not bool((rb as Dictionary).get("dormant", false)):
			stirred.append_array((rb as Dictionary)["solids"])
	for si in stirred:
		if si == own:
			continue
		var sd: Dictionary = solids[si]
		if not bool(sd.get("on", true)) or not (sd["wbox"] as AABB).intersects(box):
			continue
		var xf: Transform3D = sd["xf"]
		var det := absf(xf.basis.determinant())
		var mp: Array = _matter_points(si)
		var w := float(mp[1]) * det
		for q in (mp[0] as PackedVector3Array):
			var p := xf * q
			if box.has_point(p) and vs.contains(inv * p):
				hs.append(p.y)
				ws.append(w)
		var vi := int(_vessel_of.get(si, -1))
		if vi >= 0 and vi != li:
			var vb: Vessel = (liquids[vi] as Dictionary)["vessel"]
			var n := vb.points.size()
			var wv := vb.volume * det * float(INSIDE_STEP) / float(maxi(n, 1))
			for k in range(0, n, INSIDE_STEP):
				var p := xf * vb.points[k]
				if box.has_point(p) and vs.contains(inv * p):
					hs.append(p.y)
					ws.append(wv)
	# ...the spheres in it: as the solver last found them ([member Particles.wet]), or - as built, before it has - all in its box
	var ids: Variant = (_wet_ids as Dictionary).get(li) if _wet_ids != null else null
	if ids == null and _wet_ids != null:
		return [hs, ws]
	for i: Variant in (ids if ids != null else range(sim.n)):
		if sim.alive[i] == 1 and box.has_point(sim.x[i]) and vs.contains(inv * sim.x[i]):
			hs.append(sim.x[i].y)
			ws.append(4.0 / 3.0 * PI * pow(sim.r[i], 3.0))
	return [hs, ws]


## Whether solid [param sd] is a DORMANT body's ([RigidParts]): as built, untouched - exactly a solid that is no body.
func _dormant(sd: Dictionary) -> bool:
	return sd.has("body") and bool((rigid.bodies[int(sd["body"])] as Dictionary).get("dormant", false))


## Each liquid's spheres, as the solver last found them in it: liquid -> PackedInt32Array ([method _displacers]).
func _wet_now() -> Dictionary:
	var out := {}
	for i in sim.n:
		if sim.alive[i] == 1 and i < sim.wet.size() and sim.wet[i] >= 0:
			var li := sim.wet[i]
			if not out.has(li):
				out[li] = PackedInt32Array()
			(out[li] as PackedInt32Array).append(i)
	return out


## The volume of [param under] ([method _displacers]) below height [param y].
static func _under(under: Array, y: float) -> float:
	var hs: PackedFloat32Array = under[0]
	var ws: PackedFloat32Array = under[1]
	var out := 0.0
	for k in hs.size():
		if hs[k] < y:
			out += ws[k]
	return out


## Solid [param si]'s matter as points (its own space) and the volume each stands for (its own space's
## cubic meters): its field sampled as [method _mass_of] samples it, at most [constant MATTER_POINTS] of them.
func _matter_points(si: int) -> Array:
	var sd: Dictionary = solids[si]
	if sd.get("matter_pts") != null:
		return sd["matter_pts"]
	var f: ShapeField = sd["field"]
	var box: AABB = sd["box"]
	var cell := maxf(minf(box.size.x, minf(box.size.y, box.size.z)) / 3.0, 0.0008)
	var n := Vector3i(clampi(int(ceil(box.size.x / cell)), 2, MASS_CELLS), clampi(int(ceil(box.size.y / cell)), 2, MASS_CELLS),
		clampi(int(ceil(box.size.z / cell)), 2, MASS_CELLS))
	var step := box.size / Vector3(n)
	var pts := PackedVector3Array()
	for i in n.x:
		for j in n.y:
			for k in n.z:
				var q := box.position + step * Vector3(i + 0.5, j + 0.5, k + 0.5)
				if f.sample(q).x < 0.0:
					pts.append(q)
	var every := maxi(1, int(ceil(float(pts.size()) / float(MATTER_POINTS))))
	var kept := PackedVector3Array()
	for k in range(0, pts.size(), every):
		kept.append(pts[k])
	var out := [kept, step.x * step.y * step.z * float(pts.size()) / float(maxi(kept.size(), 1))]
	sd["matter_pts"] = out
	return out


## Liquid [param li]'s surface ([SurfaceWaves]) a frame of [param dt] on, its level [param s] along
## [param up] (its vessel's own space): each solid crossing it pushes up the cells it comes into and lets
## down those it leaves - a share of a cell at a time, by its field where the surface is - and the
## ripples run, come back off the walls and die. Tipped far (a pour), it is let be.
func _waves_step(li: int, up: Vector3, s: float, dt: float, t := 0.0) -> void:
	var L: Dictionary = liquids[li]
	var S: Dictionary = _liq[li]
	var W: SurfaceWaves = L["waves"]
	var st: Dictionary = S["w"]
	if up.normalized().y < 0.7:
		if bool(st["on"]):
			S["w"] = W.fresh()
		return
	var u := up.normalized()
	W.remask(L["vessel"], u, s)
	var vsi := int(L["solid"])
	var xf: Transform3D = (solids[vsi] as Dictionary)["xf"]
	var inv: Transform3D = (solids[vsi] as Dictionary)["inv"]
	# the surface's own box in the table's space, a sphere's width above and below
	var span := AABB(xf * W.point(0, u, s), Vector3.ZERO)
	for c: Variant in [W.n - 1, W.n * (W.n - 1), W.n * W.n - 1]:
		span = span.expand(xf * W.point(int(c), u, s))
	span = span.grow(0.01)
	var occ: Dictionary = st["occ"]
	for sj in solids.size():
		if sj == vsi:
			continue
		var o: Dictionary = solids[sj]
		# What has not moved has not changed what it holds of the surface - unless it is taken away; and
		# what a solid holds as it is first found moving there is where the surface began, never a push
		var seen := occ.has(sj)
		var quiet := not bool(o["moving"])
		if quiet and not seen:
			continue
		var was: Dictionary = occ.get(sj, {})
		var near := bool(o["on"]) and (o["wbox"] as AABB).intersects(span)
		if quiet and near:
			continue
		var now := {}
		if near:
			# the cells under its box, by its field at the surface
			var b: AABB = inv * (o["wbox"] as AABB)
			var i0 := clampi(int(floor((b.position.x - W.o.x) / W.cell)), 0, W.n - 1)
			var i1 := clampi(int(floor((b.end.x - W.o.x) / W.cell)), 0, W.n - 1)
			var j0 := clampi(int(floor((b.position.z - W.o.y) / W.cell)), 0, W.n - 1)
			var j1 := clampi(int(floor((b.end.z - W.o.y) / W.cell)), 0, W.n - 1)
			var oi: Transform3D = o["inv"]
			var f: ShapeField = o["field"]
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var c := j * W.n + i
					if W.mask[c] == 0:
						continue
					var d := f.sample(oi * (xf * W.point(c, u, s))).x
					var share := clampf(0.5 - d / W.cell, 0.0, 1.0)
					if share > 0.0:
						now[c] = share
		if seen:
			for c: Variant in now:
				var dv := float(now[c]) - float(was.get(c, 0.0))
				if absf(dv) > 1e-4:
					W.push(st, int(c), SurfaceWaves.WAKE * dv)
			for c: Variant in was:
				if not now.has(c):
					W.push(st, int(c), -SurfaceWaves.WAKE * float(was[c]))
		# kept while it is near, even holding none of it (-1: seen, crossing nothing)
		if near:
			occ[sj] = now if not now.is_empty() else {-1: 0.0}
		else:
			occ.erase(sj)
	st["occ"] = occ
	# ...and what boils in it ([Boil]): each bubble big enough to be seen breaking rings it where it
	# breaks - the bubbles the table draws and the work's sound hears
	for bb: Variant in _bubbles_in(li, t - dt, t):
		var r := float((bb as Dictionary)["r"])
		if r < BUBBLE_RINGS:
			continue
		var half := float(W.n) * W.cell * 0.5
		var at2: Vector2 = (bb as Dictionary)["at"]
		var x := W.o.x + half + at2.x * half
		var z := W.o.y + half + at2.y * half
		W.dent(st, Vector3(x, (s - u.x * x - u.z * z) / maxf(u.y, 0.05), z), r * DENT, maxf(W.cell, r * 3.0))
	W.step(st, dt)


## Liquid [param li]'s bubbles breaking from [param t0] to [param t1] ([Boil]), as its work boils it - none where it does not.
func _bubbles_in(li: int, t0: float, t1: float) -> Array:
	var wi := int((liquids[li] as Dictionary)["wi"])
	if wi < 0:
		return []
	var ch := "w%d:boil" % wi
	if not twin._chan.has(ch) and float(twin._rest.get(ch, 0.0)) <= 0.0:
		return []
	var W: SurfaceWaves = (liquids[li] as Dictionary)["waves"]
	return Boil.bubbles(wi, t0, t1, func(T: float) -> float: return float(twin.value(ch, T)), float(W.n) * W.cell)


## Whether a liquid boils hard enough at [param t] that its bubbles ring its surface ([constant BUBBLE_RINGS]): the bake is not
## quiet then.
func _rings_boiling(t: float) -> bool:
	for li in liquids.size():
		var wi := int((liquids[li] as Dictionary)["wi"])
		if wi < 0:
			continue
		var ch := "w%d:boil" % wi
		if not twin._chan.has(ch) and float(twin._rest.get(ch, 0.0)) <= 0.0:
			continue
		if Boil.radii(float(twin.value(ch, t))).y >= BUBBLE_RINGS and float((_liq[li] as Dictionary)["v"]) > 1e-9:
			return true
	return false


## How a turning liquid's surface curves (meters a square meter out from its middle, ω² / 2g): a stirred pot's stands low in
## the middle and up its wall, its level kept - ω² / 2g (r² - R² / 2), R its surface's radius ([Particles], the shader).
func _dip(li: int) -> float:
	var w := float((_liq[li] as Dictionary)["swirl"])
	return w * w / (2.0 * GRAVITY)


## A DENT in liquid [param li]'s surface at [param at] (the table's space) as big as ring [param size] (meters): where
## something has fallen in.
func _dent(li: int, at: Vector3, size: float) -> void:
	var L: Dictionary = liquids[li]
	var W: SurfaceWaves = L["waves"]
	var inv: Transform3D = (solids[int(L["solid"])] as Dictionary)["inv"]
	W.dent((_liq[li] as Dictionary)["w"], inv * at, size * DENT, maxf(W.cell, size * 6.0))


## A vessel under a liquid has its level - a ladle in its pot, a cup pushed under, a jar sunk: where the
## liquid's surface stands above the dipped vessel's rim, in the liquid's own inside, it flows over that
## rim as a weir does (the flow it would pour out by, [method Vessel.overflow]), in or out, until it
## stands as high inside as out. The inside of anything is filled so, and empties again by tipping. So
## long as any of its rim is under, the two are one surface ([member _liq]'s `dipped`): it neither
## sloshes nor pours (else a tipped ladle's surface, a few cm across, would stand it over the rim's other
## side and spill most of what it poured against the pot's wall).
func _dips(dt: float) -> void:
	var dipped := {}
	for bi in liquids.size():
		var LB: Dictionary = liquids[bi]
		var SB: Dictionary = _liq[bi]
		var sb: Dictionary = solids[int(LB["solid"])]
		if not bool(sb["on"]):
			continue
		var xb: Transform3D = sb["xf"]
		var ib := xb.affine_inverse()
		var vb: Vessel = LB["vessel"]
		var up := (xb.basis.inverse() * Vector3.UP).normalized()
		for ai in liquids.size():
			var LA: Dictionary = liquids[ai]
			var SA: Dictionary = _liq[ai]
			if ai == bi or int(LA["solid"]) == int(LB["solid"]) or float(SA["v"]) <= 1e-9:
				continue
			var sa: Dictionary = solids[int(LA["solid"])]
			# ...and what cannot have changed, asked again only if it was dipped: all but one pair of a table's insides stand
			# still
			if int(SB["dipped"]) != ai and not bool(sb["moving"]) and not bool(sa["moving"]) and (SA["was"] as Vector2) \
				== Vector2(float(SA["v"]), (SA["c"] as Vector3).y if SA.has("c") else 0.0):
				continue
			if not bool(sa["on"]) or not (sa["wbox"] as AABB).intersects(sb["wbox"]):
				continue
			# its surface along the up the dipped vessel sees, in that vessel's own space
			var s := (ib * (SA["c"] as Vector3)).dot(up)
			var of := vb.overflow(up, s)
			if float(of["q"]) <= 0.0 \
				or not (LA["vessel"] as Vessel).contains((sa["inv"] as Transform3D) * (xb * vb.rim[int(of["at"])])):
				continue
			dipped[bi] = ai
			var want := vb.share_under(up, s) * float(LB["full_v"]) - float(SB["v"])
			var most := float(of["q"]) * absf(xb.basis.determinant()) * dt
			# ...in as it stands lower inside, out as it stands higher, neither past the other's level or past what there is
			var dv := minf(minf(most, want), float(SA["v"])) if want > 0.0 else maxf(maxf(-most, want), -float(SB["v"]))
			if absf(dv) <= 1e-12:
				continue
			SA["v"] = float(SA["v"]) - dv
			SB["v"] = float(SB["v"]) + dv
			if dv > 0.0 and (not bool(LB["made"]) or float(SB["v"]) <= dv * 1.01):
				SB["color"] = (SB["color"] as Color).lerp(SA["color"], clampf(dv / float(SB["v"]), 0.0, 1.0))
	for bi in liquids.size():
		var SB: Dictionary = _liq[bi]
		SB["dipped"] = int(dipped.get(bi, -1))
		SB["was"] = Vector2(float(SB["v"]), (SB["c"] as Vector3).y if SB.has("c") else 0.0)


## Whether a liquid's fill is being changed by the work at [param t].
func _liquid_fills(t: float) -> bool:
	for L: Variant in liquids:
		var wi := int((L as Dictionary)["wi"])
		if wi < 0:
			continue
		for e: Variant in twin._chan.get("w%d:fill" % wi, []):
			if t >= float((e as Dictionary)["s0"]) and t <= float((e as Dictionary)["s1"]) + 0.05:
				return true
	return false


## The streams' parcels a frame on: each falling until it meets a liquid's surface in its vessel (it
## fills it, and rings it), something solid (spilled), or nothing.
func _parcels_step(t: float, dt: float) -> void:
	for pi in range(_recent(t), parcels.size()):
		var pd: Dictionary = parcels[pi]
		if float(pd["t1"]) != INF:
			continue
		var tau := t - float(pd["t0"])
		var at := _parcel_at(pd, tau)
		var was := _parcel_at(pd, maxf(tau - dt, 0.0))
		if tau > PARCEL_LIFE or at.y < -0.6:
			pd["t1"] = t
			pd["into"] = -1
			continue
		# Into a liquid - or an empty inside: crossing its surface (its floor) within it
		var landed := false
		for li in liquids.size():
			if li == int(pd["from"]) and tau < 0.05:
				continue
			var L: Dictionary = liquids[li]
			var S: Dictionary = _liq[li]
			var sd: Dictionary = solids[int(L["solid"])]
			var vs: Vessel = L["vessel"]
			var inv: Transform3D = sd["inv"]
			if not vs.contains(inv * at) and not vs.contains(inv * was):
				continue
			var xf: Transform3D = sd["xf"]
			var up := (xf.basis.inverse() * Vector3.UP).normalized()
			var share := float(S["v"]) / maxf(float(L["full_v"]), 1e-12)
			var s := vs.level(up, share)
			if (inv * at).dot(up) <= s + 0.0005:
				S["v"] = minf(float(S["v"]) + float(pd["vol"]), float(L["full_v"]))
				var mix := float(pd["vol"]) / maxf(float(S["v"]), 1e-12)
				S["color"] = (S["color"] as Color).lerp(pd["color"], clampf(mix, 0.0, 1.0)) if not bool(L["made"]) \
					or float(S["v"]) <= float(pd["vol"]) * 1.01 else S["color"]
				S["hit"] = Vector4(at.x, at.y, at.z, clampf(float(pd["vol"]) / dt * 2000.0, 0.0, 0.0012))
				pd["t1"] = t
				pd["into"] = li
				landed = true
				break
		if landed:
			continue
		# ...or something solid - but its own vessel's rim, which it leaves from, only once it has fallen
		# clear of it - looked for all along its way, never only where the frame leaves it: at a stream's
		# pace a parcel can step over a thin wall between two frames
		var before := _solid_on_way(was, at, int((liquids[int(pd["from"])] as Dictionary)["solid"]) if tau < 0.15 else -1)
		if before != Vector3.INF:
			pd["t1"] = t
			pd["into"] = -1
			# ...and what strikes a vessel's inside runs down into it, never lost: a ladle drawn up out of its pot spills over the
			# pot's inner wall, and its spill is not counted gone
			var skip_l := int(pd["from"]) if tau < 0.15 else -1
			# ...asked a little back along its way too: right at a wall, a point lies in the inside's inset, outside it
			var into := _inside_of(before, skip_l)
			if into < 0:
				into = _inside_of(before.lerp(was, 0.5), skip_l)
			if into < 0:
				into = _inside_of(was, skip_l)
			if into >= 0:
				var S: Dictionary = _liq[into]
				S["v"] = minf(float(S["v"]) + float(pd["vol"]), float((liquids[into] as Dictionary)["full_v"]))
				pd["into"] = into
	# a stream that has stopped landing rings no more
	for S: Variant in _liq:
		var h: Vector4 = (S as Dictionary)["hit"]
		(S as Dictionary)["hit"] = Vector4(h.x, h.y, h.z, h.w * 0.85) if h.w > 1e-5 else Vector4.ZERO


static func _parcel_at(p: Dictionary, tau: float) -> Vector3:
	return (p["p"] as Vector3) + (p["v"] as Vector3) * tau + Vector3.DOWN * (0.5 * GRAVITY * tau * tau)


## The liquid whose surface stands over [param p] (the table's space) in its own inside, other than [param skip]; or -1.
func _under_liquid(p: Vector3, skip: int) -> int:
	for li in liquids.size():
		var S: Dictionary = _liq[li]
		if li == skip or float(S["v"]) <= 1e-9 or not S.has("c"):
			continue
		var sd: Dictionary = solids[int((liquids[li] as Dictionary)["solid"])]
		if not (sd["wbox"] as AABB).has_point(p) \
			or not ((liquids[li] as Dictionary)["vessel"] as Vessel).contains((sd["inv"] as Transform3D) * p):
			continue
		if (p - (S["c"] as Vector3)).dot(S["n"] as Vector3) < 0.0:
			return li
	return -1


## Where a way from [param a] to [param b] (the table's space) first meets something solid but solid
## [param skip], or the table's top: the last place on it before - or Vector3.INF, where it meets
## nothing. Looked along in steps of [constant PARCEL_STEP], against the solids its way's box crosses.
func _solid_on_way(a: Vector3, b: Vector3, skip: int) -> Vector3:
	var way := AABB(a, Vector3.ZERO).expand(b)
	var near := PackedInt32Array()
	for si in solids.size():
		var d: Dictionary = solids[si]
		if si != skip and bool(d["on"]) and (d["wbox"] as AABB).intersects(way):
			near.append(si)
	var steps := clampi(int(ceil(a.distance_to(b) / PARCEL_STEP)), 1, 24)
	var last := a
	for k in range(1, steps + 1):
		var q := a.lerp(b, float(k) / float(steps))
		if q.y <= 0.0005:
			return last
		for si in near:
			var d: Dictionary = solids[si]
			if (d["wbox"] as AABB).has_point(q) and (d["field"] as ShapeField).sample((d["inv"] as Transform3D) * q).x < 0.0:
				return last
		last = q
	return Vector3.INF


## The liquid whose vessel's inside holds [param p] (the table's space), other than [param skip]; or -1.
func _inside_of(p: Vector3, skip: int) -> int:
	for li in liquids.size():
		if li == skip:
			continue
		var sd: Dictionary = solids[int((liquids[li] as Dictionary)["solid"])]
		if bool(sd.get("on", true)) and (sd["wbox"] as AABB).has_point(p) \
			and ((liquids[li] as Dictionary)["vessel"] as Vessel).contains((sd["inv"] as Transform3D) * p):
			return li
	return -1


func _in_solid(p: Vector3, skip := -1) -> bool:
	for si in solids.size():
		if si == skip:
			continue
		var d: Dictionary = solids[si]
		if not bool(d["on"]) or not (d["wbox"] as AABB).has_point(p):
			continue
		if (d["field"] as ShapeField).sample((d["inv"] as Transform3D) * p).x < 0.0:
			return true
	return false


## What the work holds: a loose thing an act carries goes where the act has it, from where it really is -
## its first moment re-based on where the physics left it.
func _held_step(t: float, dt: float) -> void:
	for li in loose.size():
		var L: Dictionary = loose[li]
		var wi := int(L["wi"])
		# one taken up is a body from then on
		if int(L["body"]) < 0 and (not _held_at(wi, t) or not _wake_loose(li, t)):
			continue
		var b: Dictionary = sim.bodies[int(L["body"])]
		var n0: Transform3D = L["n0"]
		var now := sim.body_pose(int(L["body"])) * n0
		# ...held up between its moves as a rigid part is ([method _held_aloft]), when a later move takes it up again and let go
		# it would fall
		var held: Variant = _held_pose(wi, t, now) if _held_at(wi, t) else _held_aloft(-1, wi, t, li)
		if held == null:
			b["held"] = null
			continue
		var was: Variant = _held_pose(wi, t - dt, now) if _held_at(wi, t - dt) else _held_aloft(-1, wi, t - dt, li)
		b["held"] = (held as Transform3D) * n0.affine_inverse()
		b["held_from"] = (was as Transform3D) * n0.affine_inverse() if was != null else sim.body_pose(int(L["body"]))


## The channel a hand moves [param wi] by: a part's pose - or, less than 0, a whole thing's, -1 less its
## number ([method _make_rigid]: a thing an act moves is a body too).
func _ch_of(wi: int) -> String:
	return "w%d:pose" % wi if wi >= 0 else "t%d:pose" % (-1 - wi)


## ...and where its node stood as built (the table's space).
func _rest_of(wi: int) -> Transform3D:
	return work._rest[_ch_of(wi)]


## Whether the work holds loose work [param wi] at [param t] - by itself or with its group: its stretches
## found once a plan ([member _hold_spans]), those less than [constant HOLD_GAP] apart one hold - a hand
## never lets go between one move and the next. A whole thing is [method _ch_of]'s.
## The solids of what [param wi]'s paint act lays it on at show time [param t]: none while no paint act holds it.
func _painted_by(wi: int, t: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	for e: Variant in twin._chan.get(_ch_of(wi), []):
		var ed: Dictionary = e
		var tr: Dictionary = ed["track"]
		if String(tr["law"]) != "paint" or t < float(ed.get("s0", ed["t0"])) or t > float(ed.get("s1", ed["t1"])):
			continue
		# ...what it paints, and the pots, the water and the towel it goes to: what the member posing its law says its tool meets
		# ([method WorkMember.work_meets]), joined to the twin already, never made for the asking
		var by: WorkMember = twin._by_law.get(String(tr["law"]))
		var tis := PackedInt32Array(by.work_meets(tr)) if by != null \
			else PackedInt32Array([twin._thing_named(String(tr.get("press", "")))])
		for si in solids.size():
			var ti := int((solids[si] as Dictionary).get("thing", -1))
			if ti >= 0 and tis.has(ti) and not out.has(si):
				out.append(si)
	return out


func _held_at(wi: int, t: float) -> bool:
	if not _hold_spans.has(wi):
		var all: Array = []
		var chans: Array = [_ch_of(wi)]
		var gi := int(twin._group_of.get(wi, -1))
		if gi >= 0:
			chans.append("g%d:pose" % gi)
		for ch: Variant in chans:
			var list: Array = twin._chan.get(ch, [])
			for k in list.size():
				all.append(Vector2(float((list[k] as Dictionary)["s0"]), float((list[k] as Dictionary)["s1"])))
				# ...and between two moves the work walks it on, however long (a pen a hand keeps holding between writes)
				if k + 1 < list.size() and _walked(ch, (float((list[k] as Dictionary)["s1"])
						+ float((list[k + 1] as Dictionary)["s0"])) * 0.5) != null:
					all.append(Vector2(float((list[k] as Dictionary)["s1"]), float((list[k + 1] as Dictionary)["s0"])))
		all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var spans := PackedVector2Array()
		for v: Variant in all:
			if not spans.is_empty() and (v as Vector2).x - spans[spans.size() - 1].y < HOLD_GAP:
				spans[spans.size() - 1] = Vector2(spans[spans.size() - 1].x, maxf(spans[spans.size() - 1].y, (v as Vector2).y))
			else:
				spans.append(v)
		_hold_spans[wi] = spans
	for sp in (_hold_spans[wi] as PackedVector2Array):
		if t >= sp.x and t < sp.y:
			return true
	return false


## Where the work walks channel [param ch] at [param t] between the move before and the move after ([method Work._between]: a pen
## a hand keeps holding from one write to the next) - null where it holds it as a move left it.
func _walked(ch: String, t: float) -> Variant:
	var last: Dictionary = {}
	var next: Dictionary = {}
	for e: Variant in twin._chan.get(ch, []):
		if float((e as Dictionary)["s1"]) <= t:
			last = e
		elif float((e as Dictionary)["s0"]) > t:
			next = e
			break
	if last.is_empty() or next.is_empty():
		return null
	return twin._between(ch, last, next, t)


## Where the work holds loose work [param wi] at [param t] (its node's pose, the table's space), or null when nothing
## does - each move begun from where the physics has it, [param now].
func _held_pose(wi: int, t: float, now: Transform3D) -> Variant:
	var own := _ch_of(wi)
	for e: Variant in twin._chan.get(own, []):
		var ed: Dictionary = e
		if t < float(ed["s0"]) or t >= float(ed["s1"]):
			continue
		var key := str(ed.get("t0")) + "|" + own + "|" + str(ed.get("s0"))
		if not _held.has(key):
			var e2 := ed.duplicate()
			e2["from"] = now
			# ...its way over what is in it found from there ([method Work._clearance])
			e2.erase("_clear")
			e2.erase("_pour")
			e2.erase("_dip")
			# ...and a tool's way to its work ([method Work._entry_lift]) from where it is, never from
			# where the plan had it
			e2.erase("_entry")
			_held[key] = e2
		var e3: Dictionary = _held[key]
		return twin._eval_entry(e3, t - float(e3["t0"]), t)
	# ...between two moves the work walks it on, where it walks it ([method _walked])
	var walked: Variant = _walked(own, t)
	if walked != null:
		return walked
	var gi := int(twin._group_of.get(wi, -1))
	# ...between two moves a hand holds it where the last one left it ([method _held_at])
	var last := -1.0
	for e: Variant in twin._chan.get(own, []):
		if float((e as Dictionary)["s1"]) <= t and float((e as Dictionary)["s1"]) > t - HOLD_GAP:
			last = float((e as Dictionary)["s1"])
	if last >= 0.0 and gi < 0:
		return _held_pose(wi, last - 1e-4, now)
	if gi >= 0:
		var gch := "g%d:pose" % gi
		for e: Variant in twin._chan.get(gch, []):
			var ed: Dictionary = e
			if t < float(ed["s0"]) or t >= float(ed["s1"]):
				continue
			var key := str(ed.get("t0")) + "|" + gch + "|" + str(ed.get("s0")) + "|" + str(wi)
			if not _held.has(key):
				_held[key] = [twin.value(gch, float(ed["s0"])), now]
			var g0: Transform3D = (_held[key] as Array)[0]
			var p0: Transform3D = (_held[key] as Array)[1]
			return (twin.value(gch, t) as Transform3D) * g0.affine_inverse() * p0
	return null


# --- what the work picks up -------------------------------------------------------------------------------

## What the work picks up, each a rigid body ([RigidParts]): a free part some act moves that is not
## loose - its own solids and those of every part of it with no joint of its own, their mass, middle and
## inertia, and their surfaces - asleep as it was built on what holds it. Without a body, a part would go
## exactly where its acts said, through whatever was there. And every whole thing an act moves, of its
## own solids and those of every part of it that moves only as it does ([method _rides_thing]): a thing
## carried is a body too, so it respects physical boundaries.
func _make_rigid() -> void:
	for wi in work.works.size():
		var wk: Dictionary = work.works[wi]
		if String(wk["kind"]) != "free" or bool((wk["w"] as Dictionary).get("loose", false)) or not _goes(wi) \
				or not work._rest.has("w%d:pose" % wi):
			continue
		_add_body(wi, _solids_of(_unjointed([wi])))
	# ...and every thing that may be moved whole - all but what holds a flame - whether or not an act moves it (as [method _goes])
	for ti in work.things.size():
		if bool((work.things[ti] as Dictionary).get("lit", false)) or not work._rest.has("t%d:pose" % ti):
			continue
		var own := PackedInt32Array()
		for si in solids.size():
			var sd: Dictionary = solids[si]
			if int(sd["thing"]) == ti and not sd.has("body") and (String(sd["owner"]) == "t" or _rides_thing(int(sd["wi"]))):
				own.append(si)
		_add_body(-1 - ti, own)
	_posed_now()
	# ...and which of them moves each solid: the body of a part it is a part of, or of the thing it is a part of
	for sd: Variant in solids:
		var d: Dictionary = sd
		var on: Array = []
		var c := int(work._parent_work.get(int(d["wi"]), -1)) if int(d["wi"]) >= 0 else -1
		while c >= 0:
			if _rigid_of.has(c):
				on.append(int(_rigid_of[c]))
			c = int(work._parent_work.get(c, -1))
		if not d.has("body") and _rigid_of.has(-1 - int(d["thing"])):
			on.append(int(_rigid_of[-1 - int(d["thing"])]))
		d["bodies"] = on


## Whether part [param wi] moves only as its thing does: neither it nor any part it hangs from has a
## joint of its own or is a body of its own. A free part is a thing of its own standing in its thing or
## on it, never welded into it ([method _goes]): four jars side by side, carried whole, are not one body.
func _rides_thing(wi: int) -> bool:
	var c := wi
	while c >= 0:
		var k := String((work.works[c] as Dictionary)["kind"])
		if _rigid_of.has(c) or k != "":
			return false
		c = int(work._parent_work.get(c, -1))
	return true


## Whether free part [param wi] is a body of its own: every free part is, whatever the acts do - riding
## what holds it up as a thing set on another does (next/table_work.md). If a part were a body only
## when some act moved it, the same jar would be an immovable solid or a body by what came minutes after,
## and every new act that moved something would change the world itself, so nothing baked before it could
## be kept.
func _goes(_wi: int) -> bool:
	return true


## What a body of solids [param own] is, each posed [param xfs] (the table's space) and of mass [param masses] ([method
## _mass_of]): `{m, c (its middle), i (its inertia about it, a Basis), pts (its surface)}` - empty where there is nothing to it.
func _made_body(own: PackedInt32Array, xfs: Array, masses: Array) -> Dictionary:
	var m := 0.0
	var c := Vector3.ZERO
	for ms: Variant in masses:
		m += float((ms as Dictionary)["m"])
		c += ((ms as Dictionary)["c"] as Vector3) * float((ms as Dictionary)["m"])
	if m <= 0.0:
		return {}
	c /= m
	# its inertia about its own middle: each solid's about its own, moved there
	var ix := Vector3.ZERO
	var iy := Vector3.ZERO
	var iz := Vector3.ZERO
	for ms: Variant in masses:
		var ib: Basis = (ms as Dictionary)["i"]
		var r: Vector3 = ((ms as Dictionary)["c"] as Vector3) - c
		var mk := float((ms as Dictionary)["m"])
		var r2 := r.length_squared()
		ix += ib.x + Vector3(r2 - r.x * r.x, -r.x * r.y, -r.x * r.z) * mk
		iy += ib.y + Vector3(-r.y * r.x, r2 - r.y * r.y, -r.y * r.z) * mk
		iz += ib.z + Vector3(-r.z * r.x, -r.z * r.y, r2 - r.z * r.z) * mk
	var pts := PackedVector3Array()
	for k in own.size():
		for q in ((solids[own[k]] as Dictionary)["field"] as ShapeField).surface_points():
			pts.append((xfs[k] as Transform3D) * q)
	return {"m": m, "c": c, "i": Basis(ix, iy, iz), "pts": pts}


## A rigid body of solids [param own], keyed [param key] (a part's work, or a whole thing's, [method
## _ch_of]): their mass, middle and inertia, their surfaces, asleep as built on what holds them - its
## number, or -1 when there is nothing to it.
func _add_body(key: int, own: PackedInt32Array) -> int:
	if own.is_empty():
		return -1
	var rests: Array = []
	var masses: Array = []
	for si in own:
		rests.append((solids[si] as Dictionary)["rest"])
		masses.append(_mass_of(si))
	var made := _made_body(own, rests, masses)
	if made.is_empty():
		return -1
	var c: Vector3 = made["c"]
	var pts: PackedVector3Array = made["pts"]
	var host := _rigid_host(own, c, pts)
	var mu := _surface_friction(String(((solids[own[0]] as Dictionary)["part"] as Dictionary).get("material", "")))
	var bi := rigid.add(key, own, rests, float(made["m"]), made["i"], c, pts, mu, host,
		(solids[host] as Dictionary)["rest"] if host >= 0 else Transform3D.IDENTITY)
	_rigid_of[key] = bi
	for si in own:
		(solids[si] as Dictionary)["body"] = bi
		# ...and what its steps say of it, as it is read before its first ([RigidParts] sets them each step): never a key first
		# given on the bake's thread
		(solids[si] as Dictionary)["stirs"] = false
		(solids[si] as Dictionary)["presses"] = true
	# ...its seat: what of its own thing a part was built touching (a cork, its jar's neck), [constant
	# SEAT_TOUCH] near - never a part of its own: a jar is not seated in the cork in its neck (seated on
	# each other, they would be welded together where they stand)
	var seat := PackedInt32Array()
	if key >= 0:
		var ti := int((solids[own[0]] as Dictionary)["thing"])
		for si in solids.size():
			var sd: Dictionary = solids[si]
			if int(sd["thing"]) != ti or own.has(si) or work._within(int(sd["wi"]), key) != 0:
				continue
			# ...and what holds it up: touching it where its surface faces up - a jar is not seated in the stopper pressing on its
			# lip, whatever part of whom each is
			var inv := (sd["rest"] as Transform3D).affine_inverse()
			for q in pts:
				var f: Vector4 = (sd["field"] as ShapeField).sample(inv * q)
				if f.x < SEAT_TOUCH and ((sd["rest"] as Transform3D).basis * Vector3(f.y, f.z, f.w)).normalized().y \
					> RigidParts.HELD_UP:
					seat.append(si)
					break
	(rigid.bodies[bi] as Dictionary)["seat"] = seat
	# ...and what of its own thing it stands through as built, deeper than any fit and never laid out of it ([method lay_loose]: a
	# vial through a rack's bar drawn with no holes in it): the set dresser's hole, never met ([method _rigid_step])
	var through := PackedInt32Array()
	if key >= 0:
		var ti := int((solids[own[0]] as Dictionary)["thing"])
		for si in solids.size():
			var sd: Dictionary = solids[si]
			if int(sd["thing"]) != ti or own.has(si) or work._within(int(sd["wi"]), key) != 0:
				continue
			var inv := (sd["rest"] as Transform3D).affine_inverse()
			var near := ((sd["rest"] as Transform3D) * (sd["box"] as AABB)).grow(0.001)
			for q in pts:
				if near.has_point(q) and float((sd["field"] as ShapeField).sample(inv * q).x) < -LAY_DEEP:
					through.append(si)
					break
	(rigid.bodies[bi] as Dictionary)["through"] = through
	return bi


## What a body of solids [param own] (its middle [param c], its surface [param pts], the table's space as built) rests on as
## built: an inside holding its middle and lowest point, not its own; else the solid nearest under its lowest point, within a few
## millimeters; else the table's top (-1).
func _rigid_host(own: PackedInt32Array, c: Vector3, pts: PackedVector3Array) -> int:
	var low := c
	for p in pts:
		if p.y < low.y:
			low = p
	for li in liquids.size():
		var ls := int((liquids[li] as Dictionary)["solid"])
		if own.has(ls):
			continue
		var inv := ((solids[ls] as Dictionary)["rest"] as Transform3D).affine_inverse()
		var vs: Vessel = (liquids[li] as Dictionary)["vessel"]
		if vs.contains(inv * c) and vs.contains(inv * low):
			return ls
	var best := -1
	var bd := 0.004
	for si in solids.size():
		if own.has(si):
			continue
		var sd: Dictionary = solids[si]
		# (never grown by less than nothing: the best so far is below 0 once the point is found inside a
		# solid, and a thin solid's box shrunk by it would have a negative size)
		if not (sd["wbox"] as AABB).grow(maxf(bd, 0.0)).has_point(low):
			continue
		var d := (sd["field"] as ShapeField).sample((sd["inv"] as Transform3D) * low).x
		if d < bd:
			bd = d
			best = si
	return best


## Each rigid body a frame on, at show time [param t]: where the work holds each now (each move begun
## where the bake has it, or held up between its moves, [method _held_aloft]), then their steps among
## the solids - and the twin told where they went.
func _rigid_step(t: float, dt: float) -> void:
	for bi in rigid.bodies.size():
		var b: Dictionary = rigid.bodies[bi]
		var wi := int(b["wi"])
		# ...a dormant one ([RigidParts]), untouched as built and taken up by no act now: nothing of it to
		# reckon - the solver says whether something comes to it
		# (what it was built through it never meets, held or not - [method _add_body])
		var through: PackedInt32Array = b.get("through", PackedInt32Array())
		if bool(b.get("dormant", false)) and not _held_at(wi, t):
			b["seat_skip"] = through
			continue
		var n0 := _rest_of(wi)
		var now := rigid.motion(bi) * n0
		var moving := _held_at(wi, t)
		var held: Variant = _held_pose(wi, t, now) if moving else _held_aloft(bi, wi, t)
		b["seat_skip"] = through
		# A part in its seat goes with its seat, unless its own move takes it out ([method _with_seat]): a
		# cork carried with its jar, however its keys were written, or let go seated in its neck - welded
		# there, eased onto it, and woken by nothing but a hand taking it out
		var seat := _seated(b, wi, now)
		var weld := false
		if seat >= 0:
			if held != null:
				weld = moving and _with_seat(wi, seat, t)
			else:
				# ...welded already, let go there by a hand this moment, or come to rest snug in it by itself - never pulled in
				# from where it fell
				weld = (rigid.welded(bi) and int(b["weld"]) == seat) or b["held"] != null \
					or not _off_seat(seat, wi, now, SEAT_SNUG, SEAT_SNUG_TILT)
		if weld:
			if not rigid.welded(bi) or int(b["weld"]) != seat:
				_weld(bi, seat)
			continue
		if rigid.welded(bi):
			rigid.unweld(bi)
		if held == null:
			if b["held"] != null:
				b["held"] = null
				# ...a hand lets go gently: lowered onto what takes it, never dropped
				rigid.guide(bi)
			continue
		# ...eased into its seat or out of it by a hand, it never meets its seat: the hand knows a fit the set dresser made to
		# the millimeter, which the solver's points are coarser than ([method _seat])
		var skip := through.duplicate()
		for si: Variant in b.get("seat", PackedInt32Array()):
			if not _off_seat(si, wi, now, SEAT_REACH, SEAT_TURN):
				skip.append(si)
		# ...and a tool painting a surface is laid on it, never pushed off it: a brush's hairs and a sponge's face
		# meet what they paint as the hand means them to, and the bake leaves the tool where its law puts it
		if moving:
			skip.append_array(_painted_by(wi, t))
		b["seat_skip"] = skip
		var was: Variant = null
		if b["held"] != null:
			was = _held_pose(wi, t - dt, now) if _held_at(wi, t - dt) else _held_aloft(bi, wi, t - dt)
		b["held"] = (held as Transform3D) * n0.affine_inverse()
		b["held_from"] = (was as Transform3D) * n0.affine_inverse() if was != null else rigid.motion(bi)
	rigid.step(dt,
		{"solids": solids, "top": 0.0, "spheres": {"x": sim.x, "r": sim.r, "alive": sim.alive, "n": sim.n, "touch": sim.touch,
		"host": sim.host, "asleep": sim.asleep}})
	_posed_now()


## In its seat - a stopper in its jar's neck, a lid on its crock, a vial in its rack, a ladle on its
## rest: the seat (what of its own thing rigid part body [param b] was built touching) it sits on now
## within [constant SEAT_NEAR] and [constant SEAT_TILT] of how it sat there as built (its node at
## [param now]), the nearest - or -1.
func _seated(b: Dictionary, wi: int, now: Transform3D) -> int:
	var seats: PackedInt32Array = b.get("seat", PackedInt32Array())
	if seats.is_empty():
		return -1
	var built := _rest_of(wi)
	var best := -1
	var least := INF
	for si in seats:
		var sd: Dictionary = solids[si]
		if not bool(sd.get("on", true)) or _off_seat(si, wi, now, SEAT_NEAR, SEAT_TILT):
			continue
		var d := ((sd["xf"] as Transform3D).affine_inverse()
			* now).origin.distance_to(((sd["rest"] as Transform3D).affine_inverse() * built).origin)
		if d < least:
			least = d
			best = si
	return best


## Welded to its seat: rigid part body [param bi] sits on solid [param si] exactly as it was built
## there, eased onto it, asleep on it and woken by nothing but a hand ([method RigidParts.weld]) - a fit
## the set dresser made is a rest, and the solver's points are coarser than a cork's cap on a lip 5 mm
## wide.
func _weld(bi: int, si: int) -> void:
	var sd: Dictionary = solids[si]
	var wi := int((rigid.bodies[bi] as Dictionary)["wi"])
	# ...its motion from as built, in its seat's space, as it was built: the seat's own motion
	var rel := (sd["rest"] as Transform3D).affine_inverse()
	rigid.weld(bi, si, rel, sd["xf"])


## Whether rigid part [param wi]'s move at [param t] carries it with seat [param si], never out of it:
## through the whole move, as the plan has the part and the seat, it stays within [constant SEAT_NEAR]
## and [constant SEAT_TILT] of how it sat there as built. A cork carried with its jar rides it so
## whatever its keys say, and a cork drawn out of its jar is a move of its own.
func _with_seat(wi: int, si: int, t: float) -> bool:
	var own := _ch_of(wi)
	var e: Dictionary = {}
	for x: Variant in twin._chan.get(own, []):
		# ...the move under way - or the one just ended, which the hand still holds it by for HOLD_GAP ([method _held_at])
		if t >= float((x as Dictionary)["s0"]) and t < float((x as Dictionary)["s1"]) + HOLD_GAP:
			e = x
	if e.is_empty():
		return false
	var key := "%s|%s|%s|%d" % [own, str(e.get("t0")), str(e.get("s0")), si]
	if _with_seat_of.has(key):
		return bool(_with_seat_of[key])
	var sd: Dictionary = solids[si]
	# Compare the commands before automatic clearance: a jar's foot must clear obstacles its cork already stands above.
	# Those two corrected paths can be centimeters apart. Only an actual seat permits this shared motion; equal paths
	# on separate jars never create a connection. The seat constraint, rather than a second kinematic weld, carries it.
	if sd.has("body"):
		var carrier := int((rigid.bodies[int(sd["body"])] as Dictionary)["wi"])
		for move: Variant in twin._chan.get(_ch_of(carrier), []):
			if not is_equal_approx(float(move["s0"]), float(e["s0"])) or not is_equal_approx(float(move["s1"]), float(e["s1"])):
				continue
			var a: Dictionary = (e["track"] as Dictionary).duplicate()
			var b: Dictionary = (move["track"] as Dictionary).duplicate()
			for field: Variant in ["thing", "part", "_wi", "_ti", "_ch", "_hand", "_trip", "about"]:
				a.erase(field)
				b.erase(field)
			if a == b:
				_with_seat_of[key] = true
				return true
	var built := (sd["rest"] as Transform3D).affine_inverse() * _rest_of(wi)
	var with := true
	for k in 9:
		var T := lerpf(float(e["s0"]), float(e["s1"]) - 1e-4, float(k) / 8.0)
		var part: Transform3D = twin._eval_entry(e, T - float(e["t0"]), T)
		var rel := _planned_solid(si, T).affine_inverse() * part
		# ...seated where the move begins and ends, as its keys have it - and on the way never further off than two hands'
		# bows and sways could carry it
		var ends := k == 0 or k == 8
		if rel.origin.distance_to(built.origin) > (SEAT_NEAR if ends else SEAT_RIDE.x) \
				or Quaternion(rel.basis.orthonormalized()).angle_to(Quaternion(built.basis.orthonormalized())) \
					> (SEAT_TILT if ends else SEAT_RIDE.y):
			with = false
			break
	_with_seat_of[key] = with
	return with


## Solid [param si] where the plan has it at show time [param T] (the table's space): moved with the body it is a part of by
## that body's own moves, else where it was built.
func _planned_solid(si: int, T: float) -> Transform3D:
	var sd: Dictionary = solids[si]
	if sd.has("body"):
		var key := int((rigid.bodies[int(sd["body"])] as Dictionary)["wi"])
		var ch := _ch_of(key)
		if twin._chan.has(ch):
			return (twin.value(ch, T) as Transform3D) * _rest_of(key).affine_inverse() * (sd["rest"] as Transform3D)
	return sd["rest"]


## Whether rigid part [param wi], its node at [param now], is further than [param near] meters or [param turn] radians from how it
## sat on solid [param si] as built.
func _off_seat(si: int, wi: int, now: Transform3D, near: float, turn: float) -> bool:
	var sd: Dictionary = solids[si]
	var was := (sd["rest"] as Transform3D).affine_inverse() * _rest_of(wi)
	var is_now := (sd["xf"] as Transform3D).affine_inverse() * now
	return is_now.origin.distance_to(was.origin) > near \
		or Quaternion(is_now.basis.orthonormalized()).angle_to(Quaternion(was.basis.orthonormalized())) > turn


## Held up between its moves ([method Work._held_up]): where the hand holds rigid part [param wi]
## (body [param bi]) at [param t], between two of its moves, when the first left it where it would fall -
## where that move left it, swaying as the work sways it - or null, and the hand lets it go, gently
## ([method RigidParts.guide]): it rests where it is, held up from below ([method RigidParts.supported]),
## or stands in a vessel and leans there ([method _stands_in]), or no move takes it up again. Asked once
## a move, as it ends.
func _held_aloft(bi: int, wi: int, t: float, li := -1) -> Variant:
	if twin._group_of.has(wi):
		return null
	var own := _ch_of(wi)
	var last: Dictionary = {}
	var next: Dictionary = {}
	for e: Variant in twin._chan.get(own, []):
		var ed: Dictionary = e
		if float(ed["s1"]) <= t:
			last = ed
		elif float(ed["s0"]) > t:
			next = ed
			break
	# ...only across a hand's pause ([constant HOLD_MOST]): its next move begins that soon after this one
	# ends, or the hand lets it go now, gently - it is set down where it is, into the vessel under it or
	# onto what is under it, and the next move takes it up from there. A hand nobody sees holding a thing
	# still in the air is a thing floating; and how long that is was never the puppeteer's to know - a
	# live reading places an act only once its word is heard. So nothing here looks further ahead than a
	# pause.
	# ...and through its own act: between two tracks of one act, the hand is still at work with it (a cup
	# held under the water between its dip and its drawing up)
	# ...and while its next act is still to come, a pause at most (a live reading places an act only
	# then, where an export, its words all known, would hold it)
	if last.is_empty() or bool((last["track"] as Dictionary).get("down", false)):
		return null
	var key := str(last.get("t0")) + "|" + own + "|" + str(last.get("s0"))
	# ...only what would fall: what rests where it is - held up from below, its middle over what holds it
	# - is let go, and so is what stands in a vessel, to lean there as a ladle left in its pot leans on the
	# rim; touching is not resting (a ladle grazing a rim is let go as "touching" and falls)
	if not _held.has("aloft|" + key):
		_held["aloft|" + key] = _loose_would_fall(li) if li >= 0 else _would_fall(bi, key)
	var ended := float(last["s1"])
	var to_come := next.is_empty() and _to_come(own, last)
	if not bool(_held["aloft|" + key]):
		# ...but what stands in a vessel, taken up again in a moment, is not dropped for the moment: no hand lets go of what it is
		# about to stir with.
		if not bool(_held.get("stands|" + key, false)) or not _holds_across(last, next, to_come) \
			or (next.is_empty() and t - ended > HOLD_MOST):
			return null
	var back_at := INF
	if not _holds_across(last, next, to_come) or (next.is_empty() and t - ended > HOLD_MOST):
		# ...past a pause: let go, unless it would come down badly - then held for a move that soon, or while one is to come, or
		# put back
		if li >= 0 or not _lands_ill(key):
			return null
		if next.is_empty():
			if to_come and t - ended <= HOLD_ILL:
				pass
			else:
				back_at = ended + (HOLD_ILL if to_come else HOLD_MOST)
		elif float(next["s0"]) - ended > HOLD_ILL:
			back_at = ended + HOLD_MOST
		if t >= back_at + BACK_TIME:
			return null
	# ...where the move left it, as the bake had the move go ([method _held_pose])
	var s1 := ended - 1e-4
	var end: Transform3D = twin._eval_entry(_held[key], s1 - float(last["t0"]), s1) if _held.has(key) else last["end"]
	if t > back_at:
		return _put_back(own, last, key, end, (t - back_at) / BACK_TIME)
	var up := smoothstep(0.0, HOLD_IN, t - float(last["s1"])) \
		* (smoothstep(0.0, HOLD_IN, float(next["s0"]) - t) if not next.is_empty() else 1.0)
	var dr: Array = Hands.drift(t, int((last["track"] as Dictionary).get("_hand", 0)), up * Hands.HOLD_SWAY)
	return Transform3D((dr[1] as Basis) * end.basis, end.origin + (dr[0] as Vector3))


## Would what move [param key] left come down badly, let go where it is? - as its trial found ([method
## _would_fall], kept for the move), it tumbled: a mortar over a cauldron's rim tips off it; a ladle over
## its pot leans there, and a rod over the table lies down flat, and those are let go.
func _lands_ill(key: String) -> bool:
	return bool(_held.get("ill|" + key, false))


## Where a hand puts back what it cannot let go, [param u] of the way ([constant BACK_TIME]): from
## [param end], where move [param last] on channel [param own] left it, to where it last rested - where
## the move that took it up began (the bake's own place for it, [method _held_pose]), through any moves
## since that left it in the air.
func _put_back(own: String, last: Dictionary, key: String, end: Transform3D, u: float) -> Transform3D:
	if not _held.has("back|" + key):
		var list: Array = twin._chan.get(own, [])
		var took: Dictionary = last
		for k in range(list.size() - 1, -1, -1):
			var e: Dictionary = list[k]
			if float(e["s0"]) > float(last["s0"]):
				continue
			took = e
			if k == 0 or bool(((list[k - 1] as Dictionary)["track"] as Dictionary).get("down", false)):
				break
		var key0 := str(took.get("t0")) + "|" + own + "|" + str(took.get("s0"))
		_held["back|" + key] = ((_held[key0] as Dictionary)["from"] if _held.get(key0) is Dictionary
			else took["from"]) as Transform3D
	var rest: Transform3D = _held["back|" + key]
	var seed := int((last["track"] as Dictionary).get("_hand", 0))
	var lin := clampf(u, 0.0, 1.0)
	var r := Basis(Quaternion(end.basis.orthonormalized()).slerp(Quaternion(rest.basis.orthonormalized()), Hands.timing(lin)))
	return Transform3D(r, Hands.carried(end.origin, rest.origin, Vector3.ZERO, Vector3.ZERO, BACK_LIFT, lin, seed))


## Whether a hand holds what move [param last] left, until move [param next] on the same thing (empty:
## none placed yet - [param to_come], a later act moves it all the same, its word not yet heard): never
## what it set down; across a pause ([constant HOLD_MOST]) or within one act; and while one is to come,
## for a pause ([method _held_aloft]). What a plan's change turns here is baked again from the end of
## [param last] ([method replan]).
static func _holds_across(last: Dictionary, next: Dictionary, to_come: bool) -> bool:
	if bool((last["track"] as Dictionary).get("down", false)):
		return false
	if next.is_empty():
		return to_come
	return float(next["s0"]) - float(last["s1"]) <= HOLD_MOST or String(next.get("act", "")) == String(last.get("act", "")) \
		or is_equal_approx(float(next["t0"]), float(last["t0"]))


## Whether an act after the one that left channel [param own] with move [param last] moves it again and
## is not placed yet - a live reading places an act only once its word is heard.
func _to_come(own: String, last: Dictionary) -> bool:
	var placed := {}
	for r: Variant in twin.runs:
		placed[int((r as Dictionary)["i"])] = true
	for ai in range(int(last.get("i", -1)) + 1, twin.acts.size()):
		if placed.has(ai):
			continue
		for tr: Variant in (twin.acts[ai] as Dictionary)["tracks"]:
			if String((tr as Dictionary).get("_ch", "")) == own:
				return true
	return false


## Would it fall, let go? - loose thing [param li], a body of spheres: any of them further over what is
## under it than [constant FALL_LEAST] (the table's top, or a solid found going down from it), its lowest
## the least - the rigid trial's own measure ([method _would_fall]), found by looking down.
func _loose_would_fall(li: int) -> bool:
	var L: Dictionary = loose[li]
	if int(L["body"]) < 0:
		return false
	var least := INF
	for i in ((sim.bodies[int(L["body"])] as Dictionary)["ids"] as PackedInt32Array):
		if sim.alive[i] != 1:
			continue
		least = minf(least, _drop_under(sim.x[i], sim.r[i]))
	return least > FALL_LEAST and least < INF


## How far a sphere at [param p] of radius [param r] falls before it meets the table's top or a solid under it (meters), looked at
## down to [constant FALL_LEAST] and a step past it.
func _drop_under(p: Vector3, r: float) -> float:
	var to_top := p.y - r
	var step := 0.003
	var d := 0.0
	while d < minf(to_top, FALL_LEAST + step):
		var q := p - Vector3(0.0, d, 0.0)
		for sd: Variant in solids:
			if not bool((sd as Dictionary).get("on", true)) or not ((sd as Dictionary)["wbox"] as AABB).grow(r).has_point(q):
				continue
			if ((sd as Dictionary)["field"] as ShapeField).sample(((sd as Dictionary)["inv"] as Transform3D) * q).x < r:
				return d
		d += step
	return to_top


## Would it fall, let go? Rigid body [param bi] let go where it is now and tried alone for [constant
## LAND_TRIAL] seconds ([method RigidParts.trial]): it falls when its lowest point goes down more than
## [constant FALL_LEAST], or is still going down at the end, or it turns past [constant LAND_TILT] - off
## a hand holding it up in the air, off an edge, over a rim - and otherwise comes to rest about where it
## is: on what holds it up, sitting on a rim. What it found is kept for the move ([param key], [method
## _lands_ill]). What stands in a vessel ([method _stands_in]) is caught by it, and leans there. A hand
## lets go of all of that, gently, and holds only what would fall. One test for every shape (next/
## table_physics.md, "Primitives"), not a rule per shape such as held up from below with the middle over
## what holds it ([method RigidParts.supported]).
func _would_fall(bi: int, key: String) -> bool:
	# ...what stands in a vessel is caught by it, and leans there: a ladle left in its pot
	if _stands_in(bi):
		_held["stands|" + key] = true
		return false
	# ...tried long enough to see it: tipping over a rim begins slowly, so a short trial can judge a body at rest that is about to
	# fall
	var tr := rigid.trial(bi, LAND_TRIAL, 1.0 / float(FPS))
	_held["ill|" + key] = float(tr["turned"]) > LAND_TILT and float(tr["drop"]) > LAND_DROP and not _stands_in_at(bi, tr["pose"])
	return float(tr["drop"]) > FALL_LEAST or bool(tr["falling"])


## Whether rigid body [param bi] stands in a vessel: its lowest point inside another's inside, [constant
## STANDS_IN] or more under that vessel's rim - a ladle left in its pot, a pestle in its mortar, a
## stirring rod in a jar - so a hand that is done with it lets it lean there ([method _held_aloft]).
func _stands_in(bi: int) -> bool:
	return _stands_in_at(bi, rigid.motion(bi))


## ...posed [param d] (the rigid motion from where it was built).
func _stands_in_at(bi: int, d: Transform3D) -> bool:
	var b: Dictionary = rigid.bodies[bi]
	var low := Vector3.INF
	for q in (b["pts"] as PackedVector3Array):
		var p := d * q
		if p.y < low.y:
			low = p
	if low == Vector3.INF:
		return false
	var own: PackedInt32Array = b["solids"]
	for L: Variant in liquids:
		var si := int((L as Dictionary)["solid"])
		var sd: Dictionary = solids[si]
		if own.has(si) or not bool(sd.get("on", true)) or not (sd["wbox"] as AABB).has_point(low):
			continue
		var vs: Vessel = (L as Dictionary)["vessel"]
		if not vs.contains((sd["inv"] as Transform3D) * low):
			continue
		var rim := INF
		for r in vs.rim:
			rim = minf(rim, ((sd["xf"] as Transform3D) * r).y)
		if rim - low.y >= STANDS_IN:
			return true
	return false


## The twin told where each rigid body is now: its node's pose, which every part of it hangs from ([member Work.posed],
## a whole thing's [member Work.posed_things]).
func _posed_now() -> void:
	for bi in rigid.bodies.size():
		var wi := int((rigid.bodies[bi] as Dictionary)["wi"])
		if wi >= 0:
			twin.posed[wi] = rigid.motion(bi) * _rest_of(wi)
		else:
			twin.posed_things[-1 - wi] = rigid.motion(bi) * _rest_of(wi)


# --- what swings ------------------------------------------------------------------------------------------

## The hinges that hang free, and what hangs from them: a hinge on a level axis whose own weight hangs
## below its pivot - a balance's beam, a pendulum, a sign on its hook - swings by that weight and by what
## lies on it, and no act turns it. A part of it with no joint of its own whose middle hangs below the
## pivot hangs from its top, level, as a balance's pans hang from the beam's ends: its weight and what
## lies in it pull at where it hangs, wherever in it they lie. Empty, each rests as it was built.
func _find_swings() -> void:
	for wi in work.works.size():
		var wk: Dictionary = work.works[wi]
		if String(wk["kind"]) != "hinge" or work._runs_of.has("w%d:angle" % wi) or not work._rest.has("w%d:pose" % wi):
			continue
		var jt: Dictionary = (wk["w"] as Dictionary)["joint"]
		var rest: Transform3D = work._rest["w%d:pose" % wi]
		var axis := (rest.basis * (jt["axis"] as Vector3)).normalized()
		if absf(axis.y) > 0.5:
			continue
		var pivot := rest * (jt["pivot"] as Vector3)
		# its own: itself and every part of it with no joint, but those that hang
		var mine: Array = [wi]
		var hangs: Array = []
		for c in work.works.size():
			if int(work._parent_work.get(c, -1)) != wi or String((work.works[c] as Dictionary)["kind"]) != "":
				continue
			var cb := _box_of(_unjointed([c]))
			if cb.size == Vector3.ZERO:
				continue
			# ...from its top, never higher than the pivot: a pan's strands meet the beam's end at the beam's
			# own height (a strand's thickness above it would hang both pans over the pivot)
			if cb.get_center().y < pivot.y:
				hangs.append([c, Vector3(cb.get_center().x, minf(cb.end.y, pivot.y), cb.get_center().z)])
			else:
				mine.append(c)
		var own := {}
		var m := 0.0
		var c_sum := Vector3.ZERO
		var i0 := 0.0
		var away: Array = hangs.map(func(h: Array) -> int: return int(h[0]))
		for si in _solids_of(_unjointed(mine, away)):
			own[si] = true
			var ms := _mass_of(si)
			var arm := (ms["c"] as Vector3) - pivot
			m += float(ms["m"])
			c_sum += (ms["c"] as Vector3) * float(ms["m"])
			i0 += axis.dot((ms["i"] as Basis) * axis) + float(ms["m"]) * (arm - axis * arm.dot(axis)).length_squared()
		if m <= 0.0:
			continue
		var d := c_sum / m - pivot
		d -= axis * d.dot(axis)
		var drop := -d.y
		if drop < SWING_HANG or drop < sqrt(maxf(d.length_squared() - drop * drop, 0.0)):
			continue
		var inv := rest.affine_inverse()
		var under := {}
		var hung: Array = []
		for k in hangs.size():
			var c := int(hangs[k][0])
			var top: Vector3 = hangs[k][1]
			var mk := 0.0
			for si in _solids_of(_unjointed([c])):
				under[si] = k
				mk += float(_mass_of(si)["m"])
			hung.append({"wi": c, "at": inv * top, "m": mk})
			var crest: Transform3D = work._rest["w%d:pose" % c]
			work.hung[c] = {"from": wi, "at": crest.affine_inverse() * top, "axis": (crest.basis.inverse() * axis).normalized()}
		var rg: Variant = jt.get("range")
		var s := {"wi": wi, "pivot": jt["pivot"], "axis": (jt["axis"] as Vector3).normalized(), "c": inv * (c_sum / m), "m": m,
			"i0": i0,
			"hung": hung, "own": own, "under": under, "a": 0.0, "w": 0.0, "rest": false, "still": 0.0, "sig": 0, "moved": false,
			"range": Vector2(deg_to_rad((rg as Vector2).x), deg_to_rad((rg as Vector2).y)) if rg is Vector2 else Vector2(-PI, PI)
				* 0.95}
		# Trued as built: empty, it rests where it was built, as a balance's nut sets it level - whatever its
		# making leaves it leaning by
		var none := PackedFloat32Array()
		none.resize(hung.size())
		s["tare"] = -_swing_pull(s, twin._base_world(wi, 0.0), Vector3(0.0, -GRAVITY, 0.0), [[], none], 0.0).x
		s["rest"] = true
		_swing_at[wi] = _swing.size()
		_swing.append(s)
		work.swings[wi] = rad_to_deg(float(s["a"]))
		twin.swung[wi] = rad_to_deg(float(s["a"]))
		for a: Variant in work.acts:
			for tr: Variant in (a as Dictionary)["tracks"]:
				if String((tr as Dictionary).get("_ch", "")) == "w%d:angle" % wi:
					notes.append("%s: %s swings by its own weight and what is laid on it - no act turns it"
						% [String((a as Dictionary)["name"]), work._part_label(wi)])
	# ...and which of them moves each solid
	for sd: Variant in solids:
		var d: Dictionary = sd
		var on: Array = []
		var c := int(d["wi"])
		while c >= 0:
			if _swing_at.has(c):
				on.append(int(_swing_at[c]))
			if work.hung.has(c):
				on.append(int(_swing_at[int((work.hung[c] as Dictionary)["from"])]))
			c = int(work._parent_work.get(c, -1))
		d["swings"] = on


## [param list]'s works and every part of them with no joint of its own, all the way down - but [param away]'s.
func _unjointed(list: Array, away: Array = []) -> Array:
	var out: Array = list.duplicate()
	var k := 0
	while k < out.size():
		for c in work.works.size():
			if int(work._parent_work.get(c, -1)) == int(out[k]) and String((work.works[c] as Dictionary)["kind"]) == "" \
				and not out.has(c) \
					and not away.has(c):
				out.append(c)
		k += 1
	return out


## The solids of the works [param list].
func _solids_of(list: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for si in solids.size():
		if list.has(int((solids[si] as Dictionary)["wi"])):
			out.append(si)
	return out


## The box the solids of works [param list] fill as built (the table's space).
func _box_of(list: Array) -> AABB:
	var box := AABB()
	var first := true
	for si in _solids_of(list):
		var b: AABB = ((solids[si] as Dictionary)["rest"] as Transform3D) * ((solids[si] as Dictionary)["box"] as AABB)
		box = b if first else box.merge(b)
		first = false
	return box


## Solid [param si]'s mass as built: `{m}` kilograms, its middle `c` (the table's space), its inertia `i`
## about that middle (a Basis, the table's space, kilogram square meters) - its field sampled over its
## box, each cell inside a share of its material's density. Too thin for the cells, it is its box a third full.
func _mass_of(si: int) -> Dictionary:
	var sd: Dictionary = solids[si]
	if sd.get("mass") != null:
		return sd["mass"]
	var out := _mass_at(sd, sd["rest"])
	sd["mass"] = out
	return out


## Solid [param sd]'s mass ([method _mass_of]) posed [param xf] (the table's space), reckoned afresh.
func _mass_at(sd: Dictionary, xf: Transform3D) -> Dictionary:
	var f: ShapeField = sd["field"]
	var box: AABB = sd["box"]
	var mat: Variant = work.materials.get(String((sd["part"] as Dictionary).get("material", "")))
	var md: Dictionary = mat if mat is Dictionary else {}
	var rho := float(md.get("density",
		(Props.MATERIALS.get(String(md.get("kind", "painted")), Props.MATERIALS["painted"]) as Dictionary)["density"])) * 1000.0
	var cell := maxf(minf(box.size.x, minf(box.size.y, box.size.z)) / 3.0, 0.0008)
	var n := Vector3i(clampi(int(ceil(box.size.x / cell)), 2, MASS_CELLS), clampi(int(ceil(box.size.y / cell)), 2, MASS_CELLS),
		clampi(int(ceil(box.size.z / cell)), 2, MASS_CELLS))
	var step := box.size / Vector3(n)
	var pts := PackedVector3Array()
	for i in n.x:
		for j in n.y:
			for k in n.z:
				var q := box.position + step * Vector3(i + 0.5, j + 0.5, k + 0.5)
				if f.sample(q).x < 0.0:
					pts.append(xf * q)
	var dv := absf(xf.basis.determinant()) * step.x * step.y * step.z
	var out := {}
	if pts.is_empty():
		var size: Vector3 = box.size * xf.basis.get_scale()
		var m := rho * size.x * size.y * size.z / 3.0
		out = {"m": m, "c": xf * box.get_center(), "i": Basis.from_scale(Vector3(size.y * size.y + size.z * size.z,
			size.x * size.x + size.z * size.z, size.x * size.x + size.y * size.y) * (m / 12.0))}
	else:
		var c := Vector3.ZERO
		for p in pts:
			c += p
		c /= float(pts.size())
		var mi := rho * dv
		var ix := Vector3.ZERO
		var iy := Vector3.ZERO
		var iz := Vector3.ZERO
		for p in pts:
			var r := p - c
			var r2 := r.length_squared()
			ix += Vector3(r2 - r.x * r.x, -r.x * r.y, -r.x * r.z) * mi
			iy += Vector3(-r.y * r.x, r2 - r.y * r.y, -r.y * r.z) * mi
			iz += Vector3(-r.z * r.x, -r.z * r.y, r2 - r.z * r.z) * mi
		out = {"m": mi * float(pts.size()), "c": c, "i": Basis(ix, iy, iz)}
	return out


## What pulls swinging hinge [param s] at angle [param a] (radians): its frame where its thing has it, before its joint
## [param b]; the pull of weight there [param g] (gravity, less the frame's own acceleration as it is carried); what lies on
## it [param loads] ([method _loads_on]) - its torque about its axis and its inertia about it, `(torque, inertia)`.
func _swing_pull(s: Dictionary, b: Transform3D, g: Vector3, loads: Array, a: float) -> Vector2:
	var r := Basis(s["axis"] as Vector3, a)
	var p0: Vector3 = s["pivot"]
	var pv := b * p0
	var ax := (b.basis * (s["axis"] as Vector3)).normalized()
	var cw := b * (p0 + r * ((s["c"] as Vector3) - p0))
	var tq := ax.dot((cw - pv).cross(g * float(s["m"]))) + float(s.get("tare", 0.0)) * g.length() / GRAVITY
	var inertia := float(s["i0"])
	var hung: Array = s["hung"]
	var on_hung: PackedFloat32Array = loads[1]
	for k in hung.size():
		var arm := b * (p0 + r * (((hung[k] as Dictionary)["at"] as Vector3) - p0)) - pv
		var mk := float((hung[k] as Dictionary)["m"]) + on_hung[k]
		tq += ax.dot(arm.cross(g * mk))
		inertia += mk * (arm - ax * arm.dot(ax)).length_squared()
	for l: Variant in loads[0]:
		var arm: Vector3 = ((l as Array)[0] as Vector3) - pv
		tq += ax.dot(arm.cross(g * float((l as Array)[1])))
		inertia += float((l as Array)[1]) * (arm - ax * arm.dot(ax)).length_squared()
	return Vector2(tq, inertia)


## Swinging hinge [param s] on [param h] seconds, pulled [param pull] (`(torque, inertia)`): its speed, its pivot's drag, its
## angle and its stops. Returns how hard it is pulled to turn (radians a second squared) - none against a stop it is
## pressed onto and still at.
func _swing_on(s: Dictionary, pull: Vector2, h: float) -> float:
	var acc := pull.x / maxf(pull.y, 1e-9)
	var w := (float(s["w"]) + acc * h) * exp(-SWING_DAMP * h)
	var a := float(s["a"]) + w * h
	var rg: Vector2 = s["range"]
	if a <= rg.x:
		a = rg.x
		w = -w * SWING_BOUNCE if w < 0.0 else w
		if acc < 0.0 and absf(w) < SWING_STILL.x:
			acc = 0.0
	elif a >= rg.y:
		a = rg.y
		w = -w * SWING_BOUNCE if w > 0.0 else w
		if acc > 0.0 and absf(w) < SWING_STILL.x:
			acc = 0.0
	s["a"] = a
	s["w"] = w
	return acc


## Each swinging hinge a frame on, at show time [param t]: pulled by its weight, by what lies on it now
## and by its frame's own carrying - at rest, it stays so until what lies on it changes or it is carried.
func _swings_step(t: float, dt: float) -> void:
	for s: Variant in _swing:
		var sd: Dictionary = s
		var wi := int(sd["wi"])
		var b := twin._base_world(wi, t)
		var b1: Variant = sd.get("b1")
		var acc := Vector3.ZERO
		if b1 != null and sd.get("b2") != null:
			acc = ((b.origin - 2.0 * (b1 as Transform3D).origin + (sd["b2"] as Transform3D).origin)
				/ (dt * dt)).limit_length(30.0)
		var carried := b1 != null and not b.is_equal_approx(b1)
		sd["b2"] = b1 if b1 != null else b
		sd["b1"] = b
		var loads := _loads_on(sd)
		var sig := hash([roundi(_load_mass(loads[0]) * 1e4), Array(loads[1]).map(func(x: float) -> int: return roundi(x * 1e4))])
		sd["moved"] = false
		if bool(sd["rest"]) and not carried and sig == int(sd["sig"]):
			continue
		sd["rest"] = false
		sd["sig"] = sig
		var was := float(sd["a"])
		var g := Vector3(0.0, -GRAVITY, 0.0) - acc
		var turn := 0.0
		for k in SWING_STEPS:
			turn = _swing_on(sd, _swing_pull(sd, b, g, loads, float(sd["a"])), dt / float(SWING_STEPS))
		sd["moved"] = absf(float(sd["a"]) - was) > 1e-7
		if absf(float(sd["w"])) < SWING_STILL.x and absf(turn) < SWING_STILL.y and not carried:
			sd["still"] = float(sd["still"]) + dt
			if float(sd["still"]) >= SWING_REST:
				sd["rest"] = true
				sd["w"] = 0.0
		else:
			sd["still"] = 0.0
		twin.swung[wi] = rad_to_deg(float(sd["a"]))


## What lies on swinging hinge [param s] now: `[[[where, kilograms] on its own solids], [kilograms in
## each part hung from it]]` - a sleeper on what it sleeps on, one awake on what holds it up, a loose
## thing whole by any sphere of it, and a liquid in it.
func _loads_on(s: Dictionary) -> Array:
	var own: Array = []
	var hung := PackedFloat32Array()
	hung.resize((s["hung"] as Array).size())
	var on_own: Dictionary = s["own"]
	var on_hung: Dictionary = s["under"]
	var by_body := {}
	for i in sim.n:
		if sim.alive[i] == 0:
			continue
		var si := sim.host[i] if sim.asleep[i] == 1 else sim.touch[i]
		if si < 0 or (not on_own.has(si) and not on_hung.has(si)):
			continue
		if sim.body[i] >= 0:
			if not by_body.has(sim.body[i]):
				by_body[sim.body[i]] = si
			continue
		var m := 1.0 / maxf(sim.w[i], 1e-12)
		if on_hung.has(si):
			hung[int(on_hung[si])] += m
		else:
			own.append([sim.x[i], m])
	for bi: Variant in by_body:
		var si := int(by_body[bi])
		if on_hung.has(si):
			hung[int(on_hung[si])] += _body_mass(int(bi))
		else:
			own.append([(sim.bodies[int(bi)] as Dictionary)["c"], _body_mass(int(bi))])
	# ...a loose thing lying again on it ([method _rest_loose])
	for L: Variant in loose:
		var ld: Dictionary = L
		if int(ld["body"]) >= 0 or ld.get("rest") == null:
			continue
		var rh := int(ld.get("rest_host", -1))
		if not on_own.has(rh) and not on_hung.has(rh):
			continue
		if on_hung.has(rh):
			hung[int(on_hung[rh])] += float(ld.get("mass", 0.0))
		else:
			own.append([(((solids[rh] as Dictionary)["xf"] as Transform3D) * (ld["rest_hrel"] as Transform3D)).origin,
				float(ld.get("mass", 0.0))])
	# ...a part the work picks up, let go on it
	for b: Variant in rigid.bodies:
		var bd: Dictionary = b
		var si := int(bd["host"]) if bool(bd["asleep"]) else int(bd["touch"])
		if bd["held"] != null or si < 0 or (not on_own.has(si) and not on_hung.has(si)):
			continue
		if on_hung.has(si):
			hung[int(on_hung[si])] += float(bd["m"])
		else:
			own.append([bd["c"], float(bd["m"])])
	for li in liquids.size():
		var ls := int((liquids[li] as Dictionary)["solid"])
		if li >= _liq.size() or (not on_own.has(ls) and not on_hung.has(ls)):
			continue
		var m := float((_liq[li] as Dictionary)["v"]) * 1000.0
		if m <= 0.0:
			continue
		if on_hung.has(ls):
			hung[int(on_hung[ls])] += m
		else:
			own.append([((solids[ls] as Dictionary)["xf"] as Transform3D)
				* ((solids[ls] as Dictionary)["box"] as AABB).get_center(), m])
	return [own, hung]


static func _load_mass(own: Array) -> float:
	var m := 0.0
	for l: Variant in own:
		m += float((l as Array)[1])
	return m


## Whether any hinge is swinging.
func _swinging() -> bool:
	for s: Variant in _swing:
		if not bool((s as Dictionary)["rest"]):
			return true
	return false


## Swinging hinge [param wi]'s ANGLE at show time [param t] as baked (degrees), or null - not one, or nothing baked yet.
func swing_of(wi: int, t: float) -> Variant:
	var k := int(_swing_at.get(wi, -1))
	if k < 0:
		return null
	var f: Variant = frame_at(t)
	if f == null:
		return null
	var sw: PackedFloat32Array = (f as Dictionary).get("sw", PackedFloat32Array())
	return sw[k] if k < sw.size() else null


## Whether a sprinkle is letting grains fall at [param t].
func _sprinkling(t: float) -> bool:
	for s: Variant in _sprinkles:
		var sp := _sprinkle_span(s)
		if t >= sp.x and t <= sp.y:
			return true
	return false


func _sprinkle_span(s: Dictionary) -> Vector2:
	return _sprinkle_span_in(s, twin.runs)


## When sprinkle [param s] falls under the plan [param list] (its runs) - never, for one whose act is gone.
func _sprinkle_span_in(s: Dictionary, list: Array) -> Vector2:
	var ai := int(s["act"])
	if ai < 0:
		return Vector2(INF, INF)
	for r: Variant in list:
		if int((r as Dictionary)["i"]) == ai:
			var w := Work._window(s["track"])
			var t0 := float(r["t0"])
			var t1 := float(r["t1"])
			return Vector2(t0 + w.x * (t1 - t0), t0 + w.y * (t1 - t0))
	return Vector2(INF, INF)


## Sprinkled grains let fall from their point, as many by now as the stretch has let fall.
func _sprinkle_step(t: float, _dt: float) -> void:
	var mats: Dictionary = twin.materials
	for s: Variant in _sprinkles:
		var sd: Dictionary = s
		var sp := _sprinkle_span(sd)
		if t < sp.x or sp.x == INF:
			continue
		var tr: Dictionary = sd["track"]
		var n := int(tr.get("amount", 24))
		var due := mini(n, int(ceil(clampf((t - sp.x) / maxf(sp.y - sp.x, 1e-3), 0.0, 1.0) * float(n))))
		var done := int(sd.get("done", 0))
		if due <= done:
			continue
		var at := twin.place_of(tr.get("at", ""), twin.place_of(String(tr.get("thing", "")) + ".top", Vector3.ZERO, t), t)
		var rad := clampf(float(tr.get("grain", 0.3)) * 0.005, Particles.POWDER, Particles.SPHERE.y)
		var spread := float(tr.get("spread", 1.0)) * 0.01
		var mi := _matter_of(String(tr.get("material", "")), mats)
		var room := maxi(0, sim.room() - _loose_room())
		for k in range(done, due):
			if k - done >= room:
				break
			var j := Vector3(Hands.share(k, 1) - 0.5, 0.0, Hands.share(k, 2) - 0.5) * spread
			var i := sim.add(at + j, rad, mi, int(sd.get("owner", -1)), -2)
			if i >= 0 and int(sd.get("grains", -1)) >= 0:
				# a packed array is a value: grown, and put back
				var g: Dictionary = grains[int(sd["grains"])]
				var ids: PackedInt32Array = g["ids"]
				ids.append(i)
				g["ids"] = ids
		sd["done"] = due


## Grains a work brings ([member _reveals]): as its `grow` and `fill` rise - and once it is `shown` - its bed laid from the floor
## up ([method _laid]'s order), in what holds it as that stands now, never more than there is room for beside the loose things.
func _reveal_step(t: float) -> void:
	for rv: Variant in _reveals:
		var d: Dictionary = rv
		var spots: PackedVector3Array = d["spots"]
		var due := _reveal_due(d, t)
		var done := int(d["done"])
		if due <= done:
			continue
		var host := int(d["host"])
		var hxf: Transform3D = (solids[host] as Dictionary)["xf"] if host >= 0 else Transform3D.IDENTITY
		var g: Dictionary = grains[int(d["grains"])]
		var ids: PackedInt32Array = g["ids"]
		var room := maxi(0, sim.room() - _loose_room())
		var k := done
		while k < due and k - done < room:
			var i := sim.add(hxf * spots[k], float(g["radius"]), int(d["mi"]), int(d["grains"]), -2)
			if i >= 0:
				ids.append(i)
			k += 1
		# a packed array is a value: grown, and put back
		g["ids"] = ids
		d["done"] = k


## How many of reveal [param d]'s grains its work has brought by [param t]: its share of them as its `grow` and `fill` say, once
## `shown`.
func _reveal_due(d: Dictionary, t: float) -> int:
	var wi := int(d["wi"])
	var level := 1.0
	if wi >= 0:
		level = minf(clampf(float(twin.value("w%d:grow" % wi, t)), 0.0, 1.0),
			clampf(float(twin.value("w%d:fill" % wi, t)), 0.0, 1.0))
		if float(twin.value("w%d:shown" % wi, t)) <= 0.5:
			level = 0.0
	return mini((d["spots"] as PackedVector3Array).size(),
		int(floor(level * float((d["spots"] as PackedVector3Array).size()) + 1e-4)))


## Whether a work brings grains at [param t] ([method _reveal_step]): a frame stepped for them though nothing else moves.
func _revealing(t: float) -> bool:
	for rv: Variant in _reveals:
		if _reveal_due(rv, t) > int((rv as Dictionary)["done"]):
			return true
	return false


## What the step said: things entering a liquid ring it, all of a frame's together - and a heavy thing
## entering fast splashes it, one thing at a time: by its own mass and speed, never what the frame's
## grains add up to (a little at a time they would sum to dozens of splashes). A grain weighs what it is
## drawn as, not the sphere that stands for a clump of them: fine stuff rings a surface and throws
## nothing.
func _events(t: float) -> void:
	var by := {}
	var each := {}
	for e: Variant in sim.events:
		var ed: Dictionary = e
		if String(ed["kind"]) == "cut":
			_cut(ed)
			continue
		if String(ed["kind"]) == "break" and ed.has("at"):
			_lock.lock()
			breaks.append({"t": t, "at": ed["at"], "size": float(ed["size"])})
			_lock.unlock()
			continue
		if String(ed["kind"]) != "enter":
			continue
		var li := int(ed["liquid"])
		if not by.has(li):
			by[li] = {"at": Vector3.ZERO, "m": 0.0, "n": 0}
		var b: Dictionary = by[li]
		b["at"] = (b["at"] as Vector3) + (ed["at"] as Vector3)
		b["m"] = float(b["m"]) + float(ed["strength"])
		b["n"] = int(b["n"]) + 1
		var i := int(ed["i"])
		var bi := sim.body[i]
		var key := bi if bi >= 0 else -1 - i
		if not each.has(key):
			each[key] = {"li": li, "at": ed["at"], "m": _body_mass(bi) if bi >= 0 else _grain_mass(i), "v": 0.0, "n": 0}
		each[key]["v"] = maxf(float(each[key]["v"]), float(ed["strength"]) * sim.w[i])
		each[key]["n"] = int(each[key]["n"]) + 1
	# ...as it first goes in: a thing whose spheres were in already splashed as it entered
	for key: Variant in each.keys():
		if int(key) >= 0:
			var wet := 0
			for i: Variant in (sim.bodies[int(key)] as Dictionary)["ids"]:
				wet += 1 if sim.alive[i] == 1 and sim.wet[i] == int(each[key]["li"]) else 0
			if wet > int(each[key]["n"]):
				each.erase(key)
	for li: Variant in by:
		var b: Dictionary = by[li]
		var at: Vector3 = (b["at"] as Vector3) / float(int(b["n"]))
		var size := clampf(float(b["m"]) * RING_GAIN, RING.x, RING.y)
		ripples.append({"t": t, "liquid": int(li), "at": at, "size": size})
		_dent(int(li), at, size)
	for key: Variant in each:
		var d: Dictionary = each[key]
		var count := mini(int(float(d["m"]) / SPLASH_MASS), DROPS_EACH) if float(d["v"]) >= SPLASH_SPEED else 0
		if count >= 1:
			splashes.append({"t": t, "at": d["at"], "count": count, "up": float(d["v"]) * SPLASH_UP,
				"color": (_liq[int(d["li"])] as Dictionary)["color"], "k": ripples.size()})


## A blade's cut ([method Particles._cut_through]): its two sides, each a piece of the loose thing it was
## cut from, drawn as that thing's mesh kept behind every cut it has had ([MeshCut]) - each cut a plane in
## the thing's own space, so a piece cut again keeps its first cut too.
func _cut(e: Dictionary) -> void:
	var bi := int(e["body"])
	var was: Transform3D = e["was"]
	var li := -1
	var d := Transform3D.IDENTITY
	var planes: Array = []
	if _piece_at.has(bi):
		var old: Dictionary = pieces[int(_piece_at[bi])]
		li = int(old["li"])
		d = was * (old["D"] as Transform3D)
		planes = (old["planes"] as Array).duplicate()
	else:
		for k in loose.size():
			if int((loose[k] as Dictionary)["body"]) == bi:
				li = k
		if li < 0:
			return
		d = was * ((loose[li] as Dictionary)["n0"] as Transform3D)
	var local: Plane = d.affine_inverse() * (e["plane"] as Plane)
	for side: Variant in [[bi, local], [int(e["new"]), -local]]:
		var ps := planes.duplicate()
		ps.append(side[1])
		var key := hash([li, ps.map(func(p: Plane) -> Array: return [p.normal.snapped(Vector3.ONE * 1e-4), snappedf(p.d, 1e-5)])])
		_piece_at[int(side[0])] = pieces.size()
		pieces.append({"li": li, "body": int(side[0]), "D": d, "planes": ps, "key": key})


## Loose thing [param bi]'s mass (kilograms): its spheres' still whole.
func _body_mass(bi: int) -> float:
	var m := 0.0
	for i: Variant in (sim.bodies[bi] as Dictionary)["ids"]:
		if sim.alive[i] == 1:
			m += 1.0 / maxf(sim.w[i], 1e-12)
	return m


## Grain [param i]'s mass (kilograms) as large as its part draws a grain - the sphere it is may stand for a clump.
func _grain_mass(i: int) -> float:
	var r := sim.r[i]
	var o := sim.owner[i]
	if o >= 0 and o < grains.size() and (grains[o] as Dictionary).get("part") is Dictionary:
		r = minf(r, float(((grains[o] as Dictionary)["part"] as Dictionary).get("grain", 0.3)) * 0.005)
	return sim.rho[i] * 1000.0 * 4.0 / 3.0 * PI * r * r * r


## The frame as it stands: every particle, each loose thing's pose and wholeness, each liquid.
func _record(_t: float) -> Dictionary:
	var bp := PackedVector3Array()
	var bi := PackedByteArray()
	var bo := PackedVector3Array()
	bo.resize(_bo_n)
	for L: Variant in loose:
		var lb := int((L as Dictionary)["body"])
		# one yet to be a body lies as it was built ([method pose_of]: none)
		var rested: Variant = (L as Dictionary).get("rest")
		var rh := int((L as Dictionary).get("rest_host", -1))
		if rested != null and rh >= 0 and rh < solids.size():
			rested = ((solids[rh] as Dictionary)["xf"] as Transform3D) * ((L as Dictionary)["rest_hrel"] as Transform3D)
		var pose: Transform3D = sim.body_pose(lb) * ((L as Dictionary)["n0"] as Transform3D) if lb >= 0 \
			else (rested if rested != null else (L as Dictionary)["built"])
		# ...one dissolving, whole, drawn shrunk about its middle to what is left of it ([method Particles._melted])
		if lb >= 0 and (sim.bodies[lb] as Dictionary).has("share") and bool((sim.bodies[lb] as Dictionary)["intact"]):
			var mid: Vector3 = (sim.bodies[lb] as Dictionary)["c"]
			var k := pow(float((sim.bodies[lb] as Dictionary)["share"]), 1.0 / 3.0)
			pose = Transform3D(Basis.from_scale(Vector3(k, k, k)), mid - mid * k) * pose
		bp.append_array([pose.basis.x, pose.basis.y, pose.basis.z, pose.origin])
		bi.append((RESTED if rested != null else LYING) if lb < 0
			else (1 if bool((sim.bodies[lb] as Dictionary)["intact"]) else 0))
		# ...and a sheet's bend
		if bool((L as Dictionary)["soft"]):
			var at := int((L as Dictionary)["bo_at"])
			var off: Variant = _bent_built(L, sim.bodies[lb]) if lb >= 0 and (sim.bodies[lb] as Dictionary).has("links") \
				else (L as Dictionary)["rest_off"]
			if off != null:
				for k in mini((off as PackedVector3Array).size(), ((L as Dictionary)["spheres"] as PackedVector3Array).size()):
					bo[at + k] = (off as PackedVector3Array)[k]
	var liq := PackedFloat32Array()
	var sunk := PackedByteArray()
	var waves: Array = []
	var dips := PackedVector2Array()
	var last_surf: Variant = (frames[_k - 1] as Dictionary).get("surf") if _k > 0 and _k - 1 < frames.size() else null
	var last_waves: Array = (last_surf as Surfaces).waves if last_surf is Surfaces else []
	for li in _liq.size():
		var S: Dictionary = _liq[li]
		var st: Dictionary = S["w"]
		# its surface as bytes - none at rest, and the last frame's own where it has not moved since
		var wb: Variant = (liquids[li]["waves"] as SurfaceWaves).bytes(st) if bool(st["on"]) else null
		if wb != null and li < last_waves.size() and last_waves[li] != null and last_waves[li] == wb:
			wb = last_waves[li]
		waves.append(wb)
		dips.append(Vector2(_dip(li), float(S.get("r2", 0.0))))
		var n: Vector3 = S.get("n", Vector3.UP)
		var c: Vector3 = S.get("c", Vector3.ZERO)
		var col: Color = S["color"]
		var h: Vector4 = S["hit"]
		liq.append_array([float(S["v"]), n.x, n.y, n.z, c.x, c.y, c.z, float(S["angle"]), float(S.get("q", 0.0)), col.r, col.g,
			col.b,
			h.x, h.y, h.z, h.w])
		sunk.append(1 if bool(S.get("sunk", false)) and float(S["v"]) > 1e-10 else 0)
	# Everything the picture draws is in the frame, made here, never read from the bake as it goes on: the
	# streams in the air, the rings on each surface, the drops of each splash
	# ...each array a copy of its own: one held in a Dictionary is the solver's own array, so a shared one
	# would be every frame's latest - or, where the solver moved nothing this frame, the last frame's own copies
	var last: Dictionary = frames[_k - 1] if _k > 0 and _k - 1 < frames.size() else {}
	var same := not sim.moved and not last.is_empty() and sprinkled_none(_t)
	# ...and what did not change since the last frame is the last frame's, whatever moved: a size, whether it is, what made
	# it and the body it is in change only as things break, dissolve or come to be
	var sw := PackedFloat32Array()
	for s: Variant in _swing:
		sw.append(rad_to_deg(float((s as Dictionary)["a"])))
	# ...only the bodies woken so far, in the order they woke ([member _woke]): a dormant one is where it
	# was built, and of a table's hundred and fifty bodies a frame of a stir moves a few
	for rb in rigid.bodies.size():
		if _rank_of[rb] < 0 and not bool((rigid.bodies[rb] as Dictionary).get("dormant", false)):
			_rank_of[rb] = _woke.size()
			_woke.append(rb)
	var rp := PackedVector3Array()
	# ...and how far each held one is from where its hand has it, and what it last met: one held back ([method report])
	var rd := PackedFloat32Array()
	var rt := PackedInt32Array()
	for rb in _woke:
		var b: Dictionary = rigid.bodies[rb]
		var pose := rigid.motion(rb) * _rest_of(int(b["wi"]))
		rp.append_array([pose.basis.x, pose.basis.y, pose.basis.z, pose.origin])
		rd.append(RigidParts._span(b, rigid.motion(rb), b["held"]) if b["held"] != null else 0.0)
		rt.append(int(b.get("by", -1)))
	# ...and which they are, the frame's own copy (the frame before's while no body woke): read from the
	# app's thread, a body's place is never looked up in what the bake keeps on changing - a plan taken up
	# puts back the bodies woken since its checkpoint. A copy: a packed array held in a Dictionary is the
	# same array, so a frame holding [member _woke] itself would see it grown and cut as the bake went on
	# (physics_check `_frame_names_bodies`)
	return {"sw": sw, "bo": _kept(last, "bo", bo), "rp": _kept(last, "rp", rp), "rd": _kept(last, "rd", rd),
		"rt": _kept(last, "rt", rt), "rpn": _woke.size(),
		"wk": _kept(last, "wk", _woke),
		"x": last["x"] if same else sim.x.duplicate(), "r": _kept(last, "r", sim.r), "alive": _kept(last, "alive", sim.alive),
		"owner": _kept(last, "owner", sim.owner), "body": _kept(last, "body", sim.body), "bp": bp, "bi": bi, "liq": liq,
		"streams": _streams_at(_t), "drops": _drops_at(_t), "cut": _cuts_now(),
		"surf": Surfaces.of(liq, _rings_at(_t), waves, dips, sunk)}


## The last frame's [param key] if [param now] is the same, else a copy of [param now].
static func _kept(last: Dictionary, key: String, now: Variant) -> Variant:
	if last.has(key) and last[key] == now:
		return last[key]
	return Callable.create(now, &"duplicate").call()


## Every piece a blade has cut, where it is now: `[[key, loose thing, its planes, its pose (the table's
## space)]]` - and, its key -1 past the last, which bodies are pieces (a PackedByteArray by body), whose
## spheres are never drawn as lumps.
func _cuts_now() -> Array:
	var out: Array = []
	var cut := PackedByteArray()
	cut.resize(sim.bodies.size())
	for bi in sim.bodies.size():
		if bool((sim.bodies[bi] as Dictionary).get("cut", false)) and _piece_at.has(bi):
			var pc: Dictionary = pieces[int(_piece_at[bi])]
			out.append([int(pc["key"]), int(pc["li"]), pc["planes"], sim.body_pose(bi) * (pc["D"] as Transform3D)])
			cut[bi] = 1
	out.append([-1, cut])
	return out


## Whether no sprinkle let a grain fall at [param t] (a grain made then is in the solver, not yet in any frame).
func sprinkled_none(t: float) -> bool:
	return not _sprinkling(t)


## The streams in the air at [param t]: each run of parcels left one frame after another `{pts, rad,
## color}` - the youngest first, from the lip down.
func _streams_at(t: float) -> Array:
	var runs: Array = []
	var cur: Array = []
	var last_t := -INF
	var last_from := -1
	for pi in range(_recent(t), parcels.size()):
		var pd: Dictionary = parcels[pi]
		if float(pd["t0"]) > t or float(pd["t1"]) <= t:
			continue
		if not cur.is_empty() and (int(pd["from"]) != last_from or float(pd["t0"]) - last_t > 1.6 / float(FPS)):
			runs.append(cur)
			cur = []
		cur.append(pd)
		last_t = float(pd["t0"])
		last_from = int(pd["from"])
	if not cur.is_empty():
		runs.append(cur)
	var out: Array = []
	for run: Variant in runs:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in range((run as Array).size() - 1, -1, -1):
			var pd: Dictionary = run[k]
			var tau := t - float(pd["t0"])
			pts.append(_parcel_at(pd, tau))
			var sp := ((pd["v"] as Vector3) + Vector3.DOWN * GRAVITY * tau).length()
			rad.append(clampf(sqrt(float(pd["vol"]) * float(FPS) / (PI * maxf(sp, 0.05))), STREAM_R.x, STREAM_R.y))
		if pts.size() >= 2:
			out.append({"pts": pts, "rad": rad, "color": (run[0] as Dictionary)["color"]})
	return out


## The rings on each liquid at [param t]: `[[{at, t, size}...] a liquid]`, the latest first, at most 12 each.
func _rings_at(t: float) -> Array:
	var out: Array = []
	for li in liquids.size():
		out.append([])
	for k in range(ripples.size() - 1, -1, -1):
		var rd: Dictionary = ripples[k]
		if float(rd["t"]) > t:
			continue
		if t - float(rd["t"]) > 1.6:
			break
		var list: Array = out[int(rd["liquid"])]
		if list.size() < 12:
			list.append(rd)
	return out


## The splashes' drops in the air at [param t]: each splash a few drops thrown up and out, falling back - `[[place, size,
## color]...]`.
func _drops_at(t: float) -> Array:
	var out: Array = []
	for k in range(splashes.size() - 1, -1, -1):
		var sp: Dictionary = splashes[k]
		var tau := t - float(sp["t"])
		if tau < 0.0:
			continue
		if tau > DROP_LIFE:
			break
		for j in int(sp["count"]):
			if out.size() >= DROPS:
				return out
			var a := TAU * Hands.share(int(sp["k"]) * 31 + j, 3)
			var up := lerpf(0.7, 1.0, Hands.share(int(sp["k"]) * 31 + j, 4)) * float(sp["up"])
			var vel := Vector3(cos(a) * up * 0.35, up, sin(a) * up * 0.35)
			var p := (sp["at"] as Vector3) + vel * tau + Vector3.DOWN * (0.5 * GRAVITY * tau * tau)
			if p.y < (sp["at"] as Vector3).y - 0.002:
				continue
			out.append([p, lerpf(0.0012, 0.0028, Hands.share(int(sp["k"]) * 31 + j, 5)), sp["color"]])
	return out


# --- the picture ------------------------------------------------------------------------------------------

## The physics at show time [param t]: the bake asked to keep ahead (or, where a picture waits for it,
## run to [param t]), and its frame drawn - grains and pieces, the liquids' surfaces, the streams, the splashes.
func tick(t: float) -> void:
	# ...the copies drawn so the GPU had what the picture's own nodes need ([method _drawn_nodes]), let go once drawn
	if not _warm.is_empty():
		_warm_ticks += 1
		if _warm_ticks > WARM_TICKS:
			for n: Variant in _warm:
				if is_instance_valid(n):
					(n as Node).queue_free()
			_warm = []
	if _sync:
		bake_until(t)
	else:
		_lock.lock()
		_want = t + reach
		var behind := _t_of(_k) <= _want
		var at := _t_of(frames.size())
		_lock.unlock()
		if behind:
			_sem.post()
		# Outrun: the show past the last frame baked draws that frame (a loose thing the work has moved
		# since is where the work has it, [method _outran]) - said once a stretch
		if (t > at + OUTRUN) != _outrun:
			_outrun = not _outrun
			print("ghost: what is in things %s (the show at %.1f s, baked to %.1f s)"
				% ["is behind the show" if _outrun else "caught up", t, at])
	var f: Variant = frame_at(t)
	if f == null:
		return
	var fd: Dictionary = f
	# the same frame as last drawn (a quiet stretch keeps one): nothing of it to draw again - by identity, never by value
	var c := Time.get_ticks_usec() if profiling_drawn else 0
	if not is_same(fd, _drawn):
		_draw_particles(fd)
		c = _drawn_spent("drawn: particles", c)
		_draw_streams(fd)
		_draw_drops(fd)
		_draw_pieces(fd)
		c = _drawn_spent("drawn: streams, drops, pieces", c)
		_drawn = fd


## Liquid surfaces in their vessels' current drawn poses: called after the work poses the parts.
## A seek changes those poses at once, so a previous frame's mesh transform cannot place the surface.
func draw_liquids(t: float) -> void:
	var f: Variant = frame_at(t)
	if f == null:
		return
	var c := Time.get_ticks_usec() if profiling_drawn else 0
	_draw_liquids(f, t)
	_drawn_spent("drawn: liquids", c)


## The picture's cost by section ([member drawn_profile]), while [member profiling_drawn].
func _drawn_spent(section: String, since: int) -> int:
	if not profiling_drawn:
		return 0
	var now := Time.get_ticks_usec()
	drawn_profile[section] = int(drawn_profile.get(section, 0)) + now - since
	return now


## The baked frame at [param t], or null when none is yet.
func frame_at(t: float) -> Variant:
	_lock.lock()
	var out: Variant = null
	if not frames.is_empty():
		out = frames[clampi(_k_of(t), 0, frames.size() - 1)]
	_lock.unlock()
	return out


## The pieces broken off from [param t0] to [param t1] (show seconds), as the bake has them: `[{t, at, size}]`.
func breaks_in(t0: float, t1: float) -> Array:
	var out: Array = []
	_lock.lock()
	for b: Variant in breaks:
		if float((b as Dictionary)["t"]) >= t0 and float((b as Dictionary)["t"]) < t1:
			out.append(b)
	_lock.unlock()
	return out


## How far the bake has gone (show seconds): the last frame there is.
func baked_to() -> float:
	_lock.lock()
	var n := frames.size()
	_lock.unlock()
	return _t_of(n - 1)


## Where loose work [param wi]'s node is at [param t] (the table's space) - or a part the work picks up, a rigid body - or
## null.
func pose_of(wi: int, t: float) -> Variant:
	if _rigid_of.has(wi):
		var fr: Variant = frame_at(t)
		if fr == null:
			return null
		var k := _frame_rank(fr as Dictionary, int(_rigid_of[wi]))
		# ...one not woken by then is where it was built
		if k < 0:
			return _rest_of(wi)
		var rp: PackedVector3Array = (fr as Dictionary).get("rp", PackedVector3Array())
		if k * 4 + 3 >= rp.size():
			return null
		return Transform3D(Basis(rp[k * 4], rp[k * 4 + 1], rp[k * 4 + 2]), rp[k * 4 + 3])
	if not _loose_of.has(wi):
		return null
	var f: Variant = frame_at(t)
	if f == null:
		return null
	var li := int(_loose_of[wi])
	var bp: PackedVector3Array = (f as Dictionary)["bp"]
	if li * 4 + 3 >= bp.size() or ((f as Dictionary)["bi"] as PackedByteArray)[li] == LYING:
		return null
	# (one lying again where it came to rest, RESTED, is there)
	return Transform3D(Basis(bp[li * 4], bp[li * 4 + 1], bp[li * 4 + 2]), bp[li * 4 + 3])


## Loose work [param wi]'s pose as it was built (the table's space).
func loose_built(wi: int) -> Transform3D:
	return (loose[int(_loose_of[wi])] as Dictionary)["built"]


## Whether loose work [param wi] is a sheet that bends ([method Particles.make_soft]).
func bends(wi: int) -> bool:
	return _loose_of.has(wi) and bool((loose[int(_loose_of[wi])] as Dictionary)["soft"])


## Sheet [param wi]'s points as it was built (the table's space), what its bend is told by ([SheetBend]). Made once, as the bake
## is begun.
func sheet_points(wi: int) -> PackedVector3Array:
	return (loose[int(_loose_of[wi])] as Dictionary)["spheres"]


## How sheet [param wi] is bent at [param t]: each of its points off where it would be in its own shape (from as it was built,
## meters) - null where no frame says. The frame's alone: any thread may ask.
func bend_of(wi: int, t: float) -> Variant:
	var f: Variant = frame_at(t)
	if f == null:
		return null
	var L: Dictionary = loose[int(_loose_of[wi])]
	var at := int(L["bo_at"])
	return ((f as Dictionary)["bo"] as PackedVector3Array).slice(at, at + (L["spheres"] as PackedVector3Array).size())


## Body [param bi]'s place among frame [param fr]'s bodies (its `wk`, the bodies woken by then), or -1: dormant then, where it
## was built. The frame's alone - any thread may ask.
func _frame_rank(fr: Dictionary, bi: int) -> int:
	var k := (fr.get("wk", PackedInt32Array()) as PackedInt32Array).find(bi)
	return k if k >= 0 and k < int(fr.get("rpn", 0)) else -1


## How far body [param bi] was from where its hand had it in frame [param fr] (meters; 0 not held), and what held it back then (a
## solid, or -1 for nothing) - a frame keeps only the bodies woken by then ([method _record]).
func held_off(fr: Dictionary, bi: int) -> float:
	var k := _frame_rank(fr, bi)
	var rd: PackedFloat32Array = fr.get("rd", PackedFloat32Array())
	return rd[k] if k >= 0 and k < rd.size() else 0.0


func held_by(fr: Dictionary, bi: int) -> int:
	var k := _frame_rank(fr, bi)
	var rt: PackedInt32Array = fr.get("rt", PackedInt32Array())
	return rt[k] if k >= 0 and k < rt.size() else -1


## Whether a live show at [param t] waits for the bake: its thread is less than [constant WAIT_UNDER]
## ahead, until it is [constant WAIT_AHEAD] ahead again. Drawn behind its bake, a thing an act moves
## would be where its act sends it, through whatever was there, and the rest would stand where the bake
## had last got to and slide on as it caught up. Never on the caller's thread (a render, a preview, a
## gate), which bakes to the moment it asks.
func behind(t: float) -> bool:
	if _sync:
		return false
	var ahead := baked_to() - t
	_behind = ahead < (WAIT_AHEAD if _behind else WAIT_UNDER)
	return _behind


## The show held for the bake ([method behind]), ready as far as it has gone ([method baked_to]), and baking on while it is
## paused as far as the format asks, [constant HORIZON] at least ([member reach]).
func work_behind(t: float) -> bool:
	return behind(t)


func work_ready_to(_t: float) -> Variant:
	return baked_to()


func work_reach(seconds: float) -> void:
	reach = maxf(seconds, HORIZON)


## Where whole thing [param ti]'s node is at [param t] (the table's space), a rigid body - or null: no act moves it.
func thing_pose_of(ti: int, t: float) -> Variant:
	return pose_of(-1 - ti, t) if _rigid_of.has(-1 - ti) else null


## Whether loose work [param wi] is still whole at [param t] (broken, it is drawn as its pieces).
func whole(wi: int, t: float) -> bool:
	if not _loose_of.has(wi):
		return true
	var f: Variant = frame_at(t)
	if f == null:
		return true
	var bi: PackedByteArray = (f as Dictionary)["bi"]
	var li := int(_loose_of[wi])
	return li >= bi.size() or bi[li] != 0


## Whether work [param wi] is a liquid the physics keeps, and how full it is at [param t] (cubic meters), or -1.
func liquid_volume(wi: int, t: float) -> float:
	# ...the liquid each work is, found once (asked of every part every frame a live show draws)
	if _liquid_of_work.is_empty() and not liquids.is_empty():
		for li in liquids.size():
			var w := int((liquids[li] as Dictionary)["wi"])
			if w >= 0 and not _liquid_of_work.has(w):
				_liquid_of_work[w] = li
		_liquid_of_work[-2] = -1
	var li := int(_liquid_of_work.get(wi, -1))
	if li < 0 or ((liquids[li] as Dictionary)["nodes"] as Array).is_empty():
		return -1.0
	var f: Variant = frame_at(t)
	if f == null:
		return float((liquids[li] as Dictionary)["v0"])
	return float(((f as Dictionary)["liq"] as PackedFloat32Array)[li * 16])


func _draw_particles(f: Dictionary) -> void:
	var x: PackedVector3Array = f["x"]
	var r: PackedFloat32Array = f["r"]
	var alive: PackedByteArray = f["alive"]
	var owner: PackedInt32Array = f["owner"]
	var bi: PackedByteArray = f["bi"]
	var body: PackedInt32Array = f["body"]
	# a piece a blade cut is drawn as its own mesh ([method _draw_pieces]), never as lumps
	var cut: PackedByteArray = ((f.get("cut", []) as Array).back() as Array)[1] if not (f.get("cut", []) as Array).is_empty() \
		else PackedByteArray()
	# ...only what moved, while nothing was born, died, broke or was cut since the frame last drawn: every
	# instance in its place, so a particle where it was is where it is drawn (next/table_work.md)
	var same: bool = not _drawn_parts.is_empty() and alive == _drawn_parts[0] and owner == _drawn_parts[1] and bi \
		== _drawn_parts[2] \
		and cut == _drawn_parts[3] and body == _drawn_parts[4]
	var last_x: PackedVector3Array = _drawn_parts[5] if same else PackedVector3Array()
	var last_r: PackedFloat32Array = _drawn_parts[6] if same else PackedFloat32Array()
	if _turn_of.size() < x.size():
		var from := _turn_of.size()
		_turn_of.resize(x.size())
		for i in range(from, x.size()):
			_turn_of[i] = Basis.from_euler(Vector3(Hands.share(i, 7), Hands.share(i, 8), Hands.share(i, 9)) * TAU)
	var counts := {}
	for i in x.size():
		if alive[i] == 0:
			continue
		var o := owner[i]
		var mm: MultiMesh = null
		if o >= 1000:
			var li := o - 1000
			if li < bi.size() and bi[li] == 1:
				continue
			if i < body.size() and body[i] >= 0 and body[i] < cut.size() and cut[body[i]] == 1:
				continue
			mm = _drawn_mm.get(o)
		elif o >= 0:
			mm = _drawn_mm.get(o)
		if mm == null:
			continue
		var k := int(counts.get(o, 0))
		if k >= mm.instance_count:
			continue
		counts[o] = k + 1
		if same and x[i] == last_x[i] and r[i] == last_r[i]:
			continue
		var s := r[i] * LUMP * 100.0 * 0.5
		mm.set_instance_transform(k, Transform3D((_turn_of[i] as Basis).scaled(Vector3(s, s, s)), x[i]))
	_drawn_parts = [alive, owner, bi, cut, body, x, r]
	for o: Variant in _drawn_mm:
		(_drawn_mm[o] as MultiMesh).visible_instance_count = int(counts.get(o, 0))


func _draw_liquids(f: Dictionary, t: float) -> void:
	var sf: Surfaces = f["surf"]
	var liq := sf.liq
	for li in liquids.size():
		if li * 16 + 15 >= liq.size():
			continue
		var lv := _liquid_view(li)
		var v := liq[li * 16]
		var nodes := lv.nodes
		if nodes.is_empty():
			if v <= 1e-9:
				continue
			_make_inside_node(li)
		var n_w := Vector3(liq[li * 16 + 1], liq[li * 16 + 2], liq[li * 16 + 3])
		var c_w := Vector3(liq[li * 16 + 4], liq[li * 16 + 5], liq[li * 16 + 6])
		var col := Color(liq[li * 16 + 9], liq[li * 16 + 10], liq[li * 16 + 11])
		var hit := Vector4(liq[li * 16 + 12], liq[li * 16 + 13], liq[li * 16 + 14], liq[li * 16 + 15])
		var has_rings := li < sf.ring_at.size()
		var ring_at: PackedVector3Array = sf.ring_at[li] if has_rings else PackedVector3Array()
		var ring_t: PackedFloat64Array = sf.ring_t[li] if has_rings else PackedFloat64Array()
		var ring_size: PackedFloat64Array = sf.ring_size[li] if has_rings else PackedFloat64Array()
		var sunk := sf.sunk
		for k in nodes.size():
			var mesh: MeshInstance3D = nodes[k]
			mesh.visible = v > 1e-9 and not (li < sunk.size() and sunk[li] == 1)
			if not mesh.visible:
				continue
			var mw := work._world_of(mesh)
			var inv := mw.affine_inverse()
			var mat := mesh.material_override as ShaderMaterial
			if mat == null:
				continue
			mat.set_shader_parameter("surface_at", inv * c_w)
			mat.set_shader_parameter("surface_up", (mw.basis.transposed() * n_w).normalized())
			mat.set_shader_parameter("swirl", liq[li * 16 + 7])
			mat.set_shader_parameter("show_time", t)
			var ra := PackedVector4Array()
			var rs := PackedFloat32Array()
			for r in ring_at.size():
				var p := inv * ring_at[r]
				ra.append(Vector4(p.x, p.y, p.z, ring_t[r]))
				rs.append(ring_size[r])
			while ra.size() < 12:
				ra.append(Vector4(0.0, 0.0, 0.0, -100.0))
				rs.append(0.0)
			mat.set_shader_parameter("ring_at", ra)
			mat.set_shader_parameter("ring_size", rs)
			mat.set_shader_parameter("ring_count", ring_at.size())
			var hp := inv * Vector3(hit.x, hit.y, hit.z)
			mat.set_shader_parameter("stream_at", Vector4(hp.x, hp.y, hp.z, hit.w))
			if not lv.made:
				mat.set_shader_parameter("color", col)
			# Its shape: its ripples' heights, and its curve as it turns
			var tex: Variant = _wave_texture(li, sf.waves[li] if li < sf.waves.size() else null)
			mat.set_shader_parameter("wave_on", tex != null)
			if tex != null:
				var W := lv.waves
				mat.set_shader_parameter("wave_heights", tex)
				mat.set_shader_parameter("wave_o", W.o)
				mat.set_shader_parameter("wave_span", W.cell * float(W.n))
				mat.set_shader_parameter("wave_quantum", SurfaceWaves.QUANTUM)
			var dp := sf.dips
			mat.set_shader_parameter("dip", dp[li].x if li < dp.size() else 0.0)
			mat.set_shader_parameter("dip_r2", dp[li].y if li < dp.size() else 0.0)
			# Its bubbles ([Boil]), each where it breaks, as the work's sound hears it: (x, z) from the surface's middle in the
			# mesh's space, its radius and how far it is from rising to breaking (past 1, its ring running out)
			var bubbles := PackedVector4Array()
			var wi := lv.wi
			# ...by the work's channels, this thread's own: the twin's are the bake's, handed a new plan a
			# sentence ([method _take_plan]) - read from here as it took one, the old plan would be freed under the read
			if wi >= 0 and (work._chan.has(lv.boil_ch) or float(work._rest.get(lv.boil_ch, 0.0)) > 0.0):
				var W2 := lv.waves
				var half := float(W2.n) * W2.cell * 0.5
				var sc := mw.basis.get_scale().x
				for bb: Variant in Boil.showing(wi, t, lv.boil_at, half * 2.0, BUBBLES_DRAWN):
					var at2: Vector2 = (bb as Dictionary)["at"]
					var wpos := c_w + (mw.basis.x.normalized() * at2.x + mw.basis.z.normalized() * at2.y) * half
					var mp := inv * wpos - inv * c_w
					bubbles.append(Vector4(mp.x, mp.z, float((bb as Dictionary)["r"]) / maxf(sc, 1e-3),
						float((bb as Dictionary)["phase"])))
			var nb := bubbles.size()
			while bubbles.size() < BUBBLES_DRAWN:
				bubbles.append(Vector4.ZERO)
			mat.set_shader_parameter("bubble", bubbles)
			mat.set_shader_parameter("bubble_count", nb)


## Liquid [param li] as a frame draws it, made again when the liquid is another.
func _liquid_view(li: int) -> LiquidView:
	var L: Dictionary = liquids[li]
	var lv: LiquidView = _liq_views[li] if li < _liq_views.size() else null
	if lv == null or not is_same(lv.L, L):
		lv = LiquidView.new()
		lv.L = L
		lv.nodes = L["nodes"]
		lv.made = bool(L["made"])
		lv.waves = L["waves"]
		lv.wi = int(L["wi"])
		var ch := "w%d:boil" % lv.wi
		lv.boil_ch = ch
		# (...holding the work weakly: a view kept here never holds the work, which holds this)
		var held: WeakRef = weakref(work)
		lv.boil_at = func(T: float) -> float: return float((held.get_ref() as Work).value(ch, T))
		if _liq_views.size() <= li:
			_liq_views.resize(li + 1)
		_liq_views[li] = lv
	return lv


## Liquid [param li]'s ripples [param bytes] (a frame's, [method SurfaceWaves.bytes]) as a texture its shader reads - made
## once, written again only as a frame brings other heights - or null, at rest.
func _wave_texture(li: int, bytes: Variant) -> Variant:
	if bytes == null:
		return null
	var was: Array = _wave_tex.get(li, [])
	if not was.is_empty() and is_same(was[1], bytes):
		return was[0]
	var W: SurfaceWaves = (liquids[li] as Dictionary)["waves"]
	var img := Image.create_from_data(W.n, W.n, false, Image.FORMAT_R8, bytes)
	var tex: ImageTexture = was[0] if not was.is_empty() else null
	if tex != null:
		tex.update(img)
	else:
		tex = ImageTexture.create_from_image(img)
	_wave_tex[li] = [tex, bytes]
	return tex


## A liquid's material [param mat] turned to the liquid's shader: seen through when it is as clear as
## [constant CLEAR_LIQUID], drawn under the glass round it (its glass and it are both seen through, and
## the nearer of the two is not always the one drawn last).
static func _liquid_shader(mat: ShaderMaterial) -> void:
	var clarity: Variant = mat.get_shader_parameter("clarity")
	var clear := clarity != null and float(clarity) >= CLEAR_LIQUID
	mat.shader = _LIQUID_CLEAR if clear else _LIQUID
	mat.render_priority = -1 if clear else 0


## The inside of empty vessel [param li], made as a liquid is first poured or dipped into it.
func _make_inside_node(li: int) -> void:
	var L: Dictionary = liquids[li]
	var holder: Node3D = L["holder"]
	var mesh := MeshInstance3D.new()
	holder.add_child(mesh)
	mesh.transform = L["xform"]
	# ...placed by the work's copy of its solid ([member Work._solids_ref]): this is the app's thread,
	# and the bake's own solid takes keys as what it meets is found
	var sd: Dictionary = work._solids_ref[int(L["solid"])] if int(L["solid"]) < work._solids_ref.size() \
		else solids[int(L["solid"])]
	mesh.mesh = _inside_mesh(L["vessel"], mesh, sd)
	var mat := Props.material(Props.sanitize_material({"kind": "liquid", "color": "#" + (L["color"] as Color).to_html(false)},
		"#5060a0"), {}, 10.0, 5.0, li)
	_liquid_shader(mat)
	_cavity_uniforms(mat, L["vessel"], mesh, sd)
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(L["nodes"] as Array).append(mesh)
	(L["mats"] as Array).append(mat)


## The streams of frame [param f], each a tube through its parcels.
func _draw_streams(f: Dictionary) -> void:
	var runs: Array = f.get("streams", [])
	while _streams.size() < runs.size():
		_streams.append(_new_stream())
	for si in _streams.size():
		var mi: MeshInstance3D = _streams[si]
		var mesh: ImmediateMesh = mi.mesh
		mesh.clear_surfaces()
		mi.visible = si < runs.size()
		if not mi.visible:
			continue
		var run: Dictionary = runs[si]
		var c: Color = run["color"]
		(mi.material_override as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, 0.6)
		_tube(mesh, run["pts"], run["rad"])


## A stream's node: a tube drawn afresh each frame it falls ([method _tube]), in a glassy material of its own.
func _new_stream() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic_specular = 0.9
	mat.rim_enabled = true
	mat.rim = 0.4
	mat.rim_tint = 0.6
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	_root.add_child(mi)
	return mi


## The picture's own nodes, made as the table is ([method build]) - never the first time something
## drips: a stream's tube and a splash's drops are drawn in materials of their own, and made when the
## ladle first comes out of the brew, the GPU would build their shaders then and freeze the picture for
## seconds. So they are made here, and a copy of each in the same material is drawn at nothing's size
## where the camera looks for the table's first [constant WARM_TICKS] frames, then freed: what the GPU
## needs for them is built as the table stands, while it is still being shown.
func _drawn_nodes() -> void:
	if _root == null:
		return
	if _drops == null:
		_make_drops()
	if _streams.is_empty():
		_streams.append(_new_stream())
	var spot: Variant = work.spot("work")
	var at: Vector3 = spot if spot is Vector3 and (spot as Vector3).is_finite() else Vector3.ZERO
	var tiny := Vector3.ONE * 1e-5
	var stream := MeshInstance3D.new()
	stream.mesh = ImmediateMesh.new()
	stream.material_override = (_streams[0] as MeshInstance3D).material_override
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tube(stream.mesh as ImmediateMesh, PackedVector3Array([at, at - Vector3(0.0, 1e-5, 0.0)]), PackedFloat32Array([1e-5, 1e-5]))
	_root.add_child(stream)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = 1
	mm.mesh = _drops.multimesh.mesh
	mm.set_instance_transform(0, Transform3D(Basis.from_scale(tiny), at))
	mm.set_instance_color(0, Color.BLACK)
	var drops := MultiMeshInstance3D.new()
	drops.multimesh = mm
	drops.material_override = _drops.material_override
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(drops)
	_warm = [stream, drops]
	_warm_ticks = 0


static func _tube(mesh: ImmediateMesh, pts: PackedVector3Array, rad: PackedFloat32Array) -> void:
	var sides := 8
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in pts.size():
		var along := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if along.length() < 0.5:
			along = Vector3.DOWN
		var side := along.cross(Vector3.FORWARD if absf(along.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var other := along.cross(side)
		var ring: Array = []
		for j in sides:
			var a := TAU * float(j) / float(sides)
			var nn := side * cos(a) + other * sin(a)
			ring.append([pts[i] + nn * rad[i], nn])
		rings.append(ring)
	for i in rings.size() - 1:
		for j in sides:
			var j1 := (j + 1) % sides
			for vtx: Variant in [rings[i][j], rings[i + 1][j], rings[i + 1][j1], rings[i][j], rings[i + 1][j1], rings[i][j1]]:
				mesh.surface_set_normal(vtx[1])
				mesh.surface_add_vertex(vtx[0])
	mesh.surface_end()


## The pieces a blade cut in frame [param f]: each where it is, made the first time it is seen ([method _piece_node]).
func _draw_pieces(f: Dictionary) -> void:
	var seen := {}
	for c: Variant in f.get("cut", []):
		var key := int((c as Array)[0])
		if key == -1:
			continue
		if not _piece_nodes.has(key):
			_piece_nodes[key] = _piece_node(int(c[1]), c[2])
		var node: Node3D = _piece_nodes[key]
		if node == null:
			continue
		node.transform = c[3]
		node.visible = true
		seen[key] = true
	for key: Variant in _piece_nodes:
		if not seen.has(key) and _piece_nodes[key] != null:
			(_piece_nodes[key] as Node3D).visible = false


## A PIECE of loose thing [param li], kept behind [param planes] (its own space): its meshes cut, each cut faced
## ([MeshCut]) - its words too, if it was written on.
func _piece_node(li: int, planes: Array) -> Node3D:
	var wn: Node3D = (work.works[_loose_wi[li]] as Dictionary)["node"]
	var holder := Node3D.new()
	holder.name = "piece"
	_root.add_child(holder)
	for m in wn.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := mi.transform
		var p := mi.get_parent()
		while p != null and p != wn and p is Node3D:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var skin: Material = mi.material_override
		var mats: Array = []
		for s in mi.mesh.get_surface_count():
			mats.append(skin if skin != null else mi.mesh.surface_get_material(s))
		var cut := MeshCut.cut(mi.mesh, xf, planes, mats, MeshCut.inside_of(mats[0] if not mats.is_empty() else null))
		if cut == null:
			continue
		var out := MeshInstance3D.new()
		out.mesh = cut
		out.layers = mi.layers
		out.cast_shadow = mi.cast_shadow
		holder.add_child(out)
	return holder


## The splashes' drops of frame [param f].
func _draw_drops(f: Dictionary) -> void:
	if _drops == null:
		_make_drops()
	var mm: MultiMesh = _drops.multimesh
	var drops: Array = f.get("drops", [])
	for k in drops.size():
		var d: Array = drops[k]
		var size := float(d[1])
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3(size, size, size)), d[0]))
		mm.set_instance_color(k, d[2])
	mm.visible_instance_count = drops.size()


## The splashes' drops: [constant DROPS] spheres, each its own color, none shown.
func _make_drops() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = DROPS
	mm.visible_instance_count = 0
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	mm.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.08
	mat.metallic_specular = 0.9
	_drops = MultiMeshInstance3D.new()
	_drops.multimesh = mm
	_drops.material_override = mat
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_drops)


# --- telling the puppeteer --------------------------------------------------------------------------------

## What is in thing [param ti] as it stands, in words for the puppeteer: its liquids (how much, of how much), its grains,
## its loose things.
func contents_of(ti: int) -> PackedStringArray:
	var out := PackedStringArray()
	for li in liquids.size():
		var L: Dictionary = liquids[li]
		if int(L["thing"]) != ti:
			continue
		if bool(L["made"]):
			out.append("its %s: a liquid, %.0f ml in an inside of %.0f ml - it pours over the rim when tipped far enough"
				% [String(L["name"]),
				float(L["v0"]) * 1e6, float(L["full_v"]) * 1e6])
	for g: Variant in grains:
		if int((g as Dictionary)["thing"]) == ti:
			out.append("its %s: grains (%d), loose in %s - they spill when it is tipped" % [String((g as Dictionary)["name"]),
				((g as Dictionary)["ids"] as PackedInt32Array).size(), "its inside" if int((g as Dictionary)["solid"]) >= 0
					else "a heap"])
	var names := PackedStringArray()
	for l: Variant in loose:
		if int((l as Dictionary)["thing"]) == ti:
			names.append(String((l as Dictionary)["name"]))
	if not names.is_empty():
		out.append("loose (they slide, tumble and fall when what holds them tips, and a pestle breaks them): %s"
			% ", ".join(names))
	return out


## What the physics did between [param t0] and [param t1] (an act's run, baked through): what poured
## from what and where it went, what grains and loose things left what and where they are now, what
## sank, floated, dissolved and broke - and, for a vessel tipped that poured nothing, how far it would
## have to go.
func report(t0: float, t1: float, pours: Array = []) -> PackedStringArray:
	bake_until(t1 + REPORT_AFTER)
	var out := PackedStringArray()
	var f0: Variant = frame_at(t0)
	var f1: Variant = frame_at(t1 + REPORT_AFTER)
	if f0 == null or f1 == null:
		return out
	# What was meant, against what happened: each pour the act makes, judged by where what left its vessel went
	for pr: Variant in pours:
		var said := _pour_said(pr as Dictionary, t0, t1, f0, f1)
		if not said.is_empty():
			out.append(said)
	# Liquids: what left, and where it went
	for li in liquids.size():
		var L: Dictionary = liquids[li]
		var left := 0.0
		var went := {}
		for p: Variant in parcels:
			var pd: Dictionary = p
			if int(pd["from"]) != li or float(pd["t0"]) < t0 or float(pd["t0"]) > t1:
				continue
			left += float(pd["vol"])
			went[int(pd["into"])] = float(went.get(int(pd["into"]), 0.0)) + float(pd["vol"])
		var name := _liquid_label(li)
		if left > 1e-8:
			var bits := PackedStringArray()
			for into: Variant in went:
				if int(into) >= 0:
					bits.append("%.1f ml into %s" % [float(went[into]) * 1e6, _liquid_label(int(into))])
				elif int(into) == -1:
					bits.append("%.1f ml SPILLED (it missed: bring the lip over what catches it)" % (float(went[into]) * 1e6))
				else:
					bits.append("%.1f ml still falling" % (float(went[into]) * 1e6))
			out.append("- %s: %.1f ml poured out over its rim - %s." % [name, left * 1e6, ", ".join(bits)])
		else:
			var tip := _most_tip(li, t0, t1)
			if tip > deg_to_rad(25.0) and float(((f0 as Dictionary)["liq"] as PackedFloat32Array)[li * 16]) > 1e-8:
				var need := _tip_needed(li, float(((f0 as Dictionary)["liq"] as PackedFloat32Array)[li * 16]))
				var sealed := false
				for pj: Variant in L["plugs"]:
					sealed = true
				out.append("- %s: tipped %.0f degrees, and NOTHING POURED - %s." % [name, rad_to_deg(tip),
					"it is stoppered" if sealed and need < 180.0
						else ("it reaches its rim only past %.0f degrees" % rad_to_deg(need) if need < PI
						else "it never reaches its rim")])
		var gain := float(((f1 as Dictionary)["liq"] as PackedFloat32Array)[li * 16]) \
			- float(((f0 as Dictionary)["liq"] as PackedFloat32Array)[li * 16])
		if gain > 2e-7 and left <= 1e-8:
			out.append("- %s: %.1f ml more in it by the end." % [name, gain * 1e6])
	# GRAINS: where they went
	for gi in grains.size():
		var g: Dictionary = grains[gi]
		var moved := 0
		var into := {}
		var gone := 0
		var x0: PackedVector3Array = (f0 as Dictionary)["x"]
		var x1: PackedVector3Array = (f1 as Dictionary)["x"]
		var a0: PackedByteArray = (f0 as Dictionary)["alive"]
		var a1: PackedByteArray = (f1 as Dictionary)["alive"]
		for i: Variant in g["ids"]:
			if i >= x1.size():
				continue
			if i < a0.size() and a0[i] == 1 and a1[i] == 0:
				gone += 1
				continue
			if a1[i] == 0 or i >= x0.size():
				continue
			if x0[i].distance_to(x1[i]) > 0.01:
				moved += 1
				var w := _where(x1[i])
				into[w] = int(into.get(w, 0)) + 1
		if moved + gone > 0:
			var bits := PackedStringArray()
			for w: Variant in into:
				bits.append("%d %s" % [int(into[w]), w])
			if gone > 0:
				bits.append("%d dissolved" % gone)
			out.append("- the %s (%d grains): %d moved - %s."
				% [String(g["name"]), (g["ids"] as PackedInt32Array).size(), moved + gone, ", ".join(bits)])
	# Loose things: where each is now, and whether it broke
	for li in loose.size():
		var L: Dictionary = loose[li]
		var bp0: PackedVector3Array = (f0 as Dictionary)["bp"]
		var bp1: PackedVector3Array = (f1 as Dictionary)["bp"]
		# ...where its middle is, never its node's origin: a heap's copy has it where the heap was built,
		# centimeters off and swung wherever the thing turns
		var mid: Vector3 = (((work.works[int(L["wi"])] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB).get_center()
		var p0 := Transform3D(Basis(bp0[li * 4], bp0[li * 4 + 1], bp0[li * 4 + 2]), bp0[li * 4 + 3]) * mid
		var p1 := Transform3D(Basis(bp1[li * 4], bp1[li * 4 + 1], bp1[li * 4 + 2]), bp1[li * 4 + 3]) * mid
		var broke := ((f1 as Dictionary)["bi"] as PackedByteArray)[li] == 0 \
			and ((f0 as Dictionary)["bi"] as PackedByteArray)[li] != 0
		var pieces := 0
		var fine := 0
		var owner1: PackedInt32Array = (f1 as Dictionary)["owner"]
		var r1: PackedFloat32Array = (f1 as Dictionary)["r"]
		var al1: PackedByteArray = (f1 as Dictionary)["alive"]
		for i in owner1.size():
			if owner1[i] == 1000 + li and al1[i] == 1:
				pieces += 1
				if r1[i] < Particles.POWDER * 1.5:
					fine += 1
		# ...or cut, by a blade: the pieces it is in now, and where they lie
		var cut0 := 0
		var cut1 := 0
		var lie := {}
		for c: Variant in (f0 as Dictionary).get("cut", []):
			if int((c as Array)[0]) != -1 and int(c[1]) == li:
				cut0 += 1
		for c: Variant in (f1 as Dictionary).get("cut", []):
			if int((c as Array)[0]) != -1 and int(c[1]) == li:
				cut1 += 1
				var w := _where((c[3] as Transform3D).origin)
				lie[w] = int(lie.get(w, 0)) + 1
		if cut1 > cut0:
			var bits := PackedStringArray()
			for w: Variant in lie:
				bits.append("%d %s" % [int(lie[w]), w])
			out.append("- %s: CUT into %d pieces - %s." % [String(L["name"]), cut1, ", ".join(bits)])
			continue
		# ...broken, where its pieces are: the body it was is left where it broke
		if ((f1 as Dictionary)["bi"] as PackedByteArray)[li] == 0:
			var x0: PackedVector3Array = (f0 as Dictionary)["x"]
			var x1: PackedVector3Array = (f1 as Dictionary)["x"]
			var owner0: PackedInt32Array = (f0 as Dictionary)["owner"]
			var moved_n := 0
			var lie_p := {}
			for i in owner1.size():
				if owner1[i] != 1000 + li or al1[i] != 1:
					continue
				var w := _where(x1[i])
				lie_p[w] = int(lie_p.get(w, 0)) + 1
				if i >= x0.size() or owner0[i] != owner1[i] or x0[i].distance_to(x1[i]) > 0.01:
					moved_n += 1
			if broke or moved_n > 0:
				var bits := PackedStringArray()
				for w: Variant in lie_p:
					bits.append("%d %s" % [int(lie_p[w]), w])
				out.append("- %s: %s into %d pieces, %d of them ground to powder - %s."
					% [String(L["name"]), "BROKEN" if broke else "broken",
					pieces, fine, ", ".join(bits)])
			continue
		if p0.distance_to(p1) > 0.01:
			out.append("- %s: now %s." % [String(L["name"]), _where(p1)])
	# Parts a hand let go: where each came to rest, against where its act left it
	for bi in rigid.bodies.size():
		var b: Dictionary = rigid.bodies[bi]
		var wi := int(b["wi"])
		var ch := _ch_of(wi)
		var end := -INF
		for e: Variant in twin._chan.get(ch, []):
			var s1 := float((e as Dictionary)["s1"])
			if s1 >= t0 and s1 <= t1 + 0.05:
				end = maxf(end, s1)
		# ...never one a hand still holds up until its next move ([method _held_aloft]): it was not let go
		if end == -INF or _held_at(wi, t1 + REPORT_AFTER) or _held_aloft(bi, wi, t1 + REPORT_AFTER) != null:
			continue
		var now: Variant = pose_of(wi, t1 + REPORT_AFTER)
		if now == null:
			continue
		var mid: Vector3 = (work._rest[ch] as Transform3D).affine_inverse() * (b["c0"] as Vector3)
		var meant: Transform3D = twin.value(ch, end - 1e-4)
		var off := (meant * mid).distance_to((now as Transform3D) * mid)
		# ...against what holds it: one that rides what it rests in went where that went (a cork put back in its jar's neck, the
		# jar then carried home with it)
		var hs := int(b["host"])
		if hs >= 0 and hs < solids.size():
			var h_end := _solid_at(solids[hs], end)
			var h_now := _solid_at(solids[hs], t1 + REPORT_AFTER)
			off = minf(off,
				(h_end.affine_inverse() * meant * mid).distance_to(h_now.affine_inverse() * (now as Transform3D) * mid))
		if off > LET_GO_OFF:
			# ...left standing in a vessel, it leans there: the hand let it go on purpose ([method _held_aloft]), and nothing is
			# to fix
			var in_vessel := _inside_of((now as Transform3D) * mid, _vessel_of.get(int((b["solids"] as PackedInt32Array)[0]), -1)
				if not (b["solids"] as PackedInt32Array).is_empty() else -1)
			if in_vessel >= 0:
				out.append("- %s: left standing in %s, it leans there as the hand let it go, %.1f cm from where the act left it."
					% [
					_body_label(bi), _liquid_label(in_vessel), off * 100.0])
				continue
			out.append("- %s: let go, it came to rest %.1f cm from where the act left it - now %s. Set it `down` where it can rest, turned the way it stands there." % [
				_body_label(bi), off * 100.0, _body_where(bi, now as Transform3D)])
	# What a hand could not take where its act sends it: nothing an act moves goes through anything
	# ([method _make_rigid]), so a move that would is held back by what is in its way - said, with what
	# stopped it, as far short as it came the most
	# ...each frame read once, every body's lag in it
	var fps := float(FPS)
	var nb := rigid.bodies.size()
	var most := PackedFloat32Array()
	most.resize(nb)
	var most_at := PackedFloat32Array()
	most_at.resize(nb)
	var most_by := PackedInt32Array()
	most_by.resize(nb)
	most_by.fill(-1)
	var last_fr: Variant = null
	for k in range(int(floor(t0 * fps)), int(ceil(t1 * fps)) + 1):
		var fr: Variant = frame_at(float(k) / fps)
		if fr == null or is_same(fr, last_fr):
			continue
		last_fr = fr
		var rd: PackedFloat32Array = (fr as Dictionary).get("rd", PackedFloat32Array())
		var rt: PackedInt32Array = (fr as Dictionary).get("rt", PackedInt32Array())
		var wk: PackedInt32Array = (fr as Dictionary).get("wk", PackedInt32Array())
		for j in mini(int((fr as Dictionary).get("rpn", 0)), mini(rd.size(), wk.size())):
			var bi := wk[j]
			# ...only where something held it: a body that met nothing that frame is behind its hand only as
			# a hand's own pace leaves it
			if rd[j] > most[bi] and j < rt.size() and rt[j] != -1:
				most[bi] = rd[j]
				most_at[bi] = float(k) / fps
				most_by[bi] = rt[j]
	for bi in nb:
		if most[bi] > HELD_BACK:
			out.append("- %s: HELD BACK by %s - it stopped %.1f cm short of where the act takes it, %.1f s in. Nothing an act moves passes through anything: lift it over what is in its way, or bring it round." % [
				_body_label(bi), _solid_label(most_by[bi]), most[bi] * 100.0, most_at[bi] - t0])
	if not out.is_empty():
		out.insert(0, "WHAT THE PHYSICS DID (liquids pour where they stand above a rim, loose things fall and tumble, a pestle pressed into them crushes them):")
	return out


## A pour judged ([method report]): [param pr] `{label: what poured, from: PackedInt32Array (the solids
## of what poured), into: the name it was poured into}` over [param t0]-[param t1] (frames [param f0],
## [param f1]) - everything that left the insides of what poured (its liquid's parcels, its grains, its
## broken or loose pieces) counted IN what it was meant for, or MISSED it, by the part each went into.
## "" when nothing left it.
func _pour_said(pr: Dictionary, t0: float, t1: float, f0: Variant, f1: Variant) -> String:
	var from: PackedInt32Array = pr.get("from", PackedInt32Array())
	var targets := _targets_of(String(pr.get("into", "")))
	if from.is_empty():
		return ""
	var hit := 0.0
	var missed := {}           # where -> how much
	var unit := ""
	# ...Its liquid: each parcel that left it, by where it went
	var ml_hit := 0.0
	var ml_missed := {}
	for p: Variant in parcels:
		var pd: Dictionary = p
		if float(pd["t0"]) < t0 or float(pd["t0"]) > t1 or int(pd["from"]) < 0 \
			or not from.has(int((liquids[int(pd["from"])] as Dictionary)["solid"])):
			continue
		var into := int(pd["into"])
		if targets.has(into):
			ml_hit += float(pd["vol"])
		else:
			var w := ("into " + _liquid_label(into)) if into >= 0 else ("spilled" if into == -1 else "still falling")
			ml_missed[w] = float(ml_missed.get(w, 0.0)) + float(pd["vol"])
	# ...what is loose in it or on it (grains, pieces, loose things): each that lay in its inside or on it
	# as the act began - within its box and a few centimeters over it (a stone taller than a shallow dish
	# stands out of its inside) - and is out of it now, by where it is
	var x0: PackedVector3Array = (f0 as Dictionary)["x"]
	var x1: PackedVector3Array = (f1 as Dictionary)["x"]
	var a0: PackedByteArray = (f0 as Dictionary)["alive"]
	var a1: PackedByteArray = (f1 as Dictionary)["alive"]
	var on0 := _mover_box(from, t0)
	var on1 := _mover_box(from, t1 + REPORT_AFTER)
	var n_hit := 0
	var n_missed := {}
	for i in mini(x0.size(), x1.size()):
		if i >= a0.size() or i >= a1.size() or a0[i] != 1:
			continue
		var was := _inside_liquid(x0[i])
		if not ((was >= 0 and from.has(int((liquids[was] as Dictionary)["solid"]))) or on0.has_point(x0[i])):
			continue
		if a1[i] != 1:
			n_hit += 1 if targets.has(was) else 0
			continue
		var now := _inside_liquid(x1[i])
		if (now >= 0 and from.has(int((liquids[now] as Dictionary)["solid"]))) or on1.has_point(x1[i]):
			continue
		if targets.has(now):
			n_hit += 1
		else:
			var w := _where(x1[i])
			n_missed[w] = int(n_missed.get(w, 0)) + 1
	var bits := PackedStringArray()
	var any_missed := not ml_missed.is_empty() or not n_missed.is_empty()
	if ml_hit + _sum(ml_missed) > 1e-8:
		var mb := PackedStringArray()
		for w: Variant in ml_missed:
			mb.append("%.1f ml %s" % [float(ml_missed[w]) * 1e6, w])
		bits.append("%.1f ml went in%s" % [ml_hit * 1e6, (", " + ", ".join(mb)) if not mb.is_empty() else ""])
	var n_out := n_hit
	for w: Variant in n_missed:
		n_out += int(n_missed[w])
	if n_out > 0:
		var nb := PackedStringArray()
		for w: Variant in n_missed:
			nb.append("%d %s" % [int(n_missed[w]), w])
		bits.append("%d of the %d pieces that left it went in%s"
			% [n_hit, n_out, (", " + ", ".join(nb)) if not nb.is_empty() else ""])
	if bits.is_empty():
		return "- POUR of %s into \"%s\": NOTHING LEFT IT - tip it further (`tip`), or give it longer." \
			% [String(pr.get("label", "it")), String(pr.get("into", ""))]
	if targets.is_empty():
		return "- POUR of %s into \"%s\" (nothing of that name holds anything): %s." \
			% [String(pr.get("label", "it")), String(pr.get("into", "")), "; ".join(bits)]
	return "- POUR of %s into \"%s\": %s%s." \
		% [String(pr.get("label", "it")), String(pr.get("into", "")), "MISSED - " if any_missed else "", "; ".join(bits)]


## The box solids [param from] fill at [param t] as baked, and [constant ON_IT] over it: what lies in it or on it ([method
## _pour_said]).
func _mover_box(from: PackedInt32Array, t: float) -> AABB:
	var box := AABB()
	var any := false
	for si in from:
		var sd: Dictionary = solids[si]
		var b := _solid_at(sd, t) * (sd["box"] as AABB)
		box = b if not any else box.merge(b)
		any = true
	if not any:
		return AABB()
	box = box.grow(0.003)
	box.size.y += ON_IT
	return box


static func _sum(d: Dictionary) -> float:
	var t := 0.0
	for k: Variant in d:
		t += float(d[k])
	return t


## The solids of what a track moves: thing [param ti] whole, or part [param wi] and what goes where it goes (a stopper in its
## jar).
func solids_of_mover(ti: int, wi: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for si in solids.size():
		var sd: Dictionary = solids[si]
		if (ti >= 0 and int(sd["thing"]) == ti) or (wi >= 0 and work._within(int(sd["wi"]), wi) == 1):
			out.append(si)
	return out


## The insides a pour into [param into] is meant for: the liquids (each an inside, filled or not) named so
## - a liquid's own name ("brew"), the part that holds it ("vial 1", "cauldron"), its thing (every inside
## of it that holds a liquid, else every inside), or "thing/part".
func _targets_of(into: String) -> Array:
	var name := into.strip_edges().to_lower()
	var part := name.get_slice("/", 1) if name.contains("/") else name
	var out: Array = []
	var of_thing: Array = []
	for li in liquids.size():
		var L: Dictionary = liquids[li]
		var sd: Dictionary = solids[int(L["solid"])]
		var thing := String((work.things[int(L["thing"])] as Dictionary)["name"]).to_lower()
		var holder := work._part_label(int(sd["wi"])).to_lower() if int(sd["wi"]) >= 0 else ""
		var holder_name := String((work.works[int(sd["wi"])] as Dictionary)["name"]).to_lower() if int(sd["wi"]) >= 0 else ""
		if String(L["name"]).to_lower() == part or (not holder.is_empty() and (holder == part or holder_name == part)):
			out.append(li)
		elif thing == name or (name.contains("/") and thing == name.get_slice("/", 0)):
			of_thing.append(li)
	if out.is_empty() and not of_thing.is_empty():
		# ...a thing named whole: the insides that hold a liquid as built (a pot, never its brazier's pan), else all of them
		for li: Variant in of_thing:
			if float((liquids[int(li)] as Dictionary).get("v0", 0.0)) > 1e-9:
				out.append(li)
		if out.is_empty():
			out = of_thing
	return out


## Rigid body [param bi] as the puppeteer knows it: a whole thing, or a thing's part.
func _body_label(bi: int) -> String:
	var wi := int((rigid.bodies[bi] as Dictionary)["wi"])
	if wi < 0:
		return String((work.things[-1 - wi] as Dictionary)["name"])
	return "%s's %s" \
		% [String((work.things[int((work.works[wi] as Dictionary)["thing"])] as Dictionary)["name"]), work._part_label(wi)]


## Solid [param si] as the puppeteer knows it - or the table's top, or the loose things under a body.
func _solid_label(si: int) -> String:
	if si == RigidParts.LOOSE:
		return "the loose things under it"
	if si < 0 or si >= solids.size():
		return "the table's top"
	# ...named from the work's copy, which any thread may read ([member Work._solids_ref])
	var sd: Dictionary = work._solids_ref[si] if si < work._solids_ref.size() else solids[si]
	var thing := String((work.things[int(sd["thing"])] as Dictionary)["name"])
	return thing if int(sd["wi"]) < 0 else "%s's %s" % [thing, work._part_label(int(sd["wi"]))]


## Liquid [param li] as the puppeteer knows it: its own name and the part that holds it ("the copper
## cauldron's brew"), or, an inside with no liquid of its name, the part whose inside it is - a thing may
## hold two (a cauldron and its brazier's pan), and named by the thing alone they read alike.
func _liquid_label(li: int) -> String:
	var L: Dictionary = liquids[li]
	var thing := String((work.things[int(L["thing"])] as Dictionary)["name"])
	var nm := String(L["name"])
	return "%s's %s" % [thing, nm] if not nm.is_empty() else "the inside of %s" % _solid_label(int(L["solid"]))


## Where [param p] is, in words the puppeteer can act on: in a liquid, or in the inside of the part that
## holds it (never the thing alone, so a miss is not read as a hit); else on what is under it, looked for
## straight down ([constant LOOK_DOWN]) - the table's top or a part; else in the air.
func _where(p: Vector3, skip := PackedInt32Array()) -> String:
	var li := _inside_liquid(p, skip)
	if li >= 0:
		var S: Dictionary = _liq[li]
		var under := float(S["v"]) > 1e-9 and (p - (S.get("c", p) as Vector3)).dot(S.get("n", Vector3.UP) as Vector3) < 0.0
		return ("in %s" % _liquid_label(li)) if under else "in the inside of %s" \
			% _solid_label(int((liquids[li] as Dictionary)["solid"]))
	var si := _solid_under(p, skip)
	if si >= 0:
		return "on %s" % _solid_label(si)
	return "on the table" if p.y < LOOK_DOWN else "in the air"


## Where rigid body [param bi] lies, posed [param now] (its node's pose): in the inside its middle is in,
## else on what is under its lowest point - never in or on itself (a mortar's middle is in its own inside).
func _body_where(bi: int, now: Transform3D) -> String:
	var b: Dictionary = rigid.bodies[bi]
	var motion := now * _rest_of(int(b["wi"])).affine_inverse()
	var own: PackedInt32Array = b["solids"]
	var mid := motion * (b["c0"] as Vector3)
	if _inside_liquid(mid, own) >= 0:
		return _where(mid, own)
	var low := Vector3(0.0, INF, 0.0)
	for q in (b["pts"] as PackedVector3Array):
		var w := motion * q
		if w.y < low.y:
			low = w
	return _where(low + Vector3.UP * 0.004, own) if low.y < INF else _where(mid, own)


## The liquid whose vessel's inside holds [param p], the smallest such, none of solids [param skip] - or -1.
func _inside_liquid(p: Vector3, skip := PackedInt32Array()) -> int:
	var best := -1
	var least := INF
	for li in liquids.size():
		var L: Dictionary = liquids[li]
		if skip.has(int(L["solid"])):
			continue
		var sd: Dictionary = solids[int(L["solid"])]
		if (L["vessel"] as Vessel).contains((sd["inv"] as Transform3D) * p) and float(L["full_v"]) < least:
			least = float(L["full_v"])
			best = li
	return best


## The solid nearest under [param p], looked for straight down as far as [constant LOOK_DOWN] - or -1 when there is none that near
## (what is under it then is the table's top, or nothing).
func _solid_under(p: Vector3, skip := PackedInt32Array()) -> int:
	var step := 0.002
	var d := 0.0
	while d <= minf(LOOK_DOWN, maxf(p.y, 0.0)):
		var q := p - Vector3(0.0, d, 0.0)
		for si in solids.size():
			var sd: Dictionary = solids[si]
			if skip.has(si) or not bool(sd.get("on", true)) or not (sd["wbox"] as AABB).grow(0.003).has_point(q):
				continue
			if (sd["field"] as ShapeField).sample((sd["inv"] as Transform3D) * q).x < 0.003:
				return si
		d += step
	return -1


## The most liquid [param li]'s vessel is tipped between [param t0] and [param t1] (radians from upright).
func _most_tip(li: int, t0: float, t1: float) -> float:
	var sd: Dictionary = solids[int((liquids[li] as Dictionary)["solid"])]
	var most := 0.0
	for k in 25:
		var t := lerpf(t0, t1, float(k) / 24.0)
		most = maxf(most, _solid_at(sd, t).basis.y.normalized().angle_to(Vector3.UP))
	return most


## Solid [param sd] at show time [param t] as baked: a rigid body's from the frame then - the twin has a
## body only where the bake is now - anything else where the twin has it then.
func _solid_at(sd: Dictionary, t: float) -> Transform3D:
	if sd.has("body"):
		var key := int((rigid.bodies[int(sd["body"])] as Dictionary)["wi"])
		var pose: Variant = pose_of(key, t)
		if pose != null:
			return (pose as Transform3D) * _rest_of(key).affine_inverse() * (sd["rest"] as Transform3D)
	return _pose_owner(sd, t) * (sd["local"] as Transform3D)


## How far liquid [param li]'s vessel must be tipped before [param v] cubic meters of it reach its rim (radians; PI or more:
## never).
func _tip_needed(li: int, v: float) -> float:
	var L: Dictionary = liquids[li]
	var vs: Vessel = L["vessel"]
	var share := v / maxf(float(L["full_v"]), 1e-12)
	for k in 91:
		var th := PI * float(k) / 90.0
		var up := Vector3(sin(th), cos(th), 0.0)
		var s := vs.level(up, share)
		if float(vs.overflow(up, s)["head"]) > 0.0:
			return th
	return PI


## Everything let go: the thread stopped (what is asked after bakes on its caller's thread), the nodes freed with the
## work's.
func clear() -> void:
	if _thread != null:
		_quit = true
		_sem.post()
		_thread.wait_to_finish()
	_thread = null
	_sem = null
	_quit = false
	_sync = true

## What goes wrong in act [param act]'s moves, as the physics has it ([method Work.check]): a sprinkle falling far from what holds
## it, and a thing left in the air.
func work_said_moves(act: Dictionary, t0: float, t1: float) -> PackedStringArray:
	var out := _sprinkles_said(act, t0, t1)
	out.append_array(_aloft_said(act))
	return out


## What came of act [param act]: what the physics did over its stretch, each pour judged by where what it poured went.
func work_said_after(act: Dictionary, t0: float, t1: float) -> PackedStringArray:
	var w := work
	var pours: Array = []
	for tr: Variant in act["tracks"]:
		var td: Dictionary = tr
		if String(td.get("law", "")) != "pour" or not (td.has("_ti") or td.has("_wi")):
			continue
		pours.append({"label": String((w.things[int(td["_ti"])] as Dictionary)["name"]) if td.has("_ti")
			else w._part_label(int(td["_wi"])),
			"from": solids_of_mover(int(td.get("_ti", -1)), int(td.get("_wi", -1))),
				"into": String(td.get("into", ""))})
	return report(t0, t1, pours)


## What [param act] leaves in the air: each thing or part its last move on it leaves with its lowest
## point more than [constant ALOFT_GAP] over what is under it, standing in no vessel and set `down`
## nowhere - said, with what then happens: a hand holds a thing in the air only while its next move
## follows at once ([constant HOLD_MOST]), and a live reading places a move only when its
## words come, so it is set down where it is first. A rehearsal plays the acts back to back and never
## shows it.
func _aloft_said(act: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var last := {}
	for tr: Variant in act["tracks"]:
		var ch := String((tr as Dictionary).get("_ch", ""))
		if ch.ends_with(":pose"):
			last[ch] = tr
	for ch: Variant in last:
		var tr: Dictionary = last[ch]
		if bool(tr.get("down", false)):
			continue
		var e: Dictionary = {}
		for x: Variant in work._chan.get(ch, []):
			if String((x as Dictionary).get("act", "")) == String(act["name"]) and (x as Dictionary)["track"] == tr:
				e = x
		if e.is_empty() or not (e.get("end") is Transform3D):
			continue
		var end: Transform3D = e["end"]
		var T := float(e["s1"])
		var ti := int(tr.get("_ti", -1))
		var wi := int(tr.get("_wi", -1))
		var box: AABB = (work.things[ti] as Dictionary)["box"] if ti >= 0 \
			else (((work.works[wi] as Dictionary)["w"] as Dictionary).get("box", AABB()) as AABB) if wi >= 0 else AABB()
		if box.size == Vector3.ZERO:
			continue
		var pl := work._probes_of(end, box)
		var top := maxf(work._top_under(pl[0], ti, T, wi), 0.0)
		var gap := float(pl[1]) - top
		if gap <= ALOFT_GAP:
			continue
		# ...standing in a vessel, it leans there: a ladle left in its pot
		var low_p := end * Vector3(box.get_center().x, box.position.y, box.get_center().z)
		if work._same_inside(low_p, low_p, T, wi):
			continue
		out.append("- %s ENDS IN THE AIR, %.0f cm over what is under it: a hand holds it there only if its next move follows at once (within %.0f s) - a live reading places a move only when its words come, so otherwise it is set down where it is first, and its next move takes it up from there. End the move set `down` where it rests (or in the vessel it works in), unless the next act takes it straight on." % [
			work._track_label(tr), gap * 100.0, HOLD_MOST])
	return out


## Each sprinkle of [param act] (run [param t0] to [param t1]) naming a thing the act moves, falling
## further than [constant PINCH_NEAR] from it at the middle of its stretch: where it falls from, and how
## far off.
func _sprinkles_said(act: Dictionary, t0: float, t1: float) -> PackedStringArray:
	var out := PackedStringArray()
	for tr: Variant in act["tracks"]:
		var d: Dictionary = tr
		if String(d["law"]) != "sprinkle" or String(d.get("thing", "")).is_empty():
			continue
		var ti := work._thing_named(String(d["thing"]))
		if ti < 0:
			continue
		var w := work._window(d)
		var t := lerpf(t0, t1, (w.x + w.y) * 0.5)
		# ...how far it falls from what the act moves of that thing, as it is then: the thing whole, or each moved part of it -
		# each of its solids' own boxes, in its own space (the thing's box takes in what lay across it as built: a pestle over a
		# mortar's mouth; and a field reads no further than its band)
		var at := work.place_of(d.get("at", ""), work.place_of(String(d["thing"]) + ".top", Vector3.ZERO, t), t)
		var off := INF
		var moved_any := false
		for other: Variant in act["tracks"]:
			var ch := String((other as Dictionary).get("_ch", ""))
			if not ch.ends_with(":pose"):
				continue
			var wi := int((other as Dictionary).get("_wi", -1))
			var moved: Transform3D
			if ch == "t%d:pose" % ti:
				moved = work._thing_world(ti, t) * work._world_rest_thing(ti).affine_inverse()
			elif wi >= 0 and int((work.works[wi] as Dictionary)["thing"]) == ti:
				moved = work._work_world(wi, t) * (work._rest["w%d:pose" % wi] as Transform3D).affine_inverse()
			else:
				continue
			moved_any = true
			for sd: Variant in work._solids_ref:
				var sdd: Dictionary = sd
				if int(sdd["thing"]) != ti or (wi >= 0 and int(sdd["wi"]) != wi) or (wi < 0 and sdd.has("body")):
					continue
				var q: Vector3 = (moved * (sdd["rest"] as Transform3D)).affine_inverse() * at
				var b: AABB = sdd["box"]
				off = minf(off,
					Vector3(maxf(maxf(b.position.x - q.x, q.x - b.end.x), 0.0),
					maxf(maxf(b.position.y - q.y, q.y - b.end.y), 0.0),
					maxf(maxf(b.position.z - q.z, q.z - b.end.z), 0.0)).length())
		if not moved_any or off == INF:
			continue
		if off > PINCH_NEAR:
			out.append("- THE SPRINKLE OF %s falls from [%.1f, %.1f, %.1f] cm, %.0f cm from \"%s\" as this act holds it then: what falls out of a thing falls from it. Bring \"%s\" over where it should go and tip it there - what is in it pours by itself - or let the pinch fall from a point of it." % [
				String(d.get("material", "grains")), (at.x - work.set_origin.x) * 100.0, at.y * 100.0, (at.z - work.set_origin.z)
					* 100.0, off * 100.0,
				String(d["thing"]), String(d["thing"])])
	return out


## What the physics does to loose work [param wi], to the agents: a blade cuts it, a pressing tool breaks it.
func work_part_said(wi: int) -> PackedStringArray:
	var out := PackedStringArray()
	if not bool(((work.works[wi] as Dictionary)["w"] as Dictionary).get("loose", false)):
		return out
	if _cuttable(wi):
		out.append("soft: a blade cuts it")
	if _brittle(wi):
		out.append("it breaks: a tool's point pressed down onto it (`press`), going round over it, grinds it to pieces and powder")
	return out


## What is in thing [param ti], as the physics has it.
func work_thing_said(ti: int) -> PackedStringArray:
	return PackedStringArray(contents_of(ti))


## Whether work [param wi] is of a material a blade cuts ([constant CUTS]).
func _cuttable(wi: int) -> bool:
	var mats: Array = (work.works[wi] as Dictionary)["mats"]
	if mats.is_empty() or (mats[0] as ShaderMaterial).get_shader_parameter("kind") == null:
		return false
	var code := int((mats[0] as ShaderMaterial).get_shader_parameter("kind"))
	for k: Variant in CUTS:
		if int((Props.MATERIALS[k] as Dictionary)["code"]) == code:
			return true
	return false


## Whether loose work [param wi] is of matter that breaks under a pressing tool ([constant Props.MATERIALS]' `strength`).
func _brittle(wi: int) -> bool:
	var mats: Array = (work.works[wi] as Dictionary)["mats"]
	if mats.is_empty() or (mats[0] as ShaderMaterial).get_shader_parameter("kind") == null:
		return false
	var code := int((mats[0] as ShaderMaterial).get_shader_parameter("kind"))
	for k: Variant in Props.MATERIALS:
		if int((Props.MATERIALS[k] as Dictionary)["code"]) == code:
			return float((Props.MATERIALS[k] as Dictionary)["strength"]) > 0.0
	return false


## What is in things outrun: whether a live show at [param t] is past the last frame [member physics]
## has baked and the work has held loose work [param wi] since that frame - then it is where the work has
## it, never where the bake last saw it. A live reading's bake can fall behind the reading, and a plan
## changed as its words arrive is baked again from the change.
func _outran(wi: int, t: float) -> bool:
	return _outran_ch(["w%d:pose" % wi, "g%d:pose" % int(work._group_of.get(wi, -1))], t)


## ...of whatever channels [param chans] move: a part's, its group's, a whole thing's.
func _outran_ch(chans: Array, t: float) -> bool:
	var baked := baked_to()
	if t <= baked:
		return false
	for ch: Variant in chans:
		for e: Variant in work._chan.get(ch, []):
			if float((e as Dictionary)["s1"]) >= baked and float((e as Dictionary)["s0"]) <= t:
				return true
	return false


## How far into a rehearsal (its [param times], [method rehearse]) a check of acts [param names] bakes what is in things
## ([method WorkPhysics.report]): the end of the last of them and what it set falling - 0 for none.
static func checks_reach(times: Dictionary, names: Array) -> float:
	var t := 0.0
	for nm: Variant in names:
		if times.has(String(nm)):
			t = maxf(t, float((times[String(nm)] as Array)[1]) + REPORT_AFTER)
	return t
