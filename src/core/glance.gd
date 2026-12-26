extends RefCounted
class_name Glance

## Glance - one look at how things stand, in which each thing asked is worked out once ([method once]): what lists many rows asks
## the same few things of the same files over and over, and nothing changes while it looks. While one is open, what asks through
## [method once] is answered from it; with none open it is worked out each time, as whoever acts on an answer needs it.
##
##     var look := Glance.new()
##     look.open()          # only while looking: never across a frame, nor over anything that acts on what it reads
##     ...
##     look.close()         # what it found is kept, for it to be opened again
##
## It is the app's thread's alone: a worker asking meanwhile works its own out.
##
## Test: tests/core/glance_unit.gd.

static var _now: Glance = null

var _found := {}


func open() -> void:
	_now = self


func close() -> void:
	if _now == self:
		_now = null


## Whether one is open to whoever asks: never to a worker.
static func is_open() -> bool:
	return _now != null and OS.get_thread_caller_id() == OS.get_main_thread_id()


## What [param make] answers for [param of] (what it is of and what is asked of it, told apart by value): as the open look found
## it, else asked now.
static func once(of: Array, make: Callable) -> Variant:
	if _now == null or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return make.call()
	var look := _now
	if not look._found.has(of):
		look._found[of] = make.call()
	return look._found[of]
