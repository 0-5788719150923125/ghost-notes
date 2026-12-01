extends SceneTree

## Scratch: LetterScript's blocks and parse over a corpus of letters, hashed (a parity check for reading letters on ScriptWalk).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var texts: Array = []
	var C: Dictionary = load("res://tests/desk/letter_check.gd").get_script_constant_map()
	for k in ["LETTER", "PICTURES", "HESITANT"]:
		texts.append(String(C[k]))
	for path in FileAccess.get_file_as_string(args[0]).split("\n", false):
		texts.append(FileAccess.get_file_as_string(String(path)))
	var out := PackedStringArray()
	for i in texts.size():
		var body: String = texts[i]
		out.append("%d blocks %s" % [i, str(LetterScript.blocks(body)).sha256_text().left(16)])
		out.append("%d parse %s" % [i, JSON.stringify(LetterScript.parse(body, 3), "", true).sha256_text().left(16)])
	var f := FileAccess.open(args[1], FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	quit(0)
