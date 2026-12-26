extends Node3D
class_name LivingFigures

## LivingFigures - figures that do things where a distribution's row stood them: an animal asleep on a deck, one licking a paw, a
## man leaning on a wall and gone again. A row's `acts` ([constant SCHEMA]) names the figure, a file of data/living/ ([constant
## FIGURE]), and what its copies do; each goes from one act to the next in an order and at times of its own.
##
## A FIGURE is joints where they are as it stands, a skin modeled over them (`sculpt` strokes that bend with the joints near
## them), and what is worn (parts fixed to one joint each). A POSE is the same joints where they are in it: each piece is turned
## the way its joints lie, its length kept, so a pose is drawn and never an angle worked out. An ACT is a pose, or several gone
## through, with small MOVES over it: a breath, a tail, the legs of a walk.
##
## Or it is one of the figure tools' ([MadeFigure]), `made` as they write one: its poses and what it does are then its class's.
## One kept on the library's figures shelf is a figure here by its name there.
##
## A row that goes about ([Movers], a routine that travels) is drawn by instancing, however many there are: its figure's walk is
## worked once as a picture of its bones ([Gait]) and the shader has each copy at its own place in it.
##
## A pure function of the show's clock and the seed: nothing is kept from frame to frame. One mesh to a figure, shared by its
## copies.
##
## Use: [method of] on a worker with the row as it was placed; [method tick] every frame with the show's clock.
##
## Test: tests/world/living_figures_unit.gd.

const FOLDER := "res://data/living/"
const SHADER := preload("res://shaders/living_figure.gdshader")
const GHOST := preload("res://shaders/living_ghost.gdshader")
## How many moments of a walk are kept ([Gait]).
const MOMENTS := 24
## How many times round its walk is kept for before it comes to the first again, no two alike above the hips ([method _loosened]).
const ROUNDS := 5
const MOST := 60
## What one kept on the library's figures shelf is one of: its poses and what it does.
const MADE := "made_person"
## How long one goes from a pose to the next, and how long one takes to slide in and out of sight (s).
const EASE := 1.6
const SLIDE := 0.9
## How long a copy's acts are worked out for (s): past it they begin again.
const LONG := 900.0
## How far off one is still moved, in its own heights.
const NEAR := 160.0
## How near the camera is when it is noticed wholly and when not at all, in heights of the one who does; and how far a neck turns,
## aside and up or down (radians).
const NOTICE := Vector2(4.0, 14.0)
const NECK := Vector2(1.15, 0.6)

const SCHEMA := {"type": "record", "blurb": "For a row whose copies are living figures that do things, its one member `figure_room` standing in for them: each 1 high and wide as `size` says.", "fields": {
	"figure": {"type": "key", "required": true, "blurb": "Who they are."},
	"with": {"type": "list", "of": {"type": "key"}, "default": [],
		"blurb": "For a row that goes about: who walks beside each, a figure each, at the same pace all the way: two people out together."},
	"company": {"type": "fraction", "default": 1.0, "blurb": "`with`: how many of them have that company; the rest walk alone."},
	"does": {"type": "data",
		"blurb": "What they do, `{act: how often}`: each copy goes from one to another of these. Left out: the figure's own."},
	"each": {"type": "vec2", "default": [14.0, 40.0], "blurb": "How long one keeps at an act, the least and the most (s)."},
	"in_step": {"type": "toggle", "default": false, "blurb": "Whether they all do the first act of `does` on one beat, over and over, each `apart` behind the one before: machines, not creatures."},
	"apart": {"type": "fraction", "default": 0.0, "blurb": "`in_step`: how much of the act each is behind the one before it."},
	"ghost": {"type": "fraction", "default": 0.0, "blurb": "How much of a ghost each is: 0 solid, 1 a pale light at its edges, seen through, gone from the knees down and now and then altogether."},
	"roams": {"type": "centimeters", "max": 400.0, "default": 0.0,
		"blurb": "How wide a round one walks when it walks, back to its own place (m; 0: it never leaves it)."},
	"notices": {"type": "fraction", "default": 0.0, "blurb": "How much one notices the camera when it comes near: 0 not at all, as if nobody were watching; 0.5 a glance aside; 1 its head turned full to it as it passes."},
	"shown": {"type": "list", "of": {"type": "vec2"}, "default": [], "blurb": "When they are there to be seen, [from, to] each in shares of the show, the first copy the first one and so on: for one somebody may or may not notice. None: always."},
	"slides": {"type": "vec3", "length": true, "default": [0.0, 0.0, 0.0], "blurb": "Where one comes out from as it is first seen and goes back to, from its place (m: to its left, up, forward): from behind a tree."}}}

