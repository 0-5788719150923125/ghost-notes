extends RefCounted
class_name FigureFace

## FigureFace - a figure's face as its spec writes it (`face`, [FigureBuild]; data/figures/plain.json): its EYES, balls on their
## own joints (`eye_l`, `eye_r`) turned toward what they look at ([method look]); its LIDS, thin shells over them on their own
## joints (`lid_l`, `lid_r`) that blink and narrow ([method lid_turn]); its JAW, the joint that opens the mouth, the lower face
## bound to it ([method binds]); and the SHAPES a piece's surface takes ([method shaped]): each a few soft moves - every point
## within `r` of `at` moved by `move`, less toward the edge - named as the voice's visemes name a mouth's ([Visemes]:
## `mouthPucker`, `mouthSmileLeft`), so a mouth follows the voice's phones as a likeness's does, and `jawOpen` is the jaw's turn
## ([method weights_to_turns]). A shape written with `sides` is the figure's left as written and its right mirrored (`...Left`,
## `...Right`); with `mirror`, one shape moved on both sides.
##
##   eyes   {r, iris, iris_r, pupil_r, ring?, glow?, white}: the ball's radius (cm), the iris's color and its size and the
##          pupil's (0 none), each a share of the ball's radius seen from the front, how much darker the iris grows to its edge
##          (0 none to 1 black), how brightly it shines ([method glow_of]), and the white's color
##   lids   {color, open}: their color, and how high the lid's edge stands at rest (radians above the eye's middle)
##   jaw    {open}: how far `jawOpen` at its fullest turns the jaw (degrees)
##   shapes {name: {moves: [{at, r, move}], sides?, mirror?}}, centimeters at rest
##
## Its meshes are made on a worker: nothing here needs the tree. Test: tests/world/figure_face_unit.gd.

## How many rings and segments make a ball, and a lid's shell.
const BALL := Vector2i(16, 28)
const LID := Vector2i(10, 22)
## A lid's shell, against its eye's radius: how far out, how thick, and how far round each side it reaches (radians).
const LID_OUT := 1.07
const LID_THICK := 0.08
const LID_WIDE := 1.45
## How far past the eye's middle a lid shut comes down (radians below it), so the lower lid meets it.
const LID_SHUT := 0.32
## How much darker an iris grows to its edge where its eyes say no `ring`, and the most an eye's `glow` is.
const RING := 0.45
const GLOW_MOST := 4.0
## How long a sound is said where no voice times it (s): a vowel, any other sound, and the pause after a comma or a sentence.
const SAID := {"vowel": 0.13, "sound": 0.07, "comma": 0.25, "stop": 0.45}
## A mouth class's `range` ([constant Visemes.REGISTRY]) is a percentile of each shape: a shape is weighed by how far past
## its middle the class sets it, the middle the face at rest; the jaw, which rests shut, opens by the whole of it.
const MIDDLE := 50.0
## A `sides` shape's two names' endings, and which way across each is (the figure's own left at +x).
const SIDES := {"Left": 1.0, "Right": -1.0}


## Every shape the face of [param face] (a spec's `face`) names, with each `sides` shape split into its left and right: `{name:
## [{at, r, move}]}`, centimeters at rest - the right's mirrored across x.
static func shapes_of(face: Dictionary) -> Dictionary:
	var out := {}
	var rows: Dictionary = face.get("shapes", {}) if face.get("shapes") is Dictionary else {}
	for k: Variant in rows:
		var row: Dictionary = rows[k] if rows[k] is Dictionary else {}
		var moves: Array = row.get("moves", []) if row.get("moves") is Array else []
		if bool(row.get("sides", false)):
			for side: String in SIDES:
				out[String(k) + side] = _moves(moves, SIDES[side] < 0.0, false)
		else:
			out[String(k)] = _moves(moves, false, bool(row.get("mirror", false)))
	return out


## Moves as a piece writes them (`moves`: `[{at, r, move}]`, centimeters at rest) made safe, each written again across x where
## [param both] says (a piece that is its own mirror): what [method shaped] takes.
static func moves_of(list: Variant, both := false) -> Array:
	return _moves(list as Array if list is Array else [], false, both)


