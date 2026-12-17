extends RefCounted
class_name Weather

## Weather - one wind over a whole world built small, and how it changes over the show: the Environment's Wind ([Winds], planned
## as it is heard) carried to the world's scale and turned the element's way, and over it a slow arc - stretches of weather, each
## easing into the next, squalls in them, a shower passing - drawn from the seed by a recipe in `data/draws/` (a file a format's
## Environment names, its `weather`: `weather_city`). All a pure function of show time: how far the air has carried a thing
## ([method carried]) is in closed form, never stepped, so a render, a scrub and the live show see one sky.
##
## THE RECIPE ([Draws]) gives: `air` once - `scale` (the world's meters per real meter), `open` (the open air's speed over
## [Winds]' sheltered table's) and `ease` (s a stretch takes to ease into the next); `stretch`, drawn anew for each stretch - its
## `kind`, how `long` it lasts (s), its `breeze` (a share of the Wind's), its `squalls` (how often and how hard, a share), how
## `wet` it is (0 dry, 1 a shower passing) and how far its wind `veer`s off the Wind's way (radians); `squall`, drawn anew for
## each - how far `apart` they come (s, at squalls 1), its `rise` and `fall` (s), its `peak` (m/s at the table's scale, over the
## Wind's strength and gusts) and its `veer`; `rain` once - how fast its drops `fall` (m/s, real), the most it may `lean` (meters
## across a meter of fall) and how much a shower may `thicken` it (a share, either way). A stretch's numbers are each at the
## Wind's Weather 1; at 0 every stretch is the Wind as it is.
##
## The world asks it through the format ([constant Format.QUESTIONS] `wind_carried`, [method blowing]); the fog lying in layers
## follows it ([method FogLayers.follow]): carried on it and turned its way, a shower leaning downwind and thickening as one
## passes. With no Wind element, or a format that names no recipe, there is no weather ([method of] is null).
##
## Test: tests/world/weather_unit.gd.

## The files of `data/draws/` that are weather recipes begin so.
const PREFIX := "weather_"


## The weather planned ([method plan]): the wind heard and the stretches and squalls over it. Read only.
class Plan:
	var scale := 0.001                   # the world's meters per real meter
	var open := 20.0                     # the open air's speed over the table's
	var ease := 14.0                     # how long a stretch takes to ease into the next (s)
	var base := {}                       # the wind heard ([method Winds.plan])
	var turn := Vector2(1.0, 0.0)        # from the base's way to the element's: (cos, sin)
	var way := Vector2(1.0, 0.0)         # where the air goes (a unit, the world's xz)
	var breeze := 0.0                    # the base's breeze (m/s, the table's)
	var showers := 0.0                   # how much a shower thickens the rain (0-1)
	var knots := PackedFloat32Array()    # each stretch's start (s)
	var breezes := PackedVector2Array()  # each stretch's breeze (m/s, the table's, xz)
	var wets := PackedFloat32Array()     # how wet each is (0-1)
	var kinds := PackedStringArray()     # each one's kind, as the recipe names it
	var ran := PackedVector2Array()      # how far the stretches' breeze has carried the air by each one's start (m, the table's)
	var starts := PackedFloat32Array()   # each squall's start, rise, fall and peak (s, m/s), and its way
	var rises := PackedFloat32Array()
	var falls := PackedFloat32Array()
	var peaks := PackedFloat32Array()
	var dirs := PackedVector2Array()
	var sums := PackedVector2Array()     # how far the squalls before each have carried the air (m, the table's)
	var longest := 0.0                   # the longest a squall blows (s)
	var rain_fall := 9.0                 # the rain's drops' fall (m/s, real), the most it leans, how much a shower thickens it
	var lean_most := 0.6
	var thicken := 0.7


static var _words: Array = []
static var _planned: Plan = null
static var _lock := Mutex.new()


