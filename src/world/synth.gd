extends RefCounted
class_name Synth

## Synth - the one real-time synthesizer: what a show hears made sample by sample as it plays, a pure function of show time, from
## RECIPES - a sound set each, `data/sounds/KEY.json` (next/formats_as_data.md, step 7). Its voices are [SynthVoices]' (sines
## dying away, bursts of noise through a resonance, one seeded generator); what is particular to a sound is its recipe's numbers,
## and a true algorithm is a named primitive a recipe chooses and sets ([constant PLAYS], [SynthKinds]), never code in the data.
## A place's set (`environment`, what a [Soundscape] hears) is played by [SynthPlace], its plays `when` `place`, on [BlockVoices]'
## bands, eddies, bubbles and calls. ONE SCHEMA FOR WHAT A SOUND IS, here and offline: a sound made ahead on the music host is a
## recipe too, its play `when` `made` - a designer's patch (`patch`, the `effects` set, [SoundEffects]: hosts/music/sound.py)
## or an act of the hands (`contact`, the `hands` set, [ContactSounds]: hosts/music/contact.py) - its set the file the host
## reads (hosts/music/sound_sets.py), and what it made heard as frames (`clip`). Where the offline and the real-time make the
## same kind of sound (a moving source, a scrape, a hit) they are different methods, each a play of its own.
##
## A SET is `{label, blurb, rate, step (samples a control step), voices, bursts (the kit's caps), seed, reseed (the noise seeded
## again where the show begins), most (each ear clamped there), pan {reach, most} (equal power, x across from the listener's
## middle), beds (sounds always playing, in order), materials (what a thing is made of, by material, as its plays read it: what a
## struck thing rings with, or what a contact slides on), sounds}` and the rows a set's plays read; each SOUND
## a recipe `{play, blurb, ...}`, `play` a row of [constant PLAYS] saying what it is and what it takes. A NUMBER in a recipe is
## a value ([method number]): itself, `{"roll": [lo, hi]}` (from the generator, as it is met) or `{"formula": "..."}` over the
## fields of what begun it and the recipe's own `names` (each a value, worked out in the order written before it sounds; a field
## of the same name stands in for one), its formulas compiled as the sets are read.
##
## What it plays is handed three ways: a PLAN (an object with `sound_plan()` and `sound_rev()`, Dispatch's: `{t, what, at}` a
## sound begun at a moment, `{t, t1, kind, ...}` one heard from one moment to another, its recipe `what` or `kind`), a LOOK
## ([member look]: `(t0, t1) -> [[sample, key, fields]]`, sorted - what is begun in a control step, asked of a format's work, the
## table's), and its BEDS' fields ([method hold]). [method tick] keeps it ahead of the show ([SynthPlayer]); [method render] is
## the next samples.
##
## The recipe's state - phases, filters, levels - is its own slots in pools of the precision it is kept at ([member _f32],
## [member _f64], [member _i64]), shared by every sound of that recipe sounding at once; what each play keeps and lets go where
## the show begins again is its row's.
##
## Test: tests/world/dispatch_sounds_unit.gd, tests/audio/synth_voices_unit.gd (the renderers sample for sample),
## tests/world/work_sounds_check.gd.

## Where the sound sets are kept.
const DIR := "res://data/sounds"

