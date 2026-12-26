extends Node

## doc_sync_check - the Generative panel reading from a file, end to end.
##
## [code]doc_source_unit.gd[/code] holds [FrontMatter] to account on strings; this holds the panel to account on a
## real document, since every claim is about the wiring and fails silently:
##
##   The frontmatter is never spoken.
##   A speak re-reads the disk, else the panel performs the version current when the document was opened.
##   Clear detaches, it does not delete: a synced file is left byte-identical, a script synced to nothing comes back
##   with one undo, and a synced script is never copied into Settings.
##   Save… is a standing state: the script lands in the new file with the voice in its frontmatter and later edits land
##   there too; [signal DocSource.moved] names the file it left and the one it went to, the old file is left byte for
##   byte, and saving into the file it is in already moves nothing.
##   The mark ticks only for a write ([SaveMark]): in a process that may not write (the last check's control) it keeps
##   turning and never ticks.
##   The voice is restored and saved (a cast of two readers that comes back as one is the feature not working).
##   The save is automatic, on a quiet period: a dial moved is written with no button, and not written while it is
##   still moving. Both halves are asserted, since "it saved" also passes on a version that saves constantly.
##   The words can be written in ghost, saved into the body on the same quiet period with the frontmatter untouched;
##   an edit made to the file elsewhere meanwhile is a conflict the author resolves.
##   Never by an unattended process: asserted by taking the test's own seam away and watching the same dial move reach
##   nothing.
##   The file's fields are held until the file changes ([method DocSource.field]): written elsewhere twice in a second,
##   each is seen; the control, a write its time does not show is not seen until the file is compared again.
##   Nothing of a panel is written before the document's own settings were taken in: a source asked for its words while
##   its note is still opening (its cards at their defaults) leaves the file byte for byte and takes the document's; the
##   control, the same read once they are taken writes the dial moved since.
## Needs a real boot: the panel's sliders are Director-backed and [Settings] is an autoload.
##   tests/run_boot_probe.sh tests/note/doc_sync_check.gd 120

const DIR := "user://doc_sync_check"
## A section of the settings file that belongs to nobody, so the probe cannot disturb the author's remembered
## document (and cannot pick up whatever document is really open).
const SECTION := "doc_sync_probe"

const HEAD := """---
title: 'Chapter One'
# an authoring note
ghost:
  voice:
    turn: 2.5
    tab: Narrator
    voices:
      Narrator:
        voice: en_US-libritts-high
        speaker: 4
        pace: 0.8
      Emily White:
        voice: en_GB-alan-medium
        speaker: 0
        pace: 1.3
---
"""
const BODY_A := "\n# Chapter One\n\nThe rain had not stopped.\n\n<!-- speaker: Emily White -->\n\nNor had I.\n"
const BODY_B := "\n# Chapter One\n\nThe rain had stopped, and the door stood open.\n\n<!-- speaker: Emily White -->\n\nNor had I.\n"

var _fails: Array = []
var _note_seen := ""
var _ed: ReadingPanel
var _doc: DocSource
var _path := ""


