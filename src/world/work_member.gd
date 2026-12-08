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
## Test: tests/legacy/bespoke/table_work_check.gd (the table's painting, a member).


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


## What it is heard doing between [param t0] and [param t1] ([WorkSounds]): `[{t, kind, ...the recipe's fields}]`, each rung by
## the work's sounds as the recipe `kind` at its moment `t`.
func sounds_in(_t0: float, _t1: float) -> Array:
	return []


## How high a thing brought to the mouth must go over what the member built that no act moves (meters; 0: nothing): track
## [param tr] from [param p_from] to [param mouth], [param seed] its draw, [param q0] where it stands, [param x0] its rest.
func work_over_built(_tr: ActTrack, _p_from: Vector3, _mouth: Vector3, _seed: int, _q0: Vector3, _x0: Transform3D) -> float:
	return 0.0


## Whether part [param wi] changes all the time for a reason only the member knows (written on).
func work_restless(_wi: int) -> bool:
	return false


## Part [param wi] posed at [param t] ([param kept] how much of it the acts keep): what the member does to it then.
func work_pose_part(_wi: int, _t: float, _kept: float) -> void:
	pass


## What the member says of the acts as they are taken (notes for the agents: what is built that it could not stand).
func work_notes() -> PackedStringArray:
	return PackedStringArray()


## Track [param tr] of act [param act] as it is taken, before it is found on the set: what the member keeps on it.
func work_track_taken(_act: Act, _tr: ActTrack) -> void:
	pass


## Track [param track] resolved by the member itself (its own law, on no channel of the work's): "" found, else why not; null
## where it is not the member's.
func work_resolve(_track: ActTrack) -> Variant:
	return null


## Why thing [param thing] stays where it stands though a pose moves it whole ("" where nothing keeps it): words after its name.
func work_keeps_still(_thing: String) -> String:
	return ""


## Pose track [param track] of one of [method work_laws] found on what the member works: "" found, else why not.
func work_resolved(_track: ActTrack) -> String:
	return ""


## The tracks act [param act] brings with it beside [param kept] (a pen seen writing, the water a brush is rinsed in).
func work_more_tracks(_act: Act, _kept: Array[ActTrack]) -> Array[ActTrack]:
	return []


## Every act taken: what the member lays out from them all (what is written on each sheet).
func work_acts_read() -> void:
	pass


## The member that answers law [param law], made and joined the first time a track asks for it (null: not this member's to make).
func work_made_for(_law: String) -> Variant:
	return null


## Where named spot [param name] is (null: not one this member names).
func work_spot_named(_name: String) -> Variant:
	return null


## How far a thing a move left on channel [param ch] (its entry [param e], the next [param next]) is held up at [param t] for
## touching nothing there, 0-1 (null: not this member's to say).
func work_held_up(_ch: String, _e: Dictionary, _next: Dictionary, _t: float) -> Variant:
	return null


## Where channel [param ch] is at [param t] between a move's entry [param e] and the next on it, [param next], where the member
## walks it on between them (a pen a hand keeps holding from one write to the next) - null: held where the move left it.
func work_between(_ch: String, _e: Dictionary, _next: Dictionary, _t: float) -> Variant:
	return null


## Whether entry [param e]'s tool is already where its law has it as its act begins, walked there by the member ([method
## work_between]): no hand brings it in ([constant Work.BLEND_IN]).
func work_held_on(_e: Dictionary) -> bool:
	return false


## The beat a reading's action [param a] begins (null: the action's own `beat`).
func work_beat_of(_a: Dictionary) -> Variant:
	return null


## The id of the session's event a reading's action [param a] names (a game's dice thrown, a figure moved; null: none).
func work_event_of(_a: Dictionary) -> Variant:
	return null


## Whether act [param a] is one hand's alone: one thing at a time, never hurried far.
func work_hand_alone(_a: Act) -> bool:
	return false


## How long a hand rests a thing it laid down (null: the work's own, [constant Work.LAID_REST]).
func work_laid_rest() -> Variant:
	return null


## A number a person judged for this show, by its key (a pace, a longest rest): null where it is not this member's to say.
func work_tuned(_key: String) -> Variant:
	return null


## What the set's skins are painted with, where this member hands it: `{designs` (the design document, `skin.json`'s form),
## `ref` (the picture the designs were made from, an Image or null), `ref_on` ("thing/part": what it is of), `dir` (where a
## painter host kept what it laid, "" none)`}` - null where it is not this member's.
func work_painting() -> Variant:
	return null


## What TeX laid out of what the work writes, where this member hands it: `{doc` (the layout, [WorkInk]'s file as parsed), `seed`
## (what the hand that writes it is drawn from)`}` - null where it is not this member's.
func work_ink() -> Variant:
	return null


## The stage the air's bursts are drawn on ([method Effects.build]'s: the camera, what lies under them, the wind), where this
## member hands it - null where it is not this member's.
func work_air_stage() -> Variant:
	return null


