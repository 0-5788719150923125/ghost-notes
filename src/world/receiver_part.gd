extends FormatPart
class_name ReceiverPart

## ReceiverPart - a shortwave receiver over show time : open in its storms (each `static` act, `storm`
## for its seconds) and under every act whose voice is heard through it (its `heard` the setting's, its words `from` to `to`),
## from the act's start to `tail` past its last word heard, a stretch begun within `join` of the last carrying it on; the storm
## brought down while the voice is said over it ([ReceiverSound]). The format hands it the desk's seed and when each word is said
## ([method build]); it says how open it is ([method storm_at]: the needle's), plays its own stretches ([method stretches]) and
## draws its scope - its own output, a voice's real waveform off the heard audio ([SignalScope]) - and the software radio's screen
## ([Waterfall]) each frame ([method tick]), both from what comes in on its band ([RadioBand]).
##
## Test: tests/world/radio_band_unit.gd (a walkie-talkie), tests/legacy/bespoke/dispatch_check.gd (a desk's receiver),
## tests/legacy/bespoke/dispatch_scope_unit.gd, tests/legacy/bespoke/dispatch_spectrum_unit.gd.

const FIELDS := {
	"role": {"label": "Role", "type": "ref", "to": "roles", "default": "receiver",
		"blurb": "What its thing plays in the set: the scope's glass is its face `scope` ([method Format.where])."},
	"sdr_role": {"label": "SDR's role", "type": "ref", "to": "roles", "default": "sdr",
		"blurb": "What the SDR screen standing on it plays in the set: its glass is that thing's face `screen`."},
	"heard": {"label": "Heard through it", "type": "text", "default": "receiver",
		"blurb": "What an act's `heard` says when its voice comes in on the receiver."},
	"voiced": {"label": "Voiced acts", "type": "list", "of": {"type": "key"}, "default": ["type", "receiver", "session"],
		"blurb": "The kinds of act whose voice can come in on it."},
	"tail": {"label": "Open after", "type": "seconds", "default": 1.2,
		"blurb": "How long it stays open past a voice's last word."},
	"join": {"label": "Carried on", "type": "seconds", "default": 1.0,
		"blurb": "A stretch begun within this long of the last one's end carries it on."},
	"under_lead": {"label": "Under from", "type": "seconds", "default": 0.25,
		"blurb": "How long before a voice's first word the storm is brought down under it."},
	"under_tail": {"label": "Under until", "type": "seconds", "default": 0.35,
		"blurb": "How long past a voice's last word the storm stays down."},
	"band": {"label": "Band", "type": "ref", "to": "bands", "default": "shortwave",
		"blurb": "The band it is tuned to (data/bands/)."},
	"scope": {"label": "Scope", "type": "ref", "to": "scopes", "default": "receiver",
		"blurb": "How its scope draws its output (data/scopes/)."},
	"scope_face": {"label": "Scope's glass", "type": "ref", "to": "faces", "default": "receiver_scope",
		"blurb": "The face that draws it (data/faces/)."},
	"waterfall": {"label": "Waterfall", "type": "ref", "to": "waterfalls", "default": "radio_band",
		"blurb": "How the SDR's screen rolls its band (data/waterfalls/)."},
	"sdr_face": {"label": "SDR's glass", "type": "ref", "to": "faces", "default": "radio_waterfall",
		"blurb": "The face that draws it (data/faces/)."},
	"ink": {"label": "Trace", "type": "color", "default": "#49ff60", "blurb": "The scope's trace as its glass is made for it."},
	"trace": {"label": "Trace kept", "type": "map", "fields": MakeDress.TOLD, "default": {},
		"blurb": "The color of what a note keeps that its scope's trace is drawn in (none: `ink`)."},
	"draws": {"label": "Scope kept", "type": "map", "fields": MakeDress.TOLD, "default": {},
		"blurb": "What a note keeps of how its scope draws, `figure` or `sweep` (none: as it is made)."},
	"glass": {"label": "Glass", "type": "color", "default": "#010502",
		"blurb": "...and the glass, tinted with whatever trace it is given."},
}
## How long past a voice's last word an act heard through it is looked at, and how long one not heard yet is (s).
const LOOK_AFTER := 1.0
const LOOK_UNHEARD := 3.0

