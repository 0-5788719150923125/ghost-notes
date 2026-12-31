extends "res://tests/probe_case.gd"

## take_play_check - the kept take plays as the session's audio ([method ReadingStream.play],
## [method ReadingPanel.kept_take]), so a seek is a seek inside one file.
##
##   tests/run_boot_probe.sh tests/reading/take_play_check.gd 90
##
## On a take of its own under user:// (never the author's), a panel built by hand, its episode keeping that take:
##   - what a take is said from ([method ReadingPanel.take_sig]) is the same for the same words and voices; controls: another
##     word and another pace each another, and so is a word the note, which is not what is read, always says one way - the plan
##     asked the same, and the same mark in the words read no second time;
##   - the take is the reading's only where it was said from these words in these voices; controls: other words, a voice
##     changed, an episode with no take, a line meant for an actor left in its reader's voice;
##   - Play plays it as a file with no voice host at all: the transport's length is the file's and all of it is ready, a seek
##     while paused lands inside the file and stays paused, its end is the reading's end and Play plays it again, Stop ends it;
##     control: a voice changed, Play plays no take;
##   - the version the View card picks is the take there is to play, made from these lines (control: another line, the written
##     take); taken up while the written one is held, it is the file playing, at the same moment and still held;
##   - an export is handed a copy of it, nothing said again, the copy's book written as it stands.

const ROOT := "user://take_play_check"
const BODY := "One two three. Four five six."
const SR := 22050
const SECONDS := 3.0

var _ed: ReadingPanel
var _begun := 0
var _ended := 0


class KeptFeed extends EpisodeFeed:
	var path := ""

	func take() -> String:
		return path


class KeptPublish extends ReadingPublish:
	var kept: KeptFeed

	func feed() -> EpisodeFeed:
		return kept


class FixedWalk extends TextWalk:
	var text := ""

	func body(_pulled: String) -> String:
		return text


