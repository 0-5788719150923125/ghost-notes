extends "res://tests/unit_ok_case.gd"

## handset_unit - how a handset is worked, as a row ([Handset]), on a ship's radio handset: heavy on its hook, never dialed long,
## its far end answering at once. It holds:
##
## - its row reads, and how long it is to the voice is worked from its own numbers, for one dialed, one that rang and one lying
##   open (control: the flip phone's are its own);
## - a message is read by its words, and an answer to one waits for its length, no longer than it says;
## - it is silent in what its row does not name (control: the flip phone is heard shutting).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=handset_unit`)

const RADIO := {"label": "Radio handset", "blurb": "A ship's, on a hook by the wheel.", "screen": "flip_phone", "pad": "phone",
	"lift": 0.5, "dial": 0.2, "far_rings": 1, "far_on": 0.1, "answer": 0.2, "pick_up": 0.9, "chime": 0.0, "read_lift": 1.0,
	"read_word": 0.5, "read_beat": 0.0, "think": 1.0, "think_most": 3.0, "arc": 0.2,
	"moved": {"opened": [{"what": "click"}]}, "heard": {"rings": {"kind": "bell"}}}


func _init() -> void:
	_ok(Schema.problems(RADIO, Handset.SCHEMA, "row").is_empty(), "the radio's row reads (%s)"
		% [Schema.problems(RADIO, Handset.SCHEMA, "row")])
	var h := Handset.new(RADIO)
	var phone := Handset.of("flip_phone")
	_ok(is_equal_approx(h.reached("dial"), 1.0) and is_equal_approx(h.reached("answer"), 0.7)
		and is_equal_approx(h.reached("pick_up"), 0.9)
		and phone.reached("dial") > 6.0,
		"it is as long to the voice as its own numbers make it (%.2f s dialed; control, the flip phone's: %.2f)"
		% [h.reached("dial"), phone.reached("dial")])
	_ok(is_equal_approx(h.read_secs("come about now"), 2.5) and h.answer_wait("aye") < h.answer_wait("aye sir")
		and is_equal_approx(h.answer_wait("x".repeat(400)), 3.0),
			"a message is read by its words, and answered no later than it says")
	_ok(h.rise("hook", "ear", "hook") == 0.2 and h.rise("ear", "read", "hook") == h.arc_held,
		"a hand lifts it out of its own place")
	_ok((h.moved["shut"] as Array).is_empty() and not h.heard.has("chimes") and (h.moved["opened"] as Array).size() == 1
		and (phone.moved["shut"] as Array).size() == 2 and phone.heard.has("chimes"),
		"silent in what its row does not name (control: the flip phone is heard shutting)")
	print("handset_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
