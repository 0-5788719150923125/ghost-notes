extends "res://tests/unit_case.gd"

## strict_names_unit - an unknown name is reported, never read silently as nothing ([Cameras], [Format], [ShowSounds]). It holds:
##
## - a camera field its sort does not declare, or an entry of no known sort, reads 0 and is reported once ([method Cameras.value];
##   control: a declared field unset reads its row's default and is not reported);
## - a Sway is a hand's alone: the creator's head, whose Sway is its own performance, is reported when handed to [method
##   Cameras.sway_at] and does not move (control: a sort with no Sway does not move and is not reported); every held sort declares
##   the whole of [constant Cameras.HELD], and no other sort does;
## - [method Format.uses] answers true for an unknown format or an unknown feature group, and reports it (control: a known format
##   and group answer as its row says, unreported); every row's `uses` names only [constant Format.FEATURES];
## - a [ShowSounds] that does not say its sounds lists none and is reported (control: a subclass that says them is not).
##
##   a unit of tests/music/music_units_check.gd (`-- --only=strict_names_unit`)

## A show saying its sounds.
class Says extends ShowSounds:
	func sounds() -> Array:
		return [{"key": "a", "name": "a", "line": "", "tip": "", "path": ""}]


## A show that forgot to.
class Silent extends ShowSounds:
	func heading() -> String:
		return "Silent"


var _fails := 0


func _init() -> void:
	_cameras()
	_media()
	_show_sounds()
	print("strict_names_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _cameras() -> void:
	_ok(is_equal_approx(Cameras.value({"sort": "seat"}, "height"), 46.0) and not Cameras.told("seat", "height"),
		"control: a declared field unset reads its default, unreported")
	_ok(Cameras.value({"sort": "seat", "lense": 40.0}, "lense") == 0.0 and Cameras.told("seat", "lense"),
		"a field its sort does not declare reads 0 and is reported, though the entry sets it")
	_ok(Cameras.value({"sort": "dice"}, "sway") == 0.0 and Cameras.told("dice", "sway"),
		"a field read from the wrong sort (the dice have no Sway) reads 0 and is reported")
	_ok(Cameras.value({"sort": "nope"}, "lens") == 0.0 and Cameras.told("nope", "lens"),
		"an entry of no known sort reads 0 and is reported")
	_ok(Cameras.sway_at(4.2, {"sort": "dice"}) == Vector3.ZERO and not Cameras.told("dice", ""),
		"control: a sort with no Sway does not move, unreported")
	_ok(Cameras.sway_at(4.2, {"sort": "creator", "sway": 2.0}) == Vector3.ZERO and Cameras.told("creator", "sway"),
		"the creator's head, whose Sway is its own performance, does not move by Cameras.sway_at and is reported")
	_ok(Cameras.sway_at(4.2, {"sort": "chair"}) != Vector3.ZERO and not Cameras.told("chair", "sway_speed"),
		"the chair, held by a hand, sways")
	var bad: Array = []
	for k in Cameras.REGISTRY:
		var fields: Dictionary = Registry.field(Cameras.REGISTRY, k, "fields", {})
		var whole := Cameras.HELD.all(func(f: String) -> bool: return fields.has(f))
		if bool(Registry.field(Cameras.REGISTRY, k, "held", false)) != whole:
			bad.append(k)
	_ok(bad.is_empty() and not Cameras.HELD.is_empty(), "a sort is held exactly where it declares the whole of HELD (not: %s)"
		% str(bad))


func _media() -> void:
	_ok(Format.uses("book", "camera") and not Format.uses("full", "camera") and not Format.told("format", "book")
		and not Format.told("feature", "camera"), "control: a known format and group answer as its row says, unreported")
	_ok(Format.uses("no_such_format", "camera") and Format.told("format", "no_such_format"),
		"an unknown format answers true and is reported")
	_ok(Format.uses("full", "flourish") and Format.told("feature", "flourish"),
		"an unknown feature group answers true and is reported")
	var bad: Array = []
	for k in Format.REGISTRY:
		for f in Registry.field(Format.REGISTRY, k, "uses", []):
			if not String(f) in Format.FEATURES:
				bad.append("%s %s" % [k, f])
	_ok(bad.is_empty(), "every row's uses names a known group (not: %s)" % str(bad))


func _show_sounds() -> void:
	var says := Says.new()
	_ok(says.sounds().size() == 1 and not ShowSounds.told(says.get_script()),
		"control: a show that says its sounds is not reported")
	var silent := Silent.new()
	_ok(silent.sounds().is_empty() and ShowSounds.told(silent.get_script()),
		"a show that does not say its sounds lists none and is reported")
