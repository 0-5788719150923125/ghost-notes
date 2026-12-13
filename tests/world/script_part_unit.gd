extends "res://tests/unit_ok_case.gd"

## script_part_unit - a show walked from its script and heard from its sounds ([ScriptPart], [SynthPart], [ActsWalk]) made of rows
## alone: a lighthouse keeper's log - its lamp thrown on and off ([StatesPart]), a jet going over, the picture down to black -
## with no set, no desk and no code of its own. It holds:
##
## - what the voice reads has its acts' rests in it, and no title (control: a note with no marks has none but the opening's);
## - its acts are placed as the words are heard, the lamp's before the word it is written before, INF until then (control: nothing
##   placed before any is heard), what it is heard doing planned with them, and what passes over told;
## - the document is read where it changed: the same words keep the walk, another number draws again and keeps the reading,
##   changed words are walked again;
## - a jump of the clock is told from a stall.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=script_part_unit`)

const KEY := "lighthouse"
const LOG := {"label": "Lighthouse", "parts": [
	{"part": "spine"},
	{"part": "rests"},
	{"part": "states", "settings": {"states": {"lantern": {"role": "lamp", "values": {"lit": 1, "out": 0}, "rest": "lit",
		"at": 0.3, "fade": 0.2, "sounds": {"*": "lamp"}, "pause": 0.8}}}},
	{"part": "script", "settings": {"doc": "log", "block": "tower"}},
	{"part": "synth"}]}
const NIGHT := "The wind is up.\n\n<!-- lantern: out -->\n\nI put it out at two.\n\n<!-- sound: a jet, low -->\n\nSomething went over.\n"


## A reading's subtitles: its live document, its words and its clock.
class Reading extends RefCounted:
	var document := {}
	var doc_version := 0
	var words: Array = []
	var at := 0.0

	func now() -> float:
		return at


func _init() -> void:
	Format.REGISTRY[KEY] = LOG
	_ok(Format.problems().is_empty(), "its definition is rows its parts know (%s)" % [Format.problems()])
	var walk := ActsWalk.new(KEY)
	var said := String(walk.spoken(NIGHT, "The log")["body"])
	var bare := String(walk.spoken("The wind is up.", "The log")["body"])
	_ok(said.count("action-hold") == 3 and bare.count("action-hold") == 1
		and String(walk.spoken(NIGHT, "The log")["title"]).is_empty(),
		"the voice is handed its acts' rests and no title (%d; control: %d, the opening's)" % [said.count("action-hold"),
			bare.count("action-hold")])
	_show()
	_ok(not ScriptPart.jumped(1.6, 1.6) and ScriptPart.jumped(30.0, 0.016) and ScriptPart.jumped(-5.0, 0.016),
		"a seek is told from a stall")
	Format.REGISTRY.erase(KEY)
	print("script_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _show() -> void:
	var f := Format.make(KEY)
	f.feed = ShowFeed.new()
	var part := f.part_by("script") as ScriptPart
	var heard := f.part_by("synth") as SynthPart
	var st := SubViewport.new()
	f.mount(st)
	var reading := Reading.new()
	reading.document = {"source": NIGHT, "log": {"seed": 3}}
	f.bind_captions(reading)
	f.advance(null, 0.016, 1.0)
	var acts := part.acts
	_ok(acts.size() == 2 and String(acts[0]["kind"]) == "lantern" and part.t0[0] == INF and heard.sound_plan().is_empty(),
		"read from its document, nothing placed before a word is heard (%d acts)" % acts.size())
	reading.words = SteadyVoice.words(part.parsed)
	f.advance(null, 0.016, 1.0)
	var word: Dictionary = reading.words[int(acts[0]["after"])]
	var before: Dictionary = reading.words[int(acts[0]["after"]) - 1]
	_ok(part.t0[0] >= float(before["t1"]) and part.end_of(0) <= float(word["t0"]) + 0.01 and part.t0[1] > part.t0[0],
		"its acts fall in the silences they are written in (%.2f, between %.2f and %.2f)"
			% [part.t0[0], before["t1"], word["t0"]])
	var plan := heard.sound_plan()
	var over := heard.overhead()
	_ok(plan.size() == 2 and String(plan[0].get("what", "")) == "lamp" and String(plan[1].get("kind", "")) == "jet"
		and over.size() == 1 and is_equal_approx(float(over[0]["t0"]), part.t0[1]),
		"what it does is heard as it does it, and what passes over is told (%s)" % [plan])
	var walked := part.parsed
	var placed := part.t0.duplicate()
	reading.document["log"] = {"seed": 8}
	reading.doc_version += 1
	f.advance(null, 0.016, 1.0)
	_ok(is_same(part.parsed, walked) and part.seed == 8 and part.t0 == placed, "another number keeps the walk and the reading")
	reading.document["source"] = NIGHT + "\nMorning.\n"
	reading.doc_version += 1
	f.advance(null, 0.016, 1.0)
	_ok(not is_same(part.parsed, walked) and (part.parsed["spoken"] as PackedStringArray).has("morning"),
		"control: its words changed, it is walked again")
	f.free()
	st.free()
