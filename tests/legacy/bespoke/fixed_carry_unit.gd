extends "res://tests/unit_case.gd"

## fixed_carry_unit - what a new table show's episode carries locked from the one it was begun from stands fixed on its table
## ([method FixedTable.carried], [EpisodeOwn]), on a made episode (tests/fixtures/episode_own/table/1) and a new one begun from
## it.
##
##     a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=fixed_carry_unit`)
##
## A thing a hand locked there stands fixed here, where and as it stood, with the materials it wears and no others; one no hand
## locked does not (the control: a prop is unlocked until locked). A thing of the same name the brief fixes stays the brief's. A
## prop a hand put on before the table is set stands with no place, its name numbered where a carried thing has it. An episode
## begun from none carries nothing (the control: the brief's fixed things as they are).

const MADE := "res://tests/fixtures/episode_own/table/1"
const NEW := "res://tests/fixtures/episode_own/table/2"

var fails := 0


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		fails += 1


func _init() -> void:
	# (a test session keeps an episode's own in memory: nothing is written into the fixture)
	EpisodeOwn.write(NEW, {"from": "1", "locked": ["the brass lamp"]})
	var got := FixedTable.carried({}, NEW)
	var names := FixedTable.names(got)
	var lamp: Dictionary = (got.get("things", [{}]) as Array)[0]
	_check(names == ["the brass lamp"] and lamp.get("at") == [10.0, 5.0] and float(lamp.get("turn", 0.0)) == 30.0,
		"a thing locked on the table before stands fixed on the new one, where it stood (%s)" % [got.get("things")])
	_check(not names.has("the clay cup"), "control: one no hand locked is the set dresser's to set again or not")
	_check((got.get("materials", {}) as Dictionary).keys() == ["brass"],
		"it carries the materials it wears and no others (%s)" % [(got.get("materials", {}) as Dictionary).keys()])
	var brief := {"things": [{"name": "The Brass Lamp", "at": [0.0, 0.0]}]}
	var both := FixedTable.carried(brief, NEW)
	_check(FixedTable.names(both) == ["the brass lamp"] and ((both["things"] as Array)[0] as Dictionary)["at"] == [0.0, 0.0],
		"a thing of the same name the brief fixes stays the brief's (%s)" % [both.get("things")])
	EpisodeOwn.write(NEW, {"from": "1", "locked": ["the brass lamp"], "added": [{"name": "the brass lamp",
		"thing": {"name": "the brass lamp", "parts": [{"shape": "ball", "size": [4, 4, 4], "material": "tin"}]},
		"materials": {"tin": {"kind": "metal", "color": "#aaaaaa"}}}]})
	var added := FixedTable.carried({}, NEW)
	_check(FixedTable.names(added) == ["the brass lamp", "the brass lamp 2"] and FixedTable.placed_by_dresser(added)
		== ["the brass lamp 2"]
		and (added["materials"] as Dictionary).has("tin"),
		"a prop put on before the table is set stands with no place, its name numbered (%s)" % [FixedTable.names(added)])
	_check(FixedTable.carried(brief, MADE) == brief and FixedTable.carried({}, "") == {},
		"control: an episode begun from none carries nothing")
	_check(not FileAccess.file_exists(NEW.path_join(EpisodeOwn.FILE)), "a test session writes nothing into an episode's folder")
	print("fixed_carry_unit: %s" % ("ALL OK" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