var _open: Array = []
var _open_t0 := PackedFloat32Array()   # each stretch's start and end ([method build]): what a frame looks it up by
var _open_t1 := PackedFloat32Array()
var _bands := RadioBand.Stretches.new()   # ...and as a row of its band reads them
var _band: RadioBand
var _scope: SignalScope
var _scope_m: ShaderMaterial = null
var _sdr: Waterfall
var _rows_lit: Callable
var _rows_dark: Callable
var _scope_face: Faces.Shown
var _sdr_face: Faces.Shown


func mount(_st: SubViewport) -> void:
	_scope_face = Faces.shown(self, Data.read("faces", String(setting("scope_face"))))
	_sdr_face = Faces.shown(self, Data.read("faces", String(setting("sdr_face"))))


## The scope's glass and the SDR screen's (null before it is mounted).
func scope_texture() -> Texture2D:
	return _scope_face.texture() if _scope_face != null else null


func sdr_texture() -> Texture2D:
	return _sdr_face.texture() if _sdr_face != null else null


## What a note keeps of the set's things handed on ([LaidTopPart]): its scope drawn as they say (`trace`, `draws`).
func took_makes(makes: Dictionary) -> void:
	var trace: Dictionary = setting("trace")
	var draws: Dictionary = setting("draws")
	if not trace.is_empty() and not draws.is_empty():
		set_ink(Color.html(String(MakeDress.told(trace, makes))), String(MakeDress.told(draws, makes)))


## The scope's trace drawn in [param ink] (its glass tinted with it, [method Glass.tinted]) and how ([param mode]: `figure` or
## `sweep`).
func set_ink(ink: Color, mode: String) -> void:
	_take_settings()
	_scope.mode = mode
	if _scope_face != null:
		_scope_face.fill({"ink": "#" + ink.to_html(), "glass": "#"
			+ Glass.tinted(Color.html(String(setting("glass"))), Color.html(String(setting("ink"))), ink).to_html()})


## Where it is open, made again from the format's acts ([method Format.act_plan]) for desk number [param seed], each word's said
## moments read off [param follower] (the first [param spoken] words the script's): each `static` act for its seconds, and each
## voiced act heard through it from its start to `tail` past its last word (open until its last word is heard), on the storm it
## last opened on; one begun within `join` of the last one's end carries it on, so a static runs straight into the voice and the
## voice out into the next.
func build(seed: int, follower: ReadingFollower, spoken: int) -> void:
	var plan := format.act_plan() if format != null else {}
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var heard := String(setting("heard"))
	var voiced: Array = setting("voiced")
	var tail := float(setting("tail"))
	var parts: Array = []
	for i in acts.size():
		var a: Dictionary = acts[i]
		if t0s[i] == INF:
			continue
		if String(a["kind"]) == "static":
			parts.append({"t": t0s[i], "t1": t0s[i] + float(a["len"]) / sps[i], "storm": String(a["storm"]),
				"seed": hash([seed, i]),
				"words": []})
		elif String(a["kind"]) in voiced and String(a.get("heard", "")) == heard:
			var words: Array = []
			for n in range(int(a["from"]), int(a["to"])):
				var w0 := _said(follower.said0, n) if n < spoken else INF
				var w1 := _said(follower.said1, n) if n < spoken else INF
				if w0 == INF or w1 == INF:
					words = []
					break
				words.append([w0, w1])
			var t1 := float((words.back() as Array)[1]) + tail if not words.is_empty() else INF
			parts.append({"t": t0s[i], "t1": t1, "storm": String(a.get("storm", "popcorn")), "seed": hash([seed, i]),
				"words": words})
	parts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	var join := float(setting("join"))
	var lead := float(setting("under_lead"))
	var trail := float(setting("under_tail"))
	_open = []
	for p: Variant in parts:
		var o: Dictionary = _open.back() if not _open.is_empty() else {}
		if o.is_empty() or float(p["t"]) > float(o["t1"]) + join:
			o = {"t": float(p["t"]), "t1": float(p["t1"]), "kind": "static", "storm": String(p["storm"]), "seed": int(p["seed"]),
				"under": [], "words": []}
			_open.append(o)
		o["t1"] = maxf(float(o["t1"]), float(p["t1"]))
		var words: Array = p["words"]
		if words.is_empty():
			continue
		var t := float(o["t"])
		(o["under"] as Array).append([float((words[0] as Array)[0]) - lead - t, float((words.back() as Array)[1]) + trail - t])
		for w: Variant in words:
			(o["words"] as Array).append([float((w as Array)[0]) - t, float((w as Array)[1]) - t])
	_open_t0 = PackedFloat32Array()
	_open_t1 = PackedFloat32Array()
	for o: Variant in _open:
		_open_t0.append(float(o["t"]))
		_open_t1.append(float(o["t1"]))
	_bands = RadioBand.Stretches.of(_open)
	_take_settings()
	_hand_rows()
	_scope.seed = seed


