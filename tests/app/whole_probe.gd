extends SceneTree

## whole_probe - is this project whole enough to be run: every shader compiles, and every city's episode reads. What
## scripts/steady.sh asks of a copy before an open app goes to it.
##
##   GHOST_PROBE_GPU=1 xvfb-run -a godot --audio-driver Dummy --path . --script tests/app/whole_probe.gd
##
## `-- --listed=FILE` asks only of the shaders its lines `shader res://...` name, and of the cities where one says `cities`.
##
## Prints `whole: yes`, or what is wrong. A shader's errors are the engine's own (`SHADER ERROR`), counted by who runs this.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var wrong := PackedStringArray()
	var shaders := 0
	var listed := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--listed="):
			listed = FileAccess.get_file_as_string(a.trim_prefix("--listed=")).split("\n", false)
	for f in DirAccess.get_files_at("res://shaders"):
		if f.ends_with(".gdshader") and (listed.is_empty() or listed.has("shader res://shaders/" + f)):
			shaders += 1
			var s := load("res://shaders/" + f) as Shader
			if s == null:
				wrong.append("%s does not load" % f)
				continue
			var m := ShaderMaterial.new()
			m.shader = s
	var read := 0
	var script := load("res://src/world/distribution.gd") as GDScript
	for show in DirAccess.get_directories_at("user://table") if listed.is_empty() or listed.has("cities") \
		else PackedStringArray():
		for ep in DirAccess.get_directories_at("user://table/" + show):
			var at := "user://table/%s/%s/distributions.json" % [show, ep]
			if not FileAccess.file_exists(at):
				continue
			read += 1
			var said: PackedStringArray = script.call("problems", JSON.parse_string(FileAccess.get_file_as_string(at)))
			for w in said:
				wrong.append("%s/%s: %s" % [show, ep, w])
	for i in 3:
		await process_frame
	for w in wrong:
		print("whole: no - ", w)
	if wrong.is_empty():
		print("whole: yes (%d shaders, %d cities)" % [shaders, read])
	quit(0 if wrong.is_empty() else 1)
