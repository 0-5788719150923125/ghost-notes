extends RefCounted
class_name TopDress

## TopDress - a top dressed round what a format shows on it (a pop-up book open on a desk, a tablet lying on it): its look drawn
## from its number and what the note chose for it ([DressedTop], of the set it is made with), it and the things on it stood by the
## format's set (its `dressed_top` generator, [SetPart], asked through the format's `generate`, which lights what burns on it),
## and what is round it, its room's light with it, dressed by the format's [EnvironmentPart] (`dress`). The part that shows the
## thing on it holds one and hands it the note's rows and Environment as they change ([method dress]). A page written on lies on
## it as [member page] ([PagePart]): drawn in the top's look before its set is stood, its pages handed to the set to play.
##
## Test: tests/format/popup_check.gd, tests/format/tablet_camera_check.gd.

## The set it is of (data/sets/).
var of := ""
## Its look ([method DressedTop.of]), {} before it is first dressed, and the Environment it is lit by.
var look: Dictionary = {}
var environment: Dictionary = Surroundings.sanitize({})
## Its number as last dressed.
var seed := 1
## The widest it is framed (`{dist, pitch}`) and its lens (degrees): what its room's light is laid out for.
var widest := {"dist": 1.45, "pitch": 74.0}
var vfov := 20.0
## The page written on that lies on it ([PagePart]), null for none.
var page: FormatPart = null
var _key := ""
var _picks := {}                  # what the look was drawn with
var _told := {}                   # what its format's definition tells it


func _init(of_set: String) -> void:
	of = of_set


## A top's number: [param rows]' `seed` (the Format card's), else the note's own, from its [param title] and the format's [param
## salt].
static func number(rows: Dictionary, title: String, salt: String) -> int:
	var n := int(rows.get("seed", 0)) if rows.get("seed") is float or rows.get("seed") is int else 0
	return n if n > 0 else (absi(hash([salt, title])) % 9973) + 1


## What format [param key]'s top is numbered with beside its note's title: what its part says ([member TopPart.FIELDS] `salt`),
## else the format's key and `desk`.
static func salt_of(key: String) -> String:
	var own := String(Format.part_settings(key, "top").get("salt", ""))
	return own if not own.is_empty() else "%s desk" % key


## Number [param desk] dressed as [param rows] (the Format card's, [method DressedTop.picks_of]) and [param env] (the Environment
## card's block) say for format [param format], once for each change: it and what lies on it again only where its number or what
## was chosen for it changed, what is round it and its room's light where the Environment did. [param pens] lie by its page where
## it is written in more than one (none: as the look has it). With no world standing yet the look alone is drawn.
func dress(format: Format, rows: Dictionary, env: Dictionary, desk: int, pens := 0) -> void:
	_told = DressedTop.told_by(format)
	var picks := DressedTop.picks_of(of, rows, env, desk, _told)
	var bare := picks.duplicate()
	bare.erase("room")
	var key := str([desk, bare, pens, format.world_root != null])
	if key == _key and env == environment:
		return
	environment = env
	if key == _key:
		# the room's light alone changed (an Environment entry's dial): relit as it stands, never stood again
		if RoomDrawn.alone(picks, _picks):
			_picks = picks
			look["light"] = Lights.sanitize(picks["room"])
		if format.world_root != null:
			format.asked("dress", [environment])
		return
	_key = key
	_picks = picks
	seed = desk
	look = DressedTop.of(of, seed, picks, _told)
	if pens > 0:
		look["pens"] = pens
	if page != null:
		page.call(&"lie_on", look, seed)
	if format.world_root == null:
		return
	format.asked("dress", [environment])
	var from := {"look": look, "seed": seed, "face": DressedTop.under(of)}
	if page != null:
		from["pad"] = page.call(&"pad")
	format.asked("generate", [from])


## What it hands its EnvironmentPart: [method inputs_of] its look, seen by [param camera] through [param fov] as they are now.
func environment_inputs(camera: Transform3D, fov: float) -> Dictionary:
	if look.is_empty():
		return {"offset": Vector3(0.0, DressedTop.under(of), 0.0), "ready": false, "fov": fov}
	return inputs_of(look, seed, _told, camera, fov, widest, vfov)


## What a top of look [param look] (number [param desk], told [param told]) hands its EnvironmentPart: its face, its mood's light
## and the room's light it draws, the way through its window, the view [param camera] its air is laid out for and its lens [param
## fov], where the room's light is laid out - the widest [param wide] it is framed, through [param lens] - and the work it is
## fitted to.
static func inputs_of(look: Dictionary, desk: int, told: Dictionary, camera: Transform3D, fov: float, wide: Dictionary,
		lens: float) -> Dictionary:
	var key := String(look["of"])
	var under := DressedTop.under(key)
	var reach := (DressedTop.told_of(key, {})["reach"] as Rect2).grow(0.2)
	var light: Dictionary = look.get("light", {})
	return {"offset": Vector3(0.0, under, 0.0), "ready": true, "fov": fov, "own_preset": String(look["mood"]), "own_room": light,
		"sun": light.get("sun"), "camera": camera,
		"room_stage": EnvironmentRig.stage_over(AABB(Vector3(reach.position.x, under - 0.04, reach.position.y),
			Vector3(reach.size.x, 0.4, reach.size.y)), Vector3(0.0, under, 0.0), float(wide["dist"]), float(wide["pitch"]), lens),
		"window": DressedTop.window_of(key, desk, told), "room_hot": DressedTop.paper_lum(look)}
