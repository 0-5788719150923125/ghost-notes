extends RefCounted
class_name CityLights

## CityLights - a city's lights as the scene has them now, over what a [DistributedPart] stands: each member's own light as strong
## as the Environment card's light for it says (its `lights` share, by the member's key or its make's name: [method
## Surroundings.share_of]), and the card's City lights ([method Surroundings.city_lights_of]) - a share of the lamps flickering,
## lit windows on the buildings, beams of light running down the streets. All of it is the copies' shader's numbers
## (prop_common.gdshaderinc, `copy_*`) and one MultiMesh of beams moved on the show's clock, so a dial is seen at once and nothing
## is built again.
##
## THE WINDOWS OF A BUILDING'S OWN MODEL (its part `window`) are rooms: as many are lit as the card's Windows lit says, or
## [constant ROOMS] where the scene has no City lights, each its own brightness, the others dark (shaders/rooms_lit.gdshaderinc).
##
## A member that glows ([constant LAMP], its brightest copy's glow) is a lamp: it flickers. One drawn many times that does not is
## a building ([constant MANY]): it has windows, unless its row says none (`windows`). On one whose model has its own those are
## for seeing it from afar, and are gone by the time its own can be told apart ([constant OWN_SEEN]). A street's beams each run
## its own way at its own pace, drawn by the episode's number.
##
## A ROW THAT FAILS ([constant FAILING], its `flickers`) is a tube going bad: all of it dips at once, in spells, and the light it
## throws ([RowLights]) with it; one all but gone (`dead`) is dark, and catches in them. The card's Flicker leaves it alone.
##
## Use: [method laid] once what stands is put (its root, its streets, the episode's number), [method lit] when the environment
## changes, [method tick] each frame with show time.
##
## Test: tests/world/city_lights_unit.gd.

## The glow a member's brightest copy has from which it is a lamp; how many copies make a member a building.
const LAMP := 1.0
const MANY := 8
## How many windows' widths off a building's own windows are first told apart.
const OWN_SEEN := 90.0
## How many rooms are lit where the card says nothing, and the Window glow at which a room is as bright as it was made.
const ROOMS := 0.25
const ROOM_GLOW := 1.3
## How high over its street a beam runs (m), and how thick it is (m).
const BEAM_LIFT := 0.004
const BEAM_THICK := 0.0025
## A row's `flickers`.
const FAILING := {"type": "record", "blurb": "For a light going bad, a neon tube, a bulb: it stutters in spells and is steady between, all its copies at once, the `light` it throws with it. One row to each tube that has a mind of its own.", "fields": {
	"often": {"type": "fraction", "default": 0.4, "blurb": "How much of the time it is in a spell."},
	"depth": {"type": "fraction", "default": 0.9, "blurb": "How far it dips: 1 goes out."},
	"rate": {"type": "hertz", "min": 0.5, "default": 9.0, "blurb": "How fast it stutters in one (a second)."},
	"dead": {"type": "toggle", "default": false,
		"blurb": "It is all but gone: dark between its spells, and in one it only catches now and then, faintly."}}}
## How long a spell lasts (s).
const SPELL := 1.7
## How brightly a light all but gone catches, at the least and the most.
const CAUGHT := Vector2(0.25, 0.8)
## The beams' colors where the card sets none: each its own by its number.
const NEON := [Color(0.16, 0.9, 1.0), Color(1.0, 0.2, 0.75), Color(0.55, 0.35, 1.0), Color(1.0, 0.6, 0.15)]

var _members: Array = []          # [{mats: Array[ShaderMaterial], names: PackedStringArray, own, lamp, building}]
var _streets: Array = []          # [{points: PackedVector3Array, along: PackedFloat32Array (m from its start), length}]
# [{mats, lights: {OmniLight3D: its energy}, says: Vector4 (often, depth, rate, 1 dead), salt, share}]
var _failing: Array = []
var _beams: MultiMeshInstance3D = null
var _seed := 0
var _values := {}                 # the card's City lights as they stand ({} none)


