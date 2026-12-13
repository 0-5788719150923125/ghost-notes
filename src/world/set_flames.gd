extends RefCounted
class_name SetFlames

## SetFlames - the flames of everything that burns on a set, whoever brought it there ([method SetPart.burning_of]): a [Flame] on
## each wick, standing in the world as tall as its part says, its thing's light thrown from them, flickering in their own time and
## leaning in the Environment's wind. The one part that burns a set's things, for its [SetPart]: fitted to the work they light
## where the set says what that is ([method fit]: a desk's page), else each eased onto what it stands on ([method ease]); an
## agent's look at a set burns them still ([method still]).
##
## EACH FLAME THROWS ITS OWN LIGHT, at most [constant LIGHTS_MOST] to a thing (more flames share them): the shadows round a candle
## of several wicks are each flame's, moving apart as the flames do.
##
## A THING'S FLAMES GO WITH IT: moved, turned, sized or hidden (a hand carries it, the Props card moves it), they stand on its
## wicks where those are now, upright.
##
## Pure of the show: a host hands it what burns and the node it builds under, and ticks it with the show's time.
##
## Test: tests/world/set_flames_check.gd (every format's set), tests/world/flames_fit_unit.gd (the fit),
## tests/legacy/bespoke/desk_light_check.gd (a desk's).

## The most lights a thing's flames throw: each flame its own up to this many, more flames sharing them in turn.
const LIGHTS_MOST := 3
## A thing's light where nothing fits it ([method ease]): its energy at most, and the most it may light what it stands on (a
## middling ground's lightness times the light on it).
const ENERGY := 0.2
const HEAT := 1.0
const GROUND_LUM := 0.5
## A set's work lit by what burns round it ([method fit]): the energy at most of the flames that light it most, where they lead,
## and of any other; and the most the work may be lit (its lightness, linear, times the light on it; a desk lamp's is about 1).
const KEY := 1.5
const FILL := 0.2
const WORK_HEAT := 1.15


## A thing that burns: its node and where that stood as its flames were last laid, its wicks (its own space) and how tall each
## burns, and what stands on them.
class Thing:
	var node: Node3D
	var holder: Node3D                 # its flames, stubs and lights, hidden with it
	var stood := Transform3D()
	var size := AABB()
	var wicks := PackedVector3Array()
	var sizes := PackedFloat32Array()
	var flames: Array[SetLight.CandleFlame] = []
	var stubs: Array[MeshInstance3D] = []
	var candles: Array[SetLight.Candle] = []
	var middle := Vector3.ZERO         # its flames' middle
	var tall := 1.0                    # how tall they burn, the mean, in candle flames


## What burns, in the order it was handed, and every light of it.
var things: Array[Thing] = []
var candles: Array[SetLight.Candle] = []
## The node everything here stands under, null while nothing is built.
var root: Node3D = null
## How strongly each thing throws its light and how much its light and shadows flicker, by the name the Environment card keeps
## them by ([method Surroundings.share_of], [method Surroundings.flicker_of]).
var shares := {}
var flickers := {}
## The wind on the flames ([method Winds.plan], the Environment's as it is heard; {} still air) and the share of it that reaches
## them ([method blow]).
var wind := {}
var draft := 0.0
var _wind_key := ""                # what [member wind] was planned from
var _heeded := {}              # the Environment last tuned to ([method heed])
var _noise := FastNoiseLite.new()
var _shown := true                 # whether the thing last placed by [method _place_of] is shown


func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0


## Thing [param key] as built ([param b], [method Props.build]'s answer) as [method build] takes it, {} where nothing of it burns.
static func of(key: String, b: Dictionary) -> Dictionary:
	if not (b.get("wicks") is Array) or (b["wicks"] as Array).is_empty() or not (b.get("node") is Node3D):
		return {}
	return {"key": key, "node": b["node"], "wicks": b["wicks"], "flames": b.get("flames", []), "glows": b.get("glows", []),
		"meshes": b.get("meshes", []), "size": b.get("size", AABB())}


## [method of] into [param into], where it burns.
static func add(into: Array, key: String, b: Dictionary) -> void:
	var t := of(key, b)
	if not t.is_empty():
		into.append(t)


