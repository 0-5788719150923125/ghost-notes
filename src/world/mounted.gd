extends Node3D
class_name Mounted

## Mounted - a picture mounted on a plate: standing whole on it, on its own ground where that is plain and there its subject as
## large as the plate lets it, else framed. What a picture is - its ground, where its subject lies - is read from its pixels once
## ([method Seen.of], a worker's if asked there); where it stands is [method plan]'s; how it is framed is a row ([constant
## SCHEMA], `data/mounts/`): a book's painted cover, a print on a wall, a label on a jar.
##
## Two flat panels in the plate's own frame (x across it, y up it, z out of it), laid again whenever its picture or its fit
## changes ([method lay]).
##
## Test: tests/world/mounted_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it shows a picture, in a sentence."},
	"frame": {"type": "color", "default": "#24170d", "blurb": "The frame round a picture painted to its edges."},
	"frame_wide": {"type": "fraction", "default": 0.006, "blurb": "The frame's width, a share of the plate's."},
	"rough": {"type": "fraction", "default": 0.62, "blurb": "How rough the picture and what is under it are."}}}
## The least of a board's height a plate between what is lettered on it may be.
const ROOM_LEAST := 0.2
## The plate measured in these many units across for [method plan] (a picture's pixels are of this order).
const ACROSS := 1100.0

var _under: MeshInstance3D       # the ground under a picture on a plain one, else its frame
var _picture: MeshInstance3D
var _frame := Color.BLACK
var _wide := 0.0


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	_frame = Color.html(String(row["frame"]))
	_wide = float(row["frame_wide"])
	_under = _panel(false, float(row["rough"]))
	_picture = _panel(true, float(row["rough"]))