const FIGURE := {"type": "record", "fields": {
	"label": {"type": "text", "required": true},
	"blurb": {"type": "text", "default": ""},
	"is": {"type": "key", "default": "",
		"blurb": "Another figure it is one of: its joints, poses and acts, and its skin under this one's."},
	"joints": {"type": "data", "blurb": "`{name: [parent, x, y, z]}` as it stands (m, +z the way it faces), parents first; one named *_r has its other side made. A name no piece hangs from ends the one before it."},
	"skin": {"type": "data", "default": [],
		"blurb": "Its skin, a `sculpt` each: `{strokes, blend, fine, mirror, color, give, tip, spots: [{at, r, color}]}`."},
	"made": {"type": "data", "default": {},
		"blurb": "A 3D figure it is, as the figure tools write one (its joints and pieces), in place of `joints`, `skin` and `worn`."},
	"colors": {"type": "data", "default": {}, "blurb": "`made`: pieces of it in another color, `{piece: \"#rrggbb\"}`."},
	"without": {"type": "list", "of": {"type": "key"}, "default": [], "blurb": "`made`: pieces of it left out."},
	"worn": {"type": "data", "default": [],
		"blurb": "Parts fixed to a joint: `{joint, color, gloss, mirror, part: a prop's part}`."},
	"poses": {"type": "data", "default": {},
		"blurb": "`{name: {joint: [x, y, z], roll: degrees, lift: m}}`: only the joints that are elsewhere than as it stands."},
	"acts": {"type": "data", "default": {}, "blurb": "`{name: {poses: [...], every: s, goes: m/s, moves: [{joint, by: [x, y, z] degrees, every: s, at: 0-1, rests: 0-1}]}}`. One of a figure that is `made` may be a `take`, an action of data/figures/actions.json gone round and round, by its `seed`."},
	"does": {"type": "data", "default": {}, "blurb": "What it does where a row does not say, `{act: how often}`."}}}


## A figure ready to act: its bones, its mesh, its poses as turns of each bone.
class Figure:
	extends RefCounted
	var names := PackedStringArray()
	var parent := PackedInt32Array()
	var rest := PackedVector3Array()       # each joint as it stands (m)
	var poses := {}                        # name -> [the first joint's place (m), each bone's own turn]
	var acts := {}                         # name -> Doing
	var mesh: ArrayMesh = null
	var tall := 1.0


## One act, worked: its poses, how long it takes through them, how fast it goes, its moves.
class Doing:
	extends RefCounted
	var poses: Array = []
	var every := 0.0
	var goes := 0.0
	var even := false                      # its poses are moments of one move, gone through without easing at each
	var joint := PackedInt32Array()
	var axis := PackedVector3Array()
	var by := PackedFloat32Array()
	var beat := PackedVector3Array()       # how long, where in it it begins, how much of it it rests

	func on_the_spot() -> Doing:
		var out := Doing.new()
		out.poses = poses
		out.every = every
		out.even = even
		out.joint = joint
		out.axis = axis
		out.by = by
		out.beat = beat
		return out


## A figure's walk for a crowd of them: its whole skin as one mesh whose points know their bones, and the bones at each moment of
## it.
class Gait:
	extends RefCounted
	var mesh: ArrayMesh = null
	var picture: Texture2D = null
	var frames := 0
	var goes := 1.0                        # how far one as made goes in a cycle of it (m)
	var tall := 1.0
	var surface := []
	var image: Image = null
	## Whether every face is one bone's, as a machine's are: each bone's are then made fewer by themselves, or a face would come
	## to stretch from one leg to the next.
	var rigid := false

	## Its skin with no more than about [param most] triangles: what a crowd is drawn with.
	func fewer(most: int) -> ArrayMesh:
		var arrays: Array = (surface[1] as Array).duplicate()
		var all := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		if all.size() <= most * 3:
			return mesh
		if rigid:
			return _fewer_each(arrays, all, float(most * 3) / all.size())
		var made := ImporterMesh.new()
		made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", int(surface[2]))
		made.generate_lods(60.0, 25.0, [])
		for k in made.get_surface_lod_count(0):
			# (past a point the next simpler one is a splinter)
			if made.get_surface_lod_indices(0, k).size() * 2 < most * 3:
				break
			arrays[Mesh.ARRAY_INDEX] = made.get_surface_lod_indices(0, k)
			if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= most * 3:
				break
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, int(surface[2]))
		MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, int(surface[2])])
		return out

	func _only(arrays: Array, idx: PackedInt32Array) -> Array:
		var own := []
		own.resize(Mesh.ARRAY_MAX)
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var index := PackedInt32Array()
		for i in idx:
			index.append(verts.size())
			verts.append((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i])
			normals.append((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i])
		own[Mesh.ARRAY_VERTEX] = verts
		own[Mesh.ARRAY_NORMAL] = normals
		own[Mesh.ARRAY_INDEX] = index
		return own

	func _fewer_each(arrays: Array, all: PackedInt32Array, share: float) -> ArrayMesh:
		var of: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
		var by := {}
		for t in range(0, all.size(), 3):
			var b := int(of[all[t] * 4])
			var mine: PackedInt32Array = by.get(b, PackedInt32Array())
			mine.append_array(all.slice(t, t + 3))
			by[b] = mine
		var kept := PackedInt32Array()
		for b: int in by:
			var idx: PackedInt32Array = by[b]
			# (its points alone, or one of another bone's lying on one of its own is taken for it)
			var own := _only(arrays, idx)
			var made := ImporterMesh.new()
			made.add_surface(Mesh.PRIMITIVE_TRIANGLES, own)
			made.generate_lods(60.0, 25.0, [])
			var best := idx
			for k in made.get_surface_lod_count(0):
				var next := PackedInt32Array()
				for i in made.get_surface_lod_indices(0, k):
					next.append(idx[i])
				if next.size() < maxf(idx.size() * share * 0.6, 36.0):
					break
				best = next
				if next.size() <= idx.size() * share:
					break
			kept.append_array(best)
		arrays[Mesh.ARRAY_INDEX] = kept
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, int(surface[2]))
		MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, int(surface[2])])
		return out


