extends RefCounted
class_name ChorusBank

## ChorusBank - the note's corpus copies said and kept with the episode open as its chorus, and THE EPISODE'S OWN CROWD where it
## was written one (its step [constant STEP]: which crowd, and its lines, [method Crowd.landed]; said in the reader's voice at
## [constant UNDER]): each corpus by one of the note's voices, or by a CROWD ([Crowd], the copy's `crowd`) - dozens of voices
## drawn for the episode, each saying its own few of the
## corpus's lines in a voice made for it (a reader of the corpus's voice, a blend of two, a tone, a pace) and heard from its own
## place (its seat, presence, room, echo, and its Near and Lean moving it line by line: the Voice card's own chain, [VoiceFX],
## run into each take, both ears). A take a line in its folder's `chorus/`, and [constant FILE] beside them, as its take is kept
## beside it ([KeptTake]). Said on its own whenever a corpus's lines, how it is said or its episode's number change, while nothing
## is being made and nothing plays - each line said before taken from [TakeCache]. The show hears it as [ChorusBed] mixes it.
##
## [constant FILE]: `{sig, copies: [{key, voices: [{who, tier, speaks, spread, level, lines: [{text, left, right (its takes'
## names in chorus/, float WAVs), length, words}]}]}]}` - `words` ([method joined_words]) where a voice says its corpus alone
## (`tier` ""), what the voices reveal shows of it ([method alone_in]). A note with no corpus keeps none. [method under] lays what
## an episode keeps over the place its reading is in, its takes read once a session ([method warm], on a worker, as the episode
## opens). NEVER ON ITS OWN in a read-only session, a test or a probe.
##
## A voice reading another language than English (a Spanish reader, [method Delivery.language_of]) has its lines planned in it.
##
## Use: as a [KeptTake]: hand it the reading, the episode open and whether work is under way; [method look] as they move, listed
## beside the episode's steps ([member EpisodeRows.beside]). [method said] reads what an episode keeps. Test:
## tests/reading/chorus_bank_unit.gd.

## What an episode's chorus is kept as, and the folder of its takes.
const FILE := "chorus.json"
const DIR := "chorus"
## The step an episode's own crowd is written by, the key it is said under, and how loud it is over its voices' own levels (dB):
## heard under the episode's voices, never over them.
const STEP := "crowd"
const OWN := "episode crowd"
const UNDER := -3.0
## How far a kept crowd is lifted as it is heard (dB): said at its tiers' levels with [constant UNDER], it would sit some 25 dB
## under the voices it is heard under; lifted, about ten, and its card's Level moves it from there ([CrowdMix]).
const HEARD := 15.0
## The breath between the pieces of a line said in more than one (seconds).
const JOIN_GAP := 0.25
## How long a take rings on after its last word, at most (seconds: its room's and its echo's tail), and how quiet its end may be
## before it is cut there (dB).
const TAIL := 1.6
const QUIET := -72.0

## It was said, stopped or failed: [param line] for the person, "" for nothing to say.
signal ended(line: String)

var reading: ReadingPanel
## The episode that is open: `() -> Episode`; whether its steps are being made, the take said included: `() -> bool`.
var episode: Callable
var making: Callable
## It could not be looked at (a show playing, a run making): look again.
var waits := false
var _saying := ""
var _stop := {}
var _failed := ""
var _stopped := ""
var _done := 0                   # lines said of the chorus being said, and how many it has
var _total := 0
var _sig_of: Array = []          # what the last signature was worked out from, and it ([method sig])
var _sig_was := ""


func _init(panel: ReadingPanel, opened: Callable, works: Callable) -> void:
	reading = panel
	episode = opened
	making = works


