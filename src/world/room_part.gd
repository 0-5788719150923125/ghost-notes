extends FormatPart
class_name RoomPart

## RoomPart - the room past a set (next/formats_as_data.md): a picture painted for it, stood where the eye sees it and out of
## focus by its own blur, never by depth of field (which draws a band along the set's far edge). A picture asked for as a
## photograph from the eye (`backdrop.json` beside it names its lens and how far it was tilted down) is projected from the eye: a
## plane far past the set, square to the way the picture looked and as wide as its lens saw - so every point of it lies in the
## direction it was seen from, and the eye, tilted down at the set, sees the room as it would really look past the set's edge (and
## turning about the lens, as a hand-held camera sways, still does). A picture with no view beside it holds nothing below its
## horizon for the eye to see: it stands square to the eye with its horizon on the set's far edge. Its picture lands as it is
## painted; until then it is a dark tint; a set seen from every side stands in the dark, with no room at all.
##
## What holds the show's plan tells it where it stands ([method stand]: the eye's base, the set's far edge, the folder its picture
## is in) and hands it the picture ([method take]); it is placed again as either changes ([method place]).
##
## Test: tests/world/table_place_check.gd (the room placed for its view), tests/world/table_pictures_check.gd.

const ROOM_SHADER := preload("res://shaders/table_room.gdshader")
## The room's blur: the picture drawn through a lens blur, each point a disc this wide - its radius, as a share of the frame's
## width. A lens focused on a table half a meter off sees a room some meters away about so soft at f/4.
const ROOM_BLUR := 0.005
## How far out the room's picture stands from the eye (meters, level).
const ROOM_REACH := 3.2
## ...and at least this far past where the eye looks on the set (meters).
const ROOM_PAST := 2.0
## A room photographed with no lens said was shot at this one (mm).
const LENS := 20.0

## The room's picture and what draws it.
var backdrop: MeshInstance3D
var material: ShaderMaterial

var _camera := Transform3D.IDENTITY   # the eye's base, as the show plans it
var _far_edge := Vector3.ZERO         # where the set's far edge is, the horizon of a picture with no view
var _dir := ""                        # the folder its picture and its view are in


func mount(_st: SubViewport) -> void:
	backdrop = MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(1.0, 1.0)
	backdrop.mesh = bq
	material = ShaderMaterial.new()
	material.shader = ROOM_SHADER
	backdrop.material_override = material
	# A picture casts no shadow: a sun low behind the set would throw the room's picture over it
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	format.world_root.add_child(backdrop)


## Where the room stands: past the eye's base [param camera], a picture with no view's horizon on [param far_edge], its picture
## and view in [param dir].
func stand(camera: Transform3D, far_edge: Vector3, dir: String) -> void:
	_camera = camera
	_far_edge = far_edge
	_dir = dir


## The room's picture [param room] taken (null: none yet - a tint of [param tint] stands in), the room hidden where the set stands
## in the dark ([param dark]). True when it was placed again for a picture that landed.
func take(room: Texture2D, dark: bool, tint: Color) -> bool:
	backdrop.visible = not dark
	if room != null:
		if material.get_shader_parameter("picture") != room:
			material.set_shader_parameter("picture", room)
			material.set_shader_parameter("has_picture", 1.0)
			# a picture landing live may be one asked for level: placed again for its view
			place()
			return true
	elif material.get_shader_parameter("picture") == null:
		material.set_shader_parameter("tint", tint)
	return false


## The room placed for the eye as the show plans it, as its view says (see the header).
func place() -> void:
	var view := view()
	var cam := format.world_camera
	var aspect := float(format.asked("aspect", [], 16.0 / 9.0))
	if not view.is_empty():
		var lens := clampf(float(view.get("lens_mm", LENS)), 8.0, 200.0)
		var tilt := deg_to_rad(clampf(float(view.get("tilt", 0.0)), 0.0, 60.0))
		var level := Vector3(-_camera.basis.z.x, 0.0, -_camera.basis.z.z).normalized()
		var ahead := (level * cos(tilt) + Vector3.DOWN * sin(tilt)).normalized()
		var reach := reach(true)
		backdrop.transform = Transform3D(Basis.looking_at(ahead, Vector3.UP), _camera.origin + ahead * reach)
		# a 36 x 24 frame behind a lens of this length, seen at this reach
		(backdrop.mesh as QuadMesh).size = Vector2(36.0, 24.0) * reach / lens
	else:
		var dist := reach(false)
		var fwd := -_camera.basis.z
		var center := _camera.origin + fwd * dist
		# ...wide enough for the frame at the dressed set's width and as tall as it reaches, whichever frame it is shown in
		var frame := Cameras.lens(cam.fov, aspect) * 2.0 * dist
		var w := maxf(frame.x, Cameras.lens(cam.fov).x * 2.0 * dist)
		var up := _camera.basis.y
		# where the far edge's line of sight crosses the backdrop's plane, along the eye's up axis
		var to_edge := (_far_edge - _camera.origin).normalized()
		var along := to_edge.dot(fwd)
		var hit := _camera.origin + to_edge * (dist / maxf(along, 0.05))
		var edge_up := (hit - center).dot(up)
		var size := Vector2(w * 1.45, w * 1.45 / 1.5)
		# the picture's horizon (a third up from its bottom) on that line
		var offset := edge_up - (-size.y * 0.5 + size.y * (1.0 / 3.0))
		backdrop.transform = Transform3D(_camera.basis, center + up * offset)
		(backdrop.mesh as QuadMesh).size = size
	material.set_shader_parameter("radius", room_blur(_camera, cam.fov, backdrop.transform, (backdrop.mesh as QuadMesh).size))