## Over what stands under [param root] (a [DistributedPart]'s, each member's node named by its row and carrying its `member`,
## `name`, `glow` and `copies` metadata), its streets [param streets] (lines along the ground, meters) and the episode's number
## [param seed]. The beams' node is added under [param root].
func laid(root: Node3D, streets: Array, seed: int) -> void:
	_members.clear()
	_streets.clear()
	_failing.clear()
	_seed = seed
	if root == null:
		return
	for node: Node in root.get_children():
		var fails: Dictionary = {}
		if node.has_meta("flickers"):
			var says: Vector4 = node.get_meta("flickers")
			fails = {"mats": [], "lights": {}, "says": says, "salt": int(node.get_meta("flickers_salt", 0)), "share": 1.0}
			for l: Node in node.get_children():
				if l is OmniLight3D:
					fails["lights"][l] = (l as OmniLight3D).light_energy
			_failing.append(fails)
		if not node.has_meta("member"):
			continue
		var mats := mats_of(node)
		if not fails.is_empty():
			fails["mats"] = mats
		var names := PackedStringArray([String(node.get_meta("member")), String(node.get_meta("name", ""))])
		var lamp := float(node.get_meta("glow", 0.0)) >= LAMP and fails.is_empty()
		_members.append({"mats": mats, "names": names, "lamp": lamp, "fails": fails,
			"own": mats.any(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter("window") == true),
			"building": not lamp and int(node.get_meta("copies", 0)) >= MANY and bool(node.get_meta("windows", true))})
	for line: Variant in streets:
		var pts: PackedVector3Array = line if line is PackedVector3Array else PackedVector3Array()
		# (no light runs down a lane that winds)
		if pts.size() < 2 or Geo.winds(pts):
			continue
		var along := PackedFloat32Array([0.0])
		for i in range(1, pts.size()):
			along.append(along[i - 1] + pts[i].distance_to(pts[i - 1]))
		if along[along.size() - 1] > 1.0:
			_streets.append({"points": pts, "along": along, "length": along[along.size() - 1]})
	_beams = MultiMeshInstance3D.new()
	_beams.name = "Beams"
	_beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_beams.material_override = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1.0, BEAM_THICK, BEAM_THICK)
	mm.mesh = box
	_beams.multimesh = mm
	root.add_child(_beams)
	lit(_values, {})


## The materials member node [param node]'s copies are drawn in: one drawn by its tiers has one a way it is drawn, not one a node
## ([TieredProps]).
static func mats_of(node: Node) -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	if node.has_meta("mats"):
		mats.assign(node.get_meta("mats") as Array)
	for mmi: Node in node.get_children() if mats.is_empty() else []:
		if mmi is MultiMeshInstance3D and (mmi as MultiMeshInstance3D).material_override is ShaderMaterial:
			mats.append((mmi as MultiMeshInstance3D).material_override as ShaderMaterial)
	return mats


## The environment as it stands: [param city] its City lights ([method Surroundings.city_lights_of], {} none) and [param lights]
## how strongly each thing throws its light (its `lights`, by name).
func lit(city: Dictionary, lights: Dictionary) -> void:
	_values = city
	for m: Dictionary in _members:
		var share := 1.0
		for n: String in m["names"]:
			if lights.has(n):
				share = float(lights[n])
				break
		if not (m["fails"] as Dictionary).is_empty():
			m["fails"]["share"] = share
		var windows := Vector4.ZERO
		if bool(m["building"]) and not city.is_empty():
			windows = Vector4(float(city["windows"]), float(city["floor"]) * 0.01, float(city["width"]) * 0.01,
				float(city["warm"]))
		for mat: ShaderMaterial in m["mats"]:
			mat.set_shader_parameter("copy_glow", share)
			mat.set_shader_parameter("copy_windows", windows)
			mat.set_shader_parameter("copy_windows_from", windows.z * OWN_SEEN if bool(m["own"]) else 0.0)
			mat.set_shader_parameter("copy_rooms", Vector2(maxf(float(city.get("windows", ROOMS)), 1e-4),
				float(city.get("window_glow", ROOM_GLOW)) / ROOM_GLOW))
			mat.set_shader_parameter("copy_window_glow", float(city.get("window_glow", 1.3)))
	if _beams != null and is_instance_valid(_beams):
		var n := int(city.get("beams", 0)) if not _streets.is_empty() else 0
		_beams.multimesh.instance_count = n
		_beams.visible = n > 0
		var glow := float(city.get("beam_glow", 4.0))
		var set_color := String(city.get("color", ""))
		for i in n:
			var c: Color = Color.html(set_color) if Color.html_is_valid(set_color) \
				else NEON[absi(hash([_seed, i, "neon"])) % NEON.size()]
			_beams.multimesh.set_instance_color(i, Color(c.r * glow, c.g * glow, c.b * glow, 1.0))


