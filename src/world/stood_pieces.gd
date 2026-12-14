extends RefCounted
class_name StoodPieces

## StoodPieces - pieces stood on a board by hand, as a row ([constant SCHEMA]) says: each let down where it is placed, moved from
## there - hopping by hand over a flat map, or walking over a model's ground at a walker's pace - tipped over as it falls, stood
## up again, and lifted away. A piece is a painted card in a low base, leaned back so a viewer above reads it ([method card]), or
## a model on a round one, standing straight and facing where it goes ([method model]).
##
## A piece's life ([Life]) is what happens to it by id; when each is reached and how high the ground is are its owner's to say
## ([member when], [member ground]). A pure function of show time. Test: tests/world/stood_pieces_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"place_takes": {"type": "number", "min": 0.01, "max": 60.0, "default": 0.5,
		"blurb": "How long one takes down from the hand, and away (seconds)..."},
	"from_high": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.16, "blurb": "...from this high (meters)..."},
	"gone_high": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.3, "blurb": "...and away to this."},
	"fall_takes": {"type": "number", "min": 0.01, "max": 60.0, "default": 0.34, "blurb": "How long a fall takes (seconds)."},
	"rise_takes": {"type": "number", "min": 0.01, "max": 60.0, "default": 0.544, "blurb": "And standing up again."},
	"hop": {"type": "record", "default": {}, "blurb": "A move by hand.", "fields": {
		"least": {"type": "number", "min": 0.01, "max": 60.0, "default": 0.42, "blurb": "The least it takes (seconds)..."},
		"rate": {"type": "number", "min": 0.0, "max": 60.0, "default": 0.1,
			"blurb": "...and how much more a longer one does: by the root of how many squares."},
		"high": {"type": "pair", "min": 0.0, "max": 5.0, "default": [0.018, 0.05],
			"blurb": "How high it is carried, at least and most (meters)..."},
		"arc": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.3, "blurb": "...a share of how far."}}},
	"walk": {"type": "record", "default": {}, "blurb": "A move over a model's ground.", "fields": {
		"speed": {"type": "number", "min": 0.001, "max": 10.0, "default": 0.045, "blurb": "How fast (meters a second)."},
		"takes": {"type": "pair", "min": 0.0, "max": 600.0, "default": [1.4, 10.0],
			"blurb": "The shortest and longest one takes (seconds)."},
		"bob": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0018, "blurb": "How far a step lifts it (meters)."},
		"steps": {"type": "number", "min": 0.0, "max": 60.0, "default": 2.6, "blurb": "How many steps a second."}}},
	"card": {"type": "record", "default": {}, "blurb": "A painted card in a base.", "fields": {
		"lean": {"type": "number", "min": 0.0, "max": 89.0, "default": 24.0, "blurb": "How far back it leans (degrees)."},
		"over": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0018,
			"blurb": "How high over the ground it stands (meters)."},
		"base": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.46, "blurb": "Its base's radius, of its width..."},
		"base_high": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0035, "blurb": "...and its height (meters)."}}},
	"model": {"type": "record", "default": {}, "blurb": "A model on a round base.", "fields": {
		"tip": {"type": "number", "min": 0.0, "max": 90.0, "default": 84.0,
			"blurb": "How far over a fall tips it, onto its side (degrees)."},
		"base": {"type": "pair", "min": 0.0, "max": 5.0, "default": [0.0125, 0.0035],
			"blurb": "Its base: how wide from the middle and how high (meters)."}}}}}

const MOVE := 0
const FALL := 1
const RISE := 2

var row := {}
## When what is numbered `id` is reached (seconds), and how high the ground is at a point.
var when := func(_id: int) -> float: return INF
var ground := func(_p: Vector2) -> float: return 0.0
var lives: Array[Life] = []


## A step of a life: a move (where to), a fall or a rise.
class Step:
	var id := 0
	var kind := MOVE
	var to := Vector2.ZERO


## A piece on the board from when it is placed until the first of what ends it. `walks` is over a model's ground; `cell` a
## square's size.
class Life:
	var name := ""
	var node: Node3D
	var pivot: Node3D
	var modeled := false
	var walks := false
	var placed := 0
	var ends := PackedInt32Array()
	var from := Vector2.ZERO
	var cell := 0.0
	var steps: Array[Step] = []

	func step(id: int, kind: int, to := Vector2.ZERO) -> void:
		var s := Step.new()
		s.id = id
		s.kind = kind
		s.to = to
		steps.append(s)


## Where one is at a moment and how it stands: `fall` 0 up, 1 down.
class Pose:
	var at := Vector3.ZERO
	var heading := 0.0
	var fall := 0.0


func _init(of_row: Dictionary) -> void:
	row = Schema.whole(of_row, SCHEMA)


func _of(part: String, key: String) -> float:
	return float(row[part][key])


# --- what one is


