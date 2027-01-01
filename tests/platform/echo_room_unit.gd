extends "res://tests/unit_ok_case.gd"

## echo_room_unit - how much of what a child says the app's log takes ([Subprocess.EchoRoom]): all of what an ordinary one says,
## however long it runs (the control), a share of a flood, and every line of it again once it is calm.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=echo_room_unit`)


func _init() -> void:
	var calm := Subprocess.EchoRoom.new()
	var took := 0
	for i in 20000:
		took += int(calm.takes("[a] ", i * 40))
	_ok(took == 20000, "CONTROL: twenty lines a second are all taken (%d)" % took)
	var flood := Subprocess.EchoRoom.new()
	took = 0
	for i in 600000:
		took += int(flood.takes("[b] ", i / 10))
	_ok(took < 4000 + 60 * 40 + 1 and took >= 4000, "of a minute's flood a share is (%d of 600000)" % took)
	_ok(flood.takes("[b] ", 600000) and flood.left == 0, "calm again, what it says is taken")
	print("echo_room_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