## The note's corpus copies as they stand, and the open episode's own crowd after them: `[{key, voice, crowd, every, level,
## crowd_level, lines}]` (a copy kept to another episode left out, [method NoteCopies.heard_in]), each voice named (the reader's
## where it names none or one the note has not), its crowd a key of [method Crowd.files] or "" for its voice alone.
func corpora() -> Array:
	var out: Array = []
	if reading == null or reading.note_path.is_empty():
		return out
	var names := reading.cast_names()
	var crowds := Crowd.files()
	var joined: Array = []           # the lines of each corpus said by the episode's own crowd (one where nobody speaks has none)
	var ep := _open()
	for c in NoteCopies.read_as(NoteCopies.read(reading.note_path, reading.copies_block()), "corpus"):
		if not NoteCopies.heard_in(c, ep.seed if ep != null else 0):
			continue
		var lines := NoteCopies.lines_of(FileAccess.get_file_as_string(c.path))
		if lines.is_empty():
			continue
		if String(c.setting("crowd")) == NoteCopies.EPISODE_CROWD:
			joined.append_array(Array(lines))
			continue
		var voice := String(c.setting("voice"))
		if not names.has(voice):
			voice = String(names[0]) if not names.is_empty() else Manuscript.NARRATOR
		var crowd := String(c.setting("crowd"))
		out.append({"key": c.key, "voice": voice, "crowd": crowd if crowds.has(crowd) else "", "every": float(c.setting("every")),
			"level": float(c.setting("level")), "crowd_level": float(c.setting("crowd_level")), "lines": lines})
	# (one whose crowd a hand took off has none, whatever is kept or picked)
	if ep != null and EpisodeOwn.crowdless(ep.dir):
		return out
	var own := with_joined(own_crowd(ep.read_json(STEP) if ep != null and ep.steps().has(STEP) else null), joined)
	# the Distributions card's pick of crowd, where it makes one: the crowd the joined lines are said by where the episode wrote
	# none
	var use := String(reading.crowd_mix().get("use", ""))
	if own.is_empty() and crowds.has(use):
		own = with_joined({"key": OWN, "voice": "", "crowd": use, "every": 8.0, "level": 0.0, "crowd_level": UNDER, "lines": []},
			joined)
	if not own.is_empty():
		own["voice"] = String(names[0]) if not names.is_empty() else Manuscript.NARRATOR
		if crowds.has(use):
			own["crowd"] = use
		out.append(own)
	return out


## The episode's own crowd [param own] ([method own_crowd]) with [param joined] said among its lines (each corpus's said by it,
## [constant NoteCopies.EPISODE_CROWD]), a line it says already left out: {} where it has no lines at all.
static func with_joined(own: Dictionary, joined: Array) -> Dictionary:
	if own.is_empty():
		return {}
	var lines: Array = (own.get("lines", []) as Array).duplicate()
	var seen := {}
	for x: Variant in lines:
		seen[String(x)] = true
	for x: Variant in joined:
		var t := String(x).strip_edges()
		if not t.is_empty() and not seen.has(t):
			seen[t] = true
			lines.append(t)
	if lines.is_empty():
		return {}
	var out := own.duplicate()
	out["lines"] = lines
	return out


## An episode's own crowd from what its step [constant STEP] keeps ([param kept], [method Crowd.landed]), as [method corpora]
## lists a corpus (its voice for the caller to name): {} where it keeps none, or no crowd there is, or no lines.
static func own_crowd(kept: Variant) -> Dictionary:
	if not kept is Dictionary or not Crowd.files().has(String((kept as Dictionary).get("crowd", ""))):
		return {}
	var lines: Array = []
	for x: Variant in (kept as Dictionary).get("lines", []) if (kept as Dictionary).get("lines") is Array else []:
		if x is String and not String(x).strip_edges().is_empty():
			lines.append(String(x).strip_edges())
	if lines.is_empty():
		return {}
	return {"key": OWN, "voice": "", "crowd": String(kept["crowd"]), "every": 8.0, "level": 0.0, "crowd_level": UNDER,
		"lines": lines}


## Who says corpus [param c] ([method corpora]) in an episode of number [param seed]: `[{who, tier, cfg (the voice's settings
## it is said in), lines (which of the corpus's), speaks, spread, level}]` - its voice alone, saying every line now and then and
## spread between the ears, or each member of its crowd.
func members_of(c: Dictionary, seed: int) -> Array:
	var base: Dictionary = reading._cast.cfg_of(String(c["voice"]))
	var lines: Array = c["lines"]
	if String(c["crowd"]).is_empty():
		var all := PackedInt32Array()
		for i in lines.size():
			all.append(i)
		return [{"who": String(c["voice"]), "tier": "", "cfg": base, "lines": all,
			"speaks": {"act": "steady", "every": float(c["every"]), "burst": 1.0}, "spread": ChorusBed.SPREAD,
			"level": float(c["level"])}]
	var id := reading._cast.voice_id_of(base)
	var readers := VoiceReaders.all(id)
	var blends := reading._cast.blends(id)
	# another crowd for the episode's number where the Distributions card rolled one
	var roll := int(reading.crowd_mix().get("roll", 0))
	var drawn := hash([seed, String(c["key"])]) if roll == 0 else hash([seed, String(c["key"]), roll])
	var crowd := Crowd.of(String(c["crowd"]), drawn)
	var each := Crowd.repertoires(crowd, lines.size(), drawn)
	var out: Array = []
	for i in crowd.size():
		var m := crowd[i]
		out.append({"who": "%s %d" % [String(c["key"]), i], "tier": m.tier, "cfg": member_cfg(m, base, readers, blends),
			"lines": each[i], "speaks": m.speaks(), "spread": 0.0,
			# heard at its own level: the presence the take was placed with darkens it and quietens it, so its quietening is
			# given back here
			"level": m.level + float(c["crowd_level"]) - linear_to_db(maxf(m.presence, 0.05))})
	return out


