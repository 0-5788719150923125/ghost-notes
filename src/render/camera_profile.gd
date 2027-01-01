extends RefCounted
class_name CameraProfile

## CameraProfile - what kind of lens a 3D show is filmed through, one over all its cameras (the Camera card's Profiles, the facet
## `profile`): a tilt-shift photograph of a model, or a macro lens close on something small. The Director's as the look of a 3D
## world is ([WorldLook]): set by [method choose], and laid on the eye of a frame once it is posed ([method dress],
## [method Format.advance]), in place of the camera's own Miniature ([MiniatureSheet]).
##
## It is the engine's depth of field, so what is drawn over the solid world - its ink, its fog, what is seen through - goes soft
## with what it lies on. HOW WIDE IT BLURS IS A SHARE OF THE FRAME: the engine's amount is in pixels, and is told for the height
## the picture is drawn at, so a preview and an export are one picture.
##
## Tilt-shift is a band across the frame: how far off the ground is at the band's edges, for this eye, is where it goes soft
## ([method band_depths]). As made nothing is laid on, and the camera keeps the attributes it has.
##
## THE LOOK'S BOKEH IS LAID ON BY THE SAME LENS ([WorldLook]'s `bokeh`), with a profile or with none: what is far behind what is
## looked at goes soft, and nothing nearer does. Alone it is six-sided, as an iris is: the engine draws a circle in dots, which a
## point of light shows.
##
## Test: tests/render/camera_profile_unit.gd.

## Each property as it is made, by its key in the facet.
const MADE := {"tilt_shift": 0.0, "tilt_band": 0.35, "macro": 0.0, "macro_depth": 0.3}
## Less of one than this is none.
const LEAST := 0.02
## How much of the frame's height either side of what is looked at is sharp, at a band of 0 and of 1.
const BAND := Vector2(0.02, 0.24)
## How far past the band's edge it is as soft as it gets, a share of the frame's height.
const SOFTENS := 0.45
## The widest a point is blurred at the most of each, a share of the frame's height, and the pixels an amount of 1 is to the
## engine.
const TILT_WIDE := 0.05
const MACRO_WIDE := 0.075
const PIXELS := 64.0
## How deep what is sharp is through a macro lens either side of what is looked at, a share of how far off that is, at a depth of
## 0 and of 1; and over how many times that it goes as soft as it gets, behind and before.
const DEEP := Vector2(0.02, 0.5)
const FADES := Vector2(5.0, 2.5)
## The widest the Look's bokeh blurs (a share of the frame's height), how many times as far off as what is looked at it begins at
## its nearest and its farthest, and over how many times that it goes as soft as it gets.
const BOKEH_WIDE := 0.05
const BOKEH_FROM := Vector2(1.15, 9.0)
const BOKEH_FADES := 2.5
## What is looked at is taken to be at least this share of its distance under the eye, for one that looks level.
const UNDER := 0.3
## How much nearer than the last of what is seen a bokeh begins that is there in full (a share of how far off that is).
const GOES := 0.8
## Nothing goes soft farther off than this many times what is looked at.
const FARTHEST := 40.0

static var _now := MADE
## How finely a blur is drawn: an export whole. Live it is thinner, for a finer one costs more than the city it blurs.
static var fineness := RenderingServer.DOF_BLUR_QUALITY_HIGH if OS.has_feature("movie") else RenderingServer.DOF_BLUR_QUALITY_LOW


## [param raw] made whole and held to what each may be.
static func sanitize(raw: Variant) -> Dictionary:
	var given: Dictionary = raw if raw is Dictionary else {}
	var out := {}
	for k: String in MADE:
		var v: Variant = given.get(k, MADE[k])
		out[k] = clampf(float(v), 0.0, 1.0) if v is float or v is int else MADE[k]
	return out


## The profile from here on, [param profile] ([method sanitize]): every show takes it on its next frame.
static func choose(profile: Dictionary) -> void:
	_now = sanitize(profile)
	shaped()


