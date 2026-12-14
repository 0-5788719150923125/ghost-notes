extends Scene3D

## Stage - the data-driven scene: its entire content comes from the storyboard entry.
##
## A stage is a renderer for a description: the entry's `cast:` names actors from the [Cast]
## registry (with sampled-range params), its `track:` schedules [Actions] verbs over them (see
## [Track]), and `camera:` places the [Lens3D]. Nothing here knows about eyes or prisms; new
## performers and verbs extend the registries, and the behavior is authored in the data.
##
##   - scene: stage
##     hold: 4
##     camera: {eye: [0, 0, 4.0], look: [0, 0, 0], fov: 48}
##     cast:
##       - {id: left, kind: eye, at: [0, 0, 0], radius: [0.30, 0.40]}
##     track:
##       nominal: 4
##       spans:
##         - {at: 0.5, action: blink, target: left}
##
## A stage has no look of its own (no color scheme or shape table): everything visible belongs to
## the actors the board names, so variety means giving [Cast] and [Actions] more to offer.
##
## Continuity: a stage declares `morph_out = morph_in = "stage"`, so when two stage entries run
## back to back the Director plays a morph and [method begin_morph] adopts the previous entry's
## live actors by matching id (new slots come from the new entry; identity, pose and verb latches
## ride along). Set `carry: false` on an entry to open with a clean cut instead.

var _acts := StageActs.new()       # its cast, the overlays it draws and its view's half, as the verbs and actors see them
var _track: Track = null
var _nominal := 8.0
var _keys: Array = []          # the track's flags, made safe ([StageKeys]): the camera moved at the entry's own time
var _turning := false          # ...and the Look turned by them, to be let go
var _eye0 := Vector3.ZERO      # ...from what the entry set it to
var _look0 := Vector3.ZERO
var _fov0 := 48.0
var _actor0 := {}              # an actor a key names -> {param: what it was built with}
var _looks := PackedStringArray()   # the filters whose dial a flag turns ("" the Look's own)
var _t := 0.0
# The elastic timeline clock (entry `elastic`, 0 = off): the keyframe clock breathes with the
# music, running up to (1 + elastic)x on an energetic passage and down to (1 - elastic)x on a
# quiet one. The signal is endogenous and zero-mean (fast energy EMA vs slow baseline EMA), so
# the timeline stays anchored to the authored length; with no audio the rate is exactly 1.
var _elastic := 0.0
var _e_fast := 0.0
var _e_slow := 0.0


func build_params(rng: RandomNumberGenerator) -> Dictionary:
	framing = "plane"
	morph_out = "stage"
	morph_in = "" if not bool(spec.get("carry", true)) else "stage"
	_acts.scene = self
	_acts.lens = lens

	_elastic = clampf(float(spec.get("elastic", 0.0)), 0.0, 0.9)
	_acts.place_lens(spec.get("camera"), rng)
	_acts.enter(spec.get("cast", []), rng)
	if typeof(spec.get("track")) == TYPE_DICTIONARY:
		_track = Track.new(spec["track"], rng)
		_nominal = _track.nominal
		_keys = StageKeys.sanitize((spec["track"] as Dictionary).get("keys", []))["keys"]
	_eye0 = lens.eye
	_look0 = lens.look
	_fov0 = lens.fov
	for k: Variant in _keys:
		var who := String((k as Dictionary).get("actor", ""))
		if String((k as Dictionary)["field"]) == "look" and not _looks.has(who):
			_looks.append(who)
		if not who.is_empty() and _acts.cast.has(who):
			var param := String((k as Dictionary)["field"]).trim_prefix("actor.")
			if not _actor0.has(who):
				_actor0[who] = {}
			if not (_actor0[who] as Dictionary).has(param):
				_actor0[who][param] = (_acts.cast[who] as Cast.Actor).get_param(param)
	# A stage chooses nothing of its own: it reports what the board chose, so a probe reading
	# params sees that the variety lives in the storyboard and the Cast registry.
	var kinds: Array = []
	for a: Cast.Actor in _acts.cast.values():
		kinds.append(a.kind)
	return {"cast": kinds, "actors": _acts.cast.keys(), "elastic": _elastic,
		"nominal": _nominal, "carry": morph_in != ""}


## The live actors, for the next stage entry to adopt.
func morph_payload() -> Dictionary:
	return {"actors": _acts.cast}


