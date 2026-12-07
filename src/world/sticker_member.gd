extends RefCounted
class_name StickerMember

## StickerMember - one of a sticker book's page's cast or things as it is laid ([StickerBook]): its key and sticker, or its
## character's painted pose (`cel` of bank `bank`, its ground across the drawing `gx`, the view it is seen from), its size (set
## units, at the middle depth), standing height and depth, whether it stands in the back rank, which way it is turned and faces,
## whether it is a face, a thing or itself, the sticker it talks in and whose voice moves its mouth, whether it walks or moves
## its whole body, its step's phase, where its head is on the drawing and whether its eyes were found there, and its shadow.

var key := ""
var sticker := ""
var rect := Rect2()
var w := 0.0
var h := 0.0
var gx := 0.5
var stand := 0.0
var depth := 1.0
var behind := false
var turned := false
var facing := ""
var flip := false
var face := false
var thing := false
var speak := ""
var voice := ""
var own := false
var cel := ""
var bank := -1
var view := FigureBody.FIRST_VIEW
var moves := false
var walks := false
var phase := 0.0
var mkey := ""
var head := Vector2(-1, -1)
var eyes := false
var shadow := false


## This member laid at [param at], everything it is drawn by scaled by [param back] (a row stepped back), turned the way
## [param facing] says, [param walk] its step's phase.
func laid(at: Rect2, back: float, facing_now: String, walk: float) -> StickerMember:
	var out: StickerMember = duplicate_of()
	out.rect = at
	out.stand = stand * back
	out.flip = facing_now == "left" and turned
	out.phase = walk
	return out


## A copy of its own, field by field (built on a worker, where a property list would wait for a drawn frame).
func duplicate_of() -> StickerMember:
	var out := StickerMember.new()
	out.key = key
	out.sticker = sticker
	out.rect = rect
	out.w = w
	out.h = h
	out.gx = gx
	out.stand = stand
	out.depth = depth
	out.behind = behind
	out.turned = turned
	out.facing = facing
	out.flip = flip
	out.face = face
	out.thing = thing
	out.speak = speak
	out.voice = voice
	out.own = own
	out.cel = cel
	out.bank = bank
	out.view = view
	out.moves = moves
	out.walks = walks
	out.phase = phase
	out.mkey = mkey
	out.head = head
	out.eyes = eyes
	out.shadow = shadow
	return out
