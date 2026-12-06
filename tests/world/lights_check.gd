extends SceneTree

## The test of [Lights] - what lights a table and how that light moves - with no renderer.
##
##   godot --headless --path . --script res://tests/world/lights_check.gd
##
## - Whatever is written builds: unknown looks and kinds dropped and said, numbers clamped, directions named or in degrees, caps
##   kept (screens, lamps, lamps that cast); a screen or a bird with no sun is left out, a sun through a wall is lowered to
##   WALL_SUN. Nothing written is `{}`: no light of its own. The vocabulary names every sun, screen, lattice, bird, lamp and
##   direction.
## - The noise both reckon alike stays in range and repeats; fewer octaves are smoother.
## - Where the sun falls: a window's patch lands where it is aimed and moves with it, its bars shade some of it, all past it is
##   shaded (against no screen: all lit); an awning shades the share asked, a parasol round its middle, leaves hold back about
##   what they cover and stir with the time (not without sway), blinds let through about what they are open, a lattice some. A
##   wall stands past everything on the sun's side; a canopy over it.
## - Clouds: none, and the sun is whole; a covered sky holds it back steadily; the time in cloud follows the cover; no cloud
##   passes in a flicker (against the field's four octaves, where some do); the same time gives the same light.
## - Birds cross about as often as asked, each over the table, the same every time; a hawk's shadow wheels back more than once; a
##   flock flies together.
## - Lamps stand out of the shot (one asked for in it is moved up out of it, one outside stays), each flickering its own way as a
##   function of the time; a lamp moved out of the shot mirrors nothing (control: one where it was written keeps its glint).
##   A lamp out beside the table is a different light at every strength, what faces it nearest taking no more than LAMP_HEAT
##   (control: held as one straight over the table, every strength is the same light), and its flicker moves it up and down by
##   no more than JITTER_RISE of its height (control: the flicker asks more).
## - An electric light is steady: a lamp, tubes and a sign never dim unless written `failing`. A failing one, over an hour: a few
##   bad spells about as often as asked, dim under a tenth of the time; sags bunched three and more, never darker than a brown-out
##   but for a rare moment all but out; a bulb's light falling no faster than its filament cools (control: the voltage drops at
##   once, the light's least comes tens of milliseconds after) and warmer as it dims; a tube's bank and a sign losing one tube or
##   one stroke.
## - Lightning, as a camera takes it at 60 frames a second over an hour's storm: dark but for its flashes; flashes unalike (a
##   single blink or five flickers and more, near and bright or far and faint, over in a tenth of a second or lit a quarter of a
##   second and more), in bursts, about as often as asked; every flash's light reaching the frames whole; a flash photographed for
##   the set dresser caught lit. Controls: the earlier model (`_retired_flash`: two to four alike pulses, each dying over 60 ms)
##   flickers alike and slowly, the earlier storm's gaps come in no bursts, and a flash taken at each frame's instant loses or
##   doubles a stroke's light.
## - A low sun's shadow biases grow with the cotangent of its height, capped; one at SUN_BIAS_HEIGHT and above keeps SUN_BIAS
##   (control).
## - Built: a sun that casts, its screens and birds shadow-only on SCREEN_LAYERS; a soft canopy casts the sun SOFT_SUNS times,
##   each sun its own copy and every crisp screen and bird (against crisp screens alone: one sun, one caster each); at most
##   MAX_SHADOWED lamps cast; a cloud over the sun dims it; fitted, the palest thing in the light takes no more than SUN_HEAT.
## - Shadows out of the shot: unknown shapes and moves dropped and said, sizes held to CASTER_SIZE, the cap kept; each given a
##   light to throw it (round a lamp, a lamp named that casts, the sun, the first lamp that casts) and left out with none. Copies
##   round the upright and along a step, never past MAX_CASTER_MESHES, on CASTER_LAYER, drawn nowhere. The sun throws its middle's
##   shadow where it was aimed, raised clear of the table along that ray with the shadow staying put; round a lamp, its origin at
##   the flame; outlined a part at a time, so two beams leave the sun between them. Swung: the same time is the same swing in any
##   order; no wind, no swing; bounded; a pendulum four times as long swings about twice as slowly.
## - Shade of two qualities: a crisp screen's copies are all one, a soft one's grown on one and shrunk on another; where a soft
##   canopy's edge falls the table gets a share of the sun (a third, two thirds), against the same canopy crisp, which gives all
##   or none, and about as much of the sun in all. The sky's shadow: asked for, the fill takes more of the sky and the stage's
##   SSAO occludes it, off again when released. The wind: a gust stirs a swaying canopy and not one with no sway; a light that
##   wrote a wind has it.

