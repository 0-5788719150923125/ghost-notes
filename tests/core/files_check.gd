extends "res://tests/check_case.gd"

## files_check - what is kept on the disk written whole or not at all, read back and measured ([Files]). No renderer.
##
##   godot --headless --path . --script res://tests/core/files_check.gd
##
## - A text kept in a folder that is not there yet: the folder made, the file whole, no `.part` left beside it; kept again, the
##   new text stands whole.
## - JSON kept indented reads back as it went; its size is its bytes.
## - A folder of kept entries lists each `.json` with its `file`, sorted by name whatever the case, leaving out what is not JSON
##   and an entry its reader cannot read. Held ([method Files.entries_held]), it is listed once - the same entries at every ask -
##   and again once a file of it is written. Control: listed and not held, it is read at every ask.
## - Bytes, a file written through a callback, a picture (PNG or JPEG as its name says), a sound, a config and a copy are each
##   kept whole, no part left; two writes to one path never share a part.
## - A write whose fill or check says why leaves what stood untouched, and no part: a text read back unlike itself is refused.
## - A credential is the owner's alone, its folder too; a stream appends where asked; a patch changes a file where it stands.
## Controls: a file that is not there measures -1 and a missing folder lists nothing; a path that cannot be written (under a file)
## says why rather than ""; a part another program wrote is put in place, and one that is not there is refused.
##
## Writes only under the repo's dist/ (a scratch folder, removed at the end).