## Every thing of [param burning] ([method of]) lit under [param under], the node their set stands in, each flame drawn by [param
## seed] and [param salt]; what was built before is taken down. [param first]: how many burn there already, lit by another.
func build(burning: Array, under: Node3D, seed: int, salt: String, first := 0) -> void:
	release()
	if burning.is_empty():
		return
	root = Node3D.new()
	root.name = "Candles"
	under.add_child(root)
	for i in burning.size():
		_light(burning[i], i, Flame.layer_of(first + i), seed, salt)


func _light(t: Dictionary, i: int, own: int, seed: int, salt: String) -> void:
	var th := Thing.new()
	th.node = t["node"]
	th.holder = Node3D.new()
	root.add_child(th.holder)
	th.size = t.get("size", AABB())
	th.tall = 0.0
	var wicks: Array = t["wicks"]
	var sizes: Array = t.get("flames", [])
	var glows: Array = t.get("glows", [])
	for m: Variant in t["meshes"]:
		if Flame.near_wick(m as MeshInstance3D, wicks):
			(m as MeshInstance3D).layers = own
		elif Flame.under(m as MeshInstance3D, wicks, sizes):
			(m as MeshInstance3D).layers = Flame.UNDER
	var xf := _place_of(th.node)
	var k_size := absf(xf.basis.get_scale().y)
	for k in wicks.size():
		th.wicks.append(wicks[k] as Vector3)
		th.sizes.append(float(sizes[k]) if k < sizes.size() else 1.0)
		th.tall += th.sizes[k] * k_size
		var made := Flame.nodes(xf * th.wicks[k], own, true, th.sizes[k] * k_size)
		for n: Variant in made:
			th.holder.add_child(n)
		th.stubs.append(made[0])
		var f := SetLight.CandleFlame.new()
		f.mesh = made[1]
		f.flicker = Flame.flicker(seed, "%s %d %d" % [salt, i, k])
		f.rate = float(f.flicker["rate"])
		f.seed = float(f.flicker["seed"])
		f.glow = glows[k] if k < glows.size() and glows[k] is ShaderMaterial else null
		th.flames.append(f)
	th.tall /= float(wicks.size())
	var count := clampi(wicks.size(), 1, LIGHTS_MOST)
	for g in count:
		var cd := SetLight.Candle.new()
		cd.light = Flame.light(Vector3.ZERO, own, th.tall)
		cd.kind = String(t.get("key", ""))
		for k in th.flames.size():
			if k % count == g:
				cd.flames.append(th.flames[k])
		th.holder.add_child(cd.light)
		th.candles.append(cd)
		candles.append(cd)
	things.append(th)
	_lay(th, xf)
	th.holder.visible = _shown


## Thing [param th]'s flames and lights laid on its wicks where it stands at [param xf].
func _lay(th: Thing, xf: Transform3D) -> void:
	th.stood = xf
	var k_size := absf(xf.basis.get_scale().y)
	th.middle = Vector3.ZERO
	for k in th.flames.size():
		var f := th.flames[k]
		var at := xf * th.wicks[k]
		f.size = th.sizes[k] * k_size
		f.base = at + Vector3(0.0, Flame.QUAD * 0.5 * f.size + 0.001, 0.0)
		f.mesh.position = f.base
		th.stubs[k].position = at + Flame.STUB
		th.middle += f.base
	th.middle /= float(maxi(th.flames.size(), 1))
	for cd in th.candles:
		var mid := Vector3.ZERO
		for f: SetLight.CandleFlame in cd.flames:
			mid += f.base
		cd.light_base = mid / float(maxi(cd.flames.size(), 1)) + Vector3(0.0, Flame.QUAD * 0.5 * th.tall + 0.001, 0.0)
		cd.light.position = cd.light_base


## Where [param node] stands in the space its flames are laid in, whatever holds it between (a pivot, a hand's holder), and
## whether it is shown there ([member _shown]). Needs no tree.
func _place_of(node: Node3D) -> Transform3D:
	var xf := node.transform
	_shown = node.visible
	var frame := root.get_parent()
	var p := node.get_parent()
	while p is Node3D and p != frame:
		xf = (p as Node3D).transform * xf
		_shown = _shown and (p as Node3D).visible
		p = p.get_parent()
	return xf