## One copy: what it does when.
class Player:
	extends RefCounted
	var bones: Skeleton3D = null
	var home := Transform3D.IDENTITY
	var size := 1.0
	var from := PackedFloat32Array()
	var acts: Array[Doing] = []
	var seed := 0.0
	var shown := Vector2(0.0, 1.0)
	var stepped := false                   # (its first act over and over, so far behind the beat)
	var behind := 0.0

	func in_step(by: float) -> void:
		stepped = true
		behind = by


static var _own := {}                  # a figure that is in no file, by the name it was given ([method own])
static var _figures := {}
static var _gaits := {}
static var _lock := Mutex.new()

var _who: Figure = null
var _players: Array[Player] = []
var _roams := 0.0
var _notices := 0.0
var _head := -1
var _slides := Vector3.ZERO
var _ghost: ShaderMaterial = null


## The copies [param p] of row [param row], acting; null where it names no figure there is.
## Every one of them moved by [param by] (in the place's own space, round its own spot for a turn), at once and nothing built
## again: a standing agent's spot or turn changed by hand ([method DistributedPart._moved_standing]).
func moved(by: Transform3D) -> void:
	for pl in _players:
		pl.home = Transform3D(by.basis * pl.home.basis, pl.home.origin + by.origin)
		pl.bones.transform = pl.home * Transform3D(Basis.from_scale(Vector3.ONE * pl.size), Vector3.ZERO)


static func of(p: Distribution.Placed, row: Dictionary, seed: int) -> LivingFigures:
	var d: Dictionary = Schema.filled(row["acts"], SCHEMA)
	var who := figure(String(d["figure"]))
	if who == null:
		return null
	var out := LivingFigures.new()
	out.name = "%s acting" % p.key
	out._who = who
	out._roams = float(d["roams"]) * 0.01
	out._notices = float(d["notices"])
	out._head = who.names.find("head")
	if float(d["ghost"]) > 0.0:
		out._ghost = ShaderMaterial.new()
		out._ghost.shader = GHOST
		out._ghost.set_shader_parameter("how_ghostly", float(d["ghost"]))
		out._ghost.set_shader_parameter("tall", who.tall)
	var beats: Array = [bool(d["in_step"]), float(d["apart"])]
	var slides: Array = d["slides"]
	out._slides = Vector3(float(slides[0]), float(slides[1]), float(slides[2])) * 0.01
	var does: Dictionary = d["does"] if d["does"] is Dictionary and not (d["does"] as Dictionary).is_empty() \
		else _raw(String(d["figure"]))["does"]
	var each: Array = d["each"]
	var shown: Array = d["shown"]
	var n := 0
	for vk: String in p.copies:
		var copies: InstancedProps.Copies = p.copies[vk]
		for k in copies.count():
			if n >= MOST or not shown.is_empty() and n >= shown.size():
				break
			out._play(copies.xforms[k], copies.tint[k] if k < copies.tint.size() else Color.WHITE, does,
				Vector2(float(each[0]), float(each[1])), shown[n] if not shown.is_empty() else [0.0, 1.0], hash([seed, p.key, n]))
			if beats[0] and not out._players.is_empty():
				out._players[-1].in_step(float(beats[1]) * n)
			n += 1
	return out


func _play(at: Transform3D, tint: Color, does: Dictionary, each: Vector2, shown: Array, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var pl := Player.new()
	pl.size = at.basis.get_scale().y
	pl.home = Transform3D(at.basis.orthonormalized(), at.origin)
	pl.seed = r.randf() * 100.0
	pl.shown = Vector2(float(shown[0]), float(shown[1]))
	var can := PackedStringArray()
	var weigh := PackedFloat32Array()
	for k: String in does:
		if _who.acts.has(k) and ((_who.acts[k] as Doing).goes <= 0.0 or _roams > 0.0 or pl.shown != Vector2(0.0, 1.0)):
			can.append(k)
			weigh.append(float(does[k]))
	var t := 0.0
	while t < LONG and not can.is_empty():
		var act: Doing = _who.acts[can[r.rand_weighted(weigh)]]
		pl.from.append(t)
		pl.acts.append(act)
		# (one that goes round is done when it is home again)
		t += TAU * _roams * 0.5 / maxf(act.goes * pl.size * 0.01, 1e-4) if act.goes > 0.0 and _roams > 0.0 \
			else r.randf_range(each.x, each.y)
	if pl.acts.is_empty():
		return
	pl.bones = Skeleton3D.new()
	for i in _who.names.size():
		pl.bones.add_bone(_who.names[i])
	for i in _who.names.size():
		var up := _who.parent[i]
		pl.bones.set_bone_parent(i, up)
		pl.bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, _who.rest[i] - (_who.rest[up] if up >= 0 else Vector3.ZERO)))
	pl.bones.reset_bone_poses()
	var skin := MeshInstance3D.new()
	skin.mesh = _who.mesh
	skin.set_instance_shader_parameter("tint", tint)
	if _ghost != null:
		skin.material_override = _ghost
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skin.set_instance_shader_parameter("its_own", fposmod(pl.seed, 1.0))
	skin.extra_cull_margin = _who.tall
	pl.bones.add_child(skin)
	skin.skeleton = NodePath("..")
	# (one too far off to be moved still stands in its place)
	pl.bones.transform = pl.home * Transform3D(Basis.from_scale(Vector3.ONE * pl.size), Vector3.ZERO)
	add_child(pl.bones)
	_players.append(pl)


