extends "res://tests/unit_case.gd"

## producer_reply_unit - a step's reply refused, as its warning says it ([method ShowProducer._replied]) and as a character's
## kit reader's reply is refused ([method CarriedKit.landed]'s words), on made replies.
##
## - A REFUSED REPLY IS QUOTED: its start on one line, cut with an ellipsis past [constant ShowProducer.REPLY_QUOTED]
##   characters (CONTROL: nothing said quotes nothing).
## - A KIT READER'S REPLY IS REFUSED FOR WHAT IT LACKS: prose is not the JSON asked for, JSON with no `carries` list lacks the
##   list (CONTROL: the JSON asked for is read, an empty list included).
## - ANOTHER TRY IS HANDED THE ANSWER THAT COULD NOT BE KEPT and why, once (CONTROL: a first try is handed nothing).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=producer_reply_unit`)

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	# A REFUSED REPLY IS QUOTED
	var short := ShowProducer._replied({"text": "Pocket carries\na sword."})
	_check(short == " (it replied: \"Pocket carries a sword.\")", "a short reply is quoted whole on one line: %s" % short)
	var long := ShowProducer._replied({"text": "x".repeat(ShowProducer.REPLY_QUOTED + 50)})
	_check(long.length() == ShowProducer.REPLY_QUOTED + " (it replied: \"…\")".length() and long.ends_with("…\")"),
		"a long one is cut with an ellipsis: %d characters" % long.length())
	_check(ShowProducer._replied({"text": "  \n "}).is_empty() and ShowProducer._replied({}).is_empty(),
		"CONTROL: nothing said quotes nothing")

	# A KIT READER'S REPLY IS REFUSED FOR WHAT IT LACKS
	var ep := Episode.new()
	ep.pipeline = Pipeline.of("table")
	var prod := ShowProducer.new(ep, {})
	var prose := prod._lands("kit:1", "Pocket carries a sword at his left hip.")
	var bare := prod._lands("kit:1", "{\"build\": {\"heads\": 3}}")
	_check(prose == "the reply was not the JSON asked for", "prose is not the JSON asked for: %s" % prose)
	_check(bare == "the reply's JSON has no list of what the character carries", "JSON with no list lacks it: %s" % bare)
	_check(CarriedKit.from_reply("{\"carries\": [], \"build\": {\"heads\": 3}}") is Array
		and CarriedKit.from_reply("{\"carries\": [{\"thing\": \"sword_hip\", \"side\": \"left\"}]}") is Array,
		"CONTROL: the JSON asked for is read, an empty list included")

	# ANOTHER TRY IS HANDED THE ANSWER THAT COULD NOT BE KEPT
	var asks := AskedSteps.of(prod)
	prod._tries["distribution"] = 1
	asks.land("distribution", {"ok": true, "text": "{\"distributions\": \"none of them\"}"})
	prod._tries["distribution"] = 2
	var second := asks._with_unkept("distribution", "THE QUESTION")
	_check(second.begins_with("THE QUESTION") and second.contains("none of them") and second.contains("could not be used"),
		"another try has the last answer and why it was not kept: %s" % second.left(300))
	_check(asks._with_unkept("distribution", "THE QUESTION") == "THE QUESTION", "...once")
	prod._tries["distribution"] = 1
	asks.land("distribution", {"ok": true, "text": "nothing"})
	_check(asks._with_unkept("distribution", "THE QUESTION") == "THE QUESTION", "CONTROL: a first try is handed nothing")
	print("producer_reply_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
