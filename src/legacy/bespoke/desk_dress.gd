extends RefCounted
class_name DeskDress

## DeskDress - a desk dressed round what a format shows on it (a pop-up book open on it, a tablet lying on it): its look drawn
## from its number and what the note chose for it ([DeskLook]), its top and the things on it stood by the format's set (its `desk`
## generator, [SetPart], asked through the format's `generate`, which lights what burns on it), and what is round it, its room's
## light with it, dressed by the format's [EnvironmentPart] (`dress`). The part that shows the thing on the desk holds one and
## hands it the note's rows and Environment as they change ([method dress]).
##
## Test: tests/format/popup_check.gd, tests/format/tablet_camera_check.gd.

## The desk's look ([method DeskLook.of]), {} before it is first dressed, and the Environment it is lit by.
var look: Dictionary = {}
var environment: Dictionary = Surroundings.sanitize({})
## The desk's number as last dressed.
var seed := 1
## The widest it is framed (`{dist, pitch}`) and its lens (degrees): what its room's light is laid out for.
var widest := {"dist": 1.45, "pitch": 74.0}
var vfov := 20.0
var _key := ""
var _picks := {}                  # what the look was drawn with
var _told := {}                   # what its format's definition tells the desk


## A desk's number: [param rows]' `seed` (the Format card's desk rows), else the note's own, from its [param title] and the
## format's [param salt].
static func number(rows: Dictionary, title: String, salt: String) -> int:
	var n := int(rows.get("seed", 0)) if rows.get("seed") is float or rows.get("seed") is int else 0
	return n if n > 0 else (absi(hash([salt, title])) % 9973) + 1


## The desk number [param desk] dressed as [param rows] (the Format card's desk rows, [method DeskLook.picks_of]) and [param env]
## (the Environment card's block) say for format [param format], once for each change: its top and what lies on it again only
## where its number or what was chosen for it changed, what is round it and its room's light where the Environment did.
func dress(format: Format, rows: Dictionary, env: Dictionary, desk: int) -> void:
	_told = DeskLook.told_by(format)
	var picks := DeskLook.picks_of(rows, env, desk, _told)
	var bare := picks.duplicate()
	bare.erase("room")
	var key := str([desk, bare])
	if key == _key and env == environment:
		return
	environment = env
	if key == _key:
		# the room's light alone changed (an Environment entry's dial): the desk relit as it stands, never stood again
		if DeskLook.room_alone(picks, _picks):
			_picks = picks
			look["light"] = Lights.sanitize(picks["room"])
		format.asked("dress", [environment])
		return
	_key = key
	_picks = picks
	seed = desk
	look = DeskLook.of(seed, picks, _told)
	format.asked("dress", [environment])
	format.asked("generate", [{"look": look, "seed": seed, "face": Pad.page("legal").under}])


## What the desk hands its EnvironmentPart: [method inputs_of] its look, seen by [param camera] through [param fov] as they are
## now.
func environment_inputs(camera: Transform3D, fov: float) -> Dictionary:
	return inputs_of(look, seed, _told, camera, fov, widest, vfov)


## What a desk of look [param look] (number [param desk], told [param told]) hands its EnvironmentPart: its top, its mood's light
## and the room's light it draws, the way through its window, the view [param camera] its air is laid out for and its lens [param
## fov], where the room's light is laid out - the widest [param wide] it is framed, through [param lens] - and the page it is
## fitted to. Not `ready` before it has a look.
static func inputs_of(look: Dictionary, desk: int, told: Dictionary, camera: Transform3D, fov: float, wide: Dictionary,
		lens: float) -> Dictionary:
	var ruled := Pad.page("legal")
	var out := {"offset": Vector3(0.0, ruled.under, 0.0), "ready": not look.is_empty(), "fov": fov}
	if look.is_empty():
		return out
	var reach := (DeskLook.told_of({})["reach"] as Rect2).grow(0.2)
	out["own_preset"] = String(look.get("mood", "lamplight"))
	out["own_room"] = look.get("light", {})
	out["sun"] = (look.get("light", {}) as Dictionary).get("sun")
	out["camera"] = camera
	out["room_stage"] = EnvironmentRig.stage_over(AABB(Vector3(reach.position.x, ruled.under - 0.04, reach.position.y),
		Vector3(reach.size.x, 0.4, reach.size.y)), Vector3(0.0, ruled.under, 0.0), float(wide["dist"]), float(wide["pitch"]),
			lens)
	out["window"] = DeskLook.window_of(desk, told)
	out["room_hot"] = DeskLook.paper_lum(look)
	return out
