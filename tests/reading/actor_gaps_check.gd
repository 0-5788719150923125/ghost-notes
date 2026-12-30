extends "res://tests/probe_case.gd"

## actor_gaps_check - a voice whose lines an actor recorded, and the lines they never did ([constant SampledTake.GAPS]), through a
## take as an export renders it, the voice host stood in for:
##
##   tests/run_boot_probe.sh tests/reading/actor_gaps_check.gd 120
##
##   - said as the actor, the recorded line plays their recording and the host is asked for the other alone, `as` them (CONTROLS:
##     said in the voice's own, it is asked for the same line `as` nobody; left, for nothing, and the take says what it left out);
##   - the reading's plan tells the voice's entry how many lines are recorded and how many made;
##   - a take said before a voice had Other lines is still of these words while they are left (CONTROL: said as the actor, not).

const ROOT := "user://actor_gaps_check"
const ADDRESS := "https://a.example/ada"
const SCRIPT := "Good night to all of you.\n\nThe mountains fold in half."


class Said extends TextWalk:
	func body(_pulled: String) -> String:
		return SCRIPT


## A voice host that answers every request with a tone, and keeps what it was asked.
class StoodIn extends VoiceHost:
	var asked: Array = []

	func request(_text: String, _voice: String, out_path: String, params: Dictionary = {}, _phonemes: Variant = null) -> int:
		asked.append(params)
		var id := asked.size()
		var wav := Splice.write_wav(ProjectSettings.globalize_path(out_path), tone(1.0), 1, 24000)
		(func() -> void: synthesized.emit(id, {"wav": wav, "tokens": [], "phones": [], "sample_rate": 24000, "ok": true})).call_deferred()
		return id

	static func tone(secs: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(int(secs * 24000))
		for i in out.size():
			out[i] = Vector2.ONE * 0.3 * sin(TAU * 200.0 * i / 24000.0)
		return out


func _ready() -> void:
	var library := Library.root
	var streams := MediaFeed.root
	Library.root = ROOT.path_join("library")
	MediaFeed.root = ROOT.path_join("streams")
	Files.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(MediaFeed.folder())
	Splice.write_wav(MediaFeed.folder().path_join(MediaFeed.key_of(ADDRESS) + ".wav"), StoodIn.tone(4.0), 1, 24000)
	SampleBank.shelf.write("Ada", {"name": "Ada", "sources": {ADDRESS: {"title": "v", "lines": [
		{"t0": 1.0, "t1": 2.5, "text": "Good night to all of you."}]}}})
	var ed := ReadingPanel.new()
	ed._build_panel()
	if ed._doc != null:
		ed._doc._sync = false
	ed.take_dir = ROOT
	var host := StoodIn.new()
	add_child(host)
	ed._host = host
	ed.walk = Said.new()
	ed._cast._names = PackedStringArray([Manuscript.NARRATOR])
	ed._cast._stash = {}
	ed._cast._order = PackedStringArray([Manuscript.NARRATOR])
	ed._cast.slot = 0
	ed._cast.voice_pick.add_item("A voice")
	ed._cast.voice_pick.select(0)
	var before := ReadingPanel.SLOT_DEFAULTS.duplicate(true)
	before["actor"] = "Ada"

	var asked := {}
	var left := {}
	var sig := {}
	for gaps: String in SampledTake.GAPS:
		ed._cast._slots = [before.merged({"gaps": gaps}, true)]
		host.asked = []
		var path: String = await ed.render_take()
		_ok(not path.is_empty() and FileAccess.file_exists(path), "\"%s\": a take is made" % gaps)
		asked[gaps] = host.asked.duplicate()
		left[gaps] = ed.unsampled.size()
		sig[gaps] = ed.take_sig()
	var as_ada: Array = asked[SampledTake.ACTOR]
	_ok(as_ada.size() == 1 and String(((as_ada[0] as Dictionary).get("as", {}) as Dictionary).get("actor", "")) == "ada"
		and int(left[SampledTake.ACTOR]) == 0, "said as the actor, the host is asked for the line never recorded alone, as them")
	var own: Array = asked[SampledTake.READER]
	_ok(own.size() == 1 and not (own[0] as Dictionary).has("as"), "CONTROL: said in the voice's own, as nobody")
	_ok((asked[SampledTake.LEFT] as Array).is_empty() and int(left[SampledTake.LEFT]) == 1, "CONTROL: left, for nothing, and it is told")
	ed._cast._slots = [before.duplicate(true)]
	(ed._cast._slots[0] as Dictionary).erase("gaps")
	_ok(ed.take_sig() == String(sig[SampledTake.LEFT]), "a take from before is still of these words")
	_ok(String(sig[SampledTake.ACTOR]) != String(sig[SampledTake.LEFT]), "CONTROL: said as the actor it is another")

	ed._cast._slots = [before.merged({"gaps": SampledTake.ACTOR}, true)]
	var chunks: Array = ed._plan_of(SCRIPT)["chunks"]
	await ed._cast.tell_lines(chunks)
	var line := ed._cast._lines_line(Manuscript.NARRATOR, ed._cast.slot_cfg(0))
	_ok(line[0].contains("1 recorded, 1 made") and line[1].contains("mountains"), "the entry is told: %s" % [line])
	ed.free()
	host.queue_free()
	Library.root = library
	MediaFeed.root = streams
	Files.remove_tree(ROOT)
	print("actor_gaps_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
