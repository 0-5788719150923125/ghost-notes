extends "res://tests/probe_case.gd"

## history_backup_check - the history sent to a folder and a second machine made from it ([HistoryBackup]), each machine a user's
## folder of the test's own; and a history that goes on over a renamed note ([method History.moved]) and over a hasty quit
## ([method History.leave]).
##
##   tests/run_boot_probe.sh tests/note/history_backup_check.gd 240
##
## The second machine, with nothing but the folder, has the note, its brief, its storyboard and its episode word for word, each
## step standing as it was made; only the picture is gone, which is made again - THE CONTROL: before it is brought back the
## machine has none of them. A file that is there is never written over. Two machines that both wrote are told apart, not forced:
## joined, the folder has the saves of both. An address with a token in it, a folder that is not there and a bare word are
## refused.

const SEAM := "res://dist/history_backup_check"
var _at := ""


## An episode of two texts and a picture.
class Steps extends KeptSteps:
	func _init(d: String) -> void:
		dir = d

	func steps() -> Array:
		return ["plan", "say", "image"]

	func file_of(step: String) -> String:
		return dir.path_join({"plan": "plan.json", "say": "say_1.txt", "image": "card.png"}.get(step, "none") as String)

	func needs(step: String) -> Array:
		return {"say": ["plan"], "image": ["say"]}.get(step, []) as Array


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_at = ProjectSettings.globalize_path(SEAM)
	Files.remove_tree(_at)
	Files.write_text(_at.path_join(".gdignore"), "")
	var shelf := _at.path_join("shelf")
	DirAccess.make_dir_recursive_absolute(shelf)

	print("-- one machine")
	await _machine("one")
	var note := NoteStore.folder().path_join("Draft.md")
	Files.write_text(note, "---\ntitle: Draft\n---\n\nOne line.\n")
	await History.settle()
	var named := NoteStore.folder().path_join("The Kettle.md")
	DirAccess.rename_absolute(note, named)
	History.moved(note, named)
	Files.write_text(named, "---\ntitle: The Kettle\n---\n\nOne line.\nTwo lines.\n")
	var key := _key(named)
	Files.write_text(named.get_basename().path_join("PLAN.md"), "The plan.\n")
	Files.write_text(History.base.path_join("readings/%s/storyboard.json" % key), "{\"sequence\": []}\n")
	var dir := History.base.path_join("table/the-kettle/7")
	var ep := Steps.new(dir)
	Files.write_text(dir.path_join("plan.json"), "{\"title\": \"a\"}\n")
	ep.note_made("plan", "writer")
	Files.write_text(dir.path_join("say_1.txt"), "It sings.\n")
	ep.note_made("say", "writer")
	Files.write_text(dir.path_join("card.png"), "(a picture)")
	ep.note_made("image", "painter")
	History.look_again()
	await History.settle()
	await History.sweep()
	var saves: Array = await History.saves(PackedStringArray(["notes/" + key]))
	var places := {}
	for s: Dictionary in saves:
		for f: Dictionary in s["files"]:
			places[f["place"]] = true
	var own := saves.filter(func(s: Dictionary) -> bool:
		return (s["files"] as Array).any(func(f: Dictionary) -> bool: return String(f["place"]).ends_with("The Kettle.md")))
	_ok(own.size() == 2 and not places.has("notes/%s/Draft.md" % _key(note)),
		"a renamed note's history goes on from its old name (%d saves)" % own.size())
	Files.write_text(named, "---\ntitle: The Kettle\n---\n\nThree lines.\n")
	History.leave()
	_ok(FileAccess.get_file_as_string(History.root.path_join("left.json")).contains("The Kettle.md"),
		"what is not yet kept as ghost closes is noted")
	await History.settle()

	print("-- the backup")
	for bad: String in ["https://someone:token@example.com/a/b", "http://example.com/a/b", _at.path_join("nowhere"), "backup"]:
		_ok(not (await HistoryBackup.send_to(bad)).is_empty(), "\"%s\" is refused" % bad.trim_prefix(_at))
	_ok(HistoryBackup.address_of("you/notes") == "https://github.com/you/notes", "an owner and a name are GitHub's")
	_ok((await HistoryBackup.send_to(shelf)).is_empty(), "a folder is taken")
	var sent: String = await HistoryBackup.send()
	_ok(sent.is_empty() and await HistoryBackup.waiting() == 0, "the history is sent there (%s)" % sent)

	print("-- another machine, with that folder alone")
	await History.end()
	Files.remove_tree(_at.path_join("one"))
	await _machine("two")
	_ok(NoteStore.paths().is_empty() and not DirAccess.dir_exists_absolute(History.base.path_join("table")),
		"THE CONTROL: it has nothing")
	await HistoryBackup.send_to(shelf)
	var mine := NoteStore.folder().path_join("The Kettle.md")
	Files.write_text(mine, "Another kettle.\n")
	await History.settle()
	var clash: String = await HistoryBackup.send()
	_ok(not clash.is_empty() and HistoryBackup.parted, "two machines that both wrote are told apart, nothing forced (%s)" % clash)
	var took: String = await HistoryBackup.take_in()
	_ok(took.is_empty(), "the other's history is taken in (%s)" % took)
	var gone: Array = await HistoryBackup.missing()
	_ok(gone.size() == 2 and (gone[0] as Dictionary).has("note"),
		"what this machine lacks is listed: the note and its show's episodes (%s)"
		% str(gone.map(func(g: Dictionary) -> String: return "%s: %s" % [g["name"], g["said"]])))
	var back: String = await HistoryBackup.bring_back(gone)
	_ok(back.is_empty(), "it is brought back (%s)" % back)
	var now := NoteStore.folder().path_join("The Kettle 2.md")
	_ok(FileAccess.get_file_as_string(mine) == "Another kettle.\n"
		and FileAccess.get_file_as_string(now).contains("Three lines."),
		"the note is there, under a name that was free")
	_ok(FileAccess.get_file_as_string(now.get_basename().path_join("PLAN.md")) == "The plan.\n"
		and FileAccess.file_exists(History.base.path_join("readings/%s/storyboard.json" % _key(now))),
			"...with its brief and its storyboard")
	var again := Steps.new(History.base.path_join("table/the-kettle/7"))
	_ok(FileAccess.get_file_as_string(again.file_of("say")) == "It sings.\n", "the episode's words are there")
	_ok(not again.stale("say") and not again.changed_by_hand("say") and not again.stale("plan"),
		"...standing as they were made, nothing to write anew")
	_ok(not again.has("image"), "its picture alone is gone, to be made again")
	await History.sweep()
	_ok((await History.saves(PackedStringArray(["notes/%s" % _key(now)]))).size() >= 4, "the note's whole history came with it")
	_ok((await HistoryBackup.missing()).is_empty(), "and nothing more is missing")
	var joined: String = await HistoryBackup.send()
	_ok(joined.is_empty(), "joined, it is sent (%s)" % joined)
	var count: Dictionary = await Git.run(shelf.path_join(HistoryBackup.FOLDER_REPO),
		PackedStringArray(["rev-list", "--count", "--first-parent", "main"]))
	var all: Dictionary = await Git.run(shelf.path_join(HistoryBackup.FOLDER_REPO),
		PackedStringArray(["rev-list", "--count", "main"]))
	_ok(_number(all) > _number(count), "the folder has the saves of both (%d, %d of them this machine's)"
		% [_number(all), _number(count)])
	await History.end()
	Files.remove_tree(_at)
	print("history_backup_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## The machine called [param name] from here on, its history opened.
func _machine(name: String) -> void:
	await History.end()
	HistoryBackup.to = ""
	History.root = _at.path_join(name).path_join("history")
	History.base = _at.path_join(name)
	NoteStore.root = _at.path_join(name).path_join("notes")
	NoteStore.listed = PackedStringArray([NoteStore.folder()])
	History.begin()
	while not History.is_open() and History.fault.is_empty():
		await get_tree().process_frame
	await History.settle()


static func _key(note: String) -> String:
	return String(HistorySources.names_of(PackedStringArray([note]))[note])


static func _number(r: Dictionary) -> int:
	return int((r["out"] as PackedByteArray).get_string_from_ascii())
