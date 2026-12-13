extends "res://tests/unit_ok_case.gd"

## story_time_unit - the time in a story across its cuts ([StoryTime]), in a night at a lighthouse. It holds:
##
## - it runs on as the show does, is set to each hour as it is told and counted back before the first (control: with no hour told
##   it is the show's own time);
## - an hour earlier in the day than the last is the next day's, so what goes on through a cut has gone on for the hours the story
##   says (control: in the show's own time, seconds).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=story_time_unit`)


func _init() -> void:
	var night := StoryTime.new()
	_ok(is_equal_approx(night.at(42.0), 42.0), "control: with no hour told it is the show's own time")
	night.set_at(10.0, 12.0, 22.0 * 3600.0)
	night.set_at(100.0, 101.0, 3600.0)
	_ok(is_equal_approx(night.at(12.0), 22.0 * 3600.0) and is_equal_approx(night.at(50.0), 22.0 * 3600.0 + 38.0)
		and is_equal_approx(night.at(0.0), 22.0 * 3600.0 - 12.0), "it runs on from the hour told, and back before it")
	_ok(is_equal_approx(night.at(99.9), 22.0 * 3600.0 + 87.9) and is_equal_approx(night.at(101.0), 25.0 * 3600.0),
		"the next hour takes over as it is told, one in the morning the next day's")
	_ok(is_equal_approx(night.between(50.0, 120.0), 3.0 * 3600.0 - 19.0)
		and is_equal_approx(StoryTime.new().between(50.0, 120.0), 70.0)
		and night.between(120.0, 50.0) == 0.0,
		"what goes on through a cut has gone on for hours (%.0f s; control, the show's own time: 70 s)"
			% night.between(50.0, 120.0))
	print("story_time_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