## What a recipe is played by (its `play`): `when` it sounds - `struck` (begun at a moment), `going` (heard from one moment to
## another), `bed` (always, its fields held), `loop` (made once), `place` (a part of a place, played by [SynthPlace]) or `made`
## (made ahead on the music host, by its `set`, and heard as a `clip`) - and what it keeps: `f32`, `f64`, `i64` its slots of each
## precision.
const PLAYS := {
	"voices": {"label": "Voices", "when": "struck", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "Sines and bursts begun at once: `voices` [{sine, decay, amp, glide [ratio, over secs]} or {burst, q, decay, amp}], its `names` first, `ears` fixed or the thing's."},
	"dtmf": {"label": "A key's two tones", "when": "struck", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "A phone key's two tones, its `digit` a keypad's row and column of `rows` and `cols` (Hz), each `decay` long at `amp`."},
	"set_down": {"label": "A thing set down", "when": "struck", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "The table's thump under a thing set down and the ring of what it is made of: louder by the root of its mass, lower for a bigger one ([method SynthKinds.set_down])."},
	"molded": {"label": "A molded piece", "when": "struck", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "A hard plastic piece pressed home, pulled off or dragged: high modes gone in milliseconds, higher for a smaller piece, a tick of noise and a knock of its body ([method SynthKinds.molded])."},
	"hit": {"label": "A hit", "when": "struck", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "A piece hitting something exactly as hard as it did: gentle is quiet and dull, hard loud and bright, and what it struck rings as what it is made of ([method SynthKinds.hit])."},
	"tones": {"label": "Tones", "when": "going", "f32": -1, "f64": 0, "i64": 0,
		"blurb": "Steady tones: `tones` [{hz, partials [[ratio, weight]] or odd (a square's first n), clock `item` (its phase from the seconds into it)}], a `gate` (or `gates` picked by `gate_by`), an `edge` [in, out] over `secs`, `gain` factors, a `rattle` of bursts while it is open."},
	"doppler": {"label": "A moving source", "when": "going", "f32": 3, "f64": 1, "i64": 0,
		"blurb": "A source passing in a straight line, heard as it was when its sound left it: louder as it nears, darker far off, its pitch c / (c - v cos) - a whine's partials and a roar ([method _doppler])."},
	"printer": {"label": "A printer", "when": "going", "f32": 2, "f64": 0, "i64": 0,
		"blurb": "A dot-matrix printer's lines: before its first, quiet; each line its pins screeching across and its motor; between lines the paper fed; done, its last feed ([method _printer])."},
	"storm": {"label": "A Jovian storm", "when": "going", "f32": 2, "f64": 0, "i64": 1,
		"blurb": "A shortwave storm as [BandSound] has it: Io-B's pops in clusters, each a burst of its own, or Io-A's surf, noise through a band ([method _storm])."},
	"receiver": {"label": "A receiver's hiss", "when": "bed", "f32": 2, "f64": 0, "i64": 0,
		"blurb": "A receiver's own hiss, always there, opened up under the storm sounding (`opened_by`) and dead while it is silenced ([method _receiver])."},
	"clip": {"label": "A made sound", "when": "going", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "A sound made ahead ([member clips], by the plan's `key`), its loudest at `level` times the plan's `gain`."},
	"quiet": {"label": "Quiet", "when": "going", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "Nothing heard of itself: while it goes, the sounds it `silences` are not heard (a bed is at nothing)."},
	"band": {"label": "A band of noise", "when": "bed", "f32": 0, "f64": 4, "i64": 0,
		"blurb": "Noise through a resonance at `hz` (damping `damp`), its level eased to what is held over `ease` seconds, to the ears held."},
	"room": {"label": "A room's tone", "when": "loop", "f32": 0, "f64": 0, "i64": 0,
		"blurb": "A room's own tone, made once as a loop: pink noise each ear its own, darkened (`dark`), `rms` loud, `loop` seconds with its seam eased over `seam` - its noise seeded `seed` ([method SynthKinds.room])."},
	"scrape": {"label": "A scrape", "when": "bed", "f32": 20, "f64": 8, "i64": 1,
		"blurb": "A point sliding over a surface, as van den Doel, Kry and Pai's FoleyAutomatic makes one: its grain read at the speed it slides, its bumps, its catches, ringing what it is ground in ([method _bed_block])."},
	"rush": {"label": "The wind", "when": "place",
		"blurb": "The wind's body ([method SynthPlace._rush]): eddies of pink noise drifting round its cutoff and level, a rumble under them, following the wind heard beside its own typical gust; its row's `over` what it blows through."},
	"open": {"label": "Open air", "when": "place", "blurb": "Nothing over the wind's own rush."},
	"leaves": {"label": "Leaves", "when": "place",
		"blurb": "Leaves or grass the wind blows through: a hiss in each ear's own flutter, a moment after the air ([method SynthPlace._leaves])."},
	"singing": {"label": "Rigging", "when": "place",
		"blurb": "A few thin tones that sing and rise in the gusts ([method SynthPlace._singing])."},
	"moan": {"label": "Eaves", "when": "place",
		"blurb": "Tones rising with the air that moan in a gust - each from `from` Hz, `per` m/s, heard over its `gust` ([method SynthPlace._moan])."},
	"flaps": {"label": "Canvas", "when": "place",
		"blurb": "Cloth flapping one flap at a time, a snap on a hard one, the waits uneven, now and then straight back ([method SynthPlace._flaps])."},
	"hollow": {"label": "A tunnel", "when": "place",
		"blurb": "The passage's own modes, a low howl that rises with the air and booms in a gust ([method SynthPlace._hollow])."},
	"breakers": {"label": "Breakers", "when": "place",
		"blurb": "Waves on a shore, each gathering, breaking and washing away, a wash's bubbles ([method SynthPlace._breakers])."},
	"slaps": {"label": "Slaps", "when": "place",
		"blurb": "Water against a hull or a piling: the swell, slaps, the wash after each and a gurgle of bubbles ([method SynthPlace._slaps])."},
	"patter": {"label": "Rain", "when": "place",
		"blurb": "A hiss and drops, each a click through a resonance tuned by what it falls on ([method SynthPlace._rain])."},
	"plinks": {"label": "Rain on water", "when": "place",
		"blurb": "A hiss, a small splash for each drop and the plink of its bubble ([method SynthPlace._rain])."},
	"fire": {"label": "A fire", "when": "place",
		"blurb": "A roar, a flickering hiss and crackles in clusters, fanned by a gust ([method SynthPlace._fire])."},
	"babble": {"label": "A stream", "when": "place",
		"blurb": "A burble, a low wash and bubbles, many a second ([method SynthPlace._stream])."},
	"throng": {"label": "A multitude", "when": "place",
		"blurb": "Hundreds of winds, rains or stands of leaves at once, those told apart each with a depth, a side and a swell of its own ([method SynthPlace._throng])."},
	"drips": {"label": "Drips", "when": "place",
		"blurb": "A few places dripping, each at its own beat: a tick and a rising bubble ([method SynthPlace._drips])."},
	"cracks": {"label": "Glass cracking", "when": "place",
		"blurb": "A pane cracking once, at the moment its layer says ([method SynthPlace._cracks]): one snap."},
	"creaks": {"label": "Creaks", "when": "place",
		"blurb": "Something giving under a weight, sticking and slipping ([method SynthPlace._creaks])."},
	"keyed": {"label": "Morse", "when": "place",
		"blurb": "A message in Morse sent over and over, a tone while the key is down ([method SynthPlace._keyed])."},
	"works": {"label": "Works", "when": "place",
		"blurb": "Machines keeping time, each struck on its own part of one beat ([method SynthPlace._works])."},
	"ride": {"label": "The ride", "when": "place",
		"blurb": "A rumble and the roll of the wheels, every jolt of the ride's plan struck as it is felt ([method SynthPlace._ride_block])."},
	"chirps": {"label": "Crickets", "when": "place",
		"blurb": "Crickets, each a few short tone pulses chirp after chirp, singing a while, then resting ([method SynthPlace._chirps])."},
	"chorus": {"label": "Cicadas", "when": "place",
		"blurb": "Two groups swelling and fading in turn, each a chorus of broad pulsing bands ([method SynthPlace._chorus])."},
	"drone": {"label": "A drone", "when": "place",
		"blurb": "A sub-bass tone a little apart in each ear, beating inside the head, swelling and ebbing, heard dry ([method SynthPlace._drone])."},
	"toll": {"label": "A bell", "when": "place",
		"blurb": "A bell in a tower: a few strokes a ringing, each the same stroke ([StruckBell]) struck a little harder or softer ([method SynthPlace._toll])."},
	"calls": {"label": "Creatures", "when": "place",
		"blurb": "Animals heard and never seen, each call a [BlockVoices.Call] of its recipe in `calls` ([method SynthPlace._voice_of])."},
	"patch": {"label": "A designer's patch", "when": "made", "set": "effects",
		"blurb": "A sound a designer wrote as numbers: `layers` of the set's `sources`, each shaped by curves, filtered and placed, over `secs` and its `tail`, a `room` round it - made by hosts/music/sound.py ([SoundEffects])."},
	"contact": {"label": "Hands at work", "when": "made", "set": "hands",
		"blurb": "What hands do, made from their motion: `contacts` (a kind of the set's `kinds`, `on` and `by` its `materials`, lanes of place, speed and force, a ringing body of its `bodies`) and `hits`, heard at a head by the microphone - made by hosts/music/contact.py ([ContactSounds])."},
}

## The sound sets by key, each the file kept at [constant DIR] - read once, as the class is first named. A file there that is no
## sound set is an error, said.
static var SETS: Dictionary = _read_all()
## Every recipe's formula by its text: `[its steps, the names it reads]` ([Formula]), compiled once from [member SETS].
static var _FORMULAS: Dictionary = _compiled(SETS)


static func _read_all() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".json"):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(f)))
		if not (d is Dictionary) or not (d as Dictionary).has("sounds") or not (d as Dictionary).has("blurb"):
			push_error("Synth: %s is no sound set (a blurb and its sounds at least)" % f)
			continue
		for k: Variant in (d["sounds"] as Dictionary):
			var r: Dictionary = d["sounds"][k]
			var plays := [String(r.get("play", ""))]
			# a row laid over the recipe ([SynthPlace]) may play otherwise, or over it
			for row: Variant in (r.get("each", {}) as Dictionary).values():
				for f2: Variant in ["play", "over"]:
					if (row as Dictionary).has(f2):
						plays.append(String(row[f2]))
			for play: Variant in plays:
				if not PLAYS.has(play):
					push_error("Synth: %s's sound '%s' is played by '%s', which is no play (%s)"
						% [f, k, play, ", ".join(PLAYS.keys())])
		out[f.get_basename()] = d
	# a sound made ahead is made by its set's rows, read by its host as well
	for play: Variant in PLAYS:
		if String(PLAYS[play]["when"]) == "made" and not out.has(String(PLAYS[play]["set"])):
			push_error("Synth: the play '%s' is made by the set '%s', which is not in %s" % [play, PLAYS[play]["set"], DIR])
	return out