var _fails := 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	_rng.seed = 4242
	for check: Variant in [_sanitize, _vocabulary, _noise, _window, _screens, _clouds, _birds, _lamps, _failing, _lightning,
		_built,
		_shadows, _shade]:
		var done: Variant = await (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	print("lights_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## A sun, and whatever else is given.
func _light(extra: Dictionary = {}, sun: Dictionary = {"look": "sun", "from": "back left", "height": 35}) -> Dictionary:
	var d := {"sky": {"color": "#a0b8d0", "strength": 0.6}, "sun": sun}
	d.merge(extra, true)
	return Lights.sanitize(d)


## The table a camera on episode 1234 sees, on the old board table's top.
func _seen() -> PackedVector3Array:
	var lay := TableLook.layout_of(1234)
	var top := Tables.sanitize(null, null, {}, [])["top"] as Dictionary
	return TableLook.seen_points(lay["camera"], float(lay["fov"]), top)


func _bounds() -> AABB:
	return AABB(Vector3(-0.95, -0.05, -0.45), Vector3(1.9, 0.45, 0.9))


func _geom(light: Dictionary) -> Array:
	return Lights.screens_of(light, Vector3(0.0, 0.0, -0.02), _bounds(), _seen(), 77)


func _sanitize() -> bool:
	_ok(Lights.sanitize(null).is_empty() and Lights.sanitize({}).is_empty(), "nothing written is not {}")
	var notes := PackedStringArray()
	_ok(Lights.sanitize("a sunny day", notes).is_empty() and not notes.is_empty(),
		"a light that is not an object is not dropped and said")
	notes = PackedStringArray()
	var l := Lights.sanitize({"sky": {"color": "blue", "strength": 7},
		"sun": {"look": "a laser", "from": "north by northwest", "height": 140, "color": "#ffeedd", "strength": -2},
		"through": [{"kind": "window"}, {"kind": "a chandelier"}, "glass", {"kind": "leaves", "cover": 3, "size": 0.1},
			{"kind": "awning"}, {"kind": "blinds"}],
		"clouds": {"cover": 0.4, "size": 9, "speed": -1},
		"birds": {"look": "dragon"},
		"lamps": [{"look": "torch", "name": "a", "shadows": true}, {"look": "fire", "name": "b", "shadows": true},
			{"look": "lamp", "name": "c", "shadows": true}, {"look": "spotlight"}, {"look": "neon", "name": "d"},
			{"look": "candles", "name": "e"}]}, notes)
	var sky: Dictionary = l["sky"]
	_ok(Props._is_color(sky["color"]) and float(sky["strength"]) == 1.0, "the sky is not made safe: %s" % str(sky))
	var sun: Dictionary = l["sun"]
	_ok(String(sun["look"]) == "sun" and float(sun["height"]) <= Lights.WALL_SUN and float(sun["strength"]) == 0.0
		and float(sun["from"]) == 270.0, "the sun is not made safe: %s" % str(sun))
	var kinds: Array = (l["through"] as Array).map(func(s: Dictionary) -> String: return String(s["kind"]))
	_ok(kinds == ["window", "leaves", "awning"], "screens kept: %s (unknown ones dropped, the cap kept)" % str(kinds))
	var leaves: Dictionary = (l["through"] as Array)[1]
	_ok(float(leaves["cover"]) <= 0.95 and float(leaves["size"]) >= 2.0, "a canopy's numbers are not clamped: %s" % str(leaves))
	_ok(float((l["clouds"] as Dictionary)["size"]) == 1.0 and float((l["clouds"] as Dictionary)["speed"]) == 0.0,
		"the clouds are not clamped")
	_ok((l["birds"] as Dictionary).is_empty(), "an unknown bird flew")
	var lamps: Array = l["lamps"]
	_ok(lamps.size() == Lights.MAX_LAMPS, "%d lamps kept, the cap is %d" % [lamps.size(), Lights.MAX_LAMPS])
	var casting := 0
	for lamp: Variant in lamps:
		casting += 1 if bool((lamp as Dictionary)["shadows"]) else 0
	_ok(casting == Lights.MAX_SHADOWED, "%d lamps cast, at most %d may" % [casting, Lights.MAX_SHADOWED])
	for what: Variant in ["a laser", "north by northwest", "a chandelier", "dragon", "spotlight", "past %d screens"
		% Lights.MAX_SCREENS,
		"lowered", "casts no shadows"]:
		var said := false
		for n in notes:
			said = said or String(n).contains(what)
		_ok(said, "nothing was said about %s: %s" % [what, str(notes)])
	# named and numbered directions
	_ok(float(Lights.sanitize({"sun": {"from": "front right"}})["sun"]["from"]) == 45.0, "a named direction is not its degrees")
	_ok(is_equal_approx(float(Lights.sanitize({"sun": {"from": -90}})["sun"]["from"]), 270.0), "degrees are not taken round")
	# no sun: no screens, no birds
	notes = PackedStringArray()
	var dark := Lights.sanitize({"sky": {"strength": 0.05}, "through": [{"kind": "window"}], "birds": {"look": "gull"}}, notes)
	_ok((dark["through"] as Array).is_empty() and (dark["birds"] as Dictionary).is_empty() and notes.size() >= 2,
		"with no sun, a screen or a bird was kept, or not said: %s" % str(notes))
	# a sun high over open sky stays high; through a wall it is lowered
	_ok(float(_light({}, {"height": 80})["sun"]["height"]) == 80.0, "an open sky's high sun was lowered")
	_ok(float(_light({"through": [{"kind": "blinds"}]}, {"height": 80})["sun"]["height"]) == Lights.WALL_SUN,
		"a sun through blinds was not lowered")
	return true


func _vocabulary() -> bool:
	var text := Lights.describe()
	var missing := PackedStringArray()
	for reg: Variant in [Lights.SUNS, Lights.SCREENS, Lights.LATTICES, Lights.BIRDS, Lights.LAMPS, Lights.FROM]:
		for k: Variant in reg:
			if not text.contains(String(k)):
				missing.append(String(k))
	_ok(missing.is_empty(), "the vocabulary leaves out: %s" % ", ".join(missing))
	var line := Lights.summary(_light({"through": [{"name": "the window", "kind": "window"}], "clouds": {"cover": 0.4},
		"birds": {"look": "gull"}, "lamps": [{"name": "a torch", "look": "torch", "from": "left"}]}))
	_ok(line.contains("window") and line.contains("clouds") and line.contains("gull") and line.contains("a torch"),
		"the summary leaves things out: %s" % line)
	_ok(Lights.summary({}).is_empty(), "no light has a summary")
	return true


func _noise() -> bool:
	var lo := INF
	var hi := -INF
	var same := true
	var rough := 0.0
	var smooth := 0.0
	for i in 400:
		var p := Vector2(float(i) * 0.37 - 50.0, float(i % 23) * 1.3 - 9.0)
		var v := Lights.fbm(p, 12345)
		lo = minf(lo, v)
		hi = maxf(hi, v)
		same = same and Lights.fbm(p, 12345) == v and Lights.noise(p, 9) == Lights.noise(p, 9)
		var q := p + Vector2(0.01, 0.0)
		rough += absf(Lights.fbm(q, 12345) - v)
		smooth += absf(Lights.fbm(q, 12345, 2) - Lights.fbm(p, 12345, 2))
	_ok(lo >= 0.0 and hi <= 1.0 and hi - lo > 0.3, "the noise is out of range or flat: %.3f..%.3f" % [lo, hi])
	_ok(same, "the noise does not repeat")
	_ok(smooth < rough, "two octaves are not smoother than four (%.4f, %.4f)" % [smooth, rough])
	return true


## Where the sun falls through a window, two-sided.
func _window() -> bool:
	var at := Vector2(10.0, -8.0)
	var light := _light({"through": [{"name": "w", "kind": "window", "at": [at.x, at.y], "size": [100, 140], "panes": [2, 3],
		"bars": 4}]})
	var s := Lights.sun_dir(light["sun"])
	var g := _geom(light)
	var mid := Vector3(at.x * 0.01, 0.0, -0.02 + at.y * 0.01)
	# the middle of the middle pane, a pane's width off in x (a bar lies on the middle line)
	var pane := mid + Vector3(0.0, 0.0, 0.0)
	var lit_near := 0
	for dx: Variant in [-0.25, 0.25]:
		lit_near += 1 if Lights.sunlit(g, s, pane + Vector3(dx, 0.0, 0.0), 0.0) else 0
	_ok(lit_near == 2, "the window's patch does not light the panes either side of its middle (%d of 2)" % lit_near)
	_ok(not Lights.sunlit(g, s, mid + Vector3(2.5, 0.0, 0.0), 0.0)
		and not Lights.sunlit(g, s, mid + Vector3(-2.5, 0.0, 0.0), 0.0),
		"the table far past the window's patch is in the sun")
	# its bars: somewhere inside the patch is shaded
	var shaded_in := 0
	for i in 200:
		var p := mid + Vector3(_rng.randf_range(-0.45, 0.45), 0.0, _rng.randf_range(-0.2, 0.2))
		shaded_in += 0 if Lights.sunlit(g, s, p, 0.0) else 1
	_ok(shaded_in > 5 and shaded_in < 120, "the bars shade %d of 200 points inside the patch" % shaded_in)
	# aimed elsewhere, the patch moves with it
	var moved := _light({"through": [{"name": "w", "kind": "window", "at": [at.x + 60.0, at.y], "size": [100, 140],
		"panes": [1, 1], "bars": 0}]})
	var gm := _geom(moved)
	_ok(Lights.sunlit(gm, s, mid + Vector3(0.6, 0.0, 0.0), 0.0) and not Lights.sunlit(gm, s, mid + Vector3(-0.6, 0.0, 0.0), 0.0),
		"aimed 60 cm to the right, the patch did not go with it")
	# the control: no screen, all of it lit
	_ok(Lights.coverage(_geom(_light()), s, _seen(), 0.0) == 1.0,
		"control: with nothing to fall through, not all the table is lit")
	_ok(Lights.coverage(g, s, _seen(), 0.0) < 0.9, "a window lights nearly all the table: the wall shades nothing")
	# the wall stands past everything on the sun's side, from every side
	for from: Variant in [0.0, 60.0, 90.0, 150.0, 200.0, 270.0, 330.0]:
		for h: Variant in [10.0, 40.0, 65.0]:
			var lw := _light({"through": [{"name": "w", "kind": "window"}]}, {"from": from, "height": h})
			var gw: Dictionary = _geom(lw)[0]
			var n: Vector3 = gw["normal"]
			var o: Vector3 = gw["origin"]
			var past := true
			for k in 8:
				past = past and (o - _bounds().get_endpoint(k)).dot(n) > 0.0
			_ok(past, "from %d at %d degrees the wall stands in the set" % [int(from), int(h)])
	var over: Dictionary = _geom(_light({"through": [{"name": "l", "kind": "leaves"}]}))[0]
	_ok((over["origin"] as Vector3).y > _bounds().end.y, "a canopy hangs into the set")
	return true


## What else the sun falls through, each against what it was asked.
func _screens() -> bool:
	var seen := _seen()
	var sun := {"look": "sun", "from": "right", "height": 50}
	var s := Lights.sun_dir(Lights.sanitize({"sun": sun})["sun"])
	for cover: Variant in [0.2, 0.5, 0.8]:
		var aw := _light({"through": [{"name": "a", "kind": "awning", "cover": cover, "sway": 0.0}]}, sun)
		var lit := Lights.coverage(_geom(aw), s, seen, 0.0)
		_ok(absf((1.0 - lit) - cover) < 0.06, "an awning asked to shade %.0f%% shades %.0f%%"
			% [cover * 100.0, (1.0 - lit) * 100.0])
	var none := _light({"through": [{"name": "a", "kind": "awning", "cover": 0.0}]}, sun)
	_ok(Lights.coverage(_geom(none), s, seen, 0.0) > 0.97, "control: an awning shading nothing shades the table")
	var pa := _light({"through": [{"name": "p", "kind": "parasol", "at": [20, -10], "size": 200}]}, sun)
	var gp := _geom(pa)
	_ok(not Lights.sunlit(gp, s, Vector3(0.2, 0.0, -0.12), 0.0) and Lights.sunlit(gp, s, Vector3(-1.9, 0.0, -0.12), 0.0),
		"a parasol does not shade round its middle, or shades past its reach")
	# leaves hold back about what they cover, and stir
	var pts := PackedVector3Array()
	for i in 600:
		pts.append(Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.5, 0.3)))
	for cover: Variant in [0.3, 0.7]:
		var lv := _light({"through": [{"name": "l", "kind": "leaves", "cover": cover, "size": 8, "sway": 0.5}]}, sun)
		var gl := _geom(lv)
		var held := 1.0 - Lights.coverage(gl, s, pts, 0.0)
		_ok(absf(held - cover) < 0.15, "leaves covering %.0f%% hold back %.0f%%" % [cover * 100.0, held * 100.0])
	var stir := _light({"through": [{"name": "l", "kind": "leaves", "cover": 0.5, "size": 8, "sway": 0.6}]}, sun)
	var still := _light({"through": [{"name": "l", "kind": "leaves", "cover": 0.5, "size": 8, "sway": 0.0}]}, sun)
	var moved := 0
	var unmoved := 0
	var gs := _geom(stir)
	var gt := _geom(still)
	for p in pts:
		moved += 1 if Lights.sunlit(gs, s, p, 0.0) != Lights.sunlit(gs, s, p, 3.0) else 0
		unmoved += 1 if Lights.sunlit(gt, s, p, 0.0) != Lights.sunlit(gt, s, p, 3.0) else 0
	_ok(moved > 20 and unmoved == 0, "leaves in a breeze moved %d points in 3 s, in still air %d" % [moved, unmoved])
	for kind: Variant in ["fronds", "branches"]:
		var c := Lights.coverage(_geom(_light({"through": [{"name": "c", "kind": kind, "cover": 0.5}]}, sun)), s, pts, 0.0)
		_ok(c > 0.25 and c < 0.75, "%s covering half let through %.0f%%" % [kind, c * 100.0])
	# blinds let through about what they are open, inside the window
	var low := {"look": "sun", "from": "right", "height": 35}
	var sl := Lights.sun_dir(Lights.sanitize({"sun": low})["sun"])
	var bl := _light({"through": [{"name": "b", "kind": "blinds", "size": [300, 300], "slats": 5, "open": 0.4, "bars": 0}]}, low)
	var inside := PackedVector3Array()
	for i in 400:
		inside.append(Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.25, 0.2)))
	var through := Lights.coverage(_geom(bl), sl, inside, 0.0)
	_ok(absf(through - 0.4) < 0.1, "blinds open 40%% let through %.0f%%" % (through * 100.0))
	for pat: Variant in Lights.LATTICES:
		var la := _light({"through": [{"name": "x", "kind": "lattice", "size": [300, 300], "pattern": pat, "cell": 8,
			"bars": 1.5}]}, low)
		var c := Lights.coverage(_geom(la), sl, inside, 0.0)
		_ok(c > 0.1 and c < 0.95, "a lattice of %s lets through %.0f%%" % [pat, c * 100.0])
	var sl_over := _light({"through": [{"name": "s", "kind": "slats", "slats": 20, "open": 0.5}]}, sun)
	var cs := Lights.coverage(_geom(sl_over), s, pts, 0.0)
	_ok(absf(cs - 0.5) < 0.1, "slats open half let through %.0f%%" % (cs * 100.0))
	return true


