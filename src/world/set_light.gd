extends RefCounted
class_name SetLight

## SetLight - a set's light: its flames and how each flickers, leans in a draft and licks, the glow and the heat shimmer over
## them, the rig the set's `light` builds ([Lights]: the sun, its screens, the sky, lamps out of shot) and which of them is the
## key, the room's own lamp and out-of-shot candles where it writes none, the contact shadows under what stands, and the light on
## a face held up to the lens. Beside [Flame] (a flame's own drawing and flicker) and [SetFlames] (what burns on any other set).
##
## It reads only what its owner hands it (the members under "what the owner hands", set before [method build]; the ground's
## lightness again whenever it is repainted, [method hand_ground]) and holds its own state (the rig, the glows, the flames
## counted, the key, the heat it has worked out). A function of show time: [method tick] and [method tick_props] are asked for a
## moment, never stepped.
##
## Test: tests/world/table_light_check.gd, tests/world/table_place_check.gd,
## tests/world/held_light_unit.gd.

## The render layer of a thing with no flame: off the ground's, so the shade a thing presses into the ground falls on the ground
## alone.
const THINGS := 1 << 1
## How hot a flame's pool may burn: its light times the hottest spot of ground round it - the ground's linear luminance there
## over the flame's falloff (its height over the distance squared). Measured on the key's light on a felt of luminance 0.18,
## which reads as a candle; on pale pine (0.64) the same light floods half the frame through the bloom.
const HEAT := 2.0
## The key flame's light; the least a flame must be allowed to be the key, and every other flame's.
const KEY_ENERGY := 1.5
const KEY_MIN := 1.0
const FILL_ENERGY := 0.35
## The heat is looked for this far round a flame, meters, on the ground's lightness grid; and the flame height a candle's place is
## judged at.
const HEAT_R := 0.25
const HEAT_H := 0.13
## A set with a light of its own ([Lights]) whose sun and lamps light the ground less than this, and which no flame can lead, has
## its owner's lamp hung over it after all.
const LAMP_FALLBACK := 0.12
## THE LIGHT ON A FACE HELD UP ([method held_fill]): a held face is brought up to this share of the light on one lying at the
## middle, never past it; the whole of it nearer the lens than the first distance (meters), none past the second, so it comes and
## goes as the face comes up and goes down.
const FILL_SHARE := 0.75
const FILL_NEAR := Vector2(0.27, 0.33)

# --- what the owner hands -------------------------------------------------------------------------------------------------

## Where the flames, their lights and their shades stand, and the world the rig is built into (where the lights a face is lit by
## are found).
var props: Node3D = null
var root3: Node3D = null
## The lens: its node (its field of view, and the way across the picture a flame leans by), where it stands for the set and the
## frame's width over its height.
var cam: Camera3D = null
var camera := Transform3D()
var aspect := 16.0 / 9.0
## The set's number (each flame's flicker, the glows and the rig drawn with it), the middle of the set ([method Lights.build]'s
## `middle`), and where a face lying is lit ([method held_fill]).
var seed_value := 0
var middle := Vector3.ZERO
var lying_at := Vector3.ZERO
## The environment (its ambient where the set writes no light), the room's picture, and the noise every flame burns by.
var env: Environment = null
var room: Material = null
var noise: FastNoiseLite = null
## The owner's own lamp and fill where the set writes no light (either may be none), the lamp's energy, and the ambient then
## (`{color, energy}`).
var lamp: Light3D = null
var fill: Light3D = null
var lamp_base := 1.0
var room_ambient := {}
## What the set is aboard ([Rides]) - its flames lean to the push.
var ride := {}
## Each flame's light, as it is lit (`{light, base, light_base, energy, flames}`): an array the owner holds too.
var lights: Array = []:
	set(v):
		lights = v
		_candles = null
## The ground's lightness where flames may stand (linear, row by row over [member lum_rect] at [member lum_grid]; empty: one
## [member lum_flat] all over), the ground the camera sees, sampled, and the lightness of what else lies in the light (a card's
## stock).
var lum := PackedFloat32Array()
var lum_rect := Rect2()
var lum_grid := Vector2i.ONE
var lum_flat := 0.0
var seen := PackedVector3Array()
var paper_lum := 0.0

## The wind the light plans ([method build]): the owner's air blows by it too.
var wind := {}
## Whether the note's Environment lights the room itself ([method EnvironmentRig.lights_room]): the set's own rig stands down,
## hidden and unticked, while it does.
var given_room := false

## How strongly each thing throws its light and how much its light and shadows flicker, by its name ([method
## Surroundings.share_of], [method Surroundings.flicker_of]): the Environment card's.
var shares := {}
var flickers := {}

