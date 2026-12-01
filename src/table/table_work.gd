extends Work
class_name TableWork

## TableWork - work at the table, played: a part of [TablePart] (next/table_work.md). The set dresser's
## working parts ([Motions]: joints, points, states, what runs all the time, what smokes) and the
## puppeteer's acts (`acts.json` in the episode), posed at every moment of the show.
##
## A pure function of show time, as everything on the table is ([method tick]): a part's turn, a vessel's
## fill, a tool's place are worked out from the time and the schedule, never stepped, so a render, a
## scrub and a tool's picture of the same moment agree. What persists persists by the schedule: an act's
## end is where the next act on the same part begins ([method schedule] keeps each one's `from`).
##
## When each act runs is the reading's ([method schedule]): an act belongs to a beat - the intro, a
## card's work (the `work K` mark, [TableActions]), or the close - and runs under that beat's words, in
## order: each from where the last ended, or from the word the reader marked it at (`<!-- act: name -->`,
## [CardReading]); an act that is "under" fills the time its beat leaves it; acts that would run past the
## beat's last word are quickened, never cut, except that separate collection trips keep their minimum
## duration. A word cue waits for the preceding act to finish. A begun act never moves when the plan is
## made again as a live reading's words arrive ([member _begun]).
##
## Nothing an agent wrote runs as code: the laws are [Motions]'s closed forms and a formula is
## [Formula]'s. A lit thing is never moved whole: its flames are the light's, lit where it stood (a track
## that would is refused, and said so).

## The [TablePart] this is a part of.
var format: TablePart
## What is built on this table ([TableAssembly]; null where the table has no `assembly`), and what the table wrote of it.
var assembly: TableAssembly
var assembly_spec := {}
## What is painted here ([TablePaint], next/painted_surface.md): every part with a `skin`, the designs on
## them (the episode's `skin.json`, as parsed - [member skin_doc]) and the acts that paint them.
var paint: TablePaint
var skin_doc := {}
## The show's tuning ([TableTune]), made safe: what it tells of the numbers a person judged; a row's default where it tells none.
var tune := {}
## ...and the picture the designs were made from (`face_ref.png`; null none) and the surface it is of
## (`face.json`'s `on`, "thing/part"): where each operation's paint is still wanted ([PaintLayers]) -
## never laid itself, every mark a tool's (next/painted_surface.md).
var skin_ref: Image = null
var skin_ref_on := ""
## The episode's folder, where the painter at the table kept what it laid (`paint/elements.json` - TablePaint._from_host); ""
## none.
var skin_dir := ""
## A game played on this table ([TableGame]; null where there is none), what it was handed and where its pictures are.
var game: TableGame
var game_spec := {}
var game_dir := ""
var game_seed := 0
## What is written that TeX laid out ([TableInk]): the episode's `ink.json` as parsed (`{}` before the
## ink step), and the seed the hand that writes it is drawn from.
var ink_doc := {}
var ink_seed := 0

## How far over what is under it a thing a move leaves may be before `act` says it is left in the air (meters, [method
## _aloft_said]).
const ALOFT_GAP := 0.02
const THROUGH_TOP := 0.002
## A pinch falls from what holds it: a sprinkle naming a thing the same act moves falls within this much
## of it (meters), or [method check] says how far off it falls ([method _sprinkles_said]).
const PINCH_NEAR := 0.03
## Held up between moves ([method _held_up]): how long a hand's unsteadiness takes to come on after a
## move and to die away before the next (seconds), and how near anything a thing is touching it (meters).
const HOLD_IN := 0.6

# work -> what is written on it ([method _order_writing]): one write's words, or a page of them, and once drawn their skin
var _writing := {}
## What posing found in the last plan ([method _timelines]): an entry's name ([method _found_key]) ->
## [its run's t0, t1, what it found ([constant FOUND])] - and the runs it was found under.
var _sheet_bends := {}        # a sheet that bends -> its meshes' [SheetBend]s, made as it is first drawn
var _first_drawn := {}        # each part's node as first drawn ([method drawn_report])
var _steady := false          # while that is found: nothing drifts
var _drawn_of := {}           # work -> [what the physics had it as, its fill, whether whole] when it was last drawn
var _root: Node3D
var _spot := Vector3.INF      # the work's spot, once found ([method work_spot])
## The table's materials, made safe ([method Props.sanitize]): what each part is made of, as the physics reads it.
var materials := {}
## What is in things ([TablePhysics], next/table_physics.md): the liquids, the grains and the loose things,
## and the solids they meet - baked over show time from the schedule this keeps.
var physics: TablePhysics = null
## What rises and bursts over the work ([TableAir]), a member from when the work is first built.
var air: TableAir = null
## How a vessel pours and a tool dips ([TablePours]), a member made the first time a track asks.
var pourer: TablePours = null
## What is written on the sheets, laid out and posed by ([TableWriting]): a member from the work's making.
var writer: TableWriting = null