## The weather of block [param spec] (made safe, [method Surroundings.sanitize]) by recipe [param key] (a file of `data/draws/`),
## drawn with [param seed]: null with no Wind element in use or no such recipe. The last asked for is kept.
static func of(spec: Dictionary, seed: int, key: String) -> Plan:
	if key.is_empty() or not Data.keys("draws").has(key):
		return null
	var el := wind_element(spec)
	if el.is_empty():
		return null
	var sound := Surroundings.sound_of(spec)
	var words := [seed, key, el, Surroundings.wind_words(sound)]
	_lock.lock()
	var kept := _planned if words == _words else null
	_lock.unlock()
	if kept != null:
		return kept
	var base: Dictionary = Soundscape.of_table({"sound": {"wind": sound.get("wind", {})}},
		hash(Surroundings.wind_words(sound)))["wind"]
	var row := Data.read("draws", key, Draws.SCHEMA)
	var made := plan(Surroundings.values_of(el), base, row["gives"], String(row["salt"]), hash([seed, int(el["seed"])]))
	_lock.lock()
	_planned = made
	_words = words
	_lock.unlock()
	return made


## The Wind element of [param spec] in use, {} with none.
static func wind_element(spec: Dictionary) -> Dictionary:
	for el: Variant in Surroundings.in_use(spec, "sound"):
		if String((el as Dictionary)["kind"]) == "wind":
			return el
	return {}


## The weather over the wind [param base] ([method Winds.plan], `{}` still air) as the Wind element's [param values] say (`turn`
## degrees, `change` and `showers` 0-1, `strength` and `gusts` 0-1), by recipe [param gives] (a draws file's, salted [param
## salt]), drawn with [param seed]: its stretches over [constant Lights.HORIZON], each easing into the next, and the squalls in
## them. Pure.
static func plan(values: Dictionary, base: Dictionary, gives: Dictionary, salt: String, seed: int) -> Plan:
	var p := Plan.new()
	var air: Dictionary = _map(Draws.drawn(gives.get("air", {}), Draws.rng(salt, seed, "air")))
	p.scale = _num(air, "scale", p.scale)
	p.open = _num(air, "open", p.open)
	p.ease = maxf(_num(air, "ease", p.ease), 0.01)
	var rain: Dictionary = _map(Draws.drawn(gives.get("rain", {}), Draws.rng(salt, seed, "rain")))
	p.rain_fall = maxf(_num(rain, "fall", p.rain_fall), 0.01)
	p.lean_most = maxf(_num(rain, "lean", p.lean_most), 0.0)
	p.thicken = clampf(_num(rain, "thicken", p.thicken), 0.0, 1.0)
	p.base = base
	var a := deg_to_rad(_num(values, "turn", 0.0))
	p.way = Vector2(cos(a), sin(a))
	var bd: Vector2 = base.get("dir", Vector2.RIGHT) if base.get("dir") is Vector2 else Vector2.RIGHT
	var r := bd.angle_to(p.way)
	p.turn = Vector2(cos(r), sin(r))
	p.breeze = float(base.get("breeze", 0.0))
	var change := clampf(_num(values, "change", 0.5), 0.0, 1.0)
	p.showers = clampf(_num(values, "showers", 0.5), 0.0, 1.0)
	var sr := Draws.rng(salt, seed, "stretch")
	var lulls := PackedFloat32Array()
	var t := 0.0
	p.ran.append(Vector2.ZERO)
	while t < Lights.HORIZON:
		var st: Dictionary = _map(Draws.drawn(gives.get("stretch", {}), sr))
		var level := 1.0 + change * (_num(st, "breeze", 1.0) - 1.0)
		p.knots.append(t)
		p.kinds.append(String(st.get("kind", "")))
		p.breezes.append(p.way.rotated(change * _num(st, "veer", 0.0)) * p.breeze * maxf(level, 0.0))
		p.wets.append(clampf(0.5 + change * (_num(st, "wet", 0.5) - 0.5), 0.0, 1.0))
		lulls.append(maxf(1.0 + change * (_num(st, "squalls", 1.0) - 1.0), 0.0))
		t += maxf(_num(st, "long", 60.0), p.ease)
	for j in range(1, p.knots.size()):
		p.ran.append(p.ran[j - 1] + _stretch_run(p, j - 1, p.knots[j] - p.knots[j - 1]))
	# the squalls on dice of their own, so the stretches stay as they were drawn
	var qr := Draws.rng(salt, seed, "squall")
	var reach := (0.25 + clampf(_num(values, "strength", 0.3), 0.0, 1.0)) * clampf(_num(values, "gusts", 0.5), 0.0, 1.0)
	p.sums.append(Vector2.ZERO)
	var sq: Dictionary = _map(Draws.drawn(gives.get("squall", {}), qr))
	t = _num(sq, "apart", 45.0) * 0.5
	while t < Lights.HORIZON and reach > 0.001 and gives.has("squall"):
		var g := lulls[_stretch(p, t)]
		var rise := maxf(_num(sq, "rise", 4.0), 0.1)
		var fall := maxf(_num(sq, "fall", 8.0), 0.1)
		var peak := reach * g * maxf(_num(sq, "peak", 0.5), 0.0)
		var way := breeze_at(p, t)
		var d := (way.normalized() if way.length() > 1e-6 else p.way).rotated(_num(sq, "veer", 0.0))
		if peak > 1e-5:
			p.starts.append(t)
			p.rises.append(rise)
			p.falls.append(fall)
			p.peaks.append(peak)
			p.dirs.append(d)
			p.sums.append(p.sums[p.sums.size() - 1] + d * peak * (rise + fall) * 0.5)
			p.longest = maxf(p.longest, rise + fall)
		t += maxf(_num(sq, "apart", 45.0), 1.0) / maxf(g, 0.3)
		sq = _map(Draws.drawn(gives["squall"], qr))
	return p