## [param verts] (centimeters at rest) as shape [param moves] ([method shapes_of]) moves them: each point within a move's `r` of
## its `at` carried by its `move`, by (1 - (d/r)^2)^2 of it, every move added.
static func shaped(verts: PackedVector3Array, moves: Array) -> PackedVector3Array:
	var out := verts.duplicate()
	for m: Dictionary in moves:
		var at: Vector3 = m["at"]
		var r: float = m["r"]
		var by: Vector3 = m["move"]
		var r2 := r * r
		for i in verts.size():
			var d2 := verts[i].distance_squared_to(at)
			if d2 < r2:
				var w := 1.0 - d2 / r2
				out[i] += by * (w * w)
	return out


## Each vertex's joints after [param binds] ([FigureBuild] piece `binds`: `{at, r | size, joint, amount}`, centimeters at rest)
## are laid over its weights as built ([param bones], [param ws], [constant FigureBuild.BONES_PER] to a vertex): within a bind's
## reach a vertex follows its joint by `amount` of (1 - d^2)^2 (d its distance over the reach, an ellipsoid's where `size`
## gives its half-widths), the rest of it as before. [param index_of] gives a joint's bone ([constant -1] for one the figure
## lacks: that bind is skipped). Changes [param bones] and [param ws] in place.
static func binds(verts: PackedVector3Array, bones: PackedInt32Array, ws: PackedFloat32Array, list: Array,
	index_of: Callable) -> void:
	var per := FigureBuild.BONES_PER
	for b: Variant in list:
		if not (b is Dictionary):
			continue
		var bd: Dictionary = b
		var bi := int(index_of.call(String(bd.get("joint", ""))))
		if bi < 0:
			continue
		var at := FigureBody.v3(bd.get("at"))
		var reach := FigureBody.v3(bd.get("size"), Vector3.ONE * float(bd.get("r", 1.0)))
		reach = Vector3(maxf(reach.x, 0.01), maxf(reach.y, 0.01), maxf(reach.z, 0.01))
		var amount := clampf(float(bd.get("amount", 1.0)), 0.0, 1.0)
		for vi in verts.size():
			var q := (verts[vi] - at) / reach
			var d2 := q.length_squared()
			if d2 >= 1.0:
				continue
			var w := (1.0 - d2) * (1.0 - d2) * amount
			var slot := -1
			for k in per:
				ws[vi * per + k] *= 1.0 - w
				if bones[vi * per + k] == bi:
					slot = k
			if slot < 0:
				# its place taken from the slightest it follows
				slot = 0
				for k in range(1, per):
					if ws[vi * per + k] < ws[vi * per + slot]:
						slot = k
				var lost := ws[vi * per + slot]
				bones[vi * per + slot] = bi
				ws[vi * per + slot] = 0.0
				var left := 1.0 - w - lost
				if left > 0.0001:
					for k in per:
						ws[vi * per + k] *= (1.0 - w) / left
			ws[vi * per + slot] += w


## Each vertex's color after [param tints] (piece `tints`: `{at, r | size, color, amount}`, centimeters at rest): the color mixed
## over white by `amount` of (1 - d^2)^2 within its reach, as [method binds] reaches. White where none falls.
static func tinted(verts: PackedVector3Array, tints: Array) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(verts.size())
	out.fill(Color.WHITE)
	for t: Variant in tints:
		if not (t is Dictionary):
			continue
		var td: Dictionary = t
		var at := FigureBody.v3(td.get("at"))
		var reach := FigureBody.v3(td.get("size"), Vector3.ONE * float(td.get("r", 1.0)))
		reach = Vector3(maxf(reach.x, 0.01), maxf(reach.y, 0.01), maxf(reach.z, 0.01))
		var c := Color(String(td.get("color", "#ffffff")))
		var amount := clampf(float(td.get("amount", 1.0)), 0.0, 1.0)
		for vi in verts.size():
			var q := (verts[vi] - at) / reach
			var d2 := q.length_squared()
			if d2 < 1.0:
				out[vi] = out[vi].lerp(c, (1.0 - d2) * (1.0 - d2) * amount)
	return out


