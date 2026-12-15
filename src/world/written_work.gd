extends WorkMember
class_name WrittenWork

## WrittenWork - the part of the work ([Work]) that is a set's own, where its acts are written beside it: a member that joins
## first, so it is told before every other. The set's working parts ([Motions]: joints, points, states, what runs all the time,
## what smokes) and the acts are the engine's; this holds the members made as they are needed - the physics at the first thing,
## the painter and the pourer for their laws, the air, what is built there and a game played there as the work is built, the
## writer from the start - with what an episode hands them: its tuning, its painting's designs, what TeX laid out of what is
## written.
##
## It answers the engine's questions from where the things stand ([class Stand], [member stand]): the work's node and the set's
## space, where its centimeters are measured from, the eye, the number, the top and what is through it, the furniture's box, the
## air's stage, the wind, the spot the work is done at and whether the bake runs on the caller's thread. The beat each of the
## reading's actions begins and the event it names are the moves' ([member moves], data/moves/), and a game's kind is [member
## plays] (data/played/). What the bake's twin ([method Work.twin]) takes of it is in [constant PLAN_FIELDS].
##
## Nothing an agent wrote runs as code: the laws are [Motions]'s closed forms and a formula is [Formula]'s. A lit thing is never
## moved whole: its flames are the light's, lit where it stood.
##
## Test: tests/world/table_work_check.gd, tests/world/physics_check.gd.


## Where the things stand, as the engine asks of it: read as it is now, every time. Each owner of a set answers what it has.
class Stand extends RefCounted:
	## The node the things' space is, and the point their centimeters are measured from.
	func root() -> Node3D:
		return null
	func origin() -> Vector3:
		return Vector3(BuiltTop.ORIGIN.x, 0.0, BuiltTop.ORIGIN.y)
	func eye() -> Transform3D:
		return Transform3D.IDENTITY
	func fov() -> float:
		return 40.0
	func number() -> int:
		return 1
	## The top they stand on as [BuiltTop] has it, {} for none, and the box of the furniture (null for none).
	func top() -> Dictionary:
		return {}
	func bounds() -> Variant:
		return null
	## Where a thing is brought to be worked, clear of [param feet] (rectangles, x by z) and of what the set keeps clear.
	func spot(_feet: Array) -> Vector3:
		return origin()
	## The stage the air's bursts are drawn on ([WorkAir]) and the wind ([Winds]); null for none.
	func air_stage() -> Variant:
		return null
	func wind() -> Variant:
		return null
	func breathe() -> void:
		pass
	func on_stage() -> bool:
		return false
	## Whether the physics bakes on the caller's thread: what is built aside and not to be played, or is out of the tree.
	func solves_here() -> bool:
		return true
	## The format it is stood in, null for none.
	func of_format() -> Format:
		return null


## The engine this is a member of (weak: the engine holds it).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null

## Where the things stand.
var stand := Stand.new()
## What a reading's actions do (data/moves/), and the kind of game played here (data/played/).
var moves := "table"
var plays := "board"
## What is built here ([WorkAssembly]; null where nothing is), and what was written of it.
var assembly: WorkAssembly
var assembly_spec := {}
## What is painted here ([WorkPaint]): every part with a `skin`, the designs on them (an episode's `skin.json`, as parsed -
## [member skin_doc]) and the acts that paint them.
var paint: WorkPaint
var skin_doc := {}
## The show's tuning ([WorkTune]), made safe: what it tells of the numbers a person judged; a row's default where it tells none.
var tune := {}
## ...and the picture the designs were made from (`face_ref.png`; null none) and the surface it is of (`face.json`'s `on`,
## "thing/part"): where each operation's paint is still wanted ([PaintLayers]) - never laid itself, every mark a tool's.
var skin_ref: Image = null
var skin_ref_on := ""
## The episode's folder, where the painter kept what it laid (`paint/elements.json` - [method WorkPaint._host_element]); "" none.
var skin_dir := ""
## A game played here ([PlayedTop]; null where there is none), what it was handed and where its pictures are.
var game: PlayedTop
var game_spec := {}
var game_dir := ""
var game_seed := 0
## What is written that TeX laid out ([WorkInk]): the episode's `ink.json` as parsed (`{}` before the
## ink step), and the seed the hand that writes it is drawn from - handed to the writer ([method work_ink]).
var ink_doc := {}
var ink_seed := 0

