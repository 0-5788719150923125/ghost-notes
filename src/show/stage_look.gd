extends Node
class_name StageLook

## StageLook - the paused stage looked over ([method Director.look_by], [FreeLook]): a left-drag turns the eye about what it looks
## at, the wheel draws it in or out, a right-drag lifts it (flown from then on). A click that does not drag is left to whoever
## picks; a wheel notch a panel's list has no use for stays the panel's ([method on_stage]). Test: tests/show/stage_look_check.gd.

## How far a press moves before it drags (px), how far a pixel turns (rad), a wheel notch draws and a pixel lifts (m).
const DRAG_FROM := 4.0
const TURN := 0.005
const NOTCH := 0.9
const RISE := 0.004

var _from := Vector2.ZERO
var _pressed := false
var _dragging := false
var _lifting := false


## Whether window point [param at] is on the stage's picture itself: inside the frame and over no furniture of [param viewport].
static func on_stage(viewport: Viewport, at: Vector2) -> bool:
	return Director.frame_rect.has_point(at) and viewport.gui_get_hovered_control() == null


func _unhandled_input(event: InputEvent) -> void:
	if not Director.paused() or not Director.can_look():
		_pressed = false
		_dragging = false
		_lifting = false
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		var on := mb.pressed and on_stage(get_viewport(), mb.position)
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_pressed = on
			_from = mb.position
			if not mb.pressed and _dragging:
				_dragging = false
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if on or _lifting:
				get_viewport().set_input_as_handled()
			_lifting = on
		elif on and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			Director.look_by(0.0, 0.0, NOTCH if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / NOTCH)
			get_viewport().set_input_as_handled()
		return
	var mm := event as InputEventMouseMotion
	if mm != null and _lifting and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		Director.look_by(0.0, 0.0, 1.0, -mm.relative.y * RISE)
		get_viewport().set_input_as_handled()
	elif mm != null and _pressed and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
			and (_dragging or mm.position.distance_to(_from) >= DRAG_FROM):
		_dragging = true
		Director.look_by(-mm.relative.x * TURN, -mm.relative.y * TURN)
		get_viewport().set_input_as_handled()
