extends SceneTree

## Is a desk lit as the card table is ([DeskLook]'s moods and light, [DeskLight])?
##
## - Every mood a number draws comes up across 400 desks, each what it says: lamplight's lamp on, no sun but the moon;
##   candlelight's lamp off and a candle burning on the desk, no sun; daylight's sun through a window, the lamp off; dusk's sun
##   low, the lamp part on. The same seed is the same light, another seed another.
## - Every candle is set down, and most in their bands: on 60 candlelit desks each candle the mood asks for is placed (a
##   candle with no room in its band goes past it), most beside the pad's left or past the pen's stretch on its right
##   ([constant DeskLook.CANDLE_BAND], [constant DeskLook.CANDLE_RIGHT]). About half are on the right, and every desk of two
##   or more is lit from both; the control, the left's band alone, holds under two thirds of them.
## - A candle burns: a candlelight desk, dressed and lit off the stage, has a flame on every wick and one light a candle,
##   its shadow filtered and never sized ([ShadowFilter]); the key is the candle that lights the page most, and burns
##   brighter than the fills.
## - No page burns out: every candle lights the page, where it falls hardest, no hotter than [constant
##   DeskLight.PAGE_HEAT]; the control, a key at full strength beside the pad, goes past it.
## - The tea lights' prop never stands one in another: every two tins apart and every tin on its saucer's floor; the
##   control, each tin moved halfway to the middle, meets another.
## - A flame faces the camera: looked down on, its quad faces the lens; the control, the table's upright quad, faces it at
##   under a quarter.
## - The stage is every 3D world's: a mounted desk sets [constant WorldStage.STAGE] on its stage (the big shadow atlas and
##   debanding) and gives it back as it leaves; the control, the stage's own atlas, is not the table's.
## - The Environment's ([Surroundings]): moonlight and no light are never drawn by a desk's number, and chosen each is as it says.
##   A mounted desk takes its brightness as its exposure, its share of the lamp, shafts of light and what drifts in the air, its
##   motes spread over the desk as its wide framing sees it; a lamp at 0 is dark; and with no environment it is as it was (the
##   control).
## - EVERY LIGHT IS AN ENTRY ([method Surroundings.placed]): a format's starting entries are placed in a block once, never twice,
##   and one taken away stays away. A desk whose Environment has had its light taken away is dark - not one light shining under
##   its stage, no ambient - and the control, the same desk with its light kept, is lit. Each entry shown changes the desk as its
##   dial moves: the light's brightness its exposure, the lamp's share its lamp (listed among what throws light only where its
##   light has it on), a candle's share its candle.
## - THE DESK'S THINGS ARE ITS SET'S ([SetPart], its generator [DeskLook]): a mounted desk stands each thing its look draws as a
##   rig by its role, and the pad its page is written on (`legal_pad`, [PagePart]'s role), under the set's root, and its candles
##   burn from what that set hands back. Stood off the app's thread, the
##   show is held till the set lands and let go as it does; the control, the set before it, stands meanwhile.
##
##   godot --headless --path . --script tests/world/desk_light_check.gd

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
	_environment()
	await _set_stood()
	if _fails.is_empty():
		print("desk_light_check: ALL OK")
		quit(0)
	else:
		print("desk_light_check: %d FAILURE(S)" % _fails.size())
		for f in _fails:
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
		var l := DeskLook.of(seed)
		var mood := String(l["mood"])
		seen[mood] = int(seen.get(mood, 0)) + 1
		var light: Dictionary = l["light"]
		var sun: Dictionary = light.get("sun", {})
		var share := float((l["lamp"] as Dictionary)["share"])
		var lit := 0
		for t in l["things"]:
			lit += int(bool((DeskLook.THINGS[String((t as Dictionary)["kind"])] as Dictionary).get("lit", false)))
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
	for k in Surroundings.LIGHTS:
		drawn += int(float((Surroundings.LIGHTS[k] as Dictionary)["weight"]) > 0.0)
	_check(seen.size() == drawn and right and not seen.has("moonlight") and not seen.has("darkness"),
		"every mood a number draws comes up across 400 desks (%s), each lit as it says, and never one only chosen%s"
			% [str(seen), "" if right else ": not " + why])
	# the lights only ever chosen, each as it says
	var moon := DeskLook.of(9, {"mood": "moonlight"})
	var msun: Dictionary = (moon["light"] as Dictionary).get("sun", {})
	var dark := DeskLook.of(9, {"mood": "darkness"})
	var burning := 0
	for l in [moon, dark]:
		for t in (l as Dictionary)["things"]:
			burning += int(bool((DeskLook.THINGS[String((t as Dictionary)["kind"])] as Dictionary).get("lit", false)))
	_check(String(msun.get("look", "")) == "moon" and Color.html(String(msun["color"])).s < 0.15
		and not ((moon["light"] as Dictionary)["through"] as Array).is_empty() and float((moon["lamp"] as Dictionary)["share"])
			== 0.0
		and ((dark["light"] as Dictionary).get("sun", {}) as Dictionary).is_empty()
			and float((dark["lamp"] as Dictionary)["share"]) == 0.0 and burning == 0,
		"chosen, moonlight is the moon through a window, nearly white, no lamp; no light has no sun and no lamp; neither burns a candle")
	_check(str(DeskLook.of(9)["light"]) == str(DeskLook.of(9)["light"]) and str(DeskLook.of(9)["light"])
		!= str(DeskLook.of(10)["light"]),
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
		var l := DeskLook.of(seed)
		if String(l["mood"]) != "candlelight":
			continue
		desks += 1
		for t in l["things"]:
			asked += int(bool((DeskLook.THINGS[String((t as Dictionary)["kind"])] as Dictionary).get("lit", false)))
		var dressed := DeskLook.dress(l, seed, LegalPad.DESK_Y)
		var sides := Vector2i.ZERO
		for t in dressed["lit"]:
			placed += 1
			var at := ((t as Dictionary)["node"] as Node3D).position
			banded += int(DeskLook.CANDLE_BAND.has_point(Vector2(at.x, at.z))
				or DeskLook.CANDLE_RIGHT.has_point(Vector2(at.x, at.z)))
			sides += Vector2i(int(at.x < 0.0), int(at.x > 0.0))
			# The control: the band beside the left alone, as candles had stood
			lefts_only += int(DeskLook.CANDLE_BAND.has_point(Vector2(at.x, at.z)))
		rights += sides.y
		if (dressed["lit"] as Array).size() >= 2:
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
		var l := DeskLook.of(seed)
		if String(l["mood"]) != "candlelight":
			continue
		var n := 0
		for t in l["things"]:
			n += int(String((t as Dictionary)["kind"]) in ["taper", "pillar"])
		if n >= 2:
			return seed
	return -1


func _candles() -> void:
	print("-- the candles")
	var seed := _candlelit()
	var look := DeskLook.of(seed)
	var m := Format.make("desk").part_by("desk") as DeskPart
	m._root3 = Node3D.new()
	m._env = Environment.new()
	m._cam = Camera3D.new()
	m._root3.add_child(m._cam)
	var p := deg_to_rad(float(DeskPart.FIELDS["close"]["default"]["pitch"]))
	m._cam.position = Vector3(0.0, sin(p), cos(p)) * float(DeskPart.FIELDS["close"]["default"]["dist"])
	m._cam.basis = Basis.looking_at(-m._cam.position, Vector3.UP)
	var dressed := DeskLook.dress(look, seed, LegalPad.DESK_Y)
	m._root3.add_child(dressed["node"])
	var light := DeskLight.new()
	light.format = m
	light.build(look, dressed["lit"], seed)
	var lit: Array = dressed["lit"]
	var wicks := 0
	for t in lit:
		wicks += ((t as Dictionary)["wicks"] as Array).size()
	var flames := 0
	var filtered := true
	for c in light._candles:
		flames += (c as SetLight.Candle).flames.size()
		var l := (c as SetLight.Candle).light
		filtered = filtered and l.shadow_enabled and l.light_size == 0.0 \
			and is_equal_approx(l.shadow_normal_bias, ShadowFilter.normal_bias(l, Lights.SHADOW_TEXELS))
	_check(seed >= 0 and lit.size() >= 2 and flames == wicks and light.candles() == lit.size() and filtered,
		"desk %d: %d candles, a flame on each of %d wicks and a light each, their shadows filtered, never sized"
			% [seed, lit.size(), wicks])
	# the key: the candle that lights the page most, brighter than the fills
	var e := light.energies()
	var key := -1
	var best := -1.0
	for i in light._candles.size():
		var f := DeskLight.page_field((light._candles[i] as SetLight.Candle).light.position).x
		if f > best:
			best = f
			key = i
	var brightest := true
	for i in e.size():
		brightest = brightest and (i == key or e[i] <= e[key] + 1e-6)
	_check(key >= 0 and brightest and e[key] > DeskLight.FILL_ENERGY * 0.99,
		"the candle that lights the page most is the key (%.2f), the others fills (%s)" % [e[key], str(e)])
	# no page burns out
	var paper := DeskLight.paper_lum(look)
	var hottest := 0.0
	for i in light._candles.size():
		var at := (light._candles[i] as SetLight.Candle).light.position
		hottest = maxf(hottest, e[i] * paper * DeskLight.page_field(at).y)
	var ctl := DeskLight.KEY_ENERGY * paper * DeskLight.page_field(Vector3(-0.13, 0.15, 0.0)).y
	_check(hottest <= DeskLight.PAGE_HEAT + 1e-3 and ctl > DeskLight.PAGE_HEAT,
		"no candle lights the page past %.2f where it falls hardest (at most %.2f; the control, a key at full strength beside the pad, %.2f)"
		% [DeskLight.PAGE_HEAT, hottest, ctl])
	# a flame faces the camera
	light.tick(3.0)
	var cz := m._cam.basis.z
	var facing := INF
	for c in light._candles:
		for f in (c as SetLight.Candle).flames:
			facing = minf(facing, ((f as SetLight.CandleFlame).mesh.transform.basis.z.normalized()).dot(cz))
	var across := (m._cam.basis.x * Vector3(1, 0, 1)).normalized()
	var upright := across.cross(Vector3.UP).dot(cz)
	_check(facing > 0.99 and absf(upright) < 0.25,
		"looked down on, a flame faces the lens (%.3f), where the table's upright quad faces it at %.2f (the control)"
			% [facing, absf(upright)])
	light.release()
	m._root3.free()
	m.format.free()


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


func _stage() -> void:
	print("-- the stage")
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	root.add_child(vp)
	var before := {}
	for key in WorldStage.STAGE:
		before[key] = vp.get(key)
	var m := Format.make("desk").part_by("desk") as DeskPart
	m.format.feed = ShowFeed.new()
	m.format.mount(vp)
	var set_ok := true
	for key in WorldStage.STAGE:
		set_ok = set_ok and vp.get(key) == WorldStage.STAGE[key]
	var differs := false
	for key in WorldStage.STAGE:
		differs = differs or before[key] != WorldStage.STAGE[key]
	vp.remove_child(m.format)
	var back := true
	for key in WorldStage.STAGE:
		back = back and vp.get(key) == before[key]
	_check(set_ok and differs and back,
		"a mounted desk sets the card table's stage (atlas %d, debanding) and gives it back as it leaves (the control: the stage's own, atlas %d, differs)"
		% [int(WorldStage.STAGE["positional_shadow_atlas_size"]), int(before["positional_shadow_atlas_size"])])
	m.format.free()
	vp.queue_free()


func _environment() -> void:
	print("-- the Environment")
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	root.add_child(vp)
	var m := Format.make("desk").part_by("desk") as DeskPart
	m.format.feed = ShowFeed.new()
	m.format.mount(vp)
	var seed := 1
	while String(DeskLook.of(seed)["mood"]) != "lamplight":
		seed += 1
	m.load_lesson("", {"seed": seed})
	var base := m._env.tonemap_exposure
	var lamp := m._lamp.light_energy
	m.set_environment(Surroundings.sanitize({"elements": [{"kind": "light", "preset": "own", "brightness": 2.0},
		{"kind": "shafts", "count": 3, "inner": 0},
		{"kind": "pixies"}, {"kind": "haze"}], "lights": {"lamp": 0.5}}))
	_check(is_equal_approx(m._env.tonemap_exposure, base * 2.0) and is_equal_approx(m._lamp.light_energy, lamp * 0.5)
		and m._rays != null and m._rays.get_child_count() == 3 and m._env.volumetric_fog_enabled and m._air != null,
		"a desk takes the Environment: twice as bright (%.2f of %.2f), its lamp at half (%.2f of %.2f), three shafts in its haze and the air"
		% [m._env.tonemap_exposure, base, m._lamp.light_energy, lamp])
	_check(_spread(m._air) > 0.1, "the desk's motes are spread over the desk as its wide framing sees it, never piled in their region's middle (%.2f m apart at most)" % _spread(m._air))
	m.set_environment(Surroundings.sanitize({"lights": {"lamp": 0.0}}))
	_check(not m._lamp.visible and m._rays == null and m._air == null and not m._env.volumetric_fog_enabled,
		"its lamp at 0 is dark; no shafts or air chosen, none stand")
	m.set_environment(Surroundings.sanitize({}))
	_check(m._lamp.visible and is_equal_approx(m._lamp.light_energy, lamp) and is_equal_approx(m._env.tonemap_exposure, base),
		"the control: with no environment the desk is as it was")
	# every light an entry: placed once; with the light taken away the desk is dark
	var start := [{"kind": "light", "preset": "own"}]
	var first := Surroundings.placed({}, start)
	var taken := Surroundings.placed({"placed": true, "elements": []}, start)
	var kept := Surroundings.placed({"elements": [{"kind": "light", "preset": "candlelight"}]}, start)
	_check((first["elements"] as Array).size() == 1 and bool(first["placed"]) and (taken["elements"] as Array).is_empty()
		and (kept["elements"] as Array).size() == 1 and String(kept["elements"][0]["preset"]) == "candlelight"
		and Surroundings.placed(first, start) == first,
		"a format's starting entries are not placed once, or come back once taken away: %s %s %s" % [first, taken, kept])
	_lit_as(m, {"placed": true, "elements": []}, seed)
	var dark := _shining(vp)
	_check(dark.is_empty() and m._env.ambient_light_energy == 0.0 and DeskLook.unlit(m.look),
		"a desk with its light taken away is not dark: %s shine, ambient %.2f" % [str(dark), m._env.ambient_light_energy])
	_lit_as(m, Surroundings.placed({}, start), seed)
	_check(not _shining(vp).is_empty() and m._env.ambient_light_energy > 0.0,
		"the control: a desk with its light kept is dark too, so the check holds nothing")
	# each entry's dial changes the desk
	_lit_as(m, {"placed": true, "elements": [{"kind": "light", "preset": "lamplight"}]}, seed)
	var lit_lamp := m._lamp.light_energy
	m.set_environment(Surroundings.sanitize({"placed": true, "elements": [{"kind": "light", "preset": "lamplight"}],
		"lights": {"lamp": 0.3}}))
	var dim_lamp := m._lamp.light_energy
	m.set_environment(Surroundings.sanitize({"placed": true, "elements": [{"kind": "light", "preset": "lamplight",
		"brightness": 0.5}]}))
	var dim_light := m._env.tonemap_exposure
	_check(m._lamp.visible and dim_lamp < lit_lamp * 0.5 and dim_light < base * 0.75,
		"an entry's dial does not change the desk: the lamp %.2f then %.2f, the light's exposure %.2f of %.2f" % [lit_lamp,
			dim_lamp, dim_light, base])
	var rows := DeskRows.new()
	rows.own_seed = func() -> int: return seed
	rows.environment = func() -> Variant: return {"placed": true, "elements": [{"kind": "light", "preset": "candlelight"}]}
	var off_listed := rows.lamp_on()
	rows.environment = func() -> Variant: return {"placed": true, "elements": [{"kind": "light", "preset": "lamplight"}]}
	_check(not off_listed and rows.lamp_on(),
		"the lamp is listed among what throws light where its light has it off, or not where on")
	rows.free()
	var lit_seed := _candlelit()
	var candle_env := {"placed": true, "elements": [{"kind": "light", "preset": "candlelight"}]}
	_lit_as(m, candle_env, lit_seed)
	var full := _candle_light(m)
	var kinds_lit: Array = []
	for t in m.look["things"]:
		if bool((DeskLook.THINGS.get(String(t["kind"]), {}) as Dictionary).get("lit", false)):
			kinds_lit.append(String(t["kind"]))
	var shares := {}
	for k in kinds_lit:
		shares[k] = 0.4
	m.set_environment(Surroundings.sanitize(candle_env.merged({"lights": shares})))
	var dim := _candle_light(m)
	_check(not full.is_empty() and dim.size() == full.size() and dim[0] < full[0] * 0.6,
		"a candle's share does not change its candle: %s then %s" % [str(full), str(dim)])
	vp.remove_child(m.format)
	m.format.free()
	vp.queue_free()


## Desk [param m] in Environment block [param env] on desk number [param seed], as a letter sets it: the block taken, the look
## drawn again from its light, its set stood and lit.
static func _lit_as(m: DeskPart, env: Dictionary, seed: int) -> void:
	m.set_environment(Surroundings.sanitize(env))
	m.set_look(DeskLook.picks_of({}, m.environment), seed)
	m.set_stood(m.format.world_set)


## How strongly each of desk [param m]'s candles throws its light at one moment, shares and flicker taken.
static func _candle_light(m: DeskPart) -> PackedFloat32Array:
	m._light.tick(1.0)
	var out := PackedFloat32Array()
	for c in m._light._candles:
		out.append((c as SetLight.Candle).light.light_energy)
	return out


## Every light shining under [param under]: its name, where it is shown and gives any light.
static func _shining(under: Node) -> Array:
	var out: Array = []
	for n in under.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var gone := false
		var up: Node = l
		while up != null and not gone:
			gone = up.is_queued_for_deletion()
			up = up.get_parent()
		if not gone and l.is_visible_in_tree() and l.light_energy > 0.001:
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
	var m := Format.make("desk").part_by("desk") as DeskPart
	var feed := Holding.new()
	m.format.feed = feed
	m.format.mount(vp)
	var sp := m.part(SetPart) as SetPart
	var seed := _candlelit()
	m.load_lesson("", {"seed": seed})
	var lit: Array = (m.format.world_set.get("generated", {}) as Dictionary).get("lit", [])
	var kinds := DeskLook.kinds(m.look).filter(func(k: String) -> bool: return k != "mat") + ["legal_pad"]
	var rigs: Array = m.format.world_rigs.keys()
	rigs.sort()
	kinds.sort()
	var under := m._desk != null and m._desk.get_parent() == m.world_root
	for k in m.format.world_rigs:
		under = under and (m.format.world_rigs[k] as PropRig).node.get_parent() == m._desk
	_check(sp != null and String(sp.setting("generator")) == "desk" and rigs == kinds and under and lit.size() >= 2
		and m._light.candles() == lit.size(),
		"a mounted desk stands its things as its set's rigs by role (%s), under the set's root, and its %d candles burn from them"
			% [", ".join(rigs), lit.size()])
	# stood on a worker: the show held till it lands
	SetPart.away_in_tests = true
	var before := m.format.world_set
	var other := seed + 1
	while DeskLook.kinds(DeskLook.of(other)) == DeskLook.kinds(m.look):
		other += 1
	m.load_lesson("", {"seed": other})
	var held_now := bool(feed.held.get(SetPart.WAIT_FOR, false))
	var same_now := is_same(m.format.world_set, before)
	for i in 600:
		sp.advance(null, 1.0 / 60.0, 1.0)
		if not is_same(m.format.world_set, before):
			break
		await process_frame
	SetPart.away_in_tests = false
	var now: Array = m.format.world_rigs.keys()
	now.sort()
	var want := DeskLook.kinds(m.look).filter(func(k: String) -> bool: return k != "mat") + ["legal_pad"]
	want.sort()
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
		for pop in air.motes:
			for mo in (pop as Dictionary)["each"]:
				homes.append((mo as Dictionary)["home"])
	var most := 0.0
	for a in homes:
		for b in homes:
			most = maxf(most, (a as Vector3).distance_to(b as Vector3))
	return most
