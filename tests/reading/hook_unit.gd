extends "res://tests/unit_ok_case.gd"

## An episode's hook in the line its video goes up in (src/reading/show_publish.gd, `%hook%` in src/core/macros.gd): a unit of
## tests/reading/reading_units_check.gd (`-- --only=hook_unit`)
##
## - The line a hook goes up in is the template with the show's name filled and the hook's place marked; a line naming no hook
##   shows none (control: the default title shows nothing for a hook to fill).
## - A line naming the hook fills it, and the show's own tag after it stands as written; with no hook the episode's title does.
## - Every macro kept as a field has its row on the Episodes card, and the tooltips name each macro there is.

const Macros := preload("res://src/core/macros.gd")


func _init() -> void:
	_ok(ShowPublish.hook_shape("%hook% #RisingHigh", {"title": "Rising High"}) == "[hook] #RisingHigh",
		"the hook's line marks where it stands: %s" % ShowPublish.hook_shape("%hook% #RisingHigh", {"title": "Rising High"}))
	_ok(ShowPublish.hook_shape("%title%: %episode%", {"title": "Rising High"}) == "",
		"control: a line naming no hook shows none")
	_ok(ShowPublish.hook_shape("%title% - %hook%", {"title": "Rising High"}) == "Rising High - [hook]",
		"the show's name is filled round it")
	var line := Macros.line("%hook% #RisingHigh", {"hook": "Two friends at 1 a.m. in a neon city", "title": "Rising High"})
	_ok(line == "Two friends at 1 a.m. in a neon city #RisingHigh", "the hook filled, the tag after it as written: %s" % line)
	_ok(Macros.line("%hook% #RisingHigh", {"hook": "", "episode": "Dystopia"}) == "Dystopia #RisingHigh",
		"with no hook, the episode's title stands for it")
	_ok(Macros.line("%hook% #RisingHigh", {"hook": "A line", "episode": "Dystopia"}) == "A line #RisingHigh",
		"control: with one, it is the hook")
	for k in Macros.fields():
		_ok(ScriptWriter.FIELDS.has(k) and ScriptWriter.tip_of(k).contains(Registry.label(Macros.ROWS, k)),
			"%s is a field of the Episodes card, its tooltip naming the macro" % k)
	_ok(Macros.fields().has("hook") and not Macros.fields().has("date"), "the hook is one of them (control: a date is not)")
	for k: String in Macros.ROWS:
		_ok(ScriptWriter.tip_of("byline").contains(Registry.label(Macros.ROWS, k)), "the Byline's tooltip names %s" % k)
	quit(1 if _fails > 0 else 0)