## Where everyone is at [param t] seconds into the show, [param share] of the way through it, seen from [param eye].
func tick(t: float, share: float, eye: Vector3, length: float) -> void:
	for pl in _players:
		var there := share >= pl.shown.x and share <= pl.shown.y
		pl.bones.visible = there
		if there and eye.distance_to(pl.home.origin) < _who.tall * pl.size * NEAR:
			_stand(pl, t, length)
			if _notices > 0.0 and _head >= 0:
				_notice(pl, eye)


# One's head turned to the camera at [param eye] as far as it notices it and a neck goes: more the nearer it is, and none to one
# behind its back.
func _notice(pl: Player, eye: Vector3) -> void:
	var body := pl.bones.transform
	var to := (body.affine_inverse() * eye) - pl.bones.get_bone_global_pose(_head).origin
	var aside := atan2(to.x, to.z)
	var up := atan2(to.y, Vector2(to.x, to.z).length())
	var near := 1.0 - smoothstep(NOTICE.x, NOTICE.y, eye.distance_to(body.origin) / (_who.tall * pl.size))
	var much := _notices * near * (1.0 - smoothstep(NECK.x, PI, absf(aside)))
	if much <= 0.0:
		return
	var turned := Quaternion(Vector3.UP, clampf(aside, -NECK.x, NECK.x)) * Quaternion(Vector3.RIGHT, -clampf(up, -NECK.y, NECK.y))
	# (from the way the body faces, whatever its own joints do under it)
	var above := _who.parent[_head]
	var base := pl.bones.get_bone_global_pose(above).basis.get_rotation_quaternion() if above >= 0 else Quaternion.IDENTITY
	pl.bones.set_bone_pose_rotation(_head, pl.bones.get_bone_pose_rotation(_head).slerp(base.inverse() * turned, much))


func _stand(pl: Player, t: float, length: float) -> void:
	var now := fposmod(t, LONG)
	var i := pl.from.bsearch(now, false) - 1 if not pl.stepped else 0
	var act := pl.acts[i]
	var since := now - pl.from[i] if not pl.stepped else t - pl.behind * act.every + act.every
	var k := smoothstep(0.0, EASE, since) if i > 0 else 1.0
	var place := pl.home
	var brief := pl.shown != Vector2(0.0, 1.0)
	if brief:
		var left := minf(t - pl.shown.x * length, pl.shown.y * length - t)
		if act.goes > 0.0:
			# passing by, over its place halfway
			place.origin += place.basis.z * (t - (pl.shown.x + pl.shown.y) * 0.5 * length) * act.goes * pl.size * 0.01
		else:
			place.origin += place.basis * _slides * (1.0 - smoothstep(0.0, SLIDE, left))
	elif act.goes > 0.0:
		if not pl.stepped:
			since = _ambled(since, pl.seed)
		var round_by := since * act.goes * pl.size * 0.01 / (_roams * 0.5)
		place = place * Transform3D(Basis(Vector3.UP, round_by), Vector3(1.0 - cos(round_by), 0.0, sin(round_by)) * _roams * 0.5)
	place.basis = place.basis * Basis.from_scale(Vector3.ONE * pl.size)
	pl.bones.transform = place
	var one := _at(act, since)
	var past := now - pl.from[i - 1] if k < 1.0 else 0.0
	var two := one
	if k < 1.0:
		two = _at(pl.acts[i - 1], _ambled(past, pl.seed) if pl.acts[i - 1].goes > 0.0 and not brief else past)
	pl.bones.set_bone_pose_position(0, (two[0] as Vector3).lerp(one[0], k))
	var turns: Array[Quaternion] = one[1]
	var before: Array[Quaternion] = two[1]
	for b in turns.size():
		pl.bones.set_bone_pose_rotation(b, before[b].slerp(turns[b], k) if k < 1.0 else turns[b])
	for m in act.joint.size():
		var beat := act.beat[m]
		var u := fposmod((since if pl.stepped else t + pl.seed) / beat.x + beat.y, 1.0)
		u = u / maxf(1.0 - beat.z, 0.01)
		if u < 1.0:
			var b := act.joint[m]
			pl.bones.set_bone_pose_rotation(b, pl.bones.get_bone_pose_rotation(b)
				* Quaternion(act.axis[m], act.by[m] * k * sin(u * TAU)))


# Act `act` so long into it: where its first joint is and how each bone is turned.
static func _at(act: Doing, since: float) -> Array:
	if act.poses.size() == 1:
		return act.poses[0]
	var u := fposmod(since / act.every, 1.0) * act.poses.size()
	var i := int(u) % act.poses.size()
	var f := u - floorf(u) if act.even or act.goes > 0.0 else smoothstep(0.0, 1.0, u - floorf(u))
	var a: Array = act.poses[i]
	var b: Array = act.poses[(i + 1) % act.poses.size()]
	var turns: Array[Quaternion] = []
	var from: Array[Quaternion] = a[1]
	var to: Array[Quaternion] = b[1]
	if act.goes > 0.0 and not act.even:
		# (what goes on from one pose to the next passes through each with no halt at it, and no corner)
		var before: Array = act.poses[posmod(i - 1, act.poses.size())]
		var after: Array = act.poses[(i + 2) % act.poses.size()]
		for j in from.size():
			turns.append(from[j].spherical_cubic_interpolate(to[j], before[1][j], after[1][j], f).normalized())
		return [(a[0] as Vector3).cubic_interpolate(b[0], before[0], after[0], f), turns]
	for j in from.size():
		turns.append(from[j].slerp(to[j], f))
	return [(a[0] as Vector3).lerp(b[0], f), turns]


