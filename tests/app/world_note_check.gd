extends "res://tests/probe_case.gd"

## world_note_check - a world's code pasted on the notes list is a note that plays, on a machine with no agent and no voice,
## through the real main scene and with folders of the test's own:
##
##   tests/run_boot_probe.sh tests/app/world_note_check.gd 280
##
## - The number sign beside New asks for a code; what is no code is said in place, and nothing is made of it (the control).
## - A code is drawn by a second Ghost Notes while this one's frames go on, and the note it makes opens.
## - With the voice stopped before it is up and every agent's program hidden, Play is lit, and the show plays: its time moves, and
##   its place stands.
## - Its episode's entry says its code.

const App := preload("res://tests/app_reach.gd")
const AGENT_PROGRAMS := ["claude", "codex", "grok", "aws", "muse"]

var _main: App.Main
# (a folder a run: two of them at once would each take away the other's)
var _root := "user://world_note_check_%d" % OS.get_process_id()
var _code := SeededWorld.code("village", 335)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Files.remove_tree(_root)
	NoteStore.root = _root.path_join("notes")
	NoteStore.discard = Files.remove
	Episode.root = _root.path_join("table")
	WorldNote.root = _root.path_join("worlds")
	for prog: String in AGENT_PROGRAMS:
		Deps._resolved[prog] = ""
	_main = preload("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _frames(20)
	var list: NotesList = _main._list
	list._code.pressed.emit()
	await _frames(2)
	var asks: Array = list.get_children().filter(func(c: Node) -> bool: return c is CodeDialog)
	_ok(asks.size() == 1, "the number sign asks for a code")
	var ask: CodeDialog = asks[0]
	ask.field.text = "a village"
	ask.make()
	_ok(ask._line.text.contains("no world's code") and not ask._note.drawing() and _notes().is_empty(),
		"control: what is no code is said, and makes nothing (%s)" % ask._line.text)
	ask.field.text = _code
	ask.make()
	_ok(ask._note.drawing(), "a code is drawn")
	var since := Time.get_ticks_msec()
	var longest := 0
	var last := since
	while is_instance_valid(ask) and ask._note.drawing() and last - since < 150000:
		await get_tree().process_frame
		longest = maxi(longest, Time.get_ticks_msec() - last)
		last = Time.get_ticks_msec()
	print("    (%.1f s, the longest frame %d ms)" % [(last - since) / 1000.0, longest])
	var panel: ReadingPanel = null
	for i in 3000:
		for n in _main.find_children("*", "ReadingPanel", true, false):
			panel = n as ReadingPanel
		if panel != null and panel._host != null:
			break
		await get_tree().process_frame
	_ok(_notes().size() == 1 and panel != null, "its note is made, and opens (%s)" % [_notes()])
	if panel == null:
		return _end()
	panel._host.stop()
	await _frames(60)
	_ok(not panel._host.is_up() and panel._cast.voice_meta.is_empty(), "no voice is up")
	_ok(Spectrum.transport_can_play(), "Play is lit")
	Spectrum.transport_play()
	var from := Time.get_ticks_msec()
	while (Spectrum.current.time < 6.0 or WorldTiers.bill.is_empty()) and Time.get_ticks_msec() - from < 90000:
		await get_tree().process_frame
	_ok(Spectrum.current.time >= 6.0, "it plays, past its title (%.1f s of the show)" % Spectrum.current.time)
	_ok(not WorldTiers.bill.is_empty(), "its place stands (%s)" % WorldBill.line(WorldTiers.bill))
	var card: Array = _main.find_children("*", "EpisodesCard", true, false)
	_ok(card.size() == 1 and (card[0] as EpisodesCard)._used((card[0] as EpisodesCard).open_episode())[0].values.get("code")
		== _code,
		"its episode says its code")
	_end()


func _notes() -> PackedStringArray:
	return DirAccess.get_files_at(NoteStore.root) if DirAccess.dir_exists_absolute(NoteStore.root) else PackedStringArray()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _end() -> void:
	Files.remove_tree(_root)
	print("world_note_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
