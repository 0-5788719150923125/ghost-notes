extends RefCounted
class_name StagePuppet

## StagePuppet - what the stage asks of a puppet posed from keys, whatever it is made of ([KeyPuppet], a rigged drawing;
## [DollPuppet], a paper doll): its node, made once; a moment's pose put on it; what it is read from, so keys made from it are
## made again when it changes; its body as the keys are made from it; and its node let go.

var node: Node2D = null


## Its node, made the first time.
func build() -> Node2D:
	return node


## [param p] (one of the cast at a moment, [method CartoonKeys.up]) put on it: its feet at [param feet] and [param tall] high.
func pose(_p: CartoonKeys.Pose, _feet: Vector2, _tall: float) -> void:
	pass


## What it is read from and when that was written, as one line.
func whose() -> String:
	return ""


## Its body as the keys are made from it ([CartoonMotion]), every pose of [param poses] measured where it can only go so far:
## worked out on a worker.
func body(_poses: Array) -> Dictionary:
	return {}


## Its node let go.
func free_node() -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
	node = null
