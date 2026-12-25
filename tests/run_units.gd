extends RefCounted

## run_units - every unit of a folder (`*_unit.gd`, tests/unit_case.gd) run in one process, one after another, each told apart in
## what is printed: `ok` or `FAIL` with its name and its time, and at the end how many failed.
##
## Use: a folder's runner (`tests/<folder>/<folder>_units_check.gd`, a test scripts/check.sh runs) calls [method run] with its
## tree and its folder; `-- --only=NAME[,NAME]` runs those units alone.
##
## A UNIT THAT IS SLOW, OR ABOUT WHAT IS SELDOM CHANGED, IS RUN APART: its header says `## Group: NAME`, and the folder's
## `NAME_units_check.gd` hands [method run] that name. A pass is kept by the runner, so an edit runs again only the groups that
## read what was edited.

## The longest a unit may take, in frames, before it is said to hang.
const MOST_FRAMES := 36000


## Run the units of folder [param dir] in group [param group] ("" those in none) under [param tree]: 0 when every one ended with
## 0, else 1.
static func run(tree: SceneTree, dir: String, group := "") -> int:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	var names: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with("_unit.gd") and (only.is_empty() or only.has(f.get_basename())):
			names.append(f)
	names.sort()
	var failed: Array = only.filter(func(n: String) -> bool: return not names.has(n + ".gd"))
	for n: String in failed:
		print("FAIL %s: there is no such unit in %s" % [n, dir])
	if only.is_empty():
		for f: String in names.duplicate():
			var of := group_of(dir.path_join(f))
			if of != group:
				names.erase(f)
			if not of.is_empty() and not FileAccess.file_exists(dir.path_join(of + "_units_check.gd")):
				print("FAIL %s: nothing runs its group, %s" % [f.get_basename(), of])
				failed.append(f.get_basename())
		if names.is_empty():
			print("FAIL %s: no unit is in group %s" % [dir.get_file(), group])
			failed.append(group)
	for f: String in names:
		var t0 := Time.get_ticks_msec()
		print("== %s" % f.get_basename())
		var unit: Object = (load(dir.path_join(f)) as GDScript).new()
		# (a test written to start where a SceneTree starts its main loop)
		if unit.has_method("_initialize") and int(unit.get("exit_code")) < 0:
			unit.call("_initialize")
		var frames := 0
		while int(unit.get("exit_code")) < 0 and frames < MOST_FRAMES:
			await tree.process_frame
			frames += 1
		var code := int(unit.get("exit_code"))
		var secs := float(Time.get_ticks_msec() - t0) / 1000.0
		if code != 0:
			failed.append(f.get_basename())
		print("%s %s %.1fs%s" % ["ok  " if code == 0 else "FAIL", f.get_basename(), secs, "  (hung)" if code < 0 else ""])
		unit = null
	print("%s: %d units, %s"
		% [dir.get_file() if group.is_empty() else group, names.size(), "ALL OK" if failed.is_empty() else "FAILED: "
		+ ", ".join(failed)])
	return 0 if failed.is_empty() else 1


## The group the unit at [param path] says it is in, "" for none.
static func group_of(path: String) -> String:
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("## Group: "):
			return line.trim_prefix("## Group: ").strip_edges()
		if line.begins_with("func ") or line.begins_with("var "):
			break
	return ""
