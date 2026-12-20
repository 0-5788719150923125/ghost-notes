extends RefCounted
class_name FarShade

## FarShade - the shade past where a light's own shadows reach. A sun's shadow maps end some meters from the camera, and a place
## seen from over its roofs goes on for many times that: past their end everything would stand in full light at once, along a
## line. So how high everything stands is kept as one picture from above ([method of]: the land with what is built and grown on
## it), and every material of the scene looks along the way to the sun through it ([ShowState], shaders/show_state.gdshaderinc
## `far_shade`), more and more of it from half the maps' reach out, the sooner or later by patches, so neither begins nor ends on
## a line.
##
##   var told := FarShade.of(land, placed)        # a worker's; {} with no land
##   FarShade.tell(mat, FarShade.picture(told))
##
## What hangs in the air is left out (its shade is its maps' alone), and a land bent onto a ribbon has none.
##
## Test: tests/world/far_shade_unit.gd.

## Its pixels along a side, and the least thing that shades anything (how high and how wide, cm).
const PX := 2048
const LEAST := 1.2
## How far over the land a thing's foot may be and still stand on it (cm).
const STANDS := 12.0
## The share of their reach at which a light's maps begin to fade where this takes over.
const FADES := 0.45


## `{heights, px, rect}`: how high (m) everything [param placed] stood on [param land] is, [constant PX] pixels along a side over
## [param rect] (m). {} with no level land to stand on.
static func of(land: Landform, placed: Array[Distribution.Placed]) -> Dictionary:
	if land == null or land.strip:
		return {}
	var rect := land.rect_m()
	var base := land.image()
	base.resize(PX, PX, Image.INTERPOLATE_BILINEAR)
	var high := base.get_data().to_float32_array()
	var px := rect.size.x * 100.0 / float(PX)
	var from := rect.position * 100.0
	for p in placed:
		if p.moving or p.aboard:
			continue
		for j in p.count():
			var size := p.size[j]
			if size.y < LEAST or maxf(size.x, size.z) < LEAST or maxf(size.x, size.z) > Distribution.THING_WIDEST:
				continue
			var c := (p.at[j] - from) / px
			if c.x < 1.0 or c.y < 1.0 or c.x >= PX - 1.0 or c.y >= PX - 1.0 \
					or p.bottom[j] - high[int(c.y) * PX + int(c.x)] * 100.0 > STANDS:
				continue
			var top := (p.bottom[j] + size.y * 0.85) * 0.01
			var turned := Vector2.from_angle(deg_to_rad(p.yaw[j]))
			var half := Vector2(size.x, size.z) * 0.5 / px
			var r := half.length()
			for y in range(maxi(floori(c.y - r), 0), mini(ceili(c.y + r) + 1, PX)):
				for x in range(maxi(floori(c.x - r), 0), mini(ceili(c.x + r) + 1, PX)):
					var q := Vector2(x + 0.5, y + 0.5) - c
					if absf(q.x * turned.x - q.y * turned.y) <= half.x + 0.3 and absf(q.x * turned.y + q.y * turned.x) <= half.y \
						+ 0.3:
						high[y * PX + x] = maxf(high[y * PX + x], top)
	return {"heights": high, "rect": rect}


## What [method of] worked ([param told]) as a picture a shader reads: `{map, rect}`, {} for none.
static func picture(told: Dictionary) -> Dictionary:
	if told.is_empty():
		return {}
	var image := Image.create_from_data(PX, PX, false, Image.FORMAT_RF, (told["heights"] as PackedFloat32Array).to_byte_array())
	image.convert(Image.FORMAT_RH)
	image.generate_mipmaps()
	var rect: Rect2 = told["rect"]
	return {"map": ImageTexture.create_from_image(image),
		"rect": Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y)}


## Material [param mat] handed picture [param shown] ([method picture]).
static func tell(mat: ShaderMaterial, shown: Dictionary) -> void:
	if not shown.is_empty():
		mat.set_shader_parameter("stands_map", shown["map"])
		mat.set_shader_parameter("stands_rect", shown["rect"])


## Light [param key]'s shadows drawn through the whole depth of what casts them, where a great piece of land hangs over the place:
## an engine's light keeps the near of it flat against its map's front ("pancaked"), and a thing that size comes and goes whole
## from the shade as the camera turns.
static func hung_over(key: DirectionalLight3D) -> void:
	key.directional_shadow_pancake_size = 0.0


## Light [param key]'s own shadows fading from [constant FADES] of their reach out, each of its maps blended into the next; not
## [param on], as an engine's light has them.
static func hand_over(key: DirectionalLight3D, on := true) -> void:
	key.directional_shadow_fade_start = FADES if on else 0.8
	key.directional_shadow_blend_splits = on