## An eye's ball for [param face]'s `eyes`, centered on [param at] (centimeters at rest): `{verts, normals, colors, index}`,
## meters, its iris and pupil looking along +z, as the eye's joint turns it. Their colors' alpha is 0, the white's 1: what glows
## (the figure shader's `glow`).
static func ball(face: Dictionary, at: Vector3) -> Dictionary:
	var e: Dictionary = face.get("eyes", {}) if face.get("eyes") is Dictionary else {}
	var r := float(e.get("r", 1.2))
	var white := Color(String(e.get("white", "#f4efe8")))
	var iris := Color(String(e.get("iris", "#5a4030")))
	var iris_r := clampf(float(e.get("iris_r", 0.5)), 0.1, 0.95)
	var pupil_r := clampf(float(e.get("pupil_r", 0.42)), 0.0, 0.95) * iris_r
	var ring := clampf(float(e.get("ring", RING)), 0.0, 1.0)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for i in BALL.x + 1:
		var th := PI * float(i) / float(BALL.x)
		for j in BALL.y + 1:
			var ph := TAU * float(j) / float(BALL.y)
			var n := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th))
			verts.append((at + n * r) / 100.0)
			normals.append(n)
			var across := sin(th) if n.z > 0.0 else 1.0
			var c := white
			if across < pupil_r:
				c = Color(0.06, 0.05, 0.05, 0.0)
			elif across < iris_r:
				c = iris.lerp(iris.darkened(ring), smoothstep(iris_r * 0.7, iris_r, across))
				c.a = 0.0
			colors.append(c)
	var index := oriented(verts, normals, _grid_index(BALL.x, BALL.y))
	return {"verts": verts, "normals": normals, "colors": colors, "index": index}


## How brightly [param face]'s eyes' irises shine (their `glow`): 0 not at all, 1 at twice their color, unshaded, up to
## [constant GLOW_MOST] - past what a room's glow takes for light ([method StudioLook.environment]'s), they bloom.
static func glow_of(face: Dictionary) -> float:
	var e: Variant = face.get("eyes")
	var g: Variant = (e as Dictionary).get("glow", 0.0) if e is Dictionary else 0.0
	return clampf(float(g), 0.0, GLOW_MOST) if g is float or g is int else 0.0


## A lid's shell over an eye of [param face] centered on [param at] (centimeters at rest): `{verts, normals, index}`, meters - the
## upper part of a ball a little larger than the eye, down to its edge (`lids.open` radians above the middle) and round each side,
## outside and in, closed along its edge so it reads as one lid.
static func lid(face: Dictionary, at: Vector3) -> Dictionary:
	var r := float((face.get("eyes", {}) as Dictionary).get("r", 1.2)) if face.get("eyes") is Dictionary else 1.2
	var edge := float((face.get("lids", {}) as Dictionary).get("open", 0.22)) if face.get("lids") is Dictionary else 0.22
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for shell: float in [LID_OUT + LID_THICK, LID_OUT]:
		for i in LID.x + 1:
			var el := lerpf(edge, PI * 0.5, float(i) / float(LID.x))
			for j in LID.y + 1:
				var az := lerpf(-LID_WIDE, LID_WIDE, float(j) / float(LID.y))
				var n := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
				verts.append((at + n * r * shell) / 100.0)
				normals.append(n if shell > LID_OUT else -n)
	var index := PackedInt32Array()
	var per := (LID.x + 1) * (LID.y + 1)
	var outer := _grid_index(LID.x, LID.y)
	index.append_array(outer)
	var inner := _grid_index(LID.x, LID.y)
	for k in range(0, inner.size(), 3):
		index.append_array(PackedInt32Array([inner[k] + per, inner[k + 2] + per, inner[k + 1] + per]))
	# the edge: the outer shell's first ring joined to the inner's
	for j in LID.y:
		var a := j
		var b := j + 1
		index.append_array(PackedInt32Array([a, a + per, b, b, a + per, b + per]))
	return {"verts": verts, "normals": normals, "index": oriented(verts, normals, index)}