## The voice settings crowd member [param m] is said in: voice settings [param base] (its corpus's voice) with the member's
## reader of [param readers] (`[{reader}]`, [method VoiceReaders.all]) and, where its voice blends ([param blends]), a second
## blended in and its breath; its tone and pace; and where it is heard from - its seat, presence, room, echo, Near and Lean - and
## nothing else round it (no ambience, no resonance, no second take).
static func member_cfg(m: Crowd.Member, base: Dictionary, readers: Array, blends: bool) -> Dictionary:
	var s := base.duplicate(true)
	var n := readers.size()
	s["blend"] = ""
	if n > 0:
		var i := clampi(floori(m.reader * n), 0, n - 1)
		var j := clampi(floori(m.second * n), 0, n - 1)
		if j == i:
			j = (i + 1) % n
		s["speaker"] = i
		var mixes := blends and n > 1 and m.blend > 0.02
		if mixes or (blends and absf(m.breath) > 0.02):
			var who: Array = [{"reader": String((readers[i] as Dictionary).get("reader", "")), "weight": 1.0 - m.blend}]
			if mixes:
				who.append({"reader": String((readers[j] as Dictionary).get("reader", "")), "weight": m.blend})
			s["blend"] = VoiceBlend.compose("mix", "", who, {"breath": [m.breath]})
	var tones := Delivery.TONE_PRESETS.keys()
	s["tone"] = maxi(0, tones.find(m.tone if tones.has(m.tone) else "Neutral"))
	s["pace"] = m.pace
	s["seat"] = m.seat
	s["presence"] = m.presence
	s["room"] = m.room
	s["echo"] = m.echo
	s["near"] = m.near
	s["lean"] = m.lean
	s["resonance"] = 0.0
	s["ambience"] = 0.0
	s["double"] = 0.0
	return s


## What the chorus as it stands is said from: its corpora, who says each in the open episode and how; "" for none.
func sig() -> String:
	return Glance.once([self, "sig"], _sig) as String


func _sig() -> String:
	var all := corpora()
	var ep := _open()
	if all.is_empty() or ep == null:
		return ""
	var of := [ep.seed, reading.crowd_mix().get("roll", 0), all, Crowd.files()]
	for c: Dictionary in all:
		var cfg: Dictionary = reading._cast.cfg_of(String(c["voice"]))
		of.append([cfg, VoiceReaders.all(reading._cast.voice_id_of(cfg)).size()])
	if of == _sig_of:
		return _sig_was
	var parts: Array = []
	for c: Dictionary in all:
		var who: Array = []
		for m: Dictionary in members_of(c, ep.seed):
			# a corpus one voice says is heard at its copy's Level as it stands ([method alone_levels]): never said again for it
			who.append([m["who"], m["cfg"], m["lines"], m["speaks"], m["spread"],
				m["level"] if not String(m["tier"]).is_empty() or not String(c["crowd"]).is_empty() else 0.0])
		parts.append([c["key"], c["lines"], who])
	_sig_of = of.duplicate(true)
	_sig_was = str(parts).sha256_text().substr(0, 16)
	return _sig_was


## What episode folder [param dir] keeps of its chorus, {} for none; its own crowd left out where a hand took it off ([method
## EpisodeOwn.crowdless]), so it is heard no more from that moment.
static func said(dir: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(FILE))) \
		if not dir.is_empty() and FileAccess.file_exists(dir.path_join(FILE)) else null
	var out: Dictionary = got if got is Dictionary else {}
	if not out.is_empty() and EpisodeOwn.crowdless(dir):
		out["copies"] = (out.get("copies", []) as Array).filter(func(c: Dictionary) -> bool: return String(c.get("key", "")) != OWN)
		out["sig"] = String(out.get("sig", "")) + " crowdless"
		if (out["copies"] as Array).is_empty():
			return {}
	return out


