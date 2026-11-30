extends RefCounted
class_name TableLight

## TableLight - the light on the card table: the flames and how each flickers, leans in a draft and licks, the glow and
## the heat shimmer over them, the rig the episode's `light` builds ([Lights]: the sun, its screens, the sky, lamps
## out of shot) and which of them is the key, and the contact shadows under what stands on the cloth.
##
## A part of the table, cut along its banners (next/structure.md): it holds the light's own state (the rig, the glows,
## the flames counted, the key) and reads the rest of the table through `format` (its plan, its props, its camera, the
## wind the light shares with the air). A function of show time: [method tick] and [method tick_props] are asked for a
## moment, never stepped.

## The [TableFormat] this is a part of: everything read through it is what this part is handed.
var format: TableFormat

## ...looked for this far round the candle, meters, on the table's lightness at this grid over the stretch of table the
## camera can see (x z, meters; 4 cm cells); and the flame height a candle's place is judged at.
const HEAT_R := 0.25
const HEAT_H := 0.13
const KEY_MIN := 1.0
const FILL_ENERGY := 0.35
## A table with a light of its own ([Lights]) whose sun and lamps light the cards less than this, and
## which no candle can lead, has the lamp hung over it after all.
const LAMP_FALLBACK := 0.12
var _flame_n := 0                     # flames lit so far on this table, each with its own flicker
## A candle's flame: how tall it burns (meters - what a draft must blow against, [method Winds.flame]) and
## the quad it is drawn on, standing on its wick.
const FLAME_H := 0.03
const FLAME_QUAD := 0.03
## How a flame leans: the share of its lean that bends it (foot upright, tip leaned), the rest tipping the whole
## sprite; and how far its tip licks from side to side, in flame heights, in still air and fanned to a full draft.
const FLAME_BEND := 0.6
const FLAME_LICK := Vector2(0.04, 0.16)
var _glows: Array = []              # [{light, base, energy, flicker}] - candles in the room, out of shot
var _key_flame := -1                  # the key: the flame that leads the light, or -1 for the lamp
var _heat_cells := {}                 # grid cell -> its heat at HEAT_H, for this build
var _contact_tex: Texture2D = null
var _lit_cloth: Texture2D = null      # the painting the table was last lit for
var _rig = null                     # the set dresser's light, built (Lights.Rig), or null: the lamp and the room's candles
var _seen := PackedVector3Array()   # the table the camera sees, sampled (for the light), this build
## THE LIGHT ON A CARD HELD UP ([method held_fill]): a held face is brought up to this share of the light on a card lying at the
## middle of the table, never past it; the whole of it nearer the lens than the first distance (meters), none past the second, so
## it comes and goes as the card comes up and goes down.
const FILL_SHARE := 0.75
const FILL_NEAR := Vector2(0.27, 0.33)
# what lights the cards, as [method light_on] reads it ([method _lights_on_cards]), gathered once a build
var _card_lights = null

# --- the flames and the light they cast --------------------------------------------------------

## A mesh close enough to a flame that its own shadow would be a false dark ring. Props keeps each part in a separate
## mesh, while its shared parent holds the final scale.
static func near_wick(mesh: MeshInstance3D, wicks: Array) -> bool:
	var bounds := mesh.get_aabb()
	var parent := mesh.get_parent() as Node3D
	var center := parent.transform * bounds.get_center()
	var half := bounds.size * parent.scale.abs() * 0.5
	for wick in wicks:
		var p := wick as Vector3
		var dx := maxf(absf(center.x - p.x) - half.x, 0.0)
		var dz := maxf(absf(center.z - p.z) - half.z, 0.0)
		if Vector2(dx, dz).length() < 0.018:
			return true
	return false


