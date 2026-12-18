extends SceneTree

## Is a desk lit as the card table is ([DressedTop]'s moods and light, its candles by [SetFlames], its room by
## [EnvironmentRig])?
##
## - Every mood a number draws comes up across 400 desks, each what it says: lamplight's lamp on, no sun but the moon;
##   candlelight's lamp off and a candle burning on the desk, no sun; daylight's sun through a window, the lamp off; dusk's sun
##   low, the lamp part on. The same seed is the same light, another seed another.
## - Every candle is set down, and most in their bands: on 60 candlelit desks each candle the mood asks for is placed (a
##   candle with no room in its band goes past it), most beside the pad's left or past the pen's stretch on its right
##   (`candle_band`, `candle_right`). About half are on the right, and every desk of two
##   or more is lit from both; the control, the left's band alone, holds under two thirds of them.
## - A candle burns: a candlelight desk, dressed and lit off the stage, has a flame on every wick and a light to a flame (at most
##   three a candle), its shadow filtered and never sized ([ShadowFilter]); the key is the candle that lights the page most, and
##   burns brighter than the fills.
## - A candle's light moves with its flame ([method Flame.strayed], [method Flame.lit]): over a minute it strays millimeters from
##   where it stands and flickers, so its shadows move; at a flicker of 0 it is steady and still (the control), at 2 about twice
##   as far. In the Environment's wind the flames lean and their light moves with them - the wind that is heard, gust for gust
##   ([method Surroundings.heard]), a gentle one less than a strong one; with no draft it is only heard (the control).
## - No page burns out: every candle lights the page, where it falls hardest, no hotter than [constant
##   SetFlames.WORK_HEAT]; the control, a key at full strength beside the pad, goes past it.
## - The tea lights' prop never stands one in another: every two tins apart and every tin on its saucer's floor; the
##   control, each tin moved halfway to the middle, meets another.
## - A flame stands in the world: its body is upright on its wick and the same wherever the lens is (moved, nothing of it
##   changes).
## - The stage is every 3D world's: a mounted desk sets [constant WorldStage.STAGE] on its stage (the big shadow atlas and
##   debanding) and gives it back as it leaves; the control, the stage's own atlas, is not the table's.
## - The Environment's ([Surroundings]): moonlight and no light are never drawn by a desk's number, and chosen each is as it says.
##   A mounted desk takes its brightness as its exposure, its share of the lamp, shafts of light and what drifts in the air, its
##   motes spread over the desk as its wide framing sees it; a lamp at 0 is dark; and with no environment it is as it was (the
##   control).
## - EVERY LIGHT IS AN ENTRY ([method Surroundings.placed], [method DressedTop.lights_of]): a format's starting entries are placed
##   in a block once, never twice, and one taken away stays away; a desk's own light is set out once as the entries of the room's
##   light it drew (its sky's fill, a sun or moon, a lamp out of the shot), the room lit by them as it was - by the format's
##   [EnvironmentRig], as in every format, and a block not yet set out by the same rig from the light the desk's look draws (the
##   control: a desk with every light taken away has no room light at all). With every light taken
##   away a desk is dark - not one light shining under its stage, no ambient, no lamp - and the control, the same desk with its
##   lights kept, is lit. Each listed light's dial changes the desk: the room's fill its ambient, the sun its light, the lamp's
##   share the lamp prop's light, a candle's share its candle. The lamp is a desk thing whose light is its own: taken off the
##   desk, its light goes with it; candlelight sets none down.
## - THE DESK'S THINGS ARE ITS SET'S ([SetPart], its generator [DressedTop]): a mounted desk stands each thing its look draws as a
##   rig by its role, and the pad its page is written on (`legal_pad`, [PagePart]'s role), under the set's root, and its candles
##   burn from what that set hands back. Stood off the app's thread, the
##   show is held till the set lands and let go as it does; the control, the set before it, stands meanwhile.
##
##   godot --headless --path . --script tests/world/desk_light_check.gd

## What a desk told nothing is laid out by ([method DressedTop.told_of]).
static var TOLD: Dictionary = DressedTop.told_of("desk", {})
var _fails: Array = []


var _ran := false


## Run on the first frame, the tree up: mounted any sooner, a desk is not in the tree and never leaves it.
func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	_run()
	return false


func _run() -> void:
	_moods()
	_candles()
	_tea_lights()
	_stage()
	await _environment()
	await _set_stood()
	if _fails.is_empty():
		print("desk_light_check: ALL OK")
		quit(0)
	else:
		print("desk_light_check: %d FAILURE(S)" % _fails.size())
		for f: Variant in _fails:
			print("   ", f)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	print(("   ok   " if ok else "   FAIL ") + msg)
	if not ok:
		_fails.append(msg)


