extends "res://tests/unit_ok_case.gd"

## lifted_aside_unit - things moved aside while the words they hide are read ([LiftedAside]): a cloth over a board, drawn back a
## couple of seconds ahead and let fall at once.
##
## - It is all the way up as long before its first word as the row says, where that word's time is known, and down again once its
##   last is read (control: one over words not read yet stays down).
## - Where it is not known, it begins so many words ahead.
## - Up less than its least, it stays though the reading has left it; sent down, it goes whatever it hides.
## - Forgotten, all are down.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=lifted_aside_unit`)

const CLOTH := {"secs": 0.5, "early": 2.0, "words": 3, "least": 1.0}


func _init() -> void:
	var cloth := LiftedAside.new(CLOTH)
	var up_at := _when(cloth, 40, 44, 10.0, true, 0.0)
	_ok(absf(up_at - 8.0) < 0.1, "all the way up two seconds ahead (%.2f, its word at 10)" % up_at)
	_ok(cloth.up(2) == 0.0, "control: one over words far off stays down")
	var down_at := _when(cloth, 40, 44, 10.0, false, up_at)
	_ok(absf(down_at - 11.75) < 0.2, "down once its last word is read (%.2f, the next at 11.25)" % down_at)
	var blind := LiftedAside.new(CLOTH)
	blind.begin(0.0, 0.1, 36)
	blind.see(1, 40, 44, -1.0, false)
	var before := blind.up(1)
	blind.begin(0.1, 0.1, 37)
	blind.see(1, 40, 44, -1.0, false)
	_ok(before == 0.0 and blind.up(1) > 0.0, "not knowing when, three words ahead")
	blind.begin(0.2, 0.1, 60)
	blind.see(1, 40, 44, -1.0, false)
	_ok(blind.up(1) > 0.2, "left at once, it stays up its least")
	blind.begin(0.3, 0.1, 42)
	blind.see(1, 40, 44, -1.0, true)
	_ok(blind.up(1) < 0.3, "sent down, it goes though its words are read")
	blind.forget()
	_ok(blind.up(1) == 0.0, "forgotten, it is down")
	quit(0 if _fails == 0 else 1)


## When [param cloth]'s first thing is all the way up (or down), a word said each quarter second from 0.
func _when(cloth: LiftedAside, first: int, last: int, said: float, up: bool, from: float) -> float:
	var t := from
	while t < 30.0:
		cloth.begin(t, 0.05, int(t / 0.25))
		cloth.see(1, first, last, said, false)
		cloth.see(2, 400, 410, 100.0, false)
		if cloth.up(1) == (1.0 if up else 0.0):
			return t
		t += 0.05
	return INF