## The formulas of [param sets]' recipes by their text, each `[its steps, the names it reads]`; one that does not compile is
## an error, said, and left out (a value of it is 0, said unknown).
static func _compiled(sets: Dictionary) -> Dictionary:
	var out := {}
	var walk := func(v: Variant, where: String, again: Callable) -> void:
		if v is Dictionary:
			if (v as Dictionary).has("formula") and v["formula"] is String:
				var text := String(v["formula"])
				var got := Formula.compile(text, Formula.names_in(text))
				if bool(got["ok"]):
					out[text] = [got["code"], Formula.names_in(text)]
				else:
					push_error("Synth: %s's formula '%s' does not work out: %s" % [where, text, got["error"]])
				return
			for k: Variant in v:
				again.call(v[k], where, again)
		elif v is Array:
			for x: Variant in v:
				again.call(x, where, again)
	for set_key: Variant in sets:
		for k: Variant in (sets[set_key]["sounds"] as Dictionary):
			walk.call(sets[set_key]["sounds"][k], "%s's sound '%s'" % [set_key, k], walk)
	return out


## Set [param set_key]'s recipe [param key] ({} for none, said).
static func sound(set_key: String, key: String) -> Dictionary:
	var s: Dictionary = (SETS.get(set_key, {}) as Dictionary).get("sounds", {})
	if not s.has(key):
		push_error("Synth: the set '%s' has no sound '%s'" % [set_key, key])
		return {}
	return s[key]


## Set [param set_key]'s number [param name].
static func number(set_key: String, name: String) -> float:
	return float((SETS[set_key] as Dictionary)[name])


## The sounds of set [param set_key] a script's mark can name (each recipe with a `mark`): key -> `{label, blurb, secs, tail}`.
static func marked(set_key: String) -> Dictionary:
	var out := {}
	var s: Dictionary = (SETS.get(set_key, {}) as Dictionary).get("sounds", {})
	for k: Variant in s:
		var r: Dictionary = s[k]
		if r.has("mark"):
			out[k] = {"label": String(r.get("label", k)), "blurb": String(r.get("blurb", "")),
				"secs": float(r["mark"]["secs"]), "tail": float((r["mark"] as Dictionary).get("tail", 0.0))}
	return out


## The two ears' gains for something at [param at] as set [param set_key] pans it, its middle [param origin_x] across.
static func ears_in(set_key: String, at: Vector3, origin_x := 0.0) -> Vector2:
	var p: Dictionary = (SETS[set_key] as Dictionary)["pan"]
	return SynthVoices.equal_power(at.x - origin_x, float(p["reach"]), float(p["most"]))


var key := ""                    # the sound set played
var rate := 22050
var step := 256
var kit: SynthVoices             # the sines and bursts ringing, and the noise
## What is begun in a control step ([method render]): `(t0, t1) -> [[sample in the step, key, fields]]`, sorted by sample.
var look: Callable
## Told where the show begins again ([method restart]), with its time.
var on_restart: Callable
## The sounds made ahead, by key: each one's frames at [member rate], played by a plan's `clip`. Handed whole, a new map each
## time.
var clips := {}
var origin_x := 0.0              # the listener's middle, across
var player := SynthPlayer.new()
var still: StillClock:
	get:
		return player.still
var _set: Dictionary
var _sounds: Dictionary
var _most := 1.0
var _reseed := false
var _beds: PackedStringArray = []
var _shares := {}                # a share's name -> how loud (the Environment's: 0 silent, 1 as made)
var _held := {}                  # a bed's key -> its fields held ([method hold])
var _bed_rng := {}               # a bed's key -> its own noise's state ([method _bed_block])
var _bl := PackedFloat64Array()  # a step's beds, made whole: left and right
var _br := PackedFloat64Array()
var _slot := {}                  # a recipe's key -> [f32, f64, i64] its first slots
var _f32 := PackedFloat32Array()
var _f64 := PackedFloat64Array()
var _i64 := PackedInt64Array()
var _plan_of: Object = null      # the plan: `sound_plan()`, `sound_rev()`
var _at := NAN                   # the show time of the next sample made
var _plan: Array = []            # the plan, as of [member _plan_rev]
var _plan_rev := -1
var _lasting: Array = []         # ...the items of it that go on from one moment to another
var _next := 0                   # the first item of the plan not yet begun
var _said := {}                  # a name already said unknown


func _init(set_key: String, plan: Object = null, middle_x := 0.0) -> void:
	key = set_key
	_plan_of = plan
	origin_x = middle_x
	_set = SETS.get(set_key, {})
	if _set.is_empty():
		push_error("Synth: no sound set '%s' in %s" % [set_key, DIR])
	_sounds = _set.get("sounds", {})
	rate = int(_set.get("rate", 22050))
	step = int(_set.get("step", 256))
	_most = float(_set.get("most", 1.0))
	_reseed = bool(_set.get("reseed", false))
	_beds = PackedStringArray(_set.get("beds", []))
	kit = SynthVoices.new(rate, int(_set.get("voices", 40)), int(_set.get("bursts", 12)), int(_set.get("seed", 1)), ears)
	var n := [0, 0, 0]
	for k: Variant in _sounds:
		var r: Dictionary = _sounds[k]
		var row: Dictionary = PLAYS.get(String(r.get("play", "")), {})
		_slot[k] = n.duplicate()
		var f32 := int(row.get("f32", 0))
		if f32 < 0:
			f32 = (r.get("tones", []) as Array).size()
		n[0] += f32
		n[1] += int(row.get("f64", 0))
		n[2] += int(row.get("i64", 0))
		if String(r.get("play", "")) == "storm":
			_i64.resize(n[2])
			_i64[int(_slot[k][2])] = -1
	_f32.resize(n[0])
	_f64.resize(n[1])
	_i64.resize(n[2])
	for b in _beds:
		_held[b] = {"ears": Vector2(0.7, 0.7)}
		if String((_sounds[b] as Dictionary).get("play", "")) == "scrape":
			_held[b]["of"] = ""
	player.rate = rate
	player.name = "Synth " + set_key
	player.made_to = func() -> float: return _at
	player.restart = restart
	player.make = render


## The two ears' gains for something at [param at], by the set's pan law.
func ears(at: Vector3) -> Vector2:
	var p: Dictionary = _set["pan"]
	return SynthVoices.equal_power(at.x - origin_x, float(p["reach"]), float(p["most"]))


## A number in [0, 1] from the generator its sounds draw from.
func rand() -> float:
	return kit.rand()


## How loud the sounds that name share [param name] are (the Environment card's, [method Surroundings.heard_of]): 0 silent.
func set_share(name: String, level: float) -> void:
	_shares[name] = level