## The wind over the set ([method Winds.plan]'s), where this member hands it - null where it is not this member's.
func work_wind() -> Variant:
	return null


## The box of what the set stands on (its furniture, in the set's space), where this member hands it - null where it is not this
## member's.
func work_ground_box() -> Variant:
	return null


## A breath for the app's thread, in a long loop of a set built on a worker.
func work_breathe() -> void:
	pass


## Before the acts are taken, ahead of every member's [method work_build_first]: the set as the member takes it, and the members
## it makes and joins ([param sound]: what is heard round the set).
func work_set_taken(_sound: Dictionary) -> void:
	pass


## A thing taken, ahead of every member's [method work_took]: the members it makes and joins for it.
func work_took_first(_ti: int, _t: Dictionary, _b: Dictionary, _node: Node3D, _first: int) -> void:
	pass


## What the member says of act [param act] (run [param t0] to [param t1]) to the agents as it is checked ([method Work.check]),
## first: what it does to the set.
func work_said_of(_act: Act, _t0: float, _t1: float) -> PackedStringArray:
	return PackedStringArray()


## ...last: what came of what the act did (where what it poured went).
func work_said_after(_act: Act, _t0: float, _t1: float) -> PackedStringArray:
	return PackedStringArray()


## ...where the act moves things, before that: what of its moves goes wrong in the member's world (what is left in the air).
func work_said_moves(_act: Act, _t0: float, _t1: float) -> PackedStringArray:
	return PackedStringArray()


## ...where the act moves nothing: what the member did with it (what it built), none where it did nothing.
func work_said_still(_act: Act) -> PackedStringArray:
	return PackedStringArray()


## What the member makes of work [param wi] to the agents ([method Work.parts_report]): what it does to it (a blade cuts it).
func work_part_said(_wi: int) -> PackedStringArray:
	return PackedStringArray()


## ...of thing [param ti]: what it holds, as the member has it.
func work_thing_said(_ti: int) -> PackedStringArray:
	return PackedStringArray()


## ...and on the whole: what it works (what can be built, what can be painted and what paints).
func work_report() -> PackedStringArray:
	return PackedStringArray()


## The things track [param tr]'s tool meets at any depth (its law's own way, which no act moves clear), by their numbers.
func work_meets(_tr: ActTrack) -> Array:
	return []


## Whether point [param p] (the set's space) is through the ground the work stands on.
func work_through_ground(_p: Vector3) -> bool:
	return false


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


## Whether a live show at [param t] must wait for what the member makes ahead of it (a bake behind the picture): asked each frame
## of a work on the stage only, after it is ticked ([method WorkPart.waits]), every member asked.
func work_behind(_t: float) -> bool:
	return false


## How far what the member makes ahead of the show is ready, from [param t] (show seconds; null: nothing it makes ahead).
func work_ready_to(_t: float) -> Variant:
	return null


## Whether a solver of the work's runs on the caller's thread, the work waiting on it as it asks (a set built aside and not to be
## played): null where it is not the member's to say ([method Work.solves_here]).
func work_solves_here() -> Variant:
	return null


## Whether the work's set stands on a stage, a show playing it: null where it is not the member's to say ([method Work.on_stage]).
func work_on_stage() -> Variant:
	return null


## The outline of the ground the set stands on ([method Tables.top_outline]'s keys): null where it is not the member's to say
## ([method Work.ground_outline]).
func work_ground_outline() -> Variant:
	return null


## A twin of the work made for a solver on a thread of its own ([method Work.twin]): the member's own part of it joined to
## [param twin] (nothing: none of it goes over).
func work_twin(_twin: Work) -> void:
	pass


## The member's own fields a twin is handed, declared as [constant Work.PLAN_FIELDS] declares the engine's ({}: none).
func work_plan_fields() -> Dictionary:
	return {}


## ...those of them handed at [param when] ("made", "bound", "planned"), by name.
func work_plan_state(_when: Array) -> Dictionary:
	return {}


## ...taken up by the member's twin from plan [param state] (which holds every member's and the engine's: it takes its own).
func work_adopt_plan(_state: Dictionary) -> void:
	pass


## How far ahead of the show the member may make what it makes: [param seconds] while the show is paused (to its end, at most
## [constant WorkPart.PAUSED_AHEAD]), 0 while it plays.
func work_reach(_seconds: float) -> void:
	pass


## What plays the work's sounds as the show plays, made for it (told `tick(t, host)` each frame, `host` the node its player goes
## under, and `stop()` as it is let go): null where this member brings none ([method WorkPart.heard]).
func work_heard() -> Variant:
	return null


## The work let go (a new set).
func work_clear() -> void:
	pass


## Whether it stays a member when the work is let go for a new set ([method work_clear]); one that does not is dropped.
func work_kept() -> bool:
	return false