static func _said(at: PackedFloat32Array, n: int) -> float:
	return INF if n < 0 or n >= at.size() or at[n] == ReadingFollower.NO_TIME else at[n]


## Where it is open, each stretch `{t, t1, kind: "static", storm, seed, under, words}`: `under` where a voice is said over it and
## `words` each word, `[from, to]` in seconds into it - what the live sound plays ([ReceiverSound]).
func stretches() -> Array:
	return _open


## What it is heard doing: its stretches ([method stretches]).
func sounds() -> Array:
	return _open


## How open it is at [param t]: `{storm, level, voice}` - how hard the storm is, and how hard a voice said over it moves the
## needle and the trace - {} for none.
func storm_at(t: float) -> Dictionary:
	for o: Variant in _open:
		if float(o["t"]) <= t and t < float(o["t1"]):
			var u := t - float(o["t"])
			return {"storm": String(o["storm"]), "level": ReceiverSound.receiver_level(o, u),
				"voice": ReceiverSound.voice_level(o, u)}
	return {}


## Its screens at [param t]: the scope traced off its own output and [param heard] (the frame's [AudioFeatures], null none) at
## [param share] of its level, worked out on a worker ([param wait]: a render waits for it); the SDR screen's rows made from the
## heard audio's bands where [param sdr] (an SDR stands on it); both dark with no [param power].
func tick(t: float, heard: AudioFeatures, power: float, share: float, wait: bool, sdr: bool) -> void:
	if not _settings_taken:
		_take_settings()
	var lit := power > 0.5
	if _scope.tick(t, _band.source(t, _open, heard, lit, share), wait):
		_scope_face.fill(_scope.shown())
	if not sdr:
		return
	var bands := heard.bands if heard != null else PackedFloat32Array()
	var every := 1.0 / _sdr.rate
	# (kept where its voice is on it now or was as the row due began: a word's last row with it)
	var voiced := _band.heard_on(_bands, t) > 0.0 or _band.heard_on(_bands, t - every) > 0.0
	if _sdr.tick(t, _rows_lit if lit else _rows_dark, bands, voiced and not bands.is_empty()):
		_sdr_face.fill({"fall": _sdr.texture, "newest": _sdr.newest(), "lit": 1.0 if power >= 0.5 else 0.0,
			"line": SignalScope.across(_sdr.trace)})
		_sdr_face.again()


## Act [param i]'s [param look] as this part works it out ([method AttentionPart.looks_for]): turned on, it is looked at until the
## last word said over it is heard, and a second.
func look_timed(i: int, look: Dictionary) -> void:
	var plan := format.held_plan()
	var a: Dictionary = plan.acts[i]
	if String(a["kind"]) != ScriptWalk.RECEIVER:
		return
	var f: ReadingFollower = format.words_followed().get("follower")
	var n := int(a["to"]) - 1
	var heard := f.said1[n] if f != null and n >= 0 and n < f.said1.size() and f.said1[n] != ReadingFollower.NO_TIME else INF
	look["t1"] = (heard if heard < INF else float(look["t0"]) + LOOK_UNHEARD) + LOOK_AFTER


## The set stood: its glass bound to its thing's face ([Glass]).
func stood(on: Dictionary) -> void:
	_scope_m = Glass.bind(on, String(setting("role")), "scope", scope_texture())
	_sdr_m = Glass.bind(on, String(setting("sdr_role")), "screen", sdr_texture(), true)


