extends DesignChat
class_name SongDesign

## SongDesign - one song composed for an episode (or a note) from words, by the note's Composer ([NoteAgents]): the draft the
## composer works on through its tools ([SongTools]), in a conversation kept in the song's folder (rules/sound/songwriter.md),
## and what a turn leaves - settings that changed and can be played are a new version, made into the song's mix at once
## ([SongBake]: `<folder>/mix.wav`). Generate asks for it in the app's quiet conversation ([method generate]); Refine… is a
## person's own conversation with the composer ([TextRefine]).
##
## THE DRAFT is a composed Sound's settings as JSON ([Composer.score]'s block: `seed`, `tempo`, `key`, `parts` - each its
## `pattern`, `instrument`, `level`, `mute`), with `words`: what is sung, in the marks [Lyrics] reads. A song with no sung line
## is instrumental, in the composer's own form ([method Composer.score]): its length is its tempo's. Every version is kept in
## `<folder>/versions.json`; the one used is the one mixed.
##
## MOVEMENTS: `then`, a list of settings, are movements played after the song's own, end to end in one mix - each a song of its
## own (its tempo, key, parts, words, form), taking what it does not set from the movement before it ([method movements]). A
## part of a later movement is its own part in the mix (`drums_m2`); a voice of one takes the next voice free (`vocal_2`).
##
## One design a folder, held while the app runs ([method at]): a conversation under way outlives the card that showed it.
## Test: tests/music/song_design_unit.gd.

## What the composer is told, a `rules/` name.
const RULES := "sound/songwriter"
## The file of its versions in its folder: `{used, versions: [{settings, at}], mixed}` (`mixed`: the version the mix was made
## from, -1 for none).
const VERSIONS := "versions.json"
## The slowest and fastest a song may be (beats a minute); 0 lets the roll draw it.
const TEMPOS := Vector2(40.0, 220.0)
## The most bars a song's words may ask for.
const BARS_MOST := 400
## The most movements a song has, its own and those of its `then`.
const MOVEMENTS_MOST := 8

## A version was made into the mix: `path` the mix.
signal mixed(path: String)

## What the song is asked to be, in words.
var words := ""

var _bake: SongBake = null
var _making := false
var _again := false              # a version used while a mix was being made: made once it ends

static var _live := {}           # folder -> SongDesign


## The design kept in [param folder], made where none is held yet: asked as [param asked], on the note [param note_title], its
## mixes made by a [SongBake] put under [param host] the first time.
static func at(folder: String, asked: String, note_title: String, host: Node) -> SongDesign:
	var d: SongDesign = _live.get(folder)
	if d == null:
		d = SongDesign.new(folder, asked, note_title)
		_live[folder] = d
	d.words = asked
	if d._bake == null or not is_instance_valid(d._bake):
		d._bake = SongBake.new()
		host.add_child(d._bake)
		d._bake.said.connect(func(t: String) -> void:
			d.doing = t
			d.changed.emit())
		d._bake.done.connect(d._on_done)
	return d


func _init(folder: String, asked: String, note_title := "") -> void:
	words = asked
	title = note_title
	_bind(folder, RULES, func(text: Object) -> Object:
		return Asking.ask("tools", ["song", {"text": text}]), "composer")
	# read once the folder is bound: before it, no version is found and the composer is shown empty settings
	var s := settings()
	draft = JSON.stringify(s, "\t") if not s.is_empty() else ""
	# what the app asked for, kept in the person's conversation before the app's had one of their own
	chat.set_aside(func(t: Dictionary) -> bool: return String(t.get("you", "")) == _make())


# --- its versions ------------------------------------------------------------------------------------

## What is kept in its folder ([constant VERSIONS]).
func kept() -> Dictionary:
	var v: Variant = Files.json(dir.path_join(VERSIONS))
	return v if v is Dictionary else {"used": -1, "versions": [], "mixed": -1}


## Every version's settings, the first first.
func versions() -> Array:
	return (kept().get("versions", []) as Array).map(func(v: Variant) -> Dictionary:
		return (v as Dictionary).get("settings", {}) if v is Dictionary else {})


