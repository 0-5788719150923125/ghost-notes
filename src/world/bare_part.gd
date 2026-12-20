extends FormatPart
class_name BarePart

## BarePart - a format with nothing of its own in the frame: black, and no scenes cut, for what is laid over it - the note's
## videos ([FilmOver]) and its words. The show's fades are the Director's.
##
## Test: tests/show/film_over_check.gd.

var _black: ColorRect = null
var _placeholder: GhostScene = null


func mount(st: SubViewport) -> void:
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.size = Vector2(st.size)
	format.add_child(_black)
	_placeholder = GhostScene.new()
	_placeholder.init_with_seed(1, "drift")
	_placeholder.visible = false
	format.add_child(_placeholder)


func on_stage_resized(size: Vector2) -> void:
	_black.size = size


func owns_cast() -> bool:
	return true


func take_over(_outgoing: GhostScene) -> GhostScene:
	return _placeholder
