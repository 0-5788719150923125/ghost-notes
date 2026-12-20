extends "res://tests/probe_case.gd"

## google_setup_check - the steps that make a Google client ([GoogleSetup]), with a folder of its own for the downloads.
##
##   tests/run_boot_probe.sh tests/export/google_setup_check.gd 60
##
## - each step opens its page, the second in the client's own project once it is known.
## - the file is found as it lands and imported, said once; CONTROLS: one from before, a JSON that is no client, one too large,
##   and a file that is no JSON are passed by; nothing is looked for once it is closed.
## - the sign-in waits for a key; a bad file picked by hand says why and changes nothing.

const YouTube := preload("res://src/export/youtube.gd")
const ROOT := "user://google_setup_check"


func _ready() -> void:
	_go.call_deferred()


func _client(project: String) -> String:
	return JSON.stringify({"installed": {"client_id": project + "-1.apps.googleusercontent.com", "client_secret": "s",
		"project_id": project, "auth_uri": YouTube.AUTH_URI, "token_uri": YouTube.TOKEN_URI}})


func _looks(setup: GoogleSetup) -> void:
	for i in 2:
		setup._left = 0.0
		for n in 6:
			await get_tree().process_frame
		while setup._looking:
			await get_tree().process_frame


func _go() -> void:
	Files.remove_tree(ROOT)
	YouTube.root = ROOT + "/youtube"
	GoogleSetup.downloads = ProjectSettings.globalize_path(ROOT + "/downloads")
	var opened := []
	Browsing.opener = opened.append
	Files.write_text(ROOT + "/downloads/client_secret_old.json", _client("old"))
	var setup := GoogleSetup.new()
	var keys := []
	var signs := [0]
	setup.kept.connect(keys.append)
	setup.sign_in.connect(func() -> void: signs[0] += 1)
	add_child(setup)
	setup.begin()
	setup._since += 2.0
	_ok(setup.visible and setup._opens[2].disabled, "it is up, and the sign-in waits for a key")
	setup._opens[0].pressed.emit()
	setup._opens[1].pressed.emit()
	_ok(opened == [GoogleSetup.CLIENT_PAGE, GoogleSetup.API_PAGE], "each step opens its page (%s)" % str(opened))
	await get_tree().create_timer(2.1).timeout
	Files.write_text(ROOT + "/downloads/notes.json", "{\"a\": 1}")
	Files.write_text(ROOT + "/downloads/big.json", _client("big") + " ".repeat(GoogleSetup.MOST))
	Files.write_text(ROOT + "/downloads/client.txt", _client("text"))
	await _looks(setup)
	_ok(keys.is_empty() and not YouTube.has_client() and setup._passed.size() == 1,
		"THE CONTROLS: an old one, another JSON, a large one and no JSON are passed by (%s)" % str(setup._passed.keys()))
	_ok(not setup.take(ROOT + "/downloads/notes.json").is_empty() and setup._said.text.begins_with("⚠")
		and setup.client.is_empty(),
		"a file picked that is no client says why (%s)" % setup._said.text)
	Files.write_text(ROOT + "/downloads/client_secret_new.json", _client("mill-7"))
	await _looks(setup)
	_ok(keys.size() == 1 and setup.client.get("project_id") == "mill-7" and not setup._opens[2].disabled,
		"the file is found as it lands, once (%s)" % str(keys))
	_ok(FileAccess.file_exists(ROOT + "/downloads/client_secret_new.json"), "...and stays where it is")
	setup._opens[1].pressed.emit()
	_ok(String(opened[-1]).ends_with("?project=mill-7"), "YouTube is switched on in the key's own project (%s)" % opened[-1])
	setup._opens[2].pressed.emit()
	_ok(signs[0] == 1 and not setup.visible, "its last step signs in")
	setup.begin()
	setup.hide()
	Files.write_text(ROOT + "/downloads/client_secret_late.json", _client("late"))
	await _looks(setup)
	_ok(keys.size() == 1, "closed, it looks for nothing")
	setup.queue_free()
	Browsing.opener = Callable()
	GoogleSetup.downloads = ""
	Files.remove_tree(ROOT)
	print("google_setup_check: ALL OK" if _fails == 0 else "google_setup_check: %d FAILED" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
