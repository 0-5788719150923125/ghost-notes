extends RefCounted
class_name Versions

## Versions - one episode said in more than one language over one picture: which lines of its script another language's reader
## says, where each is laid, and what an upload takes of it. A version is a KIND ([constant KINDS]) in a language ([constant
## LANGUAGES]): the script as written; every line but an actor's own recordings said in the language; or every line.
##
## THE PICTURE IS THE WRITTEN TAKE'S. A version's take is as long as the written one, and each line begins when its written line
## begins ([method laid]): one that runs longer eats the rest after it, and where the rests cannot hold it, it is said a little
## faster ([method hurried]). Its sidecar keeps the written take's `words`, which the show is timed on, and has its own under
## `said`.
##
## The lines are kept with the episode ([method file_of]) by the written line's own words ([method key_of]), so a line changed in
## the script has none until one is written, and the rest stand. A line is written as the script is, its marks and all.
##
## Pure, but for the lines' file. What makes the takes is [VersionTake]; the card is [ViewCard]. Test:
## tests/reading/versions_unit.gd.

const WRITTEN := "written"
const MIXED := "mixed"
const WHOLE := "whole"
## The kinds of version, in the order they are offered. `%s` is the language.
const KINDS := {
	WRITTEN: {"label": "English", "blurb": "The script as it is written."},
	MIXED: {"label": "English and %s",
		"blurb": "An actor's own recordings kept as they are, and every other line said in %s."},
	WHOLE: {"label": "%s", "blurb": "Every line said in %s, in place of an actor's recordings too."},
}
## The languages a line can be said in: the voice that reads each, its readers, and who reads for a man's voice and a woman's.
const LANGUAGES := {
	"es": {"label": "Spanish", "voice": Delivery.KOKORO_SPANISH, "readers": Delivery.KOKORO_SPANISH_READERS,
		"low": "em_alex", "high": "ef_dora"},
	"fr": {"label": "French", "voice": Delivery.KOKORO_FRENCH, "readers": Delivery.KOKORO_FRENCH_READERS,
		"low": "ff_siwis", "high": "ff_siwis"},
}
## The one a note's versions are in until others are added.
const LANGUAGE := "es"

## How late a line may begin before those ahead of it are said faster, and the most faster (a factor of the pace).
const LATE_MOST := 0.45
const FASTEST := 1.18
## What a version's take is made by: raised, every one is made again.
const MAKE := 1
## The longest a subtitle runs (letters) before it is broken, and the shortest it is up (seconds).
const CUE_LETTERS := 64
const CUE_LEAST := 0.8


## What a version is made from: its kind and language, its lines by [method key_of], who reads for each speaker (`{speaker:
## reader}`), and what it is signed as.
class Wanted extends RefCounted:
	var kind := MIXED
	var language := LANGUAGE
	var lines := {}
	var readers := {}
	var sig := ""


## What version [param kind] in [param language] is known by: `es_mixed`, as its take is named; the script as written is
## [constant WRITTEN] in any.
static func id_of(kind: String, language: String) -> String:
	return WRITTEN if kind == WRITTEN else "%s_%s" % [language, kind]


## The kind and the language of the version known by [param id]; WRITTEN's own for one there is none of.
static func kind_of(id: String) -> String:
	return id.get_slice("_", 1) if is_one(id) and id != WRITTEN else WRITTEN


static func language_of(id: String) -> String:
	return id.get_slice("_", 0) if is_one(id) and id != WRITTEN else ""


static func is_one(id: String) -> bool:
	return id == WRITTEN or ids([id.get_slice("_", 0)]).has(id)


## Every version there is in [param languages], the script as written first.
static func ids(languages: Array) -> PackedStringArray:
	var out := PackedStringArray([WRITTEN])
	for language: Variant in languages:
		if LANGUAGES.has(language):
			for kind: String in [MIXED, WHOLE]:
				out.append(id_of(kind, String(language)))
	return out


## The version known by [param id] as a person reads it.
static func label_of(id: String) -> String:
	return _said_of("label", id)


