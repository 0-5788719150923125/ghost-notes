extends SubViewport
class_name ShadersAhead

## ShadersAhead - what a 3D show is drawn with made ready as it is built, so the frame it first stands in does not stop the app.
##
## The engine readies a material's pipelines, and takes in every mesh made, only as some 3D view is drawn. With none drawn while a
## show is built on a worker, the first frame of it does all of that on the app's thread. This is a small view of nothing, shown
## to nobody, drawn while the stage it is for ([member stage]) draws no 3D.
##
## It also asks at once for the engine's second set of shader variants (the ones skin, wax and milk are lit by, [constant ASK]).
## They are off until a material first needs them, and are then loaded for every shader there is, in that frame. Asked for before
## a show's shaders load, each shader's are loaded with it, on the worker that loads it.
##
## And while nobody is at the app ([member resting]: the notes list is up, and its window is not the one in use, or no key or
## mouse has been touched for [constant STILL]) it loads the app's shaders, one at a time. A shader kept in the engine's cache is
## taken out of it on the app's thread, whoever asks, up to most of a second for a large one: never as the app has just come up,
## when whoever opened it is about to press something. A show opened before they are loaded loads its own. After them, every look
## the shows here have been drawn with ([LooksSeen]), which it takes note of at [constant LOOKS_AT] of each show.
##
## Use: one, made as the app starts and told the stage once there is one; an export needs none, since nobody waits on its frames.

## The least a material says to need that second set.
const ASK := "shader_type spatial;\nvoid fragment() { SSS_STRENGTH = 0.1; }\n"

## How many frames it is drawn for with no stage yet: enough to ask.
const ASKING := 4
const SHADERS := "res://shaders"
## Loaded before the others: what most shows are drawn with, and the longest to load.
const SOONEST := ["prop.gdshader", "table_top.gdshader", "table_textile.gdshader"]
## No key and no mouse for this long (s) and nobody is taken to be at the app; with its window not the one in use, [constant
## AWAY].
const STILL := 30.0
const AWAY := 4.0
## How long after it is first drawn a show is looked at (s): what it is made of comes in over its first minutes.
const LOOKS_AT: Array[float] = [8.0, 30.0, 90.0, 240.0]

## The stage whose shows it goes before.
var stage: SubViewport = null
## Whether it may load shaders now: nothing on the screen is moving.
var resting := false
## How long it waits: [constant STILL] and [constant AWAY], or a test's own.
var still_for := STILL
var away_for := AWAY

var _asked := 0
var _still := 0.0
var _left := PackedStringArray()
var _looks: Array[Dictionary] = []
var _kept: Array[Material] = []   # (a shader nobody holds is let go, and loaded again)
var _shown := 0.0   # how long the stage has drawn 3D, this time
var _looked := 0   # how many of [constant LOOKS_AT] it has been looked at


func _init() -> void:
	name = "ShadersAhead"
	_left = PackedStringArray(SOONEST)
	for file in ResourceLoader.list_directory(SHADERS):
		if file.ends_with(".gdshader") and not SOONEST.has(file):
			_left.append(file)
	_looks = LooksSeen.kept()
	size = Vector2i(16, 16)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var eye := Camera3D.new()
	add_child(eye)
	# (out of its sight: what it is made of is asked for all the same)
	var ask := MeshInstance3D.new()
	ask.mesh = BoxMesh.new()
	ask.position = Vector3(0.0, 0.0, 50.0)
	var made_of := ShaderMaterial.new()
	made_of.shader = Shader.new()
	made_of.shader.code = ASK
	ask.material_override = made_of
	add_child(ask)


func _enter_tree() -> void:
	# (the app's window is asked: a view of its own is sent none of the app's keys or mouse, so its `_input` is never called)
	get_tree().root.window_input.connect(_touched)


func _exit_tree() -> void:
	get_tree().root.window_input.disconnect(_touched)


func _touched(_event: InputEvent) -> void:
	_still = 0.0


## Whether every shader and every look is loaded.
func all_loaded() -> bool:
	return _left.is_empty() and _looks.is_empty()


func _process(delta: float) -> void:
	_asked = mini(_asked + 1, ASKING)
	var wanted := _asked < ASKING if stage == null else stage.get_camera_3d() == null
	var mode := SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
	if render_target_update_mode != mode:
		render_target_update_mode = mode
	# (a frame that loaded one is a long one: counted as a short one, or the next would follow it at once)
	_still += minf(delta, 0.05)
	if resting and _asked >= ASKING and _still >= (still_for if get_tree().root.has_focus() else away_for):
		if not _left.is_empty():
			var made_of := ShaderMaterial.new()
			made_of.shader = load(SHADERS.path_join(_left[0])) as Shader
			_left.remove_at(0)
			if made_of.shader != null:
				_ready_one(made_of)
		elif not _looks.is_empty():
			_ready_one(LooksSeen.material(_looks.pop_front()))
	var showing := stage != null and not wanted
	_shown = _shown + delta if showing else 0.0
	if not showing:
		_looked = 0
	elif _looked < LOOKS_AT.size() and _shown >= LOOKS_AT[_looked]:
		_looked += 1
		LooksSeen.remember(LooksSeen.of(stage))


## What [param made_of] is drawn by loaded by the renderer, not only read: it is, once the material is asked about.
func _ready_one(made_of: Material) -> void:
	if made_of == null:
		return
	made_of.get_rid()
	if made_of is ShaderMaterial:
		(made_of as ShaderMaterial).shader.get_shader_uniform_list()
	_kept.append(made_of)
