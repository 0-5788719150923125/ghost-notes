extends Control
class_name HomeGhost

## HomeGhost - the ghost of this machine's icon ([AppIcon]), alive on the home screen: the same color, body, pose, face and prop
## as the window's icon, a sheet of cloth in the round hung over him (shaders/home_ghost.gdshader, in a small viewport of its
## own). He mostly hangs in the air beside the notes, bobbing, blinking, watching the pointer; now and then he does something
## ([constant DOES]) - drifts elsewhere, fades away and comes back somewhere else, goes far off behind the notes, loops, spins,
## waves, sings, naps. He is shy: a pointer brought close sends him off. He is never there at once: each time the home screen
## comes up he waits a little and fades in ([constant WAITS], [constant COMES]).
##
## He is in nobody's way: he takes no click, keeps to the air beside the notes ([member keep_clear]) and passes behind them, never
## over them. His face is drawn on a worker once; hidden, he does nothing and is not drawn.
##
## LED (`led`), he goes where another says ([GhostVisit]) and is seen only in the twins of him it asks for ([method twin]).
##
## Use: added under the notes' grid, filling the screen, [member keep_clear] the rectangle the notes fill.
##
## Test: tests/ui/home_ghost_check.gd.

const SHADER := preload("res://shaders/home_ghost.gdshader")
## How many pixels his face's pieces are, and how many his viewport is to each he is shown at.
const PIXELS := 400
const FINE := 1.6
## How much of the icon's frame his viewport shows (hundredths of its units): him, and what floats beside him at its leash's end.
const VIEW := 3.0
## What each body of the icon is as a sheet: how wide and how far down its hem, its dome, its crown, its folds, how deep they are,
## and how far its hem hangs aside.
const SHEETS := {
	"classic": {"hem": Vector2(0.32, 0.38), "dome": 0.30, "crown": 0.44, "folds": 8.0, "deep": 0.10, "tail": Vector2.ZERO},
	"drift": {"hem": Vector2(0.31, 0.36), "dome": 0.30, "crown": 0.44, "folds": 7.0, "deep": 0.11, "tail": Vector2(0.17, -0.02)},
	"sheet": {"hem": Vector2(0.41, 0.40), "dome": 0.30, "crown": 0.44, "folds": 9.0, "deep": 0.15, "tail": Vector2.ZERO},
	"plump": {"hem": Vector2(0.36, 0.25), "dome": 0.335, "crown": 0.40, "folds": 7.0, "deep": 0.09, "tail": Vector2.ZERO},
}
## What he does now and then: how likely beside the others, and how long it takes (s, the least and the most).
const DOES := {
	"hover": {"weight": 5.0, "takes": [5.0, 11.0]}, "drift": {"weight": 4.0, "takes": [3.5, 6.0]},
	"fade": {"weight": 1.6, "takes": [8.0, 12.0]},
	"far": {"weight": 1.6, "takes": [10.0, 16.0]}, "loop": {"weight": 1.0, "takes": [1.9, 2.3]},
	"spin": {"weight": 0.8, "takes": [1.2, 1.6]}, "wave": {"weight": 1.4, "takes": [2.2, 3.2]},
	"sing": {"weight": 1.4, "takes": [4.0, 7.0]}, "nap": {"weight": 0.9, "takes": [9.0, 15.0]},
}
## How tall he is near by (a share of the screen's height, and the most pixels), and how small he is far off.
const TALL := 0.1
const TALLEST := 104.0
const FAR := 0.34
## What floats beside him is a pet on a short leash: it ambles after him, slow to set off and slow to catch up (how hard it is
## drawn, how soon it settles), and is towed only once it is [constant STRAY] from its place (hundredths of the icon's units).
const PULL := 2.2
const SETTLE := 2.6
const STRAY := 0.85
## How far before him it passes where it lags over him, clear of his cloth, and within what of his middle (the same units).
const PASSES := 0.55
const OVER_HIM := 0.6
## How long the home screen has been up before he comes, and how long he takes to be all there (s).
const WAITS := 3.0
const COMES := 3.5
## Fading away and coming back: the share of its time by which he is gone, and from which he is seen again, and how far he goes
## meanwhile (his own sizes).
const GONE_BY := 0.36
const BACK_FROM := 0.5
const FADES_OVER := 1.5
## How near a pointer is before he is off (his own sizes).
const SHY := 0.8