## A flame at [param at], the top of a wick: a wick under it (on its candle's layer, [param own]) and the flame,
## flickering in its own time. Its light is its thing's ([method light_flames]); its own wax glows with it, through
## [param glow] (its material's `flame`). The flame, as `{mesh, base, flicker, glow}`.
func add_flame(at: Vector3, own: int, glow: Variant = null) -> Dictionary:
	var made := flame_nodes(at, own)
	for n in made:
		format._props.add_child(n)
	var flame: MeshInstance3D = made[1]
	_flame_n += 1
	return {"mesh": flame, "base": flame.position, "flicker": _flicker_of(_flame_n - 1), "glow": glow, "open": 1.0}


## A flame's nodes at [param at], the top of a wick: `[wick, flame]`, the wick on its candle's layer [param own], the
## flame a quad of [constant TableFormat.FLAME_SHADER] standing on it - for any host to add where it keeps its things
## (the desk's candles too, [DeskLight]).
static func flame_nodes(at: Vector3, own: int) -> Array:
	var wick := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.0006
	wm.bottom_radius = 0.0008
	wm.height = 0.009
	wm.radial_segments = 6
	wm.rings = 1
	wick.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.07, 0.05, 0.04)
	wmat.roughness = 0.9
	wick.material_override = wmat
	wick.position = at + Vector3(0.0, 0.0035, 0.0)
	wick.layers = own
	var flame := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.012, FLAME_QUAD)
	q.subdivide_depth = 8
	flame.mesh = q
	var fm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TableFormat.FLAME_SHADER
	fm.shader = sh
	flame.material_override = fm
	flame.position = at + Vector3(0, 0.016, 0)
	return [wick, flame]


## A lit thing's one light, for every flame on it: a candelabra's tapers or a pillar's three wicks light the room as
## one light from among them, so a candle costs one shadow however many flames it has. It lights everything but its own
## thing (render layer [param own]) and throws shadows from all of it (a flame lighting its own holder blows it out).
## Its brightness follows its flames'; each still flickers in its own time.
func light_flames(flames: Array, own: int) -> void:
	var at := Vector3.ZERO
	for f in flames:
		at += (f as Dictionary)["base"]
	at /= float(flames.size())
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.omni_range = 1.4
	light.light_energy = 0.35
	light.shadow_caster_mask = 0xFFFFFFFF & ~own & ~Lights.SCREEN_MASK
	light.light_cull_mask = 0xFFFFFFFF & ~own
	candle_shadow(light)
	light.position = at + Vector3(0, 0.016, 0)
	format._props.add_child(light)
	format._lights.append({"light": light, "base": at, "light_base": light.position, "energy": 0.28, "flames": flames})


## A candle's shadow, soft by a filter and not by the flame's size ([ShadowFilter]): a flame stands a few centimeters
## over the cloth, so everything is lit at a graze, and a sized (PCSS) shadow prints rings round itself on a card. The
## filter's normal bias keeps the cloth out of its own shadow; the depth bias stays small (a tabletop's: at Godot's own
## a deck's shadow begins centimeters in front of it), which keeps a card's own shadow. Drawn straight into two
## paraboloids, their poles up and down, the table about the flame at their rims where they are finest: Godot's cube
## copied into them through a linear sampler averages a thin thing's depth with what is behind it. What casts is cut
## fine enough for a paraboloid to draw it true ([ShadowCasters]).
static func candle_shadow(light: OmniLight3D) -> void:
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.basis = Basis(Vector3.RIGHT, PI / 2.0)
	ShadowFilter.filter(light, Lights.SHADOW_TEXELS)
	light.shadow_bias = 0.004
	light.shadow_enabled = true


