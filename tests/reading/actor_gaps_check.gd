extends "res://tests/probe_case.gd"

## actor_gaps_check - a voice whose lines an actor recorded, and the lines they never did ([constant SampledTake.GAPS]), through a
## take as an export renders it, the voice host stood in for:
##
##   tests/run_boot_probe.sh tests/reading/actor_gaps_check.gd 120
##
##   - said as the actor, the recorded line plays their recording and the host is asked for the other alone, `as` them (CONTROLS:
##     said in the voice's own, it is asked for the same line `as` nobody; left, for nothing, and the take says what it left out);
##   - the reading's plan tells the voice's entry how many lines are recorded and how many made;
##   - an actor's recording is heard in the voice's room and as two like any voice: with Echo and Room it rings on after its last
##     word, with Double its ears differ (CONTROLS: with neither it is silent after, and the
##     same in both ears);
##   - a take is at the rate its reader speaks at, and what an actor recorded is brought to it: both keep their pitch (CONTROL: at
##     another rate, the same pitch would count otherwise);
##   - a recording added on the card goes to its actor's bank, and the open voice is said by them (CONTROL: before, by nobody);
##   - a take said before a voice had Other lines is still of these words while they are left (CONTROL: said as the actor, not).

const ROOT := "user://actor_gaps_check"
const ADDRESS := "https://a.example/ada"
const SCRIPT := "Good night to all of you.\n\nThe mountains fold in half."


class Said extends TextWalk:
	var says := SCRIPT

	func body(_pulled: String) -> String:
		return says