func _moods() -> void:
	print("-- the moods")
	var seen := {}
	var right := true
	var why := ""
	for seed in 400:
		var l := DressedTop.of("desk", seed)
		var mood := String(l["mood"])
		seen[mood] = int(seen.get(mood, 0)) + 1
		var light: Dictionary = l["light"]
		var sun: Dictionary = light.get("sun", {})
		var share := float((l["lamp"] as Dictionary)["share"])
		var lit := 0
		for t: Variant in l["things"]:
			lit += int(bool((DressedTop.stock("desk").things[String((t as Dictionary)["kind"])] as Dictionary).get("lit",
				false)))
		var ok := true
		match mood:
			"lamplight":
				ok = share == 1.0 and (sun.is_empty() or String(sun["look"]) == "moon")
			"candlelight":
				ok = share == 0.0 and lit >= 1 and sun.is_empty()
			"daylight":
				ok = share == 0.0 and String(sun.get("look", "")) == "sun" and not (light["through"] as Array).is_empty()
			"dusk":
				ok = share > 0.0 and share < 1.0 and String(sun.get("look", "")) == "sun" and float(sun["height"]) <= 20.0
		if not ok and right:
			why = "seed %d (%s)" % [seed, mood]
		right = right and ok
	var drawn := 0
	for k: Variant in Surroundings.LIGHTS:
		drawn += int(float((Surroundings.LIGHTS[k] as Dictionary)["weight"]) > 0.0)
	_check(seen.size() == drawn and right and not seen.has("moonlight") and not seen.has("darkness"),
		"every mood a number draws comes up across 400 desks (%s), each lit as it says, and never one only chosen%s"
			% [str(seen), "" if right else ": not " + why])
	# the lights only ever chosen, each as it says
	var moon := DressedTop.of("desk", 9, {"mood": "moonlight"})
	var msun: Dictionary = (moon["light"] as Dictionary).get("sun", {})
	var dark := DressedTop.of("desk", 9, {"mood": "darkness"})
	var burning := 0
	for l: Variant in [moon, dark]:
		for t: Variant in (l as Dictionary)["things"]:
			burning += int(bool((DressedTop.stock("desk").things[String((t as Dictionary)["kind"])] as Dictionary).get("lit",
				false)))
	_check(String(msun.get("look", "")) == "moon" and Color.html(String(msun["color"])).s < 0.15
		and not ((moon["light"] as Dictionary)["through"] as Array).is_empty() and float((moon["lamp"] as Dictionary)["share"])
			== 0.0
		and ((dark["light"] as Dictionary).get("sun", {}) as Dictionary).is_empty()
			and float((dark["lamp"] as Dictionary)["share"]) == 0.0 and burning == 0,
		"chosen, moonlight is the moon through a window, nearly white, no lamp; no light has no sun and no lamp; neither burns a candle")
	_check(str(DressedTop.of("desk", 9)["light"]) == str(DressedTop.of("desk", 9)["light"])
		and str(DressedTop.of("desk", 9)["light"])
		!= str(DressedTop.of("desk", 10)["light"]),
		"the same seed is the same light, another seed another")
	# every candle set down, most in the band
	var asked := 0
	var placed := 0
	var banded := 0
	var desks := 0
	var rights := 0
	var pairs := 0
	var both := 0
	var lefts_only := 0
	for seed in 400:
		var l := DressedTop.of("desk", seed)
		if String(l["mood"]) != "candlelight":
			continue
		desks += 1
		for t: Variant in l["things"]:
			asked += int(bool((DressedTop.stock("desk").things[String((t as Dictionary)["kind"])] as Dictionary).get("lit",
				false)))
		var dressed := LaidTop.dress(l, seed, Pad.page("legal").under)
		var sides := Vector2i.ZERO
		for t: Variant in _lit(dressed):
			placed += 1
			var at := ((t as Dictionary)["node"] as Node3D).position
			banded += int((TOLD["candle_band"] as Rect2).has_point(Vector2(at.x, at.z))
				or (TOLD["candle_right"] as Rect2).has_point(Vector2(at.x, at.z)))
			sides += Vector2i(int(at.x < 0.0), int(at.x > 0.0))
			# The control: the band beside the left alone, as candles had stood
			lefts_only += int((TOLD["candle_band"] as Rect2).has_point(Vector2(at.x, at.z)))
		rights += sides.y
		if (_lit(dressed) as Array).size() >= 2:
			pairs += 1
			both += int(sides.x > 0 and sides.y > 0)
		(dressed["node"] as Node).free()
		if desks >= 60:
			break
	_check(asked > 60 and placed == asked and banded > asked * 0.7,
		"every candle 60 candlelit desks ask for is set down (%d of %d), %d in their bands beside the pad - with a band on each side, %d went past them"
		% [placed, asked, banded, placed - banded])
	# both sides: about half on the right, every desk of two or more lit from both
	_check(pairs > 10 and both == pairs and rights > placed / 3 and rights < placed * 2 / 3 and lefts_only < placed * 2 / 3,
		"the candles stand on both sides: %d of %d on the right, and every desk of two or more lit from both (%d of %d) - the control, the left's band alone, held %d"
		% [rights, placed, both, pairs, lefts_only])


