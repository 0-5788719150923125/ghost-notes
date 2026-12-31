extends RefCounted
class_name Earshot

## Earshot - what lives near the ground heard from where the camera is: a cricket or a bird has a spot in the place, and what
## is heard of it follows how far off it is and which side of the frame it is on, as the camera goes by.
##
## For a world seen by its ways alone ([Passes], `only`), whose camera is known at every moment before a frame is drawn, so a
## take is laid the same live and exported. Round each way stand spots of its own: a way shorter than a sound carries has every
## body near it; along a longer one a body is met again further on, moved ahead of the camera while it is out of hearing. Where
## one way hands over to another the two are heard across each other as long as the picture takes, never under [constant CUT]. A
## camera high over the ground hears little of it or nothing ([constant CARRIES]).
##
## The ground is taken level under each way: 0 of its heights, which are over the land where the way says so.
##
## A way a creature leads ([LedWay]) is heard from its camera, as it is seen. What stands at a place of its own is heard by
## [HeardSpots], from these same ways.
##
## Pure; may be asked on a worker, by one asker at a time: another asks a copy ([method own]). Test: tests/world/earshot_unit.gd.

## How far each sort is heard: at its own loudness within the first (m), gone by the second; and how high it sits, from and to.
const CARRIES := {
	"insects": {"full": 32.0, "gone": 230.0, "high": [0.0, 0.4]},
	"small": {"full": 26.0, "gone": 280.0, "high": [2.0, 12.0]},
	"large": {"full": 45.0, "gone": 480.0, "high": [0.0, 1.5]}}
## A creature as large as this, 0 to 1, is `large`: on the ground, and heard farther.
const LARGE := 0.3
## The shortest one way's sounds take to become the next one's (s), a cut's among them.
const CUT := 0.9
## How far aside of a way a body is (m, at least), and up to what share of how far it carries.
const ASIDE := 2.5
const ASIDE_MOST := 0.35
## How much quieter what is wholly behind the camera is (a gain).
const BEHIND := 0.75
## A place's meter in the units its ways are in ([Passes]).
const METER := 0.01

## What is heard of one body at a moment: how loud in each ear (1 its own loudness in both), and how near, 1 beside to 0 gone.
class Heard:
	var ears := Vector2.ZERO
	var near := 0.0

## Each way: its entry ([method Passes.of]), when it begins, how long it lasts and how long it hands over.
class Way:
	var entry := {}
	var line := PackedVector3Array()
	var from := 0.0
	var lasts := 1.0
	var glide := 0.0
	var over := CUT
	## The creature's way it goes with, once asked for ([method led_of]).
	var led: LedWay.Led = null

var ways: Array[Way] = []
## What it was made from, for a bed to know it by.
var key := ""
## How long the show is (s).
var length := 0.0
var _seed := 0


## The earshot of an episode whose `distributions.json` is [param file], drawn with [param seed], in a show [param length]
## seconds long: null where its camera is not known ahead from these (not seen by its ways alone, one that follows a street or
## a form, no length yet), where all is heard as its field says. [param shots] is a hand's own of its shots ([method Cuts.over]).
static func of(file: Variant, seed: int, length: float, shots := {}) -> Earshot:
	var world: Variant = (file as Dictionary).get("world") if file is Dictionary else null
	var said: Variant = (world as Dictionary).get("passes") if world is Dictionary else null
	if length <= 0.0 or not said is Dictionary or (said as Dictionary).get("only", false) != true \
			or not (said as Dictionary).get("ways") is Array:
		return null
	var none: Array[RoundForm] = []
	var list: Array = Passes.of(said, none, null, [], {}, Ebb.of(file)).get("list", [])
	if list.is_empty() or list.size() != ((said as Dictionary)["ways"] as Array).size():
		return null
	list = Cuts.over(list, shots)
	var out := Earshot.new()
	out._seed = seed
	out.length = length
	out.key = JSON.stringify([said, length] if shots.is_empty() else [said, length, shots]).sha256_text().left(12)
	var starts := Cameras.turn_starts(list, length, seed)
	for i in starts.size():
		var w := Way.new()
		w.entry = list[int((starts[i] as Array)[1])]
		w.line = w.entry["line"]
		w.from = float((starts[i] as Array)[0])
		var glide := float(w.entry["glide"])
		w.glide = glide
		w.over = maxf(glide, CUT)
		w.lasts = maxf((float((starts[i + 1] as Array)[0]) + glide if i + 1 < starts.size() else length) - w.from, 0.1)
		out.ways.append(w)
	return out


## It again, for another to ask at the same time.
func own() -> Earshot:
	var out := Earshot.new()
	out._seed = _seed
	out.length = length
	out.key = key
	for w in ways:
		var one := Way.new()
		for k: String in ["entry", "line", "from", "lasts", "glide", "over"]:
			one.set(k, w.get(k))
		out.ways.append(one)
	return out