func share(name: String) -> float:
	return float(_shares.get(name, 1.0))


## Bed [param bed]'s fields as the show has them now ([param fields] laid over them): what it wants (`want`), the ears it is heard
## at (`ears`), and what its play reads - a scrape's `speed`, and what it rings (`kind`, `size`: its modes made again at once when
## they change).
func hold(bed: String, fields: Dictionary) -> void:
	var h: Dictionary = _held[bed]
	h.merge(fields, true)
	var o: Array = _slot[bed]
	# (a band's and a scrape's level and what it wants are their first two slots, a scrape's speed wanted its fourth)
	if fields.has("want"):
		_f64[int(o[1]) + 1] = float(fields["want"])
	if String((_sounds[bed] as Dictionary)["play"]) == "scrape":
		if fields.has("speed"):
			_f64[int(o[1]) + 3] = float(fields["speed"])
		if fields.has("kind"):
			_modes_for(bed, String(fields["kind"]), float(fields.get("size", 0.12)))


## The show at [param t]: the sound kept ahead of it in a player under [param host] ([SynthPlayer]).
func tick(t: float, host: Node) -> void:
	player.tick(t, host)


## Let go: the player stopped and taken off its host.
func stop() -> void:
	player.stop()


## Begin again at show time [param t]: nothing ringing, each recipe's state let go as its play lets it go, the plan's sounds from
## there.
func restart(t: float) -> void:
	_at = t
	kit.reset()
	for k: Variant in _sounds:
		var o: Array = _slot[k]
		match String((_sounds[k] as Dictionary).get("play", "")):
			"doppler":
				for j in 3:
					_f32[int(o[0]) + j] = 0.0
				_f64[int(o[1])] = 0.0
			"storm":
				_f32[int(o[0])] = 0.0
				_f32[int(o[0]) + 1] = 0.0
				_i64[int(o[2])] = -1
			"receiver":
				_f32[int(o[0])] = 0.0
				_f32[int(o[0]) + 1] = 0.0
			"band":
				_f64[int(o[1])] = 0.0
			"scrape":
				_f64[int(o[1])] = 0.0
				_f64[int(o[1]) + 2] = 0.0
				for j in 4:
					_f64[int(o[1]) + 4 + j] = 0.0
				for j in 8:
					_f32[int(o[0]) + 12 + j] = 0.0
	if _reseed:
		kit.rng = 1 + absi(hash(int(t * 1000.0))) % 100000
	for b in _beds:
		_bed_rng[b] = 1 + absi(hash([kit.rng, b])) % 0x7FFFFFFE
	_take_plan(true)
	if on_restart.is_valid():
		on_restart.call(t)


## The plan, taken again when it changed; [param from_now] finds the first of it from [member _at].
func _take_plan(from_now := false) -> void:
	if _plan_of == null:
		return
	var rev := int(_plan_of.call("sound_rev"))
	if rev == _plan_rev and not from_now:
		return
	_plan_rev = rev
	_plan = _plan_of.call("sound_plan")
	# what lasts, apart: looked through every step, where the one-shots (a key a character) are walked once
	_lasting = []
	for it: Variant in _plan:
		if float((it as Dictionary).get("t1", -INF)) > float(it["t"]):
			_lasting.append(it)
	_next = 0
	while _next < _plan.size() and float((_plan[_next] as Dictionary)["t"]) < _at:
		_next += 1


## The next [param n] samples from where the sound is, the show's time going on with them: stereo.
func render(n: int) -> PackedVector2Array:
	if is_nan(_at):
		restart(0.0)
	_take_plan()
	var out := PackedVector2Array()
	out.resize(n)
	var i := 0
	while i < n:
		var m := mini(step, n - i)
		var t0 := _at + float(i) / float(rate)
		var spawn: Array = look.call(t0, t0 + float(m) / float(rate)) if look.is_valid() else []
		_run(out, i, m, t0, spawn)
		i += m
	_at += float(n) / float(rate)
	return out


## What goes on at show time [param t] of the plan's lasting sounds: `[item, u]` each, u the seconds into it.
func _going(t: float) -> Array:
	var out: Array = []
	for d: Dictionary in _lasting:
		var t1 := float(d.get("t1", -INF))
		if t1 > float(d["t"]) and t >= float(d["t"]) and t < t1:
			out.append([d, t - float(d["t"])])
	return out


func _run(out: PackedVector2Array, i: int, m: int, t0: float, spawn: Array) -> void:
	var dt := 1.0 / float(rate)
	if _plan_of != null:
		var t1 := t0 + float(m) * dt
		while _next < _plan.size() and float((_plan[_next] as Dictionary)["t"]) < t1:
			var d: Dictionary = _plan[_next]
			if d.has("what"):
				spawn.append([maxi(0, int((float(d["t"]) - t0) * float(rate))), String(d["what"]), d])
			_next += 1
	var going := _going(t0)
	# what the going silences, then each going sound and each bed made ready for this step
	var silenced := {}
	for g: Variant in going:
		var r: Dictionary = _sounds.get(String((g[0] as Dictionary)["kind"]), {})
		if String(r.get("play", "")) == "quiet":
			for s: Variant in r.get("silences", []):
				silenced[String(s)] = true
	var runs: Array = []
	for g: Variant in going:
		var gk := String((g[0] as Dictionary)["kind"])
		if not _sounds.has(gk):
			_unknown(gk)
			continue
		if silenced.has(gk):
			continue
		var p := _ready(gk, g[0], float(g[1]), m, going, silenced)
		if not p.is_empty():
			runs.append(p)
	var beds: Array = []
	_bl.resize(m)
	_bl.fill(0.0)
	_br.resize(m)
	_br.fill(0.0)
	for b in _beds:
		var p := _ready(b, _held[b], 0.0, m, going, silenced)
		if _asleep(p, m):
			continue
		if not p.is_empty() and int(p["play"]) == _RECEIVER:
			beds.append(p)
		elif not p.is_empty():
			_bed_block(b, p, m)
	var si := 0
	for k in m:
		while si < spawn.size() and int(spawn[si][0]) <= k:
			_begin(String(spawn[si][1]), spawn[si][2])
			si += 1
		var l := _bl[k]
		var r := _br[k]
		# the sines and the bursts ([SynthVoices])
		if kit.nv > 0 or kit.nb > 0:
			kit.mix()
			l += kit.left
			r += kit.right
		# (a receiver's hiss, the one bed made a sample at a time: what is open in it changes its level)
		for p: Variant in beds:
			var s := _receiver(p)
			l += s * float(p["ex"])
			r += s * float(p["ey"])
		for p: Variant in runs:
			var u := float(p["u"]) + float(k) * dt
			match int(p["play"]):
				_TONES:
					var s := _tones(p, u)
					l += s * float(p["ex"])
					r += s * float(p["ey"])
				_STORM:
					var s := _storm(p, u) * float(p["share"])
					l += s * float(p["ex"])
					r += s * float(p["ey"])
				_PRINTER:
					var s := _printer(p, u)
					l += s * float(p["ex"])
					r += s * float(p["ey"])
				_DOPPLER:
					var s := _doppler(p, u)
					l += s.x
					r += s.y
				_CLIP:
					var fr: PackedVector2Array = p["frames"]
					var at := int(u * float(rate))
					if at >= 0 and at < fr.size():
						var level := float(p["level"])
						l += fr[at].x * level
						r += fr[at].y * level
		out[i + k] = Vector2(clampf(l, -_most, _most), clampf(r, -_most, _most))
	while si < spawn.size():
		_begin(String(spawn[si][1]), spawn[si][2])
		si += 1


