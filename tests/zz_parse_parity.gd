extends SceneTree
# Hashes DispatchScript.parse of every body in the list (argv after --): one line per body, then the whole.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var bodies: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var out := PackedStringArray()
	for b in bodies:
		var p: Dictionary = DispatchScript.parse(String(b))
		out.append(str(hash(var_to_str(p))))
	var f := FileAccess.open(args[1], FileAccess.WRITE)
	f.store_string("\n".join(out))
	print("parity: %d bodies, whole %d" % [bodies.size(), hash("\n".join(out))])
	quit(0)
