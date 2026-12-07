extends "res://tests/unit_ok_case.gd"

## made_sounds_unit - the sounds a show makes on its own, on the Sound card ([MadeSounds], [ShowSounds]). It holds:
##
## - each sound a show says it makes is an entry, in order, under the show's heading; one not made has its Test off, one made on;
## - a sound made since is shown made at the next read (rebuilt only when what it lists changed);
## - a sound the show can change has its Refine… (control: one it cannot, none);
## - a show that makes none shows nothing (the control), and the part stands hidden;
## - a show that keeps its own sounds per episode gives each a working × that takes it off, a padlock that turns, and "+ Add from
##   the Dex…" over its list (the control: a show that does not, each × grayed, no padlock, no Add).
##
##   a unit of tests/music/music_units_check.gd (`-- --only=made_sounds_unit`)

## A show saying what it makes.
class Stub extends ShowSounds:
	var list: Array = []

	func sounds() -> Array:
		return list

	var chat: WriterChat = null

	func heading() -> String:
		return "Made from the hands' acts"

	func chat_of(_key: String) -> WriterChat:
		return chat


## A show keeping its own sounds per episode: each can be locked and taken off, and brought back from the Dex.
class Own extends Stub:
	var locks := {}
	var gone: Array = []

	func locked_of(key: String) -> Variant:
		return bool(locks.get(key, true))

	func set_locked(key: String, on: bool) -> String:
		locks[key] = on
		return ""

	func remove_off(_key: String) -> String:
		return ""

	func remove(key: String) -> String:
		gone.append(key)
		return ""

	func dex() -> Array:
		return [KeptShelf.new(Library.versioned("made_sounds_unit"))]


func _init() -> void:
	var part := MadeSounds.new()
	var stub := Stub.new()
	stub.list = [{"key": "act:1", "name": "1. rub fur, left", "line": "made, 4 s", "tip": "It rubs the fur.",
		"path": "/nowhere/act1.wav"},
		{"key": "act:2", "name": "2. tap block, right", "line": "not made yet", "tip": "It taps.", "path": ""}]
	var shows: Array = [stub]
	part.follow(func() -> Array: return shows)
	var entries := part.find_children("*", "EntryCard", true, false)
	var tests := part.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.contains("Test"))
	_ok(part.visible and part.listed() == PackedStringArray(["act:1", "act:2"]) and entries.size() == 2 and tests.size() == 2
		and not (tests[0] as Button).disabled and (tests[1] as Button).disabled,
		"each sound a show makes is an entry, in order; one not made has its Test off (%d entries)" % entries.size())
	stub.list[1] = {"key": "act:2", "name": "2. tap block, right", "line": "made, 2 s", "tip": "It taps.",
		"path": "/nowhere/act2.wav"}
	part.refresh()
	tests = part.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.contains("Test") and not b.is_queued_for_deletion())
	_ok(tests.size() == 2 and tests.all(func(b: Button) -> bool: return not b.disabled), "a sound made since is shown made at the next read")
	var refines := part.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Refine…" and not b.is_queued_for_deletion())
	stub.chat = WriterChat.new()
	stub.list[0] = (stub.list[0] as Dictionary).merged({"line": "made, 5 s"}, true)
	part.refresh()
	var now_refines := part.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Refine…" and not b.is_queued_for_deletion())
	_ok(refines.is_empty() and now_refines.size() == 2,
		"a sound the show can change has its Refine… (control: one it cannot, none)")
	var xs := _x_buttons(part)
	_ok(xs.size() == 2 and xs.all(func(b: Button) -> bool: return b.disabled) and _locks(part).is_empty() and _adds(part).is_empty(),
		"the control: a show that keeps no sounds per episode has each × grayed, no padlock and no Add")
	var own := Own.new()
	own.list = stub.list.duplicate(true)
	shows[0] = own
	part.refresh()
	xs = _x_buttons(part)
	var locks := _locks(part)
	if xs.size() == 2 and locks.size() == 2:
		(xs[0] as Button).pressed.emit()
		(xs[0] as Button).pressed.emit()
		(locks[1] as Button).pressed.emit()
	_ok(xs.size() == 2 and not (xs[0] as Button).disabled and own.gone == ["act:1"] and own.locks.get("act:2") == false
		and _adds(part).size() == 1,
		"a show keeping its own sounds per episode: its × takes one off (%s), its padlock turns, and + Add is over the list"
			% str(own.gone))
	shows.clear()
	_ok(not part.refresh() and not part.visible, "a show that makes none shows nothing (the control)")
	part.free()
	print("made_sounds_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


static func _x_buttons(part: Node) -> Array:
	return part.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text == "×" and b.visible and not b.is_queued_for_deletion())


static func _locks(part: Node) -> Array:
	return part.find_children("Lock", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion())


static func _adds(part: Node) -> Array:
	return part.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text.begins_with("+ Add") and not b.is_queued_for_deletion())
