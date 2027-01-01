extends RefCounted
class_name VersionTake

## VersionTake - the versions of an episode in another language ([Versions]), kept with it: its lines, and a take of each kind,
## said on its own once the written take is kept and every line it needs is there, while nothing is being made and nothing plays
## ([KeptTake]'s rules, whose take it stands on). Nothing for a note with no View card.
##
## A line is written by hand on the card, or asked of the note's writer ([method translate]; rules/voice/translation.md), which is
## asked only for lines there are none of: one written is never written over. NEVER ON ITS OWN in a read-only session, a test or a
## probe.
##
## Use: as a [KeptTake], listed beside the episode's steps ([member EpisodeRows.beside]). Test: tests/reading/view_card_check.gd.

## Something was made, stopped or failed: [param line] for the person, "" for nothing to say.
signal ended(line: String)

const RULES := "voice/translation"
## The least time between two looks at what a version's lines are (seconds).
const EVERY := 2.0


## One line of the script: its words as they are shown, what it is known by, who says it, whether an actor's own recording does,
## the language it is said in as it is ("" English), and what is said for it in each other (`{language: words}`).
class Line extends RefCounted:
	var key := ""
	var line := ""
	var who := ""
	var recorded := false
	var speaks := ""
	var said := {}

	func said_in(language: String) -> String:
		return String(said.get(language, ""))

	## Whether there is nothing to say for it in [param language] yet.
	func wants(language: String) -> bool:
		return speaks != language and said_in(language).is_empty()


var reading: ReadingPanel
## The episode that is open, `() -> Episode`; the written take's keeper; and whether anything else is being made, `() -> bool`.
var episode: Callable
var written: KeptTake
var making: Callable
## It could not be looked at (a show playing, a run making), or has more to do: look again.
var waits := false
var _lines: Array[Line] = []
var _lines_of: Array = []         # what [member _lines] was worked out from
var _looking := false
var _looked := 0
var _saying := ""                 # the folder of the episode a version is being said for, "" for none
var _kind := ""
var _stop := {}
var _failed := ""                 # what the last one that failed, or that Stop ended, was to be signed as
var _error := ""                  # why no lines were written, "" for none


func _init(panel: ReadingPanel, opened: Callable, take: KeptTake, works: Callable) -> void:
	reading = panel
	episode = opened
	written = take
	making = works


func _open() -> Episode:
	return episode.call()


## Whether the note has versions at all: its row on the Pipeline card stands only then.
func stands() -> bool:
	return reading != null and reading.view_card() != null and _open() != null


## The script's lines another language may say, in order, each once; as last worked out ([method freshen]).
func lines() -> Array[Line]:
	return _lines


## How many lines version [param id] still wants.
func missing(id: String) -> int:
	var language := Versions.language_of(id)
	var mixed := Versions.kind_of(id) == Versions.MIXED
	return _lines.filter(func(l: Line) -> bool: return l.wants(language) and not (mixed and l.recorded)).size()


## The languages the View card has the episode in, and those of them with lines still to write.
func languages() -> PackedStringArray:
	var card := reading.view_card() if reading != null else null
	return card.languages() if card != null else PackedStringArray()


func unwritten() -> PackedStringArray:
	var out := PackedStringArray()
	for language in languages():
		if missing(Versions.id_of(Versions.WHOLE, language)) > 0:
			out.append(language)
	return out


## The lines worked out again where the script, the voices or what is kept of them changed.
func freshen() -> void:
	var ep := _open()
	if _looking or not stands() or not ep.has("script"):
		return
	var files := {}
	for language in languages():
		files[language] = Versions.file_of(ep.dir, language)
	var now := [ep.dir, EpisodeRows.stamp(ep.file_of("script")),
		files.values().map(func(f: String) -> Variant: return [f, EpisodeRows.stamp(f)]), String(written.state()["sig"])]
	if now == _lines_of:
		return
	_looking = true
	var asked: Array = []
	for ch: Dictionary in reading._build_chunks(reading._reading_body().strip_edges()):
		var cfg := reading._cast.cfg_of(String(ch.get("speaker", "")))
		if not ch.has("still"):
			asked.append([Versions.line_of(ch), String(ch.get("speaker", "")), SampledTake.text_of(ch), cfg.duplicate(true)])
	var got: Variant = await Workers.away(_worked_out.bind(asked, files), "a version's lines")
	_looking = false
	if got is Array and _open() == ep:
		_lines_of = now
		_lines.assign(got as Array)


static func _worked_out(asked: Array, files: Dictionary) -> Array[Line]:
	var kept := {}
	for language: String in files:
		kept[language] = Versions.lines_in(String(files[language]))
	var seen := {}
	var out: Array[Line] = []
	for a: Array in asked:
		var l := Line.new()
		l.line = String(a[0])
		l.key = Versions.key_of(l.line)
		if l.key.is_empty() or seen.has(l.key):
			continue
		seen[l.key] = true
		l.who = String(a[1])
		var cfg: Dictionary = a[3]
		l.recorded = not String(cfg.get("actor", "")).is_empty() and not SampledTake.said_for(cfg, String(a[2])).is_empty()
		l.speaks = Versions.spoken_by(cfg)
		for language: String in kept:
			l.said[language] = String(((kept[language] as Dictionary).get(l.key, {}) as Dictionary).get("said", ""))
		out.append(l)
	return out