## A candlelight desk of two candles or more, the first found.
static func _candlelit() -> int:
	for seed in 1000:
		var l := DressedTop.of("desk", seed)
		if String(l["mood"]) != "candlelight":
			continue
		var n := 0
		for t: Variant in l["things"]:
			n += int(String((t as Dictionary)["kind"]) in ["taper", "pillar"])
		if n >= 2:
			return seed
	return -1


func _candles() -> void:
	print("-- the candles")
	var seed := _candlelit()
	var look := DressedTop.of("desk", seed)
	var world := Node3D.new()
	var cam := Camera3D.new()
	world.add_child(cam)
	var close: Dictionary = WritingFramingPart.FIELDS["close"]["default"]
	var p := deg_to_rad(float(close["pitch"]))
	cam.position = Vector3(0.0, sin(p), cos(p)) * float(close["dist"])
	cam.basis = Basis.looking_at(-cam.position, Vector3.UP)
	var dressed := LaidTop.dress(look, seed, Pad.page("legal").under)
	world.add_child(dressed["node"])
	var light := SetFlames.new()
	light.build(_lit(dressed), world, seed, "set")
	light.fit({"onto": DressedTop.work("desk"), "lum": DressedTop.paper_lum(look), "leads": true})
	var lit: Array = _lit(dressed)
	var wicks := 0
	for t: Variant in lit:
		wicks += ((t as Dictionary)["wicks"] as Array).size()
	var flames := 0
	var filtered := true
	for c: Variant in light.candles:
		flames += (c as SetLight.Candle).flames.size()
		var l := (c as SetLight.Candle).light
		filtered = filtered and l.shadow_enabled and l.light_size == 0.0 \
			and is_equal_approx(l.shadow_normal_bias, ShadowFilter.normal_bias(l, Lights.SHADOW_TEXELS))
	var lights := 0
	for t: Variant in lit:
		lights += clampi(((t as Dictionary)["wicks"] as Array).size(), 1, SetFlames.LIGHTS_MOST)
	_check(seed >= 0 and lit.size() >= 2 and flames == wicks and light.things.size() == lit.size() and filtered
		and light.candles.size() == lights,
		"desk %d: %d candles, a flame on each of %d wicks and a light to a flame (%d, at most %d to a candle), their shadows filtered, never sized"
			% [seed, lit.size(), wicks, light.candles.size(), SetFlames.LIGHTS_MOST])
	# the key: the candle that lights the page most, brighter than the fills
	var e := PackedFloat32Array()
	for th in light.things:
		e.append(th.candles[0].energy * th.candles.size())
	var key := -1
	var best := -1.0
	for i in light.things.size():
		var f := SetFlames.falls_on(light.light_of(i), DressedTop.work("desk")).x
		if f > best:
			best = f
			key = i
	var brightest := true
	for i in e.size():
		brightest = brightest and (i == key or e[i] <= e[key] + 1e-6)
	_check(key >= 0 and brightest and e[key] > SetFlames.FILL * 0.99,
		"the candle that lights the page most is the key (%.2f), the others fills (%s)" % [e[key], str(e)])
	# no page burns out
	var paper := DressedTop.paper_lum(look)
	var hottest := 0.0
	for i in light.things.size():
		var at := light.light_of(i)
		hottest = maxf(hottest, e[i] * paper * SetFlames.falls_on(at, DressedTop.work("desk")).y)
	var ctl := SetFlames.KEY * paper * SetFlames.falls_on(Vector3(-0.13, 0.15, 0.0), DressedTop.work("desk")).y
	_check(hottest <= SetFlames.WORK_HEAT + 1e-3 and ctl > SetFlames.WORK_HEAT,
		"no candle lights the page past %.2f where it falls hardest (at most %.2f; the control, a key at full strength beside the pad, %.2f)"
		% [SetFlames.WORK_HEAT, hottest, ctl])
	# a flame stands in the world, wherever it is looked at from
	var stood := func() -> Array:
		light.tick(3.0)
		var out: Array = []
		for c: Variant in light.candles:
			for f: Variant in (c as SetLight.Candle).flames:
				out.append((f as SetLight.CandleFlame).mesh.transform)
		return out
	var from_here: Array = stood.call()
	var upright := true
	for xf: Variant in from_here:
		upright = upright and (xf as Transform3D).basis.y.normalized().dot(Vector3.UP) > 0.9999
	var was := cam.transform
	cam.transform = Transform3D(Basis(Vector3.UP, 1.9) * Basis(Vector3.RIGHT, -0.4), Vector3(0.6, 0.3, -0.5))
	var from_there: Array = stood.call()
	cam.transform = was
	_check(upright and from_here == from_there and not from_here.is_empty(),
		"a flame stands upright in the world, the same wherever the lens is (%d flames)" % from_here.size())
	_flickers(light)
	light.release()
	world.free()


