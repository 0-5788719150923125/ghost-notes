extends "res://tests/unit_ok_case.gd"

## The `flock` layer (src/scene/flock.gd), and the horizon of `bed` (src/scene/layer.gd):
##   a unit of tests/scene/scene_units_check.gd (`-- --only=flock_unit`)
##
## - Sent off every way at once, they line up again, and stay in their space. Control: told to heed nothing, they do not.
## - The music moves them between the ball and the ribbon, and silence does not.
## - A beat sends one through them, `chase_gap` apart at least, and the alarm outlasts it. Control: not chased, none is alarmed.
## - Their space grows to what the camera sees, and never shrinks.
## - Between two ticks they are drawn between their last two places.
## - What is told in turn is drawn as it is when told at once; what is never told, from its own stream: the scene's dice do not
##   move.
## - A bed with a horizon goes over from the zenith's color to its own and is darker under the line, and throws no dice.
## - A SECOND THING AS DATA: a shoal under water, unchased and finned, is a declaration alone.

const DT := 1.0 / 30.0
const Flock := preload("res://src/scene/flock.gd")

const SHOAL := {"label": "Shoal", "blurb": "A unit's scene.", "framing": "field",
	"steps": [
		{"layer": "bed", "set": {"z": "under", "hue": 0.55, "sat": 0.7, "val": 0.3, "flat": true}},
		{"layer": "kelp", "set": {"fronds": 6}},
		{"layer": "flock",
			"set": {"many": 260, "box": [0.7, 0.3, 0.4], "size": 0.03, "wings": 0.006, "flap": 0.2, "beats": [3.0, 5.0],
				"speed": [0.05, 0.14],
				"sees": 0.08, "ball": [1.6, 0.8], "ribbon": [0.8, 1.6], "lift": 0.0, "ink": [0.12, 0.5], "shades": [0.9, 0.4],
					"haze": 0.2}},
		{"layer": "bubbles", "set": {"count": 20}}]}

const PASS := [{"from": [-1.2, 0.0, 0.0], "way": [1.0, 0.0, 0.0], "fast": [1.0, 1.0], "either": "x"}]

var _scenes: Array[GhostScene] = []