# How long into a walk one is, `since` seconds after it began it: never at quite one pace, each by its own `seed`. Where it has
# come to and its legs both go by this, so no foot slides.
static func _ambled(since: float, seed: float) -> float:
	return since + 0.2 * (sin(since * 0.7 + seed) - sin(seed)) + 0.08 * (sin(since * 1.7 + seed * 3.0) - sin(seed * 3.0))


# --- the figures ---------------------------------------------------------------------------------


## Every figure there is, as a writer is told them: `{key, blurb, acts}` each.
static func told() -> Array:
	var out: Array = []
	for f in ResourceLoader.list_directory(FOLDER):
		if f.get_extension() == "json":
			var d := _raw(f.get_basename())
			# (one with no skin is what others are made on)
			if (d["skin"] as Array).is_empty() and (d["worn"] as Array).is_empty() and (d["made"] as Dictionary).is_empty():
				continue
			out.append({"key": f.get_basename(), "blurb": d["blurb"],
				"acts": ", ".join(PackedStringArray((d["acts"] as Dictionary).keys()))})
	return out


## What is wrong with [param said], a row's `acts`, told as [param where].
static func problems(said: Variant, where: String) -> PackedStringArray:
	var out := Schema.problems(said, SCHEMA, where)
	if not out.is_empty() or not said is Dictionary:
		return out
	var key := String((said as Dictionary).get("figure", ""))
	for k: String in [key] + ((said as Dictionary).get("with", []) as Array):
		if not known(k):
			out.append("%s: there is no figure \"%s\" (%s)" % [where, k, ", ".join(PackedStringArray(told().map(
				func(d: Dictionary) -> String: return d["key"])))])
	if not out.is_empty():
		return out
	var acts: Dictionary = _raw(key)["acts"]
	for a: Variant in DataPath.record((said as Dictionary).get("does")):
		if not acts.has(a):
			out.append("%s.does: a %s does not know \"%s\" (%s)" % [where, key, a, ", ".join(PackedStringArray(acts.keys()))])
	return out


## The name a figure an episode has of its own goes by ([LivingDesign]): [param kept] is `{from, text}`, the figure it was redrawn
## from and what it is now, as text, for what is kept as JSON loses the order its joints are in. The same one has the same name.
static func own(kept: Dictionary) -> String:
	var from := String(kept.get("from", ""))
	var text := String(kept.get("text", ""))
	var key := "own-" + (from + "\n" + text).sha256_text().left(16)
	if _owned(key).is_empty():
		var spec := DataPath.record(JSON.parse_string(text))
		# (one that is no figure of its own is the one it came from, changed)
		spec["is"] = "" if spec.has("joints") else from
		_lock.lock()
		_own[key] = spec
		_lock.unlock()
	return key


static func _owned(key: String) -> Dictionary:
	_lock.lock()
	var got: Dictionary = _own.get(key, {})
	_lock.unlock()
	return got


## Figure [param key] as its file writes it, what it is one of laid under it.
static func said(key: String) -> Dictionary:
	return _raw(key)


## One of figure [param key] by itself, doing all it does on the spot ([method tick]).
static func alone(key: String) -> LivingFigures:
	var out := LivingFigures.new()
	out._who = figure(key)
	var does := {}
	for k: String in out._who.acts:
		does[k] = maxf(float((_raw(key)["does"] as Dictionary).get(k, 0.5)), 0.1)
	# (one that walks is let, and then goes nowhere)
	out._roams = 1.0
	out._play(Transform3D.IDENTITY, Color.WHITE, does, Vector2(4.0, 8.0), [0.0, 1.0], 7)
	for pl in out._players:
		for i in pl.acts.size():
			if pl.acts[i].goes > 0.0:
				pl.acts[i] = pl.acts[i].on_the_spot()
	return out


## Whether there is a figure [param key]: a file of data/living/, one kept on the library's figures shelf, or an episode's own.
static func known(key: String) -> bool:
	return not _owned(key).is_empty() or _filed(key) or not FigureLibrary.spec_of(key).is_empty()


static func _filed(key: String) -> bool:
	return ResourceLoader.exists(FOLDER + key + ".json") or FileAccess.file_exists(FOLDER + key + ".json")


# Figure `key`'s file, what it is one of laid under it; one kept on the shelf is one of [constant MADE].
static func _raw(key: String) -> Dictionary:
	var mine := _owned(key)
	var said: Dictionary = mine if not mine.is_empty() else DataPath.record(Files.json(FOLDER + key + ".json")) if _filed(key) \
		else {"label": key, "is": MADE, "made": FigureLibrary.spec_of(key), "folder": FigureLibrary.folder_of(key)}
	var d: Dictionary = Schema.filled(said, FIGURE)
	if String(d["is"]).is_empty():
		return d
	var under := _raw(String(d["is"])).duplicate()
	for k: String in ["skin", "worn"]:
		under[k] = (under[k] as Array) + (d[k] as Array)
	for k: String in ["poses", "acts", "colors"]:
		under[k] = (under[k] as Dictionary).merged(d[k] as Dictionary, true)
	under["without"] = (under["without"] as Array) + (d["without"] as Array)
	if not (d["made"] as Dictionary).is_empty():
		under["made"] = d["made"]
		under["folder"] = d.get("folder", "")
	for k: String in ["label", "blurb"]:
		under[k] = d[k]
	if not (d["does"] as Dictionary).is_empty():
		under["does"] = d["does"]
	return under


