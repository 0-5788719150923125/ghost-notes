extends Node2D
class_name DispatchCensor

## DispatchCensor - redacted words hidden over the picture, as an editor hides a name in a video after it was shot
## (next/dispatch.md; [constant DispatchScript.REDACT]). The terminal draws every word as written; this is drawn over the
## desk's finished frame, after the 3D, and covers each redacted run with a box cracked along a few long straight lines
## into large flat shards, each the average color of the frame under it (`shaders/dispatch_redact.gdshader`).
##
## A run is on the terminal unless it names its own screen (`glass`, `curve`, `size` and `line`: the radar's coordinates). The box
## belongs to the frame, not the glass: each run's rect on its screen (padded; runs that then touch become one, [method groups])
## is carried through the glass's bulge and the camera ([method on_glass], [method seen_along]), and the box is the rect round it
## turned to the words' own baseline as the camera sees it (a tilted scope's coordinates get a tilted box). It follows a beat
## behind ([constant LAG]), wavers outward a little ([constant WAVER]) and always holds the words' own rect ([method cover]). Its
## cracks are laid once per run, seeded by its words ([method cracks]), and stretch with the box: the shards keep their shapes,
## only their colors change.

## How many boxes the shader holds at once, and how deep each box's cracks go (LEAVES = 2^DEPTH shards at most; NODES
## lines) - the shader's arrays, about 12 KB, under the 16 KB a uniform block is sure of.
const MOST := 6
const DEPTH := 6
const NODES := 63
const LEAVES := 64
const SHADER := "res://shaders/dispatch_redact.gdshader"
## How far past the words a box reaches on the terminal, in its lines: sideways (into the space before and after them, not
## the next letter: at 0.6 "search" loses its "h"), and up and down from the letters' middle (short of the next line's
## letters, so a word left showing beside, above or below is still read).
const PAD_X := 0.3
const HALF_H := 0.62
## The tracker: the time it takes to close most of the way to where the words went (s, an exponential's), how far an edge
## wavers out past them (a share of the box's height), and how often its jitter steps (per second).
const LAG := 0.09
const WAVER := 0.08
const STEP_RATE := 11.0
## A shard's longest length, in the terminal's px (a screen's own in proportion to its line): about three letters.
const SHARD := 56.0

## This frame's boxes: `{center: Vector2, half: Vector2, angle: float (px; the box turned by its angle round its center),
## rect: Rect2 (the upright rect round it), key: int, aspect: float}`.
var boxes: Array = []
var _eased := {}                # a run's key -> where its box was, eased ({center, half, angle})
var _cracks := {}               # a run's key -> its cracks ([method cracks])
var _last := -INF
var _mat := ShaderMaterial.new()


func _init() -> void:
	name = "DispatchCensor"
	_mat.shader = load(SHADER)
	material = _mat
	visible = false


## Hide [param runs] ({rect, key} on the terminal, [method DispatchScreens.redactions], or on a screen of their own, [method
## DispatchScreens.radar_redactions]) where [param cam] sees them on [param glass] (its face bulged by [param curve]; a run's
## own `glass` and `curve` where it names them) at show time [param now]: each group's box eased from where it was,
## wavered, never short of the words' own rect; the shader's arrays pushed whole.
func cover(runs: Array, glass: MeshInstance3D, curve: float, cam: Camera3D, now: float) -> void:
	var dt := now - _last
	_last = now
	var snap := dt < 0.0 or dt > 0.5
	var follow := 1.0 - exp(-maxf(dt, 0.0) / LAG)
	var next := {}
	boxes = []
	for g in groups(runs):
		var key := int(g["key"])
		while next.has(key):
			# the same words in the same column twice: each its own box
			key = hash([key, "again"])
		var on: MeshInstance3D = g.get("glass", glass)
		if on == null:
			continue
		var size: Vector2 = g.get("size", Vector2(DispatchScreens.TERM_SIZE))
		var exact := seen_along(g["rect"], on, float(g.get("curve", curve)), cam, size)
		if exact.is_empty() or boxes.size() >= MOST:
			continue
		var was: Dictionary = _eased.get(key, exact)
		var angle := float(exact["angle"]) if snap else lerp_angle(float(was["angle"]), float(exact["angle"]), follow)
		# in the box's own frame (turned back by its angle): where the words are, and where the box was
		var words := Rect2()
		var pts: PackedVector2Array = exact["points"]
		for i in pts.size():
			var q := pts[i].rotated(-angle)
			words = Rect2(q, Vector2.ZERO) if i == 0 else words.expand(q)
		var c0 := (was["center"] as Vector2).rotated(-angle)
		var before := Rect2(c0 - (was["half"] as Vector2), (was["half"] as Vector2) * 2.0)
		var at := words if snap \
			else Rect2(before.position.lerp(words.position, follow), Vector2.ZERO).expand(before.end.lerp(words.end, follow))
		var out := words.size.y * WAVER
		var lo := at.position - Vector2(waver(key, 0, now), waver(key, 1, now)) * out
		var hi := at.end + Vector2(waver(key, 2, now), waver(key, 3, now)) * out
		var own := Rect2(lo, Vector2.ZERO).expand(hi).merge(words)
		var box := {"center": own.get_center().rotated(angle), "half": own.size * 0.5, "angle": angle}
		next[key] = {"center": at.get_center().rotated(angle), "half": at.size * 0.5, "angle": angle}
		var r := g["rect"] as Rect2
		if not _cracks.has(key):
			var shard := SHARD / DispatchScreens.TERM_LINE * float(g.get("line", DispatchScreens.TERM_LINE))
			_cracks[key] = cracks(key, r.size.x / r.size.y, shard / r.size.y)
		box["rect"] = upright(box)
		box["key"] = key
		box["aspect"] = r.size.x / r.size.y
		boxes.append(box)
	_eased = next
	for key in _cracks.keys():
		if not next.has(key):
			_cracks.erase(key)
	_push()


