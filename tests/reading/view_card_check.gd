extends "res://tests/probe_case.gd"

## view_card_check - which version of an episode is heard, and the lines it is said in ([ViewCard], [VersionTake]):
##
##   tests/run_boot_probe.sh tests/reading/view_card_check.gd 60
##
## - a note with a bare View block plays its script as written and saves the version with recordings kept beside a video; what is
##   picked is what its block says, nothing else written into it (control: a card nobody touched has an empty block).
## - a script's lines are told apart: each once, with what is kept for it, a mark in it never part of what it is known by.
## - a writer's reply is read by its numbers, in a fence or not; a line of no number asked, and an empty one, is left out
##   (control: a reply of no lines gives none).

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var card := ViewCard.for_note({})
	add_child(card)
	await get_tree().process_frame
	_ok(card.capture().is_empty(), "a card nobody touched writes nothing")
	_ok(card.saves("es_mixed") and not card.saves("es_whole") and not card.saves(Versions.WRITTEN),
		"the version with recordings kept is saved beside a video")
	card._pick(ViewCard.USE, "es_whole")
	card._pick(ViewCard.SAVES, ViewCard.BOTH)
	card._pick("reader:es:Joker", "em_santa")
	var block := card.capture()
	_ok(block == {"use": "es_whole", "saves": ViewCard.BOTH, "readers": {"es": {"Joker": "em_santa"}}}, "what is picked: %s"
		% block)
	_ok(card.saves("es_mixed") and card.saves("es_whole"), "both are saved where both are asked for")
	_ok(not card.saves("fr_whole"), "control: a language not added is not saved")
	card.speak("fr", true)
	_ok(card.languages() == PackedStringArray(["es", "fr"]) and card.saves("fr_whole") and card.saves("es_whole"),
		"a language added is saved beside the others")
	card._pick(ViewCard.USE, "fr_mixed")
	card.speak("fr", false)
	_ok(not card.capture().has("use") and not card.capture().has("languages"), "one taken off is not what is played")
	card._pick(ViewCard.FRAME, "vertical")
	_ok(String(card.capture().get("frame", "")) == "vertical" and Director.seen_as == "vertical", "the frame picked is watched")
	card.apply({"saves": ViewCard.NONE})
	_ok(Director.seen_as.is_empty(), "a block with no frame is watched in the show's own")
	_ok(not card.saves("es_mixed") and String(card.capture().get("use", "")).is_empty(), "a block read back is the card's")

	var file := OS.get_temp_dir().path_join("ghost_view_card_check_%d.json" % OS.get_process_id())
	Versions.keep(file, {"you moved": {"line": "You moved.", "said": "Te moviste."}})
	var plain := {"voice": "kokoro", "actor": ""}
	var lines := VersionTake._worked_out([["You moved.", "A", "You moved.", plain], ["So walk.", "A", "So walk.", plain],
		["You moved.", "B", "You moved.", plain]], {"es": file, "fr": file + ".none"})
	DirAccess.remove_absolute(file)
	_ok(lines.size() == 2 and lines[0].said_in("es") == "Te moviste." and not lines[0].wants("es") and lines[1].wants("es")
		and lines[0].wants("fr") and not lines[0].recorded,
		"each line once, with what is kept for it in each language")

	var got := VersionTake.landed("```json\n{\"lines\": [{\"n\": 2, \"said\": \" Dos. \"}, {\"n\": 1, \"said\": \"\"}, {\"n\": 9, \"said\": \"Nueve.\"}]}\n```", 3)
	_ok(got == {1: "Dos."}, "a reply by its numbers: %s" % got)
	_ok(VersionTake.landed("I cannot.", 3).is_empty() and VersionTake.landed("{}", 3).is_empty(),
		"a reply of no lines gives none")
	print("view_card_check: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