## Figure [param key], built once; null for none.
static func figure(key: String) -> Figure:
	_lock.lock()
	var got: Figure = _figures.get(key)
	_lock.unlock()
	if got != null or not known(key):
		return got
	var said := _raw(key)
	got = _built(said) if (said["made"] as Dictionary).is_empty() else MadeFigure.built(said)
	_lock.lock()
	_figures[key] = got
	_lock.unlock()
	return got


static func _built(d: Dictionary) -> Figure:
	var out := Figure.new()
	var joints := _both(d["joints"])
	for nm: String in joints:
		var j: Array = joints[nm]
		out.names.append(nm)
		out.parent.append(out.names.find(String(j[0])))
		out.rest.append(Vector3(float(j[1]), float(j[2]), float(j[3])) * 0.01)
		out.tall = maxf(out.tall if out.names.size() > 1 else 0.0, out.rest[-1].y)
	for nm: String in d["poses"]:
		out.poses[nm] = _posed(out, d["poses"][nm])
	out.poses["stand"] = out.poses.get("stand", _posed(out, {}))
	for nm: String in d["acts"]:
		out.acts[nm] = doing(out, d["acts"][nm])
	out.mesh = simpler_far_off(_skinned(out, d))
	return out


## Act [param a] as a figure's file writes one, of figure [param who], whose poses are worked.
static func doing(who: Figure, a: Dictionary) -> Doing:
	var act := Doing.new()
	for ps: Variant in a.get("poses", ["stand"]):
		act.poses.append(who.poses[String(ps)])
	act.every = maxf(float(a.get("every", 4.0)), 0.1)
	act.goes = float(a.get("goes", 0.0))
	for m: Dictionary in a.get("moves", []):
		var by: Array = m["by"]
		var turn := Vector3(float(by[0]), float(by[1]), float(by[2]))
		act.joint.append(who.names.find(String(m["joint"])))
		act.axis.append(turn.normalized())
		act.by.append(deg_to_rad(turn.length()))
		act.beat.append(Vector3(maxf(float(m.get("every", 4.0)), 0.05), float(m.get("at", 0.0)), float(m.get("rests", 0.0))))
	return act


## Figure [param key]'s walk - the first of its acts that goes anywhere - worked once; null where it has none.
static func gait(key: String) -> Gait:
	_lock.lock()
	var got: Gait = _gaits.get(key)
	_lock.unlock()
	var who := figure(key) if got == null else null
	for nm: String in who.acts if who != null else {}:
		var act: Doing = who.acts[nm]
		if act.goes > 0.0 and got == null:
			got = _walked(who, act)
			_lock.lock()
			_gaits[key] = got
			_lock.unlock()
	# (told every time: whoever keeps what a build made asks what it was made of, and forgets as the build ends)
	if got != null:
		MadeOf.tell(got.mesh, got.surface)
		MadeOf.tell(got.picture, got.image)
	return got


## What figure [param key] is made of, as a short digest: what is kept of a place with one in it is kept for this one.
static func digest(key: String) -> String:
	if key.is_empty() or not known(key):
		return ""
	var said := _raw(key)
	var takes: Array = (said["acts"] as Dictionary).values().map(func(a: Dictionary) -> Dictionary:
		return FigureActions.row_of(String(a["take"])) if a.has("take") else {})
	return JSON.stringify([said, takes]).sha256_text().left(12)


## ...and what all of a row's [param acts] are made of, whoever walks beside them too.
static func digest_of(acts: Dictionary) -> String:
	var out := PackedStringArray([digest(String(acts.get("figure", "")))])
	for k: Variant in acts.get("with", []):
		out.append(digest(String(k)))
	return " ".join(out)


# The turns of a walk, loosened as people are: the chest swaying, a look to one side now and then, an arm that swings a little
# more and then a little less. `slow` is how far on it is of all its rounds (TAU the whole). Nothing under the chest is touched,
# so no foot slides.
static func _loosened(who: Figure, turns: Array[Quaternion], slow: float) -> void:
	for i in who.names.size():
		var side := -1.0 if who.names[i].ends_with("_r") else 1.0
		match who.names[i].trim_suffix("_l").trim_suffix("_r"):
			"chest":
				turns[i] *= Quaternion.from_euler(Vector3(0.018 * sin(slow * 2.0 + 0.7), 0.05 * sin(slow * 3.0), 0.026 * sin(slow
					+ 1.9)))
			"head":
				var looks := smoothstep(0.35, 0.9, sin(slow + 0.6)) * 0.42 - smoothstep(0.6, 0.95, sin(slow * 2.0 + 3.4)) * 0.24
				turns[i] *= Quaternion.from_euler(Vector3(0.04 * sin(slow * 2.0 + 2.2), looks, 0.03 * sin(slow * 3.0 + 1.0)))
			"upper_arm", "forearm":
				var much := 0.16 * sin(slow * 2.0 + side * 1.3) + 0.08 * sin(slow * 3.0 + side)
				turns[i] = Quaternion.IDENTITY.slerpni(turns[i], 0.9 + much)