## Which way is seen at show time [param t]: the last begun.
func way_at(t: float) -> int:
	var at := 0
	for i in ways.size():
		if ways[i].from <= t:
			at = i
	return at


## The creature that leads [param way], "" for none.
static func led_by(way: Way) -> String:
	return String((way.entry["led"] as Dictionary)["by"]) if way.entry.has("led") else ""


## The creature's way [param way] goes with, null where none leads it.
func led_of(way: Way) -> LedWay.Led:
	if way.led == null and way.entry.has("led"):
		way.led = LedWay.of(way.entry["led"], way.line, way.lasts, float(way.entry["lens"]), float(way.entry["miniature"]),
			int(way.entry["salt"]), way.from)
	return way.led


## The camera's shot along [param way] at show time [param t].
func shot_of(way: Way, t: float) -> EyeShot:
	var led := led_of(way)
	return led.shot(t - way.from) if led != null else Passes.shot((t - way.from) / way.lasts, way.entry)


## What is heard at show time [param t] of body [param body] of the sounds [param of] (their name), of sort [param sort]
## ([constant CARRIES]).
func heard(t: float, sort: String, of: String, body: int) -> Heard:
	var out := Heard.new()
	var at := way_at(t)
	var u := 1.0
	if at > 0:
		u = clampf((t - ways[at].from) / ways[at - 1].over, 0.0, 1.0)
	_add(out, at, t, sort, of, body, sin(u * PI * 0.5))
	if u < 1.0:
		_add(out, at - 1, t, sort, of, body, cos(u * PI * 0.5))
	return out


# What is heard of it along way `at`, `share` of it, added to `out` (two ways' by their power: they are two places).
func _add(out: Heard, at: int, t: float, sort: String, of: String, body: int, share: float) -> void:
	var w := ways[at]
	var c: Dictionary = CARRIES[sort]
	var x := Passes.eased((t - w.from) / w.lasts, float(w.entry.get("sets_off", 0.0)))
	var shot := shot_of(w, t)
	var to := spot(at, x, sort, of, body) - shot.eye
	var off := to.length() / METER
	var full := float(c["full"])
	var gone := float(c["gone"])
	if off >= gone or share <= 0.0:
		return
	var loud := full / maxf(off, full) * (1.0 - smoothstep(gone * 0.5, gone, off)) * share
	var ahead := (shot.at - shot.eye).normalized()
	var way := to.normalized() if off > 0.01 else ahead
	var side := ahead.cross(Vector3.UP)
	var ears := SynthPlace.placed_ears(way.dot(side.normalized()) if side.length() > 1e-4 else 0.0)
	ears *= loud * lerpf(BEHIND, 1.0, smoothstep(-1.0, 0.2, way.dot(ahead)))
	out.ears = Vector2(sqrt(out.ears.x * out.ears.x + ears.x * ears.x), sqrt(out.ears.y * out.ears.y + ears.y * ears.y))
	out.near = maxf(out.near, (1.0 - off / gone) * share)


## Where that body is (in the units of the ways) while the camera is [param x] (0 to 1) along way [param at].
func spot(at: int, x: float, sort: String, of: String, body: int) -> Vector3:
	var line := ways[at].line
	var c: Dictionary = CARRIES[sort]
	var gone := float(c["gone"]) * METER
	var long := line[0].distance_to(line[1]) * (line.size() - 1)
	var first := Roll.unit(_seed, "%s %d along way %d" % [of, body, at])
	var s := lerpf(-0.15, 1.15, first) * long
	var lap := 0
	if long > gone:
		# (met again every two reaches: what changes its spot is then as far off as it carries)
		lap = roundi(x * long / (gone * 2.0) - first)
		s = (float(lap) + first) * gone * 2.0
	var k := clampi(int(s / long * (line.size() - 1)), 0, line.size() - 2)
	var step := line[k + 1] - line[k]
	var on := line[k] + step.normalized() * (s - long * k / (line.size() - 1))
	var flat := Vector3(step.x, 0.0, step.z).normalized()
	if flat.length() < 0.5:
		flat = Vector3.FORWARD
	var r := Roll.unit(_seed, "%s %d aside %d %d" % [of, body, at, lap]) * 2.0 - 1.0
	var aside := signf(r) * (ASIDE + r * r * float(c["gone"]) * ASIDE_MOST) * METER
	var high := lerpf(float(c["high"][0]), float(c["high"][1]), Roll.unit(_seed, "%s %d high %d %d" % [of, body, at, lap]))
	on += flat.cross(Vector3.UP) * aside
	return Vector3(on.x, high * METER, on.z)