func _clouds() -> bool:
	_ok(Lights.cloud_field({}, 1).is_empty() and Lights.transmission({}, 12.0) == 1.0, "a clear sky dims the sun")
	var covered := Lights.cloud_field(Lights.sanitize({"sun": {}, "clouds": {"cover": 1.0, "thickness": 0.7}})["clouds"], 3)
	var steady := true
	var tau0 := Lights.transmission(covered, 0.0)
	for t in range(0, 600, 7):
		steady = steady and absf(Lights.transmission(covered, float(t)) - tau0) < 1e-5
	_ok(steady and tau0 < 0.6, "a covered sky does not hold the sun back steadily (%.2f)" % tau0)
	for cover: Variant in [0.15, 0.5, 0.85]:
		var under := 0.0
		var n := 0
		for seed in 6:
			var f := Lights.cloud_field(Lights.sanitize({"sun": {},
				"clouds": {"cover": cover, "size": 0.3, "speed": 0.6}})["clouds"], seed * 31 + 5)
			for i in 3600:
				under += 1.0 if Lights.cloud_at(f, float(i)) > 0.5 else 0.0
				n += 1
		var share := under / float(n)
		_ok(absf(share - cover) < 0.2, "clouds covering %.0f%% of the sky hide the sun %.0f%% of the time"
			% [cover * 100.0, share * 100.0])
	# no cloud in a flicker: the shortest passing over an hour, against the four-octave field
	var shortest := INF
	var shortest4 := INF
	var f2 := Lights.cloud_field(Lights.sanitize({"sun": {}, "clouds": {"cover": 0.3, "size": 0.3, "speed": 0.7}})["clouds"], 11)
	var into := -1.0
	var into4 := -1.0
	for i in 36000:
		var t := float(i) * 0.1
		var c := Lights.cloud_at(f2, t) > 0.5
		var p: Vector2 = (f2["start"] as Vector2) - (f2["wind"] as Vector2) * t
		var d4 := Lights.fbm(p, int(f2["salt"]))
		var c4 := d4 > float(f2["thr"])
		if c and into < 0.0:
			into = t
		elif not c and into >= 0.0:
			shortest = minf(shortest, t - into)
			into = -1.0
		if c4 and into4 < 0.0:
			into4 = t
		elif not c4 and into4 >= 0.0:
			shortest4 = minf(shortest4, t - into4)
			into4 = -1.0
	_ok(shortest >= 3.0, "a cloud passes the sun in %.1f s - a flicker" % shortest)
	_ok(shortest4 < shortest, "control: the four-octave field has no shorter passings (%.1f s against %.1f s)"
		% [shortest4, shortest])
	_ok(Lights.transmission(f2, 123.4) == Lights.transmission(f2, 123.4), "the same time gives another light")
	return true


func _birds() -> bool:
	var birds := Lights.sanitize({"sun": {},
		"birds": {"look": "gull", "every": 30, "flock": 3, "speed": 0.5}})["birds"] as Dictionary
	var cs := Lights.crossings(birds, 99)
	var first := []
	for c: Variant in cs:
		if float((c as Dictionary)["t"]) < 3600.0:
			first.append(c)
	var mean := 3600.0 / maxf(float(first.size()), 1.0)
	_ok(mean > 30.0 * 0.65 and mean < 30.0 * 1.5, "birds asked every 30 s come every %.0f s" % mean)
	_ok(str(Lights.crossings(birds, 99)) == str(cs), "the same seed gives other skies")
	var over := 0
	var flocks := 0
	for c: Variant in first:
		var d: Dictionary = c
		var near := INF
		var t := float(d["t"]) - 1.0
		while t < float(d["t"]) + 1.0:
			for b: Variant in Lights.birds_at(cs, "gull", t):
				near = minf(near, ((b as Dictionary)["at"] as Vector2).length())
			t += 0.02
		over += 1 if near < 0.6 else 0
		flocks += 1 if (d["members"] as Array).size() >= 2 else 0
	_ok(over == first.size(), "%d of %d crossings pass over the table" % [over, first.size()])
	_ok(flocks > first.size() / 2, "a flock of 3 flew alone %d times of %d" % [first.size() - flocks, first.size()])
	# a hawk wheels back over the table
	var hawk := Lights.sanitize({"sun": {}, "birds": {"look": "hawk", "every": 60}})["birds"] as Dictionary
	var hc := Lights.crossings(hawk, 7)
	var visit: Dictionary = hc[0]
	var passes := 0
	var was := false
	var t2 := float(visit["t"])
	while t2 < float(visit["t"]) + float(visit["dur"]):
		var now := false
		for b: Variant in Lights.birds_at(hc, "hawk", t2):
			now = now or ((b as Dictionary)["at"] as Vector2).length() < 0.8
		if now and not was:
			passes += 1
		was = now
		t2 += 0.05
	_ok(passes >= 2, "a hawk's shadow crossed the table %d time(s) in its visit" % passes)
	return true


