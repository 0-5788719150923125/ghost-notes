extends Node
class_name AutoDocs

## AutoDocs - `docs.py` run at every development launch, so `docs/`, the README's lists and the roadmap's
## order follow the code without anyone running it by hand. It runs in the background and writes only the
## files whose text changed (the same output `python docs.py --check` holds); what it says lands in the app's
## log as `[docs.py] ...`, its warnings (drift a person must resolve) as errors.
##
## ...and long lines wrapped first (`--wrap-settled`, scripts/autodoc/wrap.py), in the files edited since the last launch that
## nobody has touched for ten minutes.
##
## ...and `data/defaults.yaml` the same way ([NoteDefaults]): a second ghost, headless, with `--write-defaults`, which writes it
## again where the code's defaults changed, and says what is wrong with any file under data/ ([method Data.problems]), each as
## an error. Another process, as what it reads names every card.
##
## Main adds it once the launch has settled (`main._upkeep`), never before the home screen.
##
## An app run from a copy of the checkout (scripts/steady.sh) does all of it in the checkout ([method Boot.checkout]).
##
## Only in development: where Godot's `editor` feature is (an exported build has no docs.py), in a window (a
## headless run is automation), and never in a read-only process (a render, an export, a probe), so a test
## never rewrites the tree. The interpreter is Ghost Notes' own ([method Provision.python_exe]); until uv has
## installed it, a `python3` on the machine stands in. docs.py is stdlib only.

const SCRIPT := "res://docs.py"
## The flag that wraps long lines before the docs are written (docs.py).
const WRAP := "--wrap-settled"
## The flag that writes the defaults' file (main.gd).
const DEFAULTS := "--write-defaults"


func _ready() -> void:
	var why := skip_reason()
	if why.is_empty():
		var py := python()
		if py.is_empty():
			print("ghost docs: not regenerated - no Python yet")
		elif Subprocess.start(py, PackedStringArray(["-I", Boot.checkout().path_join(SCRIPT.trim_prefix("res://")), WRAP]),
			"docs.py") <= 0:
			print("ghost docs: could not start docs.py")
		var args := PackedStringArray(["--headless", "--path", Boot.checkout()])
		args.append_array(Subprocess.own_log("defaults"))
		args.append_array(PackedStringArray(["--", DEFAULTS]))
		if Subprocess.start(OS.get_executable_path(), args, "defaults") <= 0:
			print("ghost defaults: could not start their writing")
	queue_free()


## Why this process leaves the docs alone ("" when it regenerates them).
func skip_reason() -> String:
	if not OS.has_feature("editor"):
		return "not a development build"
	if DisplayServer.get_name() == "headless":
		return "headless"
	# by its node, not its name: a `--script` run compiles this before the autoloads exist
	var st: Node = get_tree().root.get_node_or_null("Settings") if is_inside_tree() else null
	if st == null or bool(st.call(&"is_read_only")):
		return "a read-only process"
	if not FileAccess.file_exists(SCRIPT):
		return "no docs.py in this checkout"
	return ""


## The interpreter docs.py runs on: Ghost Notes' own, else the machine's `python3`; "" when neither is here.
static func python() -> String:
	var own := Provision.python_exe()
	return own if not own.is_empty() else Deps.resolve("python3")
