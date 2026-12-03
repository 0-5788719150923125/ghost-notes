extends RefCounted
class_name DeskDress

## DeskDress - a desk dressed round what a format shows on it (a pop-up book open on it, a tablet lying on it): its look drawn
## from its number and what the note chose for it ([DeskLook]), the lamp and the fill set by it, its top and the things on it
## stood by the format's set (its `desk` generator, [SetPart], asked through the format's `generate`), the room's light and the
## candles lit once that set stands ([DeskLight]), and what is round it dressed by the format's [EnvironmentPart] (`dress`). The
## part that shows the thing on the desk holds one, hands it the note's rows and Environment as they change ([method dress]) and
## passes on its set standing ([method stood]) and the Environment's tuning ([method shine]).
##
## Test: tests/format/popup_check.gd, tests/format/tablet_camera_check.gd.

## The desk's look ([method DeskLook.of]), {} before it is first dressed, and the Environment it is lit by.
var look: Dictionary = {}
var environment: Dictionary = Surroundings.sanitize({})
## The room's light and the candles; its `format` is the part's world (`_root3`, `_cam`, `_env`), set by the part.
var light := DeskLight.new()
## The desk's number as last dressed.
var seed := 1
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _key := ""
var _ambient := -1.0
var _picks := {}                  # what the look was drawn with, and what burns on the set it stands on
var _lit: Array = []              # what burns on the set the look stands on
var _format: Format = null        # the format last dressed, and what its definition tells the desk
var _told := {}


## A desk lit by [param lamp] and [param fill], the part's own lights (or once they stand, [method lit_by]).
func _init(lamp: SpotLight3D = null, fill: DirectionalLight3D = null) -> void:
	lit_by(lamp, fill)


## The part's own lights the desk sets: its lamp [param lamp] and its fill [param fill].
func lit_by(lamp: SpotLight3D, fill: DirectionalLight3D) -> void:
	_lamp = lamp
	_fill = fill


## A desk lamp [param lamp] shaped as a desk's is - its reach and cone, its shadow soft by a filter - aimed at the desk's middle
## from where it stands until a look moves it ([method dress]).
static func shape_lamp(lamp: SpotLight3D) -> void:
	lamp.spot_range = 4.0
	lamp.spot_angle = 42.0
	lamp.spot_angle_attenuation = 1.4
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.005
	lamp.shadow_normal_bias = 0.15
	lamp.shadow_blur = ShadowFilter.blur(1.4)
	lamp.position = Vector3(-0.3, 0.55, 0.25)
	if lamp.is_inside_tree():
		lamp.look_at(Vector3(0.0, LegalPad.DESK_Y, 0.0), Vector3.UP)
	else:
		lamp.basis = Basis.looking_at(Vector3(0.0, LegalPad.DESK_Y, 0.0) - lamp.position, Vector3.UP)


## A desk's number: [param rows]' `seed` (the Format card's desk rows), else the note's own, from its [param title] and the
## format's [param salt].
static func number(rows: Dictionary, title: String, salt: String) -> int:
	var n := int(rows.get("seed", 0)) if rows.get("seed") is float or rows.get("seed") is int else 0
	return n if n > 0 else (absi(hash([salt, title])) % 9973) + 1


## The desk number [param desk] dressed as [param rows] (the Format card's desk rows, [method DeskLook.picks_of]) and [param env]
## (the Environment card's block) say for format [param format], once for each change: its top and what lies on it, its lamp,
## candles and room light again only where its number or what was chosen for it changed; what is round it where the Environment
## changed.
func dress(format: Format, rows: Dictionary, env: Dictionary, desk: int) -> void:
	_format = format
	_told = DeskLook.told_by(format)
	var picks := DeskLook.picks_of(rows, env, desk, _told)
	var bare := picks.duplicate()
	bare.erase("room")
	bare.erase("given")
	var key := str([desk, bare])
	if key == _key and env == environment:
		return
	environment = env
	if key == _key:
		# the room's light alone changed (an Environment entry's dial): the desk relit as it stands, never stood again
		if DeskLook.room_alone(picks, _picks):
			_picks = picks
			look["light"] = Lights.sanitize(picks["room"])
			look["given"] = bool(picks.get("given", false))
			_relight(format)
		format.asked("dress", [environment])
		return
	_key = key
	_picks = picks
	seed = desk
	look = DeskLook.of(seed, picks, DeskLook.told_by(format))
	var lamp: Dictionary = look["lamp"]
	_lamp.light_color = lamp["color"]
	_lamp.position = lamp["at"]
	_lamp.look_at_from_position(_lamp.position, Vector3(0.0, LegalPad.DESK_Y, 0.0), Vector3.UP)
	_fill.light_color = look["fill"]
	_ambient_as(format)
	shine()
	format.asked("dress", [environment])
	format.asked("generate", [{"look": look, "seed": seed, "face": LegalPad.DESK_Y}])


## The desk's set has stood ([param on], [SetPart]) under [param root]: the room's light and the candles that burn on it, the flat
## fill only where the look's light writes no room (never where the Environment has no light), each at its share, and what casts
## a candle's shadow cut fine enough for its paraboloids ([ShadowCasters]).
func stood(on: Dictionary, root: Node3D) -> void:
	_lit = (on.get("generated", {}) as Dictionary).get("lit", [])
	light.build(look, _lit, seed)
	_fill.visible = not light.lights_room() and not DeskLook.unlit(look)
	shine()
	ShadowCasters.cut_under(root)


## The desk of format [param format] lit again as its look's light says, over its set as it stands.
func _relight(format: Format) -> void:
	_ambient_as(format)
	light.build(look, _lit, seed)
	_fill.visible = not light.lights_room() and not DeskLook.unlit(look)
	shine()


## The room's own ambient in format [param format]'s world (as its definition set it) while the Environment does not light the
## room ([method EnvironmentRig.lights_room]): none where the look has no room light.
func _ambient_as(format: Format) -> void:
	if format.world_env == null:
		return
	if _ambient < 0.0:
		_ambient = format.world_env.ambient_light_energy
	if bool(format.asked("environment_room", [], false)):
		return
	format.world_env.ambient_light_energy = 0.0 if DeskLook.unlit(look) else _ambient


## The lamp at its share of the desk's mood and of the Environment's tuning of it, each kind of candle at its share, and the
## room's own ambient where the Environment does not light the room.
func shine() -> void:
	DeskKit.shine_lamp(_lamp, light, look, environment)
	if _format != null:
		_ambient_as(_format)


## What the desk hands its EnvironmentPart: its top, its mood's light, the way through its window, the wide view [param camera]
## with its lens [param fov] as they are now, and where the room's light is laid out, the window its sun falls through and the
## page it is fitted to.
func environment_inputs(camera: Transform3D, fov: float) -> Dictionary:
	var out := {"offset": Vector3(0.0, LegalPad.DESK_Y, 0.0), "ready": not look.is_empty(), "fov": fov}
	if not look.is_empty():
		out["own_preset"] = String(look.get("mood", "lamplight"))
		out["sun"] = (look.get("light", {}) as Dictionary).get("sun")
		out["camera"] = camera
		out["room_stage"] = light.room_stage()
		out["window"] = DeskLook.window_of(seed, _told)
		out["room_hot"] = DeskLight.paper_lum(look)
	return out