static func _walked(who: Figure, act: Doing) -> Gait:
	var out := Gait.new()
	out.frames = MOMENTS * ROUNDS
	out.goes = act.goes * 0.01 * act.every * ROUNDS
	out.tall = who.tall
	var n := who.names.size()
	var img := Image.create_empty(n * 3, out.frames, false, Image.FORMAT_RGBAF)
	for f in out.frames:
		var at := float(f % MOMENTS) / MOMENTS * act.every
		var now := _at(act, at)
		var turns: Array[Quaternion] = now[1]
		turns = turns.duplicate()
		for m in act.joint.size():
			turns[act.joint[m]] *= Quaternion(act.axis[m], act.by[m] * sin((at / act.beat[m].x + act.beat[m].y) * TAU))
		_loosened(who, turns, float(f) / out.frames * TAU)
		var whole: Array[Transform3D] = []
		for i in n:
			var up := who.parent[i]
			var own := Transform3D(Basis(turns[i]), (now[0] as Vector3) if up < 0 else who.rest[i] - who.rest[up])
			whole.append(own if up < 0 else whole[up] * own)
			var moved := whole[i] * Transform3D(Basis.IDENTITY, -who.rest[i])
			for k in 3:
				var row := Vector3(moved.basis.x[k], moved.basis.y[k], moved.basis.z[k])
				img.set_pixel(i * 3 + k, f, Color(row.x, row.y, row.z, moved.origin[k]))
	out.picture = ImageTexture.create_from_image(img)
	out.image = img
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var own := PackedFloat32Array()
	var bones := PackedFloat32Array()
	var much := PackedFloat32Array()
	var index := PackedInt32Array()
	for s in who.mesh.get_surface_count():
		var a := MadeOf.arrays(who.mesh, s)
		var first := verts.size()
		verts.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		var glow := float((who.mesh.surface_get_material(s) as ShaderMaterial).get_shader_parameter("glow"))
		for c: Color in a[Mesh.ARRAY_COLOR]:
			var srgb := c.linear_to_srgb()
			own.append_array(PackedFloat32Array([srgb.r, srgb.g, srgb.b, glow]))
		for b: int in a[Mesh.ARRAY_BONES]:
			bones.append(float(b))
		much.append_array(PackedFloat32Array(Array(a[Mesh.ARRAY_WEIGHTS])))
		for i: int in a[Mesh.ARRAY_INDEX]:
			index.append(first + i)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_CUSTOM0] = own
	arrays[Mesh.ARRAY_CUSTOM1] = bones
	arrays[Mesh.ARRAY_CUSTOM2] = much
	arrays[Mesh.ARRAY_INDEX] = index
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT \
		| Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	out.mesh = ArrayMesh.new()
	out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	out.surface = [Mesh.PRIMITIVE_TRIANGLES, arrays, flags]
	return out


# The joints `said` with the other side of each that has one.
static func _both(said: Dictionary) -> Dictionary:
	var out := {}
	for nm: String in said:
		var j: Array = said[nm]
		out[nm] = j
		if nm.ends_with("_r"):
			out[nm.trim_suffix("_r") + "_l"] = [String(j[0]).trim_suffix("_r") + "_l" if String(j[0]).ends_with("_r") else j[0],
				-float(j[1]), j[2], j[3]]
	return out


# Pose `said`: the first joint's place and each bone's turn in its parent's. A bone lies the way to the joint that goes on from
# it.
static func _posed(who: Figure, said: Dictionary) -> Array:
	var at := who.rest.duplicate()
	for i in who.names.size():
		var nm := who.names[i]
		var side := nm.trim_suffix("_l") + "_r"
		if said.has(nm):
			at[i] = _v(said[nm])
		elif nm.ends_with("_l") and said.has(side):
			at[i] = _v(said[side]) * Vector3(-1.0, 1.0, 1.0)
	var all := Quaternion(Vector3.BACK, deg_to_rad(float(said.get("roll", 0.0))))
	var lift := Vector3(0.0, float(said.get("lift", 0.0)) * 0.01, 0.0)
	var whole: Array[Quaternion] = []
	var own: Array[Quaternion] = []
	for i in who.names.size():
		var on := _next(who, i)
		var up := who.parent[i]
		var turn := whole[up] if up >= 0 else Quaternion.IDENTITY
		if on >= 0:
			# (from how what it hangs from lies: only so much more as it needs)
			var was := (turn * (who.rest[on] - who.rest[i])).normalized()
			turn = Quaternion(was, (at[on] - at[i]).normalized()) * turn
		whole.append(turn)
		own.append((whole[up].inverse() * turn).normalized() if up >= 0 else (all * turn).normalized())
	return [all * at[0] + lift, own]


static func _next(who: Figure, i: int) -> int:
	for j in range(i + 1, who.names.size()):
		if who.parent[j] == i:
			return j
	return -1


static func _v(a: Variant) -> Vector3:
	var p: Array = a
	return Vector3(float(p[0]), float(p[1]), float(p[2])) * 0.01


