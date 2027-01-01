extends SynthPlace
class_name HeardSpots

## HeardSpots - sounds that stand somewhere in a place, heard from where its camera is: a pump in its tower, drums round a
## hearth, a whale over the ridge, a creature's own swimming - each as loud, as much to one side, as late in the far ear and as
## dull as it is from the eye of that moment. Under them its own field of sounds ([SynthPlace], this one's parent), the same
## wherever the camera is.
##
## An episode's `distributions.json` says them, `heard.places` ([constant SCHEMA]), and how far under water it is all heard,
## `heard.water` ([constant WATER]): the field and every spot dulled, the farther the more. Only for a world whose camera is known
## ahead ([Earshot]), a creature that leads a way among what may sound ([LedWay]).
##
## A CUT OF THE PICTURE IS A CUT OF THE SOUND: the ways hand over as long as the picture takes, never under [constant CUT], and
## what is heard after one is there at once. A spot heard on both sides of a cut goes on sounding, from its new side.
##
## Each spot heard along a way is a synthesizer of its own, begun as that way is and let go after it: the [constant MOST] nearest
## of a way, so what a moment costs is bounded. Rendered in chunks of [constant CHUNK] samples counted from the first, so the
## samples are the same however they are asked for. Used by a worker alone, as its parent is.
##
## Test: tests/world/heard_spots_unit.gd.

const POINT := {"type": "list", "of": {"type": "number"}}
const SCHEMA := {"type": "record", "blurb": "A sound that stands somewhere in the place.", "fields": {
	"name": {"type": "text", "required": true, "blurb": "What it is, in a few words of its own (`the pump under the street`)."},
	"at": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "Where it sounds from, [[x, y, z], ...] (m, y up): one place, or several of the same sound, each heard for itself."},
	"by": {"type": "text", "default": "",
		"blurb": "In place of `at`: the creature that leads the ways, whose own sound it is, as loud as it works its body."},
	"moves": {"type": "toggle", "default": false,
		"blurb": "It is one thing that goes from the first of `at` to the last over `during`."},
	"during": {"type": "list", "of": {"type": "number"}, "default": [0.0, 1.0],
		"blurb": "When it is heard, [from, to], shares of the show from 0 to 1."},
	"sound": {"type": "data", "required": true, "blurb": "What it sounds like: parts of a `sound`, one or a few."},
	"full": {"type": "centimeters", "default": 6.0, "blurb": "How near it is at its own loudness (m); farther, it falls away."},
	"carries": {"type": "centimeters", "default": 120.0, "blurb": "How far off it is last heard (m)."},
	"behind": {"type": "fraction", "default": 0.0,
		"blurb": "How much stands between: 0 open water or air, 0.5 a window, 1 a thick wall."},
	"level": {"type": "number", "min": -40.0, "max": 40.0, "default": 0.0,
		"blurb": "Louder or quieter than it would be (dB): at 0 any of them is plainly heard close by."}}}
const WATER := {"type": "fraction", "default": 0.0,
	"blurb": "How far under water it is all heard: 0 in air, 1 deep down, muffled, near things round and far ones a murmur."}