## Thing [param i]'s light at [param energy], shared by the lights its flames throw.
func throw(i: int, energy: float) -> void:
	var th := things[i]
	for cd in th.candles:
		cd.energy = energy / float(th.candles.size())


## Every thing's light as bright as its flames ([method Flame.bright_of]) and no brighter than what it stands on can take, the
## lower it burns the dimmer: for a set with no light of its own to fit it.
func ease() -> void:
	for i in things.size():
		var th := things[i]
		var high := maxf(th.middle.y - (th.stood * th.size).position.y, 0.01)
		throw(i, minf(ENERGY * Flame.bright_of(th.tall), HEAT / GROUND_LUM * high * high))


## Every thing's light fitted to the work [param work] it falls on, `{onto, lum, leads}`: a box whose top it lies on (meters, the
## set's space), how pale the palest of it is (linear) and whether the flames lead the light there: the thing that lights it most
## is then its key, every other a fill. A taller flame is a brighter light ([method Flame.bright_of]), and none is more than the
## work can take where its light falls hardest ([constant WORK_HEAT]), so a page never burns out.
func fit(work: Dictionary) -> void:
	var onto: AABB = work["onto"]
	var lum := float(work.get("lum", GROUND_LUM))
	var falls := PackedVector2Array()
	var key := -1
	for i in things.size():
		falls.append(falls_on(light_of(i), onto))
		if falls[i].x > (falls[key].x if key >= 0 else 0.0):
			key = i
	for i in things.size():
		var most := (KEY if bool(work.get("leads", false)) and i == key else FILL) * Flame.bright_of(things[i].tall)
		throw(i, minf(most, WORK_HEAT / maxf(lum * falls[i].y, 1e-4)))


## Where thing [param i]'s light stands: over the middle of its flames.
func light_of(i: int) -> Vector3:
	return things[i].middle + Vector3(0.0, Flame.QUAD * 0.5 * things[i].tall + 0.001, 0.0)


## How a light at [param at] falls on the top of [param onto] at energy 1: its mean and its most. The light on a point is its
## slant over its distance squared ([method SetLight.light_set]).
static func falls_on(at: Vector3, onto: AABB) -> Vector2:
	var sum := 0.0
	var most := 0.0
	for gz in 7:
		for gx in 5:
			var d := at - Vector3(onto.position.x + onto.size.x * float(gx) / 4.0, onto.end.y,
				onto.position.z + onto.size.z * float(gz) / 6.0)
			var f := maxf(d.y, 0.005) / maxf(d.length_squared(), 1e-4)
			sum += f
			most = maxf(most, f)
	return Vector2(sum / 35.0, most)


## What [method Props.build] made of a thing that throws light of its own ([param made], placed) turned where it stands, so its
## front (its make's +z: a lamp's head reaching over) faces the work at [param at]; each light it throws aimed there from where it
## is, as strong as work [param lum] light, filling [param onto], takes where it falls hardest ([constant WORK_HEAT]): lit as
## brightly wherever it stands, never burnt out. Off the tree: placed by the transforms under it.
static func aim(made: Dictionary, at: Vector3, onto: AABB, lum: float) -> void:
	var node: Node3D = made["node"]
	node.rotation.y = atan2(at.x - node.position.x, at.z - node.position.z)
	var bases := {}
	for e: Dictionary in made.get("lights", []):
		bases[e["node"]] = e
	for n in node.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var up := Transform3D.IDENTITY
		var above: Node = l.get_parent()
		while above != null and above != node:
			if above is Node3D:
				up = (above as Node3D).transform * up
			above = above.get_parent()
		var parent := node.transform * up
		var from := parent * l.position
		if (at - from).length() < 1e-3:
			continue
		var want := Basis.looking_at(at - from, Vector3.UP if absf((at - from).normalized().y) < 0.99 else Vector3.FORWARD)
		l.basis = parent.basis.inverse() * want
		l.light_energy = WORK_HEAT / maxf(lum * falls_on(from - at, onto).y, 1e-4)
		if bases.has(l):
			(bases[l] as Dictionary)["energy"] = l.light_energy


## The lights as the Environment block [param env] (made safe) tunes them: each thing's share and flicker, and its wind.
func tune(env: Dictionary) -> void:
	shares = env["lights"]
	flickers = env.get("flicker", {})
	blow(env)