## The blur drawn round, as finely as it is drawn here, where there is one.
static func shaped() -> void:
	if on() or far_soft():
		RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(
			RenderingServer.DOF_BOKEH_CIRCLE if on() else RenderingServer.DOF_BOKEH_HEXAGON)
		# (never the engine's jitter: it is another every frame, so what is soft would shimmer, held still or exported)
		RenderingServer.camera_attributes_set_dof_blur_quality(fineness, false)


## Whether one is laid over the cameras.
static func on() -> bool:
	return float(_now["tilt_shift"]) > LEAST or float(_now["macro"]) > LEAST


## Whether what is far off is out of focus by the Look ([WorldLook]).
static func far_soft() -> bool:
	return float(WorldLook.chosen()["bokeh"]) > LEAST


## [param cam] seen through the profile, looking at [param at] (the world's), its picture [param size] pixels: [param lens] is
## what it is dressed in. False, with nothing done, where there is none.
static func dress(cam: Camera3D, at: Vector3, size: Vector2, lens: CameraAttributesPractical) -> bool:
	if not (on() or far_soft()) or size.x < 1.0 or size.y < 1.0:
		return false
	var look := WorldLook.chosen()
	var said := lens_of(_now, cam.global_transform if cam.is_inside_tree() else cam.transform, half_tall(cam, size), at,
		float(look["bokeh"]) * float(cam.get_meta(SHARE, 1.0)), float(look["bokeh_from"]), float(cam.get_meta(SHARP, 0.0)))
	lens.dof_blur_near_enabled = on()
	# (with nothing out there to go soft, only the empty air behind would, and every mote before it with it)
	lens.dof_blur_far_enabled = on() or (said.wide > 0.0 and said.far < float(cam.get_meta(SEES, INF)))
	lens.dof_blur_near_distance = said.near
	lens.dof_blur_near_transition = said.near_over
	lens.dof_blur_far_distance = said.far
	lens.dof_blur_far_transition = said.far_over
	lens.dof_blur_amount = said.wide * size.y / PIXELS * (1.0 if on() else reached(said.far, float(cam.get_meta(SEES, INF))))
	cam.attributes = lens
	return true


## How much of the Look's bokeh a lens has that goes soft from [param far] on, where the last of what stands before it is [param
## sees] off (m): all of it where that is well past, less the less there is out there, none where there is nothing. A camera that
## draws back, or looks from near to far, never has it come or go at once.
static func reached(far: float, sees: float) -> float:
	return smoothstep(1.0, 1.0 / GOES, sees / maxf(far, 1e-6)) if sees < INF else 1.0


## How far from a camera the last of what stands before it is (m), told on it as this meta where that is known.
const SEES := &"sees_as_far_as"
## How much of the Look's bokeh a camera's shot has ([member EyeShot.bokeh]), told on it as this meta: unsaid, all of it.
const SHARE := &"bokeh_share"
## ...and how far off all is sharp in it (m; [member EyeShot.sharp]): unsaid, as the Look says.
const SHARP := &"sharp_as_far_as"
## How far a lens laid on an eye by something else (an opening's focus pull) is through to the profile, 0 its own to 1 the
## profile's: told on that lens as this meta, and the profile reached from it by [method dress_over].
const PULLED := &"profile_pull"


## [param cam] seen through the profile as [method dress] does, with [param own] (a lens something else lays on it, its share
## [constant PULLED]) mixed into it: the profile's at a share of 1, so a pull ends on the profile, never sharp, then soft again.
static func dress_over(cam: Camera3D, at: Vector3, size: Vector2, lens: CameraAttributesPractical,
		own: CameraAttributesPractical) -> bool:
	if not dress(cam, at, size, lens):
		return false
	var k := clampf(float(own.get_meta(PULLED, 0.0)), 0.0, 1.0)
	lens.dof_blur_near_distance = lerpf(0.0, lens.dof_blur_near_distance, k)
	lens.dof_blur_near_transition = lerpf(0.0, lens.dof_blur_near_transition, k)
	lens.dof_blur_far_distance = lerpf(own.dof_blur_far_distance, lens.dof_blur_far_distance, k)
	lens.dof_blur_far_transition = lerpf(own.dof_blur_far_transition, lens.dof_blur_far_transition, k)
	lens.dof_blur_amount = lerpf(own.dof_blur_amount, lens.dof_blur_amount, k)
	return true


