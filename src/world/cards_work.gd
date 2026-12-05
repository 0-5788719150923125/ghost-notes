extends WorkMember
class_name CardsWork

## CardsWork - the table's own part of its work ([Work], next/table_work.md): a member of the one act engine that joins first, so
## it is told before every other, holding what the table built and works by - the set dresser's working parts ([Motions]: joints,
## points, states, what runs all the time, what smokes) and the puppeteer's acts (`acts.json` in the episode) are the engine's;
## the members it makes as they are needed are this part's to hold (the physics at the first thing, the painter and the pourer for
## their laws, the air, what is built and the game as the work is built, the writer from the start), with the table's own state:
## its tuning, its painting's designs, what TeX laid out of what is written, the work's spot. The work is the table's `work`
## part's (its written acts); the table makes this as it first asks for the work.
##
## It answers the engine's questions for the table: the work's node and the set as the engine takes it (its space, where its
## centimeters are measured from, the eye, the seed), the beat each of the reading's actions begins and the game's event it names,
## the hand's rest as the show's tuning has it, a named spot, what the table's top is, the air's stage, the wind and the box of
## the furniture ([method work_air_stage], [method work_wind], [method work_ground_box]), what TeX laid out ([method work_ink]),
## where its physics bakes ([method work_solves_here]), and what follows show time after everything is posed (the cloths' shades,
## where each part first stood).
## What the bake's twin ([method Work.twin]) takes of the table's own it hands over by [constant PLAN_FIELDS], its own part of the
## twin a table part ([method work_twin]).
##
## Nothing an agent wrote runs as code: the laws are [Motions]'s closed forms and a formula is [Formula]'s. A lit thing is never
## moved whole: its flames are the light's, lit where it stood.
##
## Test: tests/world/table_work_check.gd, tests/world/physics_check.gd.

## The engine whose table part this is (weak: the engine holds this as a member).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null

## The [CardsPart] this is a part of.
var format: CardsPart
## What is built on this table ([WorkAssembly]; null where the table has no `assembly`), and what the table wrote of it.
var assembly: WorkAssembly
var assembly_spec := {}
## What is painted here ([WorkPaint], next/painted_surface.md): every part with a `skin`, the designs on
## them (the episode's `skin.json`, as parsed - [member skin_doc]) and the acts that paint them.
var paint: WorkPaint
var skin_doc := {}
## The show's tuning ([WorkTune]), made safe: what it tells of the numbers a person judged; a row's default where it tells none.
var tune := {}
## ...and the picture the designs were made from (`face_ref.png`; null none) and the surface it is of
## (`face.json`'s `on`, "thing/part"): where each operation's paint is still wanted ([PaintLayers]) -
## never laid itself, every mark a tool's (next/painted_surface.md).
var skin_ref: Image = null
var skin_ref_on := ""
## The episode's folder, where the painter at the table kept what it laid (`paint/elements.json` - [method
## WorkPaint._host_element]); "" none.
var skin_dir := ""
## A game played on this table ([WorkGame]; null where there is none), what it was handed and where its pictures are.
var game: WorkGame
var game_spec := {}
var game_dir := ""
var game_seed := 0
## What is written that TeX laid out ([WorkInk]): the episode's `ink.json` as parsed (`{}` before the
## ink step), and the seed the hand that writes it is drawn from - handed to the writer ([method work_ink]).
var ink_doc := {}
var ink_seed := 0

## How far below the table's top a point is through it (meters, [method work_through_ground]).
const THROUGH_TOP := 0.002

var _first_drawn := {}        # each part's node as first drawn ([method drawn_report])
var _spot := Vector3.INF      # the work's spot, once found ([method work_spot])
## What is in things ([WorkPhysics], next/table_physics.md): the liquids, the grains and the loose things,
## and the solids they meet - baked over show time from the schedule this keeps.
var physics: WorkPhysics = null
## What rises and bursts over the work ([WorkAir]), a member from when the work is first built.
var air: WorkAir = null
## How a vessel pours and a tool dips ([WorkPours]), a member made the first time a track asks.
var pourer: WorkPours = null
## What is written on the sheets, laid out and posed by ([WorkWriting]): a member from the work's making.
var writer: WorkWriting = null


## What the bake's twin of this work ([method Work.twin]) is handed of the table's own, beside the engine's ([constant
## Work.PLAN_FIELDS]), declared as those are - and "rebuilt": made for the twin (its own painter, [method WorkPaint.twin_for]).
## What is written is the writer's own to hand ([WorkWriting]).
const PLAN_FIELDS := {
	"format": ["made", "shared"],
	"_spot": ["made", "copied"],
	"tune": ["bound", "shared"],
	"paint": ["bound", "rebuilt"],
}


## The table's part of work [param w] (null where it has none).
static func of(w: Work) -> CardsWork:
	if w == null:
		return null
	for m in w.members:
		if m is CardsWork:
			return m
	return null