static func blurb_of(id: String) -> String:
	return _said_of("blurb", id)


static func _said_of(what: String, id: String) -> String:
	var language := language_of(id)
	return String((KINDS[kind_of(id)] as Dictionary)[what]).replace("%s",
		String((LANGUAGES[language] as Dictionary)["label"]) if not language.is_empty() else "")


## The file the lines in [param language] of the episode in [param dir] are kept in, and the take of version [param id].
static func file_of(dir: String, language := LANGUAGE) -> String:
	return dir.path_join("lines_%s.json" % language)


static func take_of(dir: String, id: String) -> String:
	return dir.path_join("take_%s.wav" % id)


## What a written line is known by: its letters and digits alone, so a comma moved keeps the line said for it.
static func key_of(line: String) -> String:
	return Manuscript._rx("[^\\p{L}\\p{N}]+").sub(line.to_lower(), " ", true).strip_edges()


## A chunk's words as they are shown.
static func line_of(chunk: Dictionary) -> String:
	var said := PackedStringArray()
	for w: Variant in chunk.get("words", []):
		said.append(String((w as Dictionary).get("text", "")))
	return " ".join(said).strip_edges()


## The lines kept in the file at [param path], `{key: {line, said}}`; {} for none.
static func lines_in(path: String) -> Dictionary:
	var got: Variant = Files.json(path) if FileAccess.file_exists(path) else null
	var out := {}
	if got is Dictionary and (got as Dictionary).get("lines") is Array:
		for l: Variant in (got as Dictionary)["lines"]:
			if l is Dictionary and not String((l as Dictionary).get("said", "")).strip_edges().is_empty():
				out[key_of(String((l as Dictionary).get("line", "")))] = {"line": String((l as Dictionary).get("line", "")),
					"said": String((l as Dictionary)["said"]).strip_edges()}
	return out


## [param lines] (as [method lines_in]) kept at [param path]. "" done.
static func keep(path: String, lines: Dictionary) -> String:
	return Files.write_json(path, {"lines": lines.values()})


## What a take of version [param kind] is signed as: the written take it stands on ([param written]), its lines and its readers.
static func sig_of(written: String, kind: String, language: String, lines: Dictionary, readers: Dictionary) -> String:
	var said := {}
	for k: Variant in lines:
		said[k] = String((lines[k] as Dictionary)["said"])
	return JSON.stringify([written, kind, language, said, readers, MAKE], "", true).sha256_text()


## Voice settings [param cfg] reading [param language]: its pace, its room and all else kept, its reader [param reader], and an
## actor's voice still the actor's.
static func voiced(cfg: Dictionary, language: String, reader: String) -> Dictionary:
	var row: Dictionary = LANGUAGES[language]
	var out := cfg.duplicate(true)
	out["voice"] = String(row["voice"])
	out["speaker"] = maxi((row["readers"] as Array).find(reader), 0)
	out["blend"] = ""
	if not String(out.get("actor", "")).is_empty():
		out["gaps"] = SampledTake.ACTOR
	return out


## The language of [constant LANGUAGES] voice settings [param cfg] read in, "" for none of them.
static func spoken_by(cfg: Dictionary) -> String:
	return Delivery.language_of(cfg).get_slice("-", 0)


## Who reads [param language] for voice settings [param cfg] where nobody is chosen: a man for a man's voice
## ([method Delivery.sings_low]).
static func reader_for(cfg: Dictionary, language: String) -> String:
	var row: Dictionary = LANGUAGES[language]
	return String(row["low"] if Delivery.sings_low(cfg) else row["high"])


