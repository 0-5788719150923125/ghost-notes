extends "res://tests/probe_case.gd"

## The Video card (src/show/video_card.gd):
##
##   tests/run_boot_probe.sh tests/show/video_card_check.gd 60
##
## - It stands on a note as any card does: offered, hosted by the reading's panel and a table's, its block read back as written.
## - An entry for each video, saying what it waits for; what is no address is refused (control: one is taken).
## - Alone it times the show and shows the note in the `video` format; beside a voice its first is laid over like the rest.
## - An export waits for one that is not there yet (control: none on it, nothing waited for).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for panel: String in ["reading", "table"]:
		_ok((Components.WORKSPACES[panel]["hosts"] as Array).has("video"), "the %s panel can show it" % panel)
	var block := {"videos": [{"address": "https://a.example/v", "start": 12.5, "loop": true}, {"address": ""}]}
	var alone := NoteCards.make("video", {"blocks": {"video": block}, "attached": ["video"]}) as VideoCard
	_ok(alone != null and alone.capture() == block, "made as the registry says, its block read back as written")
	add_child(alone)
	await get_tree().process_frame
	_ok(Director.resolved_format() == VideoCard.ALONE, "alone, the note is shown in the format with nothing of its own")
	_ok(alone.times(0) and not alone.times(1), "its first video times the show")
	_ok(alone.find_children("*", "EntryCard", true, false).size() == 2, "an entry for each")
	_ok(not alone.ready_to_play() and alone.rows().is_empty() and alone.made_blocked().contains("not there yet"),
		"one not fetched holds an export back, and is not handed on")
	var said: Array[String] = []
	alone.noted.connect(func(t: String) -> void: said.append(t))
	alone.take_address(1, "not an address")
	_ok(said.size() == 1 and (alone.videos()[1] as Dictionary)["address"] == "", "what is no address is refused, and why said")
	alone.take_address(1, "rtsp://cam.example/1")
	_ok((alone.videos()[1] as Dictionary)["address"] == "rtsp://cam.example/1", "CONTROL: one is taken")
	remove_child(alone)
	alone.free()
	_ok(Director.resolved_format() != VideoCard.ALONE, "the format let go as it leaves")
	var beside := NoteCards.make("video", {"blocks": {"video": block}, "attached": ["video", "voice", "format"],
		"clock_by": "Voice"}) as VideoCard
	add_child(beside)
	_ok(not beside.times(0) and beside.playable().is_empty() and Director.resolved_format() != VideoCard.ALONE,
		"beside a voice and a Format, laid over the show")
	_ok(beside.level_of({}) < 0.0 and is_equal_approx(beside.level_of({"level": 3.0}), 3.0),
		"its sound under the voice until set")
	beside.apply({"videos": []})
	_ok(beside.made_blocked().is_empty(), "CONTROL: with none, an export waits for nothing")
	beside.queue_free()
	await get_tree().process_frame
	print("video_card_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