## Whether bed [param p] (a band or a scrape) is silent through the next [param m] samples and wants to be: its level eased toward
## what it wants for all of them at once, and the bed left out of the step - silent, it draws nothing, so what follows is the
## same. (Most of a show, every bed is.)
func _asleep(p: Dictionary, m: int) -> bool:
	if p.is_empty() or (int(p["play"]) != _BAND and int(p["play"]) != _SCRAPE):
		return false
	var o := int(p["f64"])
	if _f64[o] > 1e-6 or _f64[o + 1] > 1e-6:
		return false
	_f64[o] += (_f64[o + 1] - _f64[o]) * (1.0 - pow(1.0 - float(p["gk"]), float(m)))
	return true


func _unknown(name: String) -> void:
	if not _said.has(name):
		_said[name] = true
		push_error("Synth: the set '%s' has no sound '%s'" % [key, name])


# --- a number in a recipe ----------------------------------------------------------------------------------------------

## The value [param v] of a recipe over [param vars] (what its formulas read: [method vars_of]): a number, `{"roll": [lo, hi]}`
## drawn now from the kit's generator, or `{"formula": ...}`, a name it reads that [param vars] lacks said unknown (and 0).
func value(v: Variant, vars: Dictionary) -> float:
	if v is float or v is int:
		return float(v)
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("roll"):
			return lerpf(float(d["roll"][0]), float(d["roll"][1]), kit.rand())
		if d.has("formula"):
			var got: Array = _FORMULAS.get(String(d["formula"]), [])
			if not got.is_empty():
				for name: String in (got[1] as PackedStringArray):
					if not vars.has(name):
						_unknown(name)
				return Formula.run(got[0], vars)
	_unknown(str(v))
	return 0.0


## What recipe [param r]'s numbers read for [param item] (what begun it): its fields, and the recipe's `names` worked out in the
## order written, each reading those before it - a field of the same name stands in for one, drawing nothing.
func vars_of(r: Dictionary, item: Dictionary) -> Dictionary:
	if not r.has("names"):
		return item
	var vars := item.duplicate()
	var names: Dictionary = r["names"]
	for name: Variant in names:
		if not item.has(name):
			vars[name] = value(names[name], vars)
	return vars


## The ears a recipe [param r] is heard at for [param item]: its own (two numbers, as written), else the item's, else where it is.
func _ears_for(r: Dictionary, item: Dictionary) -> Vector2:
	if r.has("ears"):
		return Vector2(float(r["ears"][0]), float(r["ears"][1]))
	if item.has("ears"):
		return item["ears"]
	return kit.ears(item.get("at", Vector3.ZERO))


# --- what is begun -----------------------------------------------------------------------------------------------------

## Sound [param what] begun now, for [param item] (what begun it: where it is, how hard...).
func _begin(what: String, item: Dictionary) -> void:
	var r: Dictionary = _sounds.get(what, {})
	if r.is_empty():
		_unknown(what)
		return
	var to := _ears_for(r, item)
	match String(r["play"]):
		"voices":
			var vars := vars_of(r, item)
			for v: Variant in r["voices"]:
				voice(v, vars, to)
		"dtmf":
			SynthKinds.dtmf(self, r, item, to)
		"set_down":
			SynthKinds.set_down(self, r, _set, item, to)
		"molded":
			SynthKinds.molded(self, r, item, to)
		"hit":
			SynthKinds.hit(self, r, _set, item, to)
		_:
			_unknown(what + " (begun)")


## One voice of a recipe ([param v]: `{sine, decay, amp, glide}` or `{burst, q, decay, amp}`), its numbers over [param vars]
## ([method vars_of]), begun at [param to].
func voice(v: Dictionary, vars: Dictionary, to: Vector2) -> void:
	if v.has("sine"):
		var f := value(v["sine"], vars)
		var decay := value(v["decay"], vars)
		var amp := value(v["amp"], vars)
		var glide := 1.0
		if v.has("glide"):
			var g: Array = v["glide"]
			glide = pow(value(g[0], vars), 1.0 / (value(g[1], vars) * float(rate)))
		kit.sine(f, decay, amp, to, glide)
	else:
		var fc := value(v["burst"], vars)
		var q := value(v["q"], vars)
		var decay := value(v["decay"], vars)
		var amp := value(v["amp"], vars)
		kit.burst(fc, q, decay, amp, to)


# --- what goes on, made ready a step at a time ---------------------------------------------------------------------------

const _TONES := 0
const _STORM := 1
const _PRINTER := 2
const _DOPPLER := 3
const _CLIP := 4
const _RECEIVER := 5
const _BAND := 6
const _SCRAPE := 7