## The version's chunks, from the script's own ([param chunks]) with what each came to ([param parts], [method
## ReadingPanel._render_take]'s) and when it is said ([param timed], [method ReadingPanel._line_up]'s `timing`): one kept is
## itself, with its `part`; one said in [param of]'s language is planned from its line by [param ask] and carries its voice
## (`cfg`, by [param cfg_of], [method reader_for]). Each is a sentence of its own, but one over the last, and has the second it is
## to begin on (`on`: its first word's, or for one kept its audio's).
static func chunks(all: Array, parts: Array, timed: Dictionary, of: Wanted, ask: Dictionary, cfg_of: Callable) -> Array:
	var out: Array = []
	var sentence := -1
	for i in all.size():
		var ch: Dictionary = all[i]
		var part: Dictionary = parts[i]
		var over := ReadingJoin.overlaps(ch)
		var cfg: Dictionary = cfg_of.call(String(ch.get("speaker", "")))
		var line: Dictionary = of.lines.get(key_of(line_of(ch)), {})
		var kept := ch.has("still") or line.is_empty() or spoken_by(cfg) == of.language \
			or (of.kind == MIXED and part.has("sampled") and not String(part.get("wav", "")).is_empty())
		if kept:
			var same := ch.duplicate()
			same["part"] = part
			same["on"] = float(timed["starts"][i])
			sentence += 0 if over and sentence >= 0 else 1
			same["words"] = _numbered(ch.get("words", []), sentence)
			out.append(same)
			continue
		var who := String(ch.get("speaker", ""))
		var told := ask.duplicate()
		told["reader"] = who
		told["spoken_in"] = {who: Delivery.language_of(voiced(cfg, of.language, ""))}
		var said: Array = ReadingPlan.make(String(line["said"]), "", told)["chunks"]
		var voice := voiced(cfg, of.language, String(of.readers.get(who, reader_for(cfg, of.language))))
		for k in said.size():
			var c: Dictionary = said[k]
			c["speaker"] = who
			c["cfg"] = voice
			for keep_key: String in ["heard", "near", "fade", "plan_u", "plan_v", "plan_span", "plan_p"]:
				if ch.has(keep_key):
					c[keep_key] = ch[keep_key]
			if k == 0:
				c["on"] = float(timed["words"][i])
				for keep_key: String in ["over", "together", "para_start"]:
					if ch.has(keep_key):
						c[keep_key] = ch[keep_key]
			sentence += 0 if k == 0 and over and sentence >= 0 else 1
			c["words"] = _numbered(c.get("words", []), sentence)
			out.append(c)
	return out


# [param words] as sentence [param n] of the version: copies, since a plan's own are shared.
static func _numbered(words: Array, n: int) -> Array:
	return words.map(func(w: Dictionary) -> Dictionary: return w.merged({"sentence": n}, true))