## A shadow-only slab under [param foot]: the tabletop's shadow biases are larger than the gap under a bowl's sloping
## wall, so a ring of the lamp leaks in beside its base. The slab stands a few millimeters over the cloth, draws nothing
## and shades what the thing already covers. It is on [param layer], so a candle's own flames still leave it out; it stands
## [param base] over the cloth, where the thing rests on another.
func foot_shadow(foot: PackedVector2Array, layer: int, base := 0.0) -> MeshInstance3D:
	var tris := Geometry2D.triangulate_polygon(foot)
	if tris.is_empty():
		return null
	const H := 0.006
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tris.size() - 2, 3):
		var a := foot[tris[i]]
		var b := foot[tris[i + 1]]
		var c := foot[tris[i + 2]]
		# top and bottom, each both ways round: no winding to get wrong in the shadow pass
		for y in [H, 0.0]:
			for q in [a, b, c, a, c, b]:
				st.add_vertex(Vector3(q.x, y, q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.layers = layer
	mi.position.y = base
	format._props.add_child(mi)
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
	format._props.add_child(contact)
	return contact


## Light from outside the shot: two or three more candles in the room, behind the camera and off to the sides, never
## seen, only felt: a warm, shifting fill on the cloth and on a card held up to the lens. Without shadows (faint fills,
## at six shadow passes each), each flickering in its own time. Their own dice, so the rest of the table lands where it
## did.
func _build_glows() -> void:
	_glows = []
	var r := RandomNumberGenerator.new()
	r.seed = hash([format._plan.seed_value, "tarot-glows"])
	var n := r.randi_range(2, 3)
	var tries := 0
	while _glows.size() < n and tries < 60:
		tries += 1
		var at := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.12, 0.5), format._plan.cam_base.origin.z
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
		format._props.add_child(light)
		_glows.append({"light": light, "base": at, "energy": r.randf_range(0.12, 0.3),
			"flicker": _flicker_of("glow%d" % _glows.size())})


## Whether [param at] is inside the camera's picture (with a margin) - a light there would light
## the table from a place where nothing is burning.
func _in_shot(at: Vector3) -> bool:
	return CardTable.in_shot(format._plan.cam_base, format._cam.fov, at)


## The light: the set dresser's (its table's `light`, [Lights]) - a sky, a sun and what it falls through, clouds, birds,
## lamps out of the shot - in place of the lamp and the room's out-of-shot candles; a table that wrote none has those.
func build(spec: Dictionary) -> void:
	_card_lights = null
	if _rig != null:
		_rig.release()
		_rig = null
	var light: Dictionary = spec.get("light", {}) if spec.get("light") is Dictionary else {}
	# One wind for the light and the air: what stirs the leaves overhead blows the petals off the cloth
	format._wind = Winds.plan(light.get("wind", {}) if light.get("wind") is Dictionary else {},
		hash([format._plan.seed_value, "wind"]))
	format._lamp.visible = light.is_empty()
	format._fill.visible = light.is_empty()
	if light.is_empty():
		format._env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		format._env.ambient_light_color = format._plan.ambient.get("color", Color(0.5, 0.46, 0.44))
		format._env.ambient_light_energy = float(format._plan.ambient.get("energy", 0.18))
		_build_glows()
		return
	_glows = []
	_seen = _seen_points()
	_rig = Lights.build(light, _light_stage(), hash([format._plan.seed_value, "light"]))
	format._root3.add_child(_rig.root)


## Where the light stands ([method Lights.build]): the camera, the middle of the reading, the table and
## everything standing on it (a wall stands past them, a canopy over them), the table the camera sees,
## the environment, the room's picture, and what is in the shot.
func _light_stage() -> Dictionary:
	var bounds: AABB = format._furniture.get("bounds",
		AABB(Vector3(-TableFormat.TABLE.x * 0.5, -TableFormat.TABLE.y, TableFormat.TABLE_Z - TableFormat.TABLE.z * 0.5),
		TableFormat.TABLE))
	for th in format._things_part.on_table:
		bounds = bounds.merge((th as Dictionary)["box"] as AABB)
	return {"camera": format._plan.cam_base, "fov": format._cam.fov, "aspect": format.aspect(),
		"middle": Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y),
		"bounds": bounds, "seen": _seen, "env": format._env, "room": format._backdrop_mat, "in_shot": _in_shot,
			"wind": format._wind}


