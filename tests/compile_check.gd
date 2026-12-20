extends SceneTree

## compile_check - that every GDScript in the project COMPILES, the analyzer's checks included.
##
##   godot --headless --path . --script tests/compile_check.gd
##
## `godot --editor --quit` (scripts/check.sh's `parse`) registers the class names and resolves
## every UID, but it only PARSES a script: a type error, an unknown identifier or an inference
## that cannot be made surfaces the first time something LOADS the script - in whichever mode or
## test happens to load it first, as a failure that says nothing about where it came from. This
## loads every script under src/ and tests/ and names any that does not come back.
##
## EVERY FOLDER IS HELD TO ITS TYPES (project.godot's warning `directory_rules`: `res://` marked 1, the longer path winning):
## there a declaration without a type, or a property or method a value's type may not have, is a compile error
## (`untyped_declaration`, `unsafe_property_access`, `unsafe_method_access` at 2), so this sweep holds them too. A row marked 0
## leaves a folder out: the tests of another session's work, until they are typed and the row goes.

const ROOTS := ["res://src", "res://tests"]


func _init() -> void:
	_run.call_deferred()


## DEFERRED, not in _init: the autoloads' names (Director, Spectrum, Settings) resolve only once
## the tree is up, so a script naming one fails to compile from _init and compiles fine in the
## app - which is a harness artifact, not a finding.
func _run() -> void:
	await process_frame
	var bad: Array = []
	var n := 0
	# (`-- --listed=FILE`: the scripts its lines `script res://...` name, alone, as scripts/steady.sh asks of a changed copy)
	var listed := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--listed="):
			listed = FileAccess.get_file_as_string(a.trim_prefix("--listed="))
	for root: String in ROOTS:
		for path: String in _scripts(root) if listed.is_empty() else _named(listed, root):
			n += 1
			# Through the cache: a script already loaded (an autoload, a dependency) compiled to
			# get there, and reloading one that is live - CACHE_MODE_IGNORE - trips an internal
			# error in the engine and hangs it (measured on 4.7.2).
			var s: Script = ResourceLoader.load(path, "Script")
			if s == null or not s.can_instantiate():
				bad.append(path)
	# THE CONTROL: a script that cannot compile must be caught, or the sweep proves nothing.
	var probe := GDScript.new()
	probe.source_code = "extends Node\nfunc f() -> void:\n\tvar x := undefined_thing\n"
	var control_caught := probe.reload() != OK
	if not control_caught:
		print("compile_check: FAIL - the control compiled: a script with an unknown identifier "
			+ "was accepted, so this check cannot see a broken one")
	# THE TYPING CONTROL: each folder held to its types (project.godot's warning `directory_rules`, a folder's row 1) must refuse
	# a script that leaves a type out, or a folder could fall off its rules unseen.
	var typed := _typed_folders()
	for root: String in ROOTS:
		if not typed.has(root):
			typed.append(root)
	var loose: Array = []
	for d: String in typed:
		var t := GDScript.new()
		t.source_code = "extends RefCounted\nfunc f() -> void:\n\tfor k in {}:\n\t\tpass\n"
		t.resource_path = d.path_join("_typing_control.gd")
		if t.reload() == OK:
			loose.append(d)
	for d: String in loose:
		print("compile_check: FAIL - %s is held to its types, but a script there that leaves one out compiled" % d)
	if bad.is_empty() and control_caught and loose.is_empty() and (n > 0 or not listed.is_empty()):
		print("compile_check: ALL OK - %d scripts compile, %d folders held to their types" % [n, typed.size()])
		quit(0)
		return
	for p: String in bad:
		print("compile_check: FAIL - %s does not compile" % p)
	quit(1)


func _named(listed: String, root: String) -> Array:
	return Array(listed.split("\n", false)).filter(func(l: String) -> bool: return l.begins_with("script " + root + "/")).map(
		func(l: String) -> String: return l.trim_prefix("script "))


func _scripts(dir: String) -> Array:
	var out: Array = []
	var da := DirAccess.open(dir)
	if da == null:
		return out
	for f in da.get_files():
		# tests/run_boot_probe.sh's private copies come and go under a concurrent run
		if f.ends_with(".gd") and not f.begins_with("_probe_"):
			out.append(dir.path_join(f))
	for d in da.get_directories():
		out.append_array(_scripts(dir.path_join(d)))
	return out


## The folders held to their types: project.godot's warning `directory_rules` rows that take the warnings in (1).
func _typed_folders() -> Array:
	var rules: Dictionary = ProjectSettings.get_setting("debug/gdscript/warnings/directory_rules", {})
	return rules.keys().filter(func(k: Variant) -> bool: return int(rules[k]) == 1)