func _push() -> void:
	var packed := PackedVector4Array()
	packed.resize(MOST)
	var angles := PackedFloat32Array()
	angles.resize(MOST)
	var aspects := PackedFloat32Array()
	aspects.resize(MOST)
	var leaves := PackedVector4Array()
	leaves.resize(MOST * LEAVES)
	var lines := PackedVector3Array()
	lines.resize(MOST * NODES)
	lines.fill(Vector3(0, 0, 1))
	for i in boxes.size():
		var b: Dictionary = boxes[i]
		var c: Vector2 = b["center"]
		var h: Vector2 = b["half"]
		packed[i] = Vector4(c.x, c.y, h.x, h.y)
		angles[i] = float(b["angle"])
		aspects[i] = float(b["aspect"])
		var laid: Dictionary = _cracks[int(b["key"])]
		var cut: PackedVector3Array = laid["lines"]
		for k in NODES:
			lines[i * NODES + k] = cut[k]
		var bb: PackedVector4Array = laid["leaves"]
		for k in LEAVES:
			leaves[i * LEAVES + k] = bb[k]
	_mat.set_shader_parameter("boxes", packed)
	_mat.set_shader_parameter("angles", angles)
	_mat.set_shader_parameter("aspects", aspects)
	_mat.set_shader_parameter("leaves", leaves)
	_mat.set_shader_parameter("cracks", lines)
	_mat.set_shader_parameter("count", boxes.size())
	visible = not boxes.is_empty()
	queue_redraw()


func _draw() -> void:
	for b in boxes:
		draw_colored_polygon(corners(b), Color.WHITE)


## The four corners of box [param b] in the frame, from its top left round.
static func corners(b: Dictionary) -> PackedVector2Array:
	var c: Vector2 = b["center"]
	var h: Vector2 = b["half"]
	var a := float(b["angle"])
	var out := PackedVector2Array()
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(c + (h * (k as Vector2)).rotated(a))
	return out


## The upright rect round box [param b].
static func upright(b: Dictionary) -> Rect2:
	var cs := corners(b)
	var out := Rect2(cs[0], Vector2.ZERO)
	for p in cs:
		out = out.expand(p)
	return out


## Where frame point [param p] lies in box [param b]'s own frame: from its top left, along its baseline and down (px).
static func local(b: Dictionary, p: Vector2) -> Vector2:
	return (p - (b["center"] as Vector2)).rotated(-float(b["angle"])) + (b["half"] as Vector2)


## Is frame point [param p] inside box [param b], grown by [param grow] px each way?
static func inside(b: Dictionary, p: Vector2, grow := 0.0) -> bool:
	var q := local(b, p)
	var s := (b["half"] as Vector2) * 2.0
	return q.x >= -grow and q.y >= -grow and q.x <= s.x + grow and q.y <= s.y + grow


# --- where the boxes go -----------------------------------------------------------------------------------------------

## The runs as boxes on their screens (px): each of [param runs] ({rect, key}, and a screen's own fields) padded by its line
## ([constant PAD_X], [constant HALF_H]), and those on one screen that then overlap made one (the names down a column of
## matches are one box): `{rect, key}` and the run's own fields.
static func groups(runs: Array) -> Array:
	var out: Array = []
	for r in runs:
		var line := float(r.get("line", DispatchScreens.TERM_LINE))
		var q: Rect2 = r["rect"]
		var mid := q.get_center().y
		var g: Dictionary = (r as Dictionary).duplicate()
		g["rect"] = Rect2(q.position.x - PAD_X * line, mid - HALF_H * line, q.size.x + 2.0 * PAD_X * line, 2.0 * HALF_H * line)
		g["key"] = int(r["key"])
		out.append(g)
	var merged := true
	while merged:
		merged = false
		for i in out.size():
			for j in range(i + 1, out.size()):
				var a: Rect2 = out[i]["rect"]
				var b: Rect2 = out[j]["rect"]
				if a.intersects(b) and out[i].get("glass") == out[j].get("glass"):
					var m: Dictionary = (out[i] as Dictionary).duplicate()
					m["rect"] = a.merge(b)
					m["key"] = hash([out[i]["key"], out[j]["key"]])
					out[i] = m
					out.remove_at(j)
					merged = true
					break
			if merged:
				break
	return out