## The table the camera sees, sampled ([method CardTable.seen_points]).
func _seen_points() -> PackedVector3Array:
	return CardTable.seen_points(format._plan.cam_base, format._cam.fov, format._top)


## How pale the palest thing the light falls on is (linear luminance): the cloth where it is lightest that the camera
## sees (its 97th percentile - one pale thread is not the cloth) and the card stock, which lies in the spread under the
## same light.
func _hot_lum() -> float:
	var lums := PackedFloat32Array()
	if not format._lum.is_empty():
		var cell := TableFormat.LUM_RECT.size / Vector2(TableFormat.LUM_GRID)
		for p in _seen:
			var gx := clampi(floori((p.x - TableFormat.LUM_RECT.position.x) / cell.x), 0, TableFormat.LUM_GRID.x - 1)
			var gy := clampi(floori((p.z - TableFormat.LUM_RECT.position.y) / cell.y), 0, TableFormat.LUM_GRID.y - 1)
			lums.append(format._lum[gy * TableFormat.LUM_GRID.x + gx])
	var hot := 0.0
	if lums.is_empty():
		var c := format._cloth_fallback().srgb_to_linear()
		hot = c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	else:
		lums.sort()
		hot = lums[clampi(int(lums.size() * 0.97), 0, lums.size() - 1)]
	var stock := Colors.color(String((format._plan.look.get("frame", {}) as Dictionary).get("stock", "#efe6d2"))).srgb_to_linear()
	return maxf(hot, (stock.r * 0.2126 + stock.g * 0.7152 + stock.b * 0.0722) * 0.85)


## The light at show time [param t].
func tick(t: float) -> void:
	if _rig != null:
		_rig.tick(t)


## What leads the light, in words: a candle (by its thing's name), the sun or a lamp of the table's own
## light, or the lamp.
func lead_name(by_light: Dictionary = {}) -> String:
	if _key_flame >= 0:
		return String(by_light.get(_key_flame, "a candle"))
	if _rig != null:
		if _rig.leads():
			return _rig.key_name()
		if not format._lamp.visible:
			var name: String = _rig.key_name()
			return ("%s, faintly - nothing in the light leads it" % name) if not name.is_empty() \
				else "nothing but the sky - the table is dim"
	return "the lamp"


