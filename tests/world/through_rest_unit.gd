extends "res://tests/unit_ok_case.gd"

## A show stopped and begun again, as a reading said live does at every seek ([ThroughPart], [ShowFeed]): a unit of
## tests/world/world_units_check.gd (`-- --only=through_rest_unit`)
##
## - The world seen through a ribbon's back outlives the views it was seen in, and stands in new ones (control: the views go).
## - Another world in its place, and it is let go.
## - A show begun part way says where it is in the whole of it, and how long that is about; one begun at its top says its clock's
##   (control).


class AsTold extends ShowFeed:
	var at := 0.0
	var long := 0.0

	func show_time() -> float:
		return at

	func show_length() -> float:
		return long


func _init() -> void:
	var feed := AsTold.new()
	feed.at = 3.0
	feed.long = 90.0
	_ok(feed.whole_time() == 3.0 and feed.whole_length() == 90.0, "THE CONTROL: begun at its top, the clock is the show's")
	feed.part_way = true
	feed.part_from = 60.0
	feed.whole_about = 175.0
	_ok(feed.whole_time() == 63.0 and feed.whole_length() == 175.0, "begun a minute in, it is a minute in")
	feed.part_way = false
	_ok(feed.whole_time() == 3.0 and feed.whole_length() == 90.0, "...and from the top again it is not")
	var part := ThroughPart.new()
	var root := Node3D.new()
	var view := SubViewport.new()
	view.add_child(root)
	part._of = {"root": root}
	part._stage = view
	part.release()
	_ok(view.is_queued_for_deletion() and is_instance_valid(root) and root.get_parent() == null and part._of.is_empty(),
		"a show stopped lets its view go and keeps the world")
	part._stand({})
	_ok(not is_instance_valid(root), "another world in its place, and it is let go")
	part.free()
	feed.free()
	quit(1 if _fails > 0 else 0)
