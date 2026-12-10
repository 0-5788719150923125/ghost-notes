extends SceneTree

## prop_viewer_shadow_check - a shadow in a prop's 3D view lies against what casts it ([PropViewer], [method StudioLook.fit]).
## A block of pages under a board that stands 3 mm proud of its end. Needs a GPU.
##
##   tests/run_quiet.sh -- res://tests/ui/prop_viewer_shadow_check.gd
##
## - Turned so the key meets the block's end at a low angle ([constant TURN], the lights untipped), the end just under the board
##   is in the board's shadow, darker than the end lower down (control: with the bias a 3 m reach is given the shadow stands off
##   the board, and the end just under it is as light as the rest).
## - Set straight, the block's end is lit as its picture is: the lights are tipped as the prop opens tipped (control: turned to
##   face the eye with the lights untipped, that end is darker).

const THING := {"parts": [
	{"shape": "box", "size": [23.4, 2.9, 16.4], "material": "pages"},
	{"shape": "box", "size": [23.7, 0.3, 17.0], "at": [0.15, 2.9, 0.0], "material": "cloth"}]}
const MATS := {"pages": {"kind": "paper", "color": "#dbd4c2", "color2": "#dbd4c2"},
	"cloth": {"kind": "leather", "color": "#0f2b57", "color2": "#0f2b57"}}
## How far under the board the end is read (meters): against it, and below its shadow.
const UNDER := 0.002
const LOW := 0.02
## The turn the end is read at: the end toward the eye at the lower left, the board to the upper left.
const TURN := [Vector3(-0.75, -0.35, 0.55), Vector3(-0.5, 0.85, -0.14), Vector3(-0.42, -0.38, -0.81)]

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


class Fixed extends PropSection:
	func prop_of(_key: String) -> Dictionary:
		return {"name": "it", "thing": THING, "materials": MATS, "hash": ThingLibrary.hash_of(THING, MATS)}

	func model_of(_key: String) -> Dictionary:
		return await PropStudio.model(THING, MATS, ThingLibrary.hash_of(THING, MATS))


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var viewer := PropViewer.new()
	get_root().add_child(viewer)
	viewer.open(Fixed.new(), "it", "it")
	for i in 90:
		await process_frame
	var key: DirectionalLight3D = viewer._lights[0]
	var lamps := key.get_parent() as Node3D

	var tipped := lamps.basis
	lamps.basis = Basis.IDENTITY
	viewer._pivot.basis = Basis(TURN[0], TURN[1], TURN[2]).orthonormalized()
	var near := await _end(viewer, UNDER)
	var far := await _end(viewer, LOW)
	_ok(near > 0.0 and near < far * 0.6,
		"met by the key at a low angle, the end just under the board is in its shadow (%.3f against %.3f lower down)" % [near, far])
	key.shadow_bias = 0.02
	key.shadow_normal_bias = 0.6
	var off := await _end(viewer, UNDER)
	_ok(off > far * 0.9, "CONTROL: with a long reach's bias the shadow stands off the board (%.3f against %.3f)" % [off, far])
	lamps.basis = tipped

	# (the end turned to face the eye, a quarter turn about the upright)
	var faced := Basis(Vector3.RIGHT, deg_to_rad(PropViewer.OPENS_TILTED)) * Basis(Vector3.UP, deg_to_rad(-90.0))
	viewer.set_straight()
	viewer._pivot.basis = faced
	var lit := await _end(viewer, LOW)
	lamps.basis = Basis.IDENTITY
	var dark := await _end(viewer, LOW)
	lamps.basis = tipped
	_ok(lit > dark * 1.15,
		"the lights tipped as the prop opens, its end is lit as its picture is - control: untipped, it is darker (%.3f against %.3f)"
			% [lit, dark])

	print("prop_viewer_shadow_check: %s (%d failure%s)"
		% ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## How light the block's end is [param under] meters below the board, across its middle, as the view shows it now.
func _end(viewer: PropViewer, under: float) -> float:
	for i in 12:
		await process_frame
	var img: Image = viewer._vp.get_texture().get_image()
	if img == null:
		return 0.0
	# the block: the tallest mesh of the two
	var block: MeshInstance3D = null
	for m in viewer.held().find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if block == null or mi.get_aabb().size.y > block.get_aabb().size.y:
			block = mi
	var box := block.get_aabb()
	var to_world := block.global_transform
	var k := to_world.basis.get_scale().y
	var sum := 0.0
	var n := 0
	for i in 9:
		var p := Vector3(box.end.x, box.end.y - under / k, box.position.z + box.size.z * (0.2 + 0.075 * float(i)))
		var at := viewer._cam.unproject_position(to_world * p)
		if Rect2(Vector2.ZERO, Vector2(img.get_size()) - Vector2.ONE).has_point(at):
			sum += img.get_pixelv(Vector2i(at)).get_luminance()
			n += 1
	return sum / float(n) if n > 0 else 0.0