## Every light throws its own shadow: every candle and the lamp, so a thing has a shadow for each light near it, each
## turned away from its own. The key leads: the candle nearest the middle of the table, bright enough to reach the
## cards, so the deck's long shadow toward the reader reads and the others are fainter. The other candles are fills and
## the lamp is dimmed to one; with no candle at all, the lamp is the key ([member _key_flame] -1). No cloth is lit
## hotter than it can take ([constant HEAT]): a candle by pale cloth is dimmer, and so are candles standing together,
## whose pools add up on the cloth between them (two tapers side by side, each at its own limit, burn a pale cloth
## white through the bloom). A candle the cloth cannot let burn at [constant KEY_MIN] is never the key - with none
## that can, the lamp is.
func light_the_table() -> void:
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
	for i in format._lights.size():
		var base: Vector3 = (format._lights[i] as Dictionary)["base"]
		var lb: Vector3 = (format._lights[i] as Dictionary)["light_base"]
		var field := _heat_field(Vector3(base.x, 0.0, base.z), lb.y)
		fields.append(field)
		var d := (base * Vector3(1, 0, 1)).length()
		if not leads and TableFormat.HEAT / maxf(_field_max(field), 0.05) >= KEY_MIN and d < best:
			best = d
			key = i
	# A light is as bright as its flames: a pillar's three wicks give three flames' light, a candelabra's five tapers
	# five - capped like any other by the cloth they light
	var flames := PackedFloat32Array()
	for i in format._lights.size():
		flames.append(float(((format._lights[i] as Dictionary)["flames"] as Array).size()))
	var energy := PackedFloat32Array()
	for i in format._lights.size():
		energy.append(minf((TableFormat.KEY_ENERGY if i == key else FILL_ENERGY) * flames[i], TableFormat.HEAT
			/ maxf(_field_max(fields[i]), 0.05)))
	# the cloth's hottest spot under all of them at once, brought down to what it can take by
	# dimming every flame that reaches it - a few times, as the hottest spot moves
	for pass_ in 6:
		var total := {}
		for i in format._lights.size():
			for c in fields[i]:
				total[c] = float(total.get(c, 0.0)) + energy[i] * float((fields[i] as Dictionary)[c])
		var hot := -1
		var most := TableFormat.HEAT
		for c in total:
			if float(total[c]) > most:
				most = float(total[c])
				hot = int(c)
		if hot < 0:
			break
		for i in format._lights.size():
			if (fields[i] as Dictionary).has(hot):
				energy[i] *= TableFormat.HEAT / most * 0.999
	if key >= 0 and energy[key] < KEY_MIN:
		key = -1
	_key_flame = key
	for i in format._lights.size():
		var f: Dictionary = format._lights[i]
		f["energy"] = energy[i] if i == key else minf(energy[i], FILL_ENERGY * flames[i])
	if _rig == null:
		# the candle has to carry much of the light at the cards, or its shadow is lost under the lamp's
		format._lamp.light_energy = format._plan.lamp_base * (1.0 if key < 0 else 0.4)
	else:
		# A table with a light of its own has no lamp - unless nothing in that light reaches the cards and no candle
		# can lead: then the lamp hangs over it, so a reading is never in the dark
		format._lamp.visible = not leads and key < 0 and _rig.lead_level() < LAMP_FALLBACK
		format._lamp.light_energy = format._plan.lamp_base * 0.7
	_lit_cloth = format._painting_tex


## The cloth's hottest spot under a flame [param hf] above [param at] (see [method _heat_field]).
func _heat(at: Vector3, hf: float) -> float:
	return _field_max(_heat_field(at, hf))


static func _field_max(field: Dictionary) -> float:
	var m := 0.0
	for c in field:
		m = maxf(m, float(field[c]))
	return m


## How hot a flame [param hf] above [param at] lights the table, cell by cell within [constant HEAT_R] ([constant
## LUM_GRID] over [constant LUM_RECT], keyed by cell): each cell's lightness over the flame's falloff - height over
## distance squared, which is the slant of the light times an omni light's 1/d at Godot's default attenuation. A table
## not yet built is its cloth's color.
func _heat_field(at: Vector3, hf: float) -> Dictionary:
	var out := {}
	var cell := TableFormat.LUM_RECT.size / Vector2(TableFormat.LUM_GRID)
	var g := Vector2((at.x - TableFormat.LUM_RECT.position.x) / cell.x, (at.z - TableFormat.LUM_RECT.position.y) / cell.y)
	var reach := Vector2i(ceili(HEAT_R / cell.x), ceili(HEAT_R / cell.y))
	var flat := 0.0
	if format._lum.is_empty():
		var c := format._cloth_fallback().srgb_to_linear()
		flat = c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	for gy in range(maxi(0, floori(g.y) - reach.y), mini(TableFormat.LUM_GRID.y, floori(g.y) + reach.y + 1)):
		for gx in range(maxi(0, floori(g.x) - reach.x), mini(TableFormat.LUM_GRID.x, floori(g.x) + reach.x + 1)):
			var r2 := Vector2((gx + 0.5 - g.x) * cell.x, (gy + 0.5 - g.y) * cell.y).length_squared()
			if r2 <= HEAT_R * HEAT_R:
				var lum := flat if format._lum.is_empty() else format._lum[gy * TableFormat.LUM_GRID.x + gx]
				out[gy * TableFormat.LUM_GRID.x + gx] = lum * hf / (r2 + hf * hf)
	return out