## A minute of [param light]'s candles, four looks a second: [the farthest a candle's light strays from where it stands (m), the
## widest a candle's brightness swings (a share of its own), the farthest a flame's tip leans (flame heights)].
func _minute(light: SetFlames) -> Array:
	var far := 0.0
	var swing := 0.0
	var lean := 0.0
	var lo := {}
	var hi := {}
	for i in 240:
		light.tick(float(i) * 0.25)
		for c: Variant in light.candles:
			var cd: SetLight.Candle = c
			far = maxf(far, cd.light.position.distance_to(cd.light_base))
			var e := cd.light.light_energy / maxf(cd.energy, 1e-6)
			lo[cd] = minf(float(lo.get(cd, INF)), e)
			hi[cd] = maxf(float(hi.get(cd, -INF)), e)
			for f: Variant in cd.flames:
				var fm := (f as SetLight.CandleFlame).mesh.material_override as ShaderMaterial
				lean = maxf(lean, absf(float(fm.get_shader_parameter("bend"))) / Flame.H)
	for cd: Variant in lo:
		swing = maxf(swing, float(hi[cd]) - float(lo[cd]))
	return [far, swing, lean]


## A candle's light flickers and strays with its flame, as much as its kind's flicker says, and the Environment's wind leans its
## flames and moves its light with them, as much of it as its Draft lets in.
func _flickers(light: SetFlames) -> void:
	var made := _minute(light)
	_check(float(made[0]) > 0.002 and float(made[0]) < 0.03 and float(made[1]) > 0.02,
		"over a minute a candle's light strays with its flame (%.1f mm) and flickers (%.2f of itself)"
			% [float(made[0]) * 1000.0, float(made[1])])
	var all := {}
	for c: Variant in light.candles:
		all[(c as SetLight.Candle).kind] = 0.0
	light.flickers = all
	var steady := _minute(light)
	_check(float(steady[0]) < 1e-6 and float(steady[1]) < 1e-6,
		"control: at a flicker of 0 its light is steady and still (%.2f mm, %.3f)"
			% [float(steady[0]) * 1000.0, float(steady[1])])
	for k: Variant in all:
		all[k] = 2.0
	var wild := _minute(light)
	_check(float(wild[0]) > 1.9 * float(made[0]) and float(wild[1]) > 1.5 * float(made[1]),
		"at a flicker of 2 it strays and flickers about twice as far (%.1f mm, %.2f)" % [float(wild[0]) * 1000.0, float(wild[1])])
	light.flickers = {}
	# the Environment's wind: heard, and as much of it as gets in on the flames
	var wind := {"kind": "wind", "seed": 5, "strength": 0.8, "gusts": 0.8, "draft": 1.0}
	var env := Surroundings.sanitize({"elements": [wind]})
	light.blow(env)
	var heard: Dictionary = Surroundings.heard(env)["wind"]
	_check(Winds.blows(light.wind) and is_equal_approx(light.draft, 1.0) and light.wind["starts"]
		== heard["starts"]
		and (heard["starts"] as PackedFloat32Array).size() > 3, "the wind on the flames is the wind that is heard, gust for gust")
	var blown := _minute(light)
	_check(float(blown[2]) > 0.5 and float(blown[0]) > 1.5 * float(made[0]) and float(made[2]) < 0.1,
		"in a strong wind a flame's tip leans (%.2f of its height; %.2f in still air) and its light moves with it (%.1f mm)"
			% [float(blown[2]), float(made[2]), float(blown[0]) * 1000.0])
	wind["strength"] = 0.2
	wind["gusts"] = 0.2
	wind["draft"] = 0.4
	light.blow(Surroundings.sanitize({"elements": [wind]}))
	var gentle := _minute(light)
	_check(float(gentle[2]) > 0.02 and float(gentle[2]) < 0.6 * float(blown[2]),
		"a gentle wind leans it less (%.2f of its height)" % float(gentle[2]))
	wind["draft"] = 0.0
	light.blow(Surroundings.sanitize({"elements": [wind]}))
	_check(not Winds.blows(light.wind) and str(_minute(light)) == str(made),
		"control: a wind with no draft is only heard - the flames burn as in still air")
	light.blow(Surroundings.sanitize({}))