## Where pixel [param px] of a screen [param screen] px across (the terminal's unless given) is shown on [param glass], in the
## world: a face standing at its middle (a make's, its size in its `size` meta, or a quad) that `shaders/dispatch_screen.gdshader`
## bulges by [param curve], showing the face's point b at the quad's c where c (1 + curve |c|^2 / 2) = b.
static func on_glass(px: Vector2, glass: MeshInstance3D, curve: float, screen := Vector2(DispatchScreens.TERM_SIZE)) -> Vector3:
	var b := px / screen * 2.0 - Vector2.ONE
	var c := b
	for _i in 10:
		c = b / (1.0 + curve * c.dot(c) * 0.5)
	var size: Vector2 = glass.get_meta("size") if glass.has_meta("size") else (glass.mesh as QuadMesh).size
	return glass.global_transform * Vector3(c.x * 0.5 * size.x, -c.y * 0.5 * size.y, 0.0)


## Rect [param r] (px on a screen [param screen] across) as [param cam] sees it, along its own baseline: `{points (its edges
## followed through the bulge, in the frame), angle (of its baseline, its left middle to its right middle), center, half (the
## rect round the points turned to that angle)}`; empty when any of it is behind the camera.
static func seen_along(r: Rect2, glass: MeshInstance3D, curve: float, cam: Camera3D,
	screen := Vector2(DispatchScreens.TERM_SIZE)) -> Dictionary:
	var pts := PackedVector2Array()
	for k in 16:
		var u := float(k % 4) / 4.0
		var edge := k / 4
		var px: Vector2 = [r.position + Vector2(r.size.x * u, 0.0), Vector2(r.end.x, r.position.y + r.size.y * u),
			r.end - Vector2(r.size.x * u, 0.0), Vector2(r.position.x, r.end.y - r.size.y * u)][edge]
		var w := on_glass(px, glass, curve, screen)
		if cam.is_position_behind(w):
			return {}
		pts.append(cam.unproject_position(w))
	var west := on_glass(Vector2(r.position.x, r.get_center().y), glass, curve, screen)
	var east := on_glass(Vector2(r.end.x, r.get_center().y), glass, curve, screen)
	var angle := (cam.unproject_position(east) - cam.unproject_position(west)).angle()
	var own := Rect2()
	for i in pts.size():
		var q := pts[i].rotated(-angle)
		own = Rect2(q, Vector2.ZERO) if i == 0 else own.expand(q)
	return {"points": pts, "angle": angle, "center": own.get_center().rotated(angle), "half": own.size * 0.5}


## The upright rect round [param r] (px on a screen [param screen] across, the terminal's unless given) in [param cam]'s
## frame, its edges followed through the bulge; empty when any of it is behind the camera.
static func seen(r: Rect2, glass: MeshInstance3D, curve: float, cam: Camera3D,
	screen := Vector2(DispatchScreens.TERM_SIZE)) -> Rect2:
	var out := Rect2()
	var first := true
	for k in 16:
		var u := float(k % 4) / 4.0
		var edge := k / 4
		var px: Vector2 = [r.position + Vector2(r.size.x * u, 0.0), Vector2(r.end.x, r.position.y + r.size.y * u),
			r.end - Vector2(r.size.x * u, 0.0), Vector2(r.position.x, r.end.y - r.size.y * u)][edge]
		var w := on_glass(px, glass, curve, screen)
		if cam.is_position_behind(w):
			return Rect2()
		var s := cam.unproject_position(w)
		out = Rect2(s, Vector2.ZERO) if first else out.expand(s)
		first = false
	return out


## How far edge [param edge] of run [param key]'s box is out at [param now], 0 to 1: a slow drift and a tracker's small
## steps, a function of show time alone.
static func waver(key: int, edge: int, now: float) -> float:
	var h := hash([key, edge])
	var p1 := float(h & 0xffff) / 65535.0 * TAU
	var p2 := float((h >> 16) & 0xffff) / 65535.0 * TAU
	var slow := 0.5 + 0.5 * (0.6 * sin(now * 1.7 + p1) + 0.4 * sin(now * 3.9 + p2))
	return clampf(0.7 * slow + 0.3 * DispatchSounds.hash01(h, floori(now * STEP_RATE)), 0.0, 1.0)