## [method _heat] at a grid cell's middle for a flame of [constant HEAT_H], kept for the build -
## a candle's place is judged at hundreds of spots.
func heat_cell(at: Vector3) -> float:
	var cell := TableFormat.LUM_RECT.size / Vector2(TableFormat.LUM_GRID)
	var gx := clampi(floori((at.x - TableFormat.LUM_RECT.position.x) / cell.x), 0, TableFormat.LUM_GRID.x - 1)
	var gy := clampi(floori((at.z - TableFormat.LUM_RECT.position.y) / cell.y), 0, TableFormat.LUM_GRID.y - 1)
	var k := gy * TableFormat.LUM_GRID.x + gx
	if not _heat_cells.has(k):
		_heat_cells[k] = _heat(Vector3(TableFormat.LUM_RECT.position.x + (gx + 0.5) * cell.x, 0.0, TableFormat.LUM_RECT.position.y
			+ (gy + 0.5) * cell.y), HEAT_H)
	return float(_heat_cells[k])


## How a flame flickers - its own way, so no two keep time: a tempo, how steadily it burns, and how often a draft finds
## it.
func _flicker_of(salt: Variant) -> Dictionary:
	return flicker_seeded(format._plan.seed_value, salt)


## [method _flicker_of] for any host: a flame's own way of flickering, from [param seed] and [param salt].
static func flicker_seeded(seed: int, salt: Variant) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, "flicker", salt])
	return {"seed": r.randf() * 1000.0, "rate": exp(r.randf_range(log(0.5), log(2.0))),
		"calm": r.randf_range(0.04, 0.12), "slot": r.randf_range(4.0, 12.0), "drafts": r.randf_range(0.3, 0.65),
		"salt": hash([seed, "draft", salt])}


## A flame at show time [param t]: (brightness about 1, height about 1, lean). Mostly a steady burn - a slow sway and a
## fine shiver at the flame's own tempo - and now and then a draft: for a second or two it gutters, dims and leans. A
## draft is drawn per slot of the flame's own length from a hash, so this is a pure function of time. The room's drafts
## are still air's ([param drafts]): in the light's wind the wind is the draft ([method tick_props]).
func _flame_at(fk: Dictionary, t: float, drafts := true) -> Vector3:
	return flame_burn(format._noise, fk, t, drafts)


