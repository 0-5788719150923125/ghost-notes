extends RefCounted
class_name Liquid

## Liquid - what a vessel holds, or can hold ([WorkPhysics]): the solid it is the inside of and that inside ([Vessel]), the
## liquid part drawn in it (`wi`, -1 for an inside a pour or a dip may fill; `made` whether one was), its thing, its name and
## color, how much the inside takes (`full_v`, m3) and how much was drawn (`built_v`) and is in it at first (`v0`), the parts
## stoppering it (`plugs`), its own nodes and materials, where an empty one is drawn (`holder`, `xform`, `rest`), its waves,
## its flow's noise and how much stood in it as it was built (`d0`). Made once as the set is built; its state as it is baked is
## the bake's own ([member WorkPhysics._liq]).

var solid := -1
var vessel: Vessel = null
var wi := -1
var made := false
var thing := -1
var name := ""
var color := Color(0.5, 0.5, 0.6)
var full_v := 0.0
var built_v := 0.0
var v0 := 0.0
var plugs: Array = []
var nodes: Array = []
var mats: Array = []
var holder: Node3D = null
var xform := Transform3D.IDENTITY
var rest := Transform3D.IDENTITY
var waves: SurfaceWaves = null
var flow := PackedFloat32Array()
var d0 := 0.0