## How far below the top a point is through it (meters, [method work_through_ground]).
const THROUGH_TOP := 0.002

var _first_drawn := {}        # each part's node as first drawn ([method drawn_report])
var _spot := Vector3.INF      # the work's spot, once found ([method work_spot])
## What is in things ([WorkPhysics]): the liquids, the grains and the loose things,
## and the solids they meet - baked over show time from the schedule this keeps.
var physics: WorkPhysics = null
## What rises and bursts over the work ([WorkAir]), a member from when the work is first built.
var air: WorkAir = null
## How a vessel pours and a tool dips ([WorkPours]), a member made the first time a track asks.
var pourer: WorkPours = null
## What is written on the sheets, laid out and posed by ([WorkWriting]): a member from the work's making.
var writer: WorkWriting = null


## What the bake's twin of this work ([method Work.twin]) is handed beside the engine's ([constant
## Work.PLAN_FIELDS]), declared as those are - and "rebuilt": made for the twin (its own painter, [method WorkPaint.twin_for]).
## What is written is the writer's own to hand ([WorkWriting]).
const PLAN_FIELDS := {
	"stand": ["made", "shared"],
	"moves": ["made", "shared"],
	"plays": ["made", "shared"],
	"_spot": ["made", "copied"],
	"tune": ["bound", "shared"],
	"paint": ["bound", "rebuilt"],
}


## The one of work [param w] (null where it has none).
static func of(w: Work) -> WrittenWork:
	if w == null:
		return null
	for m in w.members:
		if m is WrittenWork:
			return m
	return null


## One of engine [param w], joined to it first, and its writer.
func _init(w: Work) -> void:
	work = w
	w.join(self)
	writer = WorkWriting.new(w)
	w.join(writer)


## Where nothing else may stand (x by z), seen by [param eye]: what is built here - its plate and each of its piles - and, where
## one is [param played] here, a game's board.
func kept_clear(eye: Transform3D, played: bool) -> Array:
	var out: Array = []
	if not assembly_spec.is_empty():
		out.append_array(WorkAssembly.keep_out(assembly_spec, WorkAssembly.middle_of(assembly_spec, eye), BuiltTop.ORIGIN))
	if played:
		out.append(PlayedKind.of(plays).sat.keep_out())
	return out


## What episode folder [param files] holds for the work taken up as it is now, its tuning [param told] made safe, the hand that
## writes drawn from [param seed]: its acts as written, null where it has none. What is not made yet is none of it, and what it
## would say is left blank until it lands.
func hand(files: FolderRead, told: Variant, seed: int) -> Variant:
	skin_doc = files.map("skin.json")
	ink_doc = files.map(WorkInk.FILE)
	ink_seed = seed
	tune = WorkTune.sanitize(told)["values"]
	skin_dir = files.dir
	var picture := files.took("face_ref.png")
	skin_ref = Image.load_from_file(picture) if FileAccess.file_exists(picture) else null
	var of := files.map("face.json")
	skin_ref_on = String(of.get("on", "")) if skin_ref != null else ""
	return files.json("acts.json")


# --- the bake's twin --------------------------------------------------------------------------------------------------

## The twin's own, joined to it first, and its writer.
func work_twin(twin: Work) -> void:
	WrittenWork.new(twin)


func work_plan_fields() -> Dictionary:
	return PLAN_FIELDS


## Its fields handed at [param when] (its painter is made by the twin as it takes it up).
func work_plan_state(when: Array) -> Dictionary:
	return Work.plan_values(self, PLAN_FIELDS, when)


## The fields of [param state] taken up: a painter made for this twin from the one handed, a member in the one's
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


func work_solves_here() -> Variant:
	return stand.solves_here()