func _ready() -> void:
	AgentsHere.register()
	DirAccess.make_dir_recursive_absolute(DIR)
	_path = DIR + "/chapter.md"
	_write(HEAD + BODY_A)

	# Built by hand rather than added to the tree: _ready would start the voice host.
	_ed = ReadingPanel.new()
	_ed._build_panel()
	# The panel must be in the tree: Range only emits value_changed for an owner inside one.
	_ed.remove_child(_ed._panel)
	add_child(_ed._panel)
	_ed.remove_child(_ed._cast._repace_timer)
	add_child(_ed._cast._repace_timer)
	_ed.remove_child(_ed._cast._cast_timer)
	add_child(_ed._cast._cast_timer)
	# Re-point the source at a section of its own, before it is bound to the box: setup() has already read the author's
	# real remembered document and this test must not open it.
	_doc = _ed._doc
	_doc._section = SECTION
	_doc._path = ""
	_doc._sync = false
	_doc._refresh_row()
	_doc.bind_text(_ed._text)
	_check_cards_starter()

	_check_input_mode()
	await _check_opening_a_document()
	_check_speak_rereads_the_disk()
	_check_clear()
	_check_saving_the_voice()
	await _check_autosave()
	await _check_autosave_waits_for_quiet()
	_check_speak_takes_the_voice()
	await _check_outside_edit_survives()
	await _check_outside_removal_stays()
	await _check_a_block_reshaped_on_open()
	_check_the_look_travels()
	await _check_a_letters_look_travels()
	_check_the_picture_travels()
	_check_one_block_per_component()
	await _check_the_voice_is_the_documents()
	await _check_editing_in_ghost()
	_check_fields()
	await _check_save_to()
	await _check_unattended_processes_never_autosave()
	_check_nothing_written_before_the_document_is_read()

	_ed._cast._cast_timer.stop()
	_ed._cast._cast_timer.queue_free()
	_ed.free()
	Files.remove_tree(DIR)
	if _fails.is_empty():
		print("doc_sync_check: ALL OK")
		get_tree().quit()
		return
	for f: Variant in _fails:
		print("doc_sync_check: FAIL - ", f)
	print("doc_sync_check: %d FAILED" % _fails.size())
	get_tree().quit(1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


## A fresh table show starts with bundled prose in the actual Edit field. A saved draft, an intentional empty field,
## and a synced document each keep their own text.
func _check_cards_starter() -> void:
	var sample := FileAccess.get_file_as_string("res://data/starters/table.md")
	_ok(sample.contains("# The Penalty Box") and sample.contains("## The host"),
		"the bundled Cards brief is missing or incomplete")
	var cards := ReadingPanel.new()
	cards.workspace = "table"
	cards._build_panel()
	cards.remove_child(cards._cast._cast_timer)
	add_child(cards._cast._cast_timer)
	var source := cards._doc
	var section := "cards_starter_probe_%d" % Time.get_ticks_usec()
	source._section = section
	source._sync = false
	source._path = ""
	source.bind_text(cards._text)
	_ok(not source.is_sync() and cards._text.text == sample,
		"a fresh Cards editor did not open on the bundled, unsynced brief")
	_ok(not Settings.has(section, "text"),
		"opening the bundled brief wrote it over an unsynced draft")
	Settings.write(section, "text", "My own show.\n")
	source.bind_text(cards._text)
	_ok(cards._text.text == "My own show.\n", "a saved draft was overwritten by the bundled brief")
	Settings.write(section, "text", "")
	source.bind_text(cards._text)
	_ok(cards._text.text.is_empty(), "an intentionally empty draft was refilled")
	var path := DIR + "/starter.md"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("# My file\n\nThe cards I chose.\n")
		file.close()
	source._path = path
	source._sync = true
	source.bind_text(cards._text)
	_ok(source.is_sync() and cards._text.text == "# My file\n\nThe cards I chose.\n",
		"a synced brief was replaced by the bundled one")
	Files.remove(path)
	cards._cast._cast_timer.stop()
	cards._cast._cast_timer.queue_free()
	cards.free()


## The control for everything below: synced to nothing, the panel is exactly what it was, and the file on disk is
## nothing to it.
func _check_input_mode() -> void:
	_ed._text.text = "A pasted draft."
	_ok(not _doc.is_sync(), "the panel started synced with no document open")
	_ok(_doc.pull() == "A pasted draft.", "an unsynced script did not read the box")
	_ok(_doc.draft() == "A pasted draft.", "an unsynced script is not persisted")
	_ok(_ed._text.editable, "the box was read-only")


func _check_opening_a_document() -> void:
	_doc._on_picked(_path)
	_ok(_doc.is_sync(), "picking a document did not switch the source to sync")
	_ok(_doc.doc_path() == _path, "the source is not pointing at the document")
	_ok(_ed._text.editable, "the document is read-only in ghost's editor")

	# The frontmatter is not the chapter. Two-sided: the raw file contains it, and what the panel will speak does not.
	var raw := FileAccess.get_file_as_string(_path)
	_ok(raw.contains("title:") and raw.contains("ghost:"),
		"the control is wrong - the fixture has no frontmatter in it")
	var body := _doc.pull()
	_ok(not body.contains("title:") and not body.contains("ghost:") and not body.contains("---"),
		"the frontmatter reached the text to be spoken: %s" % body.substr(0, 80))
	_ok(body == BODY_A, "the body read back wrong: %s" % body)
	_ok(_ed._text.text == BODY_A, "the box is not showing the document's body")

	# The voice came with it: two readers, each with its own settings.
	_ok(_ed._cast._slots.size() == 2,
		"the document's cast of 2 arrived as %d tab(s)" % _ed._cast._slots.size())
	_ok(is_equal_approx(_ed._cast.turn_scale(), 2.5),
		"the document's Turn did not reach the panel (%f)" % _ed._cast.turn_scale())
	_ok(String(_ed._cast.slot_cfg(0).get("voice", "")) == "en_US-libritts-high"
			and int(_ed._cast.slot_cfg(0).get("speaker", -1)) == 4
			and is_equal_approx(float(_ed._cast.slot_cfg(0).get("pace", 0.0)), 0.8),
		"the narrator did not come back as the document wrote it: %s" % str(_ed._cast.slot_cfg(0)))
	_ok(_ed._cast._names == PackedStringArray(["Narrator", "Emily White"]),
		"the tabs are not the script's speakers by name: %s" % [_ed._cast._names])
	_ok(String(_ed._cast.slot_cfg(1).get("voice", "")) == "en_GB-alan-medium"
			and is_equal_approx(float(_ed._cast.slot_cfg(1).get("pace", 0.0)), 1.3),
		"Emily White did not come back as the document wrote her: %s" % str(_ed._cast.slot_cfg(1)))
	# A key the document did NOT mention takes its default rather than arriving missing.
	_ok(_ed._cast.slot_cfg(0).has("presence") and _ed._cast.slot_cfg(0).has("ambience"),
		"a voice written by an older build arrived with keys missing")
	# Opening a document is not an edit to it: the autosave's snapshot is seeded by the import, so a file just opened
	# is not written back a second later.
	_doc.allow_autosave_for_test()
	var opened := FileAccess.get_file_as_string(_path)
	await _wait(int(DocSource.AUTOSAVE_MS) + 700)
	_ok(FileAccess.get_file_as_string(_path) == opened,
		"simply opening a document caused ghost to write it back")
	_doc._autosave_for_test = false


## The real-time claim: the author keeps writing off-screen and the next Play is the file as it is now.
func _check_speak_rereads_the_disk() -> void:
	_write(HEAD + BODY_B)
	var body := _doc.pull()
	_ok(body == BODY_B, "a second Play did not re-read the file (got %s)"
		% body.strip_edges().substr(0, 60))
	_ok(_ed._text.text == BODY_B, "the box did not follow the document's new text")

	# ...and the control: once cleared, the file on disk is nothing to the panel, however much it changes.
	_doc.clear()
	_ed._text.insert_text_at_caret("A typed script.")
	_write(HEAD + BODY_A)
	_ok(_doc.pull() == "A typed script.",
		"a cleared script read the document anyway: %s" % _doc.pull().substr(0, 60))
	_doc._on_picked(_path)
	_ok(_doc.pull() == BODY_A, "opening the document again did not return to it")


## Clear detaches, it does not delete. Synced, the file is left byte-identical, its path is forgotten and the editor is
## empty; synced to nothing, the text goes as an edit and one undo brings it back.
func _check_clear() -> void:
	_ok(_doc.is_sync(), "the test lost the document before checking Clear")
	_ok(_doc.draft().is_empty(), "a synced script is being copied into Settings")
	var before := FileAccess.get_file_as_string(_path)
	_doc.clear()
	_ok(not _doc.is_sync() and _ed._text.text.is_empty(), "Clear did not leave an empty, unsynced script")
	_ok(_doc._path.is_empty(), "Clear kept the file reference")
	_ok(FileAccess.get_file_as_string(_path) == before, "Clear touched the synced file")
	_ed._text.insert_text_at_caret("Kept nowhere.")
	_doc.clear()
	_ok(_ed._text.text.is_empty(), "Clear left an unsynced script's text")
	_ed._text.undo()
	_ok(_ed._text.text == "Kept nowhere.", "an unsynced script could not be brought back with undo")
	_doc._on_picked(_path)
	_ok(_doc.is_sync() and _ed._text.text == BODY_A, "the document did not open again after Clear")


## And back out again: the dial moved here is the one the document must carry next time.
func _check_saving_the_voice() -> void:
	var before := FileAccess.get_file_as_string(_path)
	_ed._cast._cast_form.edit("turn", 4.0)
	_ed._cast._slot_write("pace", 1.45)
	_ok(_doc.save(), "saving the voice into the document failed")

	var after := FileAccess.get_file_as_string(_path)
	_ok(after != before, "saving the voice changed nothing in the file")
	# The document is the author's: the body and their own keys are untouched.
	_ok(after.contains("title: 'Chapter One'"), "saving the voice rewrote the author's title")
	_ok(after.contains("# an authoring note"), "saving the voice deleted the author's comment")
	_ok(after.ends_with(BODY_A), "saving the voice changed the chapter")

	# Read it back the way a fresh session would: through the panel, from the file.
	_ed._cast._cast_form.edit("turn", 1.0)
	_ed._cast._slots = [ReadingPanel.SLOT_DEFAULTS.duplicate()]
	_ed._cast._names = PackedStringArray(["Narrator"])
	_ed._cast._stash = {}
	_ed._cast.slot = 0
	_ed._cast._rebuild_tabs()
	_doc.reload()
	_ok(_ed._cast._slots.size() == 2, "the saved cast came back as %d tab(s)" % _ed._cast._slots.size())
	_ok(is_equal_approx(_ed._cast.turn_scale(), 4.0),
		"the saved Turn came back as %f" % _ed._cast.turn_scale())
	_ok(is_equal_approx(float(_ed._cast.slot_cfg(0).get("pace", 0.0)), 1.45),
		"the dial moved before saving did not survive the document: %s" % str(_ed._cast.slot_cfg(0)))


## A dial moved is a dial written, with nothing pressed.
func _check_autosave() -> void:
	# A probe is read-only so tests cannot edit the author's things; this test is the exception, only for the autosave,
	# and only against a fixture of its own.
	_doc.allow_autosave_for_test()
	_doc.reload()
	await _wait(400)
	var before := FileAccess.get_file_as_string(_path)

	_ed._cast._cast_form.edit("turn", 3.75)
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	var after := FileAccess.get_file_as_string(_path)
	_ok(after != before, "moving a dial never reached the document - autosave did nothing")
	_ok(after.contains("turn: 3.75"),
		"the document does not carry the dial that was moved")
	# ...and the document is still the author's.
	_ok(after.contains("title: 'Chapter One'") and after.contains("# an authoring note"),
		"an automatic save damaged the author's own frontmatter")
	_ok(after.ends_with(BODY_A), "an automatic save changed the chapter")

	# Nothing further is written while nothing changes (else the file is rewritten four times a second).
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	_ok(FileAccess.get_file_as_string(_path) == after,
		"the document kept being rewritten with nothing changing")


## ...but not while it is still being adjusted: a quiet period, not a debounce from the first change, so a session of
## nudging lands as one write at the end.
##
## The adjustments are spaced: a value changed every frame never shows the same snapshot to two consecutive polls, so
## the poll's own "has it changed" test blocks the write and the quiet period is never exercised. The gap is longer
## than [constant DocSource.POLL_MS] (the snapshot sits still between polls) and shorter than [constant
## DocSource.AUTOSAVE_MS] (so it never elapses): nudge, listen, nudge again.
func _check_autosave_waits_for_quiet() -> void:
	var before := FileAccess.get_file_as_string(_path)
	var gap: int = int(DocSource.POLL_MS) + 150
	var bursts: int = 5
	for i in bursts:
		_ed._cast._cast_form.edit("turn", 1.0 + 0.3 * float(i))
		await _wait(gap)
	_ok(FileAccess.get_file_as_string(_path) == before,
		"the document was written during %d adjustments %d ms apart - there is no quiet "
		% [bursts, gap] + "period, only a poll")
	# ...and it lands once the nudging stops, on the last value rather than an interim one.
	_ed._cast._cast_form.edit("turn", 2.25)
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	var settled := FileAccess.get_file_as_string(_path)
	_ok(settled != before, "the adjustments never landed once they stopped")
	_ok(settled.contains("turn: 2.25"),
		"the document carries an interim value rather than where the adjusting ended")


## Every speak reads the voice too, not only the words. Two-sided: an edit made to the frontmatter outside ghost must
## arrive, and a dial moved a moment before Play (inside the quiet period) must survive it - the flush writes it
## first.
func _check_speak_takes_the_voice() -> void:
	_doc.allow_autosave_for_test()
	_write(HEAD.replace("pace: 0.8", "pace: 0.65") + BODY_A)
	_doc.pull()
	_ok(is_equal_approx(float(_ed._cast.slot_cfg(0).get("pace", 0.0)), 0.65),
		"a Play did not take the voice edited in the file: %s" % str(_ed._cast.slot_cfg(0)))
	_ed._cast._select_tab(0)
	_ed._cast._slot_write("pace", 1.2)
	_doc.pull()
	_ok(is_equal_approx(float(_ed._cast.slot_cfg(0).get("pace", 0.0)), 1.2),
		"a Play put the file's older pace over the dial just moved: %s" % str(_ed._cast.slot_cfg(0)))
	_ok(FileAccess.get_file_as_string(_path).contains("pace: 1.2"),
		"the dial moved before Play was not written to the document first")
	_doc._autosave_for_test = false


## An edit made outside ghost survives the next autosave. The panel writes its whole block whenever anything in it
## changes, so a voice dial the author reverted in their own editor must not come back when an unrelated control
## moves. Both edits must land: the file's dial and the panel's own change.
func _check_outside_edit_survives() -> void:
	_doc.allow_autosave_for_test()
	_doc.pull()                      # ghost and the file agree
	var raw := FileAccess.get_file_as_string(_path)
	var re := RegEx.create_from_string("pace: [0-9.]+")
	var m := re.search(raw)
	_ok(m != null, "the fixture carries no pace to edit")
	if m == null:
		return
	_write(raw.substr(0, m.get_start()) + "pace: 0.7" + raw.substr(m.get_end()))
	_ed._cast._cast_form.edit("turn", 1.9)            # something else, moved in the panel
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	var after := FileAccess.get_file_as_string(_path)
	_ok(after.contains("pace: 0.7"), "the autosave put the panel's old pace back over an edit made in the file")
	_ok(after.contains("turn: 1.9"), "the panel's own change was lost in reconciling with the file")
	_ok(is_equal_approx(float(_ed._cast.slot_cfg(0).get("pace", 0.0)), 0.7),
		"the panel does not show the file's edit after reconciling: %s" % str(_ed._cast.slot_cfg(0)))
	_doc._autosave_for_test = false


## A block a card reshapes as it takes it (the Look's old shape, its filters spread on the block) is no outside edit: the next
## autosave writes the panel's shape without saying the file was edited, and a value from the old block turned off in the panel
## stays off. The control is the two checks above: an edit made in the file since ghost read it is still kept.
func _check_a_block_reshaped_on_open() -> void:
	_doc.allow_autosave_for_test()
	var data: Dictionary = FrontMatter.read_block(FileAccess.get_file_as_string(_path)).data
	data["look"] = {"filters": {"slip": 0.0, "noir": 0.35, "vignette": 0.45}, "subtitles": "karaoke", "tonemap": "agx",
		"tonemap_adjust": {"agx": {"exposure": 0.25}}}
	_ok(FrontMatter.write_block(_path, data).is_empty(), "the old-shape look could not be written")
	_doc.pull()
	_note_seen = ""
	var hear := func(msg: String) -> void: _note_seen += msg
	_doc.noted.connect(hear)
	_ed.things.set_value(Things.NOTE, "look", "noir", null)
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	_doc.noted.disconnect(hear)
	var look: Dictionary = (FrontMatter.read_block(FileAccess.get_file_as_string(_path)).data as Dictionary).get("look", {})
	_ok(not look.has("filters") and not look.has("tonemap_adjust") and not look.has("noir")
		and is_equal_approx(float(look.get("vignette", 0.0)), 0.45)
			and is_equal_approx(float(look.get("agx_exposure", 0.0)), 0.25),
		"the reshaped look was not written in its new shape, or a value turned off came back: %s" % [look])
	_ok(not _note_seen.contains("edited outside"), "a block reshaped on open was taken for an outside edit (%s)" % _note_seen)
	_doc._autosave_for_test = false


## A voice taken out of the file by hand (a rename: one name gone, another come) stays out at the next autosave, the panel having
## not touched it: the file had it, so its going is an edit. Controls, on the merge itself: a key the file never had (a default
## the panel fills in) is kept, and so is every key where nothing says what the file had.
func _check_outside_removal_stays() -> void:
	_doc.allow_autosave_for_test()
	var raw := FileAccess.get_file_as_string(_path)
	# ...listed last, so the reader (the first listed) stays who it is
	var end := _deeper_end(raw, raw.find("    voices:\n") + "    voices:\n".length(), 4)
	_write(raw.substr(0, end) + "      Old Name:\n        voice: en_US-libritts-high\n        speaker: 9\n"
		+ raw.substr(end))
	_doc.pull()                      # ghost reads it: three voices, one of them no cue uses
	_ok(_ed._cast.cast_dict().has("Old Name"), "the fixture's extra voice was not read in")
	var now := FileAccess.get_file_as_string(_path)
	_write(now.replace("      Old Name:\n", "      New Name:\n"))
	# ...and a dial of a voice on screen moved in the panel: a change inside the voices, the case that looks at each of them
	_ed._cast._slot_write("pause", float(_ed._cast.slot_cfg(_ed._cast.slot)["pause"]) + 0.15)
	_ed._cast._cast_form.edit("turn", 2.2)
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	var after := FileAccess.get_file_as_string(_path)
	_ok(after.contains("New Name:") and not after.contains("Old Name:"),
		"a voice renamed in the file came back under its old name too")
	_ok(after.contains("turn: 2.2"), "the panel's own change was lost in reconciling with the file")
	# ...and the file as it was, so what follows reads the cast it always did
	var i := after.find("      New Name:\n")
	_write(after.substr(0, i) + after.substr(_deeper_end(after, i + "      New Name:\n".length(), 6)))
	_doc.pull()
	# the merge, where the panel changed another voice (only then does it look inside the voices)
	var base := {"voices": {"A": {"pace": 1.0}, "B": {"pace": 1.0}}}
	var mine := {"voices": {"A": {"pace": 1.0}, "B": {"pace": 1.2}}}
	var gone: Variant = DocSource.merge3(base, mine, {"voices": {"B": {"pace": 1.0}}}, base)
	_ok(not ((gone as Dictionary)["voices"] as Dictionary).has("A") and is_equal_approx(float(gone["voices"]["B"]["pace"]), 1.2),
		"a voice the file had and lost was put back, or the panel's change to another lost: %s" % str(gone))
	var kept: Variant = DocSource.merge3(base, mine, {"voices": {"B": {"pace": 1.0}}}, {"voices": {"B": {"pace": 1.0}}})
	_ok(((kept as Dictionary)["voices"] as Dictionary).has("A"), "control: a key the file never had was dropped")
	var unknown: Variant = DocSource.merge3(base, mine, {"voices": {"B": {"pace": 1.0}}})
	_ok(((unknown as Dictionary)["voices"] as Dictionary).has("A"),
		"control: with nothing saying what the file had, a key was dropped")
	_doc._autosave_for_test = false


## Where the lines of [param raw] from [param at] (a line's start) indented deeper than [param indent] spaces end: the start of
## the first line after them indented no deeper (the next key of the block round them, or the frontmatter's close).
func _deeper_end(raw: String, at: int, indent: int) -> int:
	var i := at
	while i < raw.length():
		var nl := raw.find("\n", i)
		var line := raw.substr(i, (nl if nl >= 0 else raw.length()) - i)
		if not line.strip_edges().is_empty() and line.length() - line.lstrip(" ").length() <= indent:
			return i
		if nl < 0:
			break
		i = nl + 1
	return raw.length()


## The picture travels with the document: the Format card's format, Look filters and the Director's dials. Set here, saved,
## changed, and read back by the next Play. Only what the format uses is kept (control: a notebook cuts no scenes, so
## no scene hold is written). The camera is the Camera card's, which stands with the Format: its severity and follow are kept
## in its own block and come back through it, never in the Format's.
func _check_the_picture_travels() -> void:
	var was := {"format": Director.format, "filters": Director.filters.duplicate(),
		"pacing": Director.pacing, "camera": Director.camera, "hand": Director.hand}
	Director.set_format("notebook")
	Director.set_hand("patrick")
	_ed.things.set_value(Things.NOTE, "look", "static", 0.3)
	_ed.things.set_value(Things.NOTE, "look", "vignette", null)
	_ed.things.set_value(Things.NOTE, "camera", "severity", 1.4)
	Director.set_pacing(1.6)
	_ok(_doc.save(), "saving the picture into the document failed")
	var raw := FileAccess.get_file_as_string(_path)
	_ok(raw.contains("format:") and raw.contains("use: notebook"), "the format was not written into the frontmatter")
	_ok(not raw.contains("scene_hold"), "a notebook's block keeps a scene hold it does not use")
	var blocks: Dictionary = FrontMatter.read_block(raw).data
	var fmt: Dictionary = blocks.get("format", {}) if blocks.get("format") is Dictionary else {}
	var cam_saved: Dictionary = blocks.get("camera", {}) if blocks.get("camera") is Dictionary else {}
	_ok(not fmt.has("camera") and not fmt.has("follow") and is_equal_approx(float(cam_saved.get("severity", 0.0)), 1.4),
		"the camera is kept in the Camera card's own block, which stands with the Format, never in the Format's (%s)"
			% str(blocks.keys()))
	_ed.things.set_value(Things.NOTE, "camera", "long", 3.0)
	var cam_block: Dictionary = (_ed._block_cards["camera"] as FacetCard).capture()
	_ed.things.set_value(Things.NOTE, "camera", "long", null)
	Director.set_format("full")
	_ed.things.set_value(Things.NOTE, "look", "static", null)
	Director.set_camera(1.0)
	Director.set_pacing(1.0)
	Director.set_hand("kalam")
	var cam := NoteCards.make("camera", {"things": Things.new()}) as FacetCard
	cam.apply(cam_block)
	_ok(is_equal_approx(Director.camera, 1.4) and is_equal_approx(float(Director.camera_follow.get("long", 0.0)), 3.0),
		"the camera did not come back from the Camera card's block (%s)" % str(cam_block))
	cam.free()
	Director.set_camera_follow({})
	_doc.allow_autosave_for_test()
	_doc._saved = _doc._snapshot()
	_doc._autosave_for_test = false
	_doc.pull()
	_ok(Director.format == "notebook", "the format did not come back from the document (%s)" % Director.format)
	_ok(is_equal_approx(Director.filter_amount("static"), 0.3), "the Look did not come back from the document")
	_ok(Director.hand == "patrick", "the handwriting did not come back from the document (%s)" % Director.hand)
	var pic: FormatCard = _ed._block_cards.get("format")
	var hand_pick: OptionButton = (pic._forms["handwriting"] as SchemaForm).find_children("*", "OptionButton", true, false)[0]
	_ok(hand_pick.get_item_text(hand_pick.selected) == "Patrick",
		"the panel does not show the document's handwriting")
	var look := (_ed._block_cards["look"] as FacetList).form_of(FacetList.SHARED, "static")
	var dial: HSlider = (look._row_of["static"] as Node).find_children("*", "HSlider", true, false)[0]
	var box: SpinBox = (look._row_of["static"] as Node).find_children("*", "SpinBox", true, false)[0]
	_ok(is_equal_approx(dial.value, 0.3), "the dial does not show the document's filter amount (%.2f)" % dial.value)
	_ok(is_equal_approx(box.value, 0.3), "the number beside the dial says %.2f, not the document's 0.30" % box.value)
	# put the Director back as it was
	_ed.things.set_value(Things.NOTE, "look", "static", null)
	Director.set_format(String(was["format"]))
	for k: Variant in Filters.REGISTRY:
		Director.set_filter(k, float((was["filters"] as Dictionary).get(k, 0.0)))
	Director.set_pacing(float(was["pacing"]))
	_ed.things.set_value(Things.NOTE, "camera", "severity", null)
	Director.set_camera(float(was["camera"]))
	Director.set_hand(String(was["hand"]))


## One block per component: under `ghost:` the voice, the format, the pictures' look, the Look
## and the bookends are siblings, none inside another, and a block this panel has no card for is carried through a
## save untouched.
func _check_one_block_per_component() -> void:
	var raw := FileAccess.get_file_as_string(_path)
	var m := RegEx.create_from_string("(?m)^ghost:\\n").search(raw)
	_ok(m != null, "the fixture has no ghost block to add a stranger to")
	if m == null:
		return
	# a block nobody here owns, as another mode (or a later build) would leave it
	_write(raw.substr(0, m.get_end()) + "  synthesis:\n    lineage: [7, 9]\n" + raw.substr(m.get_end()))
	# a filter on and one hold moved, the other hold at its default
	_ed.things.set_value(Things.NOTE, "look", "noir", 0.4)
	_ed.things.set_value(Things.NOTE, "bookends", "intro", 9.0)
	_ed.things.set_value(Things.NOTE, "bookends", "outro", null)
	_doc.allow_autosave_for_test()
	_doc._saved = _doc._snapshot()
	_doc._autosave_for_test = false
	_ok(_doc.save(), "saving every block failed")
	var data: Dictionary = FrontMatter.read_block(FileAccess.get_file_as_string(_path)).data
	var keys := data.keys()
	_ok(keys.has("voice") and keys.has("format") and keys.has("illustrations") and keys.has("look")
		and keys.has("bookends"), "the blocks are not all siblings under ghost: %s" % str(keys))
	_ok(not keys.has("generative"), "the old one-block-per-panel key is still written: %s" % str(keys))
	var pic: Dictionary = data.get("format", {})
	_ok(not pic.has("filters") and not pic.has("intro") and not pic.has("outro"),
		"the format block still holds the Look or the bookends: %s" % str(pic.keys()))
	var look: Dictionary = data.get("look", {}) if data.get("look") is Dictionary else {}
	_ok(is_equal_approx(float(look.get("noir", 0.0)), 0.4) and not look.has("filters"),
		"the Look is not its values, each filter flat: %s" % str(look))
	var ends: Dictionary = data.get("bookends", {}) if data.get("bookends") is Dictionary else {}
	_ok(is_equal_approx(float(ends.get("intro", 0.0)), 9.0) and not ends.has("outro"),
		"the bookends block is not the hold moved alone (the one at its default unwritten): %s" % str(ends))
	var voice: Dictionary = data.get("voice", {})
	_ok(voice.get("voices") is Dictionary and voice.has("turn") and not voice.has("format"),
		"the voice block is not the cast alone: %s" % str(voice.keys()))
	_ok(str(data.get("synthesis", {})) == str({"lineage": [7, 9]}),
		"a block this panel does not own was not carried through: %s" % str(data.get("synthesis")))
	_ed.things.set_value(Things.NOTE, "look", "noir", null)
	_ed.things.set_value(Things.NOTE, "bookends", "intro", null)


## The voice is the document's, whichever panel speaks it: the cards_panel panel opens this chapter and its cast is
## the cast written here. And what it then writes leaves the format alone.
func _check_the_voice_is_the_documents() -> void:
	var cards_panel := ReadingPanel.new()
	cards_panel.workspace = "table"
	cards_panel._build_panel()
	cards_panel.remove_child(cards_panel._panel)     # in the tree, as the panel above is: sliders emit only there
	add_child(cards_panel._panel)
	cards_panel._doc._section = SECTION + "_cards"
	cards_panel._doc._sync = false
	cards_panel._doc._fields = {}
	cards_panel._doc._on_picked(_path)
	await get_tree().process_frame
	# by the cast, not the tabs: the panel's tabs follow its episode's script, and the cast keeps every voice the
	# document names whether a script cues it or not
	var cast: Dictionary = cards_panel._cast.cast_dict()
	var mine: Dictionary = _ed._cast.cast_dict()
	_ok(cast.size() == mine.size() and cast.has("Emily White") and cast.has(Manuscript.NARRATOR),
		"the cards_panel panel does not hold the chapter's cast: %s against %s" % [cast.keys(), mine.keys()])
	for who: Variant in mine:
		_ok(cast.has(who) and is_equal_approx(float((cast[who] as Dictionary).get("pace", 0.0)),
			float((mine[who] as Dictionary).get("pace", -1.0))),
			"the cards_panel panel's %s is not the chapter's: %s" % [who, str(cast.get(who))])
	var before: Dictionary = FrontMatter.read_block(FileAccess.get_file_as_string(_path)).data
	_ok(cards_panel._doc.save(), "the cards_panel panel could not save into the chapter")
	var after: Dictionary = FrontMatter.read_block(FileAccess.get_file_as_string(_path)).data
	_ok(str(after.get("format")) == str(before.get("format"))
		and str(after.get("illustrations")) == str(before.get("illustrations")),
		"the cards_panel panel's save touched blocks it has no card for")
	_ok(after.get("table") is Dictionary and not (after["table"] as Dictionary).has("voices"),
		"the show's own block is not the knobs alone: %s" % str(after.get("table")))
	cards_panel._panel.queue_free()
	cards_panel.free()
	# and this panel back on the chapter as the file now has it
	_doc.allow_autosave_for_test()
	_doc.reload()
	_doc._autosave_for_test = false


## The pictures' look travels with the document: style and reference images, into the frontmatter and back at
## the next Play. The style is the awkward case on purpose: a colon, quotes and a line break, which YAML would take
## apart if written carelessly.
func _check_the_look_travels() -> void:
	Illustrations.use_for_test({}, false)
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.2, 0.2))
	var ref := DIR + "/ref.png"
	img.save_png(ref)
	var style := "Ink and wash: muted, \"quiet\".\nNo text anywhere."
	Illustrations.set_style(style)
	Illustrations.set_style("Ballpoint: schematic, \"plain\".", "sketch")
	Illustrations.add_references([ProjectSettings.globalize_path(ref)])
	_ok(_doc.save(), "saving the look into the document failed")
	var raw := FileAccess.get_file_as_string(_path)
	_ok(raw.contains("illustrations:") and raw.contains("Ink and wash"),
		"the look was not written into the frontmatter")
	_ok(raw.ends_with(BODY_A), "writing the look changed the chapter")
	# Change everything in the library, then Play: the document's look must come back.
	Illustrations.set_style("something else")
	Illustrations.set_style("something else", "sketch")
	Illustrations.set_look({"references": []})
	_ok(Illustrations.references().is_empty(), "the control is wrong - the references did not clear")
	_doc.allow_autosave_for_test()
	_doc._saved = _doc._snapshot()      # no flush: the file must win this time
	_doc._autosave_for_test = false
	_doc.pull()
	_ok(Illustrations.style() == style, "the style came back as %s" % JSON.stringify(Illustrations.style()))
	_ok(Illustrations.style("sketch") == "Ballpoint: schematic, \"plain\".",
		"the sketch style came back as %s" % JSON.stringify(Illustrations.style("sketch")))
	_ok(Illustrations.references().size() == 1, "the reference images did not come back from the document")
	_ok(String((_ed._block_cards.get("illustrations") as PicturesCard).list()._style.text) == style,
		"the panel's style box does not show the document's style")
	Files.remove(ref)