## The tea lights' prop: no two stand in each other, every tin on its saucer's floor.
func _tea_lights() -> void:
	print("-- tea lights")
	var pairs := 0
	var apart := 0
	var ctl_in := 0
	var in_dish := true
	var o := PropMakes.own_of("tealights")
	var parts: Array = (o["thing"] as Dictionary)["parts"]
	var tins: Array = parts.filter(func(p: Dictionary) -> bool: return p["material"] == "tin")
	var dish := float((parts[0]["profile"] as Array)[4][0])
	for a in tins.size():
		var tin := float((tins[a]["profile"] as Array)[1][0])
		var pa := Vector2(float(tins[a]["at"][0]), float(tins[a]["at"][2]))
		in_dish = in_dish and pa.length() + tin <= dish + 1e-4
		for b in range(a + 1, tins.size()):
			var pb := Vector2(float(tins[b]["at"][0]), float(tins[b]["at"][2]))
			pairs += 1
			apart += int(pa.distance_to(pb) >= 2.0 * tin)
			# The control: each tin moved halfway to the saucer's middle
			ctl_in += int((pa * 0.5).distance_to(pb * 0.5) < 2.0 * tin)
	_check(pairs > 0 and apart == pairs and in_dish and ctl_in > 0,
		"no two tea lights stand in each other (%d pairs, every one apart, every tin on its saucer's floor) - the control, each tin moved halfway to the middle, met in %d"
		% [pairs, ctl_in])
	# Their saucer stands in their flames' light: only what reaches up to a wick is a candle's own (left out of its light), the
	# saucer lower. The control, beside a wick across the table alone, takes the saucer too.
	var safe := Props.sanitize({"things": [o["thing"]], "materials": o["materials"]}, ["#888888"])
	var made := Props.build((safe["things"] as Array)[0], safe["materials"], 7)
	var meshes: Array = made["meshes"]
	var lowest: MeshInstance3D = null
	for m: Variant in meshes:
		var mi := m as MeshInstance3D
		if lowest == null or _top_of(mi) < _top_of(lowest):
			lowest = mi
	var own := meshes.filter(func(m: MeshInstance3D) -> bool: return Flame.near_wick(m, made["wicks"]))
	var flat := meshes.filter(func(m: MeshInstance3D) -> bool: return _beside_wick(m, made["wicks"]))
	_check(not own.is_empty() and not own.has(lowest) and flat.has(lowest),
		"the tea lights' saucer is left out of their flames' light (%d of %d parts their own), or the control (%d) leaves it in"
			% [own.size(), meshes.size(), flat.size()])
	(made["node"] as Node).free()


## The top of mesh [param mi] in its thing's space.
func _top_of(mi: MeshInstance3D) -> float:
	var parent := mi.get_parent() as Node3D
	var b := mi.get_aabb()
	return (parent.transform * b.get_center()).y + b.size.y * absf(parent.scale.y) * 0.5


## Whether mesh [param mi] stands beside a wick across the table alone, whatever its height: the control.
func _beside_wick(mi: MeshInstance3D, wicks: Array) -> bool:
	var parent := mi.get_parent() as Node3D
	var b := mi.get_aabb()
	var c := parent.transform * b.get_center()
	var half := b.size * parent.scale.abs() * 0.5
	for w: Variant in wicks:
		var p := w as Vector3
		if Vector2(maxf(absf(c.x - p.x) - half.x, 0.0), maxf(absf(c.z - p.z) - half.z, 0.0)).length() < 0.018:
			return true
	return false


func _stage() -> void:
	print("-- the stage")
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	root.add_child(vp)
	var before := {}
	for key: Variant in WorldStage.STAGE:
		before[key] = vp.get(key)
	var m := Desk.new()
	m.format.feed = ShowFeed.new()
	m.format.mount(vp)
	var set_ok := true
	for key: Variant in WorldStage.STAGE:
		set_ok = set_ok and vp.get(key) == WorldStage.STAGE[key]
	var differs := false
	for key: Variant in WorldStage.STAGE:
		differs = differs or before[key] != WorldStage.STAGE[key]
	vp.remove_child(m.format)
	var back := true
	for key: Variant in WorldStage.STAGE:
		back = back and vp.get(key) == before[key]
	_check(set_ok and differs and back,
		"a mounted desk sets the card table's stage (atlas %d, debanding) and gives it back as it leaves (the control: the stage's own, atlas %d, differs)"
		% [int(WorldStage.STAGE["positional_shadow_atlas_size"]), int(before["positional_shadow_atlas_size"])])
	m.format.free()
	vp.queue_free()


