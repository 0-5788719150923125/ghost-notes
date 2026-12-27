extends RefCounted
class_name LitRow

## LitRow - a plain light as a row ([constant SCHEMA]): a spot standing somewhere aimed at something, a directional one turned as
## it says, or an omni light round where it stands. What a set's own lights are ([SetPart]), and the lamp over any one thing.
##
## Test: tests/world/open_make_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"kind": {"type": "choice", "options": ["spot", "directional", "omni"], "default": "spot"}, "name": {"type": "text"},
	"color": {"type": "color"}, "energy": {"type": "number"}, "at": {"type": "vec3"}, "aim": {"type": "vec3"},
	"range": {"type": "meters"}, "angle": {"type": "degrees"}, "attenuation": {"type": "number"},
	"shadow_blur": {"type": "number",
		"blurb": "How soft its shadow is, in texels ([method ShadowFilter.blur]); with none it casts none..."},
	"casts": {"type": "toggle", "blurb": "...but as the project softens any light's."},
	"reach": {"type": "meters", "blurb": "How far from the camera a directional light's shadows reach (m)."},
	"fogs": {"type": "number", "blurb": "How strongly it shows in fog."}, "rotation": {"type": "vec3"}}}


## The light [param row] says, stood under [param root]; one with a `shadow_blur`, or that `casts`, casts - a directional one in
## four splits as far as its `reach` from the camera ([constant REACH] unset).
static func stand(root: Node3D, row: Dictionary) -> Light3D:
	if String(row.get("kind", "spot")) == "directional":
		var sun := DirectionalLight3D.new()
		sun.name = String(row.get("name", "Light"))
		sun.light_energy = float(row.get("energy", 1.0))
		sun.light_color = FormatPart.as_color(row.get("color", "#ffffff"))
		sun.shadow_enabled = row.has("shadow_blur") or bool(row.get("casts", false))
		if sun.shadow_enabled:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_max_distance = float(row.get("reach", REACH))
			sun.shadow_bias = BIAS.x
			sun.shadow_normal_bias = BIAS.y
			if row.has("shadow_blur"):
				sun.shadow_blur = ShadowFilter.blur(float(row["shadow_blur"]))
		root.add_child(sun)
		sun.rotation_degrees = _vec3(row.get("rotation", [0.0, 0.0, 0.0]))
		return sun
	if String(row.get("kind", "spot")) == "omni":
		var round := OmniLight3D.new()
		round.name = String(row.get("name", "Light"))
		round.light_color = FormatPart.as_color(row.get("color", "#ffffff"))
		round.light_energy = float(row.get("energy", 1.0))
		round.omni_range = float(row.get("range", 4.0))
		round.omni_attenuation = float(row.get("attenuation", 1.0))
		round.shadow_enabled = bool(row.get("casts", false))
		root.add_child(round)
		round.position = _vec3(row.get("at", [0.0, 0.0, 0.0]))
		return round
	var spot := SpotLight3D.new()
	spot.name = String(row.get("name", "Light"))
	spot.light_color = FormatPart.as_color(row.get("color", "#ffffff"))
	spot.light_energy = float(row.get("energy", 1.0))
	spot.spot_range = float(row.get("range", 4.0))
	spot.spot_angle = float(row.get("angle", 38.0))
	spot.spot_angle_attenuation = float(row.get("attenuation", 1.0))
	spot.shadow_enabled = row.has("shadow_blur") or bool(row.get("casts", false))
	spot.light_volumetric_fog_energy = float(row.get("fogs", 1.0))
	if row.has("shadow_blur"):
		spot.shadow_blur = ShadowFilter.blur(float(row["shadow_blur"]))
	root.add_child(spot)
	var at := _vec3(row.get("at", [0.0, 0.0, 0.0]))
	spot.transform = Transform3D(Basis.looking_at(_vec3(row.get("aim", [0.0, 0.0, -1.0])) - at, Vector3.UP), at)
	return spot


## How far from the camera a directional light's shadows reach where its row says none (m).
const REACH := 12.0
## A directional light's biases (its depth's, its normal's), its shadows wide-filtered and falling on open ground: at the engine's
## own (0.1, 2.0) a tree's shadow begins well off from its foot.
const BIAS := Vector2(0.05, 0.3)


static func _vec3(v: Variant) -> Vector3:
	return Folded.vec(v)
