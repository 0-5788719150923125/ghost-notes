extends RefCounted
class_name FogLayers

## FogLayers - fog lying in layers, seen from far off: a low fog through the streets and out over the land, clouds drifting under
## the eye, showers hanging from them - each pixel's line of sight followed through every layer it crosses (`fog_layers.gdshader`,
## one pass over the whole picture after what is solid), never Godot's volumetric grid, whose cells are wider than a layer a few
## centimeters deep seen from meters away: a layer lies exactly where it lies, round the feet of what stands in it.
##
## A layer lies on a floor - its region's ([method Effects._info]), raised by `lift` - and where its host hands a land (`stage`
## `land`: `{image, rect, low, high}`, its heights in meters over a rectangle, [Landform]) it rides that land as far as `follows`
## says: 1 a sheet over hill and hollow alike, 0 a level the hills rise out of. FOG FALLS INTO A HOLE: where the land is sunk
## under its region's floor a layer that lies on it fills a shallow hollow level and sinks into a deep one, lying on its floor
## about [constant POOL] of its own depths deep ([method sunk]) with a thin haze from there up to the rim ([constant HAZE]), its
## patches closed up ([constant CLOSED]); one hung over the land (its `lift`) stays where it hangs. It thins toward its top as
## `settle` says ([method Effects.fog_layer]), is cut into patches and swirls by its curve ([constant Effects.FOG_SHAPES]), drawn
## into falling streaks by `fall` (rain seen from far off), carried by its own gusting wind ([method Effects.fog_run]) and fades
## past its `reach` (none: as far as the land or its region goes). It is seen in its color under the light the host says falls on
## it (`stage` `layer_light`, white where none), its own glow and the light beneath it (`stage` `glow`: `{image, rect}`, what
## glows below seen from above), strongest near its floor; the world's own fog (`stage` `air_fog`) lies between it and the eye.
## Under a sky that changes over its show both are asked again as it goes (`stage` `lit_by`: a callable giving `[light,
## air_fog]`), and where the sky's light fails going down into a deep (`stage` `state`, [member ShowState.texture]) so does the
## fog's. An eye inside a layer (a camera down a street) sees it clear near by, thickening over a few of the layer's own depths
## (the shader's `CLEAR`): what it hides is said looked straight down through, and looked along it would close a few centimeters
## off. However many layers a line of sight crosses and however far, they hide no more of what is behind them than the most any of
## them may (`most`), so a camera come down near them is never washed white. Its swirls roll as `rolls` says: turned over and
## warped on a slow clock of their own, so a bank churns as it drifts. Under a world's weather ([method follow], [Weather]) every
## layer goes its way, its own wind turned to it and carried on it, and a shower leans downwind as it falls and thickens as one
## passes (the shader's `lean`).
##
## Use: [method sanitize] an effect of kind `layer` ([Effects]); [method build] an air's layers into one node, [method tick] it at
## show time. [method thick] is the shader's thickness, for a test.
##
## Test: tests/world/fog_layers_unit.gd, tests/world/weather_unit.gd; seen over a city by tests/world/city_look_probe.gd.