func _environment() -> void:
	print("-- the Environment")
	# (off the tree, so its set stands at once rather than on a worker)
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	var m := Desk.new()
	m.format.feed = ShowFeed.new()
	m.format.mount(vp)
	var seed := 1
	while String(DressedTop.of("desk", seed)["mood"]) != "lamplight":
		seed += 1
	m.dress({}, {}, seed)
	await _landed(m)
	var base := m.format.world_env.tonemap_exposure
	var lamp := _lamp_light(m)
	m.light({"elements": [{"kind": "light", "preset": "own", "brightness": 2.0},
		{"kind": "shafts", "count": 3, "inner": 0},
		{"kind": "pixies"}, {"kind": "haze"}], "lights": {"lamp": 0.5}})
	_check(is_equal_approx(m.format.world_env.tonemap_exposure, base * 2.0) and lamp > 0.0
		and is_equal_approx(_lamp_light(m), lamp * 0.5)
		and m.rays() != null and m.rays().get_child_count() == 3 and m.format.world_env.volumetric_fog_enabled and m.air()
			!= null,
		"a desk takes the Environment: twice as bright (%.2f of %.2f), its lamp prop's light at half (%.2f of %.2f), three shafts in its haze and the air"
		% [m.format.world_env.tonemap_exposure, base, _lamp_light(m), lamp])
	_check(_spread(m.air()) > 0.1, "the desk's motes are spread over the desk as its wide framing sees it, never piled in their region's middle (%.2f m apart at most)" % _spread(m.air()))
	m.light({"lights": {"lamp": 0.0}})
	_check(_lamp_light(m) == 0.0 and m.rays() == null and m.air() == null
		and not m.format.world_env.volumetric_fog_enabled, "its lamp at 0 is dark; no shafts or air chosen, none stand")
	m.light({})
	_check(is_equal_approx(_lamp_light(m), lamp) and is_equal_approx(m.format.world_env.tonemap_exposure, base),
		"the control: with no environment the desk is as it was")
	# every light an entry, placed once
	var start := [{"kind": "light", "preset": "own"}]
	var first := Surroundings.placed({}, start)
	var taken := Surroundings.placed({"placed": true, "elements": []}, start)
	var kept := Surroundings.placed({"elements": [{"kind": "light", "preset": "candlelight"}]}, start)
	_check((first["elements"] as Array).size() == 1 and bool(first["placed"]) and (taken["elements"] as Array).is_empty()
		and (kept["elements"] as Array).size() == 1 and String(kept["elements"][0]["preset"]) == "candlelight"
		and Surroundings.placed(first, start) == first,
		"a format's starting entries are not placed once, or come back once taken away: %s %s %s" % [first, taken, kept])
	# the desk's own light set out as entries, once, the room lit by them as it was
	var day := 1
	while String(DressedTop.of("desk", day)["mood"]) != "daylight":
		day += 1
	var night := DressedTop.lights_of("desk", first, seed)
	var sunny := DressedTop.lights_of("desk", first, day)
	var night_room := DressedTop.of("desk", seed,
		DressedTop.picks_of("desk", {}, night, seed))["light"] as Dictionary
	var drawn := DressedTop.of("desk", seed)["light"] as Dictionary
	_check(_kinds(night).has("sky") and String(night["elements"][0]["preset"]) == "lamplight" and _kinds(sunny).has("sun")
		and DressedTop.lights_of("desk", night, seed) == night and night_room["sky"] == drawn["sky"] and night_room["sun"]
			== drawn["sun"]
		and night_room["through"] == drawn["through"],
		"a desk's own light is not set out once as the entries of the room's light it drew: %s, %s; %s against %s"
			% [_kinds(night), _kinds(sunny), night_room, drawn])
	# with every light taken away the desk is dark, and the control lit
	await _lit_as(m, {"placed": true, "elements": []}, seed)
	var dark := _shining(vp)
	_check(dark.is_empty() and m.format.world_env.ambient_light_energy == 0.0 and DressedTop.unlit(m.look()) and _lamp_light(m)
		< 0.0,
		"a desk with every light taken away is not dark: %s shine, ambient %.2f"
			% [str(dark), m.format.world_env.ambient_light_energy])
	var dark_room := m.rig().lights_room()
	await _lit_as(m, sunny, day)
	_check(not _shining(vp).is_empty() and m.format.world_env.ambient_light_energy > 0.0,
		"the control: a desk with its lights kept is dark too, so the check holds nothing")
	# the room lit by the format's rig, from its entries or, a block not yet set out, from the light the desk's look draws
	var listed := m.rig().lights_room()
	await _lit_as(m, first, seed)
	_check(listed and m.rig().lights_room() and not dark_room,
		"the format's rig lights the desk's room from its entries (%s) and from its look's own light (%s), and not with every light taken away (%s)"
			% [listed, m.rig().lights_room(), not dark_room])
	# each listed light's dial changes the desk: the room's fill, the sun, the lamp prop, a candle
	var sky_at := _turned(sunny, "sky", "strength", 0.05)
	await _lit_as(m, sunny, day)
	var sky_full := m.format.world_env.ambient_light_energy
	await _lit_as(m, sky_at, day)
	var sky_low := m.format.world_env.ambient_light_energy
	await _lit_as(m, sunny, day)
	m.rig().tick(1.0)
	var sun_full := _energy(vp, "Sun*")
	await _lit_as(m, _turned(sunny, "sun", "strength", 0.1), day)
	m.rig().tick(1.0)
	var sun_low := _energy(vp, "Sun*")
	await _lit_as(m, night, seed)
	var lamp_full := _lamp_light(m)
	m.light(night.merged({"lights": {"lamp": 0.3}}))
	var lamp_low := _lamp_light(m)
	_check(sky_low < sky_full * 0.5 and sun_low < sun_full * 0.6 and lamp_full > 0.0 and lamp_low < lamp_full * 0.5,
		"a listed light's dial does not change the desk: the fill %.3f then %.3f, the sun %.2f then %.2f, the lamp %.2f then %.2f"
			% [sky_full, sky_low, sun_full, sun_low, lamp_full, lamp_low])
	# the lamp's light goes with the lamp prop; candlelight sets none down
	await _lit_as(m, night, seed)
	var with_lamp := _lamp_light(m)
	var things := DressedTop.kinds(m.look()).filter(func(k: String) -> bool: return k != "lamp" and k != "mat")
	m.dress({"things": things}, m.environment, seed)
	await _landed(m)
	var candle_seed := _candlelit()
	_check(with_lamp > 0.0 and _lamp_light(m) < 0.0 and "lamp" in DressedTop.kinds(DressedTop.of("desk", seed))
		and not "lamp" in DressedTop.kinds(DressedTop.of("desk", candle_seed)),
		"the lamp's light does not go with its prop (%.2f with it, %.2f without), or candlelight sets a lamp down" % [with_lamp,
			_lamp_light(m)])
	var candle_env := DressedTop.lights_of("desk", first, candle_seed)
	await _lit_as(m, candle_env, candle_seed)
	var full := _candle_light(m)
	var shares := {}
	for t: Variant in m.look()["things"]:
		if bool((DressedTop.stock("desk").things.get(String(t["kind"]), {}) as Dictionary).get("lit", false)):
			shares[String(t["kind"])] = 0.4
	m.light(candle_env.merged({"lights": shares}))
	var dim := _candle_light(m)
	_check(not full.is_empty() and dim.size() == full.size() and dim[0] < full[0] * 0.6,
		"a candle's share does not change its candle: %s then %s" % [str(full), str(dim)])
	vp.remove_child(m.format)
	m.format.free()
	vp.free()


