extends "res://tests/unit_ok_case.gd"

## Test for a voice's own Hesitations read from a block written when one Hesitate row held for every voice
## ([method ReadingCast._hesitate_each]).
##
##   a unit of tests/reading/reading_units_check.gd (`-- --only=hesitate_unit`)
##
## - THE OLD ROWS COME TO EACH VOICE: a block whose Hesitation was 2 s gives it to every voice keeping none of its own, one that
##   keeps its own keeping it; a block with Hesitate off gives every such voice none (0 s).
## - AS A NEW CAST HELD THEM THEY SAY NOTHING (the control): rows at 1.5 s and on leave each voice at its own default.


func _init() -> void:
	var rows := {"Ann": {"pace": 1.0}, "Bo": {"hesitate": 0.8}}
	var cast := _cast()
	ReadingCast._hesitate_each(cast, rows, {"hesitate": 2.0, "hesitate_on": true})
	_ok(is_equal_approx(float(cast["Ann"]["hesitate"]), 2.0) and is_equal_approx(float(cast["Bo"]["hesitate"]), 0.8),
		"the old Hesitation comes to a voice keeping none of its own, and one keeping its own keeps it (%s)" % str(cast))
	cast = _cast()
	ReadingCast._hesitate_each(cast, rows, {"hesitate": 1.5, "hesitate_on": false})
	_ok(is_zero_approx(float(cast["Ann"]["hesitate"])) and is_equal_approx(float(cast["Bo"]["hesitate"]), 0.8),
		"Hesitate off gives a voice keeping none of its own no rest (%s)" % str(cast))
	cast = _cast()
	ReadingCast._hesitate_each(cast, rows, {"hesitate": 1.5, "hesitate_on": true})
	_ok(is_equal_approx(float(cast["Ann"]["hesitate"]), Delivery.HESITATE_DEFAULT),
		"the control: rows as a new cast held them leave a voice at its default (%s)" % str(cast))
	print("hesitate_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Two voices as a block's rows merged: Ann at the defaults, Bo resting 0.8 s.
static func _cast() -> Dictionary:
	return {"Ann": ReadingPanel.SLOT_DEFAULTS.duplicate(true), "Bo": ReadingPanel.SLOT_DEFAULTS.merged({"hesitate": 0.8}, true)}
