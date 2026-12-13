extends FormatPart
class_name CensorPart

## CensorPart - marked words hidden over the finished frame wherever the eye sees them on a screen (next/formats_as_data.md): each
## run a box cracked into flat shards the color of the frame under it ([Redaction]), drawn after the world and before a picture
## over the whole frame - what reads the frame after it (the opening's blur) reads it censored. Each frame it gathers the runs
## each part has on its screens (its `censored(t)`: each `{rect, key, size, line}` in a screen's px, with the glass it is on and
## how that glass bulges) and hides them where the format's eye sees them.
##
## Test: tests/legacy/bespoke/dispatch_redact_check.gd (the overlay), tests/legacy/bespoke/dispatch_check.gd (the Dispatch
## desk's).

var _over: Redaction
var _after: BackBufferCopy      # the frame as censored, for what reads it next


func mount(_st: SubViewport) -> void:
	_over = Redaction.new()
	format.add_child(_over)
	_after = BackBufferCopy.new()
	_after.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_after.visible = false
	# (over the world and what is drawn on it, under the blur, which comes after it there)
	_after.z_index = 1
	format.add_child(_after)


## Hide [param runs] where [param cam] sees them at show time [param now]: on [param glass] (bulged by [param curve]) unless a run
## names its own `glass` and `curve`.
func cover(runs: Array, glass: MeshInstance3D, curve: float, cam: Camera3D, now: float) -> void:
	if _over != null:
		_over.cover(runs, glass, curve, cam, now)


## The boxes drawn this frame ([member Redaction.boxes]).
func covered() -> Array:
	return _over.boxes if _over != null else []


## Whether anything is hidden this frame.
func showing() -> bool:
	return _over != null and _over.visible


## The runs every part has hidden at [param t] (its `censored(t)`), covered where the eye sees them.
func pose(t: float) -> void:
	var runs: Array = []
	for p in format.parts:
		if p.has_method("censored"):
			runs.append_array(p.call("censored", t))
	cover(runs, null, 0.0, format.world_camera, t)
	var opening := format.part_by("opening")
	var blur: CanvasItem = opening.call(&"blur") if opening != null else null
	_after.visible = showing() and blur != null and blur.visible