## The rectangle the notes fill (global), asked of its owner: he hangs beside it.
var keep_clear := Callable()
## What he is doing, how far into it he is and how long it takes (s).
var doing := "hover"
var since := 0.0
var takes := 4.0
## Where he is (this control's pixels), and how near: 1 here, 0 far off.
var at := Vector2.ZERO
var near := 1.0
## How much of him is seen: 0 not there, 1 all of him.
var seen := 0.0
## Whether another says where he is and what he does ([method lead]), and shows him.
var led := false
## The most pixels he is tall near by: more where everything is drawn larger.
var tallest := TALLEST

var _design := {}
var _dice := RandomNumberGenerator.new()
var _task := -1
var _drawn := {}                 # what the worker drew: a piece's name -> its Image
var _root: Node2D
var _view: SubViewport
var _shown: Sprite2D
var _figure: Node3D
var _prop: Node3D
var _perch := Vector3.ZERO       # its place beside him, in his frame
var _prop_at := Vector2.INF      # where it is (this control's pixels), and how fast it goes
var _prop_goes := Vector2.ZERO
var _arms := {}                  # a side (-1, 1) -> its arm's turn from straight up (degrees), where he has one out
var _glow: Sprite2D
var _looks := {}                 # a face's row -> its texture
var _mat: ShaderMaterial
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _from_near := 1.0
var _to_near := 1.0
var _bow := Vector2.ZERO
var _t := 0.0
var _blink := 2.0
var _gaze := Vector2.ZERO
var _was := Vector2.ZERO
var _speed := Vector2.ZERO
var _placed := false
var _up := 0.0                   # how long the home screen has been up with him on it (s)
var _back := Vector2.ZERO        # where he comes back as he fades, and from where
var _back_from := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true


func _ready() -> void:
	_dice.randomize()
	_design = AppIcon.design_of(AppIcon.machine_seed())
	var design := _design
	var into := _drawn
	_task = WorkerThreadPool.add_task(func() -> void: _draw_pieces(design, into), false, "the home screen's ghost")


func _exit_tree() -> void:
	if _task >= 0:
		Workers.release(_task)
		_task = -1


static func _draw_pieces(design: Dictionary, into: Dictionary) -> void:
	for row: String in [String(design["eyes"]), "happy", "sleepy"]:
		into["eyes_" + row] = AppIcon.piece(design, "eyes", PIXELS, row)
	for row: String in [String(design["mouth"]), "o", "grin"]:
		into["mouth_" + row] = AppIcon.piece(design, "mouth", PIXELS, row)
	if String(design["prop"]) != "none":
		into["prop"] = AppIcon.piece(design, "prop", PIXELS)


