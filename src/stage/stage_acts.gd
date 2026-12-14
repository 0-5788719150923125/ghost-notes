extends RefCounted
class_name StageActs

## StageActs - a stage being played, and what its verbs and actors act on: its cast by id, the overlays it draws (flashes,
## ties, drops), the lens it is seen through, the half of the frame its view shows and the scene it is drawn on.
##
## Whoever plays a stage holds one: the stage scene (stage/stage.gd) and the `cast` layer ([CastLayer], a stage among other
## layers). It sets [member scene] and [member lens], brings the cast on ([method enter]), sets [member half] before its
## [Track] advances, then steps the cast ([method step]) and draws it ([method draw]). The track, its [Actions] and the
## [Cast]'s actors read and write it. A test makes one and fills its cast.

static var _glow: GradientTexture2D = null   # a flash's light: white at the middle, gone at the edge ([method _glow_texture])

var cast := {}                     # id -> Cast.Actor, in cast order
var flashes: Array = []            # one-shot bursts on an actor: {actor, k, col}
var ties: Array = []               # snap ties between two actors: {a, b, k}
var drops: Array = []              # spatter droplets: {p, v (Vector3), r, k, col} - brief ballistic debris
var half := Vector2(0.9, 0.5)      # the frame's half-extent its view shows, in unit fractions
var lens: Lens3D = null            # what the stage is seen through
var scene: GhostScene = null       # what the cast is drawn on, and where a cartoon's marks go ([CartoonFx])


## The actor named [param id], or null.
func actor(id: String) -> Cast.Actor:
	return cast.get(id)


## Every actor, in cast order.
func actors() -> Array:
	return cast.values()


## A one-shot bright burst on [param a] (crystallize's form-flash, the drop).
func flash(a: Cast.Actor, col: Color) -> void:
	flashes.append({"actor": a, "k": 1.0, "col": col})


## A brief bright tie between two actors (the phase-lock snap).
func tie(a: Cast.Actor, b: Cast.Actor) -> void:
	ties.append({"a": a, "b": b, "k": 1.0})


## A burst of [param count] small ballistic droplets at world point [param p] (the mitosis snap's spatter, the
## crystallization's cold shards), tinted [param col]; flesh by default.
func spatter(p: Vector3, count: int, rng: RandomNumberGenerator, col := Color(0.80, 0.72, 0.72)) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var sp := rng.randf_range(0.25, 0.7)
		drops.append({"p": p, "r": rng.randf_range(0.008, 0.02), "k": 1.0, "col": col,
			"v": Vector3(cos(a) * sp, sin(a) * sp * 0.7 + 0.22, rng.randf_range(-0.1, 0.1))})


## The frame's half-extent its view shows, in unit fractions ([member half]).
func view_half() -> Vector2:
	return half


## The lens put where [param cam] says (a storyboard's camera, [constant Storyboard.CAMERA]; what it leaves out is the
## default camera's), each range drawn from [param rng].
func place_lens(cam: Variant, rng: RandomNumberGenerator) -> void:
	var said: Dictionary = cam if cam is Dictionary else {}
	lens.eye = Storyboard.sample_vec3(said.get("eye"), rng, Vector3(0, 0, 4.0))
	lens.look = Storyboard.sample_vec3(said.get("look"), rng, Vector3.ZERO)
	lens.fov = float(Storyboard.sample(said.get("fov", 48.0), rng))


## The actors [param rows] (a storyboard's cast) name, made from [param rng] and brought on, in order.
func enter(rows: Array, rng: RandomNumberGenerator) -> void:
	for item: Variant in rows:
		if not item is Dictionary:
			continue
		var a := Cast.make(String((item as Dictionary).get("kind", "")), rng, item)
		if a != null:
			cast[a.id] = a