func _init() -> void:
	# Built here and never on a worker, as an export builds: they are one thread's at a time.
	var known := FrameForge._sync_known
	var sync := FrameForge._sync
	FrameForge._sync_known = true
	FrameForge._sync = true
	_keeps()
	_wanders()
	_chases()
	_widens()
	_between()
	_told()
	_air()
	_second()
	FrameForge._sync_known = known
	FrameForge._sync = sync
	for s in _scenes:
		s.free()
	print("flock_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


func _scene() -> GhostScene:
	var scene := GhostScene.new()
	scene.mod = ModBank.new(1)
	scene.view = SceneView.new()
	scene.size = Vector2(960, 540)
	_scenes.append(scene)
	return scene


func _layer(told: Dictionary, sv := 5) -> Flock:
	var all := {"many": 300, "sees": 0.07}
	all.merge(told, true)
	var l := Flock.new(_rng(sv), all)
	l.scene = _scene()
	return l


## Played as an export plays it: each frame built as it is due.
func _play(l: Flock, secs: float, loud := 0.0, beats := false, each := Callable()) -> void:
	for i in int(secs / DT):
		var f := AudioFeatures.new()
		f.movement = loud
		f.bass = loud
		f.high = loud
		f.beat = 1.0 if beats and i % 15 == 0 else 0.0
		l.update(f, DT, Vector2(0.9, 0.5))
		l._flight.run({"now": l._now(f)})
		if each.is_valid():
			each.call()


## How far each goes the way of the one nearest it: 1 just the same way, 0 any way at all.
func _alike_near(l: Flock) -> float:
	var b := l._flight.boids
	var sum := 0.0
	for i in b.n:
		var at := Vector3(b.px[i], b.py[i], b.pz[i])
		var near := INF
		var which := -1
		for j in b.n:
			var d := at.distance_squared_to(Vector3(b.px[j], b.py[j], b.pz[j]))
			if j != i and d < near:
				near = d
				which = j
		sum += Vector3(b.vx[i], b.vy[i], b.vz[i]).normalized().dot(Vector3(b.vx[which], b.vy[which], b.vz[which]).normalized())
	return sum / b.n


func _keeps() -> void:
	var l := _layer({"pull": 0.0})
	var near := _scattered(l)
	var loose := _layer({"pull": 0.0, "ball": [0.0, 0.0], "ribbon": [0.0, 0.0], "apart": 0.0})
	var apart := _scattered(loose)
	_ok(near > 0.7 and near > apart + 0.3,
		"sent off every way, each comes to go the way of the one nearest it (%.2f; control, heeding nothing: %.2f)"
		% [near, apart])
	var b := l._flight.boids
	var out := 0
	for i in b.n:
		if absf(b.px[i]) > b.ext.x * 1.15 or absf(b.py[i]) > b.ext.y * 1.15 or absf(b.pz[i]) > b.ext.z * 1.15:
			out += 1
	_ok(b.t > 10.0 and out == 0, "they stay in their space (%d out of it in %.0f s)" % [out, b.t])


## All sent off every way at once, then how alike they go a little later.
func _scattered(l: Flock) -> float:
	_play(l, 0.1)
	var b := l._flight.boids
	var dice := _rng(3)
	for i in b.n:
		var way := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized() * 0.2
		b.vx[i] = way.x
		b.vy[i] = way.y
		b.vz[i] = way.z
	_play(l, 11.0, 0.3)
	return _alike_near(l)


func _wanders() -> void:
	var still := _layer({})
	_play(still, 0.1)
	var from := still._walked
	_play(still, 4.0)
	_ok(is_equal_approx(still._walked, from), "silence leaves them between the ball and the ribbon where they were")
	var l := _layer({"wander": 2.0, "wander_most": 1.0})
	var ends := [1.0, 0.0]
	_play(l, 6.0, 0.8, false, func() -> void:
		ends[0] = minf(ends[0], l._walked)
		ends[1] = maxf(ends[1], l._walked))
	_ok(ends[0] < 0.05 and ends[1] > 0.95, "music takes them from the one to the other and back (%.2f to %.2f)" % ends)


func _chases() -> void:
	var told := {"chased": true, "chase_gap": 3.0, "chase_speed": 1.2, "chase_reach": 0.3, "passes": PASS}
	var l := _layer(told)
	var seen := [0, 0, 100000, -1, 0.0, 0.0]   # chases, the frame, the fewest frames between, the last, alarm in one, alarm after
	_play(l, 12.0, 0.3, true, func() -> void:
		seen[1] += 1
		var most := 0.0
		for a in l._flight.boids.alarm:
			most = maxf(most, a)
		if l._left > 0.0:
			seen[4] = maxf(seen[4], most)
		elif seen[0] > 0:
			seen[5] = maxf(seen[5], most)
		if l._next > seen[0]:
			if seen[3] >= 0:
				seen[2] = mini(seen[2], seen[1] - seen[3])
			seen[3] = seen[1]
			seen[0] = l._next)
	_ok(seen[0] >= 2 and seen[2] >= 89, "a beat sends one through, and a gap goes by (%d, %d frames apart at least)"
		% [seen[0], seen[2]])
	_ok(seen[4] > 0.5 and seen[5] > 0.1, "they are alarmed by it (%.2f) and still are when it has gone (%.2f)"
		% [seen[4], seen[5]])
	told["chased"] = false
	var calm := _layer(told)
	_play(calm, 6.0, 0.3, true)
	var most := 0.0
	for a in calm._flight.boids.alarm:
		most = maxf(most, a)
	_ok(calm._next == 0 and is_zero_approx(most), "control: not chased, no beat sends one and none is alarmed")


func _widens() -> void:
	var l := _layer({"box": [0.3, 0.2, 0.4]})
	_play(l, 0.2)
	var wide := l._space
	_ok(wide.x > 0.3 and is_equal_approx(wide.z, 0.4), "their space grows to what the camera sees (%.2f from 0.30)" % wide.x)
	l.scene.size = Vector2(540, 540)
	_play(l, 0.2)
	_ok(l._space.x >= wide.x, "...and does not shrink when it sees less")


func _between() -> void:
	var l := _layer({"many": 40, "speed": [0.2, 0.3]})
	_play(l, 1.0)
	var now := l._now(AudioFeatures.new())
	now.between = 0.0
	l._flight.run({"now": now})
	var first := l._flight._x.duplicate()
	now.between = 1.0
	l._flight.run({"now": now})
	var last := l._flight._x.duplicate()
	now.between = 0.5
	l._flight.run({"now": now})
	var strays := 0.0
	var went := 0.0
	for i in first.size():
		went = maxf(went, absf(last[i] - first[i]))
		strays = maxf(strays, absf(l._flight._x[i] - (first[i] + last[i]) * 0.5))
	_ok(went > 0.001 and strays < went * 0.1, "halfway between two ticks they are seen halfway (%.5f off, of %.5f)"
		% [strays, went])


func _told() -> void:
	var all := {"many": 120, "rolls": [0.3, 0.5, 20.0], "ball": [1.0, 0.4], "home": [0.1, 0.0, 0.0], "passes": PASS}
	var dice := _rng(9)
	var once := Flock.new(dice, all)
	var by_turns := _rng(9)
	var turns := Flock.new(by_turns, {})
	for k: String in ["rolls", "ball", "home", "passes", "many"]:
		turns.tell({k: all[k]})
	_ok(dice.state == by_turns.state and once._flight.boids.px == turns._flight.boids.px and once._walked == turns._walked
		and once._passes.size() == Flock.PASSES and once._passes[4].from == turns._passes[4].from,
		"told in turn, they are drawn as when told at once")
	var plain := _rng(9)
	var l := Flock.new(plain, {})
	l.scene = _scene()
	l.update(AudioFeatures.new(), DT, Vector2.ZERO)
	_ok(plain.state == _rng(9).state and l._flight.boids.n == 1200, "told nothing, it does not throw the scene's dice")


func _air() -> void:
	var dice := _rng(9)
	var bed := Layer.Bed.new(dice,
		{"hue": 0.1, "sat": 0.1, "val": 0.9, "horizon": 0.7, "zenith": [0.6, 0.4, 0.5], "land": [0.3, 0.4]})
	_ok(dice.state == _rng(9).state, "a bed with a horizon does not throw the scene's dice")
	var line: Color = bed._air_at(0.0)
	var top: Color = bed._air_at(1.0)
	var under: Color = bed._land_at(0.0)
	var low: Color = bed._land_at(1.0)
	_ok(absf(line.v - 0.9) < 0.01 and absf(top.v - 0.5) < 0.01 and absf(top.h - 0.6) < 0.01,
		"the air goes from its own color at the line to the zenith's")
	_ok(under.v < line.v and absf(low.v - 0.4) < 0.01, "the land is darker than the air it meets (%.2f under %.2f)"
		% [under.v, line.v])
	var pooled := _rng(9)
	Layer.make("bed", pooled, {"hue": 0.1})
	_ok(pooled.state != _rng(9).state, "control: a bed with pools throws them")


func _second() -> void:
	var scene := GhostScene.new()
	_scenes.append(scene)
	scene.declaration = SHOAL
	scene.scene_name = "shoal"
	scene.init_with_seed(3, "drift")
	scene.size = Vector2(960, 540)
	for i in 90:
		scene.update(AudioFeatures.new(), DT)
	_ok((scene._play as ScenePlay).error.is_empty(), "a shoal under water is a declaration alone (%s)"
		% (scene._play as ScenePlay).error)
	for l: Layer.Base in scene.layers:
		if l is Flock:
			var shoal: Flock = l
			var pts: PackedVector2Array = shoal._flight.run({"now": shoal._now(AudioFeatures.new())})[0]["pts"]
			var drawn := 0
			for i in shoal._flight.boids.n:
				drawn += 1 if pts[i * 9] != Vector2.ZERO else 0
			_ok(drawn > 200 and shoal._passes.is_empty(), "...seen, and unchased (%d of %d)" % [drawn, shoal._flight.boids.n])
