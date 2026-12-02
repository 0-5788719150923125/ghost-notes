extends WorkMember
class_name TableWork

## TableWork - the table's own part of its work ([Work], next/table_work.md): a member of the one act engine that joins first, so
## it is told before every other, holding what the table built and works by - the set dresser's working parts ([Motions]: joints,
## points, states, what runs all the time, what smokes) and the puppeteer's acts (`acts.json` in the episode) are the engine's;
## the members it makes as they are needed are this part's to hold (the physics at the first thing, the painter and the pourer
## for their laws, the air, what is built and the game as the work is built, the writer from the start), with the table's own
## state: its tuning, its painting's designs, what is written, the work's spot. The work is the table's `work` part's (its written
## acts); the table makes this as it first asks for the work.
##
## It answers the engine's questions for the table: the work's node and the set as the engine takes it (its space, where its
## centimeters are measured from, the eye, the seed), the beat each of the reading's actions begins, the hand's rest as the
## show's tuning has it, a named spot, a thing held up where it touches nothing, what the table's top is, and what follows show
## time after everything is posed (the cloths' shades, where each part first stood). What the bake's twin works from it hands
## over by [constant PLAN_FIELDS].
##
## Nothing an agent wrote runs as code: the laws are [Motions]'s closed forms and a formula is [Formula]'s. A lit thing is never
## moved whole: its flames are the light's, lit where it stood.
##
## Test: tests/table/table_work_check.gd, tests/table/physics_check.gd.

## The engine whose table part this is (weak: the engine holds this as a member).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null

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


## What standing the assembly had to say ([member assembly]), said again as the notes are made again.
var assembly_notes := PackedStringArray()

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
## Which of [constant PLAN_FIELDS] are this part's own (the rest are the engine's).
const MINE := ["format", "materials", "_spot", "tune", "paint", "_writing"]


## The table's part of work [param w] (null where it has none).
static func of(w: Work) -> TableWork:
	if w == null:
		return null
	for m in w.members:
		if m is TableWork:
			return m
	return null


## A table's part of engine [param w], joined to it first, and its writer.
func _init(w: Work) -> void:
	work = w
	w.join(self)
	writer = TableWriting.new(self)
	w.join(writer)


## This work's [constant PLAN_FIELDS] handed at [param when] ("made", "bound", "planned"), each as its field says: what
## [method adopt_plan] takes up. Read on this work's own thread: the entries and the pages are copied here.
func plan_state(when: Array = ["made", "bound", "planned"]) -> Dictionary:
	var out := {}
	for f in PLAN_FIELDS:
		var spec: Array = PLAN_FIELDS[f]
		if not when.has(spec[0]):
			continue
		var v: Variant = get(f) if MINE.has(f) else work.get(f)
		match String(spec[1]):
			"entries":
				v = work._entries_copy(v)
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
				work.leave(paint)
			if v != null:
				v = (v as TablePaint).twin_for(self)
				work.join(v)
		if MINE.has(f):
			set(f, v)
		else:
			work.set(f, v)
	work._clear_plan_caches()


## The table's painting, made when first asked ([TablePaint]).
func _painter() -> TablePaint:
	if paint == null:
		paint = TablePaint.new(self)
		work.join(paint)
	return paint


## The work's spot ([method TablePlan.work_spot]): the middle of the picture, clear of the cards' places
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
	for wi in _first_drawn:
		var wk: Dictionary = work.works[wi]
		var x := work._world_of(wk["node"])
		var x0: Transform3D = _first_drawn[wi]
		var d := x.origin.distance_to(x0.origin)
		var turn := rad_to_deg(Quaternion(x0.basis.orthonormalized()).angle_to(Quaternion(x.basis.orthonormalized())))
		if d < 0.005 and turn < 3.0:
			continue
		var ch := "w%d:pose" % wi
		var acting := false
		for e in work._chan.get(ch, []):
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
	if TablePaint.WORK_LAWS.has(law):
		return _painter()
	if TablePours.WORK_LAWS.has(law):
		if pourer == null:
			pourer = TablePours.new(self)
			work.join(pourer)
		return pourer
	return null


## A named spot: the work's spot ([method TableWork.work_spot]) for `work`.
func work_spot_named(name: String) -> Variant:
	return work_spot() if Motions.SPOTS.has(name) else null


## The table's own let go: its node, and the members it holds (each lets go of its own).
func work_clear() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	physics = null
	assembly = null
	assembly_spec = {}
	game = null
	game_spec = {}
	assembly_notes = PackedStringArray()
	_drawn_of = {}
	_spot = Vector3.INF


## A thing taken: the painter made where it has skins and the physics at the first, each a member that takes what is its own.
func work_took_first(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	if not (b.get("skins", []) as Array).is_empty():
		_painter()
	if physics == null:
		physics = TablePhysics.new()
		physics.tw = self
		work.join(physics)


## Before the acts are taken: the work's own node, the set as Work takes it, and what is built and the game made - each a member,
## after the physics, which lays every loose thing out of what it was built in before the rest stand ([method
## TablePhysics.lay_loose], [TableAssembly], [TableGame]).
func work_set_taken(sound: Dictionary) -> void:
	_root = Node3D.new()
	_root.name = "Work"
	format._root3.add_child(_root)
	work.set_root = format._root3
	work.set_origin = Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	work.eye = format._plan.cam_base
	work.eye_fov = format._plan.fov
	work.seed = format._plan.seed_value
	if air == null:
		air = TableAir.new(self)
	work.join(air)
	if not assembly_spec.is_empty():
		assembly = TableAssembly.new(self, assembly_spec)
		work.join(assembly)
	if not game_spec.is_empty():
		game = TableGame.new(self, game_spec, game_dir, game_seed)
		work.join(game)


## Built: the work's spot found (the physics, a member, built from it all after).
func work_built() -> void:
	work_spot()


## The beat a reading's action begins: the deck's moves the intro, a card's work its card's, the spread the close.
func work_beat_of(a: Dictionary) -> Variant:
	var kind := String(a["kind"])
	if not TableActions.source_of(kind).is_empty():
		return "intro"
	if kind == "work":
		return str(int(a.get("card", 0)))
	if kind == "spread":
		return "close"
	return ""


## An act that paints: one hand paints one thing at a time, and a paint act is never hurried far ([constant TablePaint.LEAST]).
func work_hand_alone(a: Dictionary) -> bool:
	return TablePaint._paints(a)


## How long a hand rests a thing it laid down, as the show's tuning has it.
func work_laid_rest() -> Variant:
	return TableTune.value(tune, "laid_rest")


## After the things are posed: the cloths' shades, what follows show time, and where each part first stood (the liquids, the
## plumes, the cues' air and the paint are their members').
func work_tick_after(t: float) -> void:
	work._tick_shades()
	if _first_drawn.is_empty():
		for wi in work.works.size():
			_first_drawn[wi] = work._world_of((work.works[wi] as Dictionary)["node"])


## The work heard as the show plays ([WorkSounds]).
func work_heard() -> Variant:
	return WorkSounds.new(self)


## A thing a move left touching nothing, held up there as a hand holds it ([method Work._aloft]).
func work_held_up(ch: String, e: Dictionary, next: Dictionary, t: float) -> Variant:
	if physics == null or _steady or bool((e["track"] as Dictionary).get("down", false)):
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


## Through the table's top: below it, over the table.
func work_through_ground(p: Vector3) -> bool:
	return p.y < -THROUGH_TOP and Tables.inside(format._top, Vector2(p.x, p.z), 0.0)