func _stand() -> void:
	_root = Node2D.new()
	add_child(_root)
	var hue := Color.from_hsv(float(_design["hue"]), 0.5, 1.0)
	var fade := Gradient.new()
	fade.set_color(0, Color(hue, 0.22))
	fade.set_color(1, Color(hue, 0.0))
	var halo := GradientTexture2D.new()
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)
	halo.gradient = fade
	halo.width = 128
	halo.height = 128
	_glow = _sprite(halo)
	_glow.scale = Vector2.ONE * 1.55
	for k: String in _drawn:
		_looks[k] = ImageTexture.create_from_image(_drawn[k])
	_drawn.clear()
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.size = Vector2i.ONE * maxi(roundi(tall() * VIEW * FINE), 32)
	add_child(_view)
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.position = Vector3(0.0, 0.14, VIEW * 0.5 / tan(deg_to_rad(12.0)))
	cam.rotation.x = -atan(0.14 / cam.position.z)
	_view.add_child(cam)
	_figure = Node3D.new()
	_view.add_child(_figure)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var row: Dictionary = AppIcon.BODIES[_design["body"]]
	var cloth: Dictionary = SHEETS[_design["body"]]
	var h := float(_design["hue"])
	var sat := float(_design["saturation"])
	for k: Array in [["hem", cloth["hem"]], ["dome", cloth["dome"]], ["crown", cloth["crown"]], ["folds", cloth["folds"]],
			["fold_deep", cloth["deep"]], ["tail", cloth["tail"]], ["pale", Color.from_hsv(h, sat * 0.35, 1.0)],
			["deep", Color.from_hsv(h, sat, 0.97)], ["shade", Color.from_hsv(h, minf(sat + 0.35, 0.8), 0.42)],
			["shoulder", Vector2(float(row["shoulder"][0]), -float(row["shoulder"][1])) * 0.01]]:
		_mat.set_shader_parameter(String(k[0]), k[1])
	var body := MeshInstance3D.new()
	body.mesh = _cloth()
	body.material_override = _mat
	_figure.add_child(body)
	for arm: Array in (AppIcon.POSES[_design["pose"]] as Dictionary)["arms"]:
		_arms[int(arm[0])] = float(arm[1])
	if _looks.has("prop"):
		_prop = _solid(_looks["prop"])
		var free := float((AppIcon.POSES[_design["pose"]] as Dictionary)["free"])
		_perch = Vector3(float(row["perch"][0]) * (free if free != 0.0 else 1.0), -float(row["perch"][1]), 4.0) * 0.01
		_view.add_child(_prop)
	_shown = Sprite2D.new()
	_shown.texture = _view.get_texture()
	_shown.scale = Vector2.ONE * VIEW * 100.0 / float(_view.size.x)
	_root.add_child(_shown)
	at = _spot()
	_was = at
	_to = at
	_from = at
	_placed = true


## The sheet before it is hung: a grid round and down, shaped by its shader.
static func _cloth() -> ArrayMesh:
	const ROUND := 120
	const DOWN := 56
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in DOWN + 1:
		for i in ROUND + 1:
			var at := Vector2(float(i) / float(ROUND), float(j) / float(DOWN))
			uv.append(at)
			v.append(Vector3(sin(at.x * TAU) * 0.4, 0.45 - at.y * 0.9, cos(at.x * TAU) * 0.4))
	for j in DOWN:
		for i in ROUND:
			var a := j * (ROUND + 1) + i
			for k: int in [a, a + 1, a + ROUND + 1, a + 1, a + ROUND + 2, a + ROUND + 1]:
				idx.append(k)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	return mesh


## Picture [param tex] as a thing with a thickness: cut out of it again and again, one behind another, the front one brightest.
static func _solid(tex: Texture2D) -> Node3D:
	const LAYERS := 9
	var out := Node3D.new()
	for i in LAYERS:
		var cut := Sprite3D.new()
		cut.texture = tex
		cut.pixel_size = AppIcon.PIECE_FRAME * 0.01 / float(PIXELS)
		cut.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		cut.position.z = (float(i) - float(LAYERS - 1) * 0.5) * 0.008
		var light := 1.0 if i == LAYERS - 1 else 0.5
		cut.modulate = Color(light, light, light)
		out.add_child(cut)
	return out


## A picture in his own frame, about his middle.
func _sprite(tex: Texture2D) -> Sprite2D:
	var out := Sprite2D.new()
	out.texture = tex
	out.scale = Vector2.ONE * AppIcon.PIECE_FRAME / float(PIXELS)
	out.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_root.add_child(out)
	return out


## How tall he is near by (px).
func tall() -> float:
	return minf(size.y * TALL, tallest)


## A place in the air beside the notes for him to hang, whole; anywhere over the screen where they leave no room.
func _spot() -> Vector2:
	var r := tall() * 0.62
	var notes := _notes()
	var y := _dice.randf_range(size.y * 0.34, size.y * 0.78)
	var rooms: Array[Vector2] = []
	if notes.position.x > r * 2.0:
		rooms.append(Vector2(r, notes.position.x - r))
	if size.x - notes.end.x > r * 2.0:
		rooms.append(Vector2(notes.end.x + r, size.x - r))
	if rooms.is_empty():
		return Vector2(_dice.randf_range(r, maxf(size.x - r, r)), y)
	var room := rooms[_dice.randi_range(0, rooms.size() - 1)]
	return Vector2(_dice.randf_range(room.x, room.y), y)


func _notes() -> Rect2:
	if not keep_clear.is_valid():
		return Rect2(size * 0.5, Vector2.ZERO)
	var r: Rect2 = keep_clear.call()
	return Rect2(r.position - global_position, r.size)