## A letter's pictures' look is its note's too, and so is who paints them: the style written into the letter's frontmatter
## and the Painter chosen on its Agents card into its `agents:` block, and an edit made outside (an agent's) is the library's,
## the note's Painter and both cards' at the next Play.
func _check_a_letters_look_travels() -> void:
	var path := DIR + "/letter.md"
	var fh := FileAccess.open(path, FileAccess.WRITE)
	fh.store_string("---\ntitle: A Letter\nghost:\n  voice: {}\n  format:\n    use: letter\n---\n\nDear Friend,\n\nYours,\n")
	fh.close()
	Illustrations.use_for_test({}, false)
	var letter := ReadingPanel.new()
	letter.note_path = path
	letter._build_panel()
	letter.remove_child(letter._panel)
	add_child(letter._panel)
	letter._doc._section = SECTION + "_letter"
	letter._doc._sync = false
	letter._doc._fields = {}
	letter._doc._on_picked(path)
	await get_tree().process_frame
	_ok(letter._block_cards.get("illustrations") is PicturesCard and letter._doc_blocks().has("illustrations"),
		"a Letter's panel does not keep its pictures' look: %s" % str(letter._doc_blocks()))
	var agents := letter._block_cards.get("agents") as AgentsCard
	_ok(agents != null and agents.in_use().has("painter"), "a Letter's panel has no Agents card with its Painter")
	if agents == null:
		letter._panel.queue_free()
		letter.free()
		return
	Illustrations.set_style("Pen and wash: \"loose\".")
	agents.row("painter").set_choice("codex", "gpt-image-1", "high")
	agents._chosen("painter")
	_ok(letter._doc.save(), "saving a letter's look into its note failed")
	var data: Dictionary = FrontMatter.read_block(FileAccess.get_file_as_string(path)).data
	var look: Dictionary = data.get("illustrations", {}) if data.get("illustrations") is Dictionary else {}
	var who: Dictionary = data.get("agents", {}) if data.get("agents") is Dictionary else {}
	var painter: Dictionary = who.get("painter", {}) if who.get("painter") is Dictionary else {}
	_ok(str((look.get("style", {}) as Dictionary).get("image", "")) == "Pen and wash: \"loose\"."
		and str(painter.get("model", "")) == "gpt-image-1" and str(painter.get("effort", "")) == "high",
		"the letter's look and Painter were not written into its note: %s" % str(data.keys()))
	_ok(String((data.get("format", {}) as Dictionary).get("use", "")) == "letter",
		"keeping a letter's look changed what it is shown in: %s" % str(data.get("format")))
	# An agent edits the note: the style and the effort, in the file, with the app's look unchanged
	var raw := FileAccess.get_file_as_string(path)
	look["style"] = {"image": "Charcoal on gray paper."}
	painter["effort"] = "low"
	who["painter"] = painter
	data["illustrations"] = look
	data["agents"] = who
	_ok(FrontMatter.write_block(path, data).is_empty(), "the outside edit could not be written")
	_ok(FileAccess.get_file_as_string(path) != raw, "the control is wrong - the outside edit changed nothing")
	letter._doc._saved = letter._doc._snapshot()      # no flush: the file must win
	letter._doc.pull()
	var card: IllustrationPanel = (letter._block_cards["illustrations"] as PicturesCard).list()
	_ok(Illustrations.style() == "Charcoal on gray paper." and Illustrations.painter_effort() == "low"
		and card._style.text == "Charcoal on gray paper." and String(agents.row("painter").choice()["effort"]) == "low",
		"an outside edit of the letter's look did not reach the library and the card: %s, %s"
		% [JSON.stringify(Illustrations.style()), Illustrations.painter_effort()])
	letter._panel.queue_free()
	letter.free()
	NoteAgents.take(null)
	Illustrations.use_for_test({}, false)
	Files.remove(path)


