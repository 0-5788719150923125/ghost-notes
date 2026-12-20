extends "res://tests/probe_case.gd"

## linked_notes_check - a phone and a desktop kept as one through the repository between them ([LinkedNotes], [HistoryArrivals]):
## the desktop a history of the test's own, the phone the real shell ([PhoneShell]), and GitHub a stand-in over the very
## repository the desktop sends to, answering as its web interface does ([member GitHub.answer]).
##
##   tests/run_boot_probe.sh tests/note/linked_notes_check.gd 240
##
## Joined, the phone has its own notes and the desktop's, each once; a desktop's project is gray, its title and settings out of
## reach; a note thrown away on the desktop is not there (THE CONTROL: the repository still holds it). A passage written on the
## phone is in the desktop's episode, the acts marked in it kept, its other passages and everything made from them as they were.
## Settings changed on one side and words on the other are both kept; words changed on both stand where they are and the phone's
## are a note of their own. A mark left open, a planned episode's direction and one of the show's marks are refused. A public
## repository, a wrong token and an address that is none are refused.

const SEAM := "res://dist/linked_notes_check"
const App := preload("res://tests/app_reach.gd")
const SHOW := "---\ntitle: The Kettle\nghost:\n  voice:\n    engine: kokoro\n  table:\n    seed: 5\n---\n\nA show about a kettle.\n"

