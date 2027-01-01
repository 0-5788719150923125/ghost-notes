extends RefCounted
class_name PropBody

## PropBody - a small agent whose body is a designed prop ([constant SmallAgent.MAKERS] `prop`, data/small_agents/creature.json):
## the prop of the Dex its value `body` names by its name ([ThingLibrary]; a key of a thing the episode's plan has, `creature_2`,
## is the make playing it there, [PropMakes]) - built off the tree once and drawn by instancing ([InstancedProps]), alone or as a
## school of `many`. A frame tells its [Follower] the agent's spine ([method Follower.follow]); nothing is shown until the prop is
## built, and nothing where the episode has no such thing.
##
## Alone, it is turned the way the middle of its spine goes, banked into the turn and swaying as `sway` says; one designed upright
## (taller than it is long, a squid) stays upright, turned only the way it goes across. Its fins, wings and flippers flap and its
## tail and arms sweep as `beats` and `beat` say, by the names of what they are made of ([method beat_of], prop_common.gdshaderinc
## `beat_part`).
##
## ONE ALONE WITH A TAIL SWIMS WITH THE WHOLE OF ITS BODY: a wave runs from its head to its tail, `sway` deep and `beats` a second
## ([method sways]), and it bends into its turns ([method bent]); every part goes with the skin it is on, its tail fin the last of
## it (`swims`). One that leads the camera has its beat and its turns from its way ([method LedWay.Led.gait]), so they quicken
## with its kicks and never start over, and its lure swings on its stalk with all that its head does and the water does to it, the
## threads at its end trailing after it and the whiskers under its chin going the same way ([method LedWay.Led.hung],
## [method dangled]).
##
## ITS EYES DART where its prop has an eye and a pupil on it ([constant EYES], [constant PUPILS]) and it is alone: each pupil
## goes over its eye from one thing to the next and holds there ([method gazes]). ITS JAW HANGS AND SHUTS where parts of it are
## named for one ([constant JAWS]): it breathes with it, and now and then gapes and snaps ([method gapes]).
##
## ONE THAT IS `soft` (a squid) goes straight before and gives behind: the wave grows down its length, across and up and down, its
## body swells and draws in as it breathes, its fins ripple, and its arms trail apart and together, each in its own time
## (prop_common.gdshaderinc, `softened`).
##
## A school keeps each one at a place of its own in a long ball round the spine, drawn from the agent's number, so a turn runs
## back through them as a flock's does ([FlockBody]); each darts a little about its place as `restless` says.
##
## ONE THAT CARRIES A LIGHT (`bright`) throws it on what it passes, from its lure where its prop has one ([constant LURES]), else
## from over its head: as far as `reach`, or as the way it leads the camera on says ([method Follower.led], [LedWay]), falling off
## the more slowly the farther it goes ([method falls]), so a light that fills a hall never burns out what is beside it. Its own
## body is lit by a small one of its own, on a layer the great one leaves out.
##
## One that comes within [constant LENS_CLEAR] of its lengths of the camera shrinks away into its middle, never cut by the lens;
## one on a written way only where its side is all but at the lens ([method clears]).
##
## The prop is made a centimeter to the meter, its head toward +z: each one is scaled so its longest side is the agent's
## `length` (a thing designed upright, a squid rising, stays upright).
##
## Test: tests/world/prop_body_unit.gd.

const PROPORTIONS := {"type": "record", "required": true, "blurb": "None: its body is a prop.", "fields": {}}
## A school's halves: aside, up, along (shares of its length), as a flock's ball.
const HALF := Vector3(0.3, 0.16, 0.42)
## How far one sways from side to side at a Sway of 1 (radians).
const SWAY := 0.35
## How many times a second one of [constant SWAY_LONG] sways; a longer one slower.
const SWAY_RATE := 1.6
const SWAY_LONG := 0.1
## How near the lens one may come, in its own lengths, before it shrinks away (whole at twice this): nearer, the lens's near
## plane would cut it into slices.
const LENS_CLEAR := 2.5
## ...and one that goes a written way, which is meant to be as near as it is: its own body all but at the lens, and how many times
## as far it is whole.
const LED_CLEAR := 0.7
const LED_WHOLE := 1.3
## ...or so far from its nearest side, in its lengths, from where it begins to come back to where it is whole: a great one a long
## way off is no nearer the lens for being long.
const LED_SIDE := Vector2(0.2, 0.35)
## The part its light is in, by its name.
const LURES := {"lure": true, "lantern": true, "lamp": true, "light": true, "bulb": true}


## Which of the parts named [param names] its light is in: the one named the likest a lure, the first word of [constant LURES]
## there is, a part named just so before one whose name holds it (a lantern, and not the lights along its flank); "" none.
static func lure_among(names: PackedStringArray) -> String:
	for word: String in LURES:
		for whole: bool in [true, false]:
			for n in names:
				var is_it := ColorSets.part_for(n, {word: true}) == word
				if is_it and (not whole or n.to_lower() == word):
					return n
	return ""


## The visual layer of one that carries a light, beside the world's: its great light leaves that out.
const LIT_LAYER := 1 << 10
## The visual layer of a lamp's glow ([method Follower._sparks]), which the shot a dissolve fades away leaves out: one that leads
## the new shot is already there, and its glow, never small however far off, would be a star in the old one.
const SPARK_LAYER := 1 << 13
## How many times as bright its light may be five of its lengths off as a third of the way out.
const FALLS := 3.0
## The parts that flap as it goes, about the middle of its body (a wing, a fin, a flipper), and those that sweep from side to
## side (a tail, an arm), by their names ([method ColorSets.part_for]).
const FLAPS := {"wing": true, "wings": true, "fin": true, "fins": true, "flipper": true, "flippers": true}
## The parts that ripple in place of either: a fin made as a loft that begins and ends at its root ([constant WAVY]).
const FRILLS := {"frill": true, "frills": true}
const SWEEPS := {"tail": true, "tails": true, "fluke": true, "flukes": true, "arm": true, "arms": true, "tentacle": true,
	"tentacles": true}