func _disc(r_top: float, r_foot: float, high: float, segments: int, color: Color, rough: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r_top
	disc.bottom_radius = r_foot
	disc.height = high
	disc.radial_segments = segments
	n.mesh = disc
	n.position = Vector3(0.0, high * 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	n.material_override = mat
	return n


func _stood(life: Life, base: MeshInstance3D, high: float) -> void:
	life.node = Node3D.new()
	life.node.visible = false
	life.node.add_child(base)
	life.pivot = Node3D.new()
	life.pivot.position = Vector3(0.0, high, 0.0)
	life.node.add_child(life.pivot)


## [param life] as a card [param size] big with [param painting] on it (none: its color, lighter), in a base of [param color].
func card(life: Life, size: Vector2, painting: Texture2D, color: Color) -> void:
	var high := _of("card", "base_high")
	var r := size.x * _of("card", "base")
	_stood(life, _disc(r, r * 1.08, high, 20, color, 0.5), high)
	var n := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	n.mesh = quad
	n.position = Vector3(0.0, size.y * 0.5, 0.0)
	var face := StandardMaterial3D.new()
	face.cull_mode = BaseMaterial3D.CULL_DISABLED
	face.roughness = 0.8
	if painting != null:
		face.albedo_texture = painting
	else:
		face.albedo_color = color.lightened(0.3)
	n.material_override = face
	life.pivot.add_child(n)


## [param life] as a model, [param built], on a black base, its rim [param rim] (null: none).
func model(life: Life, built: Node3D, rim: Variant) -> void:
	var r := float(row["model"]["base"][0])
	var high := float(row["model"]["base"][1])
	_stood(life, _disc(r * 0.94, r, high, 24, Color(0.06, 0.055, 0.05), 0.6), high)
	if rim is Color:
		var n := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = r * 0.9
		ring.outer_radius = r * 1.02
		ring.rings = 24
		n.mesh = ring
		n.scale = Vector3(1.0, 0.25, 1.0)
		n.position = Vector3(0.0, high * 0.85, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = rim
		n.material_override = mat
		life.node.add_child(n)
	life.pivot.add_child(built)
	life.modeled = true


# --- at a moment


func _when(id: int) -> float:
	return float(when.call(id))


func ended(life: Life) -> float:
	var out := INF
	for id in life.ends:
		out = minf(out, _when(id))
	return out


func _is_on(life: Life, t: float) -> bool:
	return _when(life.placed) <= t and t < ended(life)


## Where piece [param name] stands at [param t]; null where it is not on the board.
func stood_at(name: String, t: float) -> Variant:
	for life in lives:
		if life.name == name and _is_on(life, t):
			return pose(life, t).at
	return null


## Where every piece on the board at [param t] stands.
func standing(t: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for life in lives:
		if _is_on(life, t):
			out.append(pose(life, t).at)
	return out


## How long a walk of [param far] meters takes.
func walk_takes(far: float) -> float:
	var w: Dictionary = row["walk"]
	return clampf(far / float(w["speed"]), float(w["takes"][0]), float(w["takes"][1]))


func tick(t: float) -> void:
	var takes := float(row["place_takes"])
	for life in lives:
		var placed := _when(life.placed)
		var going := ended(life)
		life.node.visible = t >= placed and t < going + takes
		if not life.node.visible:
			continue
		var p := pose(life, t)
		var up := (1.0 - Hands.smooth(clampf((t - placed) / takes, 0.0, 1.0))) * float(row["from_high"])
		if going < INF:
			up += Hands.smooth(clampf((t - going) / takes, 0.0, 1.0)) * float(row["gone_high"])
		var drop := p.fall * p.fall
		if life.modeled:
			life.node.position = p.at + Vector3.UP * up
			life.node.basis = Basis(Vector3.UP, p.heading)
			life.pivot.basis = Basis(Vector3.FORWARD, deg_to_rad(_of("model", "tip")) * drop)
		else:
			# ...a fall: backward onto its back, painting up
			life.node.position = p.at + Vector3.UP * (up + _of("card", "over"))
			life.pivot.basis = Basis(Vector3.RIGHT, -lerpf(deg_to_rad(_of("card", "lean")), deg_to_rad(89.0), drop))


func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, float(ground.call(p)), p.y)


## Where [param life] is at [param t] and how it stands.
func pose(life: Life, t: float) -> Pose:
	var out := Pose.new()
	var place := _on(life.from)
	out.at = place
	for s in life.steps:
		var tau := t - _when(s.id)
		if not tau >= 0.0:
			continue
		match s.kind:
			MOVE:
				var to := _on(s.to)
				var was := Vector2(place.x, place.z)
				var far := was.distance_to(s.to)
				if far > 0.001:
					out.heading = atan2(to.x - place.x, to.z - place.z)
				var u := 0.0
				if life.walks:
					var takes := walk_takes(far)
					u = clampf(tau / takes, 0.0, 1.0)
					var p := _on(was.lerp(s.to, Hands.smooth(u)))
					out.at = p + Vector3.UP * absf(sin(u * takes * _of("walk", "steps") * PI)) * _of("walk", "bob")
				else:
					u = clampf(tau / (_of("hop", "least") + _of("hop", "rate") * sqrt(far / maxf(life.cell, 0.01))), 0.0, 1.0)
					var lin := Hands.smooth(u)
					var high: Array = row["hop"]["high"]
					out.at = place.lerp(to, lin)
					out.at.y = 4.0 * lin * (1.0 - lin) * clampf(far * _of("hop", "arc"), float(high[0]), float(high[1]))
				if u >= 1.0:
					place = to
					out.at = to
			FALL:
				out.fall = clampf(tau / float(row["fall_takes"]), 0.0, 1.0)
			RISE:
				out.fall = 1.0 - clampf(tau / float(row["rise_takes"]), 0.0, 1.0)
	return out