## How many samples are made at a time, where each spot is worked out once.
const CHUNK := 512
## The most spots sounding along one way, and how often along it each is asked how loud it is to choose them.
const MOST := 8
const ASKED := 12
## The shortest one way's spots take to become the next one's (s), and how long one takes to come in or go out by its `during`.
const CUT := 0.12
const EASE := 1.0
## How far before or behind a pane a crack heard is still struck on it, of its radius.
const ON_IT := 0.25
## Quieter than this it is not heard at all (a gain).
const LEAST := 0.004
## How much later the far ear hears what is wholly to one side (s).
const LATE := 0.0005
## Where a sound's top is taken off (Hz), close by and as far as it carries: in air, and deep under water.
const OPEN := Vector2(9000.0, 2600.0)
const DEEP := Vector2(1700.0, 420.0)
## Where the field's is, deep under water.
const DEEP_FIELD := 620.0
## How much of that is left behind a thick wall and behind the head, and how loud a sound is behind the wall.
const WALLED := 0.3
const TURNED := 0.65
const THROUGH_WALL := 0.4
## How much of the spots is the space round them.
const ROUND := 0.3
## Under this much water nothing is left of a sound's top, and the spots are made at half the rate: half the work.
const SLOWER := 0.5
## How loud a creature's own sound is as it glides, beside as it works its hardest.
const GLIDING := 0.12
## What each part is brought up by (dB), so that any of them is heard about as loud close by at a `level` of 0: a field makes its
## parts as far apart as they are in life. A part of another `kind` by that kind's.
const EVEN := {"hum": 13.0, "works": 30.0, "works drums": 14.0, "creaks": 25.0, "drips": 26.0, "drips coins": 14.0,
	"stream": 14.0, "fire": 8.0, "static": 20.0, "wind": 4.0, "water": 7.0, "rain": 10.0, "throng": 14.0, "bells": 4.0,
	"morse": 18.0, "drone": -6.0, "insects": 10.0, "creatures": 12.0, "glass": 14.0}
## What a spot's sound is written in, part by part.
const PARTS := {
	"hum": "`size`", "works": "`size`, `beat` (s, the one they keep), `kind`", "creaks": "`size`, `often` 0-1",
	"drips": "`size`, `often` 0-1, `kind`", "stream": "`size`", "fire": "`size`", "static": "`size`",
	"wind": "`through`, `level` 0-1", "water": "`size`, `kind`", "throng": "`kind`, `size`", "drone": "`size`, `pitch` (Hz)",
	"morse": "`says` (the words), `speed` (words a minute), `pitch` (Hz), `rest` (s before it is sent again)",
	"glass": "`at` (the second of the show it cracks), `size`; where it stands on a row's polished face (`mirrors`), that face is seen to crack from there",
	"creatures": "a list of {`name`, `size`, `calls`, `rate` (a minute)}"}
## How the rows an episode keeps of its field's sounds name a spot ([constant SoundField.TUNED]).
const KEY := "at "


## One spot as it is said, its places in the units of the ways.
class Spot:
	var name := ""
	var at := PackedVector3Array()
	var by := ""
	var moves := false
	var during := Vector2(0.0, 1.0)
	var sound := {}
	var full := 6.0
	var gone := 120.0
	var behind := 0.0
	var level := 1.0


## What is said of an episode: its spots, how far under water, and what tells it from another.
class Said:
	var spots: Array[Spot] = []
	var water := 0.0
	var key := ""

	func none() -> bool:
		return spots.is_empty() and water <= 0.0


## What is heard of a spot at a moment: how loud, which side (-1 the left to 1), where its top is taken off (Hz), how far (0 at
## it to 1 as far as it carries).
class Heard:
	var loud := 0.0
	var side := 0.0
	var top := 1000.0
	var far := 1.0


## One spot sounding from one of its places over some of the show.
class Sounding:
	var spot: Spot
	var place := 0
	var from := 0.0
	var to := 0.0
	var synth: SynthPlace = null
	var was: Heard = null
	var low := Vector2.ZERO
	var held := PackedFloat32Array()


var _said: Said
var _views: Earshot = null
var _soundings: Array[Sounding] = []
var _planned := false
var _dial := 0.5
var _closed := 1.0
var _slower := 1                  # samples of the place's to one of a spot's
var _room: BlockVoices = null     # the space round the spots
var _spots_gain := 0.0
var _last := Vector2.ZERO         # the spots' sample before, in each ear


## As [method SynthPlace._init], with the spots [param said] heard along the ways of [param earshot] (null: none is).
func _init(sound: Dictionary, wind: Dictionary, seed: int, sample_rate: int, t0 := 0.0, ride := {},
		earshot: Earshot = null, said: Said = null) -> void:
	super(sound, wind, seed, sample_rate, t0, ride, earshot)
	_said = said if said != null else Said.new()
	_views = _earshot
	_slower = 2 if _said.water >= SLOWER else 1
	_room = BlockVoices.new(_sr / float(_slower), CHUNK / _slower, seed)
	_room.space(Soundscape.SPACE_LINES, Soundscape.SPACE_TAIL, Soundscape.SPACE_DARK)
	set_level(0.5)