## The waves down a frill (prop_common.gdshaderinc, `ripples`): how many of them there are along it, how deep (a share of how
## far it stands out), how fast they run at rest (a second) and for each beat of the tail; and how far one at its side sculls
## (radians), and how fast (a second).
const WAVY := {"many": 1.7, "deep": 0.2, "idles": 0.42, "beats": 0.55, "sculls": 0.34, "sculled": 0.55}
## The wave down one that swims: how many of it there are from its nose to its tail, and how deep it is at its nose, down its
## length and along that squared (shares of its length): least behind its head, most at its tail.
const WAVES := 0.95
const DEEP := Vector3(0.02, -0.06, 0.135)
## ...the Sway it is that deep at, how much of it is left as it glides, and where down its length it bends about.
const DEEP_AT := 0.35
const GLIDES := 0.3
const BENDS_ABOUT := 0.35
## The glow round the lure of one that leads the camera: how wide (its own lengths), and how far it lights (its own lengths) as
## that is at its full.
const SPARK := preload("res://shaders/lamp_spark.gdshader")
const SPARK_WIDE := 0.22
const SPARK_AT := 60.0
## How far a beat more takes one that swims against the water (its lengths).
const STRIDE := 0.8
## The part its lure hangs from, and the most that swings (radians).
const STALKS := {"stalk": true, "stem": true, "rod": true}
## The parts that open with its mouth, `jaw` in their names (its lower jaw, `jaw_tooth`), turning about the top of the back of it.
const JAWS := {"jaw": true, "jaws": true}
## How it moves its jaw: how far each breath opens it (degrees) and how long one takes (s), how far a gape does, how often one
## comes about, and how long it takes to open, stays and shuts.
const GAPES := {"breath": 2.2, "breathes": 3.4, "gape": 15.0, "every": 9.0, "opens": 1.5, "stays": 0.7, "shuts": 0.28}
const DANGLES_MOST := 0.8
## ...and the most its arch turns about itself (radians).
const TWISTS_MOST := 0.7
## A fin laid back from a bar: how far aside of the bar it still gives (shares of the body's length), how softly it begins to, and
## how far clear of the bar it keeps; and how many bars it minds at once.
const LAID_BY := 0.16
const LAID_SOFT := 0.02
const LAID_CLEAR := 0.06
const BARS := 2
## The eye and what looks out of it, how far that turns either way (radians, across and up), how often it goes to something else
## (s), how much of the time it stays where it is, and how long it takes over it (s).
const EYES := {"eye": true, "eyes": true, "eyeball": true}
const PUPILS := {"pupil": true, "pupils": true}
const GAZES := Vector2(0.34, 0.24)
const GAZES_EVERY := 0.85
const GAZES_STAY := 0.35
const GAZES_IN := 0.07


## How far its jaw hangs open at show time [param t] (degrees), drawn by [param salt]: a little with each breath, and now and then
## a slow gape that snaps shut.
static func gapes(t: float, salt: int) -> float:
	var out := float(GAPES["breath"]) * (0.5 - 0.5 * cos(TAU * (t / float(GAPES["breathes"]) + 0.12 * sin(t * 0.41 + salt))))
	var every := float(GAPES["every"])
	var turn := floorf(t / every)
	var r := func(k: int) -> float: return float(absi(hash([salt, "gape", int(turn), k])) % 1024) / 1023.0
	var opens := float(GAPES["opens"])
	var stays := float(GAPES["stays"]) * (0.4 + 1.6 * float(r.call(0)))
	var shuts := float(GAPES["shuts"])
	var into := t - turn * every - float(r.call(1)) * (every - opens - stays - shuts)
	var wide := smoothstep(0.0, opens, into) * (1.0 - smoothstep(opens + stays, opens + stays + shuts, into))
	return out + float(GAPES["gape"]) * (0.3 + 0.7 * float(r.call(2))) * wide


## Which way its eyes are turned at show time [param t] (radians, toward its own left and up), drawn by [param salt]: held, then
## in a moment somewhere else.
static func gazes(t: float, salt: int) -> Vector2:
	var k := int(floorf(t / GAZES_EVERY))
	var h := hash([salt, "goes", k])
	var goes := (k + float(h % 1000) / 1000.0 * 0.7) * GAZES_EVERY
	return _gaze(k - 1, salt).lerp(_gaze(k, salt), smoothstep(0.0, GAZES_IN, t - goes))


static func _gaze(k: int, salt: int) -> Vector2:
	for back in 6:
		var h := hash([salt, "looks", k - back])
		if float(h % 1000) / 1000.0 >= GAZES_STAY:
			return Vector2(float((h >> 10) % 1000) / 500.0 - 1.0, float((h >> 20) % 1000) / 500.0 - 1.0) * GAZES
	return Vector2.ZERO


## How far aside the wave down one that swims is at [param u] (0 its nose, 1 its tail) at [param phase] (a share of its length).
static func sways(u: float, phase: float) -> float:
	return (DEEP.x + DEEP.y * u + DEEP.z * u * u) * sin(phase - WAVES * TAU * u)


## How deep that is for how hard its tail works, [param works] (0 to 1).
static func works_at(works: float) -> float:
	return lerpf(GLIDES, 1.0, works)


## How far aside its head is at [param phase], its tail working [param works] and its body bent [param bend], for one that sways
## [param deep] of the wave (a share of its length): what its lure hangs from.
static func head_sways(phase: float, works: float, bend: float, deep: float) -> float:
	return sways(0.0, phase) * deep * works_at(works) + bent(0.0, bend)


## How far aside one bent [param bend] radians over its length is at [param u] (a share of its length), toward the way it turns.
static func bent(u: float, bend: float) -> float:
	return bend * (u - BENDS_ABOUT) * (u - BENDS_ABOUT) * 0.5


## Place [param p] of what hangs from [param root] by its end [param tip], its end left [param lag] behind (all in one space): the
## stalk bent back from its root, ever more toward its end, never stretched; its outer half bent by [param end] besides, and its
## arch turned about itself (w, radians). (prop_common.gdshaderinc has the same.)
static func dangled(p: Vector3, root: Vector3, tip: Vector3, lag: Vector3, end := Vector4.ZERO) -> Vector3:
	var along := tip - root
	return dangles(clampf((p - root).dot(along) / maxf(along.length_squared(), 1e-12), 0.0, 1.0), root, tip, lag, end) * p


