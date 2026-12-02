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

var _actors := {}                  # id -> Cast.Actor (insertion-ordered)
var _track: Track = null
var _nominal := 8.0
var _keys: Array = []          # the track's flags, made safe ([StageKeys]): the camera moved at the entry's own time
var _turning := false          # ...and the Look turned by them, to be let go
var _cam0 := {}                # ...from what the entry set it to
var _actor0 := {}              # an actor a key names -> {param: what it was built with}
var _t := 0.0
var _flashes: Array = []           # transient overlays: {actor, k, col}
var _ties: Array = []              # snap ties: {a, b, k}
var _drops: Array = []             # spatter droplets: {p, v (Vector3), r, k} - brief ballistic debris
static var _glow: GradientTexture2D = null   # a flash's light: white at the middle, gone at the edge ([method _glow_texture])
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

	_elastic = clampf(float(spec.get("elastic", 0.0)), 0.0, 0.9)
	var cam: Dictionary = spec.get("camera") if typeof(spec.get("camera")) == TYPE_DICTIONARY else {}
	lens.eye = Storyboard.sample_vec3(cam.get("eye"), rng, Vector3(0, 0, 4.0))
	lens.look = Storyboard.sample_vec3(cam.get("look"), rng, Vector3.ZERO)
	lens.fov = float(Storyboard.sample(cam.get("fov", 48.0), rng))

	for item in spec.get("cast", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var a := Cast.make(String(item.get("kind", "")), rng, item)
		if a != null:
			_actors[a.id] = a
	if typeof(spec.get("track")) == TYPE_DICTIONARY:
		_track = Track.new(spec["track"], rng)
		_nominal = _track.nominal
		_keys = StageKeys.sanitize((spec["track"] as Dictionary).get("keys", []))["keys"]
	_cam0 = {"camera.eye": lens.eye, "camera.look": lens.look, "camera.fov": lens.fov}
	for k in _keys:
		var who := String((k as Dictionary).get("actor", ""))
		if not who.is_empty() and _actors.has(who):
			var param := String((k as Dictionary)["field"]).trim_prefix("actor.")
			if not _actor0.has(who):
				_actor0[who] = {}
			if not (_actor0[who] as Dictionary).has(param):
				_actor0[who][param] = (_actors[who] as Cast.Actor).get_param(param)
	# A stage chooses nothing of its own: it reports what the board chose, so a probe reading
	# params sees that the variety lives in the storyboard and the Cast registry.
	var kinds: Array = []
	for a in _actors.values():
		kinds.append(a.kind)
	return {"cast": kinds, "actors": _actors.keys(), "elastic": _elastic,
		"nominal": _nominal, "carry": morph_in != ""}


## The live actors, for the next stage entry to adopt.
func morph_payload() -> Dictionary:
	return {"actors": _actors}


## Adopt the previous stage's live actors by matching id: the live actor continues wholesale
## (body, identity, verb latches, group members) and only its slot and spec come from this
## entry's cast, so a board can re-stage a carried actor without resetting it.
func begin_morph(from: GhostScene) -> void:
	var p := from.morph_payload()
	if typeof(p.get("actors")) != TYPE_DICTIONARY:
		return
	var carried: Dictionary = p["actors"]
	for id in _actors.keys():
		if not carried.has(id):
			continue
		var fresh: Cast.Actor = _actors[id]
		var old: Cast.Actor = carried[id]
		if old.kind != fresh.kind:
			continue
		old.pos = fresh.pos
		old.home = fresh.home
		old.spec = fresh.spec
		_actors[id] = old
		old.moved_to(self)
		# the fresh one's node (a puppet's, made as this stage was warmed) goes with it, or it stays here unplaced
		if fresh.body is PuppetBody:
			(fresh.body as PuppetBody).free_node()
	# A swarm may continue a carried prism as its lead (cfg `lead: <actor id>`): the live body
	# becomes member 0 and its last screen slot (projected through the old stage's lens) becomes
	# the fly-in origin.
	for a in _actors.values():
		if a is Cast.SwarmActor and carried.has(String(a.spec.get("lead", ""))):
			var old: Cast.Actor = carried[String(a.spec["lead"])]
			var frac := Vector2(0.15, 0.0)
			if from.has_method("project_actor"):
				var pr: Dictionary = from.project_actor(old)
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
			_track.advance(_t, phase_span(_nominal), self, f, delta)
		# The track's flags ([StageKeys]): its keys at the entry's own time, in the track's nominal seconds - a pure function of
		# it
		if not _keys.is_empty():
			var nt := _t * _nominal / maxf(0.05, phase_span(_nominal))
			lens.eye = StageKeys.value_at(_cam0["camera.eye"], _keys, "camera.eye", nt)
			lens.look = StageKeys.value_at(_cam0["camera.look"], _keys, "camera.look", nt)
			lens.fov = StageKeys.value_at(_cam0["camera.fov"], _keys, "camera.fov", nt)
			# ...and an actor's own values, from its first key on (a verb rules them before)
			for who in _actor0:
				for param in _actor0[who]:
					var field := "actor." + String(param)
					if nt >= StageKeys.first_start(_keys, field, String(who)):
						(_actors[who] as Cast.Actor).set_param(String(param),
							float(StageKeys.value_at(float(_actor0[who][param]), _keys, field, nt, String(who))))
			# ...and the Look's dials, from each one's first key on.
			var dials := {}
			for k in _keys:
				var kd: Dictionary = k
				var fil := String(kd.get("actor", ""))
				if String(kd["field"]) == "look" and not dials.has(fil) and nt >= StageKeys.first_start(_keys, "look", fil):
					dials[fil] = float(StageKeys.value_at(feed.look_amount(fil), _keys, "look", nt, fil))
			if not dials.is_empty() or _turning:
				feed.turn_look("stage:%d" % get_instance_id(), dials)
				_turning = not dials.is_empty()
	for a in _actors.values():
		a.update(f, delta, self)
	# Pose locks resolve after every body has advanced, so a locked pair is exact.
	for a in _actors.values():
		var to_id := String(a.state.get("lock_to", ""))
		if to_id != "" and _actors.has(to_id):
			var to: Cast.Actor = _actors[to_id]
			if a.body is PrismBody and to.body is PrismBody:
				(a.body as PrismBody).lock_pose_to(to.body as PrismBody)
	# ...and so do what verbs latch: a formation's places, a righting under way ([method Actions.hold])
	for a in _actors.values():
		Actions.hold(a, delta)
	# puppets drawn as nodes of their own, in depth order, a cartoon's marks over them ([PuppetBody], [CartoonFx])
	PuppetBody.arrange(self, _actors.values(), delta)
	for fl in _flashes:
		fl.k -= delta * 2.4
	_flashes = _flashes.filter(func(x): return x.k > 0.001)
	for tf in _ties:
		tf.k -= delta * 2.6
	_ties = _ties.filter(func(x): return x.k > 0.001)
	for dr in _drops:
		dr.p += dr.v * delta
		dr.v.y -= 1.4 * delta              # a little world gravity - the spatter falls
		dr.k -= delta * 1.5
	_drops = _drops.filter(func(x): return x.k > 0.001)
	queue_redraw()


func _draw() -> void:
	begin_draw()
	lens.prepare()
	var u := unit()
	var items := []
	for a in _actors.values():
		items.append_array(a.draw_items(self, lens, u))
	items.sort_custom(func(x, y): return x.d > y.d)      # far first
	for it in items:
		(it.call as Callable).call()
	# Transient overlays ride on top: form/burst flashes and the phase-lock snap tie.
	for fl in _flashes:
		var pr := project_actor(fl.actor)
		if pr.is_empty():
			continue
		# light, not a disc: a radial falloff in the flash's color, shrinking as it fades, round a small white core
		var col: Color = fl.col
		var glow := _glow_texture()
		var r: float = pr.px * (0.3 + 0.9 * fl.k)
		draw_texture_rect(glow, Rect2(pr.center - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(col.r, col.g, col.b, 0.8 * fl.k))
		var rc: float = pr.px * (0.12 + 0.14 * fl.k)
		draw_texture_rect(glow, Rect2(pr.center - Vector2(rc, rc), Vector2(rc, rc) * 2.0), false, Color(1, 1, 1, 0.85 * fl.k))
	for tf in _ties:
		var pa := project_actor(tf.a)
		var pb := project_actor(tf.b)
		if pa.is_empty() or pb.is_empty():
			continue
		draw_line(pa.center, pb.center, Color(1, 1, 1, 0.5 * tf.k), 2.0, true)
		draw_circle((pa.center + pb.center) * 0.5, u * 0.02 * tf.k, Color(1, 1, 1, 0.7 * tf.k))
	for dr in _drops:
		var pj := lens.project(dr.p)
		if pj.z <= lens.near:
			continue
		var c := Vector2(pj.x, pj.y) * u
		var rr: float = dr.r * lens._focal / maxf(0.1, pj.z) * u
		var dc: Color = dr.col
		draw_circle(c, rr, Color(dc.r, dc.g, dc.b, 0.7 * dr.k))
		draw_circle(c - Vector2(rr, rr) * 0.3, rr * 0.4, Color(1, 1, 1, 0.35 * dr.k))


# The breathing rate of the keyframe clock (see _elastic above). Ambient body life runs on the raw
# delta; only when events land stretches.
func _clock_rate(f: AudioFeatures, delta: float) -> float:
	if _elastic <= 0.0:
		return 1.0
	_e_fast = lerpf(_e_fast, f.energy, 1.0 - exp(-delta / 0.8))
	_e_slow = lerpf(_e_slow, f.energy, 1.0 - exp(-delta / 8.0))
	return clampf(1.0 + _elastic * tanh((_e_fast - _e_slow) * 4.0), 1.0 - _elastic, 1.0 + _elastic)


## The light a flash is drawn with, built once: a radial falloff, white at the middle to clear at the edge, tinted by
## the draw's modulate.
static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_glow = t
	return _glow


## Look up an actor by id (verbs use this to reach their counterparts). Null if absent.
func actor(id: String) -> Cast.Actor:
	return _actors.get(id)


## All actors, in cast order (a span with target "all").
func actors() -> Array:
	return _actors.values()


## A one-shot bright burst overlay on an actor (crystallize's form-flash, the drop).
func flash(a: Cast.Actor, col: Color) -> void:
	_flashes.append({"actor": a, "k": 1.0, "col": col})


## A brief bright tie between two actors (the phase-lock snap).
func tie(a: Cast.Actor, b: Cast.Actor) -> void:
	_ties.append({"a": a, "b": b, "k": 1.0})


## A burst of small ballistic droplets at a world point (the mitosis snap's spatter, the
## crystallization's cold shards). [param col] tints them; default is flesh.
func spatter(p: Vector3, count: int, rng: RandomNumberGenerator,
		col := Color(0.80, 0.72, 0.72)) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var sp := rng.randf_range(0.25, 0.7)
		_drops.append({"p": p, "r": rng.randf_range(0.008, 0.02), "k": 1.0, "col": col,
			"v": Vector3(cos(a) * sp, sin(a) * sp * 0.7 + 0.22, rng.randf_range(-0.1, 0.1))})


func _exit_tree() -> void:
	# the Look its flags turned, let go with it
	if _turning:
		feed.turn_look("stage:%d" % get_instance_id(), {})
		_turning = false


## What is at [param at] (pixels of the view the stage is drawn in): `{actor: id}` for the nearest
## actor drawn there, {} for none. What a click on the stage picks (next/editing.md). An actor not shown is not there.
func pick(at: Vector2) -> Dictionary:
	if not is_inside_tree():
		return {}
	var local := _drawn_to_view().affine_inverse() * at
	var best := ""
	var best_z := INF
	for id in _actors:
		var a: Cast.Actor = _actors[id]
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


## Project an actor's slot to screen: {center: px Vector2, px: perspective size, z}.
## Empty if behind the camera. (The same slot->screen bridge the bodies draw with.)
func project_actor(a: Cast.Actor) -> Dictionary:
	var pj := lens.project(a.pos)
	if pj.z <= lens.near:
		return {}
	return {"center": Vector2(pj.x, pj.y) * unit(),
		"px": a.draw_scale() * lens._focal / maxf(0.1, pj.z) * unit() * 1.15, "z": pj.z}
