extends RefCounted
class_name SampleBank

## SampleBank - an actor's samples: what one person says in recordings, cut into lines, kept in the library for every note (its
## shelf [constant SHELF], an actor a file `{name, sources: {address: {title, lines: [{t0, t1, text}]}}}`, shown on the Dex by
## [SampledActors]). A bank grows from any number of streams: each a Sound card's stream that names the actor ([member
## SoundCard] `actor`), its words heard by Whisper ([method MediaFeed.hear]) and cut where a sentence ends, the voice rests or
## a line grows long ([method cut]) - the lines in the stream's own seconds, its sound the stream's as it is kept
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
## ([method cut_of]): "" where the stream's sound is not kept here or nothing may be written.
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
		return ""
	var piece := wav_piece(from, t0, t1)
	if piece.is_empty():
		return ""
	return to if Files.write_bytes(to, piece).is_empty() else ""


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