func _lamps() -> bool:
	var lay := TableLook.layout_of(1234)
	var cam: Transform3D = lay["camera"]
	var fov := float(lay["fov"])
	var in_shot := func(at: Vector3) -> bool: return Cameras.in_shot(cam, fov, at)
	var middle := Vector3(0.0, 0.0, -0.02)
	var seen_lamp := Lights.sanitize({"lamps": [{"look": "lantern", "from": "back", "distance": 60,
		"height": 5}]})["lamps"][0] as Dictionary
	_ok(bool(in_shot.call(middle + Vector3(0.0, 0.05, -0.6))), "the instrument: a lantern on the far cloth is not in the shot")
	var placed := Lights.lamp_place(seen_lamp, middle, in_shot)
	_ok(bool(placed["moved"]) and not bool(in_shot.call(placed["at"])), "a lamp asked for in the shot stays in it")
	var out_lamp := Lights.sanitize({"lamps": [{"look": "torch", "from": "front left", "distance": 150,
		"height": 90}]})["lamps"][0] as Dictionary
	_ok(not bool(Lights.lamp_place(out_lamp, middle, in_shot)["moved"]), "control: a torch behind the camera was moved")
	var both := Lights.build(Lights.sanitize({"lamps": [{"name": "seen", "look": "lantern", "from": "back", "distance": 60,
		"height": 5},
		{"name": "behind", "look": "torch", "from": "front left", "distance": 150, "height": 90}]}),
		{"middle": middle, "bounds": _bounds(), "seen": _seen(), "env": Environment.new(), "room": null, "in_shot": in_shot}, 7)
	var lit: Array = both.lamps
	_ok(bool((lit[0] as Dictionary)["moved"]) and ((lit[0] as Dictionary)["light"] as Light3D).light_specular == 0.0,
		"a lamp moved out of the shot mirrors nothing (%.3f)" % ((lit[0] as Dictionary)["light"] as Light3D).light_specular)
	_ok(not bool((lit[1] as Dictionary)["moved"]) and ((lit[1] as Dictionary)["light"] as Light3D).light_specular > 0.0,
		"control: a lamp where it was written keeps its glint (%.3f)"
			% ((lit[1] as Dictionary)["light"] as Light3D).light_specular)
	both.root.free()
	# a lamp out beside the table: every strength a different light, none past what the table takes
	var hot := 0.8
	var stage := {"middle": middle, "bounds": _bounds(), "seen": _seen(), "env": Environment.new(), "room": null,
		"in_shot": Callable()}
	var fitted: Array = []
	var under: Array = []
	var near := 0.0
	for st: Variant in [0.1, 0.5, 1.0]:
		var fire := Lights.build(Lights.sanitize({"lamps": [{"name": "fire", "look": "fire", "from": "right",
			"strength": st}]}), stage, 7)
		fire.fit(hot)
		var d: Dictionary = fire.lamps[0]
		near = Lights.lamp_near(d["base"], stage)
		fitted.append(float(d["energy"]))
		under.append(minf(float(d["asked"]), Lights.LAMP_HEAT * absf((d["base"] as Vector3).y - middle.y) / hot))
		fire.release()
	_ok(fitted[0] < fitted[1] * 0.3 and fitted[1] < fitted[2] * 0.6, "a fire's strength 0.1, 0.5, 1 gives %.2f, %.2f, %.2f"
		% fitted)
	_ok(is_equal_approx(under[0], under[1]) and is_equal_approx(under[1], under[2]),
		"control: held as a lamp straight over the table, the three differ (%.2f, %.2f, %.2f)" % under)
	_ok(fitted[2] * hot / near <= Lights.LAMP_HEAT + 1e-4, "at full strength what faces it nearest takes %.2f"
		% (fitted[2] * hot / near))
	_ok(is_equal_approx(Lights.lamp_near(middle + Vector3(0.2, 0.85, 0.1), stage), 0.85),
		"a lamp over the table is as far from it as it is high (%.2f)"
			% Lights.lamp_near(middle + Vector3(0.2, 0.85, 0.1), stage))
	_ok(is_equal_approx(Lights.lamp_fitted(0.6, 0.5, 2.0), 0.6), "a lamp within what the table takes is not what it asks")
	# a low lamp's flicker stirs its shadows: never up or down by more than its share of how high it stands
	var low := Lights.build(Lights.sanitize({"lamps": [{"name": "fire", "look": "fire", "from": "right", "height": 15}]}), stage,
		7)
	var ld: Dictionary = low.lamps[0]
	var rise := float(ld["rise"])
	var most := 0.0
	var own := 0.0
	for i in 600:
		var t := float(i) * 0.37
		low.tick(t)
		most = maxf(most, absf((ld["light"] as Light3D).position.y - (ld["base"] as Vector3).y))
		own = maxf(own, absf((Lights.flicker("fire", ld["fk"], t)["jitter"] as Vector3).y))
	_ok(most <= rise + 1e-5 and most > 0.0, "a fire 0.15 m over the table rises and falls %.4f m, past %.4f" % [most, rise])
	_ok(own > rise * 2.0, "control: its flicker asks no more than that (%.4f of %.4f)" % [own, rise])
	low.release()
	# each its own way
	var hk := Lights.flicker_of(Lights.sanitize({"lamps": [{"look": "headlights", "every": 30}]})["lamps"][0], 7)
	var passing := 0
	for i in 6000:
		passing += 1 if float(Lights.flicker("headlights", hk, float(i) * 0.1)["bright"]) > 0.05 else 0
	_ok(passing > 50 and passing < 2000, "headlights shine %d of 6000 moments - not only as they pass" % passing)
	var sk := Lights.flicker_of(Lights.sanitize({"lamps": [{"look": "screen"}]})["lamps"][0], 8)
	var cuts := {}
	for i in 100:
		cuts[snappedf(float(Lights.flicker("screen", sk, float(i) * 0.5)["bright"]), 0.05)] = true
	_ok(cuts.size() >= 4, "a screen's light does not change with its cuts (%d levels)" % cuts.size())
	var tk := Lights.flicker_of(Lights.sanitize({"lamps": [{"look": "torch"}]})["lamps"][0], 9)
	_ok(str(Lights.flicker("torch", tk, 42.0)) == str(Lights.flicker("torch", tk, 42.0)), "the same time gives another flicker")
	return true


## An electric light is steady, and a failing one browns out ([method Lights._failing]).
func _failing() -> bool:
	for look: Variant in ["lamp", "hanging lamp", "street lamp", "fluorescent", "neon"]:
		var fk := Lights.flicker_of(Lights.sanitize({"lamps": [{"look": look}]})["lamps"][0], 6)
		var steady := true
		for i in 3600:
			var f := Lights.flicker(look, fk, float(i) * 1.003)
			steady = steady and float(f["bright"]) == 1.0 and (f["tint"] as Color) == Color(1, 1, 1)
		_ok(steady, "a sound %s is not steady" % look)
	var notes := PackedStringArray()
	var torch: Dictionary = Lights.sanitize({"lamps": [{"look": "torch", "failing": true}]}, notes)["lamps"][0]
	_ok(not torch.has("failing") and notes.size() == 1, "a torch fails, or is not said: %s" % notes)
	var spells := 0
	var dim := 0
	var n := 0
	var lowest := 1.0
	var fastest := 0.0
	var bunched: Array = []
	var warm := true
	for seed in 5:
		var lamp: Dictionary = Lights.sanitize({"lamps": [{"look": "lamp", "failing": true, "every": 240}]})["lamps"][0]
		var fk := Lights.flicker_of(lamp, 40 + seed)
		var starts: PackedFloat32Array = fk["spells"]
		var hour := 0
		while hour < starts.size() and starts[hour] < 3600.0:
			hour += 1
		spells += hour
		for k in hour:
			var sags := Lights._sags(int(fk["salt"]), k, float((fk["spell_lens"] as PackedFloat32Array)[k]), false)
			bunched.append(sags.size())
			var out := sags.any(func(sg: Array) -> bool: return float(sg[2]) <= 0.0)
			# 60 frames a second through the spell, a moment either side
			var last := 1.0
			var t := starts[k] - 0.5
			while t < starts[k] + float((fk["spell_lens"] as PackedFloat32Array)[k]) + 2.0:
				var f := Lights.flicker("lamp", fk, t)
				var b := float(f["bright"])
				if not out:
					lowest = minf(lowest, b)
					fastest = maxf(fastest, last - b)
				if b < 0.5:
					warm = warm and (f["tint"] as Color).b < (f["tint"] as Color).r * 0.9
				last = b
				t += 1.0 / 60.0
		for i in 3600 * 4:
			n += 1
			dim += 1 if float(Lights.flicker("lamp", fk, float(i) * 0.25)["bright"]) < 0.9 else 0
	_ok(spells >= 5 and spells <= 5 * 30,
		"a failing lamp over five hours had %d bad spells (every 240 s asks for some fifteen an hour)" % spells)
	_ok(float(dim) / float(n) < 0.03, "a failing lamp is dim %s of the time" % str(snappedf(float(dim) / float(n), 0.001)))
	bunched.sort()
	_ok(not bunched.is_empty() and int(bunched[bunched.size() / 2]) >= 3, "a bad spell's sags do not bunch (median %s)"
		% str(bunched[bunched.size() / 2] if not bunched.is_empty() else "-"))
	_ok(lowest >= 0.2 and lowest < 0.8, "a failing bulb, all but out only in its dropouts, sank to %s"
		% str(snappedf(lowest, 0.01)))
	_ok(fastest < 0.45, "a failing bulb dimmed %s in one frame - faster than a filament cools" % str(snappedf(fastest, 0.01)))
	_ok(warm, "a failing bulb dimmed without warming")
	# the filament lags: the voltage drops at once, the light's least comes tens of milliseconds after
	var lamp: Dictionary = Lights.sanitize({"lamps": [{"look": "lamp", "failing": true}]})["lamps"][0]
	var fk := Lights.flicker_of(lamp, 41)
	var s0 := float((fk["spells"] as PackedFloat32Array)[0])
	var sg: Array = Lights._sags(int(fk["salt"]), 0, float((fk["spell_lens"] as PackedFloat32Array)[0]), false)[0]
	var least := 1.0
	var least_at := 0.0
	var t := s0 + float(sg[0])
	while t < s0 + float(sg[1]) + 0.05:
		var b := float(Lights.flicker("lamp", fk, t)["bright"])
		if b < least:
			least = b
			least_at = t - s0 - float(sg[0])
		t += 0.001
	_ok(float(sg[1]) - float(sg[0]) < 0.03 or least_at >= 0.03,
		"a bulb's light was least %s s into a sag: no slower than the voltage" % str(snappedf(least_at, 0.001)))
	_ok(float(Lights.flicker("lamp", fk, s0 + float(sg[0]) + 0.001)["bright"]) > 0.95,
		"the control: a bulb went dark the moment the voltage sagged")
	# a tube's bank loses one tube; a sign one stroke
	for look: Variant in ["fluorescent", "neon"]:
		var tf := Lights.flicker_of(Lights.sanitize({"lamps": [{"look": look, "failing": true, "every": 120}]})["lamps"][0], 7)
		var parts := float(tf["parts"])
		var low := 1.0
		var any := false
		var ts: PackedFloat32Array = tf["spells"]
		for k in mini(ts.size(), 40):
			var length := float((tf["spell_lens"] as PackedFloat32Array)[k])
			# a spell holding its moment all but out aside
			if Lights._sags(int(tf["salt"]), k, length, look == "neon").any(func(q: Array) -> bool: return float(q[2]) <= 0.0):
				continue
			var t2 := ts[k] - 0.2
			while t2 < ts[k] + length + 1.5:
				var b := float(Lights.flicker(look, tf, t2)["bright"])
				low = minf(low, b)
				any = any or b < 0.999
				t2 += 0.004
		_ok(any and low >= 1.0 - 1.0 / parts - 1e-3, "a failing %s fell to %s, more than one of its %d tubes or strokes"
			% [look, str(snappedf(low, 0.01)), int(parts)])
	# the same at any time asked
	var times: Array = []
	for i in 400:
		times.append(s0 - 0.2 + float(i) * 0.013)
	var asked := {}
	for t2: Variant in times:
		asked[t2] = Lights.flicker("lamp", fk, t2)["bright"]
	times.shuffle()
	var again := Lights.flicker_of(lamp, 41)
	var same := true
	for t2: Variant in times:
		same = same and is_equal_approx(float(Lights.flicker("lamp", again, t2)["bright"]), float(asked[t2]))
	_ok(same, "a failing bulb asked out of order is not the bulb asked in order")
	return true


