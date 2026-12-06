extends FormatPart

## A part for format_parts_check: the host for arriving scenes, and it owns the whole-show fade.

var host := Node.new()
var advanced := 0


func host_for(_incoming: GhostScene) -> Node:
	return host


func owns_bookend() -> bool:
	return true


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	advanced += 1


func release() -> void:
	host.free()