## Recipe [param k] made ready to sound this step for [param item], [param u] seconds into it: what its samples read, worked out
## once ({} for nothing heard).
func _ready(k: String, item: Dictionary, u: float, m: int, going: Array, silenced: Dictionary) -> Dictionary:
	var r: Dictionary = _sounds[k]
	var vars := vars_of(r, item)
	var o: Array = _slot[k]
	var e := Vector2(0.7071, 0.7071)
	var p := {"u": u, "item": item, "f32": int(o[0]), "f64": int(o[1]), "i64": int(o[2])}
	match String(r["play"]):
		"tones":
			p["play"] = _TONES
			var tones: Array = []
			for td: Dictionary in r["tones"]:
				var own := String(td.get("clock", "")) == "item"
				var hz := value(td["hz"], vars)
				tones.append([TAU * hz if own else TAU * hz / float(rate), own, td.get("partials", []), int(td.get("odd", 0))])
			p["tones"] = tones
			var gate: Dictionary = r.get("gate", {})
			if r.has("gates"):
				var gs: Dictionary = r["gates"]
				var pick := String(item.get(String(r["gate_by"]), gs.keys()[0]))
				if not gs.has(pick):
					_unknown(pick)
				gate = gs.get(pick, {})
			p["cycle"] = value(gate["cycle"], vars) if gate.has("cycle") else 0.0
			var spans := PackedFloat64Array()
			for sp: Variant in gate.get("on", []):
				spans.append(value(sp[0], vars))
				spans.append(value(sp[1], vars))
			p["spans"] = spans
			p["until"] = value(gate["until"], vars) if gate.has("until") else INF
			p["gain"] = PackedFloat64Array(r.get("gain", []))
			p["edge"] = PackedFloat64Array(r.get("edge", []))
			p["secs"] = float(r.get("secs", 0.0))
			if r.has("rattle"):
				p["rattle"] = r["rattle"]
				p["rattle_p"] = value(r["rattle"]["rate"], vars) / float(rate)
				p["rattle_ears"] = item.get("ears", e)
			if r.has("ears"):
				p["ex"] = float(r["ears"][0])
				p["ey"] = float(r["ears"][1])
			else:
				e = item.get("ears", e)
				p["ex"] = e.x
				p["ey"] = e.y
		"storm":
			p["play"] = _STORM
			p["level"] = BandSound.receiver_level(item, u)
			p["share"] = share(String(r["share"]))
			p["surf"] = String(item.get("storm", "popcorn")) == "surf"
			p["seed"] = int(item.get("seed", 0))
			p["f"] = 2.0 * sin(PI * float(r["surf"]["hz"]) / float(rate))
			p["r"] = r
			p["ex"] = float(r["ears"][0])
			p["ey"] = float(r["ears"][1])
			p["to"] = Vector2(float(r["ears"][0]), float(r["ears"][1]))
		"printer":
			p["play"] = _PRINTER
			p["r"] = r
			p["lines"] = int(item.get("lines", 1))
			p["lead"] = value(r["lead"], vars)
			p["line"] = value(r["line"], vars)
			p["feed"] = value(r["feed"], vars)
			p["pins"] = TAU * float(r["pins"]) / float(rate)
			p["motor"] = TAU * float(r["motor"]) / float(rate)
			e = item.get("ears", e)
			p["ex"] = e.x
			p["ey"] = e.y
		"doppler":
			p["play"] = _DOPPLER
			p["r"] = r
			p["span"] = float(item["t1"]) - float(item["t"])
		"clip":
			p["play"] = _CLIP
			p["frames"] = clips.get(String(item["key"]), PackedVector2Array())
			p["level"] = float(r["level"]) / SoundEffects.CEILING * float(item.get("gain", 1.0))
		"quiet":
			return {}
		"receiver":
			p["play"] = _RECEIVER
			var hiss := BandSound.HISS
			for g: Variant in going:
				if String((g[0] as Dictionary)["kind"]) == String(r["opened_by"]):
					hiss = BandSound.HISS_OPEN * BandSound.receiver_level(g[0], float(g[1])) * 0.6 + BandSound.HISS
			if silenced.has(k):
				hiss = 0.0
			p["hiss"] = hiss
			p["share"] = share(String(r["share"]))
			p["f"] = 2.0 * sin(PI * float(r["hz"]) / float(rate))
			p["damp"] = float(r["damp"])
			p["ex"] = float(r["ears"][0])
			p["ey"] = float(r["ears"][1])
		"band":
			p["play"] = _BAND
			p["gk"] = 1.0 - exp(-1.0 / (float(r["ease"]) * float(rate)))
			p["f"] = 2.0 * sin(PI * float(r["hz"]) / float(rate))
			p["damp"] = float(r["damp"])
			e = item.get("ears", e)
			p["ex"] = e.x
			p["ey"] = e.y
		"scrape":
			p["play"] = _SCRAPE
			_scrape_step(p, r, m)
			e = item.get("ears", e)
			p["ex"] = e.x
			p["ey"] = e.y
		_:
			return {}
	return p


# --- what goes on, a sample at a time ----------------------------------------------------------------------------------

## Tones [param u] seconds into them: each phase on a sample (whether the gate is open or not), then, open, their waves summed,
## times the gain and the edge - and a rattle drawn.
func _tones(p: Dictionary, u: float) -> float:
	var o := int(p["f32"])
	var tones: Array = p["tones"]
	for j in tones.size():
		if not bool(tones[j][1]):
			_f32[o + j] += float(tones[j][0])
	var spans: PackedFloat64Array = p["spans"]
	if not spans.is_empty():
		var cyc := fposmod(u, float(p["cycle"]))
		var open := false
		for j in range(0, spans.size(), 2):
			if cyc >= spans[j] and cyc < spans[j + 1]:
				open = true
				break
		if not open:
			return 0.0
	elif u >= float(p["until"]):
		return 0.0
	var edge: PackedFloat64Array = p["edge"]
	var fade := 1.0
	if not edge.is_empty():
		fade = clampf(u / edge[0], 0.0, 1.0) * clampf((float(p["secs"]) - u) / edge[1], 0.0, 1.0)
	var s := 0.0
	for j in tones.size():
		var tn: Array = tones[j]
		var ph: float = float(tn[0]) * u if bool(tn[1]) else _f32[o + j]
		var w := _wave(ph, tn[2], int(tn[3]))
		s = w if j == 0 else s + w
	for g in (p["gain"] as PackedFloat64Array):
		s *= g
	if not edge.is_empty():
		s *= fade
	if p.has("rattle") and kit.rand() < float(p["rattle_p"]):
		voice(p["rattle"], p["item"], p["rattle_ears"])
	return s


## A wave at phase [param ph]: its partials (`[ratio, weight]`), a square's first [param odd] (sin(n ph) / n, n odd), or a sine.
static func _wave(ph: float, partials: Array, odd: int) -> float:
	if odd > 0:
		var s := sin(ph * 1.0) / 1.0
		for k in range(1, odd):
			var n := float(2 * k + 1)
			s += sin(ph * n) / n
		return s
	if partials.is_empty():
		return sin(ph)
	var w := sin(ph * float(partials[0][0])) * float(partials[0][1])
	for k in range(1, partials.size()):
		w += sin(ph * float(partials[k][0])) * float(partials[k][1])
	return w


## A storm [param u] seconds into it ([BandSound]): its surf through a band, or its pops - each slot a pop as likely as the
## cluster's rate says, begun as a burst of its own so it rings a moment.
func _storm(p: Dictionary, u: float) -> float:
	var o := int(p["f32"])
	var r: Dictionary = p["r"]
	var level := float(p["level"])
	if bool(p["surf"]):
		var sf: Dictionary = r["surf"]
		var f := float(p["f"])
		var x := kit.noise() * BandSound.SURF * level
		_f32[o] += f * _f32[o + 1]
		_f32[o + 1] += f * (x - _f32[o] - float(sf["damp"]) * _f32[o + 1])
		return float(_f32[o + 1]) * float(sf["band"]) + x * float(sf["raw"])
	var slot := int(floor(u / BandSound.POP_SLOT))
	var io := int(p["i64"])
	if slot != _i64[io]:
		_i64[io] = slot
		var chance := BandSound.POP_RATE * BandSound.POP_SLOT * level
		var seed := int(p["seed"])
		if SynthKinds.hash01(seed, slot) < chance:
			var pops: Dictionary = r["pops"]
			var a := BandSound.POP * lerpf(float(pops["least"]), 1.0, SynthKinds.hash01(seed + 7, slot)) * float(p["share"])
			kit.burst(lerpf(float(pops["low"]), float(pops["high"]), SynthKinds.hash01(seed + 11, slot)), float(pops["q"]),
				BandSound.POP_LEN, a, p["to"])
	return 0.0


