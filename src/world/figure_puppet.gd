extends StagePuppet
class_name FigurePuppet

## FigurePuppet - a character's 3D figure kept in the library ([FigureLibrary]) standing in a voiced cartoon as its puppet
## ([StagePuppet], [AnimationPart] where its Format card's Cast says `figures`): drawn in a viewport of its own and shown on the
## stage as a picture, its feet where the stage puts them. A moment's keys ([CartoonKeys.Pose]) pose it as they pose a drawn one:
## the pose its keys name ([constant POSES]: a cartoon's pose is the figure's pose of that name or the one it is written for,
## mixed in from standing by `pose_mix`), turned toward whoever it faces, its head inclined as the keys incline a drawn head, the
## whole of it leaning as a drawing leans; its face the one keyed ([FigureTake.face_of]), its lids shut as far as its eyes are,
## its eyes where the keys look ([constant LOOKS]), its mouth the drawn mouth's shape on the figure's own face ([method
## FigureFace.drawn_mouth]) as open as the voice holds the jaw. Where the keys have it act ([CartoonMarks], a script's act mark)
## it plays that action's take, eased in from its keys and back, its face's brows and eyes the action's, its mouth still the
## voice's. It keeps nothing of its own: what it shows at a moment is the same however that moment was reached.
##
## Drawn only when what it shows changes (its viewport updated once), so a held drawing costs nothing; an export draws it at twice
## the size ([constant VIEW_EXPORT]). Built on a worker the first
## time a cartoon asks for it ([method made]), again when the figure's version changes.
##
## Test: tests/world/figure_puppet_check.gd.

## A cartoon's pose and the figure's pose that stands for it, made on the side its name ends with (`_left`, `_right`). A pose with
## no row here is the figure's of the same name where it has one, else standing.
const POSES := {"rest": "stand", "explain": "explain_both", "explain_left": "explain", "explain_right": "explain",
	"explain_in": "clasp", "explain_in_left": "clasp", "explain_in_right": "clasp", "hands_together": "clasp", "cower": "recoil"}
## Where its eyes go for each look the keys name ([member CartoonKeys.Pose.look], [constant PoseBank.LOOKS]): degrees down, and
## round toward whoever it faces (an aside turns away from them); none at whoever it faces.
const LOOKS := {"aside": Vector2(4.0, -28.0), "down": Vector2(22.0, 0.0), "up": Vector2(-20.0, 4.0)}
## How far it turns toward whoever it faces, seen from the front, and from the side (degrees).
const TURN := {"front": 25.0, "side": 80.0}
## Its viewport (px): a live show's, and an export's, drawn heavier; and how much taller than the figure it sees: room for arms
## raised, and under its feet.
const VIEW := Vector2i(384, 512)
const VIEW_EXPORT := Vector2i(768, 1024)
const ROOM := 1.25
const UNDER := 0.05

var name := ""
var fig := {}
## The figure's spec's hash: what it is read from.
var key := 0

var _vp: SubViewport = null
var _cam: Camera3D = null
var _turn: Node2D = null
var _sprite: Sprite2D = null
var _shown := ""
var _tall_m := 1.7
var _view := VIEW_EXPORT if Graphics.exporting() else VIEW

static var _building := {}           # name -> {box, task, key}
static var _lock := Mutex.new()


func _init(figure: String, built: Dictionary, spec_key: int) -> void:
	name = figure
	fig = built
	key = spec_key
	_tall_m = FigureBody.tall_of(fig["rest"] as Dictionary) / 100.0