## What [param file] (a `distributions.json` as written) says is heard where in it, as a hand has it in [param tuned] (`at
## <name>` -> `{on, level}`).
static func said_of(file: Variant, tuned: Variant = null) -> Said:
	var out := Said.new()
	var heard := DataPath.record((file as Dictionary).get("heard")) if file is Dictionary else {}
	if Schema.is_number(heard.get("water")):
		out.water = clampf(float(heard["water"]), 0.0, 1.0)
	var how := DataPath.record(tuned)
	for raw: Variant in heard.get("places", []) if heard.get("places") is Array else []:
		if not raw is Dictionary or not (raw as Dictionary).get("sound") is Dictionary:
			continue
		var d: Dictionary = Schema.filled(raw, SCHEMA)
		var mine := DataPath.record(how.get(KEY + String(d["name"])))
		if mine.get("on", true) == false:
			continue
		var s := Spot.new()
		s.name = String(d["name"])
		s.by = String(d["by"])
		for p: Variant in d["at"]:
			if p is Array and (p as Array).size() == 3:
				s.at.append(Vector3(float(p[0]), float(p[1]), float(p[2])) * Earshot.METER)
		s.moves = bool(d["moves"]) and s.at.size() > 1
		if (d["during"] as Array).size() == 2:
			s.during = Vector2(float(d["during"][0]), float(d["during"][1]))
		s.sound = _evened(Soundscape.sanitize(d["sound"]))
		s.full = maxf(float(d["full"]), 0.1) * Earshot.METER
		s.gone = maxf(float(d["carries"]) * Earshot.METER, s.full * 1.01)
		s.behind = float(d["behind"])
		s.level = db_to_linear(float(d["level"]) + float(mine.get("level", 0.0)))
		if not s.sound.is_empty() and (not s.at.is_empty() or not s.by.is_empty()):
			out.spots.append(s)
	if not out.none():
		out.key = JSON.stringify([heard.get("places"), out.water, how]).sha256_text().left(12)
	return out


## The panes [param file] is heard to break: where each is struck, in the units of the ways, and when (s), a Vector4 each.
static func cracks_of(file: Variant) -> PackedVector4Array:
	var out := PackedVector4Array()
	for s in said_of(file).spots:
		for x: Dictionary in Soundscape.layers_of(s.sound, "glass"):
			for p in s.at:
				out.append(Vector4(p.x, p.y, p.z, float(x["at"])))
	return out


## Those of [param glasses] that one of [param cracks] ([method cracks_of]) is struck on told to break then, and where.
static func cracked(glasses: Array[MirrorGlass], cracks: PackedVector4Array) -> void:
	for glass in glasses:
		var face := glass.transform
		var up := glass.get_parent()
		while up is Node3D:
			face = (up as Node3D).transform * face
			up = up.get_parent()
		for c in cracks:
			var on := face.affine_inverse() * Vector3(c.x, c.y, c.z)
			if Vector2(on.x, on.y).length() <= 1.0 and absf(on.z) < ON_IT:
				glass.breaking(c.w, Vector2(on.x, on.y))


# Sound `sound` with each of its parts brought up as [constant EVEN] says.
static func _evened(sound: Dictionary) -> Dictionary:
	for part: String in EVEN:
		var each: Array = sound[part] if part == "creatures" and sound.has(part) else Soundscape.layers_of(sound, part)
		for x: Dictionary in each:
			var kind := "%s %s" % [part, x.get("kind", "")]
			x["volume"] = float(x.get("volume", 0.0)) + float(EVEN.get(kind, EVEN[part]))
	return sound