var _flame_n := 0                     # flames lit so far, each with its own flicker
var _glows: Array = []              # [{light, base, energy, flicker}] - candles in the room, out of shot
var _key_flame := -1                  # the key: the flame that leads the light, or -1 for the lamp
var _heat_cells := {}                 # grid cell -> its heat at HEAT_H, for this ground
var _contact_tex: Texture2D = null
# the set's own light, built (Lights.Rig), or null: the lamp and the room's candles
var _rig: Lights.Rig = null
var _seen := PackedVector3Array()   # the ground the camera sees, as the rig was built for it
# what lights the ground, as [method light_on] reads it ([method _lights_on_cards]), gathered once a build
var _card_lights: Variant = null
# [Candle] of [member lights] as a frame flickers them, or null: made on the next tick
var _candles: Variant = null
var _glow_lights: Array = []        # [Candle] of [member _glows], each one flame-less light


## A lit thing's light and its flames ([member lights]), or a glow out of shot ([member _glows]), as a frame flickers them
## ([method tick_props]): typed, made from those once they change.
class Candle:
	var light: OmniLight3D = null
	var energy := 0.0
	var light_base := Vector3.ZERO
	var flicker: Dictionary = {}    # a glow's own ([method Flame.flicker])
	var flames: Array = []          # [CandleFlame]
	# its thing's name, its share of the light and its flicker ([member shares], [member flickers])
	var kind := ""


## A flame of a [Candle] as a frame flickers it, and the wind on it kept to be filled again ([method Winds.flame_in]).
class CandleFlame:
	var mesh: MeshInstance3D = null
	var base := Vector3.ZERO
	var flicker: Dictionary = {}
	var rate := 0.0
	var seed := 0.0
	var glow: ShaderMaterial = null
	var open := 1.0
	var size := 1.0            # how tall it burns, in candle flames
	var air := Winds.FlameAir.new()


## A new set: no flame lit yet.
func clear_flames() -> void:
	_flame_n = 0
	lights.clear()
	_candles = null


## The ground's lightness again ([member lum], [member lum_flat]), as it is laid or repainted: the heat worked out of it before is
## forgotten.
func hand_ground(ground: PackedFloat32Array, flat: float) -> void:
	lum = ground
	lum_flat = flat
	_heat_cells = {}


# --- the flames and the light they cast --------------------------------------------------------

## A flame at [param at], the top of a wick: a wick under it (on its candle's layer, [param own]) and the flame,
## flickering in its own time. Its light is its thing's ([method light_flames]); its own wax glows with it, through
## [param glow] (its material's `flame`). The flame, as `{mesh, base, flicker, glow}`.
func add_flame(at: Vector3, own: int, glow: Variant = null, size := 1.0) -> Dictionary:
	var made := Flame.nodes(at, own, false, size)
	for n: Variant in made:
		props.add_child(n)
	var flame: MeshInstance3D = made[1]
	_flame_n += 1
	return {"mesh": flame, "base": flame.position, "flicker": _flicker_of(_flame_n - 1), "glow": glow, "open": 1.0, "size": size}


## The lights [param indices] (of [member lights]) and their flames moved by [param by] (the set's space), with the thing they
## burn on, and the set lit again for where they burn now. False where none is moved.
func move_lights(indices: Array, by: Transform3D) -> bool:
	var moved := false
	for li: Variant in indices:
		if int(li) >= lights.size():
			continue
		var l: Dictionary = lights[int(li)]
		l["base"] = by * (l["base"] as Vector3)
		l["light_base"] = by * (l["light_base"] as Vector3)
		for f: Dictionary in l["flames"]:
			f["base"] = by * (f["base"] as Vector3)
		moved = true
	if moved:
		_candles = null
	return moved


