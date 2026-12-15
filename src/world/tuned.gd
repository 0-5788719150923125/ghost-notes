extends FacePlay
class_name Tuned

## Tuned - what comes in on a band over show time: open for the seconds of each act that opens it (a storm, `opens`) and under
## every act whose voice is heard through it (its `heard` the row's, its words `from` to `to`), from the act's start to `tail`
## past its last word heard, a stretch begun within `join` of the last carrying it on; the storm brought down while the voice is
## said over it ([BandSound]). Its face draws what is heard as it is heard ([method drawn]): its own output on a scope
## ([SignalScope]), or the band rolling down a waterfall ([Waterfall]), as its row has the one or the other, both from what comes
## in on it ([RadioBand]). Two faces of one set are two things of one band, each open at the same moments.
##
## Test: tests/world/radio_band_unit.gd (a walkie-talkie), tests/world/dispatch_check.gd (a desk's),
## tests/world/dispatch_scope_unit.gd, tests/world/dispatch_spectrum_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"play": {"type": "key", "required": true, "blurb": "Which play it is."},
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "default": "", "blurb": "What it shows and does."},
	"band": {"type": "ref", "to": "bands", "required": true, "blurb": "The band it is tuned to (data/bands/)."},
	"scope": {"type": "ref", "to": "scopes", "default": "", "blurb": "How a scope draws its output (data/scopes/)..."},
	"waterfall": {"type": "ref", "to": "waterfalls", "default": "",
		"blurb": "...or a waterfall rolls its band (data/waterfalls/)."},
	"silent": {"type": "toggle", "default": false, "blurb": "Another thing of the same band is the one heard."},
	"opens": {"type": "key", "default": "static", "blurb": "The kind of act that opens it for its own seconds."},
	"storm": {"type": "key", "default": "popcorn", "blurb": "The storm it opens on where nothing says which ([BandSound])."},
	"bare": {"type": "seconds", "default": 4.0, "blurb": "How long a mark that names no time opens it."},
	"heard": {"type": "key", "default": "receiver", "blurb": "What an act's `heard` says when its voice comes in on it."},
	"tail": {"type": "seconds", "default": 1.2, "blurb": "How long it stays open past a voice's last word."},
	"join": {"type": "seconds", "default": 1.0, "blurb": "A stretch begun within this long of the last one's end carries it on."},
	"under_lead": {"type": "seconds", "default": 0.25,
		"blurb": "How long before a voice's first word the storm is brought down under it..."},
	"under_tail": {"type": "seconds", "default": 0.35, "blurb": "...and how long past its last word it stays down."},
	"look_after": {"type": "seconds", "default": 1.0, "blurb": "How long past a voice's last word the eye stays..."},
	"look_unheard": {"type": "seconds", "default": 3.0, "blurb": "...and how long on one not heard yet."},
	"swells": {"type": "list", "of": {"type": "number"}, "default": [0.08, 0.85, 0.45, 0.03, 1.3],
		"blurb": "How hard its needle is moved: at rest, by the storm, by a voice over it, and how far and how fast it is never still."},
}}

var band: RadioBand
var scope: SignalScope = null
var falls: Waterfall = null
var _given := Given.new()
var _seed := 1
var _open: Array = []
var _open_t0 := PackedFloat32Array()   # each stretch's start and end: what a frame looks it up by
var _open_t1 := PackedFloat32Array()
var _bands := RadioBand.Stretches.new()   # ...and as a row of its band reads them
var _rows_lit: Callable
var _rows_dark: Callable
var _swells := PackedFloat32Array()


func _init(of_row: Dictionary) -> void:
	row = of_row
	band = RadioBand.new(Data.read("bands", String(row["band"])))
	if not String(row["scope"]).is_empty():
		scope = SignalScope.new(Data.read("scopes", String(row["scope"])))
	if not String(row["waterfall"]).is_empty():
		falls = Waterfall.new(Data.read("waterfalls", String(row["waterfall"])))
	_swells = PackedFloat32Array(row["swells"] as Array)
	_hand_rows()