## Spot [param d] as written, in a line: what sounds, and how far off it is heard. (Its side is the camera's to say.)
static func line_of(d: Dictionary) -> String:
	var parts := PackedStringArray()
	var sound := Soundscape.sanitize(d.get("sound"))
	for part: String in Soundscape.LAYERS:
		var each: Array = sound.get(part, []) if part == "creatures" else Soundscape.layers_of(sound, part)
		for x: Dictionary in each:
			parts.append(", ".join(PackedStringArray(x["calls"])) if part == "creatures"
				else String(x["kind"]) if x.has("kind") else "machines" if part == "works" else part)
	var all := ", ".join(parts)
	return "%s, heard from the camera up to %d m off%s." % [all.left(1).to_upper() + all.substr(1),
		roundi(float(d.get("carries", 120.0))), ", going with its creature" if not String(d.get("by", "")).is_empty() else ""]


## What a spot may sound like, for who writes one: `[{name, what}]`.
static func told() -> Array:
	var out: Array = []
	for part: String in PARTS:
		var kinds: Dictionary = {"works": Soundscape.WORKINGS, "drips": Soundscape.DRIPS, "wind": Soundscape.THROUGH,
			"water": Soundscape.WATERS, "throng": Soundscape.THRONGS, "creatures": Soundscape.CALLS}.get(part, {})
		out.append({"name": part, "what": "{%s} - %s%s" % [PARTS[part], Soundscape.LAYERS[part],
			" (%s)" % ", ".join(PackedStringArray(kinds.keys())) if not kinds.is_empty() else ""]})
	return out