## What pushes the end of a stalk by [param lag], as an arched one [param along] (its root to its end) takes it: pushed back along
## itself it rears, pushed forward it dips, as a rod nods, where a straight one would take none of it.
static func nods(lag: Vector3, along: Vector3) -> Vector3:
	var way := along.normalized()
	var over := (Vector3.UP - way * way.y).normalized()
	return lag - over * lag.dot(way)


## ...how it is moved at [param q] of the way from its root (0) to its end (1).
static func dangles(q: float, root: Vector3, tip: Vector3, lag: Vector3, end := Vector4.ZERO) -> Transform3D:
	var along := tip - root
	if along.length() < 1e-6:
		return Transform3D.IDENTITY
	var out := _about(root, along.normalized(), end.w * q)
	var outer := clampf(q * 2.0 - 1.0, 0.0, 1.0)
	out = _left_behind(root + along * 0.5, along * 0.5, Vector3(end.x, end.y, end.z), outer * outer) * out
	return _left_behind(root, along, lag, q * (3.0 - q) * 0.5) * out


static func _left_behind(from: Vector3, along: Vector3, by: Vector3, share: float) -> Transform3D:
	var axis := along.cross(by)
	var far := axis.length() / along.length_squared()
	return _about(from, axis.normalized(), DANGLES_MOST * tanh(far / DANGLES_MOST) * share) if far >= 1e-6 \
		else Transform3D.IDENTITY


static func _about(at: Vector3, axis: Vector3, turn: float) -> Transform3D:
	var b := Basis(axis, turn)
	return Transform3D(b, at - b * at)


## Place [param p] of a fin (its prop's own space, m) laid back to clear a bar from [param a] to [param b], [param thick] from its
## middle to its skin: [param mid] is the middle of the body, across and up, and [param long] how long it is. What of the fin
## would reach past the bar goes back toward the tail, as much of it as there is; what is well aside of the bar stays.
## (`laid_back` in prop_common.gdshaderinc is the same.)
static func laid_back(p: Vector3, mid: Vector2, long: float, a: Vector3, b: Vector3, thick: float) -> Vector3:
	var rel := Vector2(p.x, p.y) - mid
	var far := rel.length()
	var goes := (b - a).normalized()
	var from := Vector3(mid.x, mid.y, p.z)
	var out := Vector3(rel.x, rel.y, 0.0) / maxf(far, 1e-6)
	var alike := out.dot(goes)
	if far < 1e-5 or alike * alike > 0.999:
		return p
	var s := clampf(((from - a).dot(goes) - alike * (from - a).dot(out)) / (1.0 - alike * alike), 0.0, a.distance_to(b))
	var on := a + goes * s
	var t := (on - from).dot(out)
	if t <= 0.0:
		return p
	var gap := (from + out * t).distance_to(on)
	var near := 1.0 - smoothstep(thick, thick + long * LAID_BY, gap)
	var soft := long * LAID_SOFT
	var past := minf(soft * log(1.0 + exp(minf((far - t + thick + long * LAID_CLEAR) / soft, 40.0))), far) * near
	return from + out * (far - past) - Vector3(0.0, 0.0, past * 0.92)


## How the part named [param part] beats: 1 it flaps, 2 it sweeps, 3 it ripples, 0 it is still (the shader's `beat_part`).
static func beat_of(part: String) -> int:
	if not ColorSets.part_for(part, FRILLS).is_empty():
		return 3
	if not ColorSets.part_for(part, FLAPS).is_empty():
		return 1
	return 2 if not ColorSets.part_for(part, SWEEPS).is_empty() else 0


## How fast the light of one [param one] (m) long falls off as it reaches [param reach] (m): by the distance (1) where that is
## near, ever more slowly as it is farther, five lengths off at most [constant FALLS] times as bright as a third of the way out.
static func falls(one: float, reach: float) -> float:
	var out := reach / maxf(one * 15.0, 1e-6)
	return clampf(log(FALLS) / log(out), 0.2, 1.0) if out > FALLS else 1.0


## How long the agent [param values] (staged: centimeters of its model) is first to last (m): one, or the school.
static func reach(values: Dictionary) -> float:
	var one := float(values["length"]) * 0.01
	var n := many(values)
	if n <= 1:
		return one
	return clampf(one * float(values.get("apart", 2.2)) * FlockBody.FILLS * pow(float(n), 1.0 / 3.0), one, FlockBody.LONGEST)


## How many go together.
static func many(values: Dictionary) -> int:
	return clampi(int(values.get("many", 1)), 1, 200)


## Its body is nothing of itself: what is seen is its [Follower].
static func mesh(_values: Dictionary, _proportions: Dictionary) -> ArrayMesh:
	return ArrayMesh.new()


static func material(_values: Dictionary, _proportions: Dictionary) -> ShaderMaterial:
	return ShaderMaterial.new()


## What follows the spine of agent [param values] (staged), [param length] (m) first to last, the episode's thing built for it
## from [param made_of] (`{dir, makes, seed}`: the episode's folder, the set's makes and its number).
static func follows(values: Dictionary, _proportions: Dictionary, length: float, made_of: Dictionary) -> Node3D:
	return Follower.new(values, length, made_of)


## [param values] drawn small on the dark: as many pale shapes as go together, a fish's outline each.
static func picture(values: Dictionary, _proportions: Dictionary, seed: int, img: Image) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var n := mini(many(values), 24)
	var tint := Color.from_string(String(values.get("color", "#ffffff")), Color.WHITE)
	var c := tint.lerp(Color(0.75, 0.8, 0.85), 0.5)
	var w := float(img.get_width())
	var h := float(img.get_height())
	var each := clampf(0.55 * w / sqrt(float(n)), 6.0, w * 0.6)
	for i in n:
		var at := Vector2(w * 0.5, h * 0.5) if n == 1 else Vector2(r.randf_range(0.2, 0.8) * w, r.randf_range(0.25, 0.75) * h)
		_fish(img, at, each, c)


