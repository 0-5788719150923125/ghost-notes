extends RefCounted
class_name SoundBed

## SoundBed - a sound laid under a voice: what a reading asks of whatever makes one. A reading mixes the
## place it is in under the voice, live a buffer at a time and into the take an export renders. It is handed
## something that answers these questions ([method ReadingPanel._environment] hands it the maker; the table's
## [Soundscape] is the one that does today), so the reading names no table.

## How loud what is heard is under the voice ([Soundscape]'s bed level).
const LEVEL := 0.5


## Whether there is anything to hear.
func active() -> bool:
	return false


## The level it is mixed at, 0-1.
func set_level(_d: float) -> void:
	pass


## Its gain over that level (dB, 0 as it is): the Environment's own Level, a person's ([method ReadingBed.gain_db]).
var gain_db := 0.0


## [param voice] with the bed under it, frame for frame.
func mix(voice: PackedVector2Array) -> PackedVector2Array:
	return voice


## Render ahead on a worker, so [method mix] finds its frames made.
func prefetch(_seconds := 1.5) -> void:
	pass


## How many frames [method mix] takes now with nothing left to render or to wait for: what a worker has made ahead ([method
## prefetch]). A reading heard as it is made hands it no more than this while it has sound in hand, so the app's thread renders
## none of the bed.
func ahead() -> int:
	return 1 << 30


## Wait for the worker, if one is running - before this is let go.
func finish() -> void:
	pass