func _init() -> void:
	# the table's own first: told before every other member, as the work's own is ([TableSetup])
	join(TableSetup.new(self))
	writer = TableWriting.new(self)
	join(writer)

## What the bake's twin of this work ([TablePhysics]) works from, declared once: this work's node-free data, each field by
## when it is handed - "made" as the twin is made (what the table is); "bound" then and again at every [method rebind] (what
## the acts decide, and the tuning their hands are paced by); "planned" then and with every plan ([method
## TablePhysics.replan]); "baked" by [TablePhysics] itself (the bake's own solids and vessels, never this work's copies of
## them) - and how: "shared" the same container, never written once handed; "copied" a number or a vector; "entries" each
## channel's entries a copy of its own (posing keeps what it finds on an entry, and both threads pose); "rebuilt" made for the
## twin (the pages' layouts, [method pages_for_twin]; its own painter, [method TablePaint.twin_for]). [method plan_state] hands
## them, [method adopt_plan] takes them up and forgets what was worked out from the plan before.
const PLAN_FIELDS := {
	"format": ["made", "shared"],
	"set_root": ["made", "shared"],
	"set_origin": ["made", "copied"],
	"eye": ["made", "copied"],
	"eye_fov": ["made", "copied"],
	"seed": ["made", "copied"],
	"things": ["made", "shared"],
	"works": ["made", "shared"],
	"groups": ["made", "shared"],
	"_group_of": ["made", "shared"],
	"_rest": ["made", "shared"],
	"_runs_of": ["made", "shared"],
	"_parent_work": ["made", "shared"],
	"materials": ["made", "shared"],
	"swings": ["made", "shared"],
	"hung": ["made", "shared"],
	"since": ["made", "copied"],
	"_spot": ["made", "copied"],
	"tune": ["bound", "shared"],
	"acts": ["bound", "shared"],
	"_moved": ["bound", "shared"],
	"_soft": ["bound", "shared"],
	"paint": ["bound", "rebuilt"],
	"_writing": ["bound", "rebuilt"],
	"_chan": ["planned", "entries"],
	"runs": ["planned", "shared"],
	"_solids_ref": ["baked", "shared"],
	"_liquids_ref": ["baked", "shared"],
}


# --- building -----------------------------------------------------------------------------------


## What standing the assembly had to say ([member assembly]), said again as the notes are made again.
var assembly_notes := PackedStringArray()


## This work's [constant PLAN_FIELDS] handed at [param when] ("made", "bound", "planned"), each as its field says: what
## [method adopt_plan] takes up. Read on this work's own thread: the entries and the pages are copied here.
func plan_state(when: Array = ["made", "bound", "planned"]) -> Dictionary:
	var out := {}
	for f in PLAN_FIELDS:
		var spec: Array = PLAN_FIELDS[f]
		if not when.has(spec[0]):
			continue
		var v: Variant = get(f)
		match String(spec[1]):
			"entries":
				v = _entries_copy(v)
			"rebuilt":
				# ...the pages made for the twin here; its painter is made by the twin as it takes it up
				if f == "_writing":
					v = writer.pages_for_twin()
		out[f] = v
	return out


## The plan [param state] taken up ([method plan_state], or what [TablePhysics] hands of its own): each field of
## [constant PLAN_FIELDS] in it set, a painter made for this work from the one handed - and what was worked out from the
## plan before forgotten ([method _clear_plan_caches]). A name not in PLAN_FIELDS is an error, and is left out.
func adopt_plan(state: Dictionary) -> void:
	for f in state:
		if not PLAN_FIELDS.has(f):
			push_error("TableWork.adopt_plan: \"%s\" is not one of PLAN_FIELDS" % f)
			continue
		var v: Variant = state[f]
		if f == "paint":
			# (the twin's own painter, a member in the one's place)
			if paint != null:
				leave(paint)
			if v != null:
				v = (v as TablePaint).twin_for(self)
				join(v)
		set(f, v)
	_clear_plan_caches()


## The table's painting, made when first asked ([TablePaint]).
func _painter() -> TablePaint:
	if paint == null:
		paint = TablePaint.new(self)
		join(paint)
	return paint


# --- where things are ---------------------------------------------------------------------------------


