extends "res://tests/unit_case.gd"

## heard_unit - the words heard as a frame reads them ([FormatPart.Heard]): each word's `t0` and `t1` read off the words a
## stand-in for the subtitles holds. It holds:
##
## - the words' times are read in order, and a grown reading is read on: the words already read are not read again (control: a
##   fresh read of the same words sees a word edited after it was read);
## - another reading (another array, even as long) and fewer words are read from the first again;
## - with no words heard there are no times.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=heard_unit`)

var _fail := 0


## What a format is handed as the words' clock and words ([method FormatPart.heard_words]).
class Said extends RefCounted:
	var words: Array = []


func _init() -> void:
	var said := Said.new()
	said.words = [{"text": "one", "t0": 1.0, "t1": 1.4}, {"text": "two", "t0": 1.5, "t1": 1.9}]
	var heard := FormatPart.Heard.new()
	heard.read_on(said)
	_ok(heard.t0 == PackedFloat64Array([1.0, 1.5]) and heard.t1 == PackedFloat64Array([1.4, 1.9]),
		"the words' times are read in order (%s, %s)" % [heard.t0, heard.t1])
	(said.words[0] as Dictionary)["t0"] = 9.0
	said.words.append({"text": "three", "t0": 2.0, "t1": 2.3})
	heard.read_on(said)
	_ok(heard.t0 == PackedFloat64Array([1.0, 1.5, 2.0]), "a grown reading is read on, the words read before kept (%s)" % heard.t0)
	_ok(FormatPart.Heard.new().read_on(said).t0[0] == 9.0, "CONTROL: a fresh read sees the word edited after it was read")
	said.words = [{"text": "uno", "t0": 4.0, "t1": 4.2}, {"text": "dos", "t0": 4.5, "t1": 4.8},
		{"text": "tres", "t0": 5.0, "t1": 5.5}]
	heard.read_on(said)
	_ok(heard.t0 == PackedFloat64Array([4.0, 4.5, 5.0]) and heard.t1[2] == 5.5,
		"another reading as long is read from the first again (%s)" % heard.t0)
	said.words.resize(1)
	heard.read_on(said)
	_ok(heard.t0 == PackedFloat64Array([4.0]), "fewer words are read again (%s)" % heard.t0)
	_ok(heard.read_on(null).t0.is_empty() and heard.t1.is_empty(), "with no words heard there are no times")
	print("heard_unit: %s" % ("ALL OK" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1
