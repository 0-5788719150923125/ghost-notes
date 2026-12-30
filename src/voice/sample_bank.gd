extends RefCounted
class_name SampleBank

## SampleBank - an actor's samples: what one person says in recordings, cut into lines, kept in the library for every note (its
## shelf [constant SHELF], an actor a file `{name, sources: {address: {title, lines: [{t0, t1, text}]}}}`, shown on the Dex by
## [SampledActors]). A bank grows from any number of streams, each named on the Voice card beside its Actor ([ActorSampling]) or
## by a Sound card's stream ([member SoundCard] `actor`) and brought along by [method sampled]: its words from the site's
## captions, each heard by Whisper where those are timed in lines ([method MediaFeed.hear]), and cut where a sentence ends, the
## voice rests or a line grows long ([method cut]) - the lines in the stream's own seconds, its sound the stream's as it is kept
## ([method MediaFeed.kept]). A line is heard from a piece of that sound cut once beside the bank ([method line_sound]).
##
## Test: tests/voice/sample_bank_unit.gd.

## The library's shelf the actors stand on.
const SHELF := "actors"
## A rest this long between two words ends a line (seconds).
const REST := 0.7
## The longest a line runs before it is ended at the next word (seconds), and the shortest kept.
const LONGEST := 12.0
const SHORTEST := 0.6
## How much sound is cut before a line's first word and after its last (seconds): a caption's times are rough, so the piece
## is cut wide and its reader trims it to where the words are.
const PAD := 0.4

## The shelf: an actor a file ([Library]).
static var shelf := Library.new(SHELF, _read)