## The painter, made when first asked ([WorkPaint]).
func _painter() -> WorkPaint:
	if paint == null:
		paint = WorkPaint.new(work)
		work.join(paint)
	return paint


## The work's spot ([method Stand.spot]): clear of everything standing, where a thing is brought to be worked. Found once.
func work_spot() -> Vector3:
	if _spot != Vector3.INF:
		return _spot
	var feet: Array = []
	for ti in work.things.size():
		var th := work.things[ti]
		var b: AABB = work._world_rest_thing(ti) * (th.box as AABB)
		feet.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	_spot = stand.spot(feet)
	return _spot


## Every part drawn off where it first stood at [param t], and how it is posed: whether an act holds it
## then, what the bake has it as (a rigid body's held, asleep, host and touch; a loose thing's), and the
## bake's pose against the work's - a feedback capture's record of what the live viewer drew. Each row
## says the table's own clock (`now`): after a scrub it is neither the report's `time` nor the rail's.
func drawn_report(t: float) -> Array:
	var out: Array = []
	for wi: Variant in _first_drawn:
		var wk := work.works[wi]
		var x := work._world_of(wk.node)
		var x0: Transform3D = _first_drawn[wi]
		var d := x.origin.distance_to(x0.origin)
		var turn := rad_to_deg(Quaternion(x0.basis.orthonormalized()).angle_to(Quaternion(x.basis.orthonormalized())))
		if d < 0.005 and turn < 3.0:
			continue
		var ch := "w%d:pose" % wi
		var acting := false
		for e: Variant in work._chan.get(ch, []):
			acting = acting or (float((e as Dictionary)["s0"]) <= t and float((e as Dictionary)["s1"]) >= t)
		var r := {"part": String(wk.name), "thing": String(work.things[int(wk.thing)].name),
			"kind": String(wk.kind),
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
					var b := physics.rigid.bodies[bi]
					var hs := int(b.host)
					var tc := int(b.touch)
					r["body"] = {"held": b.held != null, "asleep": bool(b.asleep), "host": physics._solid_label(hs) if hs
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


# --- the engine's questions, answered for the set -- ------------------------------------------------------------------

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


## A named spot: the work's spot ([method work_spot]) for `work`.
func work_spot_named(name: String) -> Variant:
	return work_spot() if Motions.SPOTS.has(name) else null


## Its own let go: its node, and the members it holds (each lets go of its own).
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
## WorkPhysics.lay_loose], [WorkAssembly], [PlayedTop]).
func work_set_taken(sound: Dictionary) -> void:
	work.node = Node3D.new()
	work.node.name = "Work"
	stand.root().add_child(work.node)
	work.set_root = stand.root()
	work.set_origin = stand.origin()
	work.eye = stand.eye()
	work.eye_fov = stand.fov()
	work.seed = stand.number()
	if air == null:
		air = WorkAir.new(work)
	work.join(air)
	if not assembly_spec.is_empty():
		assembly = WorkAssembly.new(work, assembly_spec, WorkAssembly.middle_of(assembly_spec, stand.eye()))
		work.join(assembly)
	if not game_spec.is_empty():
		game = PlayedTop.new(work, PlayedKind.of(plays), game_spec, game_dir, game_seed, stand.of_format())
		work.join(game)


## Built: the work's spot found (the physics, a member, built from it all after).
func work_built() -> void:
	work_spot()


## The beat a reading's action begins: the deck's moves the intro, a card's work its card's, the spread the close.
func work_beat_of(a: Dictionary) -> Variant:
	var kind := String(a["kind"])
	if not Moves.of(moves).move(kind).source.is_empty():
		return "intro"
	if kind == "work":
		return str(int(a.get("card", 0)))
	if kind == "spread":
		return "close"
	return ""


## The session's event a reading's action names: a game's verb's number is its event's id ([Moves]
## `event`), never a card.
func work_event_of(a: Dictionary) -> Variant:
	return int(a["card"]) if Moves.of(moves).move(String(a["kind"])).names == "event" else null


## An act that paints: one hand paints one thing at a time, and a paint act is never hurried far ([constant WorkPaint.LEAST]).
func work_hand_alone(a: Act) -> bool:
	return WorkPaint._paints(a)


## How long a hand rests a thing it laid down, as the show's tuning has it.
func work_laid_rest() -> Variant:
	return WorkTune.value(tune, "laid_rest")


## What TeX laid out of what the work writes, and the seed its hand is drawn from ([WorkWriting]).
func work_ink() -> Variant:
	return {"doc": ink_doc, "seed": ink_seed}


## The stage the air's bursts are drawn on ([WorkAir]).
func work_air_stage() -> Variant:
	return stand.air_stage()


## The wind ([Winds]).
func work_wind() -> Variant:
	return stand.wind()


## The box of the furniture (null: none).
func work_ground_box() -> Variant:
	return stand.bounds()


## A number the show's tuning tells, by its row ([WorkTune]); null for a key with no row.
func work_tuned(key: String) -> Variant:
	return WorkTune.value(tune, key) if WorkTune.ROWS.has(key) else null


## What the skins are painted with: the episode's designs, the picture they were made from and where it lies, and the
## episode's folder ([WorkPaint]).
func work_painting() -> Variant:
	return {"designs": skin_doc, "ref": skin_ref, "ref_on": skin_ref_on, "dir": skin_dir}


## A breath for the app's thread, where the set is built on a worker.
func work_breathe() -> void:
	stand.breathe()


## After the things are posed: the cloths' shades, what follows show time, and where each part first stood (the liquids, the
## plumes, the cues' air and the paint are their members').
func work_tick_after(t: float) -> void:
	work._tick_shades()
	if _first_drawn.is_empty():
		for wi in work.works.size():
			_first_drawn[wi] = work._world_of(work.works[wi].node)


## The work heard as the show plays ([WorkSounds]).
func work_heard() -> Variant:
	return WorkSounds.new(work)


## Whether the things stand on a stage.
func work_on_stage() -> Variant:
	return stand.on_stage()


## The top, the ground the things stand on: what goes past its edge falls off it.
func work_ground_outline() -> Variant:
	return BuiltTop.top_outline(stand.top()) if not stand.top().is_empty() else null


## Through the top: below it, within its edge.
func work_through_ground(p: Vector3) -> bool:
	return p.y < -THROUGH_TOP and BuiltTop.inside(stand.top(), Vector2(p.x, p.z), 0.0)


# --- tried aside ------------------------------------------------------------------------------------------

## How far off what is built the views round it stand (m), and how long after the act that leaves it so (s).
const NEAR := 0.5
const AFTER := 0.05
const ASIDE := "table/table_preview."


## Each free part or loose thing built into what is round it, laid out of it or left through it ([method WorkPhysics.lay_loose]):
## `[{what, in, deep (mm), laid}]`.
func laid_told() -> Array:
	var out: Array = []
	for l: Dictionary in physics.laid if physics != null else []:
		var wi := int(l.get("wi", -1))
		if wi >= 0 and wi < work.works.size():
			out.append({"what": "%s's %s" % [String(work.things[int(work.works[wi].thing)].name), work._part_label(wi)],
				"in": String(l["in"]), "deep": float(l["deep"]) * 1000.0, "laid": bool(l["laid"])})
	return out


## Its acts named in [param names] played where it stands in [param aside], in numbers ([method Work.check]), what is in things
## baked once through the last of them: `{texts: {name: text}, notes}` (what of the acts could not be kept) or `{error}`.
func checked_aside(aside: StoodAside, names: Array) -> Dictionary:
	if not names.is_empty() and not await _baked_aside(aside, WorkPhysics.checks_reach(work.rehearsed(), names)):
		return {"error": Rules.say(ASIDE + "fault_closed_baked")}
	var texts := {}
	for nm: Variant in names:
		texts[String(nm)] = String((work.check(String(nm)) as Dictionary)["text"])
		# ...the app drawing between one's check and the next's
		await PropStudio.tree().process_frame
		if aside.halted():
			return {"error": Rules.say(ASIDE + "fault_closed_checked")}
	return {"texts": texts, "notes": Array(work.notes)}


## Act [param name] photographed [param n] times through it: `{image, frames}`, how far into it each is in words, or `{error}`.
func act_aside(aside: StoodAside, name: String, n := 6) -> Dictionary:
	var at := await _through_aside(aside, name)
	if at.has("error"):
		return at
	var t0 := float(at["t0"])
	var frames: Array = range(n).map(func(i: int) -> float: return (float(at["t1"]) - t0) * float(i) / float(maxi(n - 1, 1)))
	var seen := await aside.sheet(n, 3, func(i: int) -> void: aside.hold(t0 + float(frames[i]), t0 + float(frames[i])))
	return StoodAside.shown(seen).merged({"frames": frames.map(func(f: float) -> String: return "%.1f s" % f)})


## What is built, as act [param name] leaves it ([WorkAssembly]), from four sides close to by the set's own light: `{image}` or
## `{error}`.
func built_aside(aside: StoodAside, name: String) -> Dictionary:
	var at := await _through_aside(aside, name, AFTER)
	if at.has("error"):
		return at
	if assembly == null:
		return {"error": Rules.say(ASIDE + "fault_no_assembly")}
	var t := float(at["t1"])
	var log: Assembly = assembly.log
	var mid := (log.base_xf(log.yaw_at(t, log.step_at(t))) as Transform3D).origin + Vector3(0.0, 0.03, 0.0)
	aside.hold(t, t)
	var eye := aside.format.world_camera
	var was := eye.transform
	var img := await aside.sheet(4, 2, func(i: int) -> void:
		var dir := (Basis(Vector3.UP, TAU * float(i) / 4.0) * Vector3(0.0, 0.62, 0.78)).normalized()
		eye.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), mid + dir * NEAR))
	if is_instance_valid(eye):
		eye.transform = was
	return StoodAside.shown(img)


