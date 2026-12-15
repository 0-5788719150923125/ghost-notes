extends "res://tests/unit_ok_case.gd"

## two_voices_unit - a show unlike any of data/pipelines/ made from its file alone ([Pipeline], [ShowProducer]):
## tests/fixtures/pipelines/two_voices.json, a caller and whoever picks up, the hour of each call drawn between them, and the two
## joined.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=two_voices_unit`)
##
## - Its file is sound (control: an hour told of no step it waits for is said), and its steps are its turns in order, each call
##   between its two.
## - Generate makes it whole with canned replies: each writer is told what the other said last and no more (control: the first is
##   told of nobody), the hour drawn is the answerer's to say and is the seed's, another for each turn.
## - What an agent wrote is made fit to say ([PassageText]): a stage direction is gone, and one too short is asked for again, told
##   why.
## - The script is every turn in order, and nothing is asked twice: all made, Generate asks nobody.

const ROOT := "user://two_voices_unit"
const FILE := "res://tests/fixtures/pipelines/two_voices"
const REPLIES := {"caller:1": ["Hello.", "[static] I am out past the last lamp and the road is all gravel."],
	"answerer:1": ["You are closer than you think."],
	"caller:2": ["Then I will walk until I see your window lit."], "answerer:2": ["It has been lit since you left."]}

var _asked: Array = []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	_check()
	Pipeline._held.erase("two_voices")
	Rules.clear()
	Files.remove_tree(ROOT)
	print("two_voices_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)


func _check() -> void:
	_ok(Rules.hold("fixture/two_voices", FileAccess.get_file_as_string(FILE + ".md")).is_empty(), "its words are sound")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	var by := Pipeline.new(Schema.filled(doc, Pipeline.SCHEMA), "two_voices")
	_ok(by.problems().is_empty(), "its file is sound: %s" % "\n  ".join(by.problems()))
	var blind := doc.duplicate(true)
	(((blind["steps"] as Dictionary)["answerer:K"] as Dictionary)["needs"] as Array).erase("call:K")
	_ok(Pipeline.new(Schema.filled(blind, Pipeline.SCHEMA), "two_voices").problems().size() == 1,
		"control: told of a draw it does not wait for, it is said")
	Pipeline._held["two_voices"] = by

	Files.remove_tree(ROOT)
	var ep := Episode.at_dir(ProjectSettings.globalize_path(ROOT.path_join("show").path_join("7")), "two_voices")
	var maker := _maker(ep)
	maker.begin()
	_ok(ep.steps() == ["caller:1", "call:1", "answerer:1", "caller:2", "call:2", "answerer:2", "script"], "its turns in order: %s"
		% [ep.steps()])
	_through(maker)
	_ok(maker._errors.is_empty(), "nothing failed: %s" % [maker._errors])
	_ok(_asked.map(func(a: Dictionary) -> String: return a["step"]) == ["caller:1", "caller:1", "answerer:1", "caller:2", "answerer:2"],
		"each asked in turn, the short one again: %s" % [_asked.map(func(a: Dictionary) -> String: return a["step"])])
	if _asked.size() != 5:
		return
	_ok(not _told(0).contains("You last heard") and _told(3).contains("You last heard: You are closer than you think."),
		"the caller is told what was said last (control: of nobody at first)")
	_ok(_told(2).contains("The caller said: I am out past the last lamp") and not _told(2).contains("Earlier")
		and _told(4).contains("- You are closer than you think."), "the answerer hears the caller, and what it said before: %s"
			% _told(4))
	var hours := [1, 2].map(func(k: int) -> int: return int((ep.read_json("call:%d" % k) as Dictionary)["hour"]))
	_ok(hours == [1, 2].map(func(k: int) -> int: return int((Draws.of("episode_dice", "dice", 70 + k) as Dictionary)["hour"]))
		and _told(2).contains("pick up at %d o'clock" % hours[0]) and _told(4).contains("pick up at %d o'clock" % hours[1]),
		"the hour is the seed's, another a turn, and the answerer's to say: %s" % [hours])
	_ok(String((_asked[0]["job"] as Dictionary)["system"]).contains("THE SHOW: Long Distance"), "each is told whose show it is")
	_ok(ep.read_text("script")
		== "\n\n".join([REPLIES["caller:1"][1].trim_prefix("[static] "), REPLIES["answerer:1"][0], REPLIES["caller:2"][0],
		REPLIES["answerer:2"][0]]), "the script is its turns in order, fit to say: %s" % ep.read_text("script"))
	_ok(ep.steps().all(func(s: String) -> bool: return not ep.stale(s)), "and nothing is stale")
	_asked.clear()
	var again := _maker(ep)
	again.begin()
	_through(again)
	_ok(_asked.is_empty(), "all made, nobody is asked")


func _told(i: int) -> String:
	return String((_asked[i]["job"] as Dictionary)["prompt"])


# Who makes [param ep], its jobs answered at once from [constant REPLIES].
func _maker(ep: Episode) -> ShowProducer:
	var maker := ShowProducer.new(ep, {"title": "Long Distance", "turns": 2, "voices": ["Ada", "Bo"]})
	AskedSteps.of(maker)._submit_job = func(job: Dictionary) -> String:
		var step := String(job["label"]).get_slice(" ", 1)
		var nth := _asked.filter(func(a: Dictionary) -> bool: return a["step"] == step).size()
		_asked.append({"step": step, "job": job})
		var id := "two-voices-%d" % _asked.size()
		AgentJobs._ended[id] = {"ok": true,
			"text": String((REPLIES[step] as Array)[mini(nth, (REPLIES[step] as Array).size() - 1)])}
		return id
	return maker


# [param maker] run until it has nothing more to do.
func _through(maker: ShowProducer) -> void:
	for n in 40:
		if not maker.running and not maker.busy():
			return
		maker.tick()