## A table's part of engine [param w], joined to it first, and its writer.
func _init(w: Work) -> void:
	work = w
	w.join(self)
	writer = WorkWriting.new(w)
	w.join(writer)


# --- the bake's twin --------------------------------------------------------------------------------------------------

## The twin's table part, joined to it first, and its writer.
func work_twin(twin: Work) -> void:
	CardsWork.new(twin)


func work_plan_fields() -> Dictionary:
	return PLAN_FIELDS


## The table's own fields handed at [param when] (its painter is made by the twin as it takes it up).
func work_plan_state(when: Array) -> Dictionary:
	return Work.plan_values(self, PLAN_FIELDS, when)


## The table's own fields of [param state] taken up: a painter made for this twin from the one handed, a member in the one's
## place.
func work_adopt_plan(state: Dictionary) -> void:
	for f: Variant in state:
		if not PLAN_FIELDS.has(f):
			continue
		var v: Variant = state[f]
		if f == "paint":
			if paint != null:
				work.leave(paint)
			if v != null:
				v = (v as WorkPaint).twin_for(work)
				work.join(v)
		set(f, v)


## The physics bakes on the caller's thread for a table built aside and not to be played, or one out of the tree: a table built
## aside to be played (`live_build`) bakes on its own thread as one built where it stands does.
func work_solves_here() -> Variant:
	var live: bool = format != null and format.get("live_build") == true
	return format == null or (bool(format.aside) and not live) or (not format.is_inside_tree() and not live)


## The table's painting, made when first asked ([WorkPaint]).
func _painter() -> WorkPaint:
	if paint == null:
		paint = WorkPaint.new(work)
		work.join(paint)
	return paint


## The work's spot ([method CardsPlan.work_spot]): the middle of the picture, clear of the cards' places
## and of everything standing on the table - where a thing is brought to be worked. Found once.
func work_spot() -> Vector3:
	if _spot != Vector3.INF:
		return _spot
	var feet: Array = []
	for ti in work.things.size():
		var th: Dictionary = work.things[ti]
		var b: AABB = work._world_rest_thing(ti) * (th["box"] as AABB)
		feet.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	_spot = format._plan.work_spot(format._top_o, feet)
	return _spot


## Every part drawn off where it first stood at [param t], and how it is posed: whether an act holds it
## then, what the bake has it as (a rigid body's held, asleep, host and touch; a loose thing's), and the
## bake's pose against the work's - a feedback capture's record of what the live viewer drew. Each row
## says the table's own clock (`now`): after a scrub it is neither the report's `time` nor the rail's.
func drawn_report(t: float) -> Array:
	var out: Array = []
	for wi: Variant in _first_drawn:
		var wk: Dictionary = work.works[wi]
		var x := work._world_of(wk["node"])
		var x0: Transform3D = _first_drawn[wi]
		var d := x.origin.distance_to(x0.origin)
		var turn := rad_to_deg(Quaternion(x0.basis.orthonormalized()).angle_to(Quaternion(x.basis.orthonormalized())))
		if d < 0.005 and turn < 3.0:
			continue
		var ch := "w%d:pose" % wi
		var acting := false
		for e: Variant in work._chan.get(ch, []):
			acting = acting or (float((e as Dictionary)["s0"]) <= t and float((e as Dictionary)["s1"]) >= t)
		var r := {"part": String(wk["name"]), "thing": String((work.things[int(wk["thing"])] as Dictionary)["name"]),
			"kind": String(wk["kind"]),
			"moved_cm": snappedf(d * 100.0, 0.1), "turned_deg": snappedf(turn, 0.1), "act_now": acting,
				"outran": physics._outran(wi, t) if physics != null else false,
			"planned": work._planned, "now": snappedf(t, 0.01)}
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
				r["bake_off_work_cm"] = snappedf((bp as Transform3D).origin.distance_to(work._work_world(wi, t).origin) * 100.0,
					0.1)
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


# --- the engine's questions, answered for the table ------------------------------------------------------------------

func work_kept() -> bool:
	return true


## The painter for its laws and the pourer for theirs, made the first time a track asks.
func work_made_for(law: String) -> Variant:
	if WorkPaint.WORK_LAWS.has(law):
		return _painter()
	if WorkPours.WORK_LAWS.has(law):
		if pourer == null:
			pourer = WorkPours.new(work)
			work.join(pourer)
		return pourer
	return null


## A named spot: the work's spot ([method CardsWork.work_spot]) for `work`.
func work_spot_named(name: String) -> Variant:
	return work_spot() if Motions.SPOTS.has(name) else null


## The table's own let go: its node, and the members it holds (each lets go of its own).
func work_clear() -> void:
	if work.node != null and is_instance_valid(work.node):
		work.node.queue_free()
	work.node = null
	physics = null
	assembly = null
	assembly_spec = {}
	game = null
	game_spec = {}
	_spot = Vector3.INF