## Begins [param what] ([constant DOES]).
func begin(what: String) -> void:
	doing = what
	since = 0.0
	var span: Array = DOES[what]["takes"]
	takes = _dice.randf_range(float(span[0]), float(span[1]))
	_from = at
	_from_near = near
	_to = at
	_to_near = 1.0
	_bow = Vector2.ZERO
	if what == "drift" or near < 0.7 and what != "far" and what != "fade":
		_to = _spot()
	elif what == "fade":
		var away := Vector2.from_angle(_dice.randf_range(-PI, 0.0)) * tall() * FADES_OVER
		_to = at + away
		_back = _spot()
		_back_from = _back + Vector2.from_angle(_dice.randf_range(0.0, TAU)) * tall() * FADES_OVER
	elif what == "far":
		_to = Vector2(_dice.randf_range(size.x * 0.15, size.x * 0.85), _dice.randf_range(size.y * 0.12, size.y * 0.45))
		_to_near = 0.0
	_bow = (_to - _from).orthogonal() * _dice.randf_range(-0.28, 0.28)


## What he does next, likelier the more it weighs and never the same twice.
func _choose() -> String:
	var all := 0.0
	for k: String in DOES:
		all += float(DOES[k]["weight"]) if k != doing else 0.0
	var pick := _dice.randf() * all
	for k: String in DOES:
		if k == doing:
			continue
		pick -= float(DOES[k]["weight"])
		if pick <= 0.0:
			return k
	return "hover"


func _process(delta: float) -> void:
	var here := is_visible_in_tree() and size.y >= 1.0
	if led:
		if here and not _placed:
			_stands()
		return
	if _view != null:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if here else SubViewport.UPDATE_DISABLED
	if not here:
		_up = 0.0
		seen = 0.0
		return
	if not _placed:
		_stands()
		return
	go(minf(delta, 0.1))


# Stood once the worker has drawn his pieces.
func _stands() -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_stand()


## Whether there is anything of him to lead yet: his face is drawn.
func ready_to_go() -> bool:
	return _placed


## Led: he is at [param to], [param how_near] (0 far off to 1), [param how_seen] of him there, [param u] of the way through what
## he is doing, [param delta] seconds on. He is drawn for his twins alone.
func lead(to: Vector2, how_near: float, how_seen: float, u: float, delta: float) -> void:
	_t += delta
	at = to
	near = how_near
	seen = how_seen
	_pose(delta, clampf(u, 0.0, 1.0), get_local_mouse_position())
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen > 0.0 else SubViewport.UPDATE_DISABLED
	_root.visible = false


## Another picture of him, to be put anywhere and told where he is ([method twin_told]).
func twin() -> Node2D:
	var out := Node2D.new()
	for of: Sprite2D in [_glow, _shown]:
		var s := Sprite2D.new()
		s.texture = of.texture
		s.scale = of.scale
		s.texture_filter = of.texture_filter
		out.add_child(s)
	return out


## Twin [param t] of him shown as he is now: [param by] takes his place to its parent's, [param tint] is the light he is in and
## [param glow] how much of his own glow there is.
func twin_told(t: Node2D, by: Transform2D, tint: Color, glow: float) -> void:
	t.transform = by * _root.transform
	t.modulate = Color(tint, _root.modulate.a)
	(t.get_child(0) as Sprite2D).self_modulate.a = glow


## He goes on by [param delta] seconds.
func go(delta: float) -> void:
	_t += delta
	_up += delta
	since += delta
	if since >= takes:
		begin(_choose())
	var u := clampf(since / takes, 0.0, 1.0)
	# there over the first of its time, however long he stays
	var over := minf(takes, 4.5 if doing == "far" else (1.6 if doing == "flee" else takes))
	var k := smoothstep(0.0, 1.0, clampf(since / over, 0.0, 1.0))
	at = _from.lerp(_to, k) + _bow * sin(PI * k)
	near = lerpf(_from_near, _to_near, k)
	seen = smoothstep(WAITS, WAITS + COMES, _up)
	if doing == "fade":
		seen *= _fading(u)
	# (whole on the screen, room over him for a loop)
	var edge := Vector2(tall() * 0.62, tall() * 0.75)
	at = at.clamp(edge, (size - edge).max(edge))
	var pointer := get_local_mouse_position()
	if near > 0.7 and seen > 0.5 and doing != "drift" and doing != "fade" and pointer.distance_to(at) < tall() * SHY \
		and Rect2(Vector2.ZERO, size).has_point(pointer):
		begin("drift")
		takes = 1.7
	_pose(delta, u, pointer)


