extends TextureRect
class_name Spinner

## Spinner - the mark of what is being made: three arrows chasing each other round a triangle ([Icons] `working`), turning while
## it is at work and still while it waits its turn. Turns only while it is seen.
##
##   var mark := Spinner.new(14, color)
##   mark.turning = true

## Seconds one turn takes.
const TURN := 2.4

var turning := false:
	set(v):
		turning = v
		set_process(v)
		if not v:
			rotation = 0.0


func _init(px := 14, color := Color.WHITE) -> void:
	texture = Icons.texture("working", px)
	size = Vector2(px, px)
	pivot_offset = size * 0.5
	modulate = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		rotation = fposmod(rotation + delta * TAU / TURN, TAU)