## Adopt the previous stage's live actors by matching id: the live actor continues wholesale
## (body, identity, verb latches, group members) and only its slot and spec come from this
## entry's cast, so a board can re-stage a carried actor without resetting it.
func begin_morph(from: GhostScene) -> void:
	var p := from.morph_payload()
	if typeof(p.get("actors")) != TYPE_DICTIONARY:
		return
	var carried: Dictionary = p["actors"]
	for id: Variant in _acts.cast.keys():
		if not carried.has(id):
			continue
		var fresh: Cast.Actor = _acts.cast[id]
		var old: Cast.Actor = carried[id]
		if old.kind != fresh.kind:
			continue
		old.pos = fresh.pos
		old.home = fresh.home
		old.spec = fresh.spec
		_acts.cast[id] = old
		old.moved_to(_acts)
		# the fresh one's node (a puppet's, made as this stage was warmed) goes with it, or it stays here unplaced
		if fresh.body is PuppetBody:
			(fresh.body as PuppetBody).free_node()
	# A swarm may continue a carried prism as its lead (cfg `lead: <actor id>`): the live body
	# becomes member 0 and its last screen slot (projected through the old stage's lens) becomes
	# the fly-in origin.
	for a: Cast.Actor in _acts.cast.values():
		if a is Cast.SwarmActor and carried.has(String(a.spec.get("lead", ""))):
			var old: Cast.Actor = carried[String(a.spec["lead"])]
			var frac := Vector2(0.15, 0.0)
			if from.has_method("project_actor"):
				var pr: Dictionary = from.call(&"project_actor", old)
				if not pr.is_empty():
					frac = (pr.center as Vector2) / maxf(1.0, from.unit())
			(a as Cast.SwarmActor).adopt_lead(old, frac)
		if a is Cast.SwarmActor and carried.has(String(a.spec.get("lead_red", ""))):
			(a as Cast.SwarmActor).adopt_lead_red(carried[String(a.spec["lead_red"])])
	_t = 0.0


func update(f: AudioFeatures, delta: float) -> void:
	tick(f, delta)
	drift_view(f, 0.004, 0.008)                 # nearly static; behavior gates it anyway
	# The keyframe clock only runs on screen: the Director pre-warms scenes with a few update()
	# calls before they enter the tree, and those must not consume early spans. Ambient body life
	# still advances, so the first shown frame is settled.
	if is_inside_tree():
		_t += delta * _clock_rate(f, delta)
		if _track != null:
			_acts.half = view_half()
			_track.advance(_t, phase_span(_nominal), _acts, f, delta)
		# The track's flags ([StageKeys]): its keys at the entry's own time, in the track's nominal seconds - a pure function of
		# it
		if not _keys.is_empty():
			var nt := _t * _nominal / maxf(0.05, phase_span(_nominal))
			lens.eye = StageKeys.value_at(_eye0, _keys, "camera.eye", nt)
			lens.look = StageKeys.value_at(_look0, _keys, "camera.look", nt)
			lens.fov = StageKeys.value_at(_fov0, _keys, "camera.fov", nt)
			# ...and an actor's own values, from its first key on (a verb rules them before)
			for who: Variant in _actor0:
				for param: Variant in _actor0[who]:
					var field := "actor." + String(param)
					if nt >= StageKeys.first_start(_keys, field, String(who)):
						(_acts.cast[who] as Cast.Actor).set_param(String(param),
							float(StageKeys.value_at(float(_actor0[who][param]), _keys, field, nt, String(who))))
			# ...and the Look's dials, from each one's first key on.
			var dials := {}
			for fil: String in _looks:
				if nt >= StageKeys.first_start(_keys, "look", fil):
					dials[fil] = float(StageKeys.value_at(feed.look_amount(fil), _keys, "look", nt, fil))
			if not dials.is_empty() or _turning:
				feed.turn_look("stage:%d" % get_instance_id(), dials)
				_turning = not dials.is_empty()
	_acts.step(f, delta)
	queue_redraw()


func _draw() -> void:
	begin_draw()
	_acts.draw(self, unit())


# The breathing rate of the keyframe clock (see _elastic above). Ambient body life runs on the raw
# delta; only when events land stretches.
func _clock_rate(f: AudioFeatures, delta: float) -> float:
	if _elastic <= 0.0:
		return 1.0
	_e_fast = lerpf(_e_fast, f.energy, 1.0 - exp(-delta / 0.8))
	_e_slow = lerpf(_e_slow, f.energy, 1.0 - exp(-delta / 8.0))
	return clampf(1.0 + _elastic * tanh((_e_fast - _e_slow) * 4.0), 1.0 - _elastic, 1.0 + _elastic)


## Its actors, in cast order.
func actors() -> Array:
	return _acts.actors()


func _exit_tree() -> void:
	# the Look its flags turned, let go with it
	if _turning:
		feed.turn_look("stage:%d" % get_instance_id(), {})
		_turning = false


## What is at [param at] (pixels of the view the stage is drawn in): `{actor: id}` for the nearest
## actor drawn there, {} for none. What a click on the stage picks. An actor not shown is not there.
func pick(at: Vector2) -> Dictionary:
	if not is_inside_tree():
		return {}
	var local := _drawn_to_view().affine_inverse() * at
	var best := ""
	var best_z := INF
	for id: Variant in _acts.cast:
		var a: Cast.Actor = _acts.cast[id]
		var pr := project_actor(a)
		if pr.is_empty() or a.fade < 0.05:
			continue
		if (pr["center"] as Vector2).distance_to(local) <= float(pr["px"]) and float(pr["z"]) < best_z:
			best = String(id)
			best_z = float(pr["z"])
	return {"actor": best} if not best.is_empty() else {}


## Where a point drawn at [param local] (as [method project_actor] gives one) is in the view, pixels.
func view_point(local: Vector2) -> Vector2:
	return _drawn_to_view() * local


## What drawing goes through to reach the view: the node's place, then [method GhostScene.begin_draw]'s own transform.
func _drawn_to_view() -> Transform2D:
	return get_global_transform_with_canvas() * view.matrix(size)


## Where [param a] is on the screen ([method StageActs.project]); empty if behind the camera.
func project_actor(a: Cast.Actor) -> Dictionary:
	return _acts.project(a, unit())