## The puppet of the figure kept as [param figure], built now where [param now] says (a render's), else on a worker: null where
## none is kept, or while it is being built ([method reading] says which).
static func made(figure: String, now := false) -> FigurePuppet:
	var spec := FigureLibrary.spec_of(figure)
	if spec.is_empty():
		return null
	var k := hash(spec)
	var folder := FigureLibrary.folder_of(figure)
	if now:
		var got := FigureBuild.build(spec, folder)
		return FigurePuppet.new(figure, got, k) if got.get("node") is Node3D else null
	_lock.lock()
	var b: Dictionary = _building.get(figure, {})
	_lock.unlock()
	if b.is_empty() or int(b["key"]) != k:
		var box := {}
		var task := WorkerThreadPool.add_task(func() -> void: box["fig"] = FigureBuild.build(spec, folder), false, "figure puppet")
		_lock.lock()
		_building[figure] = {"box": box, "task": task, "key": k}
		_lock.unlock()
		return null
	if not WorkerThreadPool.is_task_completed(int(b["task"])):
		return null
	WorkerThreadPool.wait_for_task_completion(int(b["task"]))
	_lock.lock()
	_building.erase(figure)
	_lock.unlock()
	var got: Dictionary = (b["box"] as Dictionary).get("fig", {})
	return FigurePuppet.new(figure, got, k) if got.get("node") is Node3D else null


## Whether the figure kept as [param figure] is being built for a puppet.
static func reading(figure: String) -> bool:
	_lock.lock()
	var on := _building.has(figure)
	_lock.unlock()
	return on


func build() -> Node2D:
	if node != null:
		return node
	node = Node2D.new()
	node.name = "Figure"
	_turn = Node2D.new()
	node.add_child(_turn)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = _view
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	node.add_child(_vp)
	var root := Node3D.new()
	_vp.add_child(root)
	var h := _tall_m * ROOM
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.size = h
	_cam.near = 0.01
	_cam.far = _tall_m * 8.0
	_cam.position = Vector3(0.0, h * (0.5 - UNDER), _tall_m * 3.0)
	root.add_child(_cam)
	root.add_child(fig["node"] as Node3D)
	FigureLook.apply(fig, String(FigureLibrary.spec_of(name).get("look", FigureLook.FIRST)))
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _vp.get_texture()
	_sprite.offset = -Vector2(_view.x * 0.5, _view.y * (1.0 - UNDER))
	_turn.add_child(_sprite)
	return node