## The kinds of entry block [param block] holds.
static func _kinds(block: Dictionary) -> Array:
	return (block.get("elements", []) as Array).map(func(e: Dictionary) -> String: return String(e["kind"]))


## Block [param block] with its entry of [param kind] given [param field] at [param value].
static func _turned(block: Dictionary, kind: String, field: String, value: Variant) -> Dictionary:
	var out := block.duplicate(true)
	for e: Variant in out["elements"]:
		if String((e as Dictionary)["kind"]) == kind:
			(e as Dictionary)[field] = value
	return out


## How much light desk [param m]'s lamp prop throws now (its lights' energies together), -1 where no lamp stands.
static func _lamp_light(m: Desk) -> float:
	var rig: PropRig = m.format.world_rigs.get("lamp")
	if rig == null or not is_instance_valid(rig.node):
		return -1.0
	var sum := 0.0
	for n in rig.node.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		sum += l.light_energy if l.visible else 0.0
	return sum


## Whether [param n] is shown under [param under]: it and each node above it up to there visible, none of them on its way out.
static func _shown(n: Node, under: Node) -> bool:
	var at: Node = n
	while at != null and at != under:
		if at.is_queued_for_deletion() or (at is Node3D and not (at as Node3D).visible):
			return false
		at = at.get_parent()
	return true


## How much light the shown lights named [param named] under [param under] throw together.
static func _energy(under: Node, named: String) -> float:
	var sum := 0.0
	for n in under.find_children(named, "Light3D", true, false):
		var l := n as Light3D
		if _shown(l, under):
			sum += l.light_energy
	return sum


## Desk [param m] in Environment block [param env] on desk number [param seed], as a letter sets it: the block taken, the look
## drawn again from its light, its set stood and lit.
func _lit_as(m: Desk, env: Dictionary, seed: int) -> void:
	m.dress({}, env, seed)
	await _landed(m)


## Desk [param m]'s set landed where it was being stood (a desk in the tree stands it on a worker, as the app's does), and so lit.
func _landed(m: Desk) -> void:
	var sp := m.format.part(SetPart) as SetPart
	for i in 600:
		sp.advance(null, 1.0 / 60.0, 1.0)
		if sp._task == -1:
			break
		await process_frame


## How strongly each of desk [param m]'s candles throws its light at one moment, shares and flicker taken.
static func _candle_light(m: Desk) -> PackedFloat32Array:
	var flames := (m.format.part(SetPart) as SetPart)._flames
	flames.heed(m.format)
	flames.tick(1.0)
	var out := PackedFloat32Array()
	for c: Variant in flames.candles:
		out.append((c as SetLight.Candle).light.light_energy)
	return out


## Every light shining under [param under]: its name, where it is shown and gives any light.
static func _shining(under: Node) -> Array:
	var out: Array = []
	for n in under.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if _shown(l, under) and l.light_energy > 0.001:
			out.append("%s %s %.2f" % [l.get_class(), l.name, l.light_energy])
	return out


