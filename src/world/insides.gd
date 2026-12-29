extends RefCounted
class_name Insides

## Insides - rooms to be seen behind a building's own windows ([constant SCHEMA], a row's `insides`): each pane of its parts named
## `window` that glows looks into a room of its own - papered walls, a lamp, a table, or a great hall of pilasters, gilding and a
## chandelier (`style`) - drawn by its shader from the way it is looked into (shaders/rooms_inside.gdshaderinc), with nothing
## built and nothing more to draw. Life size by the place's own scale, so a camera close by sees how they live there; from afar
## they are the light they give. Nobody is in them but where `people` says.
##
## A pane is flat or nearly, and larger than a hand; the rooms lie level as the building stands.
##
## Test: tests/world/insides_unit.gd; seen by tests/world/city_look_probe.gd.

const SCHEMA := {"type": "record", "blurb": "Rooms seen through the thing's own windows (its parts named `window` that glow): their lamps, tables, shelves and wallpaper, each room its own. For what a camera comes near; from afar they only shine.", "fields": {
	"style": {"type": "choice", "options": ["homes", "halls"], "default": "homes",
		"blurb": "What they are: `homes` small papered rooms, `halls` great ones, two or three stories high, of the age of ocean liners - pilasters, gilding, a sunburst on the far wall, palms, a chandelier - behind panes as large (`wide` 9, `high` 7, `deep` 10)."},
	"people": {"type": "fraction", "default": 0.0, "blurb": "How many of the homes have somebody in: 0 nobody."},
	"lit": {"type": "fraction", "default": 0.6, "blurb": "How many of the rooms have a lamp on: a dark one is hardly seen into."},
	"bright": {"type": "number", "min": 0.05, "max": 8.0, "default": 1.0, "blurb": "How bright a lit room is."},
	"wide": {"type": "centimeters", "min": 0.0005, "max": 400.0, "default": 4.0,
		"blurb": "How wide a room is (m): as wide as a pane, or a few panes to a room."},
	"high": {"type": "centimeters", "min": 0.0005, "max": 400.0, "default": 2.8, "blurb": "How high a room is (m)."},
	"deep": {"type": "centimeters", "min": 0.0005, "max": 400.0, "default": 4.5, "blurb": "How deep a room is (m)."}}}


## Materials [param mats], which draw the copies of row [param row], told of the rooms behind its windows; nothing where it says
## none.
static func tell(mats: Array, row: Dictionary) -> void:
	if not row.get("insides") is Dictionary:
		return
	var d: Dictionary = Schema.filled(row["insides"], SCHEMA)
	for mat: ShaderMaterial in mats:
		mat.set_shader_parameter("copy_insides", Vector4(maxf(float(d["lit"]), 1e-4), float(d["bright"]), float(d["people"]),
			1.0 if String(d["style"]) == "halls" else 0.0))
		mat.set_shader_parameter("copy_room", Vector3(float(d["wide"]), float(d["high"]), float(d["deep"])) * 0.01)