func _ready() -> void:
	var root := ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(root)
	DirAccess.make_dir_recursive_absolute(root)
	# built by hand, out of the tree: its _ready would start the voice host, and nothing here may need one
	_ed = ReadingPanel.new()
	_ed._build_panel()
	if _ed._doc != null:
		_ed._doc._sync = false
	_ed.take_dir = ROOT
	var walk := FixedWalk.new()
	walk.text = BODY
	_ed.walk = walk
	var feed := KeptFeed.new()
	var pub := KeptPublish.new()
	pub.kept = feed
	_ed.publish = pub
	_ed._cast._names = PackedStringArray([Manuscript.NARRATOR])
	_ed._cast._slots = [ReadingPanel.SLOT_DEFAULTS.duplicate()]
	_ed._cast._stash = {}
	_ed._cast._order = PackedStringArray([Manuscript.NARRATOR])
	_ed._cast.slot = 0
	# what main does ([method main._begin_generative_take]), but the show: the file opened as a render opens it
	_ed.begin_take = func(p: String) -> bool:
		_begun += 1
		Spectrum.stop()
		Spectrum.lead_in = 0.0
		Spectrum.tail = 0.0
		Spectrum.begin(p)
		return Spectrum.has_audio() and Spectrum.audio_path() == p
	_ed.end_stream = func() -> void:
		_ended += 1
		Spectrum.stop()
	Spectrum.conduct(_ed, _ed.transport_hooks())

	# what a take is said from
	var sig := _ed.take_sig(BODY)
	_ok(sig.length() == 64 and sig == _ed.take_sig(BODY), "the same words in the same voices: the same take")
	var pace := float(_ed._cast.slot_cfg(_ed._cast.slot)["pace"])
	_ed._cast._slot_write("pace", pace + 0.2)
	var paced := _ed.take_sig(BODY)
	_ed._cast._slot_write("pace", pace)
	_ok(_ed.take_sig(BODY + " Seven.") != sig and paced != sig and _ed.take_sig(BODY) == sig,
		"the controls: another word, another pace - each another take")

	var was := _ed._text.text
	_ed._text.text = "A brief. <!-- always: Two = hit -->"
	_ok(_ed.take_sig(BODY) != sig and (_ed._plan_ask(BODY)["words"] as Dictionary) == {"Two": "hit"},
		"a word the note always says one way makes another take, and is asked of its plan")
	_ed._text.text = "A brief."
	_ok(_ed.take_sig(BODY) == sig, "the control: other words in the note, the same take")
	_ed._text.text = was

	# the take kept
	var wav := root.path_join("take.wav")
	var frames := PackedVector2Array()
	frames.resize(int(SECONDS * SR))
	for i in frames.size():
		var v := 0.3 * sin(TAU * 220.0 * float(i) / SR)
		frames[i] = Vector2(v, v)
	_ok(not Splice.write_wav(wav, frames, 1, SR).is_empty(), "a take of %.0f s is written" % SECONDS)
	var words := [{"text": "One", "t0": 0.2, "t1": 0.5}, {"text": "two", "t0": 0.6, "t1": 0.9}]
	var side := FileAccess.open(wav.get_basename() + ".json", FileAccess.WRITE)
	side.store_string(JSON.stringify({"words": words, "phones": [], "bookend": {"in": 0.0, "out": 0.0}, "sig": sig}))
	side.close()
	feed.path = wav
	_ok(_ed.kept_take(BODY) == wav, "said from these words in these voices, the episode's take is the reading's")
	_ed._cast._slot_write("pace", pace + 0.2)
	var changed := _ed.kept_take(BODY)
	_ed._cast._slot_write("pace", pace)
	feed.path = ""
	var none := _ed.kept_take(BODY)
	feed.path = wav
	_ok(_ed.kept_take(BODY + " Seven.").is_empty() and changed.is_empty() and none.is_empty(),
		"the controls: other words, a voice changed, an episode with no take - no take")

	# one some of whose lines were left in their reader's voice
	var said := {"words": words, "phones": [], "bookend": {"in": 0.0, "out": 0.0}, "sig": sig}
	Files.write_text(wav.get_basename() + ".json", JSON.stringify(said.merged({"unconverted": "its host stopped"})))
	var left := _ed.kept_take(BODY)
	Files.write_text(wav.get_basename() + ".json", JSON.stringify(said))
	_ok(left.is_empty() and _ed.kept_take(BODY) == wav,
		"a take with a line left in its reader's voice is not the reading's (control: with none, it is)")

	# play: the file, no host
	_ed._stream.play()
	_ok(_begun == 1 and _ed.take_playing() and _ed._stream.live() and Spectrum.audio_path() == wav,
		"Play plays the take as a file, with no voice host at all (begun %d)" % _begun)
	_ok(Spectrum.seekable() and absf(Spectrum.scrub_length() - SECONDS) < 0.05,
		"the transport can seek it, and its length is the file's (%.2f s)" % Spectrum.scrub_length())
	_ok(is_inf(float((_ed.transport_hooks()["ahead"] as Callable).call())), "all of it is ready ahead of the playhead")
	Spectrum.transport_pause()
	var held := Spectrum.paused and Spectrum._player.stream_paused
	Spectrum.seek(1.5)
	_ok(held and Spectrum.paused and Spectrum._player.stream_paused, "a seek while paused stays paused (paused %s, held %s)"
		% [Spectrum.paused, Spectrum._player.stream_paused])
	_ok(absf(Spectrum._player.get_playback_position() - 1.5) < 0.1,
		"...and lands inside the file where it was asked (%.2f s)" % Spectrum._player.get_playback_position())
	_check_version(wav, said)
	_ed.take_ended()
	_ok(not _ed._stream.live(), "played to its end, the reading is over")
	Spectrum.set_paused(false)
	_ed._stream.play()
	_ok(_begun == 2 and _ed._stream.live(), "and Play plays it again from the top")
	_ed._stream.stop()
	_ok(_ended == 1 and not _ed.take_playing() and not _ed._stream.has_reading(), "Stop ends it")
	_ed._cast._slot_write("pace", pace + 0.2)
	_ed._stream.play()
	_ok(_begun == 2 and not _ed.take_playing(), "the control: a voice changed, Play plays no take")
	_ed._cast._slot_write("pace", pace)

	# an export: a copy, nothing said again
	var out: String = await _ed.export_take()
	var copied: Variant = JSON.parse_string(FileAccess.get_file_as_string(out.get_basename() + ".json")) if not out.is_empty() \
		else null
	_ok(not out.is_empty() and out != wav and out.begins_with(root) and FileAccess.get_file_as_bytes(out)
		== FileAccess.get_file_as_bytes(wav)
		and copied is Dictionary and ((copied as Dictionary).get("words", []) as Array).size() == words.size()
		and (copied as Dictionary).get("book") is Dictionary,
			"an export is handed a copy of the take, its book written as it stands (%s)" % out)

	Spectrum.stop()
	(_ed._block_cards[ViewCard.KEY] as ViewCard).free()
	Spectrum.release_conductor(_ed)
	_ed.free()
	Files.remove_tree(root)
	if _fails == 0:
		print("take_play_check: ALL OK")
		get_tree().quit(0)
		return
	print("take_play_check: %d FAILED" % _fails)
	get_tree().quit(1)


## Another version of the take at [param wav] (its sidecar [param side]) picked while it is held.
func _check_version(wav: String, side: Dictionary) -> void:
	var card := ViewCard.for_note({})
	_ed._block_cards[ViewCard.KEY] = card
	var dir := wav.get_base_dir()
	Versions.keep(Versions.file_of(dir), {"one two three": {"line": "One two three.", "said": "Uno dos tres."}})
	var to := Versions.take_of(dir, Versions.MIXED)
	Files.copy(wav, to)
	var of := _ed.version_wanted(String(side["sig"]), dir, Versions.MIXED)
	Files.write_text(to.get_basename() + ".json", JSON.stringify(side.merged({"sig": of.sig, "said": []}, true)))
	_ok(_ed.kept_take(BODY) == wav, "with nothing picked, the take there is to play is the written one")
	card.apply({ViewCard.USE: Versions.MIXED, ViewCard.SAVES: ViewCard.NONE})
	_ok(_ed.kept_take(BODY) == to, "the version picked is the take there is to play")
	_ed._stream.swap(to)
	_ok(Spectrum.audio_path() == to and _ed.take_playing() and Spectrum.paused and Spectrum._player.stream_paused
		and absf(Spectrum._player.get_playback_position() - 1.5) < 0.1,
		"taken up, it plays from the same moment, still held (%.2f s)" % Spectrum._player.get_playback_position())
	Versions.keep(Versions.file_of(dir), {"one two three": {"line": "One two three.", "said": "Un dos tres."}})
	_ok(_ed.kept_take(BODY) == wav, "the control: a line written otherwise, the written take until it is said")
	card.apply({ViewCard.SAVES: ViewCard.NONE})