func _panel(cut: bool, rough: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Picture [param tex] (read as [param seen]) laid on a plate [param size] (the parent's units): its subject at most [param most]
## of the plate where its ground is plain, at [param share] of the largest it may stand, moved by [param shift] across what the
## plate leaves round it; the picture [param gap] off its ground. Hidden with no picture.
func lay(size: Vector2, tex: Texture2D, seen: Seen, most: float, share: float, shift: Vector2, gap: float) -> void:
	visible = tex != null and size.x > 0.0 and size.y > 0.0
	if not visible:
		return
	var px := Vector2(ACROSS, ACROSS * size.y / size.x)
	var pic := plan(px, Vector2(tex.get_size()), seen, most, share, shift)
	var k := size.x / px.x
	var at := Vector3((pic.get_center().x - px.x * 0.5) * k, (px.y * 0.5 - pic.get_center().y) * k, gap)
	(_picture.mesh as QuadMesh).size = pic.size * k
	_picture.position = at
	(_picture.material_override as StandardMaterial3D).albedo_texture = tex
	var plain := seen != null and seen.plain
	(_under.mesh as QuadMesh).size = size if plain else pic.size * k + Vector2.ONE * size.x * _wide * 2.0
	_under.position = Vector3.ZERO if plain else Vector3(at.x, at.y, 0.0)
	(_under.material_override as StandardMaterial3D).albedo_color = seen.ground if plain else _frame


## Where its picture lies on it now, in its own frame: `{at, size}` (its middle and its size).
func picture_now() -> Dictionary:
	return {"at": _picture.position, "size": (_picture.mesh as QuadMesh).size}


## What lies under its picture now: `{at, size, color}`.
func under_now() -> Dictionary:
	return {"at": _under.position, "size": (_under.mesh as QuadMesh).size,
		"color": (_under.material_override as StandardMaterial3D).albedo_color}


## Where a picture [param shape] (its pixels) stands on a plate [param size] (pixels, y down): whole, as large as fits - the
## subject of one on a plain ground ([param seen]) taking at most [param most] of the plate each way - at [param share] of that,
## moved by [param shift] (-1 to 1 each way) across what the plate leaves round it; nothing at its middle where either has no
## size. Pure.
static func plan(size: Vector2, shape: Vector2, seen: Seen, most: float, share: float, shift: Vector2) -> Rect2:
	if shape.x <= 0.0 or shape.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return Rect2(size * 0.5, Vector2.ZERO)
	var k := minf(size.x / shape.x, size.y / shape.y)
	if seen != null and seen.plain:
		var sub := seen.subject.size
		k = minf(k, minf(most * size.x / maxf(sub.x * shape.x, 1.0), most * size.y / maxf(sub.y * shape.y, 1.0)))
	var drawn := shape * k * clampf(share, 0.01, 1.0)
	return Rect2((size - drawn) * 0.5 * (Vector2.ONE + shift.clamp(-Vector2.ONE, Vector2.ONE)), drawn)


## Where a plate lies: its middle, square to what it is on, and its size.
class Room extends RefCounted:
	var xf := Transform3D.IDENTITY
	var size := Vector2.ZERO


## Where a plate lies on a board [param size] (across, tall) whose outside stands at [param board] (x across it as it is read, y
## up it, z out of it): on face [param on] where [param faces] (each an [OpenMake.Face] by its name) has one; else the board
## inside [param margin] (a share of its width), kept below what is lettered on its upper half and above what is lettered on its
## lower (the faces [param words] names) - the whole board inside the margin where they leave it less than [constant ROOM_LEAST]
## of its height - and never wider than it is tall: a square between a title and an author. Pure.
static func room_on(board: Transform3D, size: Vector2, faces: Dictionary, on: String, words: PackedStringArray,
	margin: float) -> Room:
	var out := Room.new()
	if faces.has(on):
		var own: OpenMake.Face = faces[on]
		out.xf = Transform3D(own.xf.basis.orthonormalized(), own.xf.origin)
		out.size = own.size
		return out
	var m := size.x * margin
	var top := size.y * 0.5
	var foot := -size.y * 0.5
	var inv := board.affine_inverse()
	for nm in words:
		if not faces.has(nm):
			continue
		var face: OpenMake.Face = faces[nm]
		var at := (inv * face.xf.origin).y
		if at > 0.0:
			top = minf(top, at - face.size.y * 0.5)
		else:
			foot = maxf(foot, at + face.size.y * 0.5)
	if top - foot - 2.0 * m < size.y * ROOM_LEAST:
		top = size.y * 0.5
		foot = -size.y * 0.5
	var tall := top - foot - 2.0 * m
	out.xf = board * Transform3D(Basis.IDENTITY, Vector3(0.0, (top + foot) * 0.5, 0.0))
	out.size = Vector2(minf(size.x - 2.0 * m, tall), tall)
	return out


## What a picture is, read once from its pixels shrunk: whether it is painted on a plain ground (its edge nearly one
## color), that ground, and where its subject lies (a share of the picture each way; the whole of it where the ground is not
## plain).
class Seen:
	extends RefCounted
	## The picture is read this many pixels across; a pixel this near the ground (its largest channel's difference) is ground,
	## and the ground is plain where this share of the edge is.
	const SIDE := 48
	const NEAR := 0.1
	const EVEN := 0.8
	var plain := false
	var ground := Color(0.0, 0.0, 0.0, 0.0)
	var subject := Rect2(0.0, 0.0, 1.0, 1.0)

	static func of(img: Image) -> Seen:
		var got := Seen.new()
		if img == null or img.is_empty() or img.get_width() < 2 or img.get_height() < 2:
			return got
		var small := img.duplicate() as Image
		if small.is_compressed():
			small.decompress()
		small.clear_mipmaps()
		small.convert(Image.FORMAT_RGB8)
		var w := SIDE
		var h := maxi(2, roundi(float(SIDE) * float(img.get_height()) / float(img.get_width())))
		small.resize(w, h, Image.INTERPOLATE_BILINEAR)
		var edge: Array[Color] = []
		for x in w:
			edge.append(small.get_pixel(x, 0))
			edge.append(small.get_pixel(x, h - 1))
		for y in range(1, h - 1):
			edge.append(small.get_pixel(0, y))
			edge.append(small.get_pixel(w - 1, y))
		var rs := PackedFloat32Array()
		var gs := PackedFloat32Array()
		var bs := PackedFloat32Array()
		for c in edge:
			rs.append(c.r)
			gs.append(c.g)
			bs.append(c.b)
		rs.sort()
		gs.sort()
		bs.sort()
		var mid := edge.size() / 2
		var g := Color(rs[mid], gs[mid], bs[mid])
		var near := 0
		for c in edge:
			if _apart(c, g) <= NEAR:
				near += 1
		if float(near) < EVEN * float(edge.size()):
			return got
		got.plain = true
		got.ground = g
		var lo := Vector2i(w, h)
		var hi := Vector2i(-1, -1)
		for y in h:
			for x in w:
				if _apart(small.get_pixel(x, y), g) > NEAR:
					lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
		if hi.x >= lo.x:
			got.subject = Rect2(float(lo.x) / w, float(lo.y) / h, float(hi.x - lo.x + 1) / w, float(hi.y - lo.y + 1) / h)
		return got

	static func _apart(a: Color, b: Color) -> float:
		return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