## When each of [param lines] begins (seconds), laid one after another: `{on (when it is to begin, under 0 to follow the last),
## rest (its own before it), long}`. One that would come in on the last waits it out, with [constant ReadingJoin.REST_LEAST]
## between.
static func laid(lines: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var end := 0.0
	for i in lines.size():
		var l: Dictionary = lines[i]
		var at := ReadingJoin.after(float(l["on"]), end, float(l["rest"])) if i > 0 else maxf(float(l["on"]), 0.0)
		out.append(at)
		end = at + float(l["long"])
	return out


## How much faster each of [param lines] ([method laid]'s, with `said` for one that may be) is said so none begins over
## [constant LATE_MOST] late and the last is over by [param until] seconds: a factor of its pace each, at most [constant FASTEST].
static func hurried(lines: Array, until: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(lines.size())
	out.fill(1.0)
	var at := laid(lines)
	var from := 0
	for i in range(1, lines.size() + 1):
		var over := 0.0
		if i == lines.size():
			over = at[i - 1] + float((lines[i - 1] as Dictionary)["long"]) - until
		else:
			var on := float((lines[i] as Dictionary)["on"])
			if on < 0.0:
				continue
			over = at[i] - on - LATE_MOST
			if at[i] - on < 0.01:
				from = i
				continue
		if over <= 0.0:
			continue
		var long := 0.0
		for k in range(from, i):
			long += float((lines[k] as Dictionary)["long"]) if bool((lines[k] as Dictionary).get("said", false)) else 0.0
		if long <= over:
			continue
		for k in range(from, i):
			if bool((lines[k] as Dictionary).get("said", false)):
				out[k] = maxf(out[k], minf(long / (long - over), FASTEST))
	return out


## Subtitles of [param words] (`[{text, t0, t1, sentence}]`) as an .srt: a sentence at a time, a long one broken at a comma or
## where it is half said, each up until the next or a moment past its last word.
static func srt(words: Array) -> String:
	var cues: Array = []
	var from := 0
	for i in words.size():
		var last := i == words.size() - 1
		if last or int((words[i + 1] as Dictionary).get("sentence", 0)) != int((words[i] as Dictionary).get("sentence", 0)):
			_broken(words, from, i + 1, cues)
			from = i + 1
	var out := ""
	for i in cues.size():
		var c: Array = cues[i]
		var end := maxf(float(c[1]) + 0.25, float(c[0]) + CUE_LEAST)
		if i + 1 < cues.size():
			end = minf(end, float((cues[i + 1] as Array)[0]))
		out += "%d\n%s --> %s\n%s\n\n" % [i + 1, _stamp(float(c[0])), _stamp(end), String(c[2])]
	return out


# Words [param a] to [param b] of [param words] as cues in [param into]: `[t0, t1, text]`.
static func _broken(words: Array, a: int, b: int, into: Array) -> void:
	var text := ""
	for i in range(a, b):
		text += (" " if i > a else "") + String((words[i] as Dictionary)["text"])
	if text.length() <= CUE_LETTERS or b - a < 4:
		into.append([float((words[a] as Dictionary)["t0"]), float((words[b - 1] as Dictionary)["t1"]), text])
		return
	# (the break nearest its middle, a comma's worth more than any other)
	var best := (a + b) / 2
	var least := INF
	var said := 0
	for i in range(a, b - 1):
		var w := String((words[i] as Dictionary)["text"])
		said += w.length() + 1
		var off := absf(float(said) / float(text.length()) - 0.5) - (0.3 if w.right(1) in [",", ";", ":", "."] else 0.0)
		if off < least:
			least = off
			best = i + 1
	_broken(words, a, best, into)
	_broken(words, best, b, into)


static func _stamp(t: float) -> String:
	var ms := int(roundf(maxf(t, 0.0) * 1000.0))
	return "%02d:%02d:%02d,%03d" % [ms / 3600000, ms / 60000 % 60, ms / 1000 % 60, ms % 1000]


## The words a version's subtitles say ([method srt]), all of them in its language: what is heard, but for a recording kept,
## whose line's own words in the language stand over its time. [param said] is the version's words, [param lines] its lines.
static func shown(said: Array, lines: Dictionary) -> Array:
	var out: Array = []
	var from := 0
	for i in said.size():
		if i < said.size() - 1 and int((said[i + 1] as Dictionary)["sentence"]) == int((said[i] as Dictionary)["sentence"]):
			continue
		var run := said.slice(from, i + 1)
		from = i + 1
		var line: Dictionary = lines.get(key_of(line_of({"words": run})), {})
		if line.is_empty():
			out.append_array(run)
			continue
		var words := plain(String(line["said"])).split(" ", false)
		var t0 := float((run[0] as Dictionary)["t0"])
		var long := float((run[-1] as Dictionary)["t1"]) - t0
		for k in words.size():
			out.append({"text": words[k], "sentence": int((run[0] as Dictionary)["sentence"]),
				"t0": t0 + long * float(k) / float(words.size()), "t1": t0 + long * float(k + 1) / float(words.size())})
	return out


## [param line] with its marks taken out: the words alone.
static func plain(line: String) -> String:
	var t := Manuscript._rx("(?s)<!--.*?-->").sub(line, " ", true)
	t = Manuscript._rx("\\[([^\\]]*)\\]\\{[^}]*\\}").sub(t, "$1", true)
	return Manuscript._rx("\\s+").sub(t.replace("*", ""), " ", true).strip_edges()
