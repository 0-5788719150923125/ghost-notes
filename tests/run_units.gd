extends RefCounted

## run_units - every unit of a folder (`*_unit.gd`, tests/unit_case.gd) run in one process, one after another, each told apart in
## what is printed: `ok` or `FAIL` with its name and its time, and at the end how many failed.
##
## Use: a folder's runner (`tests/<folder>/<folder>_units_check.gd`, a test scripts/check.sh runs) calls [method run] with its
## tree and its folder; `-- --only=NAME[,NAME]` runs those units alone.

## The longest a unit may take, in frames, before it is said to hang.
const MOST_FRAMES := 36000


## Run the units of folder [param dir] under [param tree]: 0 when every one ended with 0, else 1.
static func run(tree: SceneTree, dir: String) -> int:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	var names: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with("_unit.gd") and (only.is_empty() or only.has(f.get_basename())):
			names.append(f)
	names.sort()
	var failed: Array = []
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
	print("%s: %d units, %s" % [dir.get_file(), names.size(), "ALL OK" if failed.is_empty() else "FAILED: " + ", ".join(failed)])
	return 0 if failed.is_empty() else 1