## Lightning over an hour's storm, against the retired flash and the retired storm.
func _lightning() -> bool:
	var fk := Lights.flicker_of(Lights.sanitize({"lamps": [{"look": "lightning", "every": 20}]})["lamps"][0], 5)
	var events: PackedFloat32Array = fk["events"]
	var dark := 0
	var lit := 0
	for i in 36000:
		var b := float(Lights.flicker("lightning", fk, float(i) * 0.1)["bright"])
		dark += 1 if b < 0.01 else 0
		lit += 1 if b > 0.2 else 0
	_ok(dark > 34000 and lit > 20, "lightning is not dark but for its flashes (%d dark, %d lit of 36000 moments)" % [dark, lit])
	var now := _flashes(events, func(t: float) -> float: return float(Lights.flicker("lightning", fk, t)["bright"]))
	var old := _flashes(events, func(t: float) -> float: return _retired_flash(fk, t))
	print("  lightning, %d flashes in the hour: %s; the retired flash: %s"
		% [(now["tops"] as Array).size(), _flash_note(now), _flash_note(old)])
	_ok(_median(now["falls"]) <= 3.0,
		"a stroke is not gone in a frame or two (half the flashes' quickest fall to a quarter takes %d frames)"
		% _median(now["falls"]))
	_ok(_median(old["falls"]) >= 4.0, "control: the retired flash's pulses die fast (%d frames)" % _median(old["falls"]))
	var counts := {}
	for c: int in now["flickers"]:
		counts[c] = true
	_ok(counts.has(1) and (now["flickers"] as Array).max() >= 5 and counts.size() >= 4,
		"flashes do not flicker unalike - a single blink, five times and more (%s)" % str(counts.keys()))
	_ok(not (old["flickers"] as Array).has(1) and (old["flickers"] as Array).max() <= 4,
		"control: the retired flash flickers two to four times, every time")
	_ok(_spread(now["tops"]) >= 2.0,
		"flashes are not near and far - as bright as each other (%.1fx between the bright and the faint)" % _spread(now["tops"]))
	_ok(_spread(old["tops"]) < 1.5, "control: the retired flash is as bright every time (%.1fx)" % _spread(old["tops"]))
	_ok((now["runs"] as Array).min() <= 100.0 and (now["runs"] as Array).max() >= 250.0,
		"flashes are not some over in a tenth of a second, some holding lit a quarter (lit %d to %d ms)"
			% [(now["runs"] as Array).min(), (now["runs"] as Array).max()])
	_ok((old["runs"] as Array).min() > 100.0, "control: every retired flash lingers (%d ms the least)"
		% (old["runs"] as Array).min())
	# in bursts, about as often as asked - against the retired storm's gaps, each 20 s times e^N(0, 0.5)
	var soon := 0
	var gaps := 0
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var soon_old := 0
	for k in range(1, events.size()):
		if events[k] > 3600.0:
			break
		gaps += 1
		soon += 1 if events[k] - events[k - 1] < 8.0 else 0
		soon_old += 1 if 20.0 * exp(r.randfn(0.0, 0.5)) < 8.0 else 0
	_ok(float(soon) >= 0.15 * float(gaps) and gaps > 3600 / 26 and gaps < 3600 / 14,
		"lightning does not come in bursts about every 20 s (%d flashes, %d within 8 s of the last)" % [gaps, soon])
	_ok(float(soon_old) < 0.1 * float(gaps), "control: the retired storm's flashes come in no bursts (%d of %d)"
		% [soon_old, gaps])
	# every flash's light reaches the frames whole: what the frames take adds up to what it throws - against
	# each frame taken at its instant
	var off := 0.0
	var off_instant := 0.0
	var salt := int(fk["salt"])
	for i in events.size():
		if events[i] > 3600.0:
			break
		if i + 1 < events.size() and events[i + 1] - events[i] < Lights.FLASH_LONGEST + 0.1:
			continue
		var pulses := Lights._strokes(salt, i)
		var whole := Lights._flash_light(pulses, Lights.FLASH_LONGEST + 1.0)
		var framed := 0.0
		var instant := 0.0
		for k in range(ceili(events[i] * 60.0), floori((events[i] + Lights.FLASH_LONGEST) * 60.0) + 2):
			var t := float(k) / 60.0
			framed += float(Lights.flicker("lightning", fk, t)["bright"]) / 60.0
			var u := t - events[i]
			instant += (Lights._flash_light(pulses, u) - Lights._flash_light(pulses, u - 1e-6)) / 1e-6 / 60.0
		off = maxf(off, absf(framed - whole) / whole)
		off_instant = maxf(off_instant, absf(instant - whole) / whole)
	# photographed at its flickers - against the moments the retired preview picked by the clock
	var shot := 0
	var shot_old := 0
	var after := 1.0
	for k in 40:
		var m := Lights.flash_moments(fk, after)
		var e := float(m[0])
		shot += 1 \
			if maxf(float(Lights.flicker("lightning", fk, m[1])["bright"]),
			float(Lights.flicker("lightning", fk, m[2])["bright"])) > 0.1 else 0
		shot_old += 1 \
			if maxf(float(Lights.flicker("lightning", fk, e + 0.18)["bright"]),
			float(Lights.flicker("lightning", fk, e + 0.45)["bright"])) > 0.1 else 0
		after = e + 0.01
	_ok(shot == 40, "a flash photographed is not caught lit (%d of 40)" % shot)
	_ok(shot_old < 30, "control: photographed by the clock, flashes are caught dark (%d of 40 lit)" % shot_old)
	_ok(off < 0.02, "a flash's light does not reach the frames whole (%.1f%% off at most)" % (off * 100.0))
	_ok(off_instant > 0.15, "control: taken at each frame's instant, a flash loses or doubles its light (%.0f%% off)"
		% (off_instant * 100.0))
	return true