## The receiver's hiss a sample on: noise through its band at the level the step worked out.
func _receiver(p: Dictionary) -> float:
	var o := int(p["f32"])
	var f := float(p["f"])
	var hx := kit.noise() * float(p["hiss"]) * float(p["share"])
	_f32[o] += f * _f32[o + 1]
	_f32[o + 1] += f * (hx - _f32[o] - float(p["damp"]) * _f32[o + 1])
	return float(_f32[o + 1])


## A band of noise a sample on: its level eased toward what is held, and heard while it is anything (NAN while it is not).
## The printer [param u] seconds into a print: before its first line, quiet; each line the head's pins screeching across and its
## motor; between lines the paper fed; done, its last feed.
func _printer(p: Dictionary, u: float) -> float:
	var lead := float(p["lead"])
	var line := float(p["line"])
	if u < lead:
		return 0.0
	var r: Dictionary = p["r"]
	var o := int(p["f32"])
	var lines := int(p["lines"])
	var k := int(floor((u - lead) / line))
	var w := fposmod(u - lead, line) / line
	_f32[o] += float(p["pins"])
	_f32[o + 1] += float(p["motor"])
	var hum := float(r["hum"])
	if k >= lines:
		return sin(_f32[o + 1]) * hum * float(r["after"]) if u - lead - float(lines) * line < float(p["feed"]) else 0.0
	var s := sin(_f32[o + 1]) * hum
	if w < float(r["printing"]):
		var ch := int(floor(w * float(r["chars"])))
		var gate := 1.0 if SynthKinds.hash01(k * 131 + 7, ch) < float(r["struck"]) else 0.0
		var sq := signf(sin(_f32[o])) * float(r["square"][0]) + sin(_f32[o] * 2.0) * float(r["square"][1])
		var screech := float(r["screech"])
		s += sq * screech * gate + kit.noise() * screech * float(r["noise"]) * gate
	elif w < float(r["feeding"]):
		var fb: Dictionary = r["feed_burst"]
		voice(fb, p["item"], Vector2(float(fb["ears"][0]), float(fb["ears"][1])))
	return s


## A moving source [param u] seconds into its pass: a straight line at `speed`, nearest (`near`) `closest` seconds in. Heard as
## it was when the sound left it: its distance then gives its loudness (one over the distance) and how dark the air makes it, and
## the speed it was coming or going at then gives the pitch factor c / (c - v cos), cos being how directly it came on.
func _doppler(p: Dictionary, u: float) -> Vector2:
	var r: Dictionary = p["r"]
	var span := float(p["span"])
	var speed := float(r["speed"])
	var near := float(r["near"])
	var c := float(r["sound"])
	var tc := float(r["closest"])
	var te := u
	for _k in 4:
		var x := speed * (te - tc)
		te = u - sqrt(near * near + x * x) / c
	var xe := speed * (te - tc)
	var dist := sqrt(near * near + xe * xe)
	var coming := -xe / dist
	var f := c / (c - speed * coming)
	var nearness := near / dist
	var edge := clampf(u / float(r["attack"]), 0.0, 1.0) * smoothstep(0.0, float(r["fade"]), span - u)
	var amp := float(r["amp"]) * nearness * edge
	var o := int(p["f32"])
	var o64 := int(p["f64"])
	_f64[o64] += TAU * float(r["hz"]) * f / float(rate)
	var whine := _wave(_f64[o64], r["partials"], 0)
	var dark := clampf(nearness, float(r["dark"][0]), float(r["dark"][1]))
	var a := 1.0 - exp(-TAU * (float(r["air"][0]) + float(r["air"][1]) * dark) / float(rate))
	_f32[o] += a * (kit.noise() - _f32[o])
	_f32[o + 1] += a * (_f32[o] - _f32[o + 1])
	var roar := _f32[o + 1] * float(r["roar"])
	var s := (whine * float(r["whine"]) * dark + roar) * amp
	var pan := clampf(xe / (near * 2.0), -1.0, 1.0) * float(r["pan"])
	var ang := (pan + 1.0) * PI * 0.25
	return Vector2(s * cos(ang), s * sin(ang))


# --- a scrape ----------------------------------------------------------------------------------------------------------
# its slots: f64 level, want, speed, speed wanted, the grain's two filters, the bumps', the grain's lowest; f32 the modes' two
# coefficients, gains and two states, four each; i64 how many modes

## A scrape's filters for how fast its point slides this step: its grain and bumps each at the speed over their length, made as
## loud as white noise again (a one-pole's noise gain is a / (2 - a); two in a row, a^4 (1 + b) / (1 - b)^3 with b = (1 - a)^2),
## and how likely a catch is a sample.
func _scrape_step(p: Dictionary, r: Dictionary, m: int) -> void:
	var o := int(p["f64"])
	_f64[o + 2] += (_f64[o + 3] - _f64[o + 2]) * minf(1.0, float(m) / (0.05 * float(rate)))
	var sv := maxf(_f64[o + 2], 0.005)
	var af := 1.0 - exp(-TAU * clampf(sv / float(r["fine"]), 40.0, 5000.0) / float(rate))
	var bf := (1.0 - af) * (1.0 - af)
	p["af"] = af
	p["nf"] = 1.0 / sqrt(maxf(af * af * af * af * (1.0 + bf) / pow(1.0 - bf, 3.0), 1e-12))
	var ac := 1.0 - exp(-TAU * clampf(sv / float(r["bump"]), 2.0, 400.0) / float(rate))
	p["ac"] = ac
	p["nc"] = 1.0 / sqrt(maxf(ac / (2.0 - ac), 1e-12))
	p["catch_p"] = float(r["catches"]) * sv / float(rate)
	p["ah"] = 1.0 - exp(-TAU * float(r["lowest"]) / float(rate))
	p["gk"] = 1.0 - exp(-1.0 / (float(r["ease"]) * float(rate)))
	p["rough"] = float(r["rough"])
	p["catch"] = float(r["catch"])
	p["direct"] = float(r["direct"])