# What is in things baked through act [param name] and [param after] it: `{t0, t1}`, when that is, or `{error}`.
func _through_aside(aside: StoodAside, name: String, after := 0.0) -> Dictionary:
	var times := work.rehearsed()
	if not times.has(name):
		return {"error": Rules.say(ASIDE + "fault_no_act", {"name": name, "notes": "; ".join(work.notes)})}
	var t1 := float((times[name] as Array)[1]) + after
	if not await _baked_aside(aside, t1):
		return {"error": Rules.say(ASIDE + "fault_closed_baked")}
	return {"t0": float((times[name] as Array)[0]), "t1": t1}


# What is in things baked through rehearsal time [param t] on a worker; false where it was given up.
func _baked_aside(aside: StoodAside, t: float) -> bool:
	if physics == null:
		return not aside.halted()
	return await aside.worked_out(Callable(physics, "bake_until").bind(t, true), "what is in things, baked")


## The acts named in [param put], of [param files]' `acts.json` as it is kept ([param made], [method Motions.safe_told]), each
## played on the set [param stage] tries and answered in words ([method checked_aside]): `{acts: [text], notes}`. What they write
## by TeX is laid out first, of [param data], in [param dir].
static func tried(stage: TriedAside, files: Dictionary, made: Dictionary, put: Array, data: Dictionary,
	dir: String) -> Dictionary:
	var notes: Array = (made["notes"] as Array) \
		+ await WorkInk.laid_beside(files["acts.json"], data, stage.folder, dir.path_join("ink"))
	var kept: Array = made["kept"]
	var got := await stage.seen("checks", files, {"names": put.filter(func(n: String) -> bool: return kept.has(n))})
	for n: Variant in got.get("notes", []):
		if not notes.has(String(n)):
			notes.append(String(n))
	return {"notes": notes, "acts": put.map(func(n: String) -> String:
		if not kept.has(n):
			return Rules.say(ASIDE + "unkept", {"name": n})
		if got.has("error"):
			return Rules.say(ASIDE + "unplayed", {"name": n, "error": String(got["error"])})
		return String((got["texts"] as Dictionary).get(n, "")))}