# One outline [param long] pixels long at [param at]: a body and a tail.
static func _fish(img: Image, at: Vector2, long: float, c: Color) -> void:
	var half := long * 0.5
	for x in range(int(at.x - half), int(at.x + half) + 1):
		var u := (float(x) - (at.x - half)) / maxf(long, 1.0)
		var tall := (0.22 * sin(PI * clampf((u - 0.18) / 0.82, 0.0, 1.0)) if u > 0.18 else 0.16 * (0.18 - u) / 0.18) * long
		for y in range(int(at.y - tall), int(at.y + tall) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, c)


## The picture the Props card keeps of body [param body] as episode folder [param dir]'s plan makes it ([PropStudio], by its
## hash), drawn to [param size]: null where it has none yet. Any thread.
static func kept_picture(body: String, dir: String, size: Vector2i) -> Image:
	if body.is_empty():
		return null
	var choice := Creatures.make_of(body, dir, {})
	if choice.is_empty():
		choice = {"kept": body}
	var sp := PropMakes.spec(Creatures.ROLE, choice, 0)
	if sp.is_empty():
		return null
	var have := PropStudio.cached(ThingLibrary.hash_of(sp["thing"], sp["materials"]))
	if have.is_empty():
		return null
	var img := (have["image"] as Image).duplicate() as Image
	var fit := minf(float(size.x) / img.get_width(), float(size.y) / img.get_height())
	img.resize(maxi(int(img.get_width() * fit), 1), maxi(int(img.get_height() * fit), 1), Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	out.fill(Color(0.03, 0.035, 0.06))
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (size - img.get_size()) / 2)
	return out


## Body [param body] (a Dex prop's name, or the key of a thing the episode's plan has) built from [param made_of] (`{dir, makes,
## seed}`) as a copy draws it: `{copied, size}` - its meshes where they stand in it ([method InstancedProps.meshes_of]) and its
## box (m) - or {} where there is none. A worker's.
static func built(body: String, made_of: Dictionary) -> Dictionary:
	var makes: Dictionary = made_of.get("makes", {}) if made_of.get("makes") is Dictionary else {}
	var choice := Creatures.make_of(body, String(made_of.get("dir", "")), makes)
	if choice.is_empty():
		choice = {"kept": body}
	var role := Creatures.ROLE
	var key := body
	var seed := int(made_of.get("seed", 0))
	var sp := PropMakes.spec(role, choice, seed) if not choice.is_empty() else {}
	if sp.is_empty():
		return {}
	var safe := Props.sanitize({"things": [sp["thing"]], "materials": InstancedProps.drawable(sp["materials"])}, ["#ffffff"])
	if (safe["things"] as Array).is_empty():
		return {}
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed, key]), false, true)
	var out := {"copied": InstancedProps.meshes_of(b), "size": b["size"]}
	(b["node"] as Node).free()
	return out


## Where one of a school of [param n] keeps, numbered [param i] by [param salt]: a place in a ball one across each way, evenly
## through it however many there are (x aside, y up, z along, each -1 to 1).
static func place_in(i: int, n: int, salt: int) -> Vector3:
	if n <= 1:
		return Vector3.ZERO
	var f := float(i) + 0.5 + float(salt % 997) * 0.001
	var r := pow(fposmod(0.5 + f * 0.8191725134, 1.0), 1.0 / 3.0)
	var b := 1.0 - 2.0 * fposmod(0.5 + f * 0.6710436067, 1.0)
	var a := TAU * fposmod(0.5 + f * 0.5497004779, 1.0)
	var l := sqrt(maxf(1.0 - b * b, 0.0))
	return Vector3(l * cos(a), l * sin(a), b) * r


## The spine [param spine] (head first, [method Flights.spine]) at [param u] (0 its head, 1 its tail): where, which way it goes
## (toward the head) and its bank.
static func along(spine: PackedVector4Array, u: float) -> Array:
	var last := spine.size() - 1
	var at := clampf(u, 0.0, 1.0) * float(last)
	var i := mini(int(floor(at)), last - 1)
	var f := at - float(i)
	var p0 := spine[i]
	var p1 := spine[i + 1]
	var where := Vector3(p0.x, p0.y, p0.z).lerp(Vector3(p1.x, p1.y, p1.z), f)
	var goes := Vector3(p0.x - p1.x, p0.y - p1.y, p0.z - p1.z)
	return [where, goes.normalized() if goes.length() > 1e-6 else Vector3.FORWARD, lerpf(p0.w, p1.w, f)]


## How far one that goes a written way is whole, 0 to 1, for a lens at [param eye]: its prop, [param box], held by [param xf] and
## [param one] long, seen from beside it ([constant LED_SIDE]).
static func clears(xf: Transform3D, box: AABB, eye: Vector3, one: float) -> float:
	var near := xf * (xf.affine_inverse() * eye).clamp(box.position, box.end)
	return smoothstep(one * LED_SIDE.x, one * LED_SIDE.y, near.distance_to(eye))


## How one is held: at [param where], its head toward [param goes], banked [param bank] and turned [param yaw] off it, scaled by
## [param by] about the middle of its box [param box].
static func held(where: Vector3, goes: Vector3, bank: float, yaw: float, by: float, box: AABB) -> Transform3D:
	var z := goes.rotated(Vector3.UP, yaw).normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 1e-5 else Vector3.RIGHT
	var y := z.cross(x).normalized()
	var basis := Basis(x, y, z).rotated(z, bank) if absf(bank) > 1e-5 else Basis(x, y, z)
	basis = basis.scaled_local(Vector3.ONE * by)
	return Transform3D(basis, where - basis * box.get_center())


