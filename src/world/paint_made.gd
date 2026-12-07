extends RefCounted
class_name PaintMade

## PaintMade - what an element's design made on its skin, for one manner and size of tool ([method WorkPaint._made_for], kept by
## them): its program as planned and as it is laid, its rectangle on the skin (millimeters), how far in its fill reaches, its
## cover and when each spot is laid, and once laid by the tool's own touches, the foot it left, its built layers, its tint, the
## touches and the gaps a look found, what spilled, and its blend.

var program: Dictionary = {}
var planned: Dictionary = {}
var rect := Rect2()
var reach := INF
var cover: Image = null
var cover_tex: Texture2D = null
var when: Image = null
var when_tex: Texture2D = null
var laid := false                     # laid by the tool's own touches ([method WorkPaint._lay_item])
var foot: Image = null
var foot_tex: Texture2D = null
var built_tex: Array = []
var built_when: Array = []
var built_when_tex: Array = []
var tint_tex: Texture2D = null
var shape_natural: Variant = null     # its shape's own time at a hand's pace, null until found
var touches: Variant = null           # the touches laid (Array), null until a look found them
var gaps: Variant = null              # where it was left bare (PackedFloat32Array), null until a look found it
var spill := PackedInt32Array()
var too_fine := false
var blend_when: Image = null
var blend_tex: Texture2D = null


## Back to its program as planned: what a look found taken away.
func as_planned() -> void:
	program = planned
	touches = null
	gaps = null
	spill = PackedInt32Array()
	too_fine = false
