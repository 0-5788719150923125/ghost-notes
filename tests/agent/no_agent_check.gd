extends "res://tests/probe_case.gd"

## no_agent_check - the app with nobody to ask ([Asking], [method Asking.clear]): it is whole.
##
##   tests/run_boot_probe.sh tests/agent/no_agent_check.gd 180
##
## - A note with every card attached opens, each card built, and plays: its clock moves and nothing is asked.
## - No control stands with nothing behind it: no Refine button on any card, and no Agents card (control: with the agents
##   registered the same note has both).
## - A show of tests/fixtures/pipelines/two_voices.json is generated as far as it can be: the step an agent makes waits, with no
##   error, and what it waits for is said on its row; its file written by hand, Generate goes on to the `worked` step after it and
##   waits at the next.
## - The control: with a writer registered that answers from a list, the same show is made whole.

const App := preload("res://tests/app_reach.gd")
const FixtureAudio := preload("res://tests/fixture_audio.gd")
const ROOT := "user://no_agent_check"
const FILE := "res://tests/fixtures/pipelines/two_voices"
## A backstop for the show to run (ms).
const PLAY_MS := 20000
const SAID := ["I am out past the last lamp and the road is all gravel.", "You are closer than you think.",
	"Then I will walk until I see your window lit.", "It has been lit since you left."]


## A queue that answers each job at once, from [constant SAID] in turn.
class Canned extends Asking.Jobs:
	var asked := 0

	func submit(_spec: Dictionary) -> String:
		asked += 1
		return "canned-%d" % asked

	func state(_id: String) -> String:
		return "done"

	func result(id: String) -> Dictionary:
		return {"ok": true, "text": SAID[(int(id.get_slice("-", 1)) - 1) % SAID.size()]}


func _ready() -> void:
	var was := Episode.root
	var was_notes := NoteStore.root
	var was_folders := NoteUpload.root
	Files.remove_tree(ROOT)
	Episode.root = ROOT
	NoteStore.root = ROOT + "_notes"
	NoteUpload.root = ROOT + "_folders"
	var main_node := App.made()
	add_child(main_node)
	await _frames(30)
	_ok(Asking.offers("talk") and Asking.offers("steps"), "the app starts with its agents registered")
	var with_them := await _opened(main_node, "With agents")
	_ok(int(with_them["refines"]) > 0 and bool(with_them["agents"]),
		"control: with them, a note has its Refine and its Agents card: %s" % with_them)
	AgentsHere.leave()
	_ok(not Asking.offers("talk") and Asking.jobs().submit({"kind": "text"}).is_empty(), "then nobody is here to ask")
	var without := await _opened(main_node, "With nobody")
	_ok(int(without["cards"]) >= int(with_them["cards"]) - 1, "every other card is built: %s" % without)
	_ok(int(without["refines"]) == 0 and not bool(without["agents"]), "and none has a control with nothing behind it")
	await _plays(main_node)
	_makes()
	AgentsHere.register()
	Episode.root = was
	NoteStore.root = was_notes
	NoteUpload.root = was_folders
	Files.remove_tree(ROOT)
	Files.remove_tree(ROOT + "_notes")
	Files.remove_tree(ROOT + "_folders")
	print("no_agent_check: ", "PASS" if _fails == 0 else "%d FAILED" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# A note with everything attached, opened as a click opens it: how many cards, how many Refine buttons, whether an Agents card.
func _opened(main_node: App.Main, title: String) -> Dictionary:
	var blocks := {"voice": {"engine": "formant"}, "look": {"look": ""}, "sound": {}, "youtube": {},
		"direction": {"text": "Quiet."},
		"environment": {}, "props": {}}
	await _back(main_node)
	App.open(main_node, NoteStore.create(title, "The harbor was quiet. A single lamp burned.\n", blocks))
	await _frames(40)
	var ed: ReadingPanel = App.reading(main_node)
	var refines := ed.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.visible and b.text.begins_with("Refine")).size()
	return {"cards": ed._panel.cards().size(), "refines": refines, "agents": ed._block_cards.has("agents")}


# A note with a song and a Format: it opens waiting, and its show runs with Play.
func _plays(main_node: App.Main) -> void:
	await _back(main_node)
	var song := FixtureAudio.silence(20.0)
	App.open(main_node, NoteStore.create("A song", "Quiet.\n", {"sound": {"songs": [{"kind": "file", "path": song}]},
		"format": {"use": "auto"}}))
	await _frames(40)
	_ok(Director.is_attached() and not Spectrum.transport_playing(), "a song's note opens with its show up, waiting")
	Spectrum.transport_play()
	var at := Spectrum.current.time
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < PLAY_MS and Spectrum.current.time <= at + 0.5:
		await get_tree().process_frame
	_ok(Spectrum.transport_playing() and Spectrum.current.time > at + 0.5, "and plays: %.2f to %.2f s"
		% [at, Spectrum.current.time])
	Spectrum.transport_stop()
	await _back(main_node)


# The notes list again, as the house button brings it.
func _back(main_node: App.Main) -> void:
	if App.notes(main_node) == null:
		main_node.leave_mode()
		await _frames(10)


# The fixture show made with nobody to ask, then by a hand's file, then by a writer.
func _makes() -> void:
	Rules.hold("fixture/two_voices", FileAccess.get_file_as_string(FILE + ".md"))
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE + ".json"))
	Pipeline._held["two_voices"] = Pipeline.new(Schema.filled(doc, Pipeline.SCHEMA), "two_voices")
	var ep := Episode.at_dir(ProjectSettings.globalize_path(ROOT.path_join("show/7")), "two_voices")
	var maker := _made(ep)
	_ok(not maker.running and maker._errors.is_empty() and not ep.has("caller:1") and maker.state_of("caller:1") == "missing",
		"Generate stops at the step an agent makes, with no error: %s" % maker._errors)
	_ok(maker.waits_for_hand("caller:1") and not maker.waits_for_hand("call:1"),
		"it waits for a person's file (control: a step worked out here does not)")
	ep.write_text("caller:1", SAID[0])
	maker = _made(ep)
	_ok(ep.has("call:1") and not ep.has("answerer:1") and maker._errors.is_empty(),
		"filled by hand, Generate makes the step worked out from it and waits at the next")
	Asking.take_jobs(Canned.new())
	Asking.register("steps", func(of: ShowProducer) -> StepAsker: return AskedSteps.new(of))
	maker = _made(ep)
	_ok(ep.steps().all(func(s: String) -> bool: return ep.has(s)) and ep.read_text("caller:1") == SAID[0],
		"control: with a writer registered the same show is made whole, what a hand wrote kept: %s" % maker._errors)
	Asking.clear()
	Pipeline._held.erase("two_voices")
	Rules.clear()


func _made(ep: Episode) -> ShowProducer:
	var maker := ShowProducer.new(ep, {"title": "Long Distance", "turns": 2, "voices": ["Ada", "Bo"]})
	maker.begin()
	for n in 60:
		if not maker.running and not maker.busy():
			break
		maker.tick()
	return maker