## The version used, -1 for none.
func used() -> int:
	return mini(int(kept().get("used", -1)), versions().size() - 1)


## The settings of the version used, {} for none.
func settings() -> Dictionary:
	var i := used()
	return (versions()[i] as Dictionary).duplicate(true) if i >= 0 else {}


## The mix as made: its path where it is there and made from the version used, "" otherwise.
func mix() -> String:
	var path := SongBake.mix_of(dir)
	return path if FileAccess.file_exists(path) and int(kept().get("mixed", -1)) == used() and used() >= 0 else ""


## Version [param i] used, and made into the mix.
func use(i: int) -> void:
	var k := kept()
	if i < 0 or i >= (k.get("versions", []) as Array).size():
		return
	k["used"] = i
	Files.write_json(dir.path_join(VERSIONS), k)
	draft = JSON.stringify(settings(), "\t")
	make()


func _keep_version(s: Dictionary) -> int:
	var k := kept()
	var vs: Array = k.get("versions", [])
	vs.append({"settings": s, "at": int(Time.get_unix_time_from_system())})
	k["versions"] = vs
	k["used"] = vs.size() - 1
	Files.write_json(dir.path_join(VERSIONS), k)
	return vs.size() - 1


# --- the composer's turns ----------------------------------------------------------------------------

## What the app asks the composer for: the song made from its words.
func _make() -> String:
	return Rules.say(RULES + ".make", {"words": words})


## What the composer is told it works on: the system prompt's names (rules/sound/songwriter.md).
func about() -> Dictionary:
	return {"title": title, "words": words, "parts": _rows(SongParts.PARTS), "patterns": _patterns(),
		"instruments": _instruments(), "keys": ", ".join(keys()), "slowest": "%d" % int(TEMPOS.x),
		"fastest": "%d" % int(TEMPOS.y), "sections": _rows(SongParts.SECTIONS)}