## What is wrong with the `heard.places` of [param file], a line each: a spot with nothing to sound or nowhere to be, one no way
## comes near enough to hear.
static func problems(file: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	var heard := DataPath.record((file as Dictionary).get("heard")) if file is Dictionary else {}
	if not heard.has("places"):
		return out
	if not heard["places"] is Array:
		out.append("heard.places: a list, each {name, at, sound, ...}")
		return out
	var ear := Earshot.of(file, 1, 100.0)
	if ear == null:
		out.append("heard.places: heard from the camera, so only where world.passes has `only` true and every way a path of its own")
	var names := {}
	var i := -1
	for raw: Variant in heard["places"]:
		i += 1
		var d := DataPath.record(raw)
		var name := String(d.get("name", "")).strip_edges()
		var at := "heard.places[%d]%s" % [i, " (%s)" % name if not name.is_empty() else ""]
		if name.is_empty():
			out.append("%s: a `name`" % at)
		elif names.has(name):
			out.append("%s: another has that name" % at)
		names[name] = true
		var why := PackedStringArray()
		if not d.get("sound") is Dictionary or Soundscape.sanitize(d["sound"], why).is_empty():
			out.append("%s.sound: parts of a sound, `{\"hum\": {\"size\": 0.4}}`" % at)
		for w in why:
			out.append("%s.sound: %s" % [at, w])
		var by := String(d.get("by", ""))
		var spots := (d.get("at", []) as Array) if d.get("at") is Array else []
		if not spots.all(_is_place):
			out.append("%s.at: places, [[x, y, z], ...]" % at)
			continue
		if by.is_empty() and spots.is_empty():
			out.append("%s: `at`, where it is, or `by`, the creature that leads the ways" % at)
			continue
		if ear == null:
			continue
		if not by.is_empty() and not ear.ways.any(func(w: Earshot.Way) -> bool: return Earshot.led_by(w) == by):
			out.append("%s.by: \"%s\" leads none of the ways" % [at, by])
			continue
		if not why.is_empty() or not d.get("sound") is Dictionary:
			continue
		var one := said_of({"heard": {"places": [d]}})
		var heard_once := false
		for w in ear.ways.size():
			for k in one.spots[0].at.size() if not one.spots.is_empty() and by.is_empty() else 1:
				if by.is_empty() and not one.spots.is_empty():
					heard_once = heard_once or _loudest(ear, one.spots[0], k, w, 100.0, one.water) > LEAST
				else:
					heard_once = true
		if not heard_once:
			out.append("%s: no way comes near enough to hear it (it `carries` %s m)" % [at, str(d.get("carries", 120))])
	return out


static func _is_place(p: Variant) -> bool:
	return p is Array and (p as Array).size() == 3 and (p as Array).all(Schema.is_number)


func active() -> bool:
	return super() or (_views != null and not _said.spots.is_empty())


func set_level(d: float) -> void:
	super(d)
	_dial = clampf(d, 0.0, 1.0)
	if _said != null and _said.water > 0.0:
		var fc := minf(exp(lerpf(log(lerpf(2400.0, 12000.0, _dial)), log(DEEP_FIELD), _said.water)), _sr * 0.45)
		_bright = 1.0 - exp(-TAU * fc / _sr)


func render_ahead(n: int) -> Array:
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	if _views != null and not _said.spots.is_empty() and not _planned:
		_plan_soundings()
	for i in ceili(float(n) / float(CHUNK)):
		var t := _t0 + float(_n) / _sr
		var under: Array = super.render_ahead(CHUNK)
		var bl: PackedFloat32Array = under[0]
		var br: PackedFloat32Array = under[1]
		if _planned:
			_spots_over(t, bl, br)
		l.append_array(bl)
		r.append_array(br)
	return [l, r]


# The spots over the chunk from show time `t`, laid into `bl` and `br`: together at their own rate ([constant SLOWER]), in the
# space round them, then brought to the place's level and rate.
func _spots_over(t: float, bl: PackedFloat32Array, br: PackedFloat32Array) -> void:
	var n := CHUNK / _slower
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	l.resize(n)
	r.resize(n)
	for v in range(_soundings.size() - 1, -1, -1):
		var one := _soundings[v]
		if one.to <= t:
			_soundings.remove_at(v)
		elif one.from < t + float(CHUNK) / _sr:
			_sound_one(one, t, l, r)
	_room.left = l
	_room.right = r
	_room.run_space(ROUND)
	l = _room.left
	r = _room.right
	var g := _spots_gain
	var now := _gain * smoothstep(0.0, Soundscape.FADE, t + float(CHUNK) / _sr - _t0)
	var dg := (now - g) / float(n)
	_spots_gain = now
	var x := _last.x
	var y := _last.y
	if _slower == 1:
		for i in n:
			bl[i] += l[i] * g
			br[i] += r[i] * g
			g += dg
	else:
		for i in n:
			var a := l[i] * g
			var b := r[i] * g
			g += dg
			bl[i * 2] += (x + a) * 0.5
			br[i * 2] += (y + b) * 0.5
			bl[i * 2 + 1] += a
			br[i * 2 + 1] += b
			x = a
			y = b
		_last = Vector2(x, y)
	_close(bl, br)


# --- which are heard, and when ------------------------------------------------------------------------------------------


# Every spot heard along the ways, each of its places a sounding: the nearest of each way, one heard over two ways in a row going
# on.
func _plan_soundings() -> void:
	_planned = true
	var length := _views.length
	var last := {}
	for w in _views.ways.size():
		var from := _views.ways[w].from
		# (the last way's go on with it, where the show is played past its own length)
		var to := INF if w + 1 >= _views.ways.size() else _views.ways[w + 1].from + maxf(_views.ways[w].glide, CUT)
		var loud: Array = []
		for si in _said.spots.size():
			var spot := _said.spots[si]
			for k in 1 if spot.moves or not spot.by.is_empty() else spot.at.size():
				var most := _loudest(_views, spot, k, w, length, _said.water)
				if most > LEAST:
					# (by how near they are heard, a creature's own first: a level makes up for a sound that is faint as made)
					loud.append([most / spot.level if spot.by.is_empty() else INF, si, k])
		loud.sort_custom(func(a: Array, b: Array) -> bool:
			return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and [a[1], a[2]] < [b[1], b[2]]))
		for one: Array in loud.slice(0, MOST):
			var id := [one[1], one[2]]
			if last.has(id) and (last[id] as Sounding).to >= from:
				(last[id] as Sounding).to = to
				continue
			var v := Sounding.new()
			v.spot = _said.spots[int(one[1])]
			v.place = int(one[2])
			v.from = from
			v.to = to
			last[id] = v
			_soundings.append(v)


