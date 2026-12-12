class_name KeptPicture
extends SubViewport

## KeptPicture - a picture kept as it is now: a texture that goes on changing (another viewport's target) drawn once into a
## target of its own, on the graphics card - nothing is read back. [method keep] it, and from the next frame drawn [method
## picture] is what it showed then, whatever it shows since. In the tree to draw; alpha and color are copied as they are.

var _rect := TextureRect.new()


func _init() -> void:
	disable_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var as_it_is := CanvasItemMaterial.new()
	as_it_is.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_rect.material = as_it_is
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)


## [param tex] as it is now, kept from the next frame drawn (null: nothing kept).
func keep(tex: Texture2D) -> void:
	_rect.texture = tex
	if tex == null:
		return
	size = Vector2i(tex.get_size())
	_rect.size = tex.get_size()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## What was kept last, null where nothing was.
func picture() -> Texture2D:
	return get_texture() if _rect.texture != null else null
