extends RefCounted
class_name StickerStill

## StickerStill - a still of cut-out drawings as it is laid: the set and the backdrop it stands on, its cast and things
## ([StickerMember]), its effects, who or what it is close on (`close`, the face it shows), the shot it asks for, the stage's eye
## level and floor, whether it travels, frames the set whole or stands its cast apart and how fast its place passes behind them
## (`parallax`, 1 with them), how wide the set is, where on it the row stands, the frame and
## the subject it holds, and a close on each of its people by size (`closes`: key -> size -> [frame, subject]).

var set := -1
var backdrop := ""
var members: Array[StickerMember] = []
var fx: Array = []
var close := ""
var face := ""
var shot := ""
var horizon := 0.0
var feet := 0.0
var travel := false
var wide := 1.5
var whole := false
var apart := false
var parallax := 1.0
var center := 0.0
## How far the row stepped back to fit, 1 for not at all.
var back := 1.0
var frame := Rect2()
var subject := Vector2.ZERO
var closes: Dictionary = {}


## Its member keyed [param key], null for none.
func member(key: String) -> StickerMember:
	for d in members:
		if d.key == key:
			return d
	return null