## The work's spot ([method TablePlan.work_spot]): the middle of the picture, clear of the cards' places
## and of everything standing on the table - where a thing is brought to be worked. Found once.
func work_spot() -> Vector3:
	if _spot != Vector3.INF:
		return _spot
	var feet: Array = []
	for ti in things.size():
		var th: Dictionary = things[ti]
		var b: AABB = _world_rest_thing(ti) * (th["box"] as AABB)
		feet.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	_spot = format._plan.work_spot(format._top_o, feet)
	return _spot


# --- when each act runs ---------------------------------------------------------------------------


# --- posing ---------------------------------------------------------------------------------------


## Every part drawn off where it first stood at [param t], and how it is posed: whether an act holds it
## then, what the bake has it as (a rigid body's held, asleep, host and touch; a loose thing's), and the
## bake's pose against the work's - a feedback capture's record of what the live viewer drew. Each row
## says the table's own clock (`now`): after a scrub it is neither the report's `time` nor the rail's.
func drawn_report(t: float) -> Array:
	var out: Array = []
	for wi in _first_drawn:
		var wk: Dictionary = works[wi]
		var x := _world_of(wk["node"])
		var x0: Transform3D = _first_drawn[wi]
		var d := x.origin.distance_to(x0.origin)
		var turn := rad_to_deg(Quaternion(x0.basis.orthonormalized()).angle_to(Quaternion(x.basis.orthonormalized())))
		if d < 0.005 and turn < 3.0:
			continue
		var ch := "w%d:pose" % wi
		var acting := false
		for e in _chan.get(ch, []):
			acting = acting or (float((e as Dictionary)["s0"]) <= t and float((e as Dictionary)["s1"]) >= t)
		var r := {"part": String(wk["name"]), "thing": String((things[int(wk["thing"])] as Dictionary)["name"]),
			"kind": String(wk["kind"]),
			"moved_cm": snappedf(d * 100.0, 0.1), "turned_deg": snappedf(turn, 0.1), "act_now": acting,
				"outran": physics._outran(wi, t) if physics != null else false,
			"planned": _planned, "now": snappedf(t, 0.01)}
		if physics != null:
			r["baked_to"] = physics.baked_to()
			if physics._rigid_of.has(wi):
				var bi := int(physics._rigid_of[wi])
				# ...the body itself only where the bake runs on this thread: a live bake's own is being written as this reads it,
				# and its frame says what a picture can - how far it was off its hand, and what held it back
				if physics._sync:
					var b: Dictionary = physics.rigid.bodies[bi]
					var hs := int(b["host"])
					var tc := int(b["touch"])
					r["body"] = {"held": b["held"] != null, "asleep": bool(b["asleep"]), "host": physics._solid_label(hs) if hs
						>= 0 else str(hs),
						"touch": physics._solid_label(tc) if tc >= 0 else str(tc)}
				else:
					var fr: Variant = physics.frame_at(t)
					if fr != null:
						var by := physics.held_by(fr as Dictionary, bi)
						r["body"] = {"off_hand_cm": snappedf(physics.held_off(fr as Dictionary, bi) * 100.0, 0.1),
							"held_back_by": physics._solid_label(by) if by >= 0 else ""}
			r["loose"] = physics._loose_of.has(wi)
			var bp: Variant = physics.pose_of(wi, t)
			if bp != null:
				r["bake_off_work_cm"] = snappedf((bp as Transform3D).origin.distance_to(_work_world(wi, t).origin) * 100.0, 0.1)
		out.append(r)
	# ...and each liquid that holds other than it began with, as the bake has it
	if physics != null:
		var now: Variant = physics.frame_at(t)
		var began: Variant = physics.frame_at(0.0)
		if now is Dictionary and began is Dictionary:
			var lq: PackedFloat32Array = (now as Dictionary)["liq"]
			var lq0: PackedFloat32Array = (began as Dictionary)["liq"]
			for li in physics.liquids.size():
				if li * 16 + 8 < lq.size() and li * 16 < lq0.size() and absf(lq[li * 16] - lq0[li * 16]) > 1e-6:
					out.append({"liquid": physics._liquid_label(li), "ml": snappedf(lq[li * 16] * 1e6, 0.1),
						"began_ml": snappedf(lq0[li * 16] * 1e6, 0.1),
						"surface_cm": snappedf(lq[li * 16 + 5] * 100.0, 0.01),
							"pouring_ml_s": snappedf(lq[li * 16 + 8] * 1e6, 0.1), "baked_to": physics.baked_to(),
							"now": snappedf(t, 0.01)})
	return out