static func _num(values: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = values.get(key)
	return float(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else fallback


static func _map(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## What the world's wind is at [param t], as the format is asked it ([constant Format.QUESTIONS] `wind_carried`): `{carried,
## velocity, strength}` - how far it has carried the air (m, xz), how fast it blows (m/s, xz), both Vector3 in the world, and how
## hard (0-1); {} with no weather.
static func blowing(p: Plan, t: float) -> Dictionary:
	if p == null:
		return {}
	var c := carried(p, t)
	var v := velocity_at(p, t)
	return {"carried": Vector3(c.x, 0.0, c.y), "velocity": Vector3(v.x, 0.0, v.y), "strength": strength_at(p, t)}


## The stretch [param t] is in: the last begun by then.
static func _stretch(p: Plan, t: float) -> int:
	return maxi(p.knots.bsearch(t, false) - 1, 0)


## How far a stretch has eased in from the one before, [param u] seconds after it began: 0 to 1, a raised cosine.
static func _eased(p: Plan, u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= p.ease:
		return 1.0
	return 0.5 * (1.0 - cos(PI * u / p.ease))


## [method _eased] summed from the stretch's start to [param u] seconds after it.
static func _eased_run(p: Plan, u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= p.ease:
		return p.ease * 0.5 + (u - p.ease)
	var s := u / p.ease
	return p.ease * 0.5 * (s - sin(PI * s) / PI)


## How far stretch [param j]'s breeze carries the air in its first [param u] seconds (m, the table's), easing in from the one
## before.
static func _stretch_run(p: Plan, j: int, u: float) -> Vector2:
	if j == 0:
		return p.breezes[0] * u
	return p.breezes[j - 1] * u + (p.breezes[j] - p.breezes[j - 1]) * _eased_run(p, u)


## The stretches' breeze at [param t] (m/s, the table's, xz): the stretch's own, eased in from the one before.
static func breeze_at(p: Plan, t: float) -> Vector2:
	if p.knots.is_empty():
		return Vector2.ZERO
	var j := _stretch(p, t)
	if j == 0:
		return p.breezes[0]
	return p.breezes[j - 1].lerp(p.breezes[j], _eased(p, t - p.knots[j]))


## How wet it is at [param t], 0 dry to 1 a shower passing.
static func wet_at(p: Plan, t: float) -> float:
	if p.knots.is_empty():
		return 0.5
	var j := _stretch(p, t)
	if j == 0:
		return p.wets[0]
	return lerpf(p.wets[j - 1], p.wets[j], _eased(p, t - p.knots[j]))


## The kind of stretch [param t] is in, as the recipe names it.
static func kind_at(p: Plan, t: float) -> String:
	return p.kinds[_stretch(p, t)] if not p.kinds.is_empty() else ""


## Squall [param i]'s share of its peak at [param t]: a raised cosine up and down, none before or after.
static func _swell(p: Plan, i: int, t: float) -> float:
	var u := t - p.starts[i]
	var rise := p.rises[i]
	var fall := p.falls[i]
	if u <= 0.0 or u >= rise + fall:
		return 0.0
	if u < rise:
		return 0.5 * (1.0 - cos(PI * u / rise))
	return 0.5 * (1.0 + cos(PI * (u - rise) / fall))


## How far squall [param i] has carried the air by [param t], at its peak's speed (m): all of it once it is over.
static func _swell_run(p: Plan, i: int, t: float) -> float:
	var u := t - p.starts[i]
	var rise := p.rises[i]
	var fall := p.falls[i]
	if u <= 0.0:
		return 0.0
	if u >= rise + fall:
		return (rise + fall) * 0.5
	if u < rise:
		var s := u / rise
		return rise * 0.5 * (s - sin(PI * s) / PI)
	var v := (u - rise) / fall
	return rise * 0.5 + fall * 0.5 * (v + sin(PI * v) / PI)


## The squalls' velocity at [param t] (m/s, the table's, xz).
static func squall_at(p: Plan, t: float) -> Vector2:
	var out := Vector2.ZERO
	for i in range(p.starts.bsearch(t - p.longest), p.starts.bsearch(t)):
		out += p.dirs[i] * p.peaks[i] * _swell(p, i, t)
	return out


## The wind heard, less its steady breeze, turned the element's way: its swells and its gusts (m/s, the table's, xz).
static func _heard_at(p: Plan, t: float) -> Vector2:
	if p.base.is_empty():
		return Vector2.ZERO
	var v := Winds.velocity_at(p.base, t) - (p.base["dir"] as Vector2) * p.breeze
	return Vector2(v.x * p.turn.x - v.y * p.turn.y, v.x * p.turn.y + v.y * p.turn.x)


## The wind at [param t] in the world (m/s, its xz): the stretches' breeze, the swells and gusts heard, and the squalls, at its
## scale.
static func velocity_at(p: Plan, t: float) -> Vector2:
	return (breeze_at(p, t) + _heard_at(p, t) + squall_at(p, t)) * p.open * p.scale


## How hard it blows at [param t], 0 still to 1 the strongest ([constant Winds.FULL]).
static func strength_at(p: Plan, t: float) -> float:
	return clampf((breeze_at(p, t) + _heard_at(p, t) + squall_at(p, t)).length() / Winds.FULL, 0.0, 1.0)


## How far the air has carried a thing from show time 0 to [param t] (m, the world's xz): the sum of [method velocity_at], in
## closed form.
static func carried(p: Plan, t: float) -> Vector2:
	var out := Vector2.ZERO
	if not p.knots.is_empty():
		var j := _stretch(p, t)
		out = p.ran[j] + _stretch_run(p, j, t - p.knots[j])
	if not p.base.is_empty():
		var c := Winds.carried(p.base, t) - (p.base["dir"] as Vector2) * p.breeze * t
		out += Vector2(c.x * p.turn.x - c.y * p.turn.y, c.x * p.turn.y + c.y * p.turn.x)
	var first := p.starts.bsearch(t - p.longest)
	out += p.sums[first]
	for i in range(first, p.starts.bsearch(t)):
		out += p.dirs[i] * p.peaks[i] * _swell_run(p, i, t)
	return out * p.open * p.scale


## How much a shower thickens the rain at [param t] (a share of its own thickness): more as one passes, less in a dry spell, as
## much as the element's Showers and the recipe's `thicken` say.
static func showers_at(p: Plan, t: float) -> float:
	return 1.0 + p.showers * p.thicken * (2.0 * wet_at(p, t) - 1.0)


## How far rain leans at [param t] (meters downwind across a meter of fall, xz): its drops' fall against the stretches' breeze,
## slow to change, never past the recipe's most.
static func lean_at(p: Plan, t: float) -> Vector2:
	var b := breeze_at(p, t) * p.open
	var s := b.length()
	if s < 1e-6:
		return Vector2.ZERO
	return b / s * minf(s / p.rain_fall, p.lean_most)