## [method _flame_at] for any host, on its own [param noise] (simplex, frequency 1).
static func flame_burn(noise: FastNoiseLite, fk: Dictionary, t: float, drafts := true) -> Vector3:
	var s := float(fk["seed"])
	var r := float(fk["rate"])
	var calm := float(fk["calm"])
	var slow := noise.get_noise_2d(t * 0.8 * r, s)
	var fast := noise.get_noise_2d(t * 7.0 * r, s + 31.0)
	var slot := float(fk["slot"])
	var k := floori(t / slot)
	var h := hash([int(fk["salt"]), k])
	var env := 0.0
	var strength := 0.0
	if drafts and float(h & 0xFFFF) / 65535.0 < float(fk["drafts"]):
		var dur := 0.7 + 1.8 * float((h >> 16) & 0xFF) / 255.0
		var start := float(k) * slot + (slot - dur) * float((h >> 24) & 0xFF) / 255.0
		var u := (t - start) / dur
		if u > 0.0 and u < 1.0:
			env = pow(sin(PI * u), 2.0)
			strength = 0.18 + 0.2 * float((h >> 8) & 0xFF) / 255.0
	var gust := noise.get_noise_2d(t * 13.0 * r, s + 57.0)
	return Vector3(1.0 + calm * (0.65 * slow + 0.35 * fast) + env * strength * (gust - 0.35),
		1.0 + calm * 2.5 * slow + env * strength * 1.4 * gust,
		noise.get_noise_2d(t * 1.3 * r, s + 7.0) * 0.4 + env * gust * 1.6)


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
	var blows := Winds.blows(format._wind)
	# Aboard something that moves ([Rides]): every flame leans toward the push and stays upright in the world as the
	# deck rolls, and jumps at a jolt
	var riding := Rides.moves(format._ride)
	var rode := Rides.flame(format._ride, t) if riding else Vector2.ZERO
	var jolt := Rides.jolting(format._ride, t) if riding else 0.0
	for l in format._lights:
		# Each flame in its own time, and their light as bright as they are together
		var bright := 0.0
		var leans := Vector3.ZERO
		for f in (l as Dictionary)["flames"]:
			var fl := _flame_at(f["flicker"], t, not blows)
			var fast := format._noise.get_noise_2d(t * 9.0 * float((f["flicker"] as Dictionary)["rate"]),
				float((f["flicker"] as Dictionary)["seed"]) + 91.0)
			var lean := Vector3(fl.z * 0.0015, 0, 0)
			var axis := Vector3.UP
			var tall := 1.0
			var draft := 0.0
			if blows:
				var w := Winds.flame(format._wind, t, f["base"] as Vector3, FLAME_H, float(f.get("open", 1.0)))
				axis = w["axis"]
				tall = float(w["tall"])
				draft = float(w["draft"])
				fl.x *= float(w["bright"])
				lean += w["mid"] as Vector3
			if riding:
				axis = (axis + Vector3(rode.x, 0.0, rode.y)).normalized()
				lean += Vector3(rode.x, 0.0, rode.y) * FLAME_H * 0.5
				fl.x *= 1.0 - 0.25 * jolt * (0.6 + 0.4 * fast)
				tall *= 1.0 + 0.3 * jolt * fast
			var mesh: MeshInstance3D = f["mesh"]
			# A sprite parallel to the picture, standing on its wick: its lean as it shows on the screen is split into a
			# bend (the shader's: foot upright, tip leaned) and a tip of the whole sprite in its own plane, foreshortened
			# by what of it leans toward or away from the lens. Every flame is read across the camera's right, never
			# across its own line of sight, so one draft leans every flame the same way on the screen (a wide lens sees
			# a flame at the edge end on)
			var root := (f["base"] as Vector3) - Vector3(0.0, FLAME_QUAD * 0.5, 0.0)
			var across := format._cam.global_transform.basis.x * Vector3(1, 0, 1)
			across = across.normalized() if across.length() > 1e-5 else Vector3.RIGHT
			var face := across.cross(Vector3.UP)
			var shown := Vector2(axis.dot(across), axis.y)
			var rest := shown.x / maxf(absf(shown.y), 1e-3)
			var bend := clampf(rest * FLAME_BEND, -0.5, 0.5)
			var b := Basis(across, Vector3.UP, face) * Basis(Vector3.BACK, -atan(rest - bend)) \
				* Basis.from_scale(Vector3(1.0 + 0.06 * fast, fl.y * tall * shown.length(), 1.0))
			mesh.transform = Transform3D(b, root + b * Vector3(0.0, FLAME_QUAD * 0.5, 0.0) + Vector3(lean.x, 0.0, 0.0)
				* (0.0 if blows or riding else 1.0))
			# ...and licking: a ripple climbing it at the flame's own tempo, wider the harder it is fanned
			var fk: Dictionary = f["flicker"]
			var rate := float(fk["rate"])
			var lick := lerpf(FLAME_LICK.x, FLAME_LICK.y, clampf(draft / sqrt(9.81 * FLAME_H), 0.0, 1.0))
			var ripple := format._noise.get_noise_2d(t * 2.1 * rate, float(fk["seed"]) + 143.0)
			var fm := mesh.material_override as ShaderMaterial
			fm.set_shader_parameter("bend", bend * FLAME_QUAD)
			fm.set_shader_parameter("lick", FLAME_QUAD * lick * clampf(0.8 + 0.7 * ripple, 0.2, 1.5))
			fm.set_shader_parameter("phase", TAU * 3.2 * rate * t + 2.5
				* format._noise.get_noise_2d(t * 0.9 * rate, float(fk["seed"]) + 211.0))
			if f.get("glow") is ShaderMaterial:
				(f["glow"] as ShaderMaterial).set_shader_parameter("flame", fl.x)
			bright += fl.x
			leans += lean
		var n := maxf(float(((l as Dictionary)["flames"] as Array).size()), 1.0)
		var light: OmniLight3D = (l as Dictionary)["light"]
		light.light_energy = float((l as Dictionary)["energy"]) * bright / n
		# the light leans with its flames, so the shadows breathe with them - in a draft, or aboard something that moves,
		# never in still air: a still flame's own flicker leans it 1.5 mm, and its shadow map's texels with it (2.5 of
		# them across a brush 30 cm off), so the stairs of every thin thing's shadow would crawl while nothing seen moves
		light.position = ((l as Dictionary)["light_base"] as Vector3) + (leans / n if blows or riding else Vector3.ZERO)
	for g in _glows:
		(g["light"] as OmniLight3D).light_energy = float(g["energy"]) * _flame_at(g["flicker"], t).x