## Going off along a curve as he fades and coming in along another somewhere else, [param u] of the way through: how much of him
## is seen.
func _fading(u: float) -> float:
	if u < BACK_FROM:
		var out := clampf(u / GONE_BY, 0.0, 1.0)
		at = _from.lerp(_to, smoothstep(0.0, 1.0, out)) + _bow * sin(PI * out)
		return 1.0 - smoothstep(0.1, 1.0, out)
	var back := (u - BACK_FROM) / (1.0 - BACK_FROM)
	at = _back_from.lerp(_back, smoothstep(0.0, 1.0, back)) + (_back - _back_from).orthogonal() * 0.28 * sin(PI * back)
	return smoothstep(0.0, 0.8, back)


func _pose(delta: float, u: float, pointer: Vector2) -> void:
	var big := tall() / 100.0 * lerpf(FAR, 1.0, near)
	var place := at + Vector2(sin(_t * 0.7) * 0.07, sin(_t * 1.6) * 0.09) * tall() * lerpf(0.4, 1.0, near)
	var turn := deg_to_rad(float(_design["tilt"])) + sin(_t * 0.9) * 0.04
	var yaw := -0.2 if _design["mirror"] else 0.2
	var awake := doing != "nap"
	match doing:
		"loop":
			var a := TAU * smoothstep(0.0, 1.0, u)
			place += Vector2(sin(a), cos(a) - 1.0) * tall() * 0.55
			turn -= a
		"spin":
			yaw += TAU * smoothstep(0.0, 1.0, u)
		"sing":
			turn += sin(_t * 5.2) * 0.09
			place.y -= absf(sin(_t * 5.2)) * tall() * 0.035
		"nap":
			place.y += tall() * 0.06 * smoothstep(0.0, 0.15, u)
			turn += 0.16 * smoothstep(0.0, 0.15, u) * smoothstep(1.0, 0.93, u)
	# (unseen he may be anywhere next: nothing of it is felt, and what floats beside him is there with him)
	if seen <= 0.0:
		_was = place
		_prop_at = Vector2.INF
		_prop_goes = Vector2.ZERO
	_speed = _speed.lerp((place - _was) / maxf(delta, 0.001), 1.0 - exp(-delta * 6.0))
	_was = place
	if doing != "loop":
		turn += clampf(_speed.x / maxf(tall(), 1.0) * 0.16, -0.4, 0.4)
	# (stretched a little the way he rises or falls)
	var stretch := clampf(-_speed.y / maxf(tall(), 1.0) * 0.05, -0.07, 0.07)
	_root.position = place
	_root.rotation = turn
	_root.scale = Vector2(1.0 - stretch, 1.0 + stretch) * big
	_root.modulate = Color(1.0, 1.0, 1.0, lerpf(0.5, 1.0, near) * seen)
	_root.visible = seen > 0.0
	# he looks where he goes, and at the pointer
	_figure.rotation = Vector3(_gaze.y * 0.28, yaw * (1.0 - absf(_gaze.x)) + _gaze.x * 0.38
		+ clampf(_speed.x / maxf(tall(), 1.0) * 0.35, -0.7, 0.7), 0.0)
	var left := Vector3(-_speed.x, _speed.y, 0.0) / maxf(tall(), 1.0) * 0.09
	_mat.set_shader_parameter("trail", _figure.basis.inverse() * left.limit_length(0.24))
	_mat.set_shader_parameter("phase", _t * (3.2 if awake else 1.4))
	var arms := Vector4.ZERO
	for side: int in _arms:
		var a: float = _arms[side]
		var up := signf(a) if a != 0.0 else 1.0
		a += sin(_t * 1.9 + float(side) * 1.3) * 6.0
		if doing == "sing":
			a -= up * (14.0 + 14.0 * sin(_t * 5.2 + float(side) * PI * 0.5))
		elif not awake:
			a = lerpf(a, up * 150.0, 0.7)
		arms = _with_arm(arms, side, 1.0, a)
	if doing == "wave":
		# (one who keeps his arms in puts one out for it)
		var which := 1 if _arms.is_empty() or _arms.has(1) else -1
		var out := 1.0 if _arms.has(which) else smoothstep(0.0, 0.15, u) * smoothstep(1.0, 0.85, u)
		arms = _with_arm(arms, which, out, float(which) * 42.0 + sin(_t * 11.0) * 20.0)
	_mat.set_shader_parameter("arms", arms)
	_face(delta, pointer, awake)
	if _prop != null:
		_follow(delta, place, turn, big)


