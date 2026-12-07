extends RefCounted
class_name Parcel

## Parcel - a little of a stream as a bake pours it ([member WorkPhysics.parcels]): when it left a lip and where, how fast and
## which way, how much it carries (cubic meters) and of what color, the liquid it came from, and - once it meets a surface or is
## lost - when (`t1`, INF while it falls) and the liquid it went into (`into`: -2 while it falls, -1 for none).

var t0 := 0.0
var p := Vector3.ZERO
var v := Vector3.ZERO
var vol := 0.0
var from := -1
var t1 := INF
var into := -2
var color := Color.WHITE
