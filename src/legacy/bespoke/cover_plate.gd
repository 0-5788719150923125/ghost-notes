extends Node3D
class_name CoverPlate

## CoverPlate - a painted cover's plate on a book's board: the picture standing whole on it ([method BoundBookPart.cover_plan]),
## on its own ground where that is plain ([BoundBookPart.CoverPicture]) and thinly framed where it is painted to its edges.
## Two flat panels in the plate's own frame (x across it, y up it, z out of it), laid again whenever its picture or its fit
## changes ([method lay]). The playing book lays one on its front board ([BoundBookPart]) and the Props card on the book it
## shows ([BookProps]), so the two are one cover.
##
## Test: tests/legacy/bespoke/cover_plate_unit.gd.

## The frame round a picture painted to its edges: its color, and its width as a share of the plate's.
const FRAME := Color(0.14, 0.09, 0.05)
const FRAME_WIDE := 0.006
## The plate measured in these many units across for [method BoundBookPart.cover_plan] (a picture's pixels are of this order).
const ACROSS := 1100.0

var _under: MeshInstance3D       # the ground under a picture on a plain one, else its frame
var _picture: MeshInstance3D


func _init() -> void:
	_under = _panel(false)
	_picture = _panel(true)


func _panel(cut: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.roughness = 0.62
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Picture [param tex] (read as [param seen]) laid on a plate [param size] (the parent's units): its subject at most [param most]
## of the plate where its ground is plain, at [param scale] of the largest it may stand, moved by [param shift] across what the
## plate leaves round it; the picture [param gap] off its ground. Hidden with no picture.
func lay(size: Vector2, tex: Texture2D, seen: BoundBookPart.CoverPicture, most: float, scale: float, shift: Vector2,
		gap: float) -> void:
	visible = tex != null and size.x > 0.0 and size.y > 0.0
	if not visible:
		return
	var px := Vector2(ACROSS, ACROSS * size.y / size.x)
	var plan := BoundBookPart.cover_plan(px, Vector2(tex.get_size()), seen, most, scale, shift)
	var k := size.x / px.x
	var pic := plan.picture
	var at := Vector3((pic.get_center().x - px.x * 0.5) * k, (px.y * 0.5 - pic.get_center().y) * k, gap)
	(_picture.mesh as QuadMesh).size = pic.size * k
	_picture.position = at
	(_picture.material_override as StandardMaterial3D).albedo_texture = tex
	var plain := seen != null and seen.plain
	(_under.mesh as QuadMesh).size = size if plain else pic.size * k + Vector2.ONE * size.x * FRAME_WIDE * 2.0
	_under.position = Vector3.ZERO if plain else Vector3(at.x, at.y, 0.0)
	(_under.material_override as StandardMaterial3D).albedo_color = seen.ground if plain else FRAME


## Where its picture lies on it now, in its own frame: `{at, size}` (its middle and its size).
func picture_now() -> Dictionary:
	return {"at": _picture.position, "size": (_picture.mesh as QuadMesh).size}


## What lies under its picture now: `{at, size, color}`.
func under_now() -> Dictionary:
	return {"at": _under.position, "size": (_under.mesh as QuadMesh).size,
		"color": (_under.material_override as StandardMaterial3D).albedo_color}