# One mesh of its skin and all it wears, every point following the joints near it.
static func _skinned(who: Figure, d: Dictionary) -> ArrayMesh:
	var segs: Array = []
	for i in who.names.size():
		var on := _next(who, i)
		if on >= 0:
			segs.append([who.rest[i] * 100.0, who.rest[on] * 100.0, i])
	var mesh := ArrayMesh.new()
	for s: Dictionary in d["skin"]:
		var part := {"shape": "sculpt", "strokes": s["strokes"], "blend": s.get("blend", 2.0), "mirror": s.get("mirror", true)}
		if s.has("fine"):
			part["fine"] = s["fine"]
		var give := float(s.get("give", 2.5))
		_surface(mesh, part, s, func(at: PackedVector3Array) -> Array: return FigureBuild.weights(at, segs, give))
	for w: Dictionary in d["worn"]:
		var b := who.names.find(String(w["joint"]))
		for side: int in [1, -1] if bool(w.get("mirror", false)) else [1]:
			var part: Dictionary = (w["part"] as Dictionary).duplicate(true)
			var bone := b if side > 0 or not who.names[b].ends_with("_r") \
				else who.names.find(who.names[b].trim_suffix("_r") + "_l")
			_surface(mesh, part, w, func(at: PackedVector3Array) -> Array:
				var bones := PackedInt32Array()
				var ws := PackedFloat32Array()
				bones.resize(at.size() * FigureBuild.BONES_PER)
				ws.resize(at.size() * FigureBuild.BONES_PER)
				for i in at.size():
					bones[i * FigureBuild.BONES_PER] = bone
					ws[i * FigureBuild.BONES_PER] = 1.0
				return [bones, ws], float(side))
	return mesh


## Mesh [param mesh] with simpler drawings of each of its surfaces, which the engine takes to as it is seen smaller.
static func simpler_far_off(mesh: ArrayMesh) -> ArrayMesh:
	var made := ImporterMesh.new()
	for s in mesh.get_surface_count():
		made.add_surface(Mesh.PRIMITIVE_TRIANGLES, MadeOf.arrays(mesh, s), [], {}, mesh.surface_get_material(s), "",
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	made.generate_lods(60.0, 25.0, [])
	return made.get_mesh()


# Prop part `part` added to `mesh`, colored as `said` says, its points following `follows`; `side` -1 its mirror image.
static func _surface(mesh: ArrayMesh, part: Dictionary, said: Dictionary, follows: Callable, side := 1.0) -> void:
	part["material"] = "m"
	var safe := Props.sanitize({"things": [{"name": "part", "parts": [part]}],
		"materials": {"m": {"kind": "painted", "color": "#ffffff"}}}, ["#ffffff"])
	if (safe.get("things", []) as Array).is_empty():
		push_warning("ghost: LivingFigures - a part that cannot be built is left out")
		return
	var built := Props.build((safe["things"] as Array)[0], safe["materials"], 1, true)
	var base := Color.html(String(said.get("color", "#b08a5a"))).srgb_to_linear()
	var spots: Array = said.get("spots", [])
	for m: Dictionary in InstancedProps.meshes_of(built):
		var arrays := MadeOf.arrays(m["mesh"] as Mesh, 0)
		var xf: Transform3D = m["xform"]
		if side < 0.0:
			xf = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * xf
		var at: PackedVector3Array = xf * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var normals := PackedVector3Array()
		for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normals.append((xf.basis * n).normalized())
		var cm := PackedVector3Array()
		var rest := PackedFloat32Array()
		var colors := PackedColorArray()
		for p in at:
			cm.append(p * 100.0)
			rest.append_array(PackedFloat32Array([p.x, p.y, p.z]))
			colors.append(_spotted(p * 100.0, base, spots))
		var index := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			index = arrays[Mesh.ARRAY_INDEX]
		else:
			index = PackedInt32Array(range(at.size()))
		if side < 0.0:
			for i in range(0, index.size(), 3):
				var keep := index[i]
				index[i] = index[i + 1]
				index[i + 1] = keep
		var w: Array = follows.call(cm)
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = at
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_COLOR] = colors
		out[Mesh.ARRAY_BONES] = w[0]
		out[Mesh.ARRAY_WEIGHTS] = w[1]
		out[Mesh.ARRAY_INDEX] = index
		out[Mesh.ARRAY_CUSTOM0] = rest
		add_surface(mesh, out, said)
	(built["node"] as Node).free()


## Surface [param arrays] added to [param mesh], drawn as [param said] says (a `skin` or `worn` of a figure's file): its points
## where they are at rest in CUSTOM0.
static func add_surface(mesh: ArrayMesh, arrays: Array, said: Dictionary) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	MadeOf.tell_surface(mesh, mesh.get_surface_count() - 1, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("hair", float(said.get("hair", 0.0)))
	mat.set_shader_parameter("gloss", float(said.get("gloss", 0.0)))
	mat.set_shader_parameter("glow", float(said.get("glow", 0.0)))
	mat.set_shader_parameter("tinted", 1.0 if bool(said.get("tinted", false)) else 0.0)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _spotted(p: Vector3, base: Color, spots: Array) -> Color:
	var c := base
	for s: Dictionary in spots:
		var a: Array = s["at"]
		var q := Vector3(absf(p.x) if bool(s.get("mirror", true)) else p.x, p.y, p.z) \
			- Vector3(float(a[0]), float(a[1]), float(a[2]))
		var wide: Array = s["r"] if s["r"] is Array else [s["r"], s["r"], s["r"]]
		var d := Vector3(q.x / float(wide[0]), q.y / float(wide[1]), q.z / float(wide[2])).length()
		c = c.lerp(Color.html(String(s["color"])).srgb_to_linear(), (1.0 - smoothstep(0.55, 1.0, d)) * float(s.get("much", 1.0)))
	return c
