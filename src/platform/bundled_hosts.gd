extends RefCounted
class_name BundledHosts

## BundledHosts - the Python hosts a build carries, put where its own processes can read them.
##
## External Python processes cannot read the exported res:// pack. The build includes one
## archive of hosts/ in that pack; on first use, copy it to a versioned user:// directory.
## The editor keeps using the source tree directly.

const ARCHIVE := "res://data/hosts_bundle.zip"
## The hosts a step may be made by, each run on one spec file and answering in `done.json` (`{ok, error}` and what it made): what
## it `needs` installed ([Deps]), the environment and `script` it is, the `word` it is told before its spec, the names of its spec
## filled with places in the folder it works in (`told`) or with where a tool of ghost's is (`tool`: the name, what it is of, the
## tool), and what it is `doing`, as a row says it.
const PROGRAMS := {
	"paint": {"needs": ["paint_venv"], "env": "user://paint_venv", "script": "res://hosts/paint/run.py", "told": {"out": ""},
		"doing": "the painter"},
	"typeset": {"needs": ["tex", "math_venv"], "env": "user://math_venv", "script": "res://hosts/math/typeset.py",
		"told": {"out": "done.json", "work": "work"}, "tool": ["bin", "tex", "latex"],
			"doing": "laying out what is written with TeX"},
	"cutout": {"needs": ["puppet_venv"], "env": "user://puppet_venv", "script": "res://hosts/puppet/rig.py", "word": "sticker",
		"told": {"dir": ""}, "doing": "cutting it off its ground"}}
static var _root := ""


static func path(resource_path: String) -> String:
	if not resource_path.begins_with("res://hosts/"):
		printerr("bundled hosts: expected a res://hosts/ path: ", resource_path)
		return ""
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path(resource_path)
	if _root.is_empty() and not _prepare():
		return ""
	var absolute := _root.path_join(resource_path.trim_prefix("res://hosts/"))
	return absolute if FileAccess.file_exists(absolute) else ""


## What host [param script] answers of [param spec], run in environment [param env] (`user://...`) with its own files in [param
## folder], removed after: its answer, or `{stopped, log}` where it gave none - "bare" (the environment or the host is not there),
## "unwritten" (its spec could not be), "unstarted" or "failed", with the end of what it wrote. Awaits the host; one that is to be
## stopped or watched is begun by its owner ([Subprocess]).
static func answered(script: String, env: String, spec: Dictionary, folder: String, tag: String) -> Dictionary:
	var py := Deps.venv_bin(env, "python")
	var host := path(script)
	if not FileAccess.file_exists(py) or host.is_empty():
		return {"stopped": "bare", "log": ""}
	DirAccess.make_dir_recursive_absolute(folder)
	var stem := folder.path_join("asked_%d_%d" % [Time.get_ticks_usec(), randi()])
	if not Files.write_text(stem + ".json", JSON.stringify(spec.merged({"out": stem + ".out.json"}, true))).is_empty():
		return {"stopped": "unwritten", "log": ""}
	var pid := Subprocess.start_logged(py, PackedStringArray(["-I", host, stem + ".json"]), stem + ".log", tag)
	if pid <= 0:
		return {"stopped": "unstarted", "log": ""}
	while Subprocess.alive(pid):
		await (Engine.get_main_loop() as SceneTree).create_timer(0.25).timeout
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(stem + ".out.json")) \
		if FileAccess.file_exists(stem + ".out.json") else null
	for end: String in [".json", ".out.json"]:
		Files.remove(stem + end)
	if not (answer is Dictionary):
		return {"stopped": "failed", "log": FileAccess.get_file_as_string(stem + ".log").strip_edges().right(600)}
	Files.remove(stem + ".log")
	return answer


static func _prepare() -> bool:
	var digest := FileAccess.get_sha256(ARCHIVE)
	if digest.is_empty():
		printerr("bundled hosts: missing ", ARCHIVE)
		return false
	var folder := "user://bundled_hosts/" + digest.substr(0, 16)
	var marker := folder.path_join("ready.txt")
	if FileAccess.file_exists(marker) and FileAccess.get_file_as_string(marker) == digest:
		_root = ProjectSettings.globalize_path(folder)
		return true
	var reader := ZIPReader.new()
	if reader.open(ARCHIVE) != OK:
		printerr("bundled hosts: could not open ", ARCHIVE)
		return false
	for file in reader.get_files():
		if file.is_empty() or file.begins_with("/") or ".." in file.split("/"):
			printerr("bundled hosts: unsafe archive path: ", file)
			reader.close()
			return false
		var dest := folder.path_join(file)
		if DirAccess.make_dir_recursive_absolute(dest.get_base_dir()) != OK:
			reader.close()
			return false
		if not Files.write_bytes(dest, reader.read_file(file)).is_empty():
			reader.close()
			return false
	reader.close()
	if not Files.write_text(marker, digest).is_empty():
		return false
	_root = ProjectSettings.globalize_path(folder)
	return true