## As at show time [param t]: the lamps' flicker on its clock, and each beam where its run has taken it.
func tick(t: float) -> void:
	var flicker := Vector4(float(_values.get("flicker", 0.0)), float(_values.get("depth", 0.0)), float(_values.get("rate", 0.0)),
		t) \
		if not _values.is_empty() else Vector4.ZERO
	for m: Dictionary in _members:
		if bool(m["lamp"]):
			for mat: ShaderMaterial in m["mats"]:
				mat.set_shader_parameter("copy_flicker", flicker)
	for f: Dictionary in _failing:
		var on := failing(t, f["says"], int(f["salt"]))
		for mat: ShaderMaterial in f["mats"]:
			mat.set_shader_parameter("copy_glow", float(f["share"]) * on)
		for l: OmniLight3D in f["lights"]:
			l.light_energy = float(f["lights"][l]) * on
	if _beams == null or not is_instance_valid(_beams) or _beams.multimesh.instance_count == 0:
		return
	var speed := float(_values.get("speed", 30.0)) * 0.01
	var length := float(_values.get("length", 12.0)) * 0.01
	for i in _beams.multimesh.instance_count:
		_beams.multimesh.set_instance_transform(i, beam_at(i, t, speed, length))


## Tells [param node] (a row's copies, or the lights they throw) that row [param row] fails, for [method laid]; nothing where it
## does not.
static func tell(node: Node, row: Dictionary) -> void:
	if node == null or not row.get("flickers") is Dictionary:
		return
	var d: Dictionary = Schema.filled(row["flickers"], FAILING)
	node.set_meta("flickers", Vector4(float(d["often"]), float(d["depth"]), float(d["rate"]), float(bool(d["dead"]))))
	node.set_meta("flickers_salt", absi(hash(String(row.get("key", "")))) % 65521)


## How brightly a failing light burns at show time [param t], 0 to 1, as [param says] (how often, how deep, how fast, whether it
## is all but gone), one of its own by [param salt].
static func failing(t: float, says: Vector4, salt: int) -> float:
	var spell := floori(t / SPELL)
	var dark := 1.0 - says.y
	var dip := absi(hash([salt, floori(t * says.z), "dip"]))
	if float(absi(hash([salt, spell, "spell"])) % 1000) >= says.x * 1000.0:
		return 1.0 if says.w < 0.5 else dark
	if says.w < 0.5:
		return dark if dip % 2 == 0 else 1.0
	return lerpf(dark, 1.0, CAUGHT.x + (CAUGHT.y - CAUGHT.x) * float(dip / 7 % 100) * 0.01) if dip % 7 < 2 else dark


## Beam [param i]'s place at show time [param t] running at [param speed] (m/s, its own a little faster or slower), [param length]
## long: along its street, its own way, lifted over it.
func beam_at(i: int, t: float, speed: float, length: float) -> Transform3D:
	var h := absi(hash([_seed, i, "beam"]))
	var s: Dictionary = _streets[h % _streets.size()]
	var total := float(s["length"])
	var own := speed * (0.7 + 0.6 * float(h % 1000) / 1000.0)
	var d := fposmod(float((h / 1000) % 100000) / 100000.0 * total + own * t, total + length) - length * 0.5
	if (h / 7) % 2 == 1:
		d = total - d
	var a := point_on(s, d)
	var b := point_on(s, d + 0.5 if (h / 7) % 2 == 0 else d - 0.5)
	var way := (b - a)
	way.y = 0.0
	if way.length() < 0.0001:
		way = Vector3.RIGHT
	way = way.normalized()
	var basis := Basis(way * length, Vector3.UP, way.cross(Vector3.UP))
	return Transform3D(basis, a + Vector3.UP * BEAM_LIFT)


## The point [param d] meters along street [param s] (its ends past either end).
static func point_on(s: Dictionary, d: float) -> Vector3:
	var pts: PackedVector3Array = s["points"]
	var along: PackedFloat32Array = s["along"]
	d = clampf(d, 0.0, float(s["length"]))
	var i := along.bsearch(d)
	if i <= 0:
		return pts[0]
	if i >= pts.size():
		return pts[pts.size() - 1]
	var f := (d - along[i - 1]) / maxf(along[i] - along[i - 1], 0.0001)
	return pts[i - 1].lerp(pts[i], f)
