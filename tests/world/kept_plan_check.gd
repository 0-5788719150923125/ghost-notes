extends "res://tests/probe_case.gd"

## kept_plan_check - each episode's last plan is kept ([SetRows]: its acts' windows' keys and sounds, by what it was planned
## from), so an episode opened again shows what is made before its set stands.
##
##   tests/run_boot_probe.sh tests/world/kept_plan_check.gd 120
##
## - A plan made is kept beside the sounds; the episode opened again takes its acts, their keys and their sounds at once, before
##   any plan.
## - Only from what it was planned from: the controls - the same episode with a word added to its script, and another episode
##   with the same script - take nothing; one not taken names what changed (the script, and nothing else).
## - With no plan kept, the show's sounds are listed from the script's acts at once, before the set stands - one row for the
##   acts of one verb on one thing - each saying it is being planned (the control: none before the script is read).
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
	var rows := SetRows.for_note({}) as SetRows
	add_child(rows)
	await get_tree().process_frame
	rows.hands._watched = ep
	rows.hands._script = SCRIPT
	rows.hands._take = {"words": [], "intro": 1.0, "outro": 1.0}
	rows.hands.hold()
	var acts: Array = HandsWork.acts_of(rows.hands.marks_reader(), SCRIPT, {}, {})["acts"]
	rows.hands._plan_parts_for = rows.hands.plan_parts()
	rows.hands._plan_for = rows.hands._plan_inputs()
	var keys: Array = []
	var of: Array = []
	for i in acts.size():
		keys.append(PackedStringArray(["k%da" % i, "k%db" % i]))
		of.append(PackedStringArray(["tap fur", "tap fur"]))
	rows.hands.keys = keys
	rows.hands.of = of
	rows.hands.keep_plan()
	_ok(acts.size() == 2 and FileAccess.file_exists(rows.hands.plan_path()), "a plan made is kept beside the sounds")
	rows.hands.keys = []
	rows.hands.of = []
	rows.hands.acts = []
	rows.hands._kept_tried = ""
	rows.hands.take_kept_plan()
	_ok(rows.hands.acts.size() == 2 and rows.hands.keys == keys and rows.hands.of == of,
		"opened again, its acts, their keys and their sounds are taken at once")
	rows.hands.keys = []
	rows.hands._kept_tried = ""
	rows.hands._script = SCRIPT + "A word more.\n"
	rows.hands.take_kept_plan()
	_ok(rows.hands.keys.is_empty(), "control: a word added to its script, nothing is taken")
	var said := HandsHeard.kept_changes(JSON.parse_string(FileAccess.get_file_as_string(rows.hands.plan_path())),
		rows.hands.plan_parts())
	_ok(said == PackedStringArray(["script"]), "and it names what changed: %s" % ", ".join(said))
	rows.hands._script = SCRIPT
	rows.hands._watched = ep + "_other"
	rows.hands._kept_tried = ""
	rows.hands.take_kept_plan()
	_ok(rows.hands.keys.is_empty(), "control: another episode with the same script takes nothing")
	# no plan kept: the acts listed from the script at once, before the set stands (its worker let finish, then the set held
	# back, or a set standing within the frames waited starts a plan)
	for i in 600:
		if rows.hands._geo_task < 0:
			break
		await get_tree().process_frame
	rows.hands._geo = {}
	rows.hands._restand = false
	rows.hands._watched = ep + "_fresh"
	rows.hands._script = ""
	rows.hands.acts = []
	rows.hands.keys = []
	rows.hands._plan_v += 1
	await get_tree().process_frame
	_ok(rows.hands.acts.is_empty(), "control: before the script is read, no act is listed")
	rows.hands._script = SCRIPT
	rows.hands._take = {"words": [], "intro": 1.0, "outro": 1.0}
	rows.hands._plan_v += 1
	await get_tree().process_frame
	var row := PipelineRow.new()
	var names := rows.sounds.names()
	if not names.is_empty():
		rows.step_row("sound:" + String(names[0]), row)
	_ok(rows.hands.acts.size() == 2 and names == ["tap fur", "scratch fur"] and rows.hands.keys.is_empty()
		and rows.hands._plan_task < 0
		and row.said.begins_with("being planned"),
		"the show's sounds are listed from the acts at once, before any plan, each saying it is being planned (%s: %s)"
			% [str(names), row.said])
	rows.queue_free()
	await get_tree().process_frame
	ContactSounds.root = ContactSounds.ROOT
	Files.remove_tree(ROOT)
	print("kept_plan_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(0 if _fails == 0 else 1)
