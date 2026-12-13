extends FormatPart
class_name OwnLightsPart

## OwnLightsPart - the lights a format's world has of its own, as rows, tuned by what the Environment chooses ([EnvironmentRig],
## asked through [EnvironmentPart]): with no light chosen each is as written; with one, it goes toward that light's color (`hue`)
## and is as strong as that light has such a one (`times`, a number of its row in [constant Surroundings.LIGHTS]). Shafts falling
## of its own (`shafts`) are what the chosen shafts fall along and in place of, dimmed as a mark dims them; candles out of the
## shot (`candles`) burn only where the light chosen burns candles and no lamp. The world's ambient light goes with them, and a
## lamp standing in the set is told how much of its light it gives (`lamp_share`).
##
## Test: tests/world/own_lights_check.gd.

## One light: how it stands ([constant LitRow.SCHEMA]) and how it is tuned.
const LIGHT := {"type": "record", "fields": {
	"light": {"type": "map", "required": true, "fields": LitRow.SCHEMA["fields"], "blurb": "As it stands with no light chosen."},
	"hue": {"type": "fraction", "default": 0.0, "blurb": "How far its color goes to a chosen light's."},
	"times": {"type": "key", "default": "", "blurb": "The chosen light's number its strength is multiplied by."},
	"shafts": {"type": "toggle", "default": false,
		"blurb": "It is a shaft: gone where others are chosen, which fall as it does."},
	"candles": {"type": "toggle", "default": false, "blurb": "It burns only where a chosen light burns candles and no lamp."}}}

const FIELDS := {
	"lights": {"label": "Its own lights", "type": "list", "of": LIGHT, "default": [],
		"blurb": "Each as it stands and how it is tuned."},
	"fog": {"label": "Its fog", "type": "color", "default": null,
		"blurb": "Its air's color where no light is chosen (none: the nearest light's)."},
}

var _rows: Array[Dictionary] = []
var _lights: Array[Light3D] = []
var _strong := PackedFloat32Array()      # each as tuned, before a mark dims the shafts
var _shafts := PackedInt32Array()
var _share := 1.0


func mount(_st: SubViewport) -> void:
	for raw: Dictionary in setting("lights"):
		var row: Dictionary = Schema.filled(raw, LIGHT)
		var l := LitRow.stand(format.world_root, row["light"])
		l.visible = not bool(row["candles"])
		_rows.append(row)
		_lights.append(l)
		_strong.append(l.light_energy)
		if bool(row["shafts"]):
			_shafts.append(_rows.size() - 1)


## What it hands the Environment: the way its shafts come from, their color and its fog's.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var out := {}
	if setting("fog") != null:
		out["own_fog"] = color("fog")
	for i in _rows.size():
		if bool(_rows[i]["shafts"]):
			var l: Dictionary = _rows[i]["light"]
			out["toward"] = as_vec3(l["at"]) - as_vec3(l["aim"])
			out["own_key"] = as_color(l["color"])
	return out


## Its lights and the world's ambient as the Environment has them now.
func environment_tune() -> void:
	var by := format.part_by("environment")
	var rig: EnvironmentRig = by.call(&"rig") if by != null else null
	if rig == null:
		return
	var own := rig.own()
	var chosen := rig.row()
	var key := Color.html(String(chosen["key_color"]))
	var world := format.part_by("world")
	if world != null and not rig.lights_room():
		format.world_env.ambient_light_color = world.color("ambient") if own else Color.html(String(chosen["ambient"]))
		format.world_env.ambient_light_energy = float(world.setting("ambient_energy")) \
			* (1.0 if own else float(chosen["ambient_energy"]))
	_share = rig.lamp_share(1.0 if own else float(chosen["lamp"]))
	for i in _rows.size():
		var row := _rows[i]
		var l := _lights[i]
		var said: Dictionary = row["light"]
		var color := as_color(said["color"])
		var strong := float(said["energy"])
		if not own:
			color = color.lerp(key, float(row["hue"]))
			strong *= float(chosen[String(row["times"])]) if chosen.has(String(row["times"])) else 1.0
		if bool(row["candles"]):
			l.visible = not own and int((chosen["candles"] as Array)[1]) > 0 and _share <= 0.0
		elif bool(row["shafts"]):
			l.visible = not Surroundings.has_shafts(rig.spec)
		l.light_color = color
		l.light_energy = strong
		_strong[i] = strong


## How much of its own light a lamp of the set gives, as the light chosen has it.
func lamp_share() -> float:
	return _share


## Its shafts as a mark has dimmed them at [param t] (the format's own shafts, [method EnvironmentPart.levels_at]).
func pose(t: float) -> void:
	var by := format.part_by("environment")
	var levels: Dictionary = by.call(&"levels_at", t) if by != null else {}
	for i in _shafts:
		_lights[i].light_energy = _strong[i] * float(levels.get(-1, 1.0))


## Its lights as they stand, in the rows' order.
func standing() -> Array[Light3D]:
	return _lights