## What stood by [param stood] since it was last asked ([method LayoutPlacer.take_placed]), lit and shaded in the order it stood:
## its wicks lit (the meshes by the flame on the candle's own layer, so the wax and holder under it never shadow it), a soft shade
## where it meets the ground and its slab - none for a group of [param unshaded], whose shades are another's - each then handed to
## [param dressed] (`(thing, built, node, shades)`). Its record is told its `lights`.
func dress(stood: LayoutPlacer, unshaded: PackedStringArray, dressed: Callable) -> void:
	for d: Dictionary in stood.take_placed():
		var b: Dictionary = d["b"]
		var node: Node3D = d["node"]
		var foot: PackedVector2Array = d["foot"]
		var wicks: Array = b["wicks"]
		var first := lights.size()
		# The wax and holder immediately under a flame cannot shadow themselves (they print a hard disc at the base). Accessories
		# some way from it (a dish beside the candle) still catch and cast its light.
		var own := (Flame.LAYER << first) if not wicks.is_empty() else THINGS
		for m: Variant in b["meshes"]:
			var mesh := m as MeshInstance3D
			mesh.layers = own if wicks.is_empty() or Flame.near_wick(mesh, wicks) \
				else (Flame.UNDER if Flame.under(mesh, wicks, b.get("flames", [])) else THINGS)
		if not wicks.is_empty():
			light_flames(_burning(b, node, own), own, String((d["t"] as Dictionary).get("name", "")))
		var shades: Array = []
		if foot.size() >= 3 and not unshaded.has(String(d["group"])):
			# (the soft shade is the ground's alone, its decal on the ground's layer: nothing resting on a thing presses into it)
			if not bool(d["rests"]):
				shades.append(contact_shadow(foot))
			var slab := foot_shadow(foot, own, float(d["base"]), (b["size"] as AABB).size.y
				* absf((d["basis"] as Basis).get_scale().y))
			if slab != null:
				shades.append(slab)
		dressed.call(d["t"], b, node, shades)
		(stood.on_table[int(d["stood"])] as Dictionary)["lights"] = range(first, lights.size())


## The flames of thing [param b] ([method Props.build]) where it stands, [param node], one on each of its wicks.
func _burning(b: Dictionary, node: Node3D, own: int) -> Array:
	var out: Array = []
	var glows: Array = b.get("glows", [])
	var sizes: Array = b.get("flames", [])
	var wicks: Array = b["wicks"]
	for i in wicks.size():
		var wick: Vector3 = node.transform * (wicks[i] as Vector3)
		var f := add_flame(wick, own, glows[i] if i < glows.size() else null,
			(float(sizes[i]) if i < sizes.size() else 1.0) * absf(node.scale.y))
		f["open"] = Props.open_to_air(wick, node, b["meshes"])
		out.append(f)
	return out


## A lit thing's one light, for every flame on it: a candelabra's tapers or a pillar's three wicks light the room as
## one light from among them, so a candle costs one shadow however many flames it has ([method Flame.light]: never on its
## own thing, render layer [param own]). Its brightness follows its flames'; each still flickers in its own time. [param kind]:
## the thing's name, what its share and flicker are kept by.
func light_flames(flames: Array, own: int, kind := "") -> void:
	var at := Vector3.ZERO
	var tall := 0.0
	for f: Variant in flames:
		at += (f as Dictionary)["base"]
		tall += float((f as Dictionary).get("size", 1.0))
	at /= float(flames.size())
	tall /= float(flames.size())
	var light := Flame.light(at, own, tall)
	light.light_energy = 0.35 * Flame.bright_of(tall)
	props.add_child(light)
	lights.append({"light": light, "base": at, "light_base": light.position, "energy": 0.28 * Flame.bright_of(tall),
		"flames": flames, "kind": kind})
	_candles = null


## A shadow-only slab under [param foot]: the tabletop's shadow biases are larger than the gap under a bowl's sloping
## wall, so a ring of the lamp leaks in beside its base. The slab stands a few millimeters over the cloth, draws nothing
## and shades what the thing already covers, never taller than the thing ([param tall]: a pad's sheets lie under its top, not
## inside the slab). It is on [param layer], so a candle's own flames still leave it out; it stands [param base] over the
## cloth, where the thing rests on another.
func foot_shadow(foot: PackedVector2Array, layer: int, base := 0.0, tall := 0.006) -> MeshInstance3D:
	var tris := Geometry2D.triangulate_polygon(foot)
	if tris.is_empty():
		return null
	var H := clampf(tall, 0.001, 0.006)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tris.size() - 2, 3):
		var a := foot[tris[i]]
		var b := foot[tris[i + 1]]
		var c := foot[tris[i + 2]]
		# top and bottom, each both ways round: no winding to get wrong in the shadow pass
		for y: Variant in [H, 0.0]:
			for q: Variant in [a, b, c, a, c, b]:
				st.add_vertex(Vector3(q.x, y, q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.layers = layer
	mi.position.y = base
	props.add_child(mi)
	return mi


## A soft shade on the cloth under [param foot] (a thing's outline where it meets it): what
## anything standing presses into the cloth.
func contact_shadow(foot: PackedVector2Array) -> Decal:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in foot:
		lo = lo.min(q)
		hi = hi.max(q)
	var size := (hi - lo).max(Vector2(0.01, 0.01))
	var contact := Decal.new()
	contact.texture_albedo = _contact_texture()
	contact.modulate = Color(0, 0, 0, 1)
	contact.albedo_mix = 0.6
	contact.size = Vector3(size.x * 1.7, 0.03, size.y * 1.7)
	contact.position = Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5)
	contact.cull_mask = 1
	props.add_child(contact)
	return contact


## Light from outside the shot: two or three more candles in the room, behind the camera and off to the sides, never
## seen, only felt: a warm, shifting fill on the cloth and on a card held up to the lens. Without shadows (faint fills,
## at six shadow passes each), each flickering in its own time. Their own dice, so the rest of the table lands where it
## did.
func _build_glows() -> void:
	_glows = []
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_value, "tarot-glows"])
	var n := r.randi_range(2, 3)
	var tries := 0
	while _glows.size() < n and tries < 60:
		tries += 1
		var at := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.12, 0.5), camera.origin.z
			+ r.randf_range(0.2, 0.7))
		if not _glows.is_empty() and r.randf() < 0.5:
			at = Vector3(r.randf_range(0.85, 1.4) * (1.0 if r.randf() < 0.5 else -1.0), r.randf_range(0.08, 0.45),
				r.randf_range(-0.45, 0.35))
		if _in_shot(at):
			continue
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, r.randf_range(0.6, 0.74), r.randf_range(0.3, 0.44))
		light.omni_range = 3.0
		light.shadow_enabled = false
		light.position = at
		props.add_child(light)
		_glows.append({"light": light, "base": at, "energy": r.randf_range(0.12, 0.3),
			"flicker": _flicker_of("glow%d" % _glows.size())})
	_candles = null