const SHADER := preload("res://shaders/fog_layers.gdshader")
## The most layers one air draws, and the steps a line of sight takes through each.
const MOST := 4
const STEPS := 20
## Drawn after what is transparent, a miniature's sheet among them ([MiniatureSheet]): the picture a sheet redraws is the one
## taken before anything transparent, which would lose the fog.
const PRIORITY := 60
## How often the light on them is asked again under a sky that changes (s).
const LIT_EVERY := 0.1
## The lattice of random numbers its noise is read from: points to a side (four numbers each, repeating).
const LATTICE := 32
static var _lattice: ImageTexture3D = null
## How far a line of sight that meets nothing is followed (m).
const FAR := 60.0
## How deep fog pools in a hole far deeper than it, in its own depths; and how much hangs in the hole over the pool, a share of
## the layer at its thickest, spread however far it is up to the rim.
const POOL := 2.5
const HAZE := 0.05
## How thick a pool is, a share of the layer at its thickest: deeper and with fewer gaps, it hides up to about twice what the
## layer does, and what stands on the floor still shows.
const THINNED := 0.07
## How much of the gaps between its patches close where it has pooled.
const CLOSED := 0.7
## A layer's fastest own wind (m/s, at `wind` 1).
const WIND := 0.08
## What a layer can be told, each `Vector3(default, least, most)`: how far above its floor it lies (m) and how high it reaches
## (cm), how much it hides looked straight down through, how low it lies, its patches and their size (m), its swirls (cm), how
## irregular, its wind (a share of [constant WIND]), which way (degrees round from left to right) and its gusts, how far its
## swirls are drawn out along the wind and how much they fall as streaks, how far it rides the land, how much the light beneath
## lights it, its own glow, how far from the middle it reaches (m; 0 the land's or its region's), how much its swirls roll, and
## the most it may hide along a line of sight, how far from the eye it begins (m; 0 everywhere), how square its reach is (0 round,
## 1 a square twice its reach across), how far it spills over that edge, pouring down the true way down as it goes (0 it fades
## there; 1 far), and how fast its swirls flow out from its middle every way (patch widths a second; 0 as its wind carries it).
## How far below its floor what spills may still be seen to pour, in heights of it at `spills` 1.
const POURS := 25.0
## How long a world stands still before what lies on it is back (s), how far ahead its moving blows it off, and the steps
## between looks at it.
const STILL_FOR := 6.0
const STIRS_IN := 0.75
const STEP := 0.25
## Turning this fast (radians a second), or going this fast (m a second), blows it all off.
const TURNS_OFF := 0.3
const GOES_OFF := 0.5
const FIELDS := {"lift": Vector3(0.0, 0.0, 10.0), "height": Vector3(8.0, 0.5, 400.0), "density": Vector3(0.6, 0.0, 1.0),
	"settle": Vector3(0.7, 0.0, 1.0), "patches": Vector3(0.3, 0.0, 1.0), "patch": Vector3(1.0, 0.05, 20.0),
	"grain": Vector3(12.0, 1.0, 300.0), "chaos": Vector3(0.25, 0.0, 1.0), "wind": Vector3(0.15, 0.0, 1.0),
	"turn": Vector3(0.0, -180.0, 180.0), "gusts": Vector3(0.3, 0.0, 1.0), "stretch": Vector3(0.3, 0.0, 1.0),
	"fall": Vector3(0.0, 0.0, 1.0), "follows": Vector3(0.5, 0.0, 1.0), "lit": Vector3(0.6, 0.0, 3.0),
	"glow": Vector3(0.1, 0.0, 1.0), "reach": Vector3(0.0, 0.0, 200.0), "rolls": Vector3(0.4, 0.0, 1.0),
	"most": Vector3(0.6, 0.2, 1.0), "from": Vector3(0.0, 0.0, 60.0), "square": Vector3(0.0, 0.0, 1.0),
	"spills": Vector3(0.0, 0.0, 1.0), "outward": Vector3(0.0, 0.0, 2.0)}


## A layer as written ([param d]), made sure of: every number of [constant FIELDS] in its range, its shape one of [constant
## Effects.FOG_SHAPES] and its color a color (else [param color]), at the region [param where].
static func sanitize(d: Dictionary, where: String, color: String) -> Dictionary:
	var fx := {"kind": "layer", "name": Props._text(d.get("name", "layer"), 80), "where": where,
		"color": Props._color(d.get("color", ""), color),
		"shape": String(d["shape"]) if Effects.FOG_SHAPES.has(String(d.get("shape", ""))) else "smooth"}
	for k: String in FIELDS:
		var r: Vector3 = FIELDS[k]
		fx[k] = Props._num(d.get(k), r.x, r.y, r.z)
	return fx