func _initialize() -> void:
	print("files_check")
	var root := ProjectSettings.globalize_path("res://dist/files_check")
	Files.remove_tree(root)
	var deep := root.path_join("a/b/note.txt")
	_ok(Files.write_text(deep, "first").is_empty() and FileAccess.get_file_as_string(deep) == "first"
		and not FileAccess.file_exists(deep + ".part"), "a text kept in a folder not there yet is whole, with no .part beside it")
	_ok(Files.write_text(deep, "second, longer").is_empty() and FileAccess.get_file_as_string(deep) == "second, longer",
		"kept again, the new text stands whole")

	var j := root.path_join("one.json")
	var v := {"name": "Zed", "n": 3, "list": [1, 2]}
	_ok(Files.write_json(j, v).is_empty(), "JSON is kept")
	var back: Variant = JSON.parse_string(FileAccess.get_file_as_string(j))
	_ok(back is Dictionary and String(back["name"]) == "Zed" and int(back["n"]) == 3, "JSON reads back as it went")
	_ok(FileAccess.get_file_as_string(j).contains("\n\t"), "JSON is kept indented")
	_ok(Files.size_of(j) == FileAccess.get_file_as_string(j).to_utf8_buffer().size(), "its size is its bytes")

	Files.write_json(root.path_join("two.json"), {"name": "alpha"})
	Files.write_json(root.path_join("bad.json"), {"other": true})
	Files.write_text(root.path_join("skip.txt"), "not json")
	var read := func(path: String) -> Dictionary:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		return d if d is Dictionary and (d as Dictionary).has("name") else {}
	var listed := Files.entries(root, read)
	var names: Array = listed.map(func(e: Dictionary) -> String: return String(e["name"]))
	_ok(names == ["alpha", "Zed"], "a folder lists its readable JSON entries by name, case aside (%s)" % [names])
	_ok(listed.all(func(e: Dictionary) -> bool: return String(e["file"]).begins_with(root)), "each listed entry has its file")
	# held: a folder nothing writes (the shipped props) is listed once, the same Array at every ask
	var shipped := ProjectSettings.globalize_path("res://data/props")
	var once := Files.entries_held(shipped, read)
	_ok(not once.is_empty() and is_same(once, Files.entries_held(shipped, read)),
		"a folder held is listed once: the same entries at the next ask (%d)" % once.size())
	_ok(not is_same(Files.entries(shipped, read), Files.entries(shipped, read)),
		"control: a folder listed, not held, is read again at every ask")
	# ...and a folder written is listed again, with what was written
	var before := Files.entries_held(root, read)
	Files.write_json(root.path_join("three.json"), {"name": "mid"})
	var after := Files.entries_held(root, read)
	_ok(before.size() == 2 and after.map(func(e: Dictionary) -> String: return String(e["name"])) == ["alpha", "mid", "Zed"],
		"a folder held is listed again once a file of it is written (%d, then %d)" % [before.size(), after.size()])
	Files.remove(root.path_join("three.json"))

	# every kind of file, kept whole
	var b := root.path_join("bytes.bin")
	_ok(Files.write_bytes(b, PackedByteArray([1, 2, 3])).is_empty() and FileAccess.get_file_as_bytes(b)
		== PackedByteArray([1, 2, 3]),
		"bytes are kept whole")
	var w := root.path_join("with.bin")
	_ok(Files.write_with(w, func(f: FileAccess) -> String:
		f.store_32(7)
		f.store_32(9)
		return "").is_empty() and Files.size_of(w) == 8, "a file written through a callback is kept whole")
	var img := Image.create(8, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.4, 0.6))
	var png := root.path_join("pic.png")
	var jpg := root.path_join("pic.jpg")
	Files.save_image(img, png)
	Files.save_image(img, jpg)
	_ok(FileAccess.get_file_as_bytes(png).slice(1, 4).get_string_from_ascii() == "PNG"
		and FileAccess.get_file_as_bytes(jpg).slice(0, 2) == PackedByteArray([0xFF, 0xD8]),
			"a picture is kept as its name says: PNG, JPEG")
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 8000
	wav.data = PackedByteArray([0, 0, 1, 0])
	var sound := root.path_join("sound.wav")
	var heard: AudioStreamWAV = AudioStreamWAV.load_from_file(sound) if Files.save_wav(wav, sound).is_empty() else null
	_ok(heard != null and heard.mix_rate == 8000 and heard.data == wav.data and not _parts_in(root),
		"a sound is kept as a WAV that loads back as it went")
	var cfg := ConfigFile.new()
	cfg.set_value("a", "b", 3)
	var conf := root.path_join("kept.cfg")
	var again := ConfigFile.new()
	_ok(Files.save_config(cfg, conf).is_empty() and again.load(conf) == OK and int(again.get_value("a", "b", 0)) == 3,
		"a config is kept and loads back")
	var copied := root.path_join("c/copied.png")
	_ok(Files.copy(png, copied).is_empty() and FileAccess.get_file_as_bytes(copied) == FileAccess.get_file_as_bytes(png),
		"a copy is kept whole, its folder made")
	_ok(Files.part_of(deep) != Files.part_of(deep) and Files.part_of(deep).ends_with(".part"),
		"two writes to one path never share a part")
	# refused writes leave what stood
	var said := Files.write_with(deep, func(f: FileAccess) -> String:
		f.store_string("half")
		return "the fill gave up")
	_ok(said == "the fill gave up" and FileAccess.get_file_as_string(deep) == "second, longer",
		"a fill that says why leaves what stood")
	var checked := Files.write_with(deep, func(f: FileAccess) -> String:
		f.store_string("checked")
		return "", func(_part: String) -> String: return "it did not check")
	_ok(checked == "it did not check" and FileAccess.get_file_as_string(deep) == "second, longer",
		"a check that says why leaves what stood")
	_ok(Files.write_text(deep, "read back", true).is_empty() and FileAccess.get_file_as_string(deep) == "read back",
		"a text read back as written replaces what stood")
	var told: Array = []
	var raw := root.path_join("raw.bin")
	var heard_by := Files.landed
	Files.landed = func(full: String) -> void: told.append(full)
	_ok(Files.write_text(deep, "\uFEFFone\r\ntwo\rthree\n", true).is_empty()
		and FileAccess.get_file_as_bytes(deep) == "one\ntwo\nthree\n".to_utf8_buffer(),
		"text is kept one way: no byte-order mark, each line ended by LF alone")
	_ok(Files.write_bytes(raw, "a\r\n".to_utf8_buffer()).is_empty() and FileAccess.get_file_as_bytes(raw)
		== "a\r\n".to_utf8_buffer(),
		"the control: bytes are kept as they are")
	_ok(told == [ProjectSettings.globalize_path(deep), ProjectSettings.globalize_path(raw)],
		"each file written is told of, by its path (%s)" % str(told))
	Files.landed = heard_by
	_ok(not _parts_in(deep.get_base_dir()) and not _parts_in(root), "no write, kept or refused, leaves a part")
	# a credential, a stream, a patch
	var secret := root.path_join("own/token.json")
	Files.write_private(secret, "{}")
	_ok(OS.get_name() == "Windows" or (FileAccess.get_unix_permissions(secret) == Files.OWNER_FILE
		and FileAccess.get_unix_permissions(secret.get_base_dir()) == Files.OWNER_DIR),
			"a credential is the owner's alone, its folder too")
	var log := root.path_join("log.txt")
	var s1 := Files.stream(log)
	s1.store_string("one\n")
	s1.close()
	var s2 := Files.stream(log, true)
	s2.store_string("two\n")
	s2.close()
	_ok(FileAccess.get_file_as_string(log) == "one\ntwo\n", "a stream appended to keeps what was there")
	var pf := Files.patch(b)
	pf.store_8(9)
	pf.close()
	_ok(FileAccess.get_file_as_bytes(b) == PackedByteArray([9, 2, 3]) and Files.patch(root.path_join("none.bin")) == null,
		"a patch changes a file where it stands (control: nothing to patch, none)")
	var theirs := root.path_join("theirs.txt.part")
	Files.write_text(theirs, "made by another program")
	_ok(Files.put_in_place(theirs, root.path_join("theirs.txt")).is_empty() and not FileAccess.file_exists(theirs)
		and not Files.put_in_place(root.path_join("absent.part"), root.path_join("absent.txt")).is_empty(),
		"control: a part another program wrote is put in place; one not there is refused")

	# controls
	_ok(Files.size_of(root.path_join("none.json")) == -1 and Files.size_of("") == -1, "control: a missing file measures -1")
	_ok(Files.entries(root.path_join("missing"), read).is_empty(), "control: a missing folder lists nothing")
	_ok(not Files.write_text(deep.path_join("under_a_file.txt"), "x").is_empty(),
		"control: a path under a file says why it failed")

	Files.remove_tree(root)
	print("files_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## Whether a part ([method Files.part_of]) stands in [param dir].
func _parts_in(dir: String) -> bool:
	return Array(DirAccess.get_files_at(dir)).any(func(f: String) -> bool: return f.ends_with(".part"))
