extends RefCounted
class_name WorkGroup

## WorkGroup - the copies of a part one thing has under one name ([method Work.take]), worked as one: the thing, the name, its
## members (indices into [member Work.works]) and where their middle is, in the first's space.

var thing := -1
var name := ""
var members := PackedInt32Array()
var middle := Vector3.ZERO
