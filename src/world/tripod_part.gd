extends FormatPart
class_name TripodPart

## TripodPart - the world's eye from a seat (next/formats_as_data.md): locked off on a tripod at the base the show plans - unless
## the Camera card's row it is held by (`camera`) has a Sway, when its aim wanders as a hand's does; aboard something that moves,
## the tripod rides with the set and only its give shows (a faint buzz, a quick nod at a jolt: the format's `ride_give`). Both
## turn it about the lens, so what is posed from the eye's place (a thing held up to it) is where it was. Where a part shoots the
## show (a game's cuts, each its own lens) the eye is that shot. Let go of for a free look ([method free_look]): turned about the
## middle of what is seen and drawn in or out ([method look_by]), never in a render. Its lens keeps the frame's short side, so a
## portrait frame sees the set turned on end, and the intro's bokeh is round, fine enough to be a lens rather than a smear.
##
## The frame it sees is the show's ([method aspect]), or the frame the set is dressed for where it is photographed for its
## agents ([member previewed]). The show's frame asks it to [method tick], handed the base, the middle and the shots.
##
## Test: tests/world/table_pick_check.gd (the free look), tests/world/table_game_check.gd (the frame and the
## cuts).

const FIELDS := {
	"camera": {"label": "Held by", "type": "ref", "to": "cameras", "default": "",
		"blurb": "The Camera card's row the eye is held by, by its key ([Cameras]): its Sway wanders the aim (none: still)."},
}

## Photographed for the agents who make it rather than shown: seen in the frame it is dressed for ([member dressed]), whatever
## frame the show is in.
var previewed := false
## The frame the set is dressed for, width over height.
var dressed := ShotReach.ASPECT

var _reach := FreeLook.PIVOT         # how far the eye stands from the middle of what is seen
var _shot_from := Transform3D()   # where a shot last had the eye
var _free := false                   # the eye let go of for a free look ([method free_look])
var _free_yaw := 0.0
var _free_pitch := 0.0
var _free_reach := 1.0
var _in_force := Cameras.InForce.new()  # its camera's entry, as a frame asks it


func mount(_st: SubViewport) -> void:
	# the intro's bokeh: round, and fine enough to be a lens rather than a smear
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, false)
	format.world_camera.keep_aspect = Cameras.keep(aspect())


## The frame the eye is shown in, width over height, as the show says it ([method ShowFeed.frame_aspect]): the dressed frame for
## an eye nobody shows, or one photographed for its agents ([member previewed]).
func aspect() -> float:
	var feed := format.feed
	return feed.frame_aspect() if feed != null and not previewed else dressed


## What the eye sees at a distance of one, half across and half up, in the frame it is shown in.
func lens() -> Vector2:
	return Cameras.lens(format.world_camera.fov, aspect())


## The eye at show time [param t]: at [param base], swayed as its row says, given what the set rides - or the shot [param shots]
## has it in (its `shot_at(t, base)` and `fov_at(t)`; null: none) - and, let go of, turned about [param pivot]. With no shot, its
## lens is its camera's own Lens where that camera has one and sets it, else [param own_fov] (0: the lens it has).
func tick(t: float, base: Transform3D, pivot: Vector3, shots: Object, own_fov := 0.0) -> void:
	var cam := format.world_camera
	_reach = base.origin.distance_to(pivot)
	var feed := format.feed
	cam.keep_aspect = Cameras.keep(aspect())
	var give: Vector3 = format.asked("ride_give", [t], Vector3.ZERO)
	if shots != null:
		base = shots.call("shot_at", t, base)
		# (further in one frame than an eye that moves goes: a cut)
		if base.origin.distance_to(_shot_from.origin) > _reach * 0.2 or base.basis.z.angle_to(_shot_from.basis.z) > 0.3:
			Graphics.shot_begins()
		_shot_from = base
	var row := String(setting("camera"))
	var held := _in_force.entry(feed.cameras if feed != null else [], row, row)
	var fwd := -base.basis.z
	base = Cameras.swayed(base, t, held, clampf(-base.origin.y / fwd.y, 0.1, 10.0) if fwd.y < -0.01 else Cameras.SWAY_REACH)
	cam.transform = base if give == Vector3.ZERO else base * Transform3D(Basis.from_euler(give), Vector3.ZERO)
	if shots != null:
		cam.fov = float(shots.call("fov_at", t))
	elif own_fov > 0.0:
		var lensed := (Registry.field(Cameras.REGISTRY, row, "fields", {}) as Dictionary).has("lens")
		var lens := Cameras.value(held, "lens") if lensed else 0.0
		cam.fov = lens if lens > 0.0 else own_fov
	if _free:
		cam.transform = free_eye(cam.transform, pivot, _free_yaw, _free_pitch, _free_reach)


## How far ahead of the eye the middle of what is seen is (m): what a paused show looked over turns about ([method
## Format.look_over]).
func look_reach() -> float:
	return _reach


## A free look: the eye let go of, for a person looking the set over - turned about the middle and drawn
## in or out ([method look_by]) - and given back as it was when [param on] is false. Never in a render: what is exported is the
## show's own eye.
func free_look(on: bool) -> void:
	_free = on and not OS.get_cmdline_user_args().has("--export")
	_free_yaw = 0.0
	_free_pitch = 0.0
	_free_reach = 1.0
	format.asked("eye_freed", [_free])


## Whether the eye is let go of ([method free_look]).
func looking_freely() -> bool:
	return _free


## The free look turned [param yaw] and [param pitch] radians more and drawn to [param reach] times as far.
func look_by(yaw: float, pitch: float, reach := 1.0) -> void:
	_free_yaw = wrapf(_free_yaw + yaw, -PI, PI)
	_free_pitch = clampf(_free_pitch + pitch, -1.2, 1.2)
	_free_reach = clampf(_free_reach * reach, 0.25, 4.0)


## The eye [param base] turned about [param pivot]: [param yaw] round the upright, [param pitch] over it, [param reach] times as
## far - kept above the ground, looking at the pivot.
static func free_eye(base: Transform3D, pivot: Vector3, yaw: float, pitch: float, reach: float) -> Transform3D:
	var off := (base.origin - pivot).rotated(Vector3.UP, yaw)
	var side := off.cross(Vector3.UP)
	if side.length() > 1e-5:
		off = off.rotated(side.normalized(), pitch)
	off *= reach
	off.y = maxf(off.y, 0.02)
	return Transform3D(Basis(), pivot + off).looking_at(pivot, Vector3.UP)


## Its format stood to one side ([StoodAside]): photographed in the frame it is dressed for, whatever frame the show is in.
func went_aside(_before: Format) -> void:
	previewed = true