## The cast a moment [param delta] on, once the track has had its say: each body's own life, then what holds one body to
## another, then the overlays fading.
func step(f: AudioFeatures, delta: float) -> void:
	for a: Cast.Actor in cast.values():
		a.update(f, delta, self)
	# Pose locks resolve after every body has advanced, so a locked pair is exact.
	for a: Cast.Actor in cast.values():
		if a.lock_to != "" and cast.has(a.lock_to):
			var to: Cast.Actor = cast[a.lock_to]
			if a.body is EdgedSolid and to.body is EdgedSolid:
				(a.body as EdgedSolid).lock_pose_to(to.body as EdgedSolid)
	# ...and so do what verbs latch: a formation's places, a righting under way ([method Actions.hold])
	for a: Cast.Actor in cast.values():
		Actions.hold(a, delta)
	# puppets drawn as nodes of their own, in depth order, a cartoon's marks over them ([PuppetBody], [CartoonFx])
	if scene != null:
		PuppetBody.arrange(scene, actors(), delta)
	for dr: Variant in drops:
		dr.p += dr.v * delta
		dr.v.y -= 1.4 * delta              # a little world gravity - the spatter falls
	flashes = _fading(flashes, delta * 2.4)
	ties = _fading(ties, delta * 2.6)
	drops = _fading(drops, delta * 1.5)


## [param overlays] each [param by] fainter, the spent ones gone.
static func _fading(overlays: Array, by: float) -> Array:
	var left: Array = []
	for o: Variant in overlays:
		o.k -= by
		if o.k > 0.001:
			left.append(o)
	return left


## The cast on [param ci] at [param u] pixels a unit, far first, the overlays over it.
func draw(ci: CanvasItem, u: float) -> void:
	lens.prepare()
	var items := []
	for a: Cast.Actor in cast.values():
		items.append_array(a.draw_items(self, lens, u))
	items.sort_custom(func(x: Variant, y: Variant) -> Variant: return x.d > y.d)      # far first
	for it: Variant in items:
		(it.call as Callable).call()
	for fl: Variant in flashes:
		var pr := project(fl.actor, u)
		if pr.is_empty():
			continue
		# light, not a disc: a radial falloff in the flash's color, shrinking as it fades, round a small white core
		var col: Color = fl.col
		var glow := _glow_texture()
		var r: float = pr.px * (0.3 + 0.9 * fl.k)
		ci.draw_texture_rect(glow, Rect2(pr.center - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(col.r, col.g, col.b, 0.8 * fl.k))
		var rc: float = pr.px * (0.12 + 0.14 * fl.k)
		ci.draw_texture_rect(glow, Rect2(pr.center - Vector2(rc, rc), Vector2(rc, rc) * 2.0), false, Color(1, 1, 1, 0.85 * fl.k))
	for tf: Variant in ties:
		var pa := project(tf.a, u)
		var pb := project(tf.b, u)
		if pa.is_empty() or pb.is_empty():
			continue
		ci.draw_line(pa.center, pb.center, Color(1, 1, 1, 0.5 * tf.k), 2.0, true)
		ci.draw_circle((pa.center + pb.center) * 0.5, u * 0.02 * tf.k, Color(1, 1, 1, 0.7 * tf.k))
	for dr: Variant in drops:
		var pj := lens.project(dr.p)
		if pj.z <= lens.near:
			continue
		var c := Vector2(pj.x, pj.y) * u
		var rr: float = dr.r * lens._focal / maxf(0.1, pj.z) * u
		var dc: Color = dr.col
		ci.draw_circle(c, rr, Color(dc.r, dc.g, dc.b, 0.7 * dr.k))
		ci.draw_circle(c - Vector2(rr, rr) * 0.3, rr * 0.4, Color(1, 1, 1, 0.35 * dr.k))


## Where [param a] is on the screen at [param u] pixels a unit: {center: px Vector2, px: perspective size, z}, the same
## bridge the bodies draw through. Empty if behind the camera.
func project(a: Cast.Actor, u: float) -> Dictionary:
	var pj := lens.project(a.pos)
	if pj.z <= lens.near:
		return {}
	return {"center": Vector2(pj.x, pj.y) * u, "px": a.draw_scale() * lens._focal / maxf(0.1, pj.z) * u * 1.15, "z": pj.z}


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
