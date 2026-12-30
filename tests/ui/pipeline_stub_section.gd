extends PipelineSection

## pipeline_stub_section - a section of the test's own: what it lists and whether it is busy are set by hand, and it counts
## what it is asked. A fixture of pipeline_check.

var listed: Array = []
var is_busy := false
var has_missing := true
var made := 0
var stopped := 0
var again: PackedStringArray = []  # what Regenerate makes again
var remade := 0
var can_stop := true
var group_redo: PipelineRow = null # what a group's own ⟳ offers (group_again), null for none


func _init(named := "") -> void:
	title = named


func shown() -> bool:
	return not listed.is_empty()


## Whether Generate walks it: false for what the app makes by itself.
var walks := true


func walked() -> bool:
	return walks


func rows() -> Array:
	return listed


func make() -> void:
	made += 1
	is_busy = true


func stop() -> void:
	stopped += 1
	is_busy = false


func busy() -> bool:
	return is_busy


func missing() -> bool:
	return has_missing


func stops() -> bool:
	return can_stop


func remakes() -> PackedStringArray:
	return again


func remake() -> void:
	remade += 1
	is_busy = true


func group_again(_group: String) -> PipelineRow:
	return group_redo