## A thing taken: the painter made where it has skins and the physics at the first, each a member that takes what is its own.
func work_took_first(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	if not (b.get("skins", []) as Array).is_empty():
		_painter()
	if physics == null:
		physics = WorkPhysics.new()
		physics.work = work
		work.join(physics)


## Before the acts are taken: the work's own node, the set as Work takes it, and what is built and the game made - each a member,
## after the physics, which lays every loose thing out of what it was built in before the rest stand ([method
## WorkPhysics.lay_loose], [WorkAssembly], [WorkGame]).
func work_set_taken(sound: Dictionary) -> void:
	work.node = Node3D.new()
	work.node.name = "Work"
	format._root3.add_child(work.node)
	work.set_root = format._root3
	work.set_origin = Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	work.eye = format._plan.cam_base
	work.eye_fov = format._plan.fov
	work.seed = format._plan.seed_value
	if air == null:
		air = WorkAir.new(work)
	work.join(air)
	if not assembly_spec.is_empty():
		assembly = WorkAssembly.new(work, assembly_spec, CardsThings.base_center(assembly_spec, format._plan))
		work.join(assembly)
	if not game_spec.is_empty():
		game = WorkGame.new(work, game_spec, game_dir, game_seed, format.format)
		work.join(game)


## Built: the work's spot found (the physics, a member, built from it all after).
func work_built() -> void:
	work_spot()


## The beat a reading's action begins: the deck's moves the intro, a card's work its card's, the spread the close.
func work_beat_of(a: Dictionary) -> Variant:
	var kind := String(a["kind"])
	if not CardActions.source_of(kind).is_empty():
		return "intro"
	if kind == "work":
		return str(int(a.get("card", 0)))
	if kind == "spread":
		return "close"
	return ""


## The session's event a reading's action names: a game's verb's number is its event's id ([constant CardActions.REGISTRY]
## `event`), never a card.
func work_event_of(a: Dictionary) -> Variant:
	return int(a["card"]) if CardActions.names_event(String(a["kind"])) else null


## An act that paints: one hand paints one thing at a time, and a paint act is never hurried far ([constant WorkPaint.LEAST]).
func work_hand_alone(a: Dictionary) -> bool:
	return WorkPaint._paints(a)


## How long a hand rests a thing it laid down, as the show's tuning has it.
func work_laid_rest() -> Variant:
	return WorkTune.value(tune, "laid_rest")


## What TeX laid out of what the work writes, and the seed its hand is drawn from ([WorkWriting]).
func work_ink() -> Variant:
	return {"doc": ink_doc, "seed": ink_seed}


## The stage the air's bursts are drawn on: the table's camera, what lies under them and the cloth's cover ([WorkAir],
## [method CardsPart._air_stage]).
func work_air_stage() -> Variant:
	return format._air_stage() if format != null else null


## The table's wind, its light's ([Winds]).
func work_wind() -> Variant:
	return format._wind if format != null else null


## The box of the table's furniture (null: none built).
func work_ground_box() -> Variant:
	return (format._furniture as Dictionary).get("bounds") if format != null else null


## A number the show's tuning tells, by its row ([WorkTune]); null for a key with no row.
func work_tuned(key: String) -> Variant:
	return WorkTune.value(tune, key) if WorkTune.ROWS.has(key) else null


## What the table's skins are painted with: the episode's designs, the picture they were made from and where it lies, and the
## episode's folder ([WorkPaint]).
func work_painting() -> Variant:
	return {"designs": skin_doc, "ref": skin_ref, "ref_on": skin_ref_on, "dir": skin_dir}


## A breath for the app's thread, as the table built on a worker breathes ([method CardsPart._breathe]).
func work_breathe() -> void:
	if format != null:
		format._breathe()


## After the things are posed: the cloths' shades, what follows show time, and where each part first stood (the liquids, the
## plumes, the cues' air and the paint are their members').
func work_tick_after(t: float) -> void:
	work._tick_shades()
	if _first_drawn.is_empty():
		for wi in work.works.size():
			_first_drawn[wi] = work._world_of((work.works[wi] as Dictionary)["node"])


## The work heard as the show plays ([WorkSounds]).
func work_heard() -> Variant:
	return WorkSounds.new(work)


## Whether the table stands on a stage: its format in the tree.
func work_on_stage() -> Variant:
	return format != null and format.is_inside_tree()


## The table's top, the ground its set stands on: what goes past its edge falls off it.
func work_ground_outline() -> Variant:
	if format != null and format._top is Dictionary and not (format._top as Dictionary).is_empty():
		return Tables.top_outline(format._top)
	return null


## Through the table's top: below it, over the table.
func work_through_ground(p: Vector3) -> bool:
	return p.y < -THROUGH_TOP and Tables.inside(format._top, Vector2(p.x, p.z), 0.0)