## Whether [param at] is inside the camera's picture (with a margin) - a light there would light
## the table from a place where nothing is burning.
func _in_shot(at: Vector3) -> bool:
	return Cameras.in_shot(camera, cam.fov, at)


## The light: the set's own ([param light], [Lights]) - a sky, a sun and what it falls through, clouds, birds, lamps out of the
## shot - in place of the owner's lamp and the room's out-of-shot candles; a set that wrote none has those. [param bounds]: the
## set and everything standing on it (a wall stands past them, a canopy over them).
func build(light: Dictionary, bounds: AABB) -> void:
	_card_lights = null
	if _rig != null:
		_rig.release()
		_rig = null
	# One wind for the light and the air: what stirs the leaves overhead blows the petals off the cloth
	wind = Winds.plan(light.get("wind", {}) if light.get("wind") is Dictionary else {},
		hash([seed_value, "wind"]))
	if lamp != null:
		lamp.visible = light.is_empty()
	if fill != null:
		fill.visible = light.is_empty()
	if light.is_empty():
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = room_ambient.get("color", Color(0.5, 0.46, 0.44))
		env.ambient_light_energy = float(room_ambient.get("energy", 0.18))
		_build_glows()
		return
	_glows = []
	_candles = null
	_seen = seen
	_rig = Lights.build(light, {"camera": camera, "fov": cam.fov, "aspect": aspect, "middle": middle, "bounds": bounds,
		"seen": _seen, "env": env, "room": room, "in_shot": _in_shot, "wind": wind}, hash([seed_value, "light"]))
	root3.add_child(_rig.root)


## How pale the palest thing the light falls on is (linear luminance): the ground where it is lightest that the camera
## sees (its 97th percentile - one pale thread is not the cloth) and what else lies under the same light ([member paper_lum]).
func _hot_lum() -> float:
	var lums := PackedFloat32Array()
	if not lum.is_empty():
		var cell := lum_rect.size / Vector2(lum_grid)
		for p in _seen:
			var gx := clampi(floori((p.x - lum_rect.position.x) / cell.x), 0, lum_grid.x - 1)
			var gy := clampi(floori((p.z - lum_rect.position.y) / cell.y), 0, lum_grid.y - 1)
			lums.append(lum[gy * lum_grid.x + gx])
	var hot := 0.0
	if lums.is_empty():
		hot = lum_flat
	else:
		lums.sort()
		hot = lums[clampi(int(lums.size() * 0.97), 0, lums.size() - 1)]
	return maxf(hot, paper_lum * 0.85)


## The light at show time [param t]: the set's own rig, unless the Environment lights the room ([member given_room]).
func tick(t: float) -> void:
	if _rig != null:
		_rig.root.visible = not given_room
		if not given_room:
			_rig.tick(t)


## What leads the light, in words: a candle (by its thing's name), the sun or a lamp of the table's own
## light, or the lamp.
func lead_name(by_light: Dictionary = {}) -> String:
	if _key_flame >= 0:
		return String(by_light.get(_key_flame, "a candle"))
	if _rig != null:
		if _rig.leads():
			return _rig.key_name()
		if not lamp.visible:
			var name: String = _rig.key_name()
			return ("%s, faintly - nothing in the light leads it" % name) if not name.is_empty() \
				else "nothing but the sky - the table is dim"
	return "the lamp"


