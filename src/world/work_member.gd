extends RefCounted
class_name WorkMember

## WorkMember - a member of the one act engine's work ([Work]) that answers for what it owns: the laws it poses and colors
## ([method work_laws], [method work_pose], [method work_color]) and what it does as the work takes its things, is built, fitted,
## planned, bound again and let go - each told after the work's own ([method Work.join]). What a format's work is made of is its
## members, never a subclass of the engine (next/formats_as_data.md, step 4).
##
## A MEMBER HOLDS ITS WORK WEAKLY (a `WeakRef` behind its `work`): the work holds its members, and a strong reference back keeps
## both alive once the format that owned them is freed.
##
## Test: tests/table/table_work_check.gd (the table's painting, a member).


## The laws this member poses and colors (a track's `law`).
func work_laws() -> PackedStringArray:
	return PackedStringArray()


## Where track [param e] under one of [method work_laws] has its thing [param tau] seconds into its act of [param d] ([param T]
## the show's time; [param from] where it was, [param x0] its rest, [param q0] where it stands).
func work_pose(_e: Dictionary, _tau: float, _d: float, _T: float, from: Transform3D, _x0: Transform3D,
	_q0: Vector3) -> Transform3D:
	return from


## ...and the color it has.
func work_color(e: Dictionary, _tau: float, _d: float, _T: float) -> Color:
	return e["from"]


## Thing [param ti] taken ([param t] its row, [param b] what it measured, [param node] it, [param first] its first part).
func work_took(_ti: int, _t: Dictionary, _b: Dictionary, _node: Node3D, _first: int) -> void:
	pass


## Before the acts are taken ([param sound] what the work is heard by).
func work_build_first(_sound: Dictionary) -> void:
	pass


## The acts fitted to their things.
func work_fitted() -> void:
	pass


## A plan made.
func work_planned() -> void:
	pass


## Before the acts are taken again.
func work_rebind_first() -> void:
	pass


## Part [param wi] made ready.
func work_part(_wi: int) -> void:
	pass


## The cues worked out (what the acts throw), as the acts are taken.
func work_cues() -> void:
	pass


## Each frame at [param t], once the things are posed.
func work_tick_after(_t: float) -> void:
	pass


## A solver's answers while the work poses (the first member with one wins): whether it moves what [param key] names (-1 - a
## thing, else a part) whether or not an act does.
func work_moves(_key: int) -> bool:
	return false


## ...where it has thing [param ti] at [param t] (null: the work's own pose stands).
func work_solved_thing(_ti: int, _t: float) -> Variant:
	return null


## ...where it has part [param wi] at [param t] (null: the work's own pose stands).
func work_solved_part(_wi: int, _t: float) -> Variant:
	return null


## ...how full it keeps a liquid in part [param wi] at [param t] (-1: none it keeps).
func work_fill(_wi: int, _t: float) -> float:
	return -1.0


## ...where hinge [param wi], swinging by its own weight, is at [param t] (degrees; null: as the work let it hang).
func work_swing(_wi: int, _t: float) -> Variant:
	return null


## ...a token that changes when it has run behind the work, so every part is posed again (null: none).
func work_token() -> Variant:
	return null


## ...whether what it has part [param wi] as at [param t] is as it was last drawn (false: the part is drawn again).
func work_settled(_wi: int, _t: float) -> bool:
	return true


## How high a thing brought to the mouth must go over what the member built that no act moves (meters; 0: nothing): track
## [param tr] from [param p_from] to [param mouth], [param seed] its draw, [param q0] where it stands, [param x0] its rest.
func work_over_built(_tr: Dictionary, _p_from: Vector3, _mouth: Vector3, _seed: int, _q0: Vector3, _x0: Transform3D) -> float:
	return 0.0


## Whether part [param wi] changes all the time for a reason only the member knows (written on).
func work_restless(_wi: int) -> bool:
	return false


## Part [param wi] posed at [param t] ([param kept] how much of it the acts keep): what the member does to it then.
func work_pose_part(_wi: int, _t: float, _kept: float) -> void:
	pass


## The acts taken (and taken again).
func work_acts_taken() -> void:
	pass


## Built: every thing stands and every act is bound.
func work_built() -> void:
	pass


## The acts bound again.
func work_rebound() -> void:
	pass


## Before the acts are placed on the reading's schedule [param sched].
func work_before_scheduling(_sched: Array) -> void:
	pass


## The acts placed, the plan made at [param now]: what is laid out from them as they now run.
func work_after_scheduling(_now: float) -> void:
	pass


## Each frame at [param t]: first what runs beside the work ([param solver] false), then a solver drawn as far as this moment
## ([param solver] true), before any thing is posed.
func work_tick(_t: float, _solver: bool) -> void:
	pass


## The work let go (a new set).
func work_clear() -> void:
	pass


## Whether it stays a member when the work is let go for a new set ([method work_clear]); one that does not is dropped.
func work_kept() -> bool:
	return false