## [param index]'s triangles each wound as Godot draws a face toward its viewer (clockwise seen from where its vertices' normals
## point), turned where it is not.
static func oriented(verts: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array) -> PackedInt32Array:
	var out := index.duplicate()
	for k in range(0, out.size() - 2, 3):
		var a := verts[out[k]]
		var n := normals[out[k]] + normals[out[k + 1]] + normals[out[k + 2]]
		if (verts[out[k + 1]] - a).cross(verts[out[k + 2]] - a).dot(n) > 0.0:
			var t := out[k + 1]
			out[k + 1] = out[k + 2]
			out[k + 2] = t
	return out


## The turn a lid of [param face] takes, open by [param open] (1 open as built, 0 shut) and narrowed by [param narrow] (0 to 1:
## its edge brought down toward the iris): about the eye's middle, its front down.
static func lid_turn(face: Dictionary, open: float, narrow := 0.0) -> Quaternion:
	var edge := float((face.get("lids", {}) as Dictionary).get("open", 0.22)) if face.get("lids") is Dictionary else 0.22
	var down := (edge + LID_SHUT) * (1.0 - clampf(open, 0.0, 1.0)) + edge * 0.8 * clampf(narrow, 0.0, 1.0)
	return Quaternion(Vector3.RIGHT, minf(down, edge + LID_SHUT))


## The turn that points an eye at [param at] looking at [param target] (both meters, in the figure's frame) when its head's frame
## is [param head] (the eye's rest frame is the figure's own axes, its sight along +z): held within [param most] radians of
## straight ahead, as an eye turns no further in its socket.
static func look(head: Basis, at: Vector3, target: Vector3, most := 0.6) -> Quaternion:
	var d := head.inverse() * (target - at)
	if d.length() < 0.0001:
		return Quaternion.IDENTITY
	d = d.normalized()
	var yaw := clampf(atan2(d.x, d.z), -most, most)
	var pitch := clampf(asin(clampf(d.y, -1.0, 1.0)), -most * 0.7, most * 0.7)
	return Quaternion.from_euler(Vector3(-pitch, yaw, 0.0))


## The jaw's turn and the other shapes' weights for mouth weights [param w] (`{shape: 0..1}`, as [method Visemes.mix] gives a
## mouth's, or a face's own): `[jaw: Quaternion, shapes: {name: weight}]` - `jawOpen` turns the jaw by [param face]'s `jaw.open`
## at its fullest, every other name a shape the head's piece has is weighed as given.
static func weights_to_turns(face: Dictionary, w: Dictionary) -> Array:
	var most := float((face.get("jaw", {}) as Dictionary).get("open", 16.0)) if face.get("jaw") is Dictionary else 16.0
	var jaw := Quaternion(Vector3.RIGHT, deg_to_rad(most) * clampf(float(w.get("jawOpen", 0.0)), 0.0, 1.0))
	var shapes := {}
	for k: Variant in w:
		if String(k) != "jawOpen":
			shapes[String(k)] = clampf(float(w[k]), 0.0, 1.0)
	return [jaw, shapes]


## A moment's face ([param channels]: each shape's weight with [constant FigureTake.LIDS] and [constant FigureTake.NARROW], as
## [method FigureTake.face_at] gives it) as [param face]'s turns and shapes: `[{jaw, lid_l, lid_r}, {shape: weight}]`.
static func face_turns(face: Dictionary, channels: Dictionary) -> Array:
	var w := {}
	for k: Variant in channels:
		if not String(k).begins_with("@"):
			w[k] = channels[k]
	var got := weights_to_turns(face, w)
	var lid := lid_turn(face, float(channels.get(FigureTake.LIDS, 1.0)), float(channels.get(FigureTake.NARROW, 0.0)))
	return [{"jaw": got[0], "lid_l": lid, "lid_r": lid}, got[1]]


## Words [param text] as the phones a mouth says them in, timed at an even pace where no voice times them ([constant SAID]),
## from [param at] seconds: `[{p, t0, t1}]`, as a voice's phones come back ([method Visemes.timeline] takes them).
static func phones_of(text: String, at := 0.0) -> Array:
	var out: Array = []
	var t := at
	for sentence: Variant in Phonemes.parse(text):
		for w: Variant in sentence as Array:
			var word: Dictionary = w
			for p: Variant in word.get("phones", []) as Array:
				var ph := String(p)
				var vowel := String((Phonemes.TABLE.get(ph.rstrip("012"), {}) as Dictionary).get("type", "")) == "vowel"
				var d := float(SAID["vowel"] if vowel else SAID["sound"])
				out.append({"p": ph, "t0": t, "t1": t + d})
				t += d
			var pause := String(word.get("pause_after", "none"))
			if SAID.has(pause):
				t += float(SAID[pause])
	return out


