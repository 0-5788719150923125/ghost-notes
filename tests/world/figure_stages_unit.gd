extends "res://tests/unit_ok_case.gd"

## figure_stages_unit - a 3D figure designed in stages ([FigureTools] `stage`, data/figures/stages.json): what each stage says is
## read only when the designer enters it.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=figure_stages_unit`)
##
## - THE SYSTEM PROMPT NAMES THE STAGES AND HOLDS NO PROPS' LANGUAGE for a designer with tools (CONTROL: with none, it holds it
##   whole), and stays a fraction of its size.
## - THE COSTUME STAGE GIVES THE PROPS' LANGUAGE, a part at a time: it names the parts, and one read by `stage`'s `part` holds
##   the language's words (CONTROL: the body stage does neither); a stage that is not one is refused.
## - A COMPARE IN A STAGE WITH A GATE SAYS IT, and whether it is reached (CONTROL: a stage without one says none).
##
## Group: figures


func _initialize() -> void:
	print("figure_stages_unit")
	var worn := FigureDesign.worn_language()
	var info := {"name": "Small", "worn_language": worn, "stages": FigureTools.stages_said(), "joints": "", "slots": ""}
	var with := WriterChat.system_of(info, true, FigureTools.RULES)
	var without := WriterChat.system_of(info, false, FigureTools.RULES)
	var language := FigureDesign._thing_language()     # the same with or without props in the library
	var marker := language.substr(language.length() / 2, 60)
	_ok(not with.contains(marker) and with.contains("WORK IN STAGES") and with.contains("costume ("),
		"with tools, the system prompt names the stages and holds no props' language (%d chars, %d without tools)"
			% [with.length(), without.length()])
	_ok(without.contains(marker) and with.length() * 2 < without.length(), "CONTROL: with no tools, it holds the language whole")
	var tools := FigureTools.new()
	var costume := String(tools._stage({"name": "costume"}).get("text", ""))
	var body := String(tools._stage({"name": "body"}).get("text", ""))
	var in_part := false
	for k: Variant in FigureDesign.thing_parts():
		in_part = in_part or String(tools._stage({"name": "costume", "part": String(k)}).get("text", "")).contains(marker)
	_ok(costume.contains("THE COSTUME STAGE") and costume.contains("HOW A THING IS WRITTEN") and costume.contains("shapes")
		and in_part, "the costume stage gives the props' language, a part at a time")
	_ok(body.contains("THE BODY STAGE") and not body.contains(marker) and not body.contains("HOW A THING IS WRITTEN"),
		"CONTROL: the body stage does neither")
	_ok(tools._stage({"name": "shoes"}).has("error"), "a stage that is not one is refused")
	var mute: Array = []
	for st: Variant in FigureTools.STAGES:
		if String(tools._stage({"name": st}).get("text", "")).strip_edges().is_empty():
			mute.append(st)
	_ok(mute.is_empty(), "every stage of data/figures/stages.json has its words: %s without" % str(mute))
	tools._stage({"name": "costume"})
	var gate := float((FigureTools.STAGES["costume"] as Dictionary)["gate"])
	var said := tools.reply("compared", {"sheet": 1, "views": "", "score": "0.9", "was": "", "stalled": false, "stage": "costume",
		"gate": str(gate), "reached": 0.9 >= gate})
	var none := tools.reply("compared", {"sheet": 1, "views": "", "score": "0.9", "was": "", "stalled": false, "stage": "body",
		"gate": "", "reached": false})
	_ok(said.contains("costume stage is done at %s: reached" % str(gate)) and not none.contains("stage is done"),
		"a compare in a stage with a gate says it and that it is reached (CONTROL: none without): %s" % said)
	print("figure_stages_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)