## [param said] kept as what is said in [param language] for line [param key], "" to take it back out.
func put(key: String, said: String, language: String) -> void:
	var ep := _open()
	for l in _lines:
		if l.key == key and ep != null and not Settings.is_read_only():
			l.said[language] = said.strip_edges()
			_keep(ep.dir, {key: l}, language)
			ended.emit("")
			return


# [param put_in] (`{key: Line}`) laid over the lines in [param language] kept in the episode at [param dir].
func _keep(dir: String, put_in: Dictionary, language: String) -> void:
	var file := Versions.file_of(dir, language)
	var kept := Versions.lines_in(file)
	for key: String in put_in:
		var l: Line = put_in[key]
		if l.said_in(language).is_empty():
			kept.erase(key)
		else:
			kept[key] = {"line": l.line, "said": l.said_in(language)}
	var err := Versions.keep(file, kept)
	if not err.is_empty():
		ended.emit("The lines could not be kept: " + err)
	_failed = ""


## The lines there are none of asked of the note's writer, with the whole script to read them in: each language's at once.
func translate() -> void:
	if Settings.is_read_only() or translating():
		return
	_error = ""
	for language in unwritten():
		_translate_to(language)


func _translate_to(code: String) -> void:
	var ep := _open()
	var asked := _lines.filter(func(l: Line) -> bool: return l.wants(code))
	if ep == null or asked.is_empty():
		return
	var who := Asking.who("writer")
	var language := String(Versions.LANGUAGES[code]["label"])
	var listed := PackedStringArray()
	for i in asked.size():
		listed.append("%d. (%s) %s" % [i + 1, (asked[i] as Line).who, (asked[i] as Line).line])
	var vars := {"language": language, "script": ep.script(), "lines": "\n".join(listed)}
	var spec := {"kind": "text", "backend": String(who["agent"]), "tier": "best", "role": "writer", "model": String(who["model"]),
		"effort": String(who["effort"]), "label": "%s lines" % language,
		"dir": ep.dir.path_join("jobs").path_join("lines_%s_%d" % [code, int(Time.get_unix_time_from_system())]),
		"system": Rules.say(RULES + ".system", vars), "prompt": Rules.say(RULES + ".prompt", vars)}
	var res: Dictionary = await Asking.jobs().run(_job(ep.dir, code), spec)
	var put_in := {}
	if bool(res.get("ok", false)):
		var got := landed(String(res.get("text", "")), asked.size())
		for i: int in got:
			(asked[i] as Line).said[code] = String(got[i])
			put_in[(asked[i] as Line).key] = asked[i]
	var failed := ""
	if put_in.is_empty():
		failed = String(res.get("error", "")) if not bool(res.get("ok", false)) else "its answer had no lines"
		_error = "in %s: %s" % [language, failed]
	elif DirAccess.dir_exists_absolute(ep.dir):
		_keep(ep.dir, put_in, code)
	ended.emit("The lines were not written in %s: %s." % [language, failed] if not failed.is_empty()
		else "%d line%s written in %s: read them on the View card."
			% [put_in.size(), "" if put_in.size() == 1 else "s", language])


## The lines a writer's [param reply] has, of the [param n] asked: `{which (from 0): its words}`, the empty left out.
static func landed(reply: String, n: int) -> Dictionary:
	var got: Variant = WrittenJson.read(reply)
	var rows: Variant = (got as Dictionary).get("lines") if got is Dictionary else got
	var out := {}
	for r: Variant in rows if rows is Array else []:
		if not r is Dictionary:
			continue
		var i := int(str((r as Dictionary).get("n", 0))) - 1
		var said := String((r as Dictionary)["said"]).strip_edges() if (r as Dictionary).get("said") is String else ""
		if i >= 0 and i < n and not said.is_empty():
			out[i] = said
	return out


func _job(dir: String, language: String) -> String:
	return "%s|lines_%s" % [dir, language]


# The languages being written now.
func _being_written() -> Array:
	return [] if _open() == null else Versions.LANGUAGES.keys().filter(func(l: String) -> bool:
		return Asking.jobs().at_work(_job(_open().dir, l)))


func translating() -> bool:
	return not _being_written().is_empty()


## The first version whose take is not the one its lines make now and could be said, "" for none.
func _due() -> String:
	var ep := _open()
	if not stands() or not bool(written.state()["matches"]) or _lines.is_empty():
		return ""
	var sig := String(written.state()["sig"])
	for id in Versions.ids(Array(languages())):
		if id != Versions.WRITTEN and missing(id) == 0 and reading.version_take(ep.take_file(), id).is_empty() \
				and reading.version_wanted(sig, ep.dir, id).sig != _failed:
			return id
	return ""


