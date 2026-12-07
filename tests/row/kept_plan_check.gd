extends "res://tests/probe_case.gd"

## kept_plan_check - each episode's last plan is kept ([WorldRows]: its acts' windows' keys, by what it was planned from), so an
## episode opened again shows what is made before its set stands.
##
##   tests/run_boot_probe.sh tests/row/kept_plan_check.gd 120
##
## - A plan made is kept beside the sounds; the episode opened again takes its acts and their keys at once, before any plan.
## - Only from what it was planned from: the controls - the same episode with a word added to its script, and another episode
##   with the same script - take nothing.
##
## The episode and the sounds' folder are the test's own (made here, under [constant ROOT]).

const ROOT := "user://kept_plan_check"
const SCRIPT := "<!-- tap: fur, left, soft, left hand -->\nOkay. Levels. <!-- /tap -->\n\n<!-- scratch: fur, right, slow, right hand, 6 -->\nHi, welcome back.\n"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Files.remove_tree(ROOT)
	var ep := ProjectSettings.globalize_path(ROOT.path_join("episode"))
	DirAccess.make_dir_recursive_absolute(ep)
	ContactSounds.root = ROOT.path_join("sounds")
	var rows := WorldRows.for_note({}) as WorldRows
	add_child(rows)
	await get_tree().process_frame
	rows._watched = ep
	rows._script = SCRIPT
	rows._take = {"words": [], "intro": 1.0, "outro": 1.0}
	rows._hold()
	var acts: Array = HandsWork.acts_of(rows._marks_reader(), SCRIPT, {}, {})["acts"]
	rows._plan_for = rows._plan_inputs()
	var keys: Array = []
	for i in acts.size():
		keys.append(PackedStringArray(["k%da" % i, "k%db" % i]))
	rows._keys = keys
	rows._keep_plan()
	_ok(acts.size() == 2 and FileAccess.file_exists(rows._plan_path()), "a plan made is kept beside the sounds")
	rows._keys = []
	rows._acts = []
	rows._kept_tried = ""
	rows._take_kept_plan()
	_ok(rows._acts.size() == 2 and rows._keys == keys, "opened again, its acts and their keys are taken at once")
	rows._keys = []
	rows._kept_tried = ""
	rows._script = SCRIPT + "A word more.\n"
	rows._take_kept_plan()
	_ok(rows._keys.is_empty(), "control: a word added to its script, nothing is taken")
	rows._script = SCRIPT
	rows._watched = ep + "_other"
	rows._kept_tried = ""
	rows._take_kept_plan()
	_ok(rows._keys.is_empty(), "control: another episode with the same script takes nothing")
	rows.queue_free()
	await get_tree().process_frame
	ContactSounds.root = ContactSounds.ROOT
	Files.remove_tree(ROOT)
	print("kept_plan_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(0 if _fails == 0 else 1)