static func _rows(rows: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in rows:
		out.append({"key": k, "label": Registry.label(rows, k), "blurb": Registry.blurb(rows, k)})
	return out


static func _patterns() -> Array:
	var out: Array = []
	for k: Variant in SongParts.PATTERNS:
		var row: Dictionary = SongParts.PATTERNS[k]
		out.append({"key": k, "part": String(row.get("part", "")), "blurb": String(row.get("blurb", ""))})
	return out


static func _instruments() -> Array:
	var out: Array = []
	for k: Variant in Instruments.ROWS:
		var row: Dictionary = Instruments.ROWS[k]
		out.append({"key": k, "parts": ", ".join(row.get("parts", [])), "blurb": String(row.get("blurb", ""))})
	return out


## Every key a song may be in: "D minor", "F# lydian"...
static func keys() -> PackedStringArray:
	var out := PackedStringArray()
	for w: Variant in SongCode.WORDS:
		if String(w).contains(" "):
			out.append(String(w))
	return out


## Whether a turn is under way, or a version is being made into the mix.
func busy() -> bool:
	return super() or _making or (_bake != null and is_instance_valid(_bake) and _bake.busy())


## The song made from its words by the composer [param pick] (`{agent, model, effort}`), asked by the app in its quiet
## conversation. "" once begun, else why not.
func generate(pick: Dictionary) -> String:
	error = ""
	var why := ask(_make(), pick, "made from its words")
	if not why.is_empty():
		error = why
		changed.emit()
	return why


## The turn that ended landed: what it went wrong with, and its draft, where it changed and can be played, a new version made
## into the mix.
func _land() -> void:
	var last := last_turn()
	if not String(last.get("error", "")).is_empty():
		error = String(last["error"])
	var v := keep_draft()
	if v >= 0:
		make()


## The draft as a new version, where it changed and can be played: its index, -1 for none kept ([member error] says why, where
## something was wrong).
func keep_draft() -> int:
	var j := JSON.new()
	var p: Variant = j.data if not draft.strip_edges().is_empty() and j.parse(draft) == OK else null
	if not (p is Dictionary):
		if not draft.strip_edges().is_empty():
			error = "the song the composer left is not valid JSON"
		return -1
	var why := problem(p)
	if not why.is_empty():
		error = why
		return -1
	if JSON.stringify(p) == JSON.stringify(settings()):
		return -1
	error = ""
	return _keep_version(p)


# --- the mix -----------------------------------------------------------------------------------------

## Whose hosts make the mix and sing its lines (a live Test sings through the same voice host).
func bake() -> SongBake:
	return _bake if _bake != null and is_instance_valid(_bake) else null


## The version used made into the mix: its lines sung, its parts rendered. Asked while a mix is being made, it is made once that
## one ends.
func make() -> void:
	var s := settings()
	if s.is_empty() or _bake == null or not is_instance_valid(_bake):
		return
	if _bake.busy():
		_again = true
		return
	_again = false
	_making = true
	doing = "making the song"
	changed.emit()
	var k := kept()
	k["mixed"] = -1
	Files.write_json(dir.path_join(VERSIONS), k)
	_bake.bake(score_of(s), dir)


func _on_done(job: String, ok: bool, path: String, why: String) -> void:
	if job != "bake" and job != "render":
		return
	_making = false
	doing = ""
	if _again:
		make()
		return
	if ok:
		var k := kept()
		k["mixed"] = used()
		Files.write_json(dir.path_join(VERSIONS), k)
		mixed.emit(path)
	else:
		error = why
	changed.emit()


## The stop of what is under way: the turn and the mix.
func stop_all() -> void:
	stop()
	if _bake != null and is_instance_valid(_bake):
		_bake.stop()
	_making = false
	_again = false


# --- what settings make ------------------------------------------------------------------------------

## The score [param s] makes ([method Composer.score]): its `words` sung, or its instrumental sections played; its movements
## ([method movements]) one after another.
static func score_of(s: Dictionary) -> Dictionary:
	var scores: Array = []
	for m: Dictionary in movements(s):
		var block := m.duplicate(true)
		var sung := String(block.get("words", ""))
		block.erase("words")
		# (words that sing nothing but give a form are played in it: [method Lyrics.played])
		var form := Lyrics.played(sung)
		if not form.is_empty():
			block["played"] = form
		scores.append(Composer.score(block, {"lyrics": Lyrics.parse(sung), "reference": {}, "voices": Singers.kept()}))
	return scores[0] if scores.size() == 1 else joined(scores)


## Settings [param s] as its movements, in order: its own (without `then`), then each of `then` over the one before it -
## what a movement sets is its, the rest the one before's (its `parts` whole where it sets them).
static func movements(s: Dictionary) -> Array:
	var first := s.duplicate(true)
	first.erase("then")
	var out: Array = [first]
	var then: Variant = s.get("then")
	if then is Array:
		for m: Variant in then:
			if m is Dictionary:
				var next: Dictionary = (out.back() as Dictionary).duplicate(true)
				# (a movement is its own song: its words are its own, none where it says none)
				next.erase("words")
				next.erase("seed")
				next.merge((m as Dictionary).duplicate(true), true)
				next.erase("then")
				out.append(next)
	return out


## Scores [param scores] played one after another as one score: each starts where the one before's last bar ends, its bars and
## sections after the one before's, its parts and voices its own (a later one's keys made apart). `movements` says where each
## starts (`at` s, `bar`) and its tempo and key; `beat_times` every beat, as each movement's own tempo lays them.
static func joined(scores: Array) -> Dictionary:
	var out: Dictionary = (scores[0] as Dictionary).duplicate(true)
	var meter := int(out.get("meter", Composer.METER))
	out["parts"] = []
	out["voices"] = []
	out["sections"] = []
	out["chords"] = []
	out["kicks"] = []
	var moves: Array = []
	var beats: Array = []
	var voices_free: Array = SongParts.voice_keys().duplicate()
	var at := 0.0
	var bar := 0
	for i in scores.size():
		var sc: Dictionary = scores[i]
		var beat := float(sc.get("beat", 0.5))
		var start := float(sc.get("start", 0.0))
		var bars := int(sc.get("bars", 0))
		moves.append({"at": at, "bar": bar, "tempo": sc.get("tempo", 0.0), "key": sc.get("key", {})})
		for k in bars * int(sc.get("meter", meter)):
			beats.append(at + start + k * beat)
		for sec: Dictionary in sc.get("sections", []):
			var d := sec.duplicate(true)
			d["start"] = float(d.get("start", 0.0)) + at
			d["bar"] = int(d.get("bar", 0)) + bar
			d["movement"] = i
			if i > 0:
				d["parts"] = (d.get("parts", []) as Array).map(func(k: Variant) -> String: return _apart(String(k), i))
			(out["sections"] as Array).append(d)
		for c: Dictionary in sc.get("chords", []):
			var d := c.duplicate(true)
			d["bar"] = int(d.get("bar", 0)) + bar
			(out["chords"] as Array).append(d)
		for t: Variant in sc.get("kicks", []):
			(out["kicks"] as Array).append(float(t) + at)
		for p: Dictionary in sc.get("parts", []):
			var d := p.duplicate(true)
			d["key"] = _apart(String(d["key"]), i)
			d["notes"] = (d.get("notes", []) as Array).map(func(n: Dictionary) -> Dictionary:
				return n.merged({"t": float(n["t"]) + at}, true))
			(out["parts"] as Array).append(d)
		for v: Dictionary in sc.get("voices", []):
			if voices_free.is_empty():
				continue
			var d := v.duplicate(true)
			var own := String(d["key"])
			d["key"] = own if voices_free.has(own) else String(voices_free[0])
			voices_free.erase(d["key"])
			d["phrases"] = (d.get("phrases", []) as Array).map(func(ph: Dictionary) -> Dictionary:
				return ph.merged({"at": float(ph["at"]) + at}, true))
			(out["voices"] as Array).append(d)
		var ends := start + bars * int(sc.get("meter", meter)) * beat
		if i == scores.size() - 1:
			out["length"] = at + float(sc.get("length", ends))
		at += ends
		bar += bars
	out["bars"] = bar
	out["movements"] = moves
	out["beat_times"] = beats
	return out


# Part key [param key] of movement [param i], apart from every other movement's.
static func _apart(key: String, i: int) -> String:
	return key if i == 0 or SongParts.is_voice(key) else "%s_m%d" % [key, i + 1]


## Why [param p] cannot be a song's settings, "" when it can: each of its movements ([method movements]) checked.
static func problem(p: Dictionary) -> String:
	if p.has("then") and not (p["then"] is Array and (p["then"] as Array).all(func(m: Variant) -> bool: return m is Dictionary)):
		return "`then` is a list of movements, each an object of the settings it changes"
	var moves := movements(p)
	if moves.size() > MOVEMENTS_MOST:
		return "a song has at most %d movements" % MOVEMENTS_MOST
	var voiced := 0
	for i in moves.size():
		var why := _problem_of(moves[i])
		if not why.is_empty():
			return why if moves.size() == 1 else "movement %d: %s" % [i + 1, why]
		if not String((moves[i] as Dictionary).get("words", "")).strip_edges().is_empty():
			voiced += 1
	if voiced > 1 and voiced > SongParts.voice_keys().size():
		return "more movements sing than a song has voices"
	var bars := 0
	for s: Variant in score_of(p).get("sections", []):
		bars = maxi(bars, int((s as Dictionary).get("bar", 0)) + int((s as Dictionary).get("bars", 0)))
	if bars > BARS_MOST:
		return "the song is %d bars; a song is at most %d" % [bars, BARS_MOST]
	return ""


static func _problem_of(p: Dictionary) -> String:
	if p.has("words") and not (p["words"] is String):
		return "`words` is the text sung (or only instrumental marks), a string"
	var tempo := float(p.get("tempo", 0.0))
	if tempo != 0.0 and (tempo < TEMPOS.x or tempo > TEMPOS.y):
		return "a tempo is %d to %d beats a minute (0 lets the roll draw it)" % [int(TEMPOS.x), int(TEMPOS.y)]
	var key := String(p.get("key", ""))
	if not key.is_empty() and not keys().has(key):
		return "the key \"%s\" is none a song may be in: a tonic and a mode, as \"D minor\" or \"F# lydian\"" % key
	var parts: Variant = p.get("parts")
	if not (parts is Dictionary) or (parts as Dictionary).is_empty():
		return "the song has no parts"
	for k: Variant in parts:
		var kind := SongParts.kind_of(String(k))
		if not SongParts.PARTS.has(kind):
			return "\"%s\" is no part a song has: %s, or a copy of one (\"guitar_2\")" % [k, ", ".join(SongParts.PARTS.keys())]
		var cfg: Variant = (parts as Dictionary)[k]
		if not (cfg is Dictionary):
			return "the part \"%s\" is an object of its settings" % k
		if SongParts.is_voice(String(k)):
			continue
		var pattern := String((cfg as Dictionary).get("pattern", ""))
		if not pattern.is_empty() and String(Registry.field(SongParts.PATTERNS, pattern, "part", "")) != kind:
			return "\"%s\" is no pattern the %s plays" % [pattern, kind]
		var inst := String((cfg as Dictionary).get("instrument", ""))
		if not inst.is_empty() and not Instruments.for_part(kind).has(inst):
			return "\"%s\" is no instrument the %s plays" % [inst, kind]
	return ""


## What [param p] makes, said in words for the composer: its tempo, key and length, each section with the parts playing in
## it, each part's pattern, instrument and level, and its first chords.
static func told(p: Dictionary) -> String:
	var s := score_of(p)
	var key: Dictionary = s.get("key", {})
	var lines := PackedStringArray()
	lines.append("%d beats a minute, %s, %s long (%d bars)" % [roundi(float(s.get("tempo", 0.0))),
		MusicTheory.key_name(int(key.get("tonic", 0)), String(key.get("scale", "major"))),
			Clock.text(float(s.get("length", 0.0))),
		int(s.get("bars", 0))])
	var moves: Array = s.get("movements", [])
	if moves.size() > 1:
		lines.append("movements:")
		for i in moves.size():
			var m: Dictionary = moves[i]
			var mk: Dictionary = m.get("key", {})
			lines.append("- %d from %s (bar %d): %d beats a minute, %s" % [i + 1, Clock.text(float(m["at"])), int(m["bar"]) + 1,
				roundi(float(m.get("tempo", 0.0))),
					MusicTheory.key_name(int(mk.get("tonic", 0)), String(mk.get("scale", "major")))])
	lines.append("sections (a part's `sections` names them by the key in brackets):")
	var has := (s.get("parts", []) as Array).map(func(d: Dictionary) -> String: return String(d.get("key", "")))
	if not (s.get("voices", []) as Array).is_empty():
		has.append_array(SongParts.voice_keys())
	for sec: Variant in s.get("sections", []):
		var d: Dictionary = sec
		var playing := (d.get("parts", []) as Array).filter(func(k: Variant) -> bool: return has.has(String(k)))
		lines.append("- %s [%s]%s, bars %d-%d, %s: %s" % [String(d.get("kind", "")), JSON.stringify(d.get("key", "")),
			(" of movement %d" % (int(d["movement"]) + 1)) if d.has("movement") else "", int(d.get("bar", 0)) + 1,
			int(d.get("bar", 0)) + int(d.get("bars", 0)), Clock.text(float(d.get("start", 0.0))),
			", ".join(playing) if not playing.is_empty() else "nothing"])
	lines.append("parts:")
	for part: Variant in s.get("parts", []):
		var d: Dictionary = part
		lines.append("- %s: %s on %s, %d dB%s, %d notes" % [String(d.get("key", "")), String(d.get("pattern", "")),
			String(d.get("instrument_key", "")), roundi(float(d.get("level", 0.0))), ", muted" if bool(d.get("mute", false))
				else "",
			(d.get("notes", []) as Array).size()])
	var voices: Array = s.get("voices", [])
	if not voices.is_empty():
		lines.append("%d voice%s singing" % [voices.size(), "" if voices.size() == 1 else "s"])
	var chords: Array = s.get("chords", [])
	if not chords.is_empty():
		var named := PackedStringArray()
		for c: Variant in chords.slice(0, 8):
			if c is Dictionary:
				named.append(MusicTheory.chord_name(int((c as Dictionary).get("root", 0)),
					String((c as Dictionary).get("quality", ""))))
		lines.append("first chords: " + ", ".join(named))
	return "\n".join(lines)
