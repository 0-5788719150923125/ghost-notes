extends RefCounted
class_name RoomShell

## RoomShell - the plain room a set stands in, by a recipe's `room` row ([constant SCHEMA]): a floor, a ceiling and four walls
## round it, all of one rough stuff (earth, plaster, rock), its grain from noise laid on every face alike. Mostly lost in the
## dark: what it is there for is to be fallen on by the light and to close the view.
##
## Built off the tree ([method build]).
##
## Test: tests/world/room_shell_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"blurb": {"type": "text"},
	"half": {"type": "list", "of": {"type": "number"}, "default": [3.0, 2.5],
		"blurb": "Half its width and half its depth (m)."},
	"high": {"type": "meters", "default": 2.6, "blurb": "How high its ceiling is."},
	"middle": {"type": "meters", "default": 0.0, "blurb": "Where its middle is, toward the viewer."},
	"thick": {"type": "meters", "default": 0.3, "blurb": "How thick its walls are."},
	"dark": {"type": "color", "default": "#090706", "blurb": "Its stuff in its hollows..."},
	"light": {"type": "color", "default": "#211a13", "blurb": "...and where it stands out."},
	"grain": {"type": "number", "default": 0.04, "blurb": "How fine its grain is (the noise's frequency)."},
	"bump": {"type": "number", "default": 6.0, "blurb": "How rough it is to the light."},
	"across": {"type": "number", "default": 0.6, "blurb": "How many times the grain repeats in a meter."},
	"rough": {"type": "number", "default": 0.95}}}


## Row [param row] as it is read.
static func row_of(row: Dictionary) -> Dictionary:
	return Schema.filled(row, SCHEMA)


## The room of [param row] ([method row_of]), its grain drawn from [param seed].
static func build(row: Dictionary, seed: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Room"
	var stuff := stuff_of(row, seed)
	var half: Array = row["half"]
	var hx := float(half[0])
	var hz := float(half[1])
	var high := float(row["high"])
	var mid := float(row["middle"])
	var t := float(row["thick"])
	_wall(root, stuff, Vector3(hx * 2.0, 0.1, hz * 2.0), Vector3(0, -0.05, mid))
	_wall(root, stuff, Vector3(hx * 2.0, 0.2, hz * 2.0), Vector3(0, high + 0.1, mid))
	_wall(root, stuff, Vector3(hx * 2.0, high, t), Vector3(0, high * 0.5, mid - hz - t * 0.5))
	_wall(root, stuff, Vector3(t, high, hz * 2.0), Vector3(-hx - t * 0.5, high * 0.5, mid))
	_wall(root, stuff, Vector3(t, high, hz * 2.0), Vector3(hx + t * 0.5, high * 0.5, mid))
	_wall(root, stuff, Vector3(hx * 2.0, high, t), Vector3(0, high * 0.5, mid + hz + t * 0.5))
	return root


static func _wall(root: Node3D, stuff: Material, size: Vector3, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = stuff
	m.position = at
	root.add_child(m)


## What its walls are made of: rough, its color and its bumps from one noise, the same on every face.
static func stuff_of(row: Dictionary, seed: int) -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = float(row["grain"])
	n.fractal_octaves = 5
	var m := StandardMaterial3D.new()
	var ramp := Gradient.new()
	ramp.set_color(0, Color.html(String(row["dark"])))
	ramp.set_color(1, Color.html(String(row["light"])))
	m.albedo_texture = _noise(n)
	(m.albedo_texture as NoiseTexture2D).color_ramp = ramp
	var bumps := _noise(n)
	bumps.as_normal_map = true
	bumps.bump_strength = float(row["bump"])
	m.normal_enabled = true
	m.normal_texture = bumps
	m.roughness = float(row["rough"])
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * float(row["across"])
	return m


static func _noise(n: FastNoiseLite) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.noise = n
	t.seamless = true
	t.width = 512
	t.height = 512
	return t
