extends RefCounted
class_name RoomMark

## RoomMark - where the room under a reading's voice changes, at a frame of its take ([member ReadingJoin.marks]): a voice dialed
## in with what it is heard through ([member dials], [member speaker], [member heard]), or the reader moving nearer or further
## ([member moves], [member near_c], [member hush], [method Delivery.near_mark]). Whoever plays the take dials each as its frames
## reach it - the live stream, the audition and the export alike.
##
## Test: tests/reading/reading_join_check.gd.

## The frame of the take it falls on.
var at := 0
## Whether it dials a voice in ([member speaker], whose name may be "").
var dials := false
var speaker := ""
## What that voice is heard through ([constant VoiceFX.HEARD]), "" the room.
var heard := ""
## Whether it moves the reader ([method VoiceFX.near_to]).
var moves := false
var near_c := 0.0
var hush := 0.0


## Voice [param who]'s room, heard through [param through], from frame [param frame].
static func voice(frame: int, who: String, through := "") -> RoomMark:
	var m := RoomMark.new()
	m.at = frame
	m.dials = true
	m.speaker = who
	m.heard = through
	return m


## The reader moved to closeness [param c], hushed by [param h], from frame [param frame].
static func nearer(frame: int, c: float, h: float) -> RoomMark:
	var m := RoomMark.new()
	m.at = frame
	m.moves = true
	m.near_c = c
	m.hush = h
	return m


## The reader's place it says dialed into [param fx] (nothing for a mark that only dials a voice).
func move(fx: VoiceFX) -> void:
	if moves:
		fx.near_to(near_c, hush)