func _open() -> Episode:
	return episode.call()


## Whether what the open episode keeps is the chorus as it stands.
func matches() -> bool:
	var ep := _open()
	return ep != null and String(said(ep.dir).get("sig", "")) == sig()


func _owed() -> bool:
	var now := sig()
	return not matches() and not now in [_failed, _stopped]


## Looked at: said now where it is owed and may be.
func look() -> void:
	waits = false
	var ep := _open()
	if not _saying.is_empty() or ep == null or reading == null or Settings.is_read_only():
		return
	if Settings.is_probe_launch(OS.get_cmdline_args()):
		return
	if bool(making.call()) or Spectrum.transport_playing() or not reading.can_export_take():
		waits = true
		return
	if _owed():
		say()


## Said now, and kept with its episode.
func say() -> void:
	var ep := _open()
	if reading == null or ep == null or not _saying.is_empty():
		return
	if Settings.is_read_only():
		ended.emit("This session is read-only (a render or a probe) - nothing is said here.")
		return
	_saying = ep.dir
	_stop = {}
	var stopped := _stop
	var from := sig()
	var got := await kept(ep.dir, corpora(), ep.seed, stopped)
	_saying = ""
	if bool(stopped.get("stop", false)):
		ended.emit("")
		return
	var err := String(got.get("error", ""))
	if err.is_empty():
		got["sig"] = from
		err = Files.write_text(ep.dir.path_join(FILE), JSON.stringify(got, "\t"))
	var still := ep == _open()
	_failed = from if not err.is_empty() and still else ""
	var n := _lines_in(got)
	ended.emit("" if not still else ("Could not keep the chorus: " + err if not err.is_empty()
		else "The chorus is kept: %d line%s, heard as the show plays." % [n, "" if n == 1 else "s"]))


## Every line of [param all] ([method corpora]) said by whoever says it in an episode of number [param seed] ([method
## members_of]) into folder [param dir]'s `chorus/`: `{copies}` as [constant FILE] keeps them, or `{error}`. Stopped where
## [param stopped] says `stop`. Awaited.
func kept(dir: String, all: Array, seed: int, stopped: Dictionary) -> Dictionary:
	# (said into a folder of its own and put in place whole: what the episode kept stands until the new one is all there)
	var into := dir.path_join(DIR + ".new")
	Files.remove_tree(into)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(into))
	var plan: Array = []
	_done = 0
	_total = 0
	for c: Dictionary in all:
		var members := members_of(c, seed)
		plan.append([c, members])
		for m: Dictionary in members:
			_total += (m["lines"] as PackedInt32Array).size()
	var copies: Array = []
	for p: Array in plan:
		var c: Dictionary = p[0]
		var stem := String(c["key"]).get_basename().replace("/", "_")
		var voices: Array = []
		for mi in (p[1] as Array).size():
			var m: Dictionary = p[1][mi]
			var lines: Array = []
			for i: int in m["lines"]:
				if bool(stopped.get("stop", false)):
					Files.remove_tree(into)
					return {}
				var name := "%s_%d_%d" % [stem, mi, i]
				var line := String((c["lines"] as Array)[i])
				var got := await _line(m["cfg"], String(m["who"]), line, into.path_join(name))
				if got.has("error"):
					Files.remove_tree(into)
					return {"error": "%s, line %d: %s" % [c["key"], i + 1, got["error"]]}
				var kept_line := {"text": line, "left": name + ".l.wav", "right": name + ".r.wav", "length": float(got["length"])}
				if String(m["tier"]).is_empty():
					kept_line["words"] = got.get("words", [])
				lines.append(kept_line)
				_done += 1
			voices.append({"who": m["who"], "tier": m["tier"], "speaks": m["speaks"], "spread": m["spread"], "level": m["level"],
				"lines": lines})
		copies.append({"key": c["key"], "voices": voices})
	Files.remove_tree(dir.path_join(DIR))
	var why := Files.move(into, dir.path_join(DIR))
	if not why.is_empty():
		return {"error": "its takes could not be put in place: " + why}
	return {"copies": copies}