# The loudest place `k` of `spot` is along way `w` of `ear`, in a show `length` seconds long.
static func _loudest(ear: Earshot, spot: Spot, k: int, w: int, length: float, water: float) -> float:
	var most := 0.0
	var way := ear.ways[w]
	for i in ASKED + 1:
		var t := way.from + way.lasts * float(i) / float(ASKED)
		most = maxf(most, _from_way(ear, spot, k, w, minf(t, length), length, water).loud)
	return most


# What is heard of place `k` of `spot` at show time `t` from way `w`'s camera alone.
static func _from_way(ear: Earshot, spot: Spot, k: int, w: int, t: float, length: float, water: float) -> Heard:
	var out := Heard.new()
	var way := ear.ways[w]
	var begins := spot.during.x * length
	var ends := spot.during.y * length
	var g := spot.level
	if begins > 0.0:
		g *= smoothstep(begins, begins + EASE, t)
	if ends < length:
		g *= 1.0 - smoothstep(ends - EASE, ends, t)
	if g <= 0.0:
		return out
	var there := Vector3.ZERO
	if not spot.by.is_empty():
		if Earshot.led_by(way) != spot.by:
			return out
		var led := ear.led_of(way)
		there = led.place(t - way.from)
		g *= lerpf(GLIDING, 1.0, led.gait(t - way.from).works)
	elif spot.moves:
		there = _along(spot.at, inverse_lerp(begins, ends, t))
	else:
		there = spot.at[k]
	var shot := ear.shot_of(way, t)
	var to := there - shot.eye
	var off := to.length()
	if off >= spot.gone:
		return out
	var ahead := (shot.at - shot.eye).normalized()
	var on := to / off if off > 1e-5 else ahead
	var across := ahead.cross(Vector3.UP)
	var front := smoothstep(-1.0, 0.2, on.dot(ahead))
	out.far = off / spot.gone
	out.side = on.dot(across.normalized()) if across.length() > 1e-4 else 0.0
	out.loud = g * spot.full / maxf(off, spot.full) * (1.0 - smoothstep(spot.gone * 0.5, spot.gone, off)) \
		* lerpf(Earshot.BEHIND, 1.0, front) * lerpf(1.0, THROUGH_WALL, spot.behind)
	var near_top := lerpf(log(OPEN.x), log(DEEP.x), water)
	var far_top := lerpf(log(OPEN.y), log(DEEP.y), water)
	out.top = exp(lerpf(near_top, far_top, sqrt(out.far))) * lerpf(1.0, WALLED, spot.behind) * lerpf(TURNED, 1.0, front)
	return out


static func _along(at: PackedVector3Array, x: float) -> Vector3:
	var k := clampf(x, 0.0, 1.0) * (at.size() - 1)
	var i := mini(int(k), at.size() - 2)
	return at[i].lerp(at[i + 1], k - i)


## What is heard of place [param k] of [param spot] at show time [param t] along the ways of [param ear]: across a cut the way
## gone from and the one come to by their power, its side and its top the louder one's more.
static func heard_at(ear: Earshot, spot: Spot, k: int, t: float, water: float) -> Heard:
	var at := ear.way_at(t)
	var here := _from_way(ear, spot, k, at, t, ear.length, water)
	if at == 0:
		return here
	var u := (t - ear.ways[at].from) / maxf(ear.ways[at - 1].glide, CUT)
	if u >= 1.0:
		return here
	var gone := _from_way(ear, spot, k, at - 1, t, ear.length, water)
	var a := here.loud * sin(u * PI * 0.5)
	var b := gone.loud * cos(u * PI * 0.5)
	var share := a * a / maxf(a * a + b * b, 1e-12)
	here.loud = sqrt(a * a + b * b)
	here.side = lerpf(gone.side, here.side, share)
	here.top = exp(lerpf(log(gone.top), log(here.top), share))
	here.far = lerpf(gone.far, here.far, share)
	return here