## The document is written in ghost's own editor. Typed text reaches the file's body after the quiet period and not
## during it, the frontmatter is byte-identical, and the three ways a clash can end are each held: refused (the file
## keeps the outside edit, the editor keeps the author's, a Play reads what is on screen), "Take the file's", and
## "Keep mine".
func _check_editing_in_ghost() -> void:
	_doc.allow_autosave_for_test()
	_doc.pull()
	var te: TextEdit = _ed._text
	var head := String(FrontMatter.split(FileAccess.get_file_as_string(_path)).head)
	te.set_caret_line(te.get_line_count() - 1)
	te.set_caret_column(0)
	te.insert_text_at_caret("Written in ghost.\n")
	var typed := te.text
	await _wait(300)
	_ok(not FileAccess.get_file_as_string(_path).contains("Written in ghost."),
		"the body was written while the author was still typing")
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	var raw := FileAccess.get_file_as_string(_path)
	_ok(FrontMatter.lf(String(FrontMatter.split(raw).body)) == typed,
		"the edit made in ghost did not reach the file's body")
	_ok(String(FrontMatter.split(raw).head) == head, "writing the body changed the frontmatter")

	# THE CLASH: the file edited elsewhere, and more typed here, before either was saved.
	_write(raw.replace("Written in ghost.", "Written elsewhere."))
	te.insert_text_at_caret("And more.\n")
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	var after := FileAccess.get_file_as_string(_path)
	_ok(after.contains("Written elsewhere.") and not after.contains("And more."),
		"an edit made in ghost was written over an edit made outside it")
	_ok(_doc._conflict, "the clash was not raised for the author to resolve")
	_ok(_doc.pull() == te.text and te.text.contains("And more."),
		"a Play during a clash threw away the words typed in ghost")
	# ...and Clear may not discard them either.
	_doc.clear()
	_ok(_doc.is_sync() and te.text.contains("And more."),
		"leaving the document dropped edits that could not be saved")
	# Take the file's.
	_ok(_doc.reload() and not _doc._conflict and te.text.contains("Written elsewhere.")
			and not te.text.contains("And more."), "'Take the file's' did not show the file")
	# KEEP MINE.
	te.insert_text_at_caret("Mine.\n")
	_write(FileAccess.get_file_as_string(_path).replace("Written elsewhere.", "Third hand."))
	_doc.pull()
	_ok(_doc._conflict, "the second clash was not raised")
	_ok(_doc._write_body(true), "'Keep mine' failed")
	var kept := FileAccess.get_file_as_string(_path)
	_ok(kept.contains("Mine.") and not kept.contains("Third hand.")
			and String(FrontMatter.split(kept).head) == head and not _doc._conflict,
		"'Keep mine' did not write the editor's text over the file, frontmatter intact")
	_doc._autosave_for_test = false
	_write(HEAD + BODY_A)
	_doc.reload()