## What follows an agent's spine: its prop drawn once for each that goes together.
class Follower:
	extends Node3D

	var values: Dictionary
	var length := 0.0
	var made_of: Dictionary
	var _box := {}
	var _task := -1
	var _built := {}
	var _copies := InstancedProps.Copies.new()
	var _drawn: Node3D = null
	var _inner: Array[Transform3D] = []
	var _parts: Array[String] = []
	var _places: Array[Vector3] = []
	var _phase := PackedFloat32Array()
	var _upright := false
	var _state := ShowState.of({}, 0)   # the show's clock, which its fins and tail beat by
	var _light: OmniLight3D = null
	var _own_light: OmniLight3D = null
	var _spark: MeshInstance3D = null            # ...and the glow round it, as one that leads the camera has
	var _spark_mat: ShaderMaterial = null
	var _lure := Vector3.INF         # where in its prop its light is (m)
	var _reach := 0.0                # how far its light goes now (m)
	var _shows := 1.0                # how brightly its own body is lit now, times as usual
	var _led := false
	var _layer := 0                  # the one visual layer it is drawn on ([method only_on]), 0 for its usual
	var _mats: Array[ShaderMaterial] = []   # its meshes', told how it swims
	var _frills: Array[ShaderMaterial] = []   # ...and those of its frills, how fast each runs beside the others
	var _sculled := {}               # a frill at its side -> how far out its root is (m)
	var _swims := false              # whether its whole body does
	var _root := Vector3.INF         # where its lure's stalk grows from, in its prop (m)
	var _whiskers := {}              # each part that hangs by itself -> how long it is beside that stalk
	var _threads := {}               # ...and each that hangs from the lure
	var _ride := Transform3D.IDENTITY   # how the lure is moved now, in its prop
	## The water it is in, null for none: that carries it, and it swims against it ([method Ebb.stemmed]).
	var water: Ebb = null
	var _stems := 0.0                # how hard it does now, and how many beats more it has made for it
	var _strides := 0.0
	var _way: LedWay.Led = null      # the way it leads the camera on now, how far into it (s), and how its lure swings there
	var _into := 0.0
	var _hung: LedWay.Hung = null
	var _pupils := {}                # each of its pupils -> the middle of the eye it is in (its place among the meshes -> m)
	var _jaws := {}                  # each of the parts its jaw is of, and where that turns (m)
	var _hinge := Vector3.ZERO
	var _across := Vector3.BACK      # the way it last went across, for one upright going straight up or down

	func _init(v: Dictionary, long: float, of: Dictionary) -> void:
		values = v
		length = long
		made_of = of
		name = "Prop body"
		var n := PropBody.many(values)
		var salt := int(values.get("seed", 0))
		var tint := Color.from_string(String(values.get("color", "#ffffff")), Color.WHITE)
		for i in n:
			_places.append(PropBody.place_in(i, n, salt))
			_phase.append(fposmod(float(i) * 0.6180339887 + float(salt % 101) * 0.01, 1.0) * TAU)
			_copies.xforms.append(Transform3D.IDENTITY)
			_copies.tint.append(tint)
			_copies.glow.append(0.0)
			_copies.own.append(fposmod(float(i) * 0.7548776662 + 0.5, 1.0))
			_copies.lit.append(1.0)

		_reach = float(values.get("reach", 0.0)) * 0.01
		if float(values.get("bright", 0.0)) > 0.0:
			_light = _lit("Light")
			# (a hand's breadth from its own face, it would burn it: that is lit by its other)
			_light.light_cull_mask &= ~PropBody.LIT_LAYER
			_own_light = _lit("Own light")
			_own_light.light_cull_mask = PropBody.LIT_LAYER
			_sparks()

	## Drawn, and lit by its own light, on visual layer [param layer] alone: seen by the cameras that see that, and no other. Said
	## before it is in the tree.
	func only_on(layer: int) -> void:
		_layer = layer
		if _light != null:
			_light.light_cull_mask &= ~layer
			_own_light.light_cull_mask = layer
			_spark.layers = layer

	func _lit(named: String) -> OmniLight3D:
		var l := OmniLight3D.new()
		l.name = named
		l.light_color = Color.from_string(String(values.get("light", "#8fe8ff")), Color.WHITE)
		l.light_size = 0.0
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		return l

	## The way [param way] it leads the camera on now (null: none), [param into] seconds into it: its light reaches as far as that
	## says, or as its own does.
	func led(way: LedWay.Led, into: float) -> void:
		_led = way != null
		_into = into
		if way != _way:
			_way = way
			_hung = null
		var shine := way.shine(into) if way != null else -1.0
		_reach = shine if shine > 0.0 else float(values.get("reach", 0.0)) * 0.01
		_shows = way.shows(into) if way != null else 1.0

	func _enter_tree() -> void:
		if _task >= 0 or not _built.is_empty():
			return
		var key := String(values.get("body", ""))
		if key.is_empty():
			return
		var box := _box
		var of := made_of.duplicate(true)
		var make := func() -> void: box["built"] = PropBody.built(key, of)
		if ShowFeed.render_waits():
			make.call()
			_take()
		else:
			_task = WorkerThreadPool.add_task(make, true, "a creature's prop")

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and _task >= 0:
			Workers.release(_task)
			_task = -1

	func _take() -> void:
		var b: Dictionary = _box.get("built", {})
		_box.clear()
		if b.is_empty():
			_built = {"none": true}
			return
		_built = b
		_drawn = InstancedProps.drawn(b, _copies)
		add_child(_drawn)
		var box: AABB = b["size"]
		_upright = box.size.y > maxf(box.size.x, box.size.z)
		var beats := Vector2(float(values.get("beats", 0.0)), deg_to_rad(float(values.get("beat", 0.0))))
		var k := 0
		var meshes := InstancedProps.meshes_of(b)
		var lure := PropBody.lure_among(PackedStringArray(meshes.map(func(m: Dictionary) -> String: return String(m["name"]))))
		for m: Dictionary in meshes:
			_inner.append(m["xform"])
			_parts.append(ColorSets.part_for(m["name"], _copies.parts))
		_swims = _places.size() == 1 and not _upright and meshes.any(func(m: Dictionary) -> bool:
			return not ColorSets.part_for(String(m["name"]), PropBody.SWEEPS).is_empty())
		for c in _drawn.get_children():
			if c is MultiMeshInstance3D and k < meshes.size():
				var mat := (c as MultiMeshInstance3D).material_override as ShaderMaterial
				var how := PropBody.beat_of(String(meshes[k]["name"]))
				if mat != null:
					mat.set_shader_parameter("show_state", _state.texture)
				if _light != null:
					(c as MultiMeshInstance3D).layers = PropBody.LIT_LAYER
					(c as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if _layer != 0:
					(c as MultiMeshInstance3D).layers = _layer
				if not lure.is_empty() and String(meshes[k]["name"]) == lure:
					_lure = (meshes[k]["xform"] as Transform3D) * (meshes[k]["mesh"] as Mesh).get_aabb().get_center()
				if mat != null and _swims:
					_mats.append(mat)
					mat.set_shader_parameter("beat_inner", Projection(meshes[k]["xform"] as Transform3D))
					mat.set_shader_parameter("softness", Vector3(float(values.get("soft", 0.0)), 0.0, box.get_center().y))
					mat.set_shader_parameter("swims_from", Vector2(box.end.z, box.get_center().x))
				if mat != null and how > 0 and _swims:
					mat.set_shader_parameter("bars_mid", Vector3(box.get_center().x, box.get_center().y, 1.0))
				if mat != null and how == 3 and _swims:
					_frilled(mat, (meshes[k]["xform"] as Transform3D) * (meshes[k]["mesh"] as Mesh).get_aabb(), box)
				elif mat != null and how in [1, 2]:
					mat.set_shader_parameter("beat_part", how)
					mat.set_shader_parameter("beats", beats)
					mat.set_shader_parameter("beat_inner", Projection(meshes[k]["xform"] as Transform3D))
					mat.set_shader_parameter("beat_hinge", box.get_center())
				k += 1
		if _places.size() == 1:
			_eyed(meshes)
			_jawed(meshes)
		if _light != null and not _lure.is_finite():
			_lure = box.position + box.size * Vector3(0.5, 1.15, 0.95)
		elif _swims:
			_stalked(meshes, box, lure)

	# A frill that fills `fills`: one down its middle ripples from side to side, one at its sides up and down, and sculls.
	func _frilled(mat: ShaderMaterial, fills: AABB, box: AABB) -> void:
		var mid := box.get_center().x
		var both := fills.position.x < mid and fills.end.x > mid
		var aside := not both or fills.size.x > box.size.x * 0.7
		var root_at := minf(absf(fills.position.x - mid), absf(fills.end.x - mid)) if not both else box.size.x * 0.32
		var out := maxf(fills.size.x * 0.5 - root_at, fills.size.y * 0.3) if aside else minf(fills.size.y, fills.size.z)
		mat.set_shader_parameter("ripples_to", Vector3(0.0 if aside else 1.0, 1.0 if aside else 0.0, fills.get_center().y))
		mat.set_meta("deep", out * float(PropBody.WAVY["deep"]))
		if aside:
			_sculled[mat] = root_at
		_frills.append(mat)

	# Its pupils, each with the eye nearest it.
	func _eyed(meshes: Array[Dictionary]) -> void:
		var eyes := PackedVector3Array()
		for m in meshes:
			if not ColorSets.part_for(String(m["name"]), PropBody.EYES).is_empty():
				eyes.append((m["xform"] as Transform3D) * (m["mesh"] as Mesh).get_aabb().get_center())
		for i in meshes.size():
			if eyes.is_empty() or ColorSets.part_for(String(meshes[i]["name"]), PropBody.PUPILS).is_empty():
				continue
			var at := (meshes[i]["xform"] as Transform3D) * (meshes[i]["mesh"] as Mesh).get_aabb().get_center()
			var near := eyes[0]
			for e in eyes:
				near = e if e.distance_to(at) < near.distance_to(at) else near
			_pupils[i] = near

	# The parts of its jaw, and the top of the back of them, where it turns.
	func _jawed(meshes: Array[Dictionary]) -> void:
		var jaw := AABB()
		for i in meshes.size():
			if not ColorSets.part_for(String(meshes[i]["name"]), PropBody.JAWS).is_empty():
				var fills := (meshes[i]["xform"] as Transform3D) * (meshes[i]["mesh"] as Mesh).get_aabb()
				jaw = fills if _jaws.is_empty() else jaw.merge(fills)
				_jaws[i] = true
		_hinge = Vector3(jaw.get_center().x, jaw.position.y + jaw.size.y * 0.5, jaw.position.z + jaw.size.z * 0.08)

	# What hangs from it: the lure by its stalk (the parts so named that reach it, one touching the next), from the corner of that
	# farthest behind and below; the small parts that touch the lure, from their tops; and whatever else is named a stalk,
	# whiskers, from where they meet the body.
	func _stalked(meshes: Array[Dictionary], box: AABB, lure: String) -> void:
		var fills: Array[AABB] = []
		var stalks: Array[int] = []
		var hangs: Array[int] = []
		for i in meshes.size():
			fills.append((meshes[i]["xform"] as Transform3D) * (meshes[i]["mesh"] as Mesh).get_aabb())
			if not ColorSets.part_for(String(meshes[i]["name"]), PropBody.STALKS).is_empty():
				stalks.append(i)
			elif String(meshes[i]["name"]) == lure:
				hangs.append(i)
		var near := box.size.z * 0.01
		var rod := AABB()
		var k := 0
		while k < hangs.size():
			for i in stalks:
				if not hangs.has(i) and fills[hangs[k]].grow(near).intersects(fills[i]):
					hangs.append(i)
					rod = fills[i] if rod.size == Vector3.ZERO else rod.merge(fills[i])
			k += 1
		if rod.size == Vector3.ZERO:
			return
		_root = Vector3(rod.get_center().x, rod.position.y, rod.position.z if _lure.z > box.get_center().z else rod.end.z)
		var long := _root.distance_to(_lure)
		for i in mini(meshes.size(), _mats.size()):
			var c := fills[i].get_center()
			if hangs.has(i):
				_hangs(i, _root, _lure)
			elif stalks.has(i):
				var down := c.y < box.get_center().y
				var top := Vector3(c.x, fills[i].end.y if down else fills[i].position.y, c.z)
				_hangs(i, top, Vector3(c.x, fills[i].position.y if down else fills[i].end.y, c.z))
				_whiskers[i] = fills[i].size.y / long
			elif fills[i].grow(near).has_point(_lure) and fills[i].get_longest_axis_size() < long:
				_hangs(i, Vector3(c.x, fills[i].end.y, c.z), Vector3(c.x, fills[i].position.y, c.z))
				_threads[i] = fills[i].size.y / long

	func _hangs(i: int, from: Vector3, to: Vector3) -> void:
		_mats[i].set_shader_parameter("dangles_from", Vector4(from.x, from.y, from.z, 1.0))
		_mats[i].set_shader_parameter("dangles_to", to)

	## Where the agent is this frame: [param spine] (head first) [param size] (m) long at show time [param t].
	func follow(spine: PackedVector4Array, size: float, t: float) -> void:
		if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_take()
		if _drawn == null or spine.size() < 2:
			return
		var box: AABB = _built["size"]
		var one := float(values["length"]) * 0.01
		var by := one / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 1e-6))
		var n := _places.size()
		var sway := float(values.get("sway", 0.0)) * PropBody.SWAY
		var restless := float(values.get("restless", 0.0))
		var rate := PropBody.SWAY_RATE * sqrt(PropBody.SWAY_LONG / maxf(one, 1e-4))
		# (one made small with its world is no quicker for it: it sways as its tail beats)
		if float(values.get("beats", 0.0)) > 0.0:
			rate = minf(rate, float(values["beats"]))
		_state.tick(t)
		var carried := Vector3.ZERO
		_stems = 0.0
		_strides = 0.0
		if water != null and _way == null:
			# (one that leads the camera has it from its way)
			var face: Vector3 = PropBody.along(spine, 0.5)[1]
			carried = water.taken(t) * float(values.get("gives", 1.0)) * (1.0 - Ebb.HOLDS * 0.5)
			_stems = water.stemmed(t - Ebb.REACTS, face) * float(values.get("gives", 1.0))
			_strides = -carried.dot(face) / maxf(one * PropBody.STRIDE, 1e-6)
			sway *= 1.0 + _stems * 0.6
		for i in n:
			var s := _places[i]
			var ph := _phase[i]
			var u := 0.5 - s.z * PropBody.HALF.z if n > 1 else 0.5
			var on: Array = PropBody.along(spine, u)
			var where: Vector3 = (on[0] as Vector3) + carried
			var goes: Vector3 = on[1]
			if n > 1:
				var side := Vector3.UP.cross(goes)
				side = side.normalized() if side.length() > 1e-5 else Vector3.RIGHT
				var up := goes.cross(side).normalized()
				var dart := Vector3(sin(t * 0.9 + ph), sin(t * 1.3 + ph * 1.7), sin(t * 0.7 + ph * 2.3)) * restless * 0.5
				where += side * (s.x * PropBody.HALF.x + dart.x * PropBody.HALF.x) * size \
					+ up * (s.y * PropBody.HALF.y + dart.y * PropBody.HALF.y) * size + goes * dart.z * one
			var yaw := sin((t * rate + _strides) * TAU + ph) * sway if not _swims else 0.0
			if _upright:
				var flat := Vector3(goes.x, 0.0, goes.z)
				if flat.length() > 0.15:
					_across = flat.normalized()
				_copies.xforms[i] = PropBody.held(where, _across, 0.0, yaw, by, box)
			else:
				_copies.xforms[i] = PropBody.held(where, goes, float(on[2]), yaw, by, box)
		var lure := _swum(box, by, one, float(spine[POINT_MID].w), t) if _swims else _lure
		_shine(box, by, one, lure)
		# (one at the lens shrinks away into its own middle rather than be sliced by the near plane; one behind it is whole, for
		# whatever it is reflected in)
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null:
			var clear := maxf(one * PropBody.LENS_CLEAR, cam.near * 4.0) if not _led else one * PropBody.LED_CLEAR
			var here := global_transform.affine_inverse()
			var eye := here * cam.global_position
			var back := (here.basis * cam.global_transform.basis.z).normalized()
			for i in n:
				var xf := _copies.xforms[i]
				var mid := xf * box.get_center()
				var k_near := maxf(smoothstep(clear, clear * (2.0 if not _led else PropBody.LED_WHOLE), mid.distance_to(eye)),
					smoothstep(0.15, 0.5, (mid - eye).dot(back) / maxf(one, 0.000001)))
				if _led:
					k_near = maxf(k_near, PropBody.clears(xf, box, eye, one))
				if k_near < 1.0:
					_copies.xforms[i] = Transform3D(xf.basis.scaled(Vector3.ONE * k_near), mid - xf.basis * box.get_center()
						* k_near)
		var looks := Basis.IDENTITY
		if not _pupils.is_empty():
			var g := PropBody.gazes(t, int(values.get("seed", 0)))
			looks = Basis(Vector3.UP, g.x) * Basis(Vector3.RIGHT, -g.y)
		var gape := Transform3D.IDENTITY
		if not _jaws.is_empty():
			var turned := Basis(Vector3.RIGHT, deg_to_rad(PropBody.gapes(t, int(values.get("seed", 0)))))
			gape = Transform3D(turned, _hinge - turned * _hinge)
		var k := 0
		for c in _drawn.get_children():
			if c is MultiMeshInstance3D and k < _inner.size():
				var inner := _inner[k]
				if _pupils.has(k):
					var eye: Vector3 = _pupils[k]
					inner = Transform3D(looks, eye - looks * eye) * inner
				elif _jaws.has(k):
					inner = gape * inner
				elif _threads.has(k):
					inner = _ride * inner
				(c as MultiMeshInstance3D).multimesh.buffer = InstancedProps.buffer(_copies, inner, _parts[k])
				k += 1

	## Where its body's own small light is from its lure (its lengths: aside, up, ahead): far enough off that no part of it
	## burns out seen close.
	const OWN_LIGHT := Vector3(0.0, 0.55, 0.6)
	const POINT_MID := Flights.POINTS / 2
	## How fast a soft one that beats SOFT_BEATS times a second breathes and its arms drift (radians of its slow phase, in turns a
	## second).
	const SOFT_RATE := 0.16
	const SOFT_BEATS := 0.3

	# Its body told how it swims this moment, [param one] (m) long and drawn [param by] its prop's size, banked [param bank]:
	# where its lure is then, in its prop.
	func _swum(box: AABB, by: float, one: float, bank: float, t: float) -> Vector3:
		var beats := float(values.get("beats", 0.0))
		var deep := float(values.get("sway", 0.0)) / PropBody.DEEP_AT
		var g := LedWay.Gait.new()
		g.beaten = t + _strides / maxf(beats, 1e-3)
		g.works = lerpf(0.6, 1.0, _stems)
		g.bend = -bank
		if _way != null:
			g = _way.gait(_into, float(values.get("gives", 1.0)))
			if _root.is_finite() and _hung == null:
				_hung = _way.hung(one, beats, PropBody.head_sways.bind(deep), (_lure - box.get_center()) * by)
		var soft := float(values.get("soft", 0.0))
		var phase := g.beaten * beats * TAU
		var told := Vector4(phase, deep * PropBody.works_at(g.works), g.bend, box.size.z)
		var lure := _lure
		var lag := Vector3.ZERO
		var trails := Vector3.ZERO
		var end := Vector4.ZERO
		if _hung != null:
			var swing := _hung.at(_into)
			var own := _copies.xforms[0].basis.orthonormalized().inverse()
			lag = PropBody.nods(own * swing.lag / by, _lure - _root)
			trails = own * swing.trails / by
			var whip := PropBody.nods(own * swing.whip / by, _lure - _root)
			end = Vector4(whip.x, whip.y, whip.z, PropBody.TWISTS_MOST * tanh(swing.twist / PropBody.TWISTS_MOST))
			_ride = PropBody.dangles(1.0, _root, _lure, lag, end)
			lure = _ride * _lure
		var from := PackedVector4Array()
		var to := PackedVector4Array()
		if _way != null and not _way.bars.is_empty():
			var here := _copies.xforms[0].affine_inverse()
			var near := _way.bars.duplicate()
			var at := _copies.xforms[0] * box.get_center()
			near.sort_custom(func(a: Array, b: Array) -> bool: return _off(at, a) < _off(at, b))
			for bar: Array in near.slice(0, PropBody.BARS):
				var a := here * (bar[0] as Vector3)
				var b := here * (bar[1] as Vector3)
				from.append(Vector4(a.x, a.y, a.z, float(bar[2]) / by))
				to.append(Vector4(b.x, b.y, b.z, 1.0))
		while from.size() < PropBody.BARS:
			from.append(Vector4.ZERO)
			to.append(Vector4.ZERO)
		for i in _mats.size():
			var mat := _mats[i]
			mat.set_shader_parameter("swims", told)
			mat.set_shader_parameter("bars_from", from)
			mat.set_shader_parameter("bars_to", to)
			if soft > 0.0:
				mat.set_shader_parameter("softness",
					Vector3(soft, t * TAU * SOFT_RATE * sqrt(beats / SOFT_BEATS), box.get_center().y))
			if _root.is_finite():
				var of := lag * float(_whiskers.get(i, 1.0)) if not _threads.has(i) else trails * float(_threads[i])
				mat.set_shader_parameter("dangles_by", of)
				mat.set_shader_parameter("dangles_end", end if not _whiskers.has(i) and not _threads.has(i) else Vector4.ZERO)
		for i in _frills.size():
			var run := TAU * (t * float(PropBody.WAVY["idles"]) * (1.0 + 0.13 * i) + g.beaten * float(PropBody.WAVY["beats"]))
			_frills[i].set_shader_parameter("ripples", Vector4(run + 1.9 * i, float(_frills[i].get_meta("deep"))
				* (0.75 + 0.35 * maxf(g.works, 0.0)), TAU * float(PropBody.WAVY["many"]), 1.0))
			if _sculled.has(_frills[i]):
				_frills[i].set_shader_parameter("sculls", Vector3(_sculled[_frills[i]], float(PropBody.WAVY["sculls"])
					* (0.6 + 0.5 * maxf(g.works, 0.0)), TAU * (t * float(PropBody.WAVY["sculled"]) + g.beaten * 0.3)))
		var u := clampf((box.end.z - lure.z) / box.size.z, 0.0, 1.0)
		lure.x += (PropBody.sways(u, phase) * told.y + PropBody.bent(u, g.bend)) * box.size.z
		return lure

	static func _off(at: Vector3, bar: Array) -> float:
		return at.distance_to(Geometry3D.get_closest_point_to_segment(at, bar[0], bar[1]))

	func _sparks() -> void:
		_spark_mat = ShaderMaterial.new()
		_spark_mat.shader = PropBody.SPARK
		_spark_mat.set_shader_parameter("color", Color.html(String(values["light"])))
		var card := QuadMesh.new()
		card.size = Vector2(2.0, 2.0)
		_spark = MeshInstance3D.new()
		_spark.name = "Spark"
		_spark.layers = PropBody.SPARK_LAYER
		_spark.mesh = card
		_spark.material_override = _spark_mat
		_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spark.extra_cull_margin = 100.0
		_spark.visible = false
		add_child(_spark)

	# Its light where its lure is ([param lure], in its prop), [param one] (m) long and drawn [param by] its prop's size.
	func _shine(box: AABB, by: float, one: float, lure: Vector3) -> void:
		if _light == null or _copies.xforms.is_empty():
			return
		var on := _copies.xforms[0] * lure if _copies.xforms.size() == 1 else _copies.xforms[0].origin
		var bright := float(values["bright"])
		var fall := PropBody.falls(one, _reach)
		_light.visible = _reach > 0.0
		_light.shadow_enabled = _way != null and _way.shadows
		_light.position = on
		_light.omni_range = maxf(_reach, 1e-4)
		_light.omni_attenuation = fall
		_light.light_energy = bright * pow(maxf(_reach / 3.0, 1e-5), fall)
		# (its spark grows with how far it lights, and carries as far as it is seen)
		_spark.visible = _light.visible and _led
		_spark.position = on
		_spark_mat.set_shader_parameter("own", one * PropBody.SPARK_WIDE)
		# (a faint glow has none to speak of: it is seen by what it lights, and is not hidden behind a star)
		_spark_mat.set_shader_parameter("strength", clampf(sqrt(_reach / maxf(one * PropBody.SPARK_AT, 1e-6)), 0.0, 1.6)
			* smoothstep(0.1, 0.6, bright))
		_own_light.visible = _light.visible
		_own_light.position = on + _copies.xforms[0].basis.orthonormalized() * OWN_LIGHT * one
		_own_light.omni_range = one * 5.0
		_own_light.omni_attenuation = 1.0
		_own_light.light_energy = maxf(bright, 1.0) * one * 0.3 * _shows