## How far out the room's picture stands from the eye (meters; [param level]: along the floor, else along its axis): [constant
## ROOM_REACH], or past the set where the eye stands farther back than that (over a big board).
func reach(level: bool) -> float:
	var cam: Transform3D = _camera
	var fwd := -cam.basis.z
	if fwd.y > -0.01:
		return ROOM_REACH
	var along := -cam.origin.y / fwd.y
	var to := along * Vector2(fwd.x, fwd.z).length() if level else along
	return maxf(ROOM_REACH, to + ROOM_PAST)


## How far out of focus the air is past [param far] (meters along the eye's axis, where the set ends), blurring as the room is:
## the lens's defocus whose blur reaches the room's own at the room's picture.
func defocus(far: float) -> float:
	return 2.0 * ROOM_BLUR / maxf(1.0 / far - 1.0 / reach(false), 1e-3)


## How soft the room is, as the disc's radius in its picture's UV (per axis): [constant ROOM_BLUR] of the frame's width, measured
## where the eye sees the picture - just past the set's far edge, under the top of the frame - since the room may be placed any
## way and seen at a slant.
static func room_blur(cam: Transform3D, fov: float, room: Transform3D, size: Vector2) -> Vector2:
	# the line of sight just under the top of the frame, to the picture's plane
	var sight := (cam.basis * Vector3(0.0, tan(deg_to_rad(fov * 0.5)) * 0.8, -1.0)).normalized()
	var normal := room.basis.z.normalized()
	var facing := sight.dot(normal)
	if absf(facing) < 1e-4:
		return Vector2.ZERO
	var hit := cam.origin + sight * ((room.origin - cam.origin).dot(normal) / facing)
	# how much of the frame's width a meter of the picture there takes
	var across := room.basis.x.normalized() * 0.5
	var a: Variant = Cameras.project(cam, fov, hit - across)
	var b: Variant = Cameras.project(cam, fov, hit + across)
	if a == null or b == null:
		return Vector2.ZERO
	var meters := ROOM_BLUR / maxf(absf((b as Vector2).x - (a as Vector2).x), 1e-4)
	return Vector2(meters / maxf(size.x, 1e-4), meters / maxf(size.y, 1e-4))


## The view the room's picture was asked for (`backdrop.json` beside it): `{view, lens_mm, tilt}` (a level one has no tilt), or
## empty for a picture made before there was one.
func view() -> Dictionary:
	var path := _dir.path_join("backdrop.json")
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not (j.data is Dictionary):
		return {}
	return j.data if String((j.data as Dictionary).get("view", "")) in ["level", "tilted"] else {}


## How the room's picture is asked for, to be seen past a table by the eye seated as [param sat] ([method NamedPlaces.seated]):
## over the band it sees past the far edge of the table there is where none is written ([method TopView.past]).
static func asked_for(sat: Dictionary) -> Dictionary:
	return TopView.past(sat["camera"], float(sat["fov"]), Tables.far_edge(), Tables.HIGH, LENS)


## The view [param seed]'s seat at place [param place] has past its table, as a picture of it is asked for ([method asked_for]).
static func seen_from(place: String, seed: int) -> Dictionary:
	return asked_for(NamedPlaces.of(place).seated(seed))


## ...as its painter is told it: the lens and its `tilt`, how high the eye is, how far off the floor, and where in the picture
## (per cent down) the horizon and the band the camera sees past the table fall.
static func view_told(place: String, seed: int) -> Dictionary:
	var v := seen_from(place, seed)
	var band: Array = v.get("band", [15.0, 25.0])
	return {"lens": int(float(v.get("lens_mm", LENS))), "tilt": roundi(float(v.get("tilt", 0.0))),
		"eye_cm": int(v.get("eye_cm", 110)),
		"floor_m": "%.1f" % float(v.get("floor_m", 3.0)), "horizon": clampi(roundi(TopView.down_picture(v, 0.0) * 100.0), 0, 100),
		"band_from": clampi(roundi(TopView.down_picture(v, float(band[0])) * 100.0), 0, 100),
		"band_to": clampi(roundi(TopView.down_picture(v, float(band[1])) * 100.0), 0, 100)}