## How many lines [param chorus] ([constant FILE]) keeps.
static func _lines_in(chorus: Dictionary) -> int:
	var n := 0
	for c: Dictionary in chorus.get("copies", []):
		for v: Dictionary in c.get("voices", []):
			n += (v["lines"] as Array).size()
	return n


## [param text] said in voice settings [param s] by [param who] (its Near moving it as its dial says), its pieces joined and
## heard from its place ([method placed]) into [param to] (`.l.wav` and `.r.wav` beside it): `{length, words}` (seconds; its
## words where the voice host timed them, [method joined_words]), or `{error}`. Awaited.
func _line(s: Dictionary, who: String, text: String, to: String) -> Dictionary:
	var ask := DeliveryHearing.ask_of(reading, text)
	var names: Array = VoiceReaders.all(reading._cast.voice_id_of(s)).map(
		func(r: Dictionary) -> String: return String(r.get("reader", "")))
	var lang := Delivery.language_of(s, names)
	if not lang.is_empty():
		ask["spoken_in"] = {String(ask.get("reader", "")): lang}
	var chunks: Array = ReadingPlan.make(text, "", ask)["chunks"]
	if chunks.is_empty():
		return {"error": "there are no words to say"}
	for c: Variant in chunks:
		(c as Dictionary)["speaker"] = who
	var dial := float(s.get("near", 0.0))
	ReadingPlan.near(chunks, 0, func(_name: String) -> float: return dial, who)
	var nears: Array = chunks.map(func(c: Dictionary) -> Dictionary: return c.get("near", {}))
	var box := {"left": chunks.size(), "wavs": [], "words": [], "error": ""}
	(box["wavs"] as Array).resize(chunks.size())
	(box["words"] as Array).resize(chunks.size())
	var stamp := Time.get_ticks_usec()
	for i in chunks.size():
		reading.hear_take(s, chunks[i], reading.take_dir + "/chorus_%d_%d.wav" % [stamp, i], func(result: Dictionary) -> void:
			if result.has("error"):
				box["error"] = String(result["error"])
			else:
				(box["wavs"] as Array)[i] = String(result.get("wav", ""))
				var spans: Variant = result.get("tokens", [])
				(box["words"] as Array)[i] = ReadingPlan.words_for(chunks[i], spans if spans is Array else [], "chorus " + who)
			box["left"] = int(box["left"]) - 1)
	if not await DeliveryHearing._wait(func() -> bool: return int(box["left"]) <= 0):
		return {"error": "the voice did not answer in time"}
	if not String(box["error"]).is_empty():
		return {"error": String(box["error"])}
	var wavs: Array = box["wavs"]
	var dials := s.duplicate()
	var got: Dictionary = await Workers.away(func() -> Dictionary: return placed(wavs, nears, dials, to), "a chorus line",
		{"error": "it was let go"})
	if not got.has("error"):
		got["words"] = joined_words(box["words"], got.get("starts", PackedFloat32Array()))
		got.erase("starts")
	return got


## The words of a line's pieces ([param pieces], each [method ReadingPlan.words_for]'s in its take's seconds) on the line's own
## clock, each piece from where [method placed] put it ([param starts]): `[{text, t0, t1, sentence, emph}]` - [] where a piece was
## not timed, for [method spread_words] to stand in.
static func joined_words(pieces: Array, starts: PackedFloat32Array) -> Array:
	var out: Array = []
	for i in pieces.size():
		if not pieces[i] is Array or (pieces[i] as Array).is_empty() or i >= starts.size():
			return []
		for w: Dictionary in pieces[i]:
			out.append({"text": String(w.get("text", "")), "t0": snappedf(starts[i] + float(w.get("t0", 0.0)), 0.001),
				"t1": snappedf(starts[i] + float(w.get("t1", 0.0)), 0.001), "sentence": int(w.get("sentence", 0)),
				"emph": int(w.get("emph", 0))})
	return out


## [param text]'s words over a line [param length] seconds long, each as long as its letters: `[{text, t0, t1, sentence}]`, what
## a line kept without its words' times is shown as.
static func spread_words(text: String, length: float) -> Array:
	var words := text.split(" ", false)
	var letters := 0
	for w in words:
		letters += w.length() + 1
	var out: Array = []
	var at := 0
	for w in words:
		var t0 := length * float(at) / float(maxi(letters, 1))
		at += w.length() + 1
		out.append({"text": w, "t0": t0, "t1": length * float(at - 1) / float(maxi(letters, 1)), "sentence": 0})
	return out


