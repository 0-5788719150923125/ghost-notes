extends RefCounted
class_name ShownFlat

## ShownFlat - flat pictures shown round a top, as a row ([constant SCHEMA]) says: maps laid on it, each sliding in from the far
## side over the last, which slides out ([method lay]); and pictures held up to the lens at arm's length, each from off the top
## until the next or until it has been seen ([method hold]). The one held fits the frame: farther off in a narrow one.
##
## When each is reached is its owner's to say ([member when]). A pure function of show time. Test: tests/world/shown_flat_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"laid": {"type": "record", "default": {}, "blurb": "One laid down.", "fields": {
		"takes": {"type": "number", "min": 0.01, "max": 60.0, "default": 1.1, "blurb": "How long it slides (seconds)..."},
		"from": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.7, "blurb": "...from how far off (meters)."},
		"over": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.0012,
			"blurb": "How high over the top it lies (meters)."}}},
	"held": {"type": "record", "default": {}, "blurb": "One held up.", "fields": {
		"size": {"type": "pair", "min": 0.01, "max": 5.0, "default": [0.27, 0.18], "blurb": "How big it is (meters)."},
		"far": {"type": "number", "min": 0.01, "max": 10.0, "default": 0.42, "blurb": "How far from the lens (meters)..."},
		"across": {"type": "fraction", "default": 0.86,
			"blurb": "...and farther where it would take more of the frame's width than this."},
		"takes": {"type": "number", "min": 0.01, "max": 60.0, "default": 0.8,
			"blurb": "How long it takes to come up and to go (seconds)."},
		"lasts": {"type": "number", "min": 0.0, "max": 600.0, "default": 9.0,
			"blurb": "How long it is held, if no other comes (seconds)."},
		"lies": {"type": "list", "of": {"type": "number"}, "default": [0.0, 0.03, -0.42],
			"blurb": "Where it comes up from (meters)."},
		"glow": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.55,
			"blurb": "How much it stands out of the dim: lit from over the top, facing the lens."}}}}}

var row := {}
var when := func(_id: int) -> float: return INF
var laid: Array[Shown] = []
var held: Array[Shown] = []


## One shown: its node, the event it is and where it lies.
class Shown:
	var node: MeshInstance3D
	var event := 0
	var rect := Rect2()


func _init(of_row: Dictionary) -> void:
	row = Schema.whole(of_row, SCHEMA)


func _when(s: Shown) -> float:
	return float(when.call(s.event))


func _shown(event: int, mesh: Mesh, mat: Material, root: Node3D) -> Shown:
	var s := Shown.new()
	s.event = event
	s.node = MeshInstance3D.new()
	s.node.mesh = mesh
	s.node.material_override = mat
	s.node.visible = false
	root.add_child(s.node)
	return s


## A map over [param rect], drawn by [param mat].
func lay(event: int, rect: Rect2, mat: Material, root: Node3D) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = rect.size
	var s := _shown(event, mesh, mat, root)
	s.rect = rect
	laid.append(s)


## Picture [param painting] to be held up (null: a blank one).
func hold(event: int, painting: Texture2D, root: Node3D) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(float(row["held"]["size"][0]), float(row["held"]["size"][1]))
	var face := StandardMaterial3D.new()
	face.cull_mode = BaseMaterial3D.CULL_DISABLED
	face.roughness = 0.75
	if painting != null:
		face.albedo_texture = painting
		face.emission_enabled = true
		face.emission_texture = painting
		face.emission_energy_multiplier = float(row["held"]["glow"])
	else:
		face.albedo_color = Color(0.82, 0.78, 0.66)
	held.append(_shown(event, mesh, face, root))


## How far from a lens that sees [param lens] to its side the one held is.
func off(lens: float) -> float:
	var h: Dictionary = row["held"]
	return maxf(float(h["far"]), float(h["size"][0]) / (float(h["across"]) * 2.0 * lens))


## Everything shown at [param t], through shot [param s] in a frame [param aspect] wide for its height.
func tick(t: float, s: EyeShot, aspect: float) -> void:
	_tick_laid(t)
	var h: Dictionary = row["held"]
	var takes := float(h["takes"])
	for p in held:
		var at := _when(p)
		var going := at + float(h["lasts"])
		for o in held:
			if _when(o) > at:
				going = minf(going, _when(o))
		p.node.visible = t >= at and t < going + takes
		if not p.node.visible:
			continue
		var up := Hands.smooth(clampf((t - at) / takes, 0.0, 1.0)) * (1.0 - Hands.smooth(clampf((t - going) / takes, 0.0, 1.0)))
		var before := s.transform() * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -off(Cameras.lens(s.fov, aspect).x)))
		var lies: Array = h["lies"]
		p.node.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(float(lies[0]), float(lies[1]), float(lies[2]))) \
			.interpolate_with(before, up)


func _tick_laid(t: float) -> void:
	var d: Dictionary = row["laid"]
	var top := -1
	for i in laid.size():
		if _when(laid[i]) <= t:
			top = i
	for i in laid.size():
		var m := laid[i]
		var coming := clampf((t - _when(m)) / float(d["takes"]), 0.0, 1.0)
		var going := clampf((t - _when(laid[i + 1])) / float(d["takes"]), 0.0, 1.0) if i == top - 1 else 0.0
		m.node.visible = t >= _when(m) and i >= top - 1 and going < 1.0
		var away := (1.0 - Hands.smooth(coming) - Hands.smooth(going)) * float(d["from"])
		m.node.position = Vector3(m.rect.get_center().x, float(d["over"]), m.rect.get_center().y - away)
