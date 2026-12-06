extends "res://tests/unit_ok_case.gd"

## picture_style_unit - the picture style kept once and named by version in a note's look ([method Illustrations.look],
## [method Library.refer]).
##
##   a unit of tests/format/format_units_check.gd (`-- --only=picture_style_unit`)
##
## - Where the library may be written, the look block names its style `{kept, v}` and carries no style text or instructions of its
##   own; set back on a session whose style has moved since, the style and the instructions are the kept version's, and
##   [method Illustrations.style_in] reads them. A style changed names another version, and the first still reads as it was.
## - Controls: a library that cannot be written keeps the style whole in the block, as a block from before does, and such a block
##   (a map by kind, or a bare string) is read as it is; a version this library has not is said, and no style is taken - but
##   the look names that version still until the style is changed, and then names one anew.

const HOME := "user://picture_style_unit"
const I := preload("res://src/format/illustrations.gd")


func _init() -> void:
	print("picture_style_unit")
	var keep_root := Library.root
	var keep_aside := KeptVersions.root_aside
	Files.remove_tree(HOME)
	Library.root = HOME.path_join("library")
	KeptVersions.root_aside = HOME
	Library.hold_ms = 0
	I.use_for_test({})
	I.set_style("muted watercolor", "image")
	I.set_style("ballpoint", "sketch")
	var look: Dictionary = I.look()
	_ok(Library.is_ref(look.get("style")) and not look.has("reference_prompt") and not look.has("self_reference_prompt"),
		"the look names its style by version and carries none of its words: %s" % str(look))
	I.set_style("crayon", "image")
	var errs: PackedStringArray = I.set_look(look)
	_ok(errs.is_empty() and I.style("image") == "muted watercolor" and I.style("sketch") == "ballpoint"
		and I.ref_prompt("references", "image") == I.ref_default("references", "image"),
		"set back, the style and the instructions are the kept version's (%s)" % str(errs))
	_ok(I.style_in(look) == "muted watercolor" and I.style_in(look, "sketch") == "ballpoint",
		"the style a look names is read through it")
	I.set_style("charcoal", "image")
	var moved: Dictionary = I.look()
	_ok(Library.is_ref(moved.get("style")) and moved["style"] != look["style"] and I.style_in(look) == "muted watercolor"
		and I.style_in(moved) == "charcoal", "a style changed names another version, and the first still reads as it was")
	_ok(I.style_in({"style": {"image": "ink"}}) == "ink" and I.style_in({"style": "bare"}) == "bare"
		and I.style_in({"style": "bare"}, "sketch") == "",
		"the control: a block from before - a map by kind, or a bare string - is read as it is")
	errs = I.set_look({"style": {"kept": "Pictures", "v": "0000000000000000"}})
	_ok(errs.size() == 1 and errs[0].contains("picture style") and I.style("image") == "",
		"the control: a version this library has not is said, and no style is taken (%s)" % str(errs))
	_ok(I.look().get("style") == {"kept": "Pictures", "v": "0000000000000000"},
		"while the style is not changed, the look names the version it named, never the defaults")
	I.set_style("pastel", "image")
	var named_anew: Dictionary = I.look()
	_ok(Library.is_ref(named_anew.get("style")) and String(named_anew["style"]["v"]) != "0000000000000000",
		"the control: changed, the style is kept and named anew (%s)" % str(named_anew.get("style")))
	Library.root = Library.ROOT
	I.set_style("gouache", "image")
	var whole: Dictionary = I.look()
	_ok(whole.get("style") is Dictionary and String((whole["style"] as Dictionary).get("image", "")) == "gouache"
		and whole.has("reference_prompt"), "the control: a library this session cannot write keeps the style whole: %s"
			% str(whole.get("style")))
	Library.hold_ms = Library.HOLD_MS
	Library.root = keep_root
	KeptVersions.root_aside = keep_aside
	I.use_for_test({})
	Files.remove_tree(HOME)
	print("picture_style_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
