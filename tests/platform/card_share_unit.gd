extends "res://tests/unit_ok_case.gd"

## card_share_unit - how the graphics card is divided between the Ghost Notes drawing on it ([method CardShare.share]). No card.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=card_share_unit`)
##
## - Alone, one may take all that is given out.
## - Between those that want more than there is, it goes by weight, and no more than there is in all.
## - What one does not need is the others' (control: one that needs it all leaves its part alone).
## - What is said in the folder is read by the others, until it is not said again.


func _init() -> void:
	var most := CardShare.MOST
	_ok(is_equal_approx(CardShare.share(4.0, []), most), "alone: all there is")
	var greedy := Vector2(1.0, 5.0)
	_ok(is_equal_approx(CardShare.share(4.0, [greedy]), most * 0.8) and is_equal_approx(
		CardShare.share(1.0, [Vector2(4.0, 5.0)]), most * 0.2), "the window in use has four parts to a probe's one")
	var sum := CardShare.share(4.0, [greedy, Vector2(0.5, 9.0)]) + CardShare.share(1.0, [Vector2(4.0, 9.0),
		Vector2(0.5, 9.0)]) + CardShare.share(0.5, [Vector2(4.0, 9.0), greedy])
	_ok(is_equal_approx(sum, most), "all of them together are never more than there is (%.3f)" % sum)
	_ok(is_equal_approx(CardShare.share(1.0, [Vector2(4.0, 0.05)]), most - 0.05),
		"what the window does not need is the probe's")
	_ok(is_equal_approx(CardShare.share(1.0, [Vector2(4.0, 0.05), Vector2(1.0, 9.0)]), (most - 0.05) / 2.0),
		"...and is divided between those that do")
	_said()
	print("card_share_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _said() -> void:
	CardShare.at = OS.get_temp_dir().path_join("card_share_unit_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(CardShare.at)
	CardShare.say(CardShare.at.path_join("1"), 1.0, 0.2)
	CardShare.say(CardShare.at.path_join(str(OS.get_process_id())), 4.0, 0.2)
	_ok(CardShare._others().size() == 1, "another's word is read, one's own left out")
	OS.execute("touch", PackedStringArray(["-d", "20 seconds ago", CardShare.at.path_join("1")]))
	_ok(CardShare._others().is_empty(), "THE CONTROL: one unheard for long counts for nothing")
	Files.remove_tree(CardShare.at)
	CardShare.at = ""