var _at := ""
var _shelf := ""
var _private := true
var _asked := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_at = ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(_at)
	Files.write_text(_at.path_join(".gdignore"), "")
	_shelf = _at.path_join("shelf")
	DirAccess.make_dir_recursive_absolute(_shelf)
	GitHub.answer = _answer
	LinkedNotes.root = SEAM + "/phone/linked"
	LinkedNotes.forget_for_test()

	print("-- the desktop")
	await _desktop()
	var show := _note("The Kettle.md")
	Files.write_text(show, SHOW)
	Files.write_text(show.get_basename().path_join("PLAN.md"), "The plan.\n")
	Files.write_text(_note("Groceries.md"), "Milk.\n")
	Files.write_text(_note("Gone.md"), "Thrown away.\n")
	var ep := _episode()
	Files.write_text(History.base.path_join("table/the-kettle/9/direction.md"), "Boil it dry. Slowly.\n")
	await History.settle()
	await History.sweep()
	Files.remove(_note("Gone.md"))
	Files.write_text(_note("Groceries.md"), "Milk, eggs.\n")
	await History.settle()
	await HistoryBackup.send_to(_shelf)
	_ok((await HistoryBackup.send()).is_empty(), "its history is sent")

	print("-- the phone joins it")
	await _phone()
	Files.write_text(_note("Groceries.md"), "Bread.\n")
	Files.write_text(_note("On the bus.md"), "An idea.\n")
	_ok(not (await LinkedNotes.link("not a place", "t")).is_empty(), "an address that is none is refused")
	_ok((await LinkedNotes.link("you/notes", "wrong")).contains("token"), "so is a token GitHub does not know")
	_private = false
	_ok((await LinkedNotes.link("you/notes", "good")).contains("private"), "and a repository anybody can read")
	_private = true
	_ok((await LinkedNotes.link("https://github.com/you/notes.git", "good")).is_empty(), "a private one is joined")
	var why: String = await LinkedNotes.look()
	_ok(why.is_empty(), "and looked at (%s)" % why)
	_ok(_said("Groceries.md") == "Bread.\n" and _said("Groceries 2.md") == "Milk, eggs.\n" and _said("On the bus.md")
		== "An idea.\n",
		"notes of one name are both kept, its own as they were")
	_ok(_said("The Kettle.md") == SHOW and _said("The Kettle/PLAN.md") == "The plan.\n", "the show is there with its copy")
	_ok(not FileAccess.file_exists(_note("Gone.md")) and _holds("Gone.md"),
		"one the desktop threw away is not (THE CONTROL: the repository holds it)")
	var files := NoteStore.paths().size()
	var asked := _asked
	await LinkedNotes.look()
	_ok(NoteStore.paths().size() == files and _asked - asked <= 2, "looked at again, nothing is asked for twice (%d asked)"
		% (_asked - asked))

	print("-- what it shows")
	Boot.handheld_for_test = true
	PhoneShell.links_for_test = true
	var main := App.made()
	add_child(main)
	await _frames(8)
	await _looked()
	var shell: PhoneShell = null
	for c in main.get_children():
		shell = c as PhoneShell if c is PhoneShell else shell
	var inside: PhoneInside = shell._inside
	var ed: NoteEditor = shell._editor
	shell.open_note(_note("The Kettle.md"))
	var script := "table/the-kettle/5/script.md"
	var direction := "table/the-kettle/9/direction.md"
	_ok(inside.visible and inside.cards.has("words") and inside.cards.has(script) and inside.cards.has(direction)
		and inside.cards.has("PLAN.md"), "the show opens on its words, its episodes and its copies (%s)"
			% str(inside.cards.keys()))
	(inside.cards["words"] as Callable).call()
	_ok(ed.visible and not ed.title_edit.editable and ed._away.visible and not (shell._own[1] as Button).visible,
		"its title cannot be changed nor the note thrown away")
	_type(ed, "A show about <!-- a kettle.")
	ed.save()
	_ok(_said("The Kettle.md") == SHOW and not ed._refused.is_empty(), "a mark left open is refused, and nothing is written (%s)"
		% ed._refused)
	ed.close()
	_ok(ed.visible, "it stays up once, to be put right")
	_type(ed, "A show about two kettles.\n")
	ed.close()
	_ok(not ed.visible and inside.visible and _said("The Kettle.md") == SHOW.replace("a kettle.", "two kettles."),
		"put right it is written, its settings byte for byte")
	await _looked()

	(inside.cards[script] as Callable).call()
	var passages := inside.cards.keys()
	(inside.cards[passages[0]] as Callable).call()
	_ok(ed.body.text.contains("It is very quiet.") and not ed.body.text.contains("table:"),
		"a passage opens without the show's marks")
	_type(ed, ed.body.text + "\n\n<!-- table: work 9 -->\n")
	ed.save()
	_ok(not ed._refused.is_empty() and LinkedNotes.text_at(script) == ep.read_text("script"),
		"one of the show's marks is refused")
	_type(ed, "<!-- speaker: Narrator -->\nYou come to the mill.\n\n<!-- act: pour -->Something sings.")
	ed.close()
	_ok(LinkedNotes.text_at(script) == ep.read_text("script").replace("It is very quiet.", "Something sings."),
		"the passage alone is changed")
	await _looked()
	inside.back()
	(inside.cards[direction] as Callable).call()
	_type(ed, "Boil it over. Fast.")
	ed.close()
	await _looked()
	shell.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_ok(shell._list_view.visible and not inside.visible, "back goes from the show to the list")
	_ok(LinkedNotes.fault.is_empty(), "all of it was sent (%s)" % LinkedNotes.fault)
	main.queue_free()
	await _frames(4)
	LinkedNotes.told = Callable()
	Boot.handheld_for_test = false
	PhoneShell.links_for_test = false

	print("-- and the desktop takes it in")
	await _desktop()
	await HistoryBackup.send_to(_shelf)
	Files.write_text(show, SHOW.replace("seed: 5", "seed: 9"))
	await History.settle()
	why = await HistoryArrivals.look()
	await History.settle()
	_ok(why.is_empty(), "what the phone wrote is taken in (%s)" % why)
	_ok(_said("The Kettle.md") == SHOW.replace("seed: 5", "seed: 9").replace("a kettle.", "two kettles."),
		"the phone's words and the settings changed here are both in the note")
	_ok(ep.read_text("say:intro").contains("Something sings.") and ep.read_text("script").contains("Something sings."),
		"the passage is in the episode, in its script and where it was made from")
	_ok(ep.read_text("say:close").contains("Mistakes were made.") and not ep.stale("script") and not ep.kept("say:intro")
		and not ep.stale("say:close"),
		"the rest stands: nothing is to be made again, and nothing is locked")
	_ok(FileAccess.get_file_as_string(History.base.path_join("table/the-kettle/9/direction.md")) == "Boil it over. Fast.\n",
		"the direction is there")
	_ok(_said("On the bus.md") == "An idea.\n" and _said("Groceries.md") == "Milk, eggs.\n" and _said("Groceries 2.md")
		== "Bread.\n",
		"and the phone's own notes, over none of its own")
	_ok((await HistoryArrivals.look()).is_empty() and (await HistoryBackup.send()).is_empty(),
		"the two sent back as one, unforced")

	print("-- both at once")
	Files.write_text(_note("On the bus.md"), "An idea, better.\n")
	Files.write_text(_note("Groceries.md"), "Milk, eggs, tea.\n")
	ep.write_text("say:close", "<!-- speaker: Bea -->\nMade again.")
	await History.settle()
	var desk := {}
	for n in NoteStore.paths():
		desk[n.get_file()] = FileAccess.get_file_as_string(n)
	await _phone()
	Files.write_text(_note("On the bus.md"), "An idea, worse.\n")
	Files.write_text(_note("Last.md"), "Last.\n")
	why = await LinkedNotes.look()
	_ok(why.is_empty() and Array(NoteStore.paths()).filter(func(p: String) -> bool: return p.get_file().begins_with("On the bus")).size() == 1,
		"a note made on the phone is still one there once the desktop has it (%s)" % why)
	await _desktop()
	await HistoryBackup.send_to(_shelf)
	_ok(not (await HistoryBackup.send()).is_empty(), "THE CONTROL: unjoined, the desktop's is not taken there")
	why = await HistoryArrivals.look()
	await History.settle()
	var spare := _note((NoteMerge.LEFT % "On the bus") + ".md")
	_ok(why.is_empty() and _said("On the bus.md") == "An idea, better.\n"
		and FileAccess.get_file_as_string(spare).contains("An idea, worse."),
		"words changed on both sides: the desktop's stand, the phone's are a note beside them (%s)" % why)
	_ok(desk.keys().all(func(n: String) -> bool: return _said(n) == desk[n]) and _said("Last.md") == "Last.\n", "nothing else is changed here")
	_ok((await HistoryBackup.send()).is_empty(), "sent")
	await _phone()
	await LinkedNotes.look()
	_ok(_said("On the bus.md") == "An idea, better.\n" and FileAccess.file_exists(spare.replace("/desk/", "/phone/"))
		and _said("Groceries 2.md") == "Milk, eggs, tea.\n", "and the phone has it all")
	Files.write_text(_note("Groceries 2.md"), "Phone tea.\n")
	await _desktop()
	Files.write_text(_note("Groceries.md"), "Desk tea.\n")
	await History.settle()
	await HistoryBackup.send_to(_shelf)
	await HistoryBackup.send()
	await _phone()
	why = await LinkedNotes.look()
	_ok(why.is_empty() and _said("Groceries 2.md") == "Desk tea.\n" and Array(NoteStore.paths()).any(func(p: String) -> bool:
		return FileAccess.get_file_as_string(p).contains("Phone tea.")), "the phone meets a change first: the same, nothing is lost (%s)" % why)

	await History.end()
	GitHub.answer = Callable()
	Files.remove_tree(_at)
	print("linked_notes_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


# --- the two machines ---------------------------------------------------------------------------------------------------------

func _desktop() -> void:
	await History.end()
	HistoryBackup.to = ""
	HistoryListed.machine = "desk"
	History.root = _at.path_join("desk/history")
	History.base = _at.path_join("desk")
	Episode.root = _at.path_join("desk/table")
	_folder("desk")
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()


func _phone() -> void:
	await History.end()
	_folder("phone")


func _folder(of: String) -> void:
	NoteStore.root = _at.path_join(of).path_join("notes")
	NoteStore.listed = PackedStringArray([NoteStore.folder()])


func _note(named: String) -> String:
	return NoteStore.folder().path_join(named)


func _said(named: String) -> String:
	return FileAccess.get_file_as_string(_note(named)) if FileAccess.file_exists(_note(named)) else "(not there)"


func _episode() -> Episode:
	var ep := Episode.open("the-kettle", 5)
	ep.write_json("plan", {"episode_title": "The Mill", "spread": {"positions": [{"name": "Part 1"}]}, "look": {}})
	ep.write_json("draw", {"cards": []})
	ep.write_text("say:intro", "<!-- speaker: Narrator -->\nYou come to the mill.\n\n<!-- act: pour -->It is very quiet.")
	ep.write_text("say:close", "<!-- speaker: Bea -->\nMistakes were made.")
	for st: String in ["plan", "draw", "say:intro", "say:close"]:
		ep.note_made(st, "gate")
	var p := ShowProducer.new(ep, {"voices": ["Dell", "Bea"], "writer": "claude", "brief": "a show"})
	p._hand("script")
	var kept := p._keep("script", p._with("script", "what"))
	_ok(kept.is_empty() and ep.has("script"), "an episode is put together (%s)" % kept)
	ep.note_made("script", "gate")
	return ep


func _type(ed: NoteEditor, words: String) -> void:
	ed.body.text = words
	ed.body.text_changed.emit()


func _looked() -> void:
	await _frames(2)
	while LinkedNotes.busy:
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# --- GitHub --------------------------------------------------------------------------------------------------------------------

# (by the system's own git, as GitHub's is no program of ghost's: a desktop posing as a phone may start none)
func _git(args: Array, stdin := "") -> PackedByteArray:
	var words := PackedStringArray(["git", "--git-dir=" + _shelf.path_join(HistoryBackup.FOLDER_REPO)])
	words.append_array(PackedStringArray(args))
	var line := " ".join(Array(words).map(func(w: String) -> String: return "'%s'" % w.replace("'", "'\\''")))
	var out: Array = []
	OS.execute("sh", ["-c", line + " < " + (stdin if not stdin.is_empty() else "/dev/null")], out)
	return String(out[0]).to_utf8_buffer()


func _line(args: Array) -> String:
	return (_git(args)).get_string_from_utf8().strip_edges()


func _holds(named: String) -> bool:
	return (_line(["ls-tree", "-r", "--name-only", "main"])).contains("/" + named)


func _answer(method: String, path: String, body: Variant) -> Dictionary:
	_asked += 1
	if path.is_empty():
		if LinkedNotes.linked().is_empty() and _asked == 1:
			return {"code": 401, "json": {}}
		return {"code": 200, "json": {"private": _private}}
	if path == "/git/ref/heads/main":
		return {"code": 200, "json": {"object": {"sha": _line(["rev-parse", "main"])}}}
	if path.begins_with("/git/trees/"):
		var deep := path.ends_with("?recursive=1")
		var id := path.trim_prefix("/git/trees/").get_slice("?", 0)
		var all: Array = []
		for l in (_line(["ls-tree", "-r", "-t", id] if deep else ["ls-tree", id])).split("\n", false):
			all.append({"path": l.get_slice("\t", 1), "type": l.get_slice(" ", 1), "sha": l.get_slice("\t", 0).get_slice(" ", 2)})
		return {"code": 200, "json": {"tree": all, "truncated": false}}
	if path.begins_with("/git/blobs/"):
		return {"code": 200, "body": _git(["cat-file", "blob", path.trim_prefix("/git/blobs/")])}
	if method != "PUT" or not path.begins_with("/contents/"):
		return {"code": 404, "json": {}}
	var place := path.trim_prefix("/contents/").uri_decode()
	var stands := (_line(["ls-tree", "main", "--", place])).get_slice("\t", 0).get_slice(" ", 2)
	var sent: Dictionary = body
	if String(sent.get("sha", "")) != stands:
		return {"code": 409, "json": {"message": "%s does not match" % place}}
	var onto := _line(["rev-parse", "main"])
	var bytes := Marshalls.base64_to_raw(String(sent["content"]))
	var said := String(sent["message"]).to_utf8_buffer()
	var stream := _at.path_join("put.in")
	Files.write_with(stream, func(f: FileAccess) -> String:
		f.store_string("commit refs/heads/main\ncommitter You <you@x.invalid> %d +0000\ndata %d\n"
			% [int(Time.get_unix_time_from_system()), said.size()])
		f.store_buffer(said)
		f.store_string("\nfrom refs/heads/main^0\nM 100644 inline %s\ndata %d\n" % [place, bytes.size()])
		f.store_buffer(bytes)
		f.store_string("\n\ndone\n")
		return "")
	_git(["fast-import", "--quiet"], stream)
	return {"code": 200,
		"json": {"content": {"sha": (_line(["ls-tree", "main", "--", place])).get_slice("\t", 0).get_slice(" ", 2)},
		"commit": {"sha": _line(["rev-parse", "main"]), "parents": [{"sha": onto}]}}}