## Every light throws its own shadow: every candle and the lamp, so a thing has a shadow for each light near it, each
## turned away from its own. The key leads: the candle nearest the set's origin (x, z), bright enough to reach what lies
## there, so a long shadow toward the viewer reads and the others are fainter. The other candles are fills and the lamp is
## dimmed to one; with no candle at all, the lamp is the key ([member _key_flame] -1). No ground is lit hotter than it can
## take ([constant HEAT]): a candle by pale cloth is dimmer, and so are candles standing together, whose pools add up on
## the cloth between them (two tapers side by side, each at its own limit, burn a pale cloth white through the bloom). A
## candle the ground cannot let burn at [constant KEY_MIN] is never the key - with none that can, the lamp is. Asked once
## every flame is lit, and again when the ground is repainted.
func light_set() -> void:
	# its things' flames are lit by now: the lights on the cards are gathered again
	_card_lights = null
	# A light of the table's own ([Lights]) is fitted to how pale the table is; where its sun or a lamp leads, every
	# candle burns as a fill
	var leads := false
	if _rig != null:
		_rig.fit(_hot_lum())
		leads = _rig.leads()
	var fields: Array = []
	var key := -1
	var best := INF
	for i in lights.size():
		var base: Vector3 = (lights[i] as Dictionary)["base"]
		var lb: Vector3 = (lights[i] as Dictionary)["light_base"]
		var field := _heat_field(Vector3(base.x, 0.0, base.z), lb.y)
		fields.append(field)
		var d := (base * Vector3(1, 0, 1)).length()
		if not leads and HEAT / maxf(_field_max(field), 0.05) >= KEY_MIN and d < best:
			best = d
			key = i
	# A light is as bright as its flames: a pillar's three wicks give three flames' light, a candelabra's five tapers
	# five - capped like any other by the cloth they light
	var flames := PackedFloat32Array()
	for i in lights.size():
		flames.append(float(((lights[i] as Dictionary)["flames"] as Array).size()))
	var energy := PackedFloat32Array()
	for i in lights.size():
		energy.append(minf((KEY_ENERGY if i == key else FILL_ENERGY) * flames[i], HEAT
			/ maxf(_field_max(fields[i]), 0.05)))
	# the cloth's hottest spot under all of them at once, brought down to what it can take by
	# dimming every flame that reaches it - a few times, as the hottest spot moves
	for pass_ in 6:
		var total := {}
		for i in lights.size():
			for c: Variant in fields[i]:
				total[c] = float(total.get(c, 0.0)) + energy[i] * float((fields[i] as Dictionary)[c])
		var hot := -1
		var most := HEAT
		for c: Variant in total:
			if float(total[c]) > most:
				most = float(total[c])
				hot = int(c)
		if hot < 0:
			break
		for i in lights.size():
			if (fields[i] as Dictionary).has(hot):
				energy[i] *= HEAT / most * 0.999
	if key >= 0 and energy[key] < KEY_MIN:
		key = -1
	_key_flame = key
	for i in lights.size():
		var f: Dictionary = lights[i]
		f["energy"] = energy[i] if i == key else minf(energy[i], FILL_ENERGY * flames[i])
	_candles = null
	if lamp == null:
		return
	if _rig == null:
		# the candle has to carry much of the light at the cards, or its shadow is lost under the lamp's
		lamp.light_energy = lamp_base * (1.0 if key < 0 else 0.4)
	else:
		# A set with a light of its own has no lamp - unless nothing in that light reaches the ground and no candle
		# can lead: then the lamp hangs over it, so a reading is never in the dark
		lamp.visible = not leads and key < 0 and _rig.lead_level() < LAMP_FALLBACK
		lamp.light_energy = lamp_base * 0.7


## The cloth's hottest spot under a flame [param hf] above [param at] (see [method _heat_field]).
func _heat(at: Vector3, hf: float) -> float:
	return _field_max(_heat_field(at, hf))


static func _field_max(field: Dictionary) -> float:
	var m := 0.0
	for c: Variant in field:
		m = maxf(m, float(field[c]))
	return m