## The flashes of [param events] in the first hour, [param bright] taken at 60 frames a second: each
## one's brightest frame (`tops`), its quickest fall from a flicker to a quarter of it (frames: `falls`),
## how many times it flickers - brightening again after dimming to half or less (`flickers`) - and its
## longest run lit over 0.1 (ms: `runs`).
func _flashes(events: PackedFloat32Array, bright: Callable) -> Dictionary:
	var out := {"tops": [], "falls": [], "flickers": [], "runs": []}
	for i in events.size():
		if events[i] > 3600.0:
			break
		if i + 1 < events.size() and events[i + 1] - events[i] < Lights.FLASH_LONGEST + 0.1:
			continue
		var v := PackedFloat32Array()
		for k in range(ceili(events[i] * 60.0), floori((events[i] + Lights.FLASH_LONGEST) * 60.0) + 2):
			v.append(float(bright.call(float(k) / 60.0)))
		var top := 0.0
		var count := 0
		var last := 0.0
		var trough := INF
		var run := 0
		var longest := 0
		var fall := 999
		for k in v.size():
			top = maxf(top, v[k])
			trough = minf(trough, v[k])
			run = run + 1 if v[k] > 0.1 else 0
			longest = maxi(longest, run)
			var before := v[k - 1] if k > 0 else 0.0
			var after := v[k + 1] if k + 1 < v.size() else 0.0
			if v[k] < 0.03 or v[k] < before or v[k] <= after:
				continue
			if count == 0 or trough <= 0.5 * minf(v[k], last):
				count += 1
				last = v[k]
			else:
				last = maxf(last, v[k])
			trough = v[k]
			# its fall to a quarter, unless it brightens again first
			for j in range(k + 1, v.size()):
				if v[j] <= v[k] * 0.25:
					fall = mini(fall, j - k)
					break
				if v[j] > v[j - 1]:
					break
		(out["tops"] as Array).append(top)
		(out["falls"] as Array).append(fall)
		(out["flickers"] as Array).append(count)
		(out["runs"] as Array).append(float(longest) * 1000.0 / 60.0)
	return out


func _flash_note(f: Dictionary) -> String:
	var counts := {}
	for c: int in f["flickers"]:
		counts[c] = int(counts.get(c, 0)) + 1
	var keys := counts.keys()
	keys.sort()
	return "flickers %s, quickest fall %d frames (median), brightest %.2f to %.2f, lit %d to %d ms" % [
		", ".join(PackedStringArray(keys.map(func(k: int) -> String: return "%dx%d" % [k, counts[k]]))),
		_median(f["falls"]), (f["tops"] as Array).min(), (f["tops"] as Array).max(), (f["runs"] as Array).min(),
			(f["runs"] as Array).max()]