func pose(p: CartoonKeys.Pose, feet: Vector2, tall: float) -> void:
	build()
	node.position = feet
	var s := tall * ROOM / float(_view.y)
	_turn.transform = Transform2D(deg_to_rad(p.lean), Vector2(s, s), 0.0, Vector2.ZERO)
	var head := float(p.bones.get("head", 0.0))
	var now := str([p.pose, snappedf(p.pose_mix, 0.01), p.face, snappedf(p.eyes, 0.01), snappedf(p.mouth, 0.01), p.shape,
		p.facing, p.drawing, snappedf(head, 0.1), p.look, p.act, snappedf(p.act_t, 1.0 / FigureTake.RATE), p.act_seed])
	if now == _shown:
		return
	_shown = now
	var rest: Dictionary = fig["rest"]
	var stood := FigureBody.pose("stand", "l", rest)
	var to := turns_for(p.pose, rest)
	var mix := clampf(p.pose_mix, 0.0, 1.0)
	var turns := {}
	for j: Variant in stood.keys() + to.keys():
		turns[j] = (stood.get(j, Quaternion.IDENTITY) as Quaternion).slerp(to.get(j, Quaternion.IDENTITY) as Quaternion, mix)
	turns["head"] = (turns.get("head", Quaternion.IDENTITY) as Quaternion) * Quaternion(Vector3.BACK, deg_to_rad(-head))
	var face := FigureTake.face_of(p.face)
	face[FigureTake.LIDS] = float(face.get(FigureTake.LIDS, 1.0)) * (1.0 - clampf(p.eyes, 0.0, 1.0))
	var mouth := FigureFace.drawn_mouth(p.shape if not p.shape.is_empty() else "rest", p.mouth)
	var talk := clampf(p.mouth * 3.0, 0.0, 1.0)
	for k: Variant in mouth:
		face[k] = lerpf(float(face.get(k, 0.0)), float(mouth[k]), talk if String(k) != "jawOpen" else 1.0)
	var name_of := figure_pose(p.pose)
	var side := "r" if p.pose.ends_with("_right") else "l"
	var h := FigureBody.hands(name_of, side) if mix >= 0.5 else FigureBody.hands("stand", "l")
	var eyes: Vector2 = LOOKS.get(p.look, Vector2.ZERO)
	var eye := Quaternion.from_euler(Vector3(deg_to_rad(eyes.x), deg_to_rad(eyes.y) * (-1.0 if p.facing == "left" else 1.0), 0.0))
	turns["eye_l"] = eye
	turns["eye_r"] = eye
	var root := Vector3.ZERO
	var take := _take_of(p)
	if take != null:
		# the action's take where the keys say it plays, eased in from the keys and back to them at its end
		var t := clampf(p.act_t, 0.0, take.length)
		var w := smoothstep(0.0, CartoonMarks.EASE, p.act_t) \
			* (1.0 - smoothstep(take.length - CartoonMarks.EASE, take.length, p.act_t))
		var acted := take.turns_at(t)
		for j: Variant in turns.keys() + acted.keys():
			turns[j] = (turns.get(j, Quaternion.IDENTITY) as Quaternion).slerp(acted.get(j, turns.get(j, Quaternion.IDENTITY))
				as Quaternion, w)
		var own := take.face_at(t)
		for k: Variant in own:
			if not String(k).begins_with("@") and not String(k).begins_with("mouth") and String(k) != "jawOpen":
				face[k] = lerpf(float(face.get(k, 0.0)), float(own[k]), w)
		root = Vector3(0.0, take.root_at(t).y * w, 0.0)
		if w >= 0.5:
			h = {}
	FigureBuild.stand(fig, turns, h, face, root)
	(fig["node"] as Node3D).rotation.y = deg_to_rad(float(TURN.get(p.drawing, TURN["front"]))) * (-1.0 if p.facing == "left"
		else 1.0)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# The take the keys have it play ([member CartoonKeys.Pose.act]: a kept action, its seed), null where none or none such.
func _take_of(p: CartoonKeys.Pose) -> FigureTake:
	if p.act.is_empty():
		return null
	var row := FigureActions.row_of(p.act)
	if row.is_empty():
		return null
	var take := FigureTake.of(row, p.act_seed, fig["rest"] as Dictionary)
	return take if take.frames > 0 else null


func whose() -> String:
	return "figure:%s:%d" % [name, key]


## A figure goes into every pose wholly; its face ends at its jaw's tip.
func body(poses: Array) -> Dictionary:
	var rest: Dictionary = fig["rest"]
	var top := FigureBody.tall_of(rest)
	var jaw: Vector3 = rest.get("jaw_tip", rest.get("neck", Vector3(0, top * 0.85, 0)))
	var reach := {}
	for p: Variant in poses:
		reach[String(p)] = 1.0
	return {"chin": snappedf(clampf((top - jaw.y) / maxf(top, 1.0), 0.05, 1.0), 0.01), "holds": "", "reach": reach}


func free_node() -> void:
	super.free_node()
	_vp = null
	_shown = ""


## The figure's pose that stands for cartoon pose [param cartoon] ([constant POSES]).
static func figure_pose(cartoon: String) -> String:
	var mapped := String(POSES.get(cartoon, cartoon.trim_suffix("_left").trim_suffix("_right")))
	return mapped if FigureBody.has_pose(mapped) else "stand"


## The turns of the figure's pose standing for cartoon pose [param cartoon], on its side, at rest [param rest].
static func turns_for(cartoon: String, rest: Dictionary) -> Dictionary:
	return FigureBody.pose(figure_pose(cartoon), "r" if cartoon.ends_with("_right") else "l", rest)
