extends SceneTree

## tool_words_probe - every toolset's tool list as an agent reads it ([AgentToolset.descriptor]), written to a JSON file, so a
## toolset's words moved into its rules file can be held word for word to what they were: run it before the move and after, and
## compare the two files. Each word a row or a rules file fills in (`{key}` in a row, `{{key}}` in rules) stands as `«key»`.
## What its replies say is not here: hold those by calling the toolset's methods.
##
##   godot --headless --path . --log-file <scratch>/p.log --script res://tests/agent/tool_words_probe.gd -- --out=<scratch>/x.json


func _init() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
	if out_path.is_empty():
		print("tool_words_probe: give --out=<file>")
		quit(1)
		return
	var all := {}
	var names := RegEx.create_from_string("\\{\\{?(\\w+)\\}\\}?")
	for dir in DirAccess.get_directories_at("res://src"):
		for f in DirAccess.get_files_at("res://src".path_join(dir)):
			if not f.ends_with("_tools.gd"):
				continue
			var script := load("res://src".path_join(dir).path_join(f)) as Script
			var consts := script.get_script_constant_map() if script != null else {}
			if not consts.has("TOOLS"):
				continue
			var rows: Dictionary = consts["TOOLS"]
			var rules := String(consts.get("RULES", ""))
			var seen := JSON.stringify(rows)
			for name in (Rules.names(rules + ".tools") if not rules.is_empty() else PackedStringArray()):
				seen += Rules.written("%s.tools.%s" % [rules, name])
			var words := {}
			for m in names.search_all(seen):
				words[m.get_string(1)] = "«%s»" % m.get_string(1)
			var listed: Array = []
			for key: Variant in rows:
				listed.append(AgentToolset.descriptor(String(key), rows[key], words, rules))
			all["src/%s/%s" % [dir, f]] = listed
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(all, "  ", true))
	file.close()
	print("tool_words_probe: %d toolsets written to %s; missing: %s" % [all.size(), out_path, str(Rules.missing)])
	quit(0)