## Its glass lit by the grid this frame ([method Format.grid], steady: a tube's glass takes the collapse without strobing).
func advance(features: Variant, _delta: float, _bookend: float) -> void:
	_heard = features as AudioFeatures if features is AudioFeatures else null
	if format == null:
		return
	var t := format.now()
	Glass.power(_scope_m, format.grid(t, false), format.grid_rising(t))


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"static": "mark_static"}
## Static: a bare mark's seconds.
const STATIC_BARE := 4.0
## How long the voice waits for a static of [param arg] (`5`, `5, surf`, `5, surf, unwatched`), which storm it is, and
## whether it is [constant ScriptWalk.UNWATCHED]: heard with the camera left where it is.
static func static_of(arg: String) -> Dictionary:
	var parts := arg.split(",", false)
	var secs := STATIC_BARE
	var kind := "popcorn"
	var unwatched := false
	for p in parts:
		var s := String(p).strip_edges().to_lower()
		if s.is_valid_float():
			secs = clampf(float(s), 0.5, 60.0)
		elif ReceiverSound.STORMS.has(s):
			kind = s
		elif s == ScriptWalk.UNWATCHED:
			unwatched = true
	return {"secs": secs, "kind": kind, ScriptWalk.UNWATCHED: unwatched}


## What a script has left this part as it is walked ([method ScriptWalk.of]).
class Marks extends RefCounted:
	var storm: String = "popcorn"  # the storm the receiver last opened on


static func walk_state(_c: ScriptWalk) -> Marks:
	return Marks.new()


## A paragraph heard through the receiver ([method ScriptWalk.on_para]): it opens under the words, on the storm last set.
static func before_said(c: ScriptWalk, _who: String, heard: String, text: String) -> void:
	if heard != ScriptWalk.RECEIVER:
		return
	var wn := WordMatch.words(text).size()
	c.act(c.spoken.size(), {"kind": "receiver", "heard": ScriptWalk.RECEIVER, "storm": (c.of("receiver") as Marks).storm,
		"from": c.spoken.size(), "to": c.spoken.size() + wn}, 0.0, 0.0)


## The `static` mark ([ScriptWalk]).
static func mark_static(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var m := c.of("receiver") as Marks
	var st := static_of(arg)
	m.storm = String(st["kind"])
	c.act(at, {"kind": "static", "storm": st["kind"], ScriptWalk.UNWATCHED: bool(st[ScriptWalk.UNWATCHED])},
		float(st["secs"]), float(st["secs"]))


var _sdr_m: ShaderMaterial = null
var _heard: AudioFeatures = null     # what the show's own bus heard this frame ([method advance])


## The receiver at [param t]: the scope drawing its own output (as much of it as is let through, `sound_share`),
## the SDR screen's rows made as show time passes them. Hands back what it hears: the storm, swelling in a word said over it,
## never quite still, as much as the grid gives it.
func pose(t: float) -> Dictionary:
	var power := format.grid(t)
	tick(t, _heard, power, float(format.asked("sound_share", [_role], 1.0)), ShowFeed.render_waits(), _sdr_m != null)
	var level := 0.0
	var voice := 0.0
	for n in _open_t0.size():
		if _open_t0[n] <= t and t < _open_t1[n]:
			level = ReceiverSound.receiver_level(_open[n], t - _open_t0[n])
			voice = ReceiverSound.voice_level(_open[n], t - _open_t0[n])
			break
	return {_role: {"signal": clampf(0.08 + level * 0.85 + voice * 0.45 + 0.03 * sin(t * 1.3), 0.0, 1.0) * power}}


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_role = String(setting("role"))
	if _band == null:
		_band = RadioBand.new(Data.read("bands", String(setting("band"))))
		_scope = SignalScope.new(Data.read("scopes", String(setting("scope"))))
		_sdr = Waterfall.new(Data.read("waterfalls", String(setting("waterfall"))))
		_hand_rows()


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _role := ""


var _seed := 1


## The script read ([method Format.part_took]): the night's seed, its storms'.
func took(_parsed: Dictionary, seed: int, _fresh: bool) -> void:
	_seed = seed


## What its waterfall asks for its rows ([method RadioBand.rows]), with the power up and down: made as where it is open changes.
func _hand_rows() -> void:
	var every := 1.0 / _sdr.rate
	_rows_lit = _band.rows(_bands, true, every)
	_rows_dark = _band.rows(_bands, false, every)


## Its storms drawn again from [param seed].
func reseed(seed: int) -> void:
	_seed = seed
	_open_again()


## The acts placed again ([method SpinePart.plan_after]): where it is open made again for the words heard.
func planned() -> void:
	_open_again()


func _open_again() -> void:
	var w := format.words_followed()
	var f: ReadingFollower = w.get("follower")
	if f != null:
		build(_seed, f, int(w.get("spoken_n", 0)))