## Title, author, book: edited on the card, written into the synced file's own frontmatter by the checked one-key
## surgery - body and every other key untouched - removed when emptied, and what the reading uses (the title is read
## first; the book format's cover).
func _check_fields() -> void:
	var before := FileAccess.get_file_as_string(_path)
	var parts := FrontMatter.split(before)
	_ok(_doc.field("title") == "Chapter One", "the file's title was not read")
	_ok(_doc.set_field("author", "Ann Example"), "setting the author failed")
	var after := FileAccess.get_file_as_string(_path)
	_ok(FrontMatter.field_of(after, "author") == "Ann Example", "the author did not reach the file")
	_ok(String(FrontMatter.split(after).body) == String(parts.body), "setting a field changed the body")
	_ok(FrontMatter.read_block(after).data == FrontMatter.read_block(before).data,
		"setting a field changed ghost's block")
	_ok(_doc.set_field("title", "Chapter Uno") and _ed.book_document()["title"] == "Chapter Uno"
			and _ed.book_document()["author"] == "Ann Example",
		"the reading does not use the fields set on the card")
	_ok(_doc.set_field("author", "") and not FileAccess.get_file_as_string(_path).contains("author:"),
		"emptying a field left the key behind")
	# Back to the original value: everything is the original file but the rewritten title line (its quoting is now the
	# emitter's).
	_doc.set_field("title", "Chapter One")
	var back := FileAccess.get_file_as_string(_path)
	_ok(back == before.replace("title: 'Chapter One'", "title: Chapter One"),
		"the fields did not round-trip back to the original file:\n%s" % back)
	# The file is read for its fields once and held, and read again where it has changed: written elsewhere twice in one
	# second, each is seen (its bytes say so while its time cannot); the control, held past that, a write its time does not
	# show is not seen until it is compared again.
	var put := func(text: String) -> void:
		var f := FileAccess.open(_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	put.call(back.replace("Chapter One", "Chapter Two"))
	var two := _doc.field("title")
	put.call(back.replace("Chapter One", "Chapter Six"))
	var six := _doc.field("title")
	_doc._field_sure = true
	put.call(back.replace("Chapter One", "Chapter Ten"))
	_doc._field_at = [_doc._path, FileAccess.get_modified_time(_doc._path)]
	var held := _doc.field("title")
	_doc._field_sure = false
	var seen := _doc.field("title")
	put.call(back)
	_ok(two == "Chapter Two" and six == "Chapter Six" and held == "Chapter Six" and seen == "Chapter Ten"
			and _doc.field("title") == "Chapter One",
		"the file's fields are not held until the file changes (written twice in a second: %s, %s; held: %s; compared again: %s)"
			% [two, six, held, seen])


## Save… writes the script into a new file with the voice in its frontmatter and stays there: an edit typed afterwards
## lands in that file too, and the mark says each step.
func _check_save_to() -> void:
	_doc.allow_autosave_for_test()
	_doc.clear()
	var mark: SaveMark = _ed._writer.save_mark
	var moves: Array = []
	var on_move := func(from: String, to: String) -> void: moves.append([from, to])
	_doc.moved.connect(on_move)
	await _wait(60)
	_ok(mark.state() == "none" and _doc.save_state() == "none", "a script saved nowhere shows a mark that says saved (%s)"
		% mark.state())
	var te: TextEdit = _ed._text
	te.insert_text_at_caret("A new script.\n")
	# Fields set on an unsaved script travel into the file at Save….
	_doc.set_field("title", "Untitled No More")
	_ok(_doc.field("title") == "Untitled No More", "an unsaved script did not keep its title")
	var target := DIR + "/synced.md"
	var writes := mark.writes
	_ok(_doc.save_to(target), "Save… failed")
	var raw := FileAccess.get_file_as_string(target)
	_ok(_doc.is_sync() and _doc.doc_path() == target, "Save… did not stay with the new file")
	_ok(FrontMatter.lf(String(FrontMatter.split(raw).body)).strip_edges() == "A new script.",
		"the script did not land in the new file: %s" % raw)
	_ok((FrontMatter.read_block(raw).data as Dictionary).has("voice"), "the voice did not go into its frontmatter")
	_ok(FrontMatter.field_of(raw, "title") == "Untitled No More" and _doc._fields.is_empty(),
		"the unsaved title did not move into the file")
	_ok(moves == [["", target]], "Save… did not say where the script went: %s" % str(moves))
	_ok(mark.writes == writes + 1 and mark.flashing(), "the mark did not tick for the save (%d writes)" % (mark.writes - writes))
	_ok(_doc.save_tip().contains(ProjectSettings.globalize_path(target)) or _doc.save_tip().contains(target),
		"the mark's tooltip does not name the file: %s" % _doc.save_tip())
	te.set_caret_line(te.get_line_count() - 1)
	te.insert_text_at_caret("And a second line.\n")
	writes = mark.writes
	await _wait(int(DocSource.POLL_MS) + 250)
	_ok(mark.state() == "pending" and mark.writes == writes,
		"an edit waiting for its quiet period does not turn the mark (%s)" % mark.state())
	_ok(not FileAccess.get_file_as_string(target).contains("And a second line."),
		"the control is wrong - the edit was in the file before the mark could say it was waiting")
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	_ok(FileAccess.get_file_as_string(target).contains("And a second line."),
		"an edit after Save… did not reach the file - it was a one-time copy")
	_ok(mark.state() == "saved" and mark.writes > writes,
		"the mark did not tick once the edit was in the file (%s, %d writes)" % [mark.state(), mark.writes - writes])
	# Into the file it is in already: brought up to date, and nothing moved
	_ok(_doc.save_to(target) and moves.size() == 1, "saving into its own file moved the script: %s" % str(moves))
	# Into another file: the one it left is named, and left byte for byte
	var before := FileAccess.get_file_as_string(target)
	var other := DIR + "/elsewhere.md"
	_ok(_doc.save_to(other) and moves.size() == 2 and moves[1] == [target, other],
		"a saved script saved elsewhere did not name both files: %s" % str(moves))
	_ok(FileAccess.get_file_as_string(target) == before, "the file a script was saved out of was changed")
	_ok(FrontMatter.field_of(FileAccess.get_file_as_string(other), "title") == "Untitled No More",
		"the new file did not take the old one's frontmatter")
	_doc.moved.disconnect(on_move)
	_doc._autosave_for_test = false
	_doc._on_picked(_path)
	Files.remove(target)
	Files.remove(other)


## An unattended process must not edit a manuscript. The control for everything above: with the test's seam taken away
## this probe is read-only as a render is, and the same dial move must reach nothing.
func _check_unattended_processes_never_autosave() -> void:
	_doc._autosave_for_test = false
	_ok(Settings.is_read_only(),
		"the control is wrong - this probe is not read-only, so it says nothing about a render")
	var before := FileAccess.get_file_as_string(_path)
	_ed._cast._cast_form.edit("turn", 5.5)
	_ed._text.insert_text_at_caret("Typed by nobody.")
	var mark: SaveMark = _ed._writer.save_mark
	var writes := mark.writes
	await _wait(int(DocSource.AUTOSAVE_MS) + 900)
	_ok(FileAccess.get_file_as_string(_path) == before,
		"a read-only process (a render, the analyzer, a probe) wrote to the author's document")
	_ok(mark.writes == writes and mark.state() == "pending" and not mark.flashing(),
		"the mark ticked for a change that never reached the file (%s, %d writes)"
			% [mark.state(), mark.writes - writes])


## A source asked for its words before it took its document's settings (a card refreshed as its note opens) writes none of
## its panel's: the cards are at their defaults then.
func _check_nothing_written_before_the_document_is_read() -> void:
	var path := DIR + "/opening.md"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(HEAD + BODY_A)
	f.close()
	var before := FileAccess.get_file_as_string(path)
	var d := DocSource.new()
	d.setup(SECTION, PackedStringArray(["voice"]))
	d._path = path
	d._sync = true
	d.allow_autosave_for_test()
	# the panel's cards as they are built: nothing of the document in them yet
	var cards := {"voice": {"turn": 1.0, "voices": {}}}
	d.capture = func() -> Dictionary: return cards.duplicate(true)
	d.apply = func(blocks: Dictionary) -> void:
		for k: Variant in blocks:
			cards[k] = (blocks[k] as Dictionary).duplicate(true)
	d.pull()
	_ok(FileAccess.get_file_as_string(path) == before,
		"a source asked for its words before it took the document's settings wrote its panel's defaults over them")
	_ok(is_equal_approx(float((cards["voice"] as Dictionary).get("turn", 0.0)), 2.5),
		"asked for its words, the source did not take the document's settings (turn %s)"
			% str((cards["voice"] as Dictionary).get("turn")))
	# control: taken, a dial moved is written by the same read
	(cards["voice"] as Dictionary)["turn"] = 3.25
	d.pull()
	_ok(FileAccess.get_file_as_string(path).contains("turn: 3.25"),
		"control: once the document's settings are taken, a dial moved is not written by the next read")
	d.free()
	Files.remove(path)


func _wait(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _write(text: String) -> void:
	var fh := FileAccess.open(_path, FileAccess.WRITE)
	fh.store_string(text)
	fh.close()
