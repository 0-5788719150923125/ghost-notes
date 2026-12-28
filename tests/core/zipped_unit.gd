extends "res://tests/unit_ok_case.gd"

## Files packed into one archive (src/core/zipped.gd): a unit of tests/core/core_units_check.gd (`-- --only=zipped_unit`)
##
## - the engine's reader finds every file, each as it was: words, bytes, one with nothing in it, a name in another alphabet.
## - one asked to be left alone is there to be read in the archive (control: one that was not is packed smaller).

const ROOT := "user://zipped_unit"


func _init() -> void:
	Files.remove_tree(ROOT)
	var long := "the same line again\n".repeat(400).to_utf8_buffer()
	var files := {"mimetype": "plain/words".to_ascii_buffer(), "a/long.txt": long, "none": PackedByteArray(),
		"море.bin": PackedByteArray([0, 255, 7])}
	var raw := Zipped.of(files, PackedStringArray(["mimetype"]))
	var path := ROOT.path_join("a.zip")
	_ok(Files.write_bytes(path, raw).is_empty(), "written")
	var zip := ZIPReader.new()
	_ok(zip.open(path) == OK and zip.get_files().size() == 4, "the engine opens it")
	for name: String in files:
		_ok(zip.read_file(name) == files[name], "%s is as it was" % name)
	zip.close()
	_ok(raw.slice(30, 49).get_string_from_ascii() == "mimetypeplain/words", "one left alone reads in the archive itself")
	_ok(raw.size() < long.size() / 4, "control: the others are packed")
	Files.remove_tree(ROOT)
	print("zipped_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