# --- the light on a card held up ---------------------------------------------------------------

## How much light from behind the lens a card posed at [param xf] (the table's space) is given ([constant FILL_SHARE]): what its
## face, turned to the lens, lacks of that share of the light a card lying at the middle of the table has - estimated from every
## light on the table as it is now ([method light_on]) - and none for a card far from the lens. The card's shader lays it on as a
## soft diffuse light from just above and behind the camera (`fill`, [constant TableFormat.FOIL_SHADER]), never a glint: a held
## card lit from the front by the table's own light is given nothing, one with its light behind it is made legible.
func held_fill(xf: Transform3D) -> float:
	var cam: Vector3 = format._plan.cam_base.origin
	var near := 1.0 - smoothstep(FILL_NEAR.x, FILL_NEAR.y, xf.origin.distance_to(cam))
	if near <= 0.0:
		return 0.0
	var n := xf.basis.y.normalized()
	if n.dot(cam - xf.origin) < 0.0:
		n = -n
	var lights := _lights_on_cards()
	var ambient := _ambient()
	var lying := light_on(Vector3(format._plan.mid.x, 0.0, format._plan.mid.z), Vector3.UP, lights, ambient)
	return fill_for(light_on(xf.origin, n, lights, ambient), lying) * near


## The fill a face lit [param face] is given beside a card lying lit [param lying] (both as [method light_on] gives them): what it
## lacks of [constant FILL_SHARE] of the lying card's, never more than that.
static func fill_for(face: float, lying: float) -> float:
	return clampf(FILL_SHARE * lying - face, 0.0, FILL_SHARE * lying)


## The light falling on a face at [param p] turned to [param n] (unit; the table's space) from [param lights] ([method
## light_of] each) and [param ambient], as the renderer lights a matte surface: each light's energy times its color's
## luminance, as squarely as it faces it, its range's falloff and decay for a lamp or a candle and a spotlight's cone as
## Godot draws them. No shadow is counted.
static func light_on(p: Vector3, n: Vector3, lights: Array, ambient: float) -> float:
	var sum := ambient
	for l in lights:
		var d: Dictionary = l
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
		_card_lights = format._root3.find_children("*", "Light3D", true, false)
	var out: Array = []
	for n in _card_lights:
		var l := n as Light3D
		if l == null or not is_instance_valid(l) or (l.light_cull_mask & 1) == 0:
			continue
		var xf := l.transform
		var shown := l.visible
		var up := l.get_parent()
		while shown and up != null and up != format._root3:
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
	var env: Environment = format._env
	if env == null or env.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR:
		return 0.0
	var c := env.ambient_light_color
	return env.ambient_light_energy * (c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722)
