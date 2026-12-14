extends RefCounted

## DispatchKit - a Dispatch desk as its tests and probes drive one by hand, with no note's rows and no app: the format its
## definition makes ([method made]; mount, advance and release its [member format]), each of its parts by what it is on the desk,
## and the top it was laid on ([LaidTop], once the script is read). Preloaded by what uses it: no test of its own.

const RECIPE := "dispatch"
## A gain knob's whole turn (degrees), as the radar's makes are drawn to.
const GAIN_SWING := 270.0

var format: Format


static func made() -> RefCounted:
	var kit := new()
	kit.format = Format.make("dispatch")
	return kit


## Every thing of [param top] posed at [param t] with what it is fed by its key ([param feeds]).
static func pose_top(top: LaidTop, t: float, feeds: Dictionary) -> void:
	for k: String in top.rigs:
		(top.rigs[k] as PropRig).pose(t, feeds.get(k, {}))


static func recipe() -> Dictionary:
	return Layout.recipe(RECIPE)


static func cables_rule() -> Dictionary:
	return recipe()["cables"]


## The gain knob's turn for [param level] (radians), as the scale printed round it has it.
static func gain_angle(level: float) -> float:
	return deg_to_rad(GAIN_SWING * (0.5 - Swept.new(Data.read("plays", "radar")).gain_share(level)))


## The growth of a desk kept off [param stood] and out of [param air], not grown yet.
static func roots(stood: Array, air: Array) -> Growth:
	return LaidTop.growth(recipe(), stood, air)


## A phone held at [param local] in the camera's frame, over [param top], as the phones' part holds it by default.
static func held_in(top: LaidTop, cam_xf: Transform3D, local: Transform3D) -> Transform3D:
	var gap := float(FormatPart.default_of("phones", "gap"))
	return CarryWays.held_before(cam_xf, local, func(xf: Transform3D) -> bool: return top.on.held_clear(top.opened, xf, gap),
		float(FormatPart.default_of("phones", "nearest")))


## A phone at the ear and one held up to be read, in the camera's frame, as the phones' part has them by default.
static func ear_local() -> Transform3D:
	return Transform3D(Basis.from_euler(FormatPart.as_vec3(FormatPart.default_of("phones", "ear_turn")) * (PI / 180.0)),
		FormatPart.as_vec3(FormatPart.default_of("phones", "ear")))


static func read_local() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(FormatPart.default_of("phones", "read_lean")))),
		FormatPart.as_vec3(FormatPart.default_of("phones", "read")))


## The top standing now, null before one is, and what grew round it.
var top: LaidTop:
	get:
		return (part("laid_top") as LaidTopPart).top

var grown: Growth:
	get:
		return ((part("set") as SetPart).stood.get("generated", {}) as Dictionary).get("roots")

var cam: Camera3D:
	get:
		return format.world_camera

var env: Environment:
	get:
		return format.world_env

var feed: ShowFeed:
	get:
		return format.feed
	set(x):
		format.feed = x

## The hollow's own lights, as its definition writes them.
var fill: Light3D:
	get:
		return own_lights().standing()[0]

var crack: Light3D:
	get:
		return own_lights().standing()[1]

var candles: Light3D:
	get:
		return own_lights().standing()[2]

## What its Environment dressed round it.
var rays: Node3D:
	get:
		return rig().rays.root if rig() != null and rig().rays != null else null

var air: Effects.Air:
	get:
		return rig().air if rig() != null else null


## Its part by its key, or by its script.
func part(by: Variant) -> FormatPart:
	return format.part_by(by) if by is String else format.part(by)


func own_lights() -> OwnLightsPart:
	return part("own_lights") as OwnLightsPart


func rig() -> EnvironmentRig:
	return (part("environment") as EnvironmentPart).rig()


## The Environment dressed as [param spec] now.
func dress(spec: Dictionary) -> void:
	(part("environment") as EnvironmentPart).dress(spec)


func pictures() -> FormatPart:
	return part("pictures")


func screens() -> FormatPart:
	return part("screens")


func lift() -> FormatPart:
	return part("lift")


func spine() -> FormatPart:
	return part("spine")


func script() -> FormatPart:
	return part("script")


func synth() -> FormatPart:
	return part("synth")


func rests() -> FormatPart:
	return part("rests")


func phones() -> FormatPart:
	return part("phones")


func tablet() -> FormatPart:
	return part("tablet")


func films_part() -> FormatPart:
	return part("films")


func receiver() -> FormatPart:
	return part("receiver")


func terminal() -> MenuProgram:
	return (part("face_plays") as FacePlaysPart).play("terminal") as MenuProgram


func clock() -> FormatPart:
	return part("face_plays")


func radar() -> Swept:
	return (part("face_plays") as FacePlaysPart).play("radar") as Swept


func attention() -> FormatPart:
	return part("attention")


## Everything on the desk posed at [param t], without the parts advanced.
func pose(t: float) -> void:
	format.part_frame(t)


## Where phone [param label] is at [param t] in its moves: "row", "ear", "desk" or "moving".
func phone_at(label: String, t: float) -> String:
	return (phones() as HandsetPart).phone_at(label, t)


## What the camera turns to at [param t]: the key of the spot its aim is, or "phone" for a phone's own.
func looking_at(t: float) -> String:
	var want: Dictionary = (attention() as AttentionPart).at(t)
	var spots := top.spots.offered()
	for k: String in spots:
		if (spots[k] as Dictionary)["aim"] == want["aim"]:
			return k
	return "phone"