## A feed that says who holds the show ([method ShowFeed.wait_for]).
class Holding extends ShowFeed:
	var held := {}

	func wait_for(who: String, on: bool) -> void:
		held[who] = on


func _set_stood() -> void:
	print("-- the desk's set")
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	root.add_child(vp)
	var m := Desk.new()
	var feed := Holding.new()
	m.format.feed = feed
	m.format.mount(vp)
	var sp := m.format.part(SetPart) as SetPart
	var seed := _candlelit()
	m.dress({}, {}, seed)
	var lit: Array = m.format.world_set.get("burning", [])
	var kinds := DressedTop.kinds(m.look()).filter(func(k: String) -> bool: return k != "mat") + ["legal_pad"]
	var rigs: Array = m.format.world_rigs.keys()
	rigs.sort()
	kinds.sort()
	var under := m.stood() != null and m.stood().get_parent() == m.format.world_root
	for k: Variant in m.format.world_rigs:
		under = under and (m.format.world_rigs[k] as PropRig).node.get_parent() == m.stood()
	_check(sp != null and String(sp.setting("generator")) == "laid_top" and rigs == kinds and under and lit.size() >= 2
		and sp._flames.things.size() == lit.size(),
		"a mounted desk stands its things as its set's rigs by role (%s), under the set's root, and its %d candles burn from them"
			% [", ".join(rigs), lit.size()])
	# stood on a worker: the show held till it lands
	SetPart.away_in_tests = true
	var before := m.format.world_set
	var other := seed + 1
	while DressedTop.kinds(DressedTop.of("desk", other)) == DressedTop.kinds(m.look()):
		other += 1
	m.dress({}, {}, other)
	var held_now := bool(feed.held.get(SetPart.WAIT_FOR, false))
	var same_now := is_same(m.format.world_set, before)
	# the session ends as it is being stood, its waits forgotten, and another begins: it is stood on, and held for again
	sp.release()
	feed.held.clear()
	var kept_on := sp._task >= 0
	for i in 600:
		sp.advance(null, 1.0 / 60.0, 1.0)
		if i == 0 and sp._task >= 0:
			kept_on = kept_on and bool(feed.held.get(SetPart.WAIT_FOR, false))
		if not is_same(m.format.world_set, before):
			break
		await process_frame
	SetPart.away_in_tests = false
	var now: Array = m.format.world_rigs.keys()
	now.sort()
	var want := DressedTop.kinds(m.look()).filter(func(k: String) -> bool: return k != "mat") + ["legal_pad"]
	want.sort()
	_check(kept_on, "a session ended while its set is being stood leaves it being stood, and the next is held for it")
	_check(held_now and same_now and not bool(feed.held.get(SetPart.WAIT_FOR, true)) and not is_same(m.format.world_set, before)
		and now
		== want,
		"stood on a worker, the show is held till the set lands (%s) and let go as it does - the control, the set before, stood meanwhile (%s)"
		% [", ".join(now), same_now])
	vp.remove_child(m.format)
	m.format.free()
	vp.queue_free()


## How far apart the motes of [param air] are at most (m): 0 where every one is at one spot.
static func _spread(air: Variant) -> float:
	var homes: Array = []
	if air != null:
		for pop: Variant in air.motes:
			for mo: Variant in (pop as Dictionary)["each"]:
				homes.append((mo as Dictionary)["home"])
	var most := 0.0
	for a: Variant in homes:
		for b: Variant in homes:
			most = maxf(most, (a as Vector3).distance_to(b as Vector3))
	return most


## The episode's desk as its definition makes it, dressed by hand: its format, and what is asked of its top ([TopPart]), its
## Environment's rig and the set it stands.
class Desk:
	extends RefCounted
	var format := Format.make("desk")
	var environment := Surroundings.sanitize({})
	var _rows := {}
	var _number := 1

	func dress(rows: Dictionary, env: Dictionary, number: int) -> void:
		_rows = rows
		_number = number
		environment = Surroundings.sanitize(env)
		(format.part_by("top") as TopPart)._dress(rows, environment, number)

	func light(env: Dictionary) -> void:
		dress(_rows, env, _number)

	func look() -> Dictionary:
		return PageState.of(format).look

	func rig() -> EnvironmentRig:
		return (format.part_by("environment") as EnvironmentPart).rig()

	func rays() -> Node3D:
		return rig().rays.root if rig() != null and rig().rays != null else null

	func air() -> Effects.Air:
		return rig().air if rig() != null else null

	func stood() -> Node3D:
		return format.world_set["root"] if is_instance_valid(format.world_set.get("root")) else null


## What burns of a desk [param dressed] ([method SetFlames.of]).
static func _lit(dressed: Dictionary) -> Array:
	var out: Array = []
	for t: Dictionary in dressed["things"]:
		SetFlames.add(out, String(t["key"]), t["made"])
	return out