## How hot a flame [param hf] above [param at] lights the ground, cell by cell within [constant HEAT_R] ([member lum_grid] over
## [member lum_rect], keyed by cell): each cell's lightness over the flame's falloff - height over distance squared, which is
## the slant of the light times an omni light's 1/d at Godot's default attenuation. Ground with no lightness handed is
## [member lum_flat] all over.
func _heat_field(at: Vector3, hf: float) -> Dictionary:
	var out := {}
	var cell := lum_rect.size / Vector2(lum_grid)
	var g := Vector2((at.x - lum_rect.position.x) / cell.x, (at.z - lum_rect.position.y) / cell.y)
	var reach := Vector2i(ceili(HEAT_R / cell.x), ceili(HEAT_R / cell.y))
	var flat := 0.0
	if lum.is_empty():
		flat = lum_flat
	for gy in range(maxi(0, floori(g.y) - reach.y), mini(lum_grid.y, floori(g.y) + reach.y + 1)):
		for gx in range(maxi(0, floori(g.x) - reach.x), mini(lum_grid.x, floori(g.x) + reach.x + 1)):
			var r2 := Vector2((gx + 0.5 - g.x) * cell.x, (gy + 0.5 - g.y) * cell.y).length_squared()
			if r2 <= HEAT_R * HEAT_R:
				var here := flat if lum.is_empty() else lum[gy * lum_grid.x + gx]
				out[gy * lum_grid.x + gx] = here * hf / (r2 + hf * hf)
	return out


## [method _heat] at a grid cell's middle for a flame of [constant HEAT_H], kept for the build -
## a candle's place is judged at hundreds of spots.
func heat_cell(at: Vector3) -> float:
	var cell := lum_rect.size / Vector2(lum_grid)
	var gx := clampi(floori((at.x - lum_rect.position.x) / cell.x), 0, lum_grid.x - 1)
	var gy := clampi(floori((at.z - lum_rect.position.y) / cell.y), 0, lum_grid.y - 1)
	var k := gy * lum_grid.x + gx
	if not _heat_cells.has(k):
		_heat_cells[k] = _heat(Vector3(lum_rect.position.x + (gx + 0.5) * cell.x, 0.0, lum_rect.position.y
			+ (gy + 0.5) * cell.y), HEAT_H)
	return float(_heat_cells[k])


## How a flame flickers - its own way, so no two keep time: a tempo, how steadily it burns, and how often a draft finds
## it.
func _flicker_of(salt: Variant) -> Dictionary:
	return Flame.flicker(seed_value, salt)


## A flame at show time [param t]: (brightness about 1, height about 1, lean). Mostly a steady burn - a slow sway and a
## fine shiver at the flame's own tempo - and now and then a draft: for a second or two it gutters, dims and leans. A
## draft is drawn per slot of the flame's own length from a hash, so this is a pure function of time. The room's drafts
## are still air's ([param drafts]): in the light's wind the wind is the draft ([method tick_props]).
func _flame_at(fk: Dictionary, t: float, drafts := true) -> Vector3:
	return Flame.burn(noise, fk, t, drafts)


## A soft round shade, dark at its middle, made once: what a candle's base presses into the cloth.
func _contact_texture() -> Texture2D:
	if _contact_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_contact_tex = gt
	return _contact_tex


