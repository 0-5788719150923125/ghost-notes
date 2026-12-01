extends WorkMember
class_name TableSetup

## TableSetup - the table's own part of its work ([TableWork]), a member that joins first so it is told before every other, as
## the work's own was: the work's node and the set as the work takes it (its space, where its centimeters are measured from, the
## eye, the seed), the members it makes as they are needed (the physics at the first thing, the painter and the pourer for their
## laws, the air, what is built and the game as the work is built), the beat each of the reading's actions begins, the hand's
## rest as the show's tuning has it, the work's spot, a thing held up where it touches nothing, and what follows show time after
## everything is posed (the cloths' shades, where each part first stood).
##
## Test: tests/table/table_work_check.gd, tests/table/physics_check.gd.

## The table's work, which holds what the table has built (weak: the work holds this as a member).
var tw: TableWork:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as TableWork
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null


func _init(w: TableWork) -> void:
	tw = w


func work_kept() -> bool:
	return true


## The painter for its laws and the pourer for theirs, made the first time a track asks.
func work_made_for(law: String) -> Variant:
	if TablePaint.WORK_LAWS.has(law):
		return tw._painter()
	if TablePours.WORK_LAWS.has(law):
		if tw.pourer == null:
			tw.pourer = TablePours.new(tw)
			tw.join(tw.pourer)
		return tw.pourer
	return null


## A named spot: the work's spot ([method TableWork.work_spot]) for `work`.
func work_spot_named(name: String) -> Variant:
	return tw.work_spot() if Motions.SPOTS.has(name) else null


## The table's own let go: its node, and the members it holds (each lets go of its own).
func work_clear() -> void:
	if tw._root != null and is_instance_valid(tw._root):
		tw._root.queue_free()
	tw._root = null
	tw.physics = null
	tw.assembly = null
	tw.assembly_spec = {}
	tw.game = null
	tw.game_spec = {}
	tw.assembly_notes = PackedStringArray()
	tw._drawn_of = {}
	tw._spot = Vector3.INF


## A thing taken: the painter made where it has skins and the physics at the first, each a member that takes what is its own.
func work_took_first(ti: int, t: Dictionary, b: Dictionary, node: Node3D, first: int) -> void:
	if not (b.get("skins", []) as Array).is_empty():
		tw._painter()
	if tw.physics == null:
		tw.physics = TablePhysics.new()
		tw.physics.work = tw
		tw.join(tw.physics)


## Before the acts are taken: the work's own node, the set as Work takes it, and what is built and the game made - each a member,
## after the physics, which lays every loose thing out of what it was built in before the rest stand ([method
## TablePhysics.lay_loose], [TableAssembly], [TableGame]).
func work_set_taken(sound: Dictionary) -> void:
	tw._root = Node3D.new()
	tw._root.name = "Work"
	tw.format._root3.add_child(tw._root)
	tw.set_root = tw.format._root3
	tw.set_origin = Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y)
	tw.eye = tw.format._plan.cam_base
	tw.eye_fov = tw.format._plan.fov
	tw.seed = tw.format._plan.seed_value
	if tw.air == null:
		tw.air = TableAir.new(tw)
	tw.join(tw.air)
	if not tw.assembly_spec.is_empty():
		tw.assembly = TableAssembly.new(tw, tw.assembly_spec)
		tw.join(tw.assembly)
	if not tw.game_spec.is_empty():
		tw.game = TableGame.new(tw, tw.game_spec, tw.game_dir, tw.game_seed)
		tw.join(tw.game)


## Built: the work's spot found (the physics, a member, built from it all after).
func work_built() -> void:
	tw.work_spot()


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
	return TableTune.value(tw.tune, "laid_rest")


## After the things are posed: the cloths' shades, what follows show time, and where each part first stood (the liquids, the
## plumes, the cues' air and the paint are their members').
func work_tick_after(t: float) -> void:
	tw._tick_shades()
	if tw._first_drawn.is_empty():
		for wi in tw.works.size():
			tw._first_drawn[wi] = tw._world_of((tw.works[wi] as Dictionary)["node"])


## A thing a move left touching nothing, held up there as a hand holds it ([method TableWork._aloft]).
func work_held_up(ch: String, e: Dictionary, next: Dictionary, t: float) -> Variant:
	if tw.physics == null or tw._steady or bool((e["track"] as Dictionary).get("down", false)):
		return 0.0
	var key := ch + str(((e["end"] as Transform3D).origin * 1000.0).round())
	if not tw._aloft_of.has(key):
		# its touching found where nothing drifts - nor asks again while it is found
		tw._aloft_of[key] = false
		tw._steady = true
		tw._aloft_of[key] = tw._aloft(ch, e["end"], float(e["s1"]))
		tw._steady = false
	if not bool(tw._aloft_of[key]):
		return 0.0
	var up := smoothstep(0.0, TableWork.HOLD_IN, t - float(e["s1"]))
	if not next.is_empty():
		up *= smoothstep(0.0, TableWork.HOLD_IN, float(next["s0"]) - t)
	return up


## Through the table's top: below it, over the table.
func work_through_ground(p: Vector3) -> bool:
	return p.y < -TableWork.THROUGH_TOP and Tables.inside(tw.format._top, Vector2(p.x, p.z), 0.0)