## What each voice of [param chorus] (what an episode keeps, [method said]) that says its corpus alone hands the voices reveal
## ([Subtitles] `said`), drawn with episode seed [param seed] as [method under] draws it: `[{who, key, level (its copy's, dB
## against the voices reading), speaks, seed, lines: [{length, words}]}]`, each line's words in its own seconds.
static func said_alone(chorus: Dictionary, seed: int) -> Array:
	var out: Array = []
	for c: Dictionary in chorus.get("copies", []):
		for v: Dictionary in c.get("voices", []):
			if not String(v.get("tier", "")).is_empty():
				continue
			var lines: Array = []
			for line: Dictionary in v.get("lines", []):
				var length := float(line.get("length", 0.0))
				var words: Variant = line.get("words")
				lines.append({"length": length, "words": words if words is Array and not (words as Array).is_empty()
					else spread_words(String(line.get("text", "")), length)})
			out.append({"who": String(v.get("who", "")), "key": String(c.get("key", "")), "level": float(v.get("level", -10.0)),
				"speaks": v.get("speaks", {}), "seed": hash([seed, String(c.get("key", "")), String(v.get("who", ""))]),
				"lines": lines})
	return out


static var _alone := {}          # what [method alone_in] read last: {key, said}


## [method said_alone] of what episode folder [param dir] keeps, read again only as its [constant FILE] changes.
static func alone_in(dir: String, seed: int) -> Array:
	if dir.is_empty():
		return []
	var key := [dir, EpisodeRows.stamp(dir.path_join(FILE)), seed]
	if _alone.get("key") != key:
		_alone = {"key": key, "said": said_alone(said(dir), seed)}
	return _alone["said"]


## The takes [param wavs] (the voice host's) joined, a breath between each, and heard where voice settings [param s] put it -
## the Voice card's chain ([VoiceFX], [method Delivery.apply_fx]: its seat, presence, room, echo and Lean), each piece's Near
## ([param nears], `{c, hush}` each) as it begins, its tail rung out - kept at [param to] as two float WAVs, `.l.wav` and
## `.r.wav` (each read back whole in one go, [method clips_of]): `{length, starts}` (seconds; where each take begins in it), or
## `{error}`.
static func placed(wavs: Array, nears: Array, s: Dictionary, to: String) -> Dictionary:
	var pieces: Array = []
	var sr := 0
	for w: Variant in wavs:
		var info := HeardWave.wav_info(String(w))
		if info.is_empty():
			return {"error": "a take was not there"}
		if sr == 0:
			sr = int(info["rate"])
		pieces.append(_read(String(w), info))
	if sr <= 0 or pieces.is_empty():
		return {"error": "the voice said nothing"}
	var fx := VoiceFX.new()
	fx.sample_rate = sr
	fx.setup(sr)
	Delivery.apply_fx(fx, s)
	# Presence as the member has it, past the dial's floor: a far voice is darker than the Voice card goes
	fx.presence = clampf(float(s.get("presence", 1.0)), 0.02, 1.0)
	var gap := PackedFloat32Array()
	gap.resize(int(JOIN_GAP * sr))
	var out := PackedVector2Array()
	var starts := PackedFloat32Array()
	for i in pieces.size():
		var near: Dictionary = nears[i] if i < nears.size() and nears[i] is Dictionary else {}
		fx.near_to(float(near.get("c", 0.0)), float(near.get("hush", 0.0)))
		if i > 0:
			out.append_array(fx.process_stereo(gap))
		starts.append(float(out.size()) / float(sr))
		out.append_array(fx.process_stereo(pieces[i]))
	var tail := PackedFloat32Array()
	tail.resize(int(TAIL * sr))
	out.append_array(fx.process_stereo(tail))
	var quiet := db_to_linear(QUIET)
	var end := out.size()
	while end > 1 and absf(out[end - 1].x) < quiet and absf(out[end - 1].y) < quiet:
		end -= 1
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	l.resize(end)
	r.resize(end)
	for i in end:
		l[i] = out[i].x
		r[i] = out[i].y
	if not float_wav(to + ".l.wav", l, sr).is_empty() or not float_wav(to + ".r.wav", r, sr).is_empty():
		return {"error": "the take could not be kept"}
	return {"length": float(end) / float(sr), "starts": starts}