## A voice host that answers every request with a tone, and keeps what it was asked.
class StoodIn extends VoiceHost:
	var asked: Array = []
	var rate := 24000

	func request(_text: String, _voice: String, out_path: String, params: Dictionary = {}, _phonemes: Variant = null) -> int:
		asked.append(params)
		var id := asked.size()
		var wav := Splice.write_wav(ProjectSettings.globalize_path(out_path), tone(1.0, rate), 1, rate)
		(func() -> void: synthesized.emit(id, {"wav": wav, "tokens": [], "phones": [], "sample_rate": rate, "ok": true})).call_deferred()
		return id

	static func tone(secs: float, at := 24000) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(int(secs * at))
		for i in out.size():
			out[i] = Vector2.ONE * 0.3 * sin(TAU * 200.0 * i / at)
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
	_ok((asked[SampledTake.LEFT] as Array).is_empty() and int(left[SampledTake.LEFT]) == 1,
		"CONTROL: left, for nothing, and it is told")
	ed._cast._slots = [before.duplicate(true)]
	(ed._cast._slots[0] as Dictionary).erase("gaps")
	_ok(ed.take_sig() == String(sig[SampledTake.LEFT]), "a take from before is still of these words")
	_ok(String(sig[SampledTake.ACTOR]) != String(sig[SampledTake.LEFT]), "CONTROL: said as the actor it is another")

	ed._cast._slots = [before.merged({"gaps": SampledTake.ACTOR}, true)]
	var chunks: Array = ed._plan_of(SCRIPT)["chunks"]
	await ed._cast.tell_lines(chunks)
	var line := ed._cast._lines_line(Manuscript.NARRATOR, ed._cast.slot_cfg(0))
	_ok(line[0].contains("1 recorded, 1 made") and line[1].contains("mountains"), "the entry is told: %s" % [line])
	await _rated(ed, host, before)
	await _spaced(ed, before)
	_added(ed)
	ed.free()
	host.queue_free()
	Library.root = library
	MediaFeed.root = streams
	Files.remove_tree(ROOT)
	print("actor_gaps_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


## The take of the recorded line by settings [param s]: `[middle, what its ears differ by]`.
func _heard(ed: ReadingPanel, s: Dictionary) -> Array:
	ed._cast._slots = [s]
	var path: String = await ed.render_take()
	return Splice.decode_take(path)


func _spaced(ed: ReadingPanel, base: Dictionary) -> void:
	(ed.walk as Said).says = "Good night to all of you."
	var dials := base.merged({"echo": 0.0, "room": 0.0, "resonance": 0.0, "double": 0.0, "lean": 0.0, "near": 0.0,
		"ambience": 0.0, "gaps": SampledTake.ACTOR, "recorded_right": 50.0}, true)
	var dry := await _heard(ed, dials)
	var wet := await _heard(ed, dials.merged({"echo": 0.6, "room": 0.6}, true))
	var two := await _heard(ed, dials.merged({"double": 0.8}, true))
	var alone := dry[0] as PackedFloat32Array
	var end := alone.size() - 1
	while end > 0 and absf(alone[end]) < 1e-4:
		end -= 1
	var from := end + ed._sr / 20
	var after := _loud(wet[0] as PackedFloat32Array, from, from + ed._sr / 4)
	_ok(after > 0.005 and _loud(alone, from, from + ed._sr / 4) < 1e-4, "a recording rings on in its room: %.4f (CONTROL: with "
		% after + "none it is silent)")
	var apart := _loud(two[1] as PackedFloat32Array, 0, end)
	_ok(apart > 0.05 * _loud(alone, 0, end) and _loud(dry[1] as PackedFloat32Array, 0, end) < 1e-4,
		"and is heard as two: %.4f (CONTROL: with none, one in both ears)" % apart)
	var left := await _heard(ed, dials.merged({"recorded_right": 30.0}, true))
	var share := _loud(left[1] as PackedFloat32Array, 0, end) / _loud(left[0] as PackedFloat32Array, 0, end)
	_ok(absf(share - 0.4) < 0.03, "and leans to its side, 70 to 30 between the ears: %.3f (CONTROL: at 50, neither)" % share)


func _added(ed: ReadingPanel) -> void:
	var address := "https://a.example/bo"
	Splice.write_wav(MediaFeed.folder().path_join(MediaFeed.key_of(address) + ".wav"), StoodIn.tone(4.0), 1, 24000)
	Files.write_json(MediaFeed.folder().path_join(MediaFeed.key_of(address) + ".words.json"), {"words": [
		{"text": "Close", "t0": 1.0, "t1": 1.4}, {"text": "the", "t0": 1.4, "t1": 1.6}, {"text": "door.", "t0": 1.6, "t1": 2.2}]})
	var cast := ed._cast
	cast._slots = [ReadingPanel.SLOT_DEFAULTS.duplicate(true)]
	_ok(String(cast.slot_cfg(0)["actor"]).is_empty(), "CONTROL: said by nobody's recordings")
	cast._sampling.add("Bo", address)
	_ok(SampleBank.lines_of(SampleBank.shelf.find("Bo", false)).size() == 1, "the recording is in its actor's bank: %s"
		% cast._sampling._said.text)
	_ok(String(cast.slot_cfg(0)["actor"]) == "Bo", "and the open voice is said by them")


func _loud(x: PackedFloat32Array, a: int, b: int) -> float:
	var sum := 0.0
	for i in range(maxi(a, 0), mini(b, x.size())):
		sum += x[i] * x[i]
	return sqrt(sum / maxf(b - a, 1.0))


func _rated(ed: ReadingPanel, host: StoodIn, base: Dictionary) -> void:
	ed._cast._slots = [base.merged({"gaps": SampledTake.ACTOR, "echo": 0.0, "room": 0.0, "resonance": 0.0, "near": 0.0,
		"lean": 0.0, "ambience": 0.0}, true)]
	host.rate = 16000
	TakeCache.root = ROOT.path_join("takes")
	var path: String = await ed.render_take()
	var mid := Splice.decode_take(path)[0] as PackedFloat32Array
	var up := PackedInt32Array()
	for i in range(1, mid.size()):
		if mid[i - 1] <= 0.0 and mid[i] > 0.0:
			up.append(i)
	var spans := PackedInt32Array()
	for i in range(1, up.size()):
		spans.append(up[i] - up[i - 1])
	spans.sort()
	var low := 16000.0 / spans[int(spans.size() * 0.95)]
	var high := 16000.0 / spans[int(spans.size() * 0.05)]
	_ok(int(HeardWave.wav_info(path).get("rate", 0)) == 16000 and absf(low - 200.0) < 6.0 and absf(high - 200.0) < 6.0,
		"a reader's take and an actor's recording at one rate, each at its own pitch: %.0f to %.0f Hz (CONTROL: 24000 heard so is %.0f)"
			% [low, high, 200.0 * 16.0 / 24.0])
	host.rate = 24000