## The tangent of half of what [param cam] takes in, up the frame.
static func half_tall(cam: Camera3D, size: Vector2) -> float:
	var half := tan(deg_to_rad(cam.fov) * 0.5)
	return half * size.y / size.x if cam.keep_aspect == Camera3D.KEEP_WIDTH else half


## Where a lens goes soft: nearer than `near` and farther than `far` (m), over how far each way, and how wide at the most (a share
## of the frame's height).
class Lens:
	var near := 0.0
	var near_over := 0.0
	var far := 0.0
	var far_over := 0.0
	var wide := 0.0


## The lens of [param profile] for an eye at [param eye], [param half] tall ([method half_tall]), looking at [param at]. With
## both, each goes soft where the first of them does, as wide as the wider; so with the Look's [param bokeh], which begins as far
## behind as [param from] says, never nearer than [param sharp] (m), and is whole at twice that.
static func lens_of(profile: Dictionary, eye: Transform3D, half: float, at: Vector3, bokeh := 0.0, from := 0.0,
		sharp := 0.0) -> Lens:
	var out := Lens.new()
	var off := maxf(-(eye.affine_inverse() * at).z, 0.0001)
	out.far = off * FARTHEST
	out.far_over = off
	var tilt := float(profile["tilt_shift"])
	if tilt > LEAST:
		var d := band_depths(eye, half, at, lerpf(BAND.x, BAND.y, float(profile["tilt_band"])))
		out.near = d[1]
		out.near_over = d[1] - d[0]
		out.far = d[2]
		out.far_over = d[3] - d[2]
		out.wide = TILT_WIDE * tilt
	var macro := float(profile["macro"])
	if macro > LEAST:
		var deep := off * lerpf(DEEP.x, DEEP.y, float(profile["macro_depth"]))
		if off + deep < out.far:
			out.far = off + deep
			out.far_over = deep * FADES.x
		if off - deep > out.near:
			out.near = off - deep
			out.near_over = minf(deep * FADES.y, out.near)
		out.wide = maxf(out.wide, MACRO_WIDE * macro)
	if bokeh > LEAST:
		var begins := off * lerpf(BOKEH_FROM.x, BOKEH_FROM.y, from * from)
		if begins < out.far or out.wide <= 0.0:
			out.far = maxf(begins, sharp)
			out.far_over = begins * BOKEH_FADES if sharp <= begins else sharp
		out.wide = maxf(out.wide, BOKEH_WIDE * bokeh)
	out.near_over = maxf(out.near_over, off * 0.001)
	out.far_over = maxf(out.far_over, off * 0.001)
	return out


## How far off (along the way it looks) the level ground through [param at] is, up the frame of an eye at [param eye]: where it is
## as soft as it gets below the band, the band's lower edge, its upper, and as soft as it gets above it. [param band] is a share
## of the frame's height either side of [param at].
static func band_depths(eye: Transform3D, half: float, at: Vector3, band: float) -> PackedFloat32Array:
	var seen := eye.affine_inverse() * at
	var off := maxf(-seen.z, 0.0001)
	var under := maxf(eye.origin.y - at.y, off * UNDER)
	var out := PackedFloat32Array()
	for share: float in [-band - SOFTENS, -band, band, band + SOFTENS]:
		# (how much less the ray that far up the frame falls, for a meter of the way it looks)
		var falls := under / off - eye.basis.y.normalized().y * half * 2.0 * share
		out.append(minf(under / maxf(falls, 0.0001), off * FARTHEST))
	return out


## `--camera-profile KEY=VALUE,...` in [param args] for one run, as `--world-look` is; null when it is not there.
static func from_args(args: PackedStringArray) -> Variant:
	var i := args.find("--camera-profile")
	if i < 0 or i + 1 >= args.size():
		return null
	var out := {}
	for part in String(args[i + 1]).split(",", false):
		var key := part.get_slice("=", 0).strip_edges()
		if not MADE.has(key):
			push_warning("ghost: --camera-profile %s is not part of a profile - ignored" % key)
			continue
		out[key] = part.get_slice("=", 1).to_float()
	return sanitize(out)