## The candles at show time [param t]: each flame flickering in its own time and, in the light's wind ([method
## Winds.flame], as much of it as reaches the flame - [method Props.open_to_air]), leaning downwind, flickering in its
## eddies and guttering in a gust; its thing's light leans and dims with its flames, so the shadows round it move with
## them.
func tick_props(t: float) -> void:
	var blows := Winds.blows(wind)
	# Aboard something that moves ([Rides]): every flame leans toward the push and stays upright in the world as the
	# deck rolls, and jumps at a jolt
	var riding := Rides.moves(ride)
	var rode := Rides.flame(ride, t) if riding else Vector2.ZERO
	var jolt := Rides.jolting(ride, t) if riding else 0.0
	if _candles == null:
		_candles_made()
	for cd: Candle in _candles:
		# Each flame in its own time, and their light as bright as they are together
		var bright := 0.0
		var leans := Vector3.ZERO
		var strays := Vector3.ZERO
		var k := float(flickers.get(cd.kind, 1.0))
		for f: CandleFlame in cd.flames:
			var fl := _flame_at(f.flicker, t, not blows)
			var fast := noise.get_noise_2d(t * 9.0 * f.rate, f.seed + 91.0)
			var lean := Vector3(fl.z * 0.0015 * f.size, 0, 0)
			var axis := Vector3.UP
			var tall := 1.0
			var draft := 0.0
			if blows:
				var w := f.air
				Winds.flame_in(w, wind, t, f.base, Flame.H * f.size, f.open)
				axis = w.axis
				tall = w.tall
				draft = w.draft
				fl.x *= w.bright
				lean += w.mid
			if riding:
				axis = (axis + Vector3(rode.x, 0.0, rode.y)).normalized()
				lean += Vector3(rode.x, 0.0, rode.y) * Flame.H * f.size * 0.5
				fl.x *= 1.0 - 0.25 * jolt * (0.6 + 0.4 * fast)
				tall *= 1.0 + 0.3 * jolt * fast
			var mesh := f.mesh
			# A sprite parallel to the picture, standing on its wick: its lean as it shows on the screen is split into a
			# bend (the shader's: foot upright, tip leaned) and a tip of the whole sprite in its own plane, foreshortened
			# by what of it leans toward or away from the lens. Every flame is read across the camera's right, never
			# across its own line of sight, so one draft leans every flame the same way on the screen (a wide lens sees
			# a flame at the edge end on)
			var root := f.base - Vector3(0.0, Flame.QUAD * 0.5 * f.size, 0.0)
			var across := cam.global_transform.basis.x * Vector3(1, 0, 1)
			across = across.normalized() if across.length() > 1e-5 else Vector3.RIGHT
			var face := across.cross(Vector3.UP)
			var drawn := Flame.leaned(axis, across)
			var b := Basis(across, Vector3.UP, face) * Basis(Vector3.BACK, drawn.y) \
				* Basis.from_scale(Vector3((1.0 + 0.06 * fast) * f.size, fl.y * tall * drawn.z * f.size, 1.0))
			mesh.transform = Transform3D(b, root + b * Vector3(0.0, Flame.QUAD * 0.5, 0.0) + Vector3(lean.x, 0.0, 0.0)
				* (0.0 if blows or riding else 1.0))
			# ...and licking: a ripple climbing it at the flame's own tempo, wider the harder it is fanned
			Flame.lick(mesh.material_override as ShaderMaterial, noise, f.rate, f.seed, t, drawn.x * Flame.QUAD, draft)
			if f.glow != null:
				f.glow.set_shader_parameter("flame", fl.x)
			bright += Flame.lit(fl, k)
			leans += lean
			strays += Flame.strayed(f.flicker, fl, k, f.size)
		var n := maxf(float(cd.flames.size()), 1.0)
		var light := cd.light
		light.light_energy = cd.energy * bright / n * float(shares.get(cd.kind, 1.0))
		# the light strays with its flames, so the shadows move with them ([method Flame.strayed]) - and leans with them in a
		# draft, or aboard something that moves
		light.position = cd.light_base + (strays + (leans * k if blows or riding else Vector3.ZERO)) / n
	for gl: Candle in _glow_lights:
		gl.light.light_energy = gl.energy * _flame_at(gl.flicker, t).x


## [member _candles] and [member _glow_lights] made from [member lights] and [member _glows] as they are now.
func _candles_made() -> void:
	var out: Array = []
	for d: Dictionary in lights:
		var cd := Candle.new()
		cd.light = d["light"]
		cd.energy = float(d["energy"])
		cd.light_base = d["light_base"]
		cd.kind = String(d.get("kind", ""))
		for fd: Dictionary in d["flames"]:
			var fv := CandleFlame.new()
			fv.mesh = fd["mesh"]
			fv.base = fd["base"]
			fv.flicker = fd["flicker"]
			fv.rate = float(fv.flicker["rate"])
			fv.seed = float(fv.flicker["seed"])
			fv.glow = fd["glow"] if fd.get("glow") is ShaderMaterial else null
			fv.open = float(fd.get("open", 1.0))
			fv.size = float(fd.get("size", 1.0))
			cd.flames.append(fv)
		out.append(cd)
	_glow_lights = []
	for g: Variant in _glows:
		var gl := Candle.new()
		gl.light = (g as Dictionary)["light"]
		gl.energy = float((g as Dictionary)["energy"])
		gl.flicker = (g as Dictionary)["flicker"]
		_glow_lights.append(gl)
	_candles = out


# --- the light on a card held up ---------------------------------------------------------------

## How much light from behind the lens a card posed at [param xf] (the table's space) is given ([constant FILL_SHARE]): what its
## face, turned to the lens, lacks of that share of the light a card lying at the middle of the table has - estimated from every
## light on the table as it is now ([method light_on]) - and none for a card far from the lens. The card's shader lays it on as a
## soft diffuse light from just above and behind the camera (its shader's `fill`), never a glint: a held
## card lit from the front by the table's own light is given nothing, one with its light behind it is made legible.
func held_fill(xf: Transform3D) -> float:
	var eye: Vector3 = camera.origin
	var near := 1.0 - smoothstep(FILL_NEAR.x, FILL_NEAR.y, xf.origin.distance_to(eye))
	if near <= 0.0:
		return 0.0
	var n := xf.basis.y.normalized()
	if n.dot(eye - xf.origin) < 0.0:
		n = -n
	var on := _lights_on_cards()
	var amb := _ambient()
	var lying := light_on(Vector3(lying_at.x, 0.0, lying_at.z), Vector3.UP, on, amb)
	return fill_for(light_on(xf.origin, n, on, amb), lying) * near