# --- one sounding ---------------------------------------------------------------------------------------------------------


# Sounding `v` over the chunk from show time `t`, added into `l` and `r` at the spots' own rate: made, its top taken off, then
# into each ear as loud and as late as it is there, all of it eased from where it was a chunk ago.
func _sound_one(v: Sounding, t: float, l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	var rate := _sr / float(_slower)
	var n := CHUNK / _slower
	var late := int(ceilf(LATE * rate)) + 2
	if v.synth == null:
		v.synth = SynthPlace.new(v.spot.sound, Winds.plan(Winds.sanitize({"strength": 0.5, "gusts": 0.0}),
			hash([_seed, v.spot.name])), hash([_seed, v.spot.name, v.place]), int(rate), t)
		v.synth.bare = true
		v.held.resize(late)
		v.was = heard_at(_views, v.spot, v.place, t, _said.water)
	v.synth.set_level(_dial)
	var made := v.synth.render_ahead(n)
	var now := heard_at(_views, v.spot, v.place, minf(t + float(CHUNK) / _sr, _views.length), _said.water)
	var was := v.was
	v.was = now
	if was.loud <= 0.0:
		was.side = now.side
		if now.loud <= 0.0:
			return
	var ml: PackedFloat32Array = made[0]
	var mr: PackedFloat32Array = made[1]
	var a := 1.0 - exp(-TAU * minf(now.top, rate * 0.45) / rate)
	var x1 := v.low.x
	var x2 := v.low.y
	var line := v.held
	line.resize(late + n)
	for i in n:
		x1 += a * ((ml[i] + mr[i]) * 0.5 - x1)
		x2 += a * (x1 - x2)
		line[late + i] = x2
	v.low = Vector2(x1, x2)
	var e0 := SynthPlace.placed_ears(was.side) * was.loud
	var step := (SynthPlace.placed_ears(now.side) * now.loud - e0) / float(n)
	# (the ear away from it hears it later)
	var d0 := LATE * rate * was.side
	var d1 := LATE * rate * now.side
	var gl := e0.x
	var gr := e0.y
	var pl := float(late) - maxf(d0, 0.0)
	var pr := float(late) - maxf(-d0, 0.0)
	var sl := 1.0 - (maxf(d1, 0.0) - maxf(d0, 0.0)) / float(n)
	var sr := 1.0 - (maxf(-d1, 0.0) - maxf(-d0, 0.0)) / float(n)
	for i in n:
		var j := int(pl)
		var h := line[j - 1]
		l[i] += (h + (line[j] - h) * (pl - j)) * gl
		j = int(pr)
		h = line[j - 1]
		r[i] += (h + (line[j] - h) * (pr - j)) * gr
		gl += step.x
		gr += step.y
		pl += sl
		pr += sr
	v.held = line.slice(n)


# All of it held under the ceiling a place keeps to, closing across a chunk that would pass it and opening slowly.
func _close(bl: PackedFloat32Array, br: PackedFloat32Array) -> void:
	var peak := 0.0
	for i in CHUNK:
		peak = maxf(peak, maxf(absf(bl[i]), absf(br[i])))
	var was := _closed
	var dt := float(CHUNK) / _sr
	_closed = minf(was + (1.0 - was) * (1.0 - exp(-dt / Soundscape.LIMIT_RELEASE)), Soundscape.CEILING / maxf(peak, 1e-9))
	if _closed >= 1.0 and was >= 1.0:
		return
	var step := (_closed - was) / float(CHUNK)
	for i in CHUNK:
		var g := minf(was + step * i, Soundscape.CEILING / maxf(1e-9, maxf(absf(bl[i]), absf(br[i]))))
		bl[i] *= g
		br[i] *= g