## A box's cracks for [param key], on a box [param aspect] wide to its one high: a tree of straight lines, each right
## across the shard it splits (steep across a wide one, shallow along a tall one) until no shard is longer than
## [param most] (in box heights). A long box is often first cracked along its length, slanting across most of its height,
## so the cracks across it stagger as glass's do. `{lines, leaves}`: [constant NODES] lines `(n.x, n.y, d)`, a point p's
## side the sign of `n . p + d`, p in box heights from the top left, a node that does not split `(0, 0, 1)`; and each
## shard's bounds by the leaf [method shard] names (`x0, y0, x1, y1`), what the shader reads its color off.
static func cracks(key: int, aspect: float, most: float) -> Dictionary:
	var out := PackedVector3Array()
	out.resize(NODES)
	out.fill(Vector3(0, 0, 1))
	var leaves := PackedVector4Array()
	leaves.resize(LEAVES)
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	_split(PackedVector2Array([Vector2(0, 0), Vector2(aspect, 0), Vector2(aspect, 1), Vector2(0, 1)]), 0, 0, most, out, leaves,
		rng)
	return {"lines": out, "leaves": leaves}


static func _split(poly: PackedVector2Array, node: int, depth: int, most: float, out: PackedVector3Array,
	leaves: PackedVector4Array, rng: RandomNumberGenerator) -> void:
	var lo := poly[0]
	var hi := poly[0]
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	if depth >= DEPTH:
		_leaf(node, depth, lo, hi, leaves)
		return
	var mid := Vector2.ZERO
	for p in poly:
		mid += p
	mid /= float(poly.size())
	var size := hi - lo
	var long := maxf(size.x, size.y)
	# a shard short enough is mostly left whole; one a little long is sometimes left too, so they are not all one size
	if long <= most * 0.75 or (long <= most and rng.randf() < 0.5):
		_leaf(node, depth, lo, hi, leaves)
		return
	var area := absf(_area(poly))
	var along := depth == 0 and size.x > size.y * 3.0 and rng.randf() < 0.7
	for _attempt in 4:
		var wide := size.x >= size.y
		var at := mid + (Vector2(size.x, 0.0) if wide else Vector2(0.0, size.y)) * rng.randf_range(-0.16, 0.16)
		var tilt := deg_to_rad(rng.randf_range(6.0, 38.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var dir := Vector2(sin(tilt), cos(tilt)) if wide else Vector2(cos(tilt), sin(tilt))
		if along:
			at = mid + Vector2(size.x * rng.randf_range(-0.1, 0.1), 0.0)
			dir = Vector2(size.x, size.y * rng.randf_range(0.3, 0.7) * (1.0 if rng.randf() < 0.5 else -1.0)).normalized()
		var n := Vector2(dir.y, -dir.x)
		var d := -n.dot(at)
		var neg := _clip(poly, n, d, -1.0)
		var pos := _clip(poly, n, d, 1.0)
		if neg.size() < 3 or pos.size() < 3 or absf(_area(neg)) < area * 0.18 or absf(_area(pos)) < area * 0.18:
			continue
		out[node] = Vector3(n.x, n.y, d)
		_split(neg, 2 * node + 1, depth + 1, most, out, leaves, rng)
		_split(pos, 2 * node + 2, depth + 1, most, out, leaves, rng)
		return
	_leaf(node, depth, lo, hi, leaves)


## A shard left whole at [param node], [param depth] down: its bounds put where [method shard] ends for it (a node that
## does not split sends every point to its second child, down to the leaves).
static func _leaf(node: int, depth: int, lo: Vector2, hi: Vector2, leaves: PackedVector4Array) -> void:
	var n := node
	for _d in DEPTH - depth:
		n = 2 * n + 2
	leaves[n - NODES] = Vector4(lo.x, lo.y, hi.x, hi.y)


## The part of convex [param poly] on [param side] (-1 or 1) of the line `n . p + d = 0`.
static func _clip(poly: PackedVector2Array, n: Vector2, d: float, side: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var fa := (n.dot(a) + d) * side
		var fb := (n.dot(b) + d) * side
		if fa >= 0.0:
			out.append(a)
		if (fa >= 0.0) != (fb >= 0.0):
			out.append(a.lerp(b, fa / (fa - fb)))
	return out


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return s * 0.5


## Which shard of a box point [param p] (box heights from its top left) is in, by [param lines] ([method cracks]); the
## shader's `shard`, line for line.
static func shard(lines: PackedVector3Array, p: Vector2) -> int:
	var n := 0
	for d in DEPTH:
		var k := lines[n]
		n = 2 * n + (1 if k.x * p.x + k.y * p.y + k.z < 0.0 else 2)
	return n