func takes(act: Dictionary) -> bool:
	return String(act["kind"]) == String(row["opens"]) or String(act.get("heard", "")) == String(row["heard"])


## What a note keeps of how it draws: the scope's `mode`, a figure or a sweep.
func kept(name: String, value: Variant) -> void:
	if name == "mode" and scope != null:
		scope.mode = String(value)


func reseed(seed: int) -> void:
	_seed = seed
	take(_given)


## Where it is open, each stretch `{t, t1, kind: "static", storm, seed, under, words}`: `under` where a voice is said over it and
## `words` each word, `[from, to]` in seconds into it - what the live sound plays ([BandSound]). A voice not heard yet keeps it
## open.
func take(given: Given) -> void:
	_given = given
	var heard := String(row["heard"])
	var parts: Array = []
	for n in given.acts.size():
		var a := given.acts[n]
		var from := given.at[n]
		var number := hash([_seed, given.i[n]])
		if String(a["kind"]) == String(row["opens"]):
			parts.append({"t": from, "t1": from + float(a["len"]) / given.sp[n], "storm": String(a["storm"]), "seed": number,
				"words": []})
		elif String(a.get("heard", "")) == heard:
			var words: Array = []
			for w in range(int(a["from"]), int(a["to"])):
				var said := given.word_from(w)
				var done := given.word_to(w)
				if said == INF or done == INF:
					words = []
					break
				words.append([said, done])
			var until := float((words.back() as Array)[1]) + float(row["tail"]) if not words.is_empty() else INF
			parts.append({"t": from, "t1": until, "storm": String(a.get("storm", row["storm"])), "seed": number, "words": words})
	parts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	_open = []
	for p: Dictionary in parts:
		var o: Dictionary = _open.back() if not _open.is_empty() else {}
		if o.is_empty() or float(p["t"]) > float(o["t1"]) + float(row["join"]):
			o = {"t": float(p["t"]), "t1": float(p["t1"]), "kind": "static", "storm": String(p["storm"]), "seed": int(p["seed"]),
				"under": [], "words": [], "all_round": true}
			_open.append(o)
		o["t1"] = maxf(float(o["t1"]), float(p["t1"]))
		var words: Array = p["words"]
		if words.is_empty():
			continue
		var t := float(o["t"])
		(o["under"] as Array).append([float((words[0] as Array)[0]) - float(row["under_lead"]) - t,
			float((words.back() as Array)[1]) + float(row["under_tail"]) - t])
		for w: Array in words:
			(o["words"] as Array).append([float(w[0]) - t, float(w[1]) - t])
	_open_t0 = PackedFloat32Array()
	_open_t1 = PackedFloat32Array()
	for o: Dictionary in _open:
		_open_t0.append(float(o["t"]))
		_open_t1.append(float(o["t1"]))
	_bands = RadioBand.Stretches.of(_open)
	_hand_rows()
	if scope != null:
		scope.seed = _seed


## What a waterfall asks for its rows ([method RadioBand.rows]), with the power up and down: made as where it is open changes.
func _hand_rows() -> void:
	if falls == null:
		return
	var every := 1.0 / falls.rate
	_rows_lit = band.rows(_bands, true, every)
	_rows_dark = band.rows(_bands, false, every)


func stretches() -> Array:
	return _open


func heard(_until: float) -> Array:
	return _open if not bool(row["silent"]) else []


## How open it is at [param t]: `{storm, level, voice}` - how hard the storm is, and how hard a voice said over it moves the
## needle and the trace - {} for none.
func storm_at(t: float) -> Dictionary:
	for n in _open_t0.size():
		if _open_t0[n] <= t and t < _open_t1[n]:
			var o: Dictionary = _open[n]
			return {"storm": String(o["storm"]), "level": BandSound.receiver_level(o, t - _open_t0[n]),
				"voice": BandSound.voice_level(o, t - _open_t0[n])}
	return {}