## What floats beside him drawn after him, he now at [param place], turned [param turn] and [param big] times his frame.
func _follow(delta: float, place: Vector2, turn: float, big: float) -> void:
	var held := _figure.basis * _perch
	var home := place + (Vector2(held.x, -held.y) * 100.0 * big).rotated(turn)
	if not _prop_at.is_finite():
		_prop_at = home
	var left := delta
	while left > 0.0:
		var dt := minf(left, 1.0 / 60.0)
		_prop_goes += ((home - _prop_at) * PULL - _prop_goes * SETTLE) * dt
		_prop_at += _prop_goes * dt
		left -= dt
	var off := _prop_at - home
	var leash := STRAY * 100.0 * big
	if off.length() > leash:
		# (taut: it keeps none of the speed it was falling behind with)
		var out := off.normalized()
		off = out * leash
		_prop_goes -= out * maxf(_prop_goes.dot(out), 0.0)
	_prop_at = home + off
	off = off.rotated(-turn) / (100.0 * big)
	_prop.position = held + Vector3(off.x, -off.y, 0.0)
	var aside := Vector2(_prop.position.x, _prop.position.y).length()
	_prop.position.z += PASSES * smoothstep(OVER_HIM, OVER_HIM * 0.5, aside) * smoothstep(0.0, 0.2, off.length())
	# (it stands by itself: never turned over with him, only swung by how it goes)
	_prop.rotation = Vector3(0.0, sin(_t * 0.8) * 0.45, turn - clampf(_prop_goes.x / maxf(tall(), 1.0) * 0.12, -0.5, 0.5)
		- sin(_t * (5.2 if doing == "sing" else 1.3)) * (0.2 if doing == "sing" else 0.07))


static func _with_arm(arms: Vector4, side: int, out: float, turn: float) -> Vector4:
	var a := deg_to_rad(turn)
	return Vector4(out, a, arms.z, arms.w) if side < 0 else Vector4(arms.x, arms.y, out, a)


## His eyes blink, close and follow the pointer; his mouth opens as he sings.
func _face(delta: float, pointer: Vector2, awake: bool) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = _dice.randf_range(1.8, 5.5)
	var eyes := "eyes_" + String(_design["eyes"])
	if not awake:
		eyes = "eyes_sleepy"
	elif doing == "sing" or doing == "loop" or doing == "wave":
		eyes = "eyes_happy"
	_mat.set_shader_parameter("eyes", _looks[eyes])
	_mat.set_shader_parameter("lid", 0.12 if _blink < 0.0 and awake and eyes != "eyes_happy" else 1.0)
	var mouth := "mouth_" + String(_design["mouth"])
	if not awake:
		mouth = "mouth_o"
	elif doing == "sing":
		mouth = "mouth_grin" if sin(_t * 7.3) > 0.0 else "mouth_o"
	elif doing == "loop" or doing == "wave":
		mouth = "mouth_grin"
	_mat.set_shader_parameter("mouth", _looks[mouth])
	var to := (pointer - at) / maxf(size.x * 0.35, 1.0)
	_gaze = _gaze.lerp(to.limit_length(1.0) * (1.0 if awake else 0.0), 1.0 - exp(-delta * 5.0))
	var row: Dictionary = AppIcon.BODIES[_design["body"]]
	var aside := _gaze * Vector2(2.5, 2.5)
	_mat.set_shader_parameter("face", Vector4(aside.x, float(row["eyes"]) + aside.y, aside.x * 0.7,
		float(row["mouth"]) + aside.y * 0.7))
