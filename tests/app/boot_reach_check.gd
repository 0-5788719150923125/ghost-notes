extends SceneTree

## boot_reach_check - what is compiled before the home screen is drawn: a script naming a class compiles it, and all it names, so
## one name in what the app starts with can hold the window still for half the project.
##
##   godot --headless --path . --script tests/app/boot_reach_check.gd
##
## - The main script, the notes list and the furniture, loaded as a launch loads them, compile no more than [constant MOST] of
##   src's scripts, and none of [constant NEVER]: what they open later is named by its path (`_script`, [method
##   Asking.register_at]) and compiled behind the list ([ScriptsAhead]).
## - Control: the designer's own script, loaded, is over that.

const FIRST := ["res://src/app/main.gd", "res://src/app/notes_list.gd", "res://src/app/chrome.gd"]
const MOST := 230
const NEVER := ["res://src/world/distributed_part.gd", "res://src/world/top_part.gd", "res://src/reading/reading_panel.gd",
	"res://src/agent/role_design.gd"]
const CONTROL := "res://src/agent/role_design.gd"


# (as it processes, never as it starts: a script run by itself is compiled before the app's autoloads are there)
func _process(_delta: float) -> bool:
	var fails := 0
	for path: String in FIRST:
		if load(path) == null:
			printerr("  FAIL ", path, " does not load")
			fails += 1
	var got := _compiled()
	print("  %d of src's scripts compiled before the home screen (at most %d)" % [got.size(), MOST])
	if got.size() > MOST:
		printerr("  FAIL too many: name what is opened later by its path")
		fails += 1
	for path: String in NEVER:
		if got.has(path):
			printerr("  FAIL %s is compiled before the home screen" % path)
			fails += 1
	load(CONTROL)
	var more := _compiled().size()
	if more <= MOST:
		printerr("  FAIL CONTROL: a script that names the worlds should be over it (%d)" % more)
		fails += 1
	print("boot_reach_check: %s" % ("ALL OK" if fails == 0 else "FAILED (%d)" % fails))
	quit(1 if fails > 0 else 0)
	return true


func _compiled(dir := "res://src") -> PackedStringArray:
	var out := PackedStringArray()
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_compiled(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and ResourceLoader.has_cached(dir.path_join(f)):
			out.append(dir.path_join(f))
	return out