func _median(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return float(b[b.size() / 2]) if not b.is_empty() else 0.0


## The 90th percentile of [param a] over its 10th.
func _spread(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return float(b[b.size() * 9 / 10]) / maxf(float(b[b.size() / 10]), 1e-6)


## The earlier flash model: at each strike two to four pulses, each dying over 60 ms, the first full and the rest at 0.7, taken at
## the frame's instant.
func _retired_flash(fk: Dictionary, t: float) -> float:
	var starts: PackedFloat32Array = fk["events"]
	var i := Lights._segment(starts, t)
	if starts.is_empty() or t < starts[i] or t > starts[i] + 1.2:
		return 0.0
	var h := Lights._hash(int(fk["salt"]) ^ (i * 7919))
	var pulses := 2 + (h & 0x3) % 3
	var out := 0.0
	for p in pulses:
		var at := starts[i] + float(p) * (0.12 + 0.18 * float((h >> (4 + p * 4)) & 0xF) / 15.0)
		if t >= at:
			out = maxf(out, exp(-(t - at) / 0.06) * (1.0 if p == 0 else 0.7))
	return out


func _built() -> bool:
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	var light := _light({"through": [{"name": "w", "kind": "window"}, {"name": "l", "kind": "leaves", "cover": 0.3}],
		"clouds": {"cover": 0.6, "size": 0.3, "speed": 0.8, "thickness": 0.9}, "birds": {"look": "crow", "flock": 2},
		"lamps": [{"name": "a", "look": "torch", "from": "left", "shadows": true},
			{"name": "b", "look": "lantern", "from": "right"}]})
	var stage := {"middle": Vector3(0.0, 0.0, -0.02), "bounds": _bounds(), "seen": _seen(), "env": env, "room": null,
		"in_shot": Callable()}
	var rig := Lights.build(light, stage, 11)
	root.add_child(rig.root)
	_ok(rig.sun != null and rig.sun.shadow_enabled, "the sun casts no shadow")
	# the leaves are soft (their default): the sun cast SOFT_SUNS times, each with a layer of its own
	_ok(rig.suns.size() == Lights.SOFT_SUNS, "a soft canopy's sun is cast %d times, not %d" % [rig.suns.size(), Lights.SOFT_SUNS])
	var screens := 0
	var per_sun: Array = []
	per_sun.resize(rig.suns.size())
	per_sun.fill(0)
	for n in rig.root.get_children():
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n
			_ok(mi.layers != 0 and (mi.layers & ~Lights.SCREEN_MASK) == 0 and mi.cast_shadow
				== GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
				"%s is drawn, or off the screens' layers" % mi.name)
			screens += 1
			for k in rig.suns.size():
				if (mi.layers & (rig.suns[k] as DirectionalLight3D).shadow_caster_mask) != 0:
					per_sun[k] = int(per_sun[k]) + 1
	_ok(screens == 1 + Lights.SOFT_SUNS + Lights.MAX_BIRDS, "%d screens and birds built" % screens)
	for k in rig.suns.size():
		# each sun: the window, its own copy of the leaves, every bird
		_ok(int(per_sun[k]) == 2 + Lights.MAX_BIRDS, "sun %d casts %d screens and birds" % [k, int(per_sun[k])])
	for l: Variant in rig.lamps:
		var node: Light3D = (l as Dictionary)["light"]
		_ok((node.shadow_caster_mask & Lights.SCREEN_MASK) == 0, "a lamp casts with the sun's screens")
	# the control: crisp screens alone - one sun, one caster each
	var crisp := Lights.build(_light({"through": [{"name": "w", "kind": "window"},
		{"name": "l", "kind": "leaves", "cover": 0.3, "soft": 0}]}), stage, 11)
	var crisp_n := 0
	for n in crisp.root.get_children():
		crisp_n += 1 if n is MeshInstance3D else 0
	_ok(crisp.suns.size() == 1 and crisp_n == 2, "crisp screens: %d suns, %d casters (want 1, 2)" % [crisp.suns.size(), crisp_n])
	crisp.root.free()
	# a low sun grazes a flat top, which a high sun's biases leave shading itself in stripes: its biases grow with the
	# cotangent of its height; the control, a sun at SUN_BIAS_HEIGHT and above, keeps the tabletop's own
	var low := Lights.build(_light({}, {"look": "sun", "from": "left", "height": 17}), stage, 11)
	var high := Lights.build(_light({}, {"look": "sun", "from": "left", "height": 60}), stage, 11)
	var lo_sun: DirectionalLight3D = low.sun
	var hi_sun: DirectionalLight3D = high.sun
	_ok(is_equal_approx(hi_sun.shadow_bias, Lights.SUN_BIAS.x) and is_equal_approx(hi_sun.shadow_normal_bias, Lights.SUN_BIAS.y),
		"control: a high sun's biases are not the tabletop's (%.3f, %.3f)" % [hi_sun.shadow_bias, hi_sun.shadow_normal_bias])
	_ok(lo_sun.shadow_normal_bias > Lights.SUN_BIAS.y * 3.0 and lo_sun.shadow_bias > Lights.SUN_BIAS.x * 2.0,
		"a 17-degree sun keeps a high sun's biases (%.3f, %.3f)" % [lo_sun.shadow_bias, lo_sun.shadow_normal_bias])
	_ok(Lights.sun_biases(2.0).y <= Lights.SUN_BIAS.y * Lights.SUN_BIAS_MOST + 1e-6,
		"a sun at the horizon's normal bias is not capped")
	low.root.free()
	high.root.free()
	# a cloud dims the sun
	var clear := -1.0
	var cloudy := -1.0
	for i in 2000:
		var t := float(i) * 0.5
		var c := Lights.cloud_at(rig.field, t)
		if c < 0.01 and clear < 0.0:
			clear = t
		if c > 0.99 and cloudy < 0.0:
			cloudy = t
	rig.fit(0.4)
	rig.tick(clear)
	var bright := rig.sun.light_energy
	rig.tick(cloudy)
	_ok(clear >= 0.0 and cloudy >= 0.0 and rig.sun.light_energy < bright * 0.3, "a cloud over the sun leaves %.2f of %.2f"
		% [rig.sun.light_energy, bright])
	# the exposure: fitted to a pale table, the palest thing takes no more than SUN_HEAT - unfitted, more
	var pale := 0.8
	var e := rig.sun_asked * sin(deg_to_rad(rig.sun_height)) + Lights.SKY_MAX * 0.6
	_ok(e * pale > Lights.SUN_HEAT, "control: unfitted, a pale table takes no more than the cap (%.2f)" % (e * pale))
	rig.fit(pale)
	var fitted := rig.sun_energy * sin(deg_to_rad(rig.sun_height)) + rig.sky_energy
	_ok(fitted * pale <= Lights.SUN_HEAT + 1e-4, "fitted, a pale table takes %.2f" % (fitted * pale))
	_ok(absf(rig.sun_energy / rig.sky_energy - rig.sun_asked / (Lights.SKY_MAX * 0.6)) < 1e-3,
		"fitted, the sun and the sky lost their ratio")
	rig.release()
	root.queue_free()
	await process_frame
	return true


## Shadows out of the shot.
func _shadows() -> bool:
	var notes := PackedStringArray()
	var l := Lights.sanitize({"sun": {"from": "back left", "height": 35},
		"lamps": [{"name": "glow", "look": "lantern", "shadows": true}, {"name": "dim", "look": "lamp", "shadows": false}],
		"shadows": [
			{"name": "junk", "parts": [{"shape": "teapot"}, "x"]},
			{"name": "beam", "parts": [{"shape": "box", "size": [900, 20, 20]}], "move": {"kind": "still"}},
			{"name": "rope",
				"parts": [{"shape": "tube", "path": [[0, 0, 0]]}, {"shape": "tube", "path": [[0, 0, 0], [0, -100, 0]]}],
				"move": {"kind": "wobble"}},
			{"name": "lantern", "around": "glow", "parts": [{"shape": "grille", "size": [20, 30]}]},
			{"name": "by dim", "by": "dim", "parts": [{"shape": "ball"}]},
			{"name": "fifth", "parts": [{"shape": "ring"}]}]}, notes)
	var cs: Array = l["shadows"]
	var names: Array = cs.map(func(c: Dictionary) -> String: return String(c["name"]))
	_ok(names == ["beam", "rope", "lantern", "by dim"], "shadows kept: %s (nothing to build, and past the cap, left out)"
		% str(names))
	_ok(((cs[0] as Dictionary)["parts"][0]["size"] as Vector3).x == Lights.CASTER_SIZE,
		"a beam past the largest size is not held to it")
	_ok(((cs[1] as Dictionary)["parts"] as Array).size() == 1 and String(((cs[1] as Dictionary)["move"] as Dictionary)["kind"])
		== "still",
		"a one-point tube was kept, or an unknown move not stilled")
	_ok(String((cs[2] as Dictionary)["around"]) == "glow" and String((cs[3] as Dictionary)["by"]) == "sun",
		"round a lamp, or by a lamp that casts no shadows: not settled (%s, %s)"
			% [(cs[2] as Dictionary)["around"], (cs[3] as Dictionary)["by"]])
	for what: Variant in ["teapot", "wobble", "\"dim\" is not a lamp that casts", "past %d shadows" % Lights.MAX_CASTERS,
		"path needs two"]:
		var said := false
		for n in notes:
			said = said or String(n).contains(what)
		_ok(said, "nothing was said about %s: %s" % [what, str(notes)])
	var lit_by_lamp := Lights.sanitize({"lamps": [{"name": "torch", "look": "torch", "shadows": true}],
		"shadows": [{"name": "x", "parts": [{"shape": "box"}]}]})
	_ok(String((lit_by_lamp["shadows"][0] as Dictionary)["by"]) == "torch", "with no sun, the lamp that casts does not throw it")
	var dark_notes := PackedStringArray()
	_ok((Lights.sanitize({"sky": {}, "shadows": [{"name": "x", "parts": [{"shape": "box"}]}]},
		dark_notes)["shadows"] as Array).is_empty()
		and str(dark_notes).contains("no light throws its shadow"), "a shadow with no light to throw it was kept, or not said")
	# built: copies round and along, and never past the cap
	var arms := Lights.caster_meshes(Lights.sanitize({"sun": {},
		"shadows": [{"name": "c", "parts": [{"shape": "ring", "radius": 30},
		{"parts": [{"shape": "tube", "path": [[0, 0, 0], [30, 0, 0]], "radius": 1}],
			"copies": {"around": {"count": 6}}}]}]})["shadows"][0]["parts"])
	var angles := {}
	for m: Variant in arms.slice(1):
		var at: Vector3 = ((m as Dictionary)["xform"] as Transform3D).origin
		angles[snappedf(rad_to_deg(atan2(at.z, at.x)), 1.0)] = true
	_ok(arms.size() == 7 and angles.size() == 6, "a hoop and six arms round it built as %d parts at %d angles"
		% [arms.size(), angles.size()])
	var row := Lights.caster_meshes(Lights.sanitize({"sun": {},
		"shadows": [{"name": "r",
		"parts": [{"shape": "box", "copies": {"line": {"count": 4, "step": [50, 0, 0]}}}]}]})["shadows"][0]["parts"])
	_ok(row.size() == 4 and is_equal_approx(((row[3] as Dictionary)["xform"] as Transform3D).origin.x, 1.5),
		"a row of four, half a meter apart, built wrong")
	var long_path: Array = []
	for i in 40:
		long_path.append([float(i) * 5.0, 0.0, 0.0])
	var many := Lights.caster_meshes(Lights.sanitize({"sun": {},
		"shadows": [{"name": "m", "parts": [{"shape": "tube", "path": long_path,
		"copies": {"around": {"count": 16}}}]}]})["shadows"][0]["parts"])
	_ok(many.size() == Lights.MAX_CASTER_MESHES, "a shadow built past the cap: %d parts" % many.size())
	# placed by where its shadow falls
	var lay := TableLook.layout_of(1234)
	var cam: Transform3D = lay["camera"]
	var fov := float(lay["fov"])
	var stage := {"middle": Vector3(0.0, 0.0, -0.02), "bounds": _bounds(), "in_shot": func(at: Vector3) -> bool: return Cameras.in_shot(cam, fov, at)}
	var sunny := Lights.sanitize({"sun": {"from": "right", "height": 40},
		"lamps": [{"name": "glow", "look": "lantern", "shadows": true}],
		"shadows": [{"name": "b", "parts": [{"shape": "box", "size": [300, 15, 15]}], "shadow": [20, -10], "height": 200},
			{"name": "low", "parts": [{"shape": "box", "size": [40, 15, 15]}], "shadow": [0, 0], "height": 15},
			{"name": "ring", "around": "glow", "parts": [{"shape": "ring", "radius": 20, "at": [0, -10, 0]}]}]})
	var s := Lights.sun_dir(sunny["sun"])
	var lamps_at := {"glow": Vector3(0.3, 0.8, 0.5)}
	for i in 2:
		var c: Dictionary = sunny["shadows"][i]
		var meshes := Lights.caster_meshes(c["parts"])
		var place := Lights.caster_place(c, meshes, sunny, stage, lamps_at)
		var mid: Vector3 = place["middle"]
		var lands := mid - s * (mid.y / s.y)
		var aim := Vector3(0.0, 0.0, -0.02) + Vector3(float(c["shadow"][0]) * 0.01, 0.0, float(c["shadow"][1]) * 0.01)
		_ok(lands.distance_to(aim) < 0.002, "\"%s\": the sun throws its middle's shadow %.1f cm from where it was aimed"
			% [c["name"], lands.distance_to(aim) * 100.0])
		_ok(not (place["box"] as AABB).intersects(_bounds()) and not Lights._box_seen(place["box"], stage["in_shot"]),
			"\"%s\" stands in the table or in the shot" % c["name"])
		_ok(bool(place["moved"]) == (i == 1), "\"%s\": raised %s (only the one asked to hang low should be)"
			% [c["name"], place["moved"]])
	var rc: Dictionary = sunny["shadows"][2]
	var rp := Lights.caster_place(rc, Lights.caster_meshes(rc["parts"]), sunny, stage, lamps_at)
	_ok(((rp["xform"] as Transform3D).origin).distance_to(lamps_at["glow"]) < 1e-4,
		"a thing round its lamp is not centered on the flame")
	# outlined a part at a time: two beams leave the sun between them
	var two := Lights.sanitize({"sun": {"from": "front", "height": 70},
		"shadows": [{"name": "two", "parts": [{"shape": "box", "size": [300, 10, 10],
		"copies": {"line": {"count": 2, "step": [0, 0, 60]}}}], "shadow": [0, 0], "height": 200}]})
	var tc: Dictionary = two["shadows"][0]
	var tm := Lights.caster_meshes(tc["parts"])
	var tp := Lights.caster_place(tc, tm, two, {"middle": Vector3(0.0, 0.0, -0.02), "bounds": _bounds()}, {})
	var outlines := Lights.caster_outlines(tm, tp["xform"], Lights.sun_dir(two["sun"]))
	# where the sun throws the middle (between the beams) and one beam (30 cm off it, toward the reader's far side)
	var between := Vector2(0.0, -0.02)
	var under := Vector2(0.0, -0.32)
	_ok(outlines.size() == 2 and Lights.in_outlines(outlines, under) and not Lights.in_outlines(outlines, between),
		"two beams' outlines do not leave the sun between them (%d outlines)" % outlines.size())
	var all_pts := PackedVector2Array()
	for o: Variant in outlines:
		all_pts.append_array(o)
	_ok(Geo.has_point(Geometry2D.convex_hull(all_pts), between),
		"control: one outline round both does not take in the sun between them")
	# swung
	var sw := Lights.swing_of(1.0, 0.5, 4242)
	var later := Lights.swing_of(1.0, 0.5, 4242)
	Lights.swing_at(later, 90.0)
	_ok(Lights.swing_at(sw, 30.0) == Lights.swing_at(later, 30.0),
		"the same time is another swing when later times were asked first")
	var calm := Lights.swing_of(1.0, 0.0, 4242)
	var stirred := 0.0
	for i in 600:
		stirred = maxf(stirred, Lights.swing_at(calm, float(i) * 0.1).length())
	_ok(stirred < 1e-6, "with no wind it swings (%.4f rad)" % stirred)
	var most := 0.0
	var spread := 0.0
	for i in 1200:
		var th := Lights.swing_at(sw, float(i) * 0.05)
		most = maxf(most, th.length())
		spread += th.length_squared()
	_ok(most < 0.8 and sqrt(spread / 1200.0) > 0.01, "a breeze swings it %.3f rad at most, %.3f typically"
		% [most, sqrt(spread / 1200.0)])
	var short_t := _period(Lights.swing_of(1.0, 0.6, 77))
	var long_t := _period(Lights.swing_of(4.0, 0.6, 77))
	_ok(long_t / short_t > 1.1 and long_t / short_t < 2.7, "a pendulum four times as long swings %.2fx as slowly (%.2f s, %.2f s) - slower (the wind sets more of its pace now it is well damped)" % [long_t / short_t, short_t, long_t])
	# a push leans it to one side and it settles: it crosses its rest at most twice, not ringing for a minute
	var kick := Lights.swing_of(1.0, 0.0, 5)
	kick["omega"] = Vector2(1.0, 0.0)
	var crosses := 0
	var prev := 0.0
	for i in 1200:
		var x := Lights.swing_at(kick, float(i) * 0.05).x
		if absf(x) > 1e-3:
			if x * prev < 0.0:
				crosses += 1
			prev = x
	_ok(crosses <= 2, "a push rings back and forth %d times (well damped: at most 2)" % crosses)
	# built on its layer, drawn nowhere, cast by every lamp
	var root := Node3D.new()
	get_root().add_child(root)
	var rig := Lights.build(sunny,
		{"middle": Vector3(0.0, 0.0, -0.02), "bounds": _bounds(), "seen": _seen(), "env": Environment.new(), "room": null,
		"in_shot": stage["in_shot"]}, 5)
	root.add_child(rig.root)
	var cast_meshes := 0
	var wrong := 0
	for c: Variant in rig.casters:
		for n in ((c as Dictionary)["pivot"] as Node).find_children("*", "MeshInstance3D", true, false):
			cast_meshes += 1
			var mi := n as MeshInstance3D
			wrong += 0 if mi.layers == Lights.CASTER_LAYER and mi.cast_shadow \
				== GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else 1
	_ok(cast_meshes > 0 and wrong == 0, "%d of %d shadow parts are drawn or off their layer" % [wrong, cast_meshes])
	for lp: Variant in rig.lamps:
		_ok((((lp as Dictionary)["light"] as Light3D).shadow_caster_mask & Lights.CASTER_LAYER) != 0,
			"a lamp does not cast with the shadows out of the shot")
	rig.release()
	root.queue_free()
	await process_frame
	return true


## A swing's typical period (seconds) over two minutes: twice the mean time between its crossings of its
## own slow middle (a 4 s running mean taken out), along the way it swings most.
func _period(sw: Dictionary) -> float:
	var xs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	for i in 2400:
		var th := Lights.swing_at(sw, 20.0 + float(i) * 0.05)
		xs.append(th.x)
		ys.append(th.y)
	var vx := 0.0
	var vy := 0.0
	for i in xs.size():
		vx += xs[i] * xs[i]
		vy += ys[i] * ys[i]
	var v := xs if vx >= vy else ys
	var crossings := 0
	var was := 0.0
	for i in range(40, v.size() - 40):
		var mean := 0.0
		for k in range(i - 40, i + 40):
			mean += v[k]
		var d := v[i] - mean / 80.0
		if was != 0.0 and signf(d) != signf(was):
			crossings += 1
		was = d
	return 2.0 * (float(v.size() - 80) * 0.05) / maxf(float(crossings), 1.0)


func _shade() -> bool:
	# a screen's copies
	var crisp := Lights.sanitize({"sun": {"look": "sun"},
		"through": [{"name": "w", "kind": "window", "soft": 0}]})["through"][0] as Dictionary
	_ok(Lights.grow_of(crisp, 1) == 0.0 and Lights.grow_of(crisp, 2) == 0.0, "a crisp window's copies are grown")
	var soft_l := _light({"through": [{"name": "c", "kind": "leaves", "cover": 0.5, "soft": 0.8}]})
	var crisp_l := _light({"through": [{"name": "c", "kind": "leaves", "cover": 0.5, "soft": 0.0}]})
	var sc := (soft_l["through"] as Array)[0] as Dictionary
	_ok(Lights.grow_of(sc, 1) > 0.0 and is_equal_approx(Lights.grow_of(sc, 2), -Lights.grow_of(sc, 1)) and Lights.grow_of(sc, 0)
		== 0.0,
		"a soft canopy's copies are not grown, shrunk and left: %s"
			% str([Lights.grow_of(sc, 0), Lights.grow_of(sc, 1), Lights.grow_of(sc, 2)]))
	# shares of the sun where a soft edge falls - against all or none under a crisp one
	var s := Lights.sun_dir(soft_l["sun"])
	var gs := _geom(soft_l)
	var gc := _geom(crisp_l)
	var partial := 0
	var crisp_partial := 0
	var pts := _seen()
	for p in pts:
		var v := Lights.sun_share(gs, s, p, 3.0)
		partial += 1 if v > 0.01 and v < 0.99 else 0
		var c := Lights.sun_share(gc, s, p, 3.0)
		crisp_partial += 1 if c > 0.01 and c < 0.99 else 0
	_ok(partial > pts.size() / 20, "%d of %d points in a soft canopy's half light" % [partial, pts.size()])
	_ok(crisp_partial == 0, "%d points in a crisp canopy's half light" % crisp_partial)
	var cov_s := Lights.coverage(gs, s, pts, 3.0)
	var cov_c := Lights.coverage(gc, s, pts, 3.0)
	_ok(absf(cov_s - cov_c) < 0.12, "softening moved the sun reaching the table from %.2f to %.2f" % [cov_c, cov_s])
	# the sky's shadow
	var stage := {"middle": Vector3(0.0, 0.0, -0.02), "bounds": _bounds(), "seen": _seen(), "env": Environment.new(),
		"room": null, "in_shot": Callable()}
	var env: Environment = stage["env"]
	var shaded := Lights.build(_light({"sky": {"color": "#c8ccd0", "strength": 0.7, "shadows": 0.7}}), stage, 5)
	_ok(env.ssao_enabled and env.ssao_intensity > 1.0 and env.ssao_radius > 0.05,
		"the sky's shadow asked for, its fill is not occluded")
	_ok(shaded.sky_top < Lights.SKY_TOP, "a shadowing sky fills no more from everywhere (%.2f from above)" % shaded.sky_top)
	shaded.release()
	_ok(not env.ssao_enabled, "released, the sky's shadow left the stage occluded")
	var plain := Lights.build(_light({"sky": {"color": "#c8ccd0", "strength": 0.7}}), stage, 5)
	_ok(not env.ssao_enabled and plain.sky_top == Lights.SKY_TOP, "a sky asked for no shadow occludes its fill")
	plain.root.free()
	# the wind stirs what sways
	var u: Dictionary = (gc[0] as Dictionary)["u"]
	var calm := u.duplicate()
	var gusty := u.duplicate()
	gusty["gust"] = 1.0
	var differ := 0
	for i in 400:
		var q := Vector2(float(i % 20) * 0.031, float(i / 20) * 0.027)
		differ += 1 if Lights._pattern(calm, q, 7.0) != Lights._pattern(gusty, q, 7.0) else 0
	_ok(differ > 0, "a gust does not stir the leaves")
	var still := u.duplicate()
	still["sway"] = 0.0
	var still_gust := still.duplicate()
	still_gust["gust"] = 1.0
	var moved := 0
	for i in 400:
		var q := Vector2(float(i % 20) * 0.031, float(i / 20) * 0.027)
		moved += 1 if Lights._pattern(still, q, 7.0) != Lights._pattern(still_gust, q, 7.0) else 0
	_ok(moved == 0, "a gust stirs leaves with no sway")
	var windy := Lights.build(_light({"wind": {"from": "left", "strength": 0.5}}), stage, 5)
	_ok(not windy.wind.is_empty() and plain.wind.is_empty(), "a written wind is not the light's, or an unwritten one is")
	var sw := Lights.swing_of(0.6, 0.6, 9, windy.wind)
	var a := Lights.swing_at(sw, 30.0)
	_ok(a.length() > 1e-4 and Lights.swing_at(Lights.swing_of(0.6, 0.6, 9, windy.wind), 30.0) == a,
		"a swing in the table's wind does not swing, or swings two ways")
	windy.root.free()
	return true
