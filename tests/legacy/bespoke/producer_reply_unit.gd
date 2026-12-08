extends "res://tests/unit_case.gd"

## producer_reply_unit - a step's reply refused, as its warning says it ([method TableProducer._replied]) and as a character's
## kit reader's reply is refused ([method TableProducer._land_kit]'s words), on made replies.
##
## - A REFUSED REPLY IS QUOTED: its start on one line, cut with an ellipsis past [constant TableProducer.REPLY_QUOTED]
##   characters (CONTROL: nothing said quotes nothing).
## - A KIT READER'S REPLY IS REFUSED FOR WHAT IT LACKS: prose is not the JSON asked for, JSON with no `carries` list lacks the
##   list (CONTROL: the JSON asked for is read, an empty list included).
##
##     a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=producer_reply_unit`)

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	# A REFUSED REPLY IS QUOTED
	var short := TableProducer._replied({"text": "Pocket carries\na sword."})
	_check(short == " (it replied: \"Pocket carries a sword.\")", "a short reply is quoted whole on one line: %s" % short)
	var long := TableProducer._replied({"text": "x".repeat(TableProducer.REPLY_QUOTED + 50)})
	_check(long.length() == TableProducer.REPLY_QUOTED + " (it replied: \"…\")".length() and long.ends_with("…\")"),
		"a long one is cut with an ellipsis: %d characters" % long.length())
	_check(TableProducer._replied({"text": "  \n "}).is_empty() and TableProducer._replied({}).is_empty(),
		"CONTROL: nothing said quotes nothing")

	# A KIT READER'S REPLY IS REFUSED FOR WHAT IT LACKS
	var ep := TableEpisode.new()
	var prod := TableProducer.new(ep, {})
	var prose := prod._land_kit("kit:1", "Pocket carries a sword at his left hip.")
	var bare := prod._land_kit("kit:1", "{\"build\": {\"heads\": 3}}")
	_check(prose == "the reply was not the JSON asked for", "prose is not the JSON asked for: %s" % prose)
	_check(bare == "the reply's JSON has no list of what the character carries", "JSON with no list lacks it: %s" % bare)
	_check(CarriedKit.from_reply("{\"carries\": [], \"build\": {\"heads\": 3}}") is Array
		and CarriedKit.from_reply("{\"carries\": [{\"thing\": \"sword_hip\", \"side\": \"left\"}]}") is Array,
		"CONTROL: the JSON asked for is read, an empty list included")
	print("producer_reply_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