## The node that draws [param layers] (sanitized, at most [constant MOST]) in an air whose host's [param stage] is [method
## Effects.build]'s, under [param root]; each layer's own wind drawn from [param seed]: `{node, mat, runs}`.
static func build(layers: Array, stage: Dictionary, root: Node3D, seed: int) -> Dictionary:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = PRIORITY
	var node := MeshInstance3D.new()
	node.name = "FogLayers"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	node.mesh = quad
	node.material_override = mat
	node.extra_cull_margin = 16384.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(node)
	var land: Dictionary = stage.get("land", {}) if stage.get("land") is Dictionary else {}
	var low := float(land.get("low", 0.0))
	var high := float(land.get("high", 0.0))
	var light: Color = stage.get("layer_light", Color.WHITE) if stage.get("layer_light") is Color else Color.WHITE
	var lit_by: Callable = stage.get("lit_by", Callable())
	if lit_by.is_valid():
		light = Color.WHITE
	var n := mini(layers.size(), MOST)
	var band := PackedVector4Array()
	var cover := PackedVector4Array()
	var way := PackedVector4Array()
	var tint := PackedVector4Array()
	var span := PackedVector4Array()
	var more := PackedVector4Array()
	var past := PackedFloat32Array()
	past.resize(MOST)
	var most := 0.0                 # the most any layer may hide along a line of sight
	var carry := PackedVector4Array()
	var edge := PackedVector4Array()
	edge.resize(MOST)
	var runs: Array = []
	for i in MOST:
		if i >= n:
			for a: PackedVector4Array in [band, cover, way, tint, span, more, carry]:
				a.append(Vector4())
			continue
		var fx: Dictionary = layers[i]
		var info := Effects._info(stage, String(fx["where"]))
		var box: AABB = info["box"]
		var height := float(fx["height"]) * 0.01
		var floor_y := float(info["floor"]) + float(fx["lift"])
		var follows := float(fx["follows"]) if not land.is_empty() else 0.0
		var shape := String(fx["shape"])
		var mid := Vector2(box.get_center().x, box.get_center().z)
		var reach := float(fx["reach"])
		if reach <= 0.0:
			var rect: Rect2 = land.get("rect", Rect2()) if land.get("rect") is Rect2 else Rect2()
			reach = rect.size.length() * 0.5 if rect.size.x > 0.0 else Vector2(box.size.x, box.size.z).length() * 0.5
			if rect.size.x > 0.0:
				mid = rect.get_center()
		var a := deg_to_rad(float(fx["turn"]))
		var dir := Vector2(cos(a), sin(a))
		band.append(Vector4(floor_y, height, thickest(float(fx["density"]), height, float(fx["settle"]), shape),
			float(fx["settle"])))
		cover.append(Vector4(float(fx["patches"]), float(fx["patch"]), float(fx["grain"]) * 0.01,
			float(Effects.FOG_SHAPES.keys().find(shape))))
		way.append(Vector4(dir.x, dir.y, float(fx["stretch"]), float(fx["chaos"])))
		var c := Color.html(String(fx["color"])).srgb_to_linear()
		tint.append(Vector4(c.r * light.r, c.g * light.g, c.b * light.b, float(fx["glow"])))
		# from its floor over the lowest ground (down into it where the land sinks under its region's floor) to its top over the
		# highest ground it rides
		var base := float(info["floor"])
		var lo := floor_y + follows * low
		if not land.is_empty() and low < base:
			lo = minf(lo, low)
		# (what spills pours past its floor, as far as it may still be seen: past its top too, where the world turns over)
		var poured := float(fx["spills"]) * height * POURS
		lo -= poured
		edge[i] = Vector4(float(fx["square"]), float(fx["spills"]), float(fx["outward"]),
			(reach + poured) * 2.0 if float(fx["spills"]) > 0.0 and float(fx["reach"]) > 0.0 else 0.0)
		span.append(Vector4(lo, floor_y + follows * maxf(high, 0.0) + height + poured, mid.x, mid.y))
		more.append(Vector4(float(fx["lit"]), float(fx["fall"]), base, float(fx["rolls"])))
		most = maxf(most, float(fx["most"]))
		past[i] = float(fx["from"])
		carry.append(Vector4(0.0, 0.0, follows, reach))
		var r := RandomNumberGenerator.new()
		r.seed = hash([seed, i, "layer gusts"])
		var waves: Array = []
		for j in Effects.FOG_GUSTS.size():
			var g: Array = Effects.FOG_GUSTS[j]
			waves.append([TAU / float(g[0]), float(g[1]) * (float(fx["chaos"]) if j == Effects.FOG_GUSTS.size() - 1 else 1.0),
				r.randf() * TAU])
		runs.append({"way": Vector3(dir.x, 0.0, dir.y), "speed": float(fx["wind"]) * WIND, "gusts": float(fx["gusts"]),
			"waves": waves})
	mat.set_shader_parameter("lattice", lattice())
	mat.set_shader_parameter("lattice_size", float(LATTICE))
	mat.set_shader_parameter("count", n)
	mat.set_shader_parameter("steps", STEPS)
	mat.set_shader_parameter("pool", POOL)
	mat.set_shader_parameter("haze", HAZE)
	mat.set_shader_parameter("thinned", THINNED)
	mat.set_shader_parameter("closed", CLOSED)
	mat.set_shader_parameter("far_reach", FAR)
	mat.set_shader_parameter("band", band)
	mat.set_shader_parameter("cover", cover)
	mat.set_shader_parameter("way", way)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("more", more)
	mat.set_shader_parameter("past", past)
	mat.set_shader_parameter("hide_most", most if n > 0 else 1.0)
	mat.set_shader_parameter("carry", carry)
	mat.set_shader_parameter("edge", edge)
	if land.get("image") is Image:
		var rect: Rect2 = land["rect"]
		mat.set_shader_parameter("land_map", ImageTexture.create_from_image(land["image"]))
		mat.set_shader_parameter("land_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
		mat.set_shader_parameter("has_land", 1.0)
	var glow: Dictionary = stage.get("glow", {}) if stage.get("glow") is Dictionary else {}
	if glow.get("image") is Image:
		var rect: Rect2 = glow["rect"]
		mat.set_shader_parameter("glow_map", ImageTexture.create_from_image(glow["image"]))
		mat.set_shader_parameter("glow_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
		mat.set_shader_parameter("has_glow", 1.0)
	if stage.get("state") is Texture2D:
		mat.set_shader_parameter("show_state", stage["state"])
	if stage.get("air_fog") is Color:
		var f: Color = stage["air_fog"]
		mat.set_shader_parameter("air_fog", Vector4(f.r, f.g, f.b, f.a))
	return {"node": node, "mat": mat, "runs": runs, "carry": carry, "band": band.duplicate(), "way": way.duplicate(),
		"more": more.duplicate(), "lit_by": lit_by, "lit_at": -1}


## The layers built by [method build] ([param built]) as they are at show time [param t], carried by their own winds and by
## [param run], how far the light's wind has carried the air (m) - and, following a world's weather ([method follow]), by how
## far its one wind has carried the air, each layer's own wind turned its way, the showers leaning in it and thickening as one
## passes.
static func tick(built: Dictionary, t: float, run := Vector3.ZERO) -> void:
	var mat: ShaderMaterial = built["mat"]
	var carry: PackedVector4Array = built["carry"]
	var runs: Array = built["runs"]
	var weather := built.get("weather") as Weather.Plan
	if weather != null:
		_weathered(built, weather, t, run)
	else:
		for i in runs.size():
			var went := Effects.fog_run(runs[i], t) + run
			carry[i] = Vector4(went.x, went.z, carry[i].z, carry[i].w)
	mat.set_shader_parameter("show_time", t)
	_lit(built, t)
	mat.set_shader_parameter("carry", carry)


# The light on them as their stage's `lit_by` has it now, asked as often as the sky is moved on.
static func _lit(built: Dictionary, t: float) -> void:
	var by := built.get("lit_by", Callable()) as Callable
	var at := int(t / LIT_EVERY)
	if not by.is_valid() or int(built["lit_at"]) == at:
		return
	built["lit_at"] = at
	var now: Array = by.call()
	var mat := built["mat"] as ShaderMaterial
	var light: Color = now[0]
	var fog: Color = now[1]
	mat.set_shader_parameter("light_now", Vector3(light.r, light.g, light.b))
	mat.set_shader_parameter("air_fog", Vector4(fog.r, fog.g, fog.b, fog.a))


## The layers built by [method build] ([param built]) lying on a world that stands at [param pose] now (as built: the identity),
## so they go where it goes and turn as it turns.
static func carried(built: Dictionary, pose: Transform3D, still := 1.0) -> void:
	if built.is_empty():
		return
	var mat := built["mat"] as ShaderMaterial
	mat.set_shader_parameter("world_in", Projection(pose.affine_inverse()))
	# (what pours falls the true way down, wherever the world has turned)
	mat.set_shader_parameter("down_in", (pose.basis.inverse() * Vector3.DOWN).normalized())
	mat.set_shader_parameter("still", still)


## How much of what lies on a world [param moved] keeps to it at show time [param t] of [param length] (s): 1 while it stands
## still, gone while it is tossed, turned or carried - blown off as it starts, back only once it has stood a while
## ([const STILL_FOR]). A pure function of the time, so a scrub or an export sees the same.
static func still_at(moved: WorldMoves.Moved, t: float, length: float) -> float:
	var most := 0.0
	var s := -STILL_FOR
	while s <= STIRS_IN:
		var a := moved.at(t + s, length)
		var b := moved.at(t + s - STEP, length)
		var turning := (a.basis.orthonormalized() * b.basis.orthonormalized().inverse()).get_rotation_quaternion().get_angle()
		var going := a.origin.distance_to(b.origin)
		var stirs := maxf(turning / (TURNS_OFF * STEP), going / (GOES_OFF * STEP))
		most = maxf(most, minf(stirs, 1.0) * (1.0 - absf(s) / (STILL_FOR if s < 0.0 else STIRS_IN + STEP)))
		s += STEP
	return 1.0 - smoothstep(0.0, 1.0, most)


## The layers built by [method build] ([param built]) following [param weather] from now on - every layer's swirls drawn out
## along its way - or, null, each its own wind again as built.
static func follow(built: Dictionary, weather: Weather.Plan) -> void:
	if built.is_empty() or built.get("weather") == weather:
		return
	var mat: ShaderMaterial = built["mat"]
	var way: PackedVector4Array = (built["way"] as PackedVector4Array).duplicate()
	if weather == null:
		built.erase("weather")
		var none := PackedVector4Array()
		none.resize(MOST)
		mat.set_shader_parameter("lean", none)
		mat.set_shader_parameter("band", built["band"])
	else:
		built["weather"] = weather
		for i in (built["runs"] as Array).size():
			way[i] = Vector4(weather.way.x, weather.way.y, way[i].z, way[i].w)
	mat.set_shader_parameter("way", way)


## [method tick]'s layers under [param weather] at [param t]: each its own wind's run turned the weather's way, with how far the
## weather has carried the air and [param run] beside it; a layer that falls (a shower) leaning downwind as much as it falls, and
## as thick as the weather says.
static func _weathered(built: Dictionary, weather: Weather.Plan, t: float, run: Vector3) -> void:
	var carry: PackedVector4Array = built["carry"]
	var runs: Array = built["runs"]
	var band: PackedVector4Array = (built["band"] as PackedVector4Array).duplicate()
	var more: PackedVector4Array = built["more"]
	var lean := PackedVector4Array()
	lean.resize(MOST)
	var went := Weather.carried(weather, t)
	var leans := Weather.lean_at(weather, t)
	var wet := Weather.showers_at(weather, t)
	for i in runs.size():
		var r: Dictionary = runs[i]
		var own := Effects.fog_run(r, t).dot(r["way"] as Vector3)
		var at := weather.way * own + went
		carry[i] = Vector4(at.x + run.x, at.y + run.z, carry[i].z, carry[i].w)
		var fall := more[i].y
		if fall > 0.0:
			lean[i] = Vector4(leans.x * fall, leans.y * fall, 0.0, 0.0)
			var b := band[i]
			b.z *= lerpf(1.0, wet, fall)
			band[i] = b
	var mat: ShaderMaterial = built["mat"]
	mat.set_shader_parameter("lean", lean)
	mat.set_shader_parameter("band", band)


## The lattice of random numbers every layer's noise is read from ([constant LATTICE] to a side, four numbers a point), made once
## from a fixed number: the same on every machine.
static func lattice() -> ImageTexture3D:
	if _lattice != null:
		return _lattice
	var r := RandomNumberGenerator.new()
	r.seed = 7919
	var slices: Array[Image] = []
	for z in LATTICE:
		var bytes := PackedByteArray()
		bytes.resize(LATTICE * LATTICE * 4)
		for i in bytes.size():
			bytes[i] = r.randi() % 256
		slices.append(Image.create_from_data(LATTICE, LATTICE, false, Image.FORMAT_RGBA8, bytes))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, LATTICE, LATTICE, LATTICE, false, slices)
	_lattice = tex
	return tex


## A layer's thickness at its thickest (per meter): what makes one of [param density] hide that share of what is under it looked
## straight down through its [param height] (m), as low lying as [param settle] says, its curve [param shape] filling what it
## fills.
static func thickest(density: float, height: float, settle: float, shape: String) -> float:
	var hides := 0.95 * clampf(density, 0.0, 1.0)
	return -log(1.0 - hides) / maxf(height, 0.005) / Effects.fog_profile(settle) \
		/ float((Effects.FOG_SHAPES[shape] as Dictionary)["fill"])


## How far a layer [param height] deep (m), its floor [param lift] over its region's, sinks where the land lies [param hollow]
## under that (m): next to nothing in a shallow hollow, which it fills, and in a deep one all but [constant POOL] of its depths.
## The less of it the higher it hangs, none from its own depth up; what falls as streaks by [param fall] is not lying there.
static func sunk(hollow: float, height: float, lift := 0.0, fall := 0.0) -> float:
	if hollow <= 0.0:
		return 0.0
	var pool := POOL * maxf(height, 0.005)
	return (hollow - pool * (1.0 - exp(-hollow / pool))) * lies(height, lift) * (1.0 - fall)


## How much a layer [param height] deep whose floor is [param lift] over its region's (m) lies on the land: 1 on it, 0 hung over
## it.
static func lies(height: float, lift: float) -> float:
	return 1.0 - smoothstep(0.0, maxf(height, 0.005), lift)


## The shader's thickness of a layer at [param up] of its height (0 its floor, 1 its top; below 0 a hollow under the level it
## lies at), at its thickest [param most], as low lying as [param settle] says, where its patches and swirls leave [param kept]
## (0 to 1) and [param reach_left] of its reach is left (1 well inside it, 0 past it): for a test.
static func thick(most: float, up: float, settle: float, kept := 1.0, reach_left := 1.0) -> float:
	if up > 1.0:
		return 0.0
	var lay := 1.0 if up <= 0.0 else Effects.fog_layer(settle, up)
	return most * lay * clampf(kept, 0.0, 1.0) * clampf(reach_left, 0.0, 1.0)