## Bed [param bed] through the step's [param m] samples, added into [member _bl] and [member _br] - a band of noise (a two-pole
## band-pass over it) or a scrape (the grain under the point read as it slides, its bumps roughening it, a catch on a grit now
## and then, all of it ringing what it is ground in). Each eases toward the level it wants and is silent where that is nothing;
## made whole a step, from its own noise, its state read once and written back once.
func _bed_block(bed: String, p: Dictionary, m: int) -> void:
	const MOST := float(0x7FFFFFFF)
	var o := int(p["f64"])
	var lvl := _f64[o]
	var want := _f64[o + 1]
	var gk := float(p["gk"])
	var ex := float(p["ex"])
	var ey := float(p["ey"])
	var rng := int(_bed_rng.get(bed, 1))
	if int(p["play"]) == _BAND:
		var f := float(p["f"])
		var damp := float(p["damp"])
		var lo := _f64[o + 2]
		var bd := _f64[o + 3]
		for k in m:
			lvl += (want - lvl) * gk
			if lvl <= 1e-6:
				continue
			rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
			lo += f * bd
			bd += f * ((float(rng) / MOST * 2.0 - 1.0) * lvl - lo - damp * bd)
			_bl[k] += bd * ex
			_br[k] += bd * ey
		_f64[o + 2] = lo
		_f64[o + 3] = bd
	else:
		var af := float(p["af"])
		var ac := float(p["ac"])
		var ah := float(p["ah"])
		var nf := float(p["nf"])
		var nc := float(p["nc"])
		var rough := float(p["rough"])
		var catch_p := float(p["catch_p"])
		var catch := float(p["catch"])
		var direct := float(p["direct"])
		var fine := _f64[o + 4]
		var fine2 := _f64[o + 5]
		var bump := _f64[o + 6]
		var low := _f64[o + 7]
		# its modes: each a resonator, `y = a y1 - b y2 + g e`
		var q0 := int(p["f32"])
		var nq := int(_i64[int(p["i64"])])
		var ma := PackedFloat64Array()
		var mb := PackedFloat64Array()
		var mg := PackedFloat64Array()
		var y1 := PackedFloat64Array()
		var y2 := PackedFloat64Array()
		for q in nq:
			ma.append(_f32[q0 + q])
			mb.append(_f32[q0 + 4 + q])
			mg.append(_f32[q0 + 8 + q])
			y1.append(_f32[q0 + 12 + q])
			y2.append(_f32[q0 + 16 + q])
		for k in m:
			lvl += (want - lvl) * gk
			if lvl <= 1e-6:
				continue
			rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
			fine += af * ((float(rng) / MOST * 2.0 - 1.0) * 1.732 - fine)
			fine2 += af * (fine - fine2)
			rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
			bump += ac * ((float(rng) / MOST * 2.0 - 1.0) * 1.732 - bump)
			low += ah * (fine2 - low)
			var grain := (fine2 - low) * nf * clampf(1.0 + rough * bump * nc, 0.0, 3.0)
			var e := grain
			rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
			if float(rng) / MOST < catch_p:
				rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
				var size := -log(maxf(float(rng) / MOST, 1e-6))
				rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
				e += catch * size * (1.0 if float(rng) / MOST < 0.5 else -1.0)
			var rung := 0.0
			for q in nq:
				var y := ma[q] * y1[q] - mb[q] * y2[q] + mg[q] * e
				y2[q] = y1[q]
				y1[q] = y
				rung += y
			var v := (rung + grain * direct) * lvl
			_bl[k] += v * ex
			_br[k] += v * ey
		_f64[o + 4] = fine
		_f64[o + 5] = fine2
		_f64[o + 6] = bump
		_f64[o + 7] = low
		for q in nq:
			_f32[q0 + 12 + q] = y1[q]
			_f32[q0 + 16 + q] = y2[q]
	_f64[o] = lvl
	_bed_rng[bed] = rng


## The modes scrape [param bed] rings in what is ground in, of material [param kind] and [param size] meters across (the set's
## `materials`): its body low, the bigger the lower, and its material's partials for its size - each a resonator (two poles at the
## mode's frequency, damped as the hand on it damps it), as loud for the grain as the next. Made again only when what is ground in
## changes.
func _modes_for(bed: String, kind: String, size: float) -> void:
	var r: Dictionary = _sounds[bed]
	var h: Dictionary = _held[bed]
	var of := "%s %.3f" % [kind, size]
	if of == String(h.get("of", "")):
		return
	h["of"] = of
	var body: Dictionary = r["body"]
	var fs := PackedFloat32Array([clampf(float(body["hz"]) * sqrt(0.1 / maxf(size, 0.02)), float(body["low"]),
		float(body["high"]))])
	var ds := PackedFloat32Array([float(body["decay"])])
	var amps := PackedFloat32Array([float(body["share"])])
	var row: Variant = (_set.get("materials", {}) as Dictionary).get(kind)
	if row is Dictionary:
		var f0 := float(row["f"]) * pow(float(_set["ring_size"]) / maxf(size, 0.02), 0.6)
		var ratios: Array = row["ratios"]
		for k in mini(ratios.size(), int(r["modes"]) - 1):
			var f := f0 * float(ratios[k])
			if f < float(rate) * 0.4:
				fs.append(f)
				ds.append(minf(float(row["decay"]) * float(r["damped"]), float(r["ring"])))
				amps.append(float(r["mode_share"]) / (1.0 + float(k)))
	var q0 := int(_slot[bed][0])
	_i64[int(_slot[bed][2])] = fs.size()
	for k in fs.size():
		var rr := exp(-1.0 / (maxf(ds[k], 0.004) * float(rate)))
		var w := TAU * fs[k] / float(rate)
		_f32[q0 + k] = 2.0 * rr * cos(w)
		_f32[q0 + 4 + k] = rr * rr
		# a resonator's noise gain is about 1 / (2 (1 - r^2) sin^2 w): each made as loud as white noise, then weighed
		_f32[q0 + 8 + k] = sin(w) * sqrt(2.0 * (1.0 - rr * rr)) * amps[k]
		_f32[q0 + 12 + k] = 0.0
		_f32[q0 + 16 + k] = 0.0


# --- the sounds made ahead ([method take_made]) ------------------------------------------------------------------------------

var _made_jobs := {}                  # a made sound's key -> {box, task, wav}, its frames being read
var _made_wavs := {}                  # ...and the file each one's frames were read from
var _made_levels := {}                # ...and each one's level, dB over as made ([method SoundEffects.level_of])


## The sounds made ahead for the plan's clips ([param made]: key -> {wav, level}, [method SoundEffects.made_in]): each file's
## frames read on a worker ([method SoundEffects.frames_of]) and made clips once read ([method land_made]); one already read from
## the same file is kept.
func take_made(made: Dictionary) -> void:
	_made_levels = {}
	for k: Variant in made:
		_made_levels[k] = float((made[k] as Dictionary).get("level", 0.0))
		var wav := String((made[k] as Dictionary).get("wav", ""))
		var stamp := "%s@%d" % [wav, FileAccess.get_modified_time(wav)]
		if wav.is_empty() or String(_made_wavs.get(k, "")) == stamp \
			or (_made_jobs.has(k) and String(_made_jobs[k]["wav"]) == stamp):
			continue
		var box := [PackedVector2Array()]
		_made_jobs[k] = {"box": box, "wav": stamp, "task": WorkerThreadPool.add_task(func() -> void: box[0] = SoundEffects.frames_of(wav))}


## The made sounds whose frames are read, made clips (a new map each time, never one changed under its feet).
func land_made() -> void:
	if _made_jobs.is_empty():
		return
	var fresh := clips.duplicate()
	for k: Variant in _made_jobs.keys():
		var job: Dictionary = _made_jobs[k]
		if not WorkerThreadPool.is_task_completed(int(job["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
		fresh[k] = (job["box"] as Array)[0]
		_made_wavs[k] = job["wav"]
		_made_jobs.erase(k)
	clips = fresh


## How loud the made sound keyed [param k] is heard, dB over as made.
func made_level(k: String) -> float:
	return float(_made_levels.get(k, 0.0))