static func _read(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or String((d as Dictionary).get("name", "")).strip_edges().is_empty():
		return {}
	var out := {"name": String(d["name"]), "sources": {}}
	if (d as Dictionary).get("sources") is Dictionary:
		out["sources"] = d["sources"]
	return out


## [param words] (`[{text, t0, t1}]`, as Whisper writes them) cut into lines `[{t0, t1, text}]`: a line ends after a word that
## ends a sentence, before a rest of [constant REST], or once it has run [constant LONGEST]; one shorter than [constant
## SHORTEST] is left out.
static func cut(words: Array) -> Array:
	var out: Array = []
	var said := PackedStringArray()
	var t0 := -1.0
	var t1 := 0.0
	for w: Variant in words:
		if not (w is Dictionary):
			continue
		var text := String((w as Dictionary).get("text", "")).strip_edges()
		var a := float((w as Dictionary).get("t0", 0.0))
		var b := float((w as Dictionary).get("t1", a))
		if text.is_empty():
			continue
		if t0 >= 0.0 and (a - t1 >= REST or b - t0 > LONGEST):
			_end(out, said, t0, t1)
			said = PackedStringArray()
			t0 = -1.0
		if t0 < 0.0:
			t0 = a
		said.append(text)
		t1 = b
		if text.ends_with(".") or text.ends_with("?") or text.ends_with("!"):
			_end(out, said, t0, t1)
			said = PackedStringArray()
			t0 = -1.0
	if t0 >= 0.0:
		_end(out, said, t0, t1)
	return out


static func _end(out: Array, said: PackedStringArray, t0: float, t1: float) -> void:
	if t1 - t0 >= SHORTEST and not said.is_empty():
		out.append({"t0": snappedf(t0, 0.01), "t1": snappedf(t1, 0.01), "text": " ".join(said)})


## The stream at [param address] taken into [param actor]'s bank, its lines cut from its words as heard: "" done, else why not
## (its words not heard yet, or the library not writable here).
static func take(actor: String, address: String) -> String:
	actor = actor.strip_edges()
	if actor.is_empty():
		return "it names no actor"
	var file := MediaFeed.words_of(address)
	if file.is_empty():
		return "its words are not heard yet"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	var words: Array = (d as Dictionary).get("words", []) if d is Dictionary else []
	var e := (shelf.find(actor, false) as Dictionary).duplicate(true)
	var sources: Dictionary = e.get("sources", {}) if e.get("sources") is Dictionary else {}
	sources[address] = {"title": String(MediaFeed.about(address).get("title", MediaFeed.title_of(address))),
		"lines": cut(words)}
	return shelf.write(actor, {"name": actor, "sources": sources})


## The stream at [param address] brought along into [param actor]'s bank, a step at each asking: fetched, its words heard, cut
## into lines - at once from its captions, and again when each word has been heard. `{said, done}`: where it is, in a line, and
## whether nothing more is coming (it may have failed). [param again] cuts it anew and tries again what failed.
static func sampled(actor: String, address: String, again := false) -> Dictionary:
	if MediaFeed.kept(address).is_empty():
		var at := MediaFeed.look(address)
		var step := String(at["step"])
		if step.is_empty() or (step == "failed" and again):
			var why := MediaFeed.fetch(address)
			return {"said": "Fetching it…" if why.is_empty() else "Not fetched: %s." % why.trim_suffix("."),
				"done": not why.is_empty()}
		if step == "failed":
			return {"said": "Not fetched: %s." % String(at["said"]).trim_suffix("."), "done": true}
		return {"said": String(at["said"]), "done": false}
	var hearing := MediaFeed.hear(address, true, again)
	var words := MediaFeed.words_of(address)
	if words.is_empty():
		return {"said": "Its words: %s." % hearing.trim_suffix("."), "done": hearing.begins_with("failed")}
	var made := FileAccess.get_modified_time(words)
	if again or not holds(actor, address) or int(_cut_from.get([actor, address], made)) != made:
		var why := take(actor, address)
		if not why.is_empty():
			return {"said": why, "done": true}
	_cut_from[[actor, address]] = made
	var e := shelf.find(actor, false)
	var lines := ((e.get("sources", {}) as Dictionary).get(address, {}) as Dictionary).get("lines", []) as Array
	return {"said": "%d lines sampled into %s's bank (%s in all)%s." % [lines.size(), actor, said(e),
		"" if hearing.is_empty() else "; each word's time: " + hearing.trim_suffix(".")],
		"done": hearing.is_empty() or hearing.begins_with("failed")}

static var _cut_from := {}           # [actor, address] -> when the words its lines were cut from were written


## Whether [param actor]'s bank holds the stream at [param address].
static func holds(actor: String, address: String) -> bool:
	var e := shelf.find(actor.strip_edges(), false)
	return (e.get("sources", {}) as Dictionary).has(address) if e.get("sources") is Dictionary else false


## What [param actor]'s bank holds, as a digest: every line and where it is in its recording. "" for no bank, or one with nothing
## in it. Worked out once a listing.
static func digest(actor: String) -> String:
	var all := shelf.entries()
	_digests_lock.lock()
	if not is_same(all, _digests_of):
		_digests_of = all
		_digests = {}
	var slug := Manuscript.slug(actor)
	if not _digests.has(slug):
		_digests[slug] = ""
		for e: Dictionary in all:
			if Manuscript.slug(String(e["name"])) == slug and not lines_of(e).is_empty():
				_digests[slug] = JSON.stringify(e.get("sources", {}), "", true).sha256_text().left(16)
	var out := String(_digests[slug])
	_digests_lock.unlock()
	return out

static var _digests_lock := Mutex.new()
static var _digests := {}            # an actor's slug -> the digest of their bank, for listing _digests_of
static var _digests_of: Array = []


## Every line of entry [param e], each `{source, title, t0, t1, text}`, in the order its sources and their lines are kept.
static func lines_of(e: Dictionary) -> Array:
	var out: Array = []
	var sources: Dictionary = e.get("sources", {}) if e.get("sources") is Dictionary else {}
	for address: Variant in sources:
		var s: Dictionary = sources[address] if sources[address] is Dictionary else {}
		for l: Variant in (s.get("lines", []) as Array):
			if l is Dictionary:
				var line := (l as Dictionary).duplicate()
				line["source"] = String(address)
				line["title"] = String(s.get("title", ""))
				out.append(line)
	return out


## What entry [param e] holds, in a line: "212 lines, 18 min, from 3 streams".
static func said(e: Dictionary) -> String:
	var lines := lines_of(e)
	var secs := 0.0
	for l: Dictionary in lines:
		secs += float(l["t1"]) - float(l["t0"])
	var n := (e.get("sources", {}) as Dictionary).size() if e.get("sources") is Dictionary else 0
	return "%d line%s, %s, from %d stream%s" % [lines.size(), "" if lines.size() == 1 else "s", Clock.text(secs), n,
		"" if n == 1 else "s"]


## Every actor on the shelf as a script's writer reads them ([member TextTools.actors]): `{name, said, lines}`, [method said]'s
## line and the words of each line in order.
static func told() -> Array:
	var out: Array = []
	for e: Dictionary in shelf.entries():
		var words := PackedStringArray()
		for l: Dictionary in lines_of(e):
			words.append(String(l.get("text", "")))
		out.append({"name": String(e["name"]), "said": said(e), "lines": words})
	return out


## Where [param line]'s piece of its stream is cut (seconds): [constant PAD] wide of it, never past the line said before it
## (`after`, its end) or after it (`before`, its start) where the line carries them.
static func cut_of(line: Dictionary) -> Vector2:
	return Vector2(maxf(maxf(float(line["t0"]) - PAD, float(line.get("after", 0.0))), 0.0),
		minf(float(line["t1"]) + PAD, float(line.get("before", INF))))


## A playable file of [param line] (one of [method lines_of]), its piece of its stream's kept sound cut once beside the shelf
## ([method cut_of]), or in a process that may write nothing there, a file of its own: "" where the stream's sound is not kept.
static func line_sound(line: Dictionary) -> String:
	var from := MediaFeed.kept(String(line.get("source", "")))
	if from.is_empty():
		return ""
	var cut := cut_of(line)
	var t0 := cut.x
	var t1 := cut.y
	var to := Library.shelf(SHELF).path_join(".heard").path_join("%s-%d-%d.wav" % [MediaFeed.key_of(String(line["source"])),
		roundi(t0 * 100.0), roundi(t1 * 100.0)])
	if FileAccess.file_exists(to):
		return to
	# (a piece is made from the recording, so the show's process, which keeps what it makes, cuts one as the author's does)
	if not Library.writable() and not Files.made_writable():
		to = OS.get_temp_dir().path_join("ghost-line-" + to.get_file())
		if FileAccess.file_exists(to):
			return to
	var piece := wav_piece(from, t0, t1)
	if piece.is_empty():
		return ""
	return to if Files.write_bytes(to, piece).is_empty() else ""


## How many of a recording's lines its level is heard from, how much of each (seconds), and how sparsely (a sample in this many).
const LEVEL_LINES := 24
const LEVEL_OF := 1.2
const LEVEL_EVERY := 6
## A stretch of a line this far under its loudest (dB) is a rest, and no part of how loud it is said.
const LEVEL_REST := 25.0


## How loud a recording is usually spoken in (dBFS), by the [param lines] of one stream's: the middle one of a spread of them, so
## its own loud and quiet lines stay so when it is brought to another level. 0 where its sound is not kept. Heard once; for a
## worker.
static func level_of(lines: Array) -> float:
	var from := MediaFeed.kept(String((lines[0] as Dictionary).get("source", ""))) if not lines.is_empty() else ""
	if from.is_empty():
		return 0.0
	var known := "%s %d %d" % [from, FileAccess.get_modified_time(from), lines.size()]
	_levels_lock.lock()
	var has: Variant = _levels.get(known)
	_levels_lock.unlock()
	if has != null:
		return float(has)
	var heard := PackedFloat32Array()
	for i in range(0, lines.size(), maxi(1, lines.size() / LEVEL_LINES)):
		var l: Dictionary = lines[i]
		var piece := wav_piece(from, float(l["t0"]), minf(float(l["t1"]), float(l["t0"]) + LEVEL_OF))
		var level := _loudness(piece)
		if level > -90.0:
			heard.append(level)
	heard.sort()
	var out := heard[heard.size() / 2] if not heard.is_empty() else 0.0
	_levels_lock.lock()
	_levels[known] = out
	_levels_lock.unlock()
	return out

static var _levels_lock := Mutex.new()
static var _levels := {}             # a recording's file, when it was written and how many lines -> its level


# How loud 16-bit WAV [param piece] is where it is spoken in (dBFS).
static func _loudness(piece: PackedByteArray) -> float:
	if piece.size() < 64:
		return -120.0
	var channels := maxi(piece.decode_u16(22), 1)
	var at := 20 + piece.decode_u32(16) + 8
	var frame := maxi(piece.decode_u32(24) / 50, 1)
	var means := PackedFloat32Array()
	for f in (piece.size() - at) / (2 * channels * frame):
		var sum := 0.0
		var n := 0
		for i in range(0, frame, LEVEL_EVERY):
			var v := 0.0
			for c in channels:
				v += piece.decode_s16(at + ((f * frame + i) * channels + c) * 2)
			v /= 32768.0 * channels
			sum += v * v
			n += 1
		means.append(sum / n)
	if means.is_empty():
		return -120.0
	var most := means.duplicate()
	most.sort()
	var least := most[most.size() - 1] * db_to_linear(-LEVEL_REST) * db_to_linear(-LEVEL_REST)
	var all := 0.0
	var spoken := 0
	for m in means:
		if m >= least:
			all += m
			spoken += 1
	return linear_to_db(sqrt(all / maxi(spoken, 1)) + 1e-6)


## The sound of the WAV at [param path] from [param t0] to [param t1] seconds, as a WAV of its own; empty where it is no PCM WAV.
static func wav_piece(path: String, t0: float, t1: float) -> PackedByteArray:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "RIFF":
		return PackedByteArray()
	f.get_32()
	if f.get_buffer(4).get_string_from_ascii() != "WAVE":
		return PackedByteArray()
	var fmt := PackedByteArray()
	var data_at := -1
	var data_size := 0
	while f.get_position() + 8 <= f.get_length():
		var id := f.get_buffer(4).get_string_from_ascii()
		var size := f.get_32()
		if id == "fmt ":
			fmt = f.get_buffer(size)
		elif id == "data":
			data_at = f.get_position()
			data_size = size
			break
		else:
			f.seek(f.get_position() + size + (size % 2))
	if fmt.size() < 16 or data_at < 0:
		return PackedByteArray()
	var rate := fmt.decode_u32(4)
	var block := fmt.decode_u16(12)
	var a := clampi(int(t0 * rate) * block, 0, data_size)
	var b := clampi(int(t1 * rate) * block, a, data_size)
	f.seek(data_at + a)
	var pcm := f.get_buffer(b - a)
	var out := PackedByteArray()
	out.append_array("RIFF".to_ascii_buffer())
	var n := PackedByteArray()
	n.resize(4)
	n.encode_u32(0, 4 + 8 + fmt.size() + 8 + pcm.size())
	out.append_array(n)
	out.append_array("WAVEfmt ".to_ascii_buffer())
	n.encode_u32(0, fmt.size())
	out.append_array(n)
	out.append_array(fmt)
	out.append_array("data".to_ascii_buffer())
	n.encode_u32(0, pcm.size())
	out.append_array(n)
	out.append_array(pcm)
	return out