## [param samples] (one channel at [param sr]) kept at [param path] as a 32-bit float WAV: "" kept, else why not.
static func float_wav(path: String, samples: PackedFloat32Array, sr: int) -> String:
	var data := samples.to_byte_array()
	var head := PackedByteArray()
	head.resize(44)
	head.encode_u32(0, 0x46464952)       # RIFF
	head.encode_u32(4, 36 + data.size())
	head.encode_u32(8, 0x45564157)       # WAVE
	head.encode_u32(12, 0x20746d66)      # "fmt "
	head.encode_u32(16, 16)
	head.encode_u16(20, 3)               # IEEE float
	head.encode_u16(22, 1)
	head.encode_u32(24, sr)
	head.encode_u32(28, sr * 4)
	head.encode_u16(32, 4)
	head.encode_u16(34, 32)
	head.encode_u32(36, 0x61746164)      # data
	head.encode_u32(40, data.size())
	head.append_array(data)
	return Files.write_bytes(path, head)


## The take at [param path] ([param info], [method HeardWave.wav_info]) as one channel: a float one read whole at once.
static func _read(path: String, info: Dictionary) -> PackedFloat32Array:
	if bool(info["float"]) and int(info["channels"]) == 1:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			return PackedFloat32Array()
		f.seek(int(info["offset"]))
		return f.get_buffer(int(info["frames"]) * 4).to_float32_array()
	return Splice.decode_wav(path)


## The takes of voice [param voice] (as [constant FILE] lists them) kept in episode folder [param dir], each ear at [param rate]:
## `[left, right]`, each a list of the takes in order, a take that is not there left out of both.
static func clips_of(dir: String, voice: Dictionary, rate: int) -> Array:
	var left: Array = []
	var right: Array = []
	for line: Dictionary in voice.get("lines", []):
		var ears: Array = []
		for side: String in ["left", "right"]:
			var path := dir.path_join(DIR).path_join(String(line.get(side, "")))
			var info := HeardWave.wav_info(path)
			if not info.is_empty():
				ears.append(_at_rate(_read(path, info), int(info["rate"]), rate))
		if ears.size() == 2:
			left.append(ears[0])
			right.append(ears[1])
	return [left, right]


static func _at_rate(clip: PackedFloat32Array, from: int, rate: int) -> PackedFloat32Array:
	if from == rate or from <= 0 or rate <= 0:
		return clip
	var n := int(float(clip.size()) * float(rate) / float(from))
	var at := PackedFloat32Array()
	at.resize(n)
	for i in n:
		var x := float(i) * float(from) / float(rate)
		var j := mini(int(x), clip.size() - 1)
		at[i] = lerpf(clip[j], clip[mini(j + 1, clip.size() - 1)], x - float(j))
	return at


# The takes of the chorus heard last, read once: `{key, voices: [[left, right], ...]}` in the order [constant FILE] lists its
# voices, copy after copy, keyed by its folder, its sig and the rate. One chorus is held; another lets it go.
static var _held := {}
static var _held_lock := Mutex.new()
static var _warming := ""


## The takes of [param chorus] (what episode folder [param dir] keeps) at [param rate], read now where they are not held yet.
static func takes_of(chorus: Dictionary, dir: String, rate: int) -> Array:
	var key := "%s|%s|%d" % [dir, String(chorus.get("sig", "")), rate]
	_held_lock.lock()
	var held: Dictionary = _held
	_held_lock.unlock()
	if String(held.get("key", "")) == key:
		return held["voices"]
	var voices: Array = []
	for c: Dictionary in chorus.get("copies", []):
		for v: Dictionary in c.get("voices", []):
			voices.append(clips_of(dir, v, rate))
	_held_lock.lock()
	_held = {"key": key, "voices": voices}
	_held_lock.unlock()
	return voices


## The takes of [param chorus] read on a worker ahead of Play, so the show never waits on them ([method takes_of]); once for each.
static func warm(chorus: Dictionary, dir: String, rate: int) -> void:
	var key := "%s|%s|%d" % [dir, String(chorus.get("sig", "")), rate]
	if (chorus.get("copies", []) as Array).is_empty() or key == _warming:
		return
	_warming = key
	Workers.away(func() -> Array: return takes_of(chorus, dir, rate), "the chorus read", [])