## Tuned as format [param f]'s Environment says now ([method tune]), where that changed: what a set or a game on it asks a frame.
func heed(f: Format) -> void:
	var part := f.part_by("environment") if f != null else null
	var env: EnvironmentRig = part.call(&"rig") if part != null else null
	if env != null and not is_same(env.spec, _heeded):
		_heeded = env.spec
		tune(env.spec)


## The wind of [param env] (the Environment's block, made safe) on the flames from now on: as much of it as its Draft lets in,
## planned again only where what plans it changed ([method Surroundings.wind_words]).
func blow(env: Dictionary) -> void:
	draft = Surroundings.draft_of(env)
	var key := str(Surroundings.wind_words(Surroundings.sound_of(env))) if draft > 0.0 else ""
	if key == _wind_key:
		return
	_wind_key = key
	wind = Surroundings.heard(env)["wind"] if draft > 0.0 else {}


## Every flame at show time [param t], flickering in its own time - leaning downwind, fanned and guttering in the wind that
## reaches it ([method Winds.flame]) - on its thing where that stands now; each light as bright as its flames are together and
## straying with them, so its shadows move ([method Flame.lit], [method Flame.strayed]), as much as its thing's flicker says.
func tick(t: float) -> void:
	if things.is_empty():
		return
	var blows := draft > 0.0 and Winds.blows(wind)
	for th in things:
		if not is_instance_valid(th.node):
			th.holder.visible = false
			continue
		var xf := _place_of(th.node)
		th.holder.visible = _shown
		if not _shown:
			continue
		if xf != th.stood:
			_lay(th, xf)
		for cd in th.candles:
			_tick_candle(cd, t, blows)


func _tick_candle(cd: SetLight.Candle, t: float, blows: bool) -> void:
	var k := float(flickers.get(cd.kind, 1.0))
	var bright := 0.0
	var strays := Vector3.ZERO
	for f: SetLight.CandleFlame in cd.flames:
		var fl := Flame.burn(_noise, f.flicker, t, not blows)
		var fast := _noise.get_noise_2d(t * 9.0 * f.rate, f.seed + 91.0)
		# a body upright on its wick, turned the way it leans (each its own way in still air, downwind in a wind) and bent
		# that way, foot upright and tip leaned
		var way := Vector3(cos(f.seed), 0.0, sin(f.seed))
		var bend := fl.z * 0.0015
		var tall := 1.0
		var fanned := 0.0
		var stray := Flame.strayed(f.flicker, fl, k, f.size)
		if blows:
			var w := f.air
			Winds.flame_in(w, wind, t, f.base, Flame.H * f.size, f.open * draft)
			var flat := Vector3(w.axis.x, 0.0, w.axis.z)
			if flat.length() > 1e-4:
				way = flat.normalized()
				bend = flat.length() * Flame.H * w.tall
			tall = w.tall * w.axis.y
			fanned = w.draft
			fl.x *= w.bright
			stray += w.mid * k
		var mesh := f.mesh
		var wide := (1.0 + 0.06 * fast) * f.size
		var b := Basis(way, Vector3.UP, way.cross(Vector3.UP)) * Basis.from_scale(Vector3(wide, fl.y * tall * f.size, wide))
		var foot := f.base - Vector3(0.0, Flame.QUAD * 0.5 * f.size, 0.0)
		mesh.transform = Transform3D(b, foot + b * Vector3(0.0, Flame.QUAD * 0.5, 0.0))
		Flame.lick(mesh.material_override as ShaderMaterial, _noise, f.rate, f.seed, t, bend, fanned)
		if f.glow != null:
			f.glow.set_shader_parameter("flame", fl.x)
		bright += Flame.lit(fl, k)
		strays += stray
	var n := maxf(float(cd.flames.size()), 1.0)
	cd.light.light_energy = cd.energy * bright / n * float(shares.get(cd.kind, 1.0))
	cd.light.position = cd.light_base + strays / n


## Everything built taken down.
func release() -> void:
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null
	things = []
	candles = []


## What burns on stood set [param stood] ([method SetPart.stand]) lit under its root for a picture of it taken outside a show.
static func still(stood: Dictionary) -> void:
	var flames := SetFlames.new()
	flames.build(stood.get("burning", []), stood["root"], 1, "still")
	flames.ease()
	flames.tick(0.0)