## Its needle: the storm, swelling in a word said over it, never quite still.
func shown(t: float) -> Told:
	var out := Told.new()
	if scope == null:
		return out
	var level := 0.0
	var voice := 0.0
	for n in _open_t0.size():
		if _open_t0[n] <= t and t < _open_t1[n]:
			level = BandSound.receiver_level(_open[n], t - _open_t0[n])
			voice = BandSound.voice_level(_open[n], t - _open_t0[n])
			break
	out.powered["signal"] = clampf(_swells[0] + level * _swells[1] + voice * _swells[2] + _swells[3] * sin(t * _swells[4]), 0.0,
		1.0)
	return out


## Its face this frame: the scope traced off its own output, as much of it as is let through, worked out on a worker (a render
## waits for it); or the waterfall's rows made from the heard audio's bands as show time passes them, each kept where its voice is
## on it now or was as the row due began; dark with no power.
func drawn(now: Frame) -> Dictionary:
	var lit := now.power > 0.5
	if scope != null:
		return scope.shown() if scope.tick(now.t, band.source(now.t, _open, now.heard, lit, now.share), now.waits) else {}
	var bands := now.heard.bands if now.heard != null else PackedFloat32Array()
	var voiced := band.heard_on(_bands, now.t) > 0.0 or band.heard_on(_bands, now.t - 1.0 / falls.rate) > 0.0
	if not falls.tick(now.t, _rows_lit if lit else _rows_dark, bands, voiced and not bands.is_empty()):
		return {}
	return {"fall": falls.texture, "newest": falls.newest(), "lit": 1.0 if now.power >= 0.5 else 0.0,
		"line": SignalScope.across(falls.trace)}


## Turned on, it is looked at until the last word said over it is heard, and a little.
func look(i: int, look: Dictionary) -> void:
	var n := _given.i.find(i)
	if n < 0 or String(_given.acts[n]["kind"]) != String(row["heard"]):
		return
	var said := _given.word_to(int(_given.acts[n]["to"]) - 1)
	look["t1"] = (said if said < INF else float(look["t0"]) + float(row["look_unheard"])) + float(row["look_after"])


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this play answers ([ScriptWalk]).
const MARKS := {"static": "mark_static"}


## What a script has left it as it is walked ([method ScriptWalk.of]): the storm it last opened on.
class Marks extends RefCounted:
	var storm: String = "popcorn"


static func walk_state(_c: ScriptWalk) -> Marks:
	return Marks.new()


## How long the voice waits for a storm of [param arg] (`5`, `5, surf`, `5, surf, unwatched`; [param bare] where it names no
## time), which storm it is, and whether it is [constant ScriptWalk.UNWATCHED]: heard with the camera left where it is.
static func static_of(arg: String, bare := 4.0) -> Dictionary:
	var secs := bare
	var kind := "popcorn"
	var unwatched := false
	for p in arg.split(",", false):
		var s := String(p).strip_edges().to_lower()
		if s.is_valid_float():
			secs = clampf(float(s), 0.5, 60.0)
		elif BandSound.STORMS.has(s):
			kind = s
		elif s == ScriptWalk.UNWATCHED:
			unwatched = true
	return {"secs": secs, "kind": kind, ScriptWalk.UNWATCHED: unwatched}


## A paragraph heard through it ([method ScriptWalk.on_para]): it opens under the words, on the storm last set.
static func before_said(c: ScriptWalk, _who: String, heard_as: String, text: String) -> void:
	if heard_as != ScriptWalk.RECEIVER:
		return
	var words := WordMatch.words(text).size()
	c.act(c.spoken.size(), {"kind": "receiver", "heard": ScriptWalk.RECEIVER, "storm": (c.of(key_in(c, "band")) as Marks).storm,
		"from": c.spoken.size(), "to": c.spoken.size() + words}, 0.0, 0.0)


## The `static` mark ([ScriptWalk]).
static func mark_static(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var told := static_of(String(blk["arg"]))
	(c.of(key_in(c, "band")) as Marks).storm = String(told["kind"])
	c.act(c.spoken.size(), {"kind": "static", "storm": told["kind"], ScriptWalk.UNWATCHED: bool(told[ScriptWalk.UNWATCHED])},
		float(told["secs"]), float(told["secs"]))