## [param place] with chorus [param chorus] (what an episode keeps, [method said], from its folder [param dir]) heard over it,
## each voice drawn with episode seed [param seed] ([ChorusBed]): the place itself where it keeps none.
static func under(place: ReadingBed.Place, chorus: Dictionary, dir: String, seed: int, mix_of := Callable(),
		export := false, alone := {}) -> ReadingBed.Place:
	var copies: Array = chorus.get("copies", [])
	if copies.is_empty():
		return place
	var inner := place.make
	# an export's take is joined at the mix as it stands, and joined again when it changes; a reading hears it as it is set
	var heard := ("|mix " + JSON.stringify(mix_of.call())) if export and mix_of.is_valid() else ""
	if not alone.is_empty():
		heard += "|alone " + JSON.stringify(alone)
	return ReadingBed.Place.new(place.key + "|chorus " + String(chorus.get("sig", "")) + heard,
		func(rate: int, t0: float) -> SoundBed:
			var made: SoundBed = inner.call(rate, t0) if inner.is_valid() else null
			if made != null and not made.active():
				made = null
			var takes := takes_of(chorus, dir, rate)
			var voices: Array = []
			var k := 0
			for c: Dictionary in copies:
				for v: Dictionary in c.get("voices", []):
					var ears: Array = takes[k] if k < takes.size() else [[], []]
					k += 1
					# a crowd's voices are lifted, quietened as they were by where they were placed; a corpus one voice says is
					# heard at its copy's Level as it stands
					var key := String(c.get("key", ""))
					var level := float(alone[key]) if alone.has(key) and String(v.get("tier", "")).is_empty() \
						else float(v.get("level", -10.0)) + HEARD
					voices.append({"left": ears[0], "right": ears[1], "speaks": v.get("speaks", {}),
						"level": level, "tier": String(v.get("tier", "")),
						"spread": float(v.get("spread", 0.0)),
						"seed": hash([seed, String(c.get("key", "")), String(v.get("who", ""))])})
			var bed := ChorusBed.new(voices, rate, t0, made)
			bed.mix_of = mix_of
			return bed)


## The Level of each corpus one voice says, by its copy's key (dB): what its voice is heard at as it stands, unlifted.
func alone_levels() -> Dictionary:
	var out := {}
	for c: Dictionary in corpora():
		if String(c["crowd"]).is_empty():
			out[String(c["key"])] = float(c["level"])
	return out


## Whether the open episode's chorus is being said.
func busy() -> bool:
	var ep := _open()
	return ep != null and _saying == ep.dir


## Stopped, and not begun again on its own until what it is said from changes or [method allow].
func stop() -> void:
	_stopped = sig()
	if not _saying.is_empty():
		_stop["stop"] = true


## One stopped, or that failed, may be said again.
func allow() -> void:
	_stopped = ""
	_failed = ""


## Whether Generate has it to say: not said from the script and voices as they stand, and it could be said now - whether or not it
## would be said by itself.
func owes() -> bool:
	var ep := _open()
	return ep != null and reading != null and not Settings.is_read_only() \
		and not Settings.is_probe_launch(OS.get_cmdline_args()) and ep.has("script") and reading.can_export_take() \
		and stands() and not matches()


## Only episode folder [param dir]'s may go on ("" none).
func leave(dir := "") -> void:
	if not _saying.is_empty() and _saying != dir:
		_stop["stop"] = true


## Whether its row stands beside the episode's steps: where the note has a corpus or the episode a crowd, or the episode keeps
## a chorus.
func stands() -> bool:
	var ep := _open()
	return not corpora().is_empty() or (ep != null and not said(ep.dir).is_empty())


## Its row beside the episode's steps ([member EpisodeRows.beside]). Its ⟳ says it now.
func step_row(_step: String, r: PipelineRow) -> void:
	var ep := _open()
	var n := _lines_in(said(ep.dir))
	var now := sig()
	r.state = "running" if busy() else ("made" if matches() else ("stale" if n > 0 else ("missing" if owes() else "none")))
	r.said = ("being said: %d of %d lines" % [_done, _total]) if busy() else ("%d line%s" % [n, "" if n == 1 else "s"] if n > 0
		else "")
	if not busy() and not matches():
		if not now.is_empty() and now == _failed:
			r.state = "failed"
		r.said += (" - " if n > 0 else "") + ("the voice did not say it: Generate tries again" if r.state == "failed"
			else ("stopped: Generate says it" if not now.is_empty() and now == _stopped
			else "said on its own once nothing else is running"))
	r.tip = Rules.job("copies", "kept")
	r.open = not bool(making.call()) and _saying.is_empty() and reading != null and reading.can_export_take()


func step_redo(_step: String) -> void:
	allow()
	say()