## The mouth at [param t] saying [param line] ([method Visemes.timeline]): `jawOpen` and each mouth shape's weight, every
## class pulling on it by its share ([method Visemes.mix]) toward its `range` ([constant MIDDLE]); `talk`, how far it is
## speaking (1 less the rest's share).
static func mouth_at(t: float, line: Array) -> Dictionary:
	var out := {}
	var mix := Visemes.mix(t, line)
	for c: Variant in mix:
		var share := float(mix[c])
		var w := class_shapes(String(c))
		for k: Variant in w:
			out[k] = float(out.get(k, 0.0)) + share * float(w[k])
	return {"shapes": out, "talk": clampf(1.0 - float(mix.get("rest", 1.0)), 0.0, 1.0)}


## Mouth class [param c]'s shape on a figure's face ([constant Visemes.REGISTRY] `range`, [constant MIDDLE]): `jawOpen` and each
## mouth shape's weight.
static func class_shapes(c: String) -> Dictionary:
	var out := {}
	var range_of: Dictionary = Registry.field(Visemes.REGISTRY, c, "range", {})
	for k: Variant in range_of:
		var pct := float(range_of[k])
		out[String(k)] = pct / 100.0 if String(k) == "jawOpen" else maxf(0.0, (pct - MIDDLE) / (100.0 - MIDDLE))
	return out


## The mouth a drawn face would say a sound with ([param drawn], a class's `drawn`: [constant PoseBank.MOUTHS]) on a figure's
## face, its jaw [param open] (0 shut, 1 as wide as speech opens it): the first class drawn so, its shapes, the jaw as said.
static func drawn_mouth(drawn: String, open: float) -> Dictionary:
	var out := {}
	for c: Variant in Visemes.REGISTRY:
		if String(Registry.field(Visemes.REGISTRY, String(c), "drawn", "")) == drawn:
			out = class_shapes(String(c))
			break
	out["jawOpen"] = clampf(open, 0.0, 1.0)
	return out


## A moment's face ([param channels], as [method FigureTake.face_at] gives it) saying [param line] at [param t]: its jaw and
## mouth shapes the speech's as far as it is speaking, its own (a smile) the rest of the way; its brows, eyes and lids its own.
static func spoken(channels: Dictionary, t: float, line: Array) -> Dictionary:
	if line.is_empty():
		return channels
	var m := mouth_at(t, line)
	var talk := float(m["talk"])
	var shapes: Dictionary = m["shapes"]
	var out := channels.duplicate()
	var keys := shapes.keys()
	for k: Variant in channels:
		if String(k).begins_with("mouth") and not shapes.has(k):
			keys.append(k)
	for k: Variant in keys:
		out[k] = lerpf(float(channels.get(k, 0.0)), float(shapes.get(k, 0.0)), talk)
	return out


# Moves written as data made safe: {at, r, move} Vector3s and floats, mirrored across x where [param flip] says, and each written
# again on the other side where [param both] says.
static func _moves(moves: Array, flip: bool, both: bool) -> Array:
	var out: Array = []
	for m: Variant in moves:
		if not (m is Dictionary):
			continue
		var md: Dictionary = m
		var at := FigureBody.v3(md.get("at"))
		var by := FigureBody.v3(md.get("move"))
		var r := maxf(float(md.get("r", 1.0)), 0.05)
		if flip:
			at.x = -at.x
			by.x = -by.x
		out.append({"at": at, "r": r, "move": by})
		if both and absf(at.x) > 0.01:
			out.append({"at": Vector3(-at.x, at.y, at.z), "r": r, "move": Vector3(-by.x, by.y, by.z)})
	return out


# A grid of (rows + 1) x (cols + 1) points as triangles, facing out where the points run round counterclockwise seen from outside.
static func _grid_index(rows: int, cols: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in rows:
		for j in cols:
			var a := i * (cols + 1) + j
			var b := a + cols + 1
			out.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	return out