## Looked at: the lines worked out, and a version said where one is due and may be.
func look() -> void:
	waits = false
	if not _saying.is_empty() or not stands() or Settings.is_read_only() or Settings.is_probe_launch(OS.get_cmdline_args()):
		return
	waits = true
	if Time.get_ticks_msec() - _looked < int(EVERY * 1000.0):
		return
	_looked = Time.get_ticks_msec()
	freshen()
	if _looking or translating() or bool(making.call()) or Spectrum.transport_playing() or not reading.can_export_take():
		return
	var kind := _due()
	if not kind.is_empty():
		say(kind)
	else:
		waits = not bool(written.state()["matches"])


## Version [param id] said now, and kept with its episode.
func say(id: String) -> void:
	var ep := _open()
	if ep == null or not _saying.is_empty() or Settings.is_read_only():
		return
	_saying = ep.dir
	_kind = id
	_stop = {"stop": false, "why": ""}
	var stopped := _stop
	var of := reading.version_wanted(String(written.state()["sig"]), ep.dir, id)
	var path: String = await reading.render_version(of, stopped)
	_saying = ""
	if bool(stopped.get("stop", false)):
		_failed = of.sig
		ended.emit("")
		return
	var to := Versions.take_of(ep.dir, id)
	var err := "the voice made no take" if path.is_empty() else ""
	if err.is_empty() and (not DirAccess.dir_exists_absolute(ep.dir) or not Files.copy(path, to).is_empty() \
			or not Files.copy(path.get_basename() + ".json", to.get_basename() + ".json").is_empty()):
		err = "it could not be kept"
	if not path.is_empty():
		Files.remove(path)
		Files.remove(path.get_basename() + ".json")
	_failed = of.sig if not err.is_empty() else ""
	if ep == _open():
		ended.emit("%s: %s." % [Versions.label_of(id), err] if not err.is_empty() else "%s is ready to play."
			% Versions.label_of(id))
		reading.follow_view()


func busy() -> bool:
	return _open() != null and (_saying == _open().dir or translating())


func stop() -> void:
	if not _saying.is_empty():
		_stop["stop"] = true
	for language: String in _being_written():
		Asking.jobs().give_up(_job(_open().dir, language))


func allow() -> void:
	_failed = ""
	_error = ""


## Only episode folder [param dir]'s may go on ("" none).
func leave(dir := "") -> void:
	if not _saying.is_empty() and _saying != dir:
		_stop["stop"] = true
	_lines = []
	_lines_of = []


## Whether Generate has it to make: a take due, or lines to ask for where somebody writes them.
func owes() -> bool:
	return stands() and not Settings.is_read_only() and not Settings.is_probe_launch(OS.get_cmdline_args()) \
		and reading.can_export_take() \
			and (not _due().is_empty() or not unwritten().is_empty() and _error.is_empty() and _writes())


func _writes() -> bool:
	return Asking.jobs().closed().is_empty()


func step_redo(_step: String) -> void:
	allow()
	if not unwritten().is_empty() and _writes():
		translate()
		return
	var kind := _due()
	if not kind.is_empty():
		say(kind)


## Where the versions stand, in a sentence: "" where all are ready.
func line() -> String:
	var writing := _being_written()
	if not writing.is_empty():
		return "The %s lines are being written." % " and ".join(PackedStringArray(writing.map(_named)))
	if not _saying.is_empty() and _open() != null and _saying == _open().dir:
		return "%s is being said." % Versions.label_of(_kind)
	if not _error.is_empty():
		return "The lines were not written %s." % _error
	var wants := PackedStringArray()
	for language in unwritten():
		var most := missing(Versions.id_of(Versions.WHOLE, language))
		var least := missing(Versions.id_of(Versions.MIXED, language))
		wants.append("%d of %d lines have no %s yet%s." % [most, _lines.size(), _named(language),
			"" if least == most else ", %d of them recordings" % (most - least)])
	if not wants.is_empty():
		return " ".join(wants)
	if _lines.is_empty():
		return ""
	if not _failed.is_empty():
		return "The last version was not made: Generate tries again."
	return "Said on its own once nothing else is running." if not _due().is_empty() else ""


static func _named(language: String) -> String:
	return String(Versions.LANGUAGES[language]["label"])


## Its row beside the episode's steps.
func step_row(_step: String, r: PipelineRow) -> void:
	var due := _due()
	r.said = line()
	r.state = "running" if busy() else "failed" if not _error.is_empty() or not _failed.is_empty() \
		else "missing" if not due.is_empty() or not unwritten().is_empty() or _lines.is_empty() else "made"
	if r.state == "made":
		r.said = "%d versions" % (Versions.ids(Array(languages())).size() - 1)
	r.wraps = true
	r.tip = Rules.job(RULES, "kept")
	r.open = not busy() and not bool(making.call()) and reading != null and reading.can_export_take()
