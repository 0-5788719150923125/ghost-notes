extends "res://tests/unit_ok_case.gd"

## contact_count_unit - how many of the studio's sounds are made, as [ContactSounds] says it ([member ContactSounds.status]): a
## sound found made on the disk (by the other maker, or before) is counted as the maker comes to it, so the count reaches every
## sound made and the line goes quiet (CONTROL: before it looks, the same sound is not counted).
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=contact_count_unit`)

const ROOT := "user://contact_count_unit"


func _init() -> void:
	var was_root := ContactSounds.root
	Files.remove_tree(ROOT)
	ContactSounds.root = ROOT
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	Files.write_text(ContactSounds.wav_of("aa"), "made")
	var cs := ContactSounds.new()
	# (nothing made or read here: only what is on the disk counted)
	cs.reads = false
	cs.auto = false
	cs.want({"aa": {"secs": 1.0}, "bb": {"secs": 1.0}})
	_ok(cs.status.ends_with("0 of 2"), "CONTROL: before the maker looks, the sound on the disk is not counted (%s)" % cs.status)
	cs.pump()
	_ok(cs.status.ends_with("1 of 2"), "the sound found on the disk is counted as the maker comes to it (%s)" % cs.status)
	Files.write_text(ContactSounds.wav_of("bb"), "made")
	cs.pump()
	_ok(cs.status.is_empty(), "every sound made, the line goes quiet (%s)" % cs.status)
	cs.stop()
	ContactSounds.root = was_root
	Files.remove_tree(ROOT)
	quit(1 if _fails > 0 else 0)