## The fill a face lit [param face] is given beside a card lying lit [param lying] (both as [method light_on] gives them): what it
## lacks of [constant FILL_SHARE] of the lying card's, never more than that.
static func fill_for(face: float, lying: float) -> float:
	return clampf(FILL_SHARE * lying - face, 0.0, FILL_SHARE * lying)


## The light falling on a face at [param p] turned to [param n] (unit; the set's space) from [param from] ([method
## light_of] each) and [param ambient], as the renderer lights a matte surface: each light's energy times its color's
## luminance, as squarely as it faces it, its range's falloff and decay for a lamp or a candle and a spotlight's cone as
## Godot draws them. No shadow is counted.
static func light_on(p: Vector3, n: Vector3, from: Array, ambient: float) -> float:
	var sum := ambient
	for d: Dictionary in from:
		var e := float(d["energy"])
		var xf: Transform3D = d["xf"]
		match String(d["kind"]):
			"sun":
				sum += e * maxf(n.dot(xf.basis.z.normalized()), 0.0)
			_:
				var rel := xf.origin - p
				var dist := maxf(rel.length(), 0.0001)
				var to := rel / dist
				var nd := pow(dist / maxf(float(d["range"]), 0.0001), 4.0)
				var att := pow(maxf(1.0 - nd, 0.0), 2.0) * pow(dist, -float(d["decay"]))
				if String(d["kind"]) == "spot":
					var cutoff := cos(deg_to_rad(float(d["angle"])))
					var scos := maxf(to.dot(xf.basis.z.normalized()), cutoff)
					var rim := maxf(0.0001, (1.0 - scos) / maxf(1.0 - cutoff, 0.0001))
					att *= 1.0 - pow(rim, float(d["cone"]))
				sum += e * att * maxf(n.dot(to), 0.0)
	return sum


## Light [param l] as [method light_on] reads it, posed at [param xf]: `{kind ("sun", "omni", "spot"), xf, energy, range, decay,
## angle, cone}`; {} for one it does not read.
static func light_of(l: Light3D, xf: Transform3D) -> Dictionary:
	var c := l.light_color
	var e := l.light_energy * (c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722) * (-1.0 if l.light_negative else 1.0)
	if l is DirectionalLight3D:
		return {"kind": "sun", "xf": xf, "energy": e}
	if l is OmniLight3D:
		return {"kind": "omni", "xf": xf, "energy": e, "range": (l as OmniLight3D).omni_range,
			"decay": (l as OmniLight3D).omni_attenuation}
	if l is SpotLight3D:
		var s := l as SpotLight3D
		return {"kind": "spot", "xf": xf, "energy": e, "range": s.spot_range, "decay": s.spot_attenuation, "angle": s.spot_angle,
			"cone": s.spot_angle_attenuation}
	return {}


## Every light on the table that reaches the cards (shown, and lighting their layer), each as [method light_of] reads it now:
## its energy and place as this moment has them, the nodes gathered once a build.
func _lights_on_cards() -> Array:
	if _card_lights == null:
		_card_lights = root3.find_children("*", "Light3D", true, false)
	var out: Array = []
	for n: Variant in _card_lights:
		var l := n as Light3D
		if l == null or not is_instance_valid(l) or (l.light_cull_mask & 1) == 0:
			continue
		var xf := l.transform
		var shown := l.visible
		var up := l.get_parent()
		while shown and up != null and up != root3:
			if up is Node3D:
				shown = (up as Node3D).visible
				xf = (up as Node3D).transform * xf
			up = up.get_parent()
		if shown:
			var d := light_of(l, xf)
			if not d.is_empty():
				out.append(d)
	return out


## The room's own light on anything: the environment's ambient, as luminance.
func _ambient() -> float:
	if env == null or env.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR:
		return 0.0
	var c := env.ambient_light_color
	return env.ambient_light_energy * (c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722)


## What leads the light ([method lead_name]) and which things' flames burn lower for it, [param by_light] a light's thing: `{key,
## held_down}`.
func told(by_light: Dictionary) -> Dictionary:
	var held: Array = []
	for i in lights.size():
		var l: Dictionary = lights[i]
		var full := (KEY_ENERGY if i == _key_flame else FILL_ENERGY) * float((l["flames"] as Array).size())
		if float(l["energy"]) < full * 0.9 and by_light.has(i):
			held.append(by_light[i])
	return {"key": lead_name(by_light), "held_down": held}
