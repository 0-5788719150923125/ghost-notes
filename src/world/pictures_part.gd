extends FormatPart
class_name PicturesPart

## PicturesPart - the pictures over the whole frame a script's passages are read over (next/formats_as_data.md): a dispatch
## night's, a letter's flashbacks. Each faded in when it comes in ([method comes_in]), dissolving into the next or out after its
## passage's last word, moving its own way ([constant FramePictures.MOVES]), on a plate over the world dimmed with the black
## ([FramePictures.Plate]). Its passages are the script's (`{key, prompt, from, to, blend, acts, fwd, back}`, [method take]); each
## picture is the format's (its `picture(key)`, null for one not painted, which is not shown); the words' times and the black are
## the spine's ([SpineState]: [method SpineState.word_t0], [method SpineState.word_t1], [method SpineState.fade_at]).
##
## Test: tests/dispatch/dispatch_check.gd, tests/dispatch/dispatch_seek_check.gd (the pictures over the desk),
## tests/world/letter_check.gd (a letter's, dissolving into one another).

const FIELDS := {
	"word": {"label": "Word", "type": "number", "default": 0.52,
		"blurb": "How long a word is said, for how far a picture moves over its passage (seconds)."},
}

## The plate the pictures are drawn on, over the world.
var plate: FramePictures.Plate
## The passages read over a picture, each with its move ([method FramePictures.moves_of]).
var spans: Array = []
## The words' times and the black as the spine has them ([SpineState]), taken once; null without a spine.
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)


## The plate stood on [param on], over what it holds so far.
func stand_plate(on: Node) -> void:
	plate = FramePictures.Plate.new()
	plate.material = ShaderMaterial.new()
	(plate.material as ShaderMaterial).shader = FramePictures.plate_shader()
	on.add_child(plate)


## The script's passages [param passages], each moving as [param seed] has it.
func take(passages: Array, seed: int) -> void:
	spans = passages
	reseed(seed)


## How each picture moves, drawn again from [param seed]: never when it is up.
func reseed(seed: int) -> void:
	var moves := FramePictures.moves_of(spans, seed)
	for i in spans.size():
		(spans[i] as Dictionary).erase("move")
		if not (moves[i] as Dictionary).is_empty():
			(spans[i] as Dictionary)["move"] = moves[i]


func on_stage_resized(size: Vector2) -> void:
	super.on_stage_resized(size)
	if plate != null:
		plate.queue_redraw()


## Whether a picture covers the frame now: its words are captioned.
func frame_covered() -> bool:
	return plate != null and FramePictures.cover_of(plate.layers) >= 0.5


func _t0(si: int) -> float:
	return spine_st.word_t0(si) if spine_st != null else INF


func _t1(si: int) -> float:
	return spine_st.word_t1(si) if spine_st != null else INF


## When a picture over the whole screen comes in: where it is written in its silence - after the word before its passage by what
## is written before it there (`fwd`: a hesitation, the rests of the actions; INF for one that comes in only back from its first
## word), back from its passage's first word by what is written after it once that word is heard (`back`), never before the word
## before it ended - and never before what the world does ahead of it in that silence is done (the actions written before it).
## INF while one of those is not placed yet.
func comes_in(sp: Dictionary) -> float:
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0s: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sps: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var from := int(sp["from"])
	var t := _t0(from) - FramePictures.FADE
	if from > 0:
		var prev1 := _t1(from - 1)
		t = prev1 + 0.1 + float(sp.get("fwd", 0.0))
		if _t0(from) < INF:
			t = maxf(prev1 + 0.1, minf(t, _t0(from) - float(sp.get("back", 0.0))))
	for i in range(mini(int(sp.get("acts", 0)), acts.size()) - 1, -1, -1):
		var a: Dictionary = acts[i]
		if int(a["after"]) != from:
			break
		t = maxf(t, t0s[i] + float(a["rest"]) / sps[i] + 0.1)
	return t


## The pictures up at [param now] over the world, the plate dimmed with the black ([method pictures_at]).
func show(now: float) -> void:
	if plate == null:
		return
	var black := spine_st.fade_at(now) if spine_st != null else 0.0
	plate.modulate = Color(1.0 - black, 1.0 - black, 1.0 - black)
	var layers: Array = []
	for p: Variant in pictures_at(now):
		var l: Dictionary = p
		l["tex"] = picture(String(l["key"]))
		l.erase("key")
		layers.append(l)
	if layers != plate.layers:
		plate.layers = layers
		plate.queue_redraw()


## What the frame shows of the pictures at [param now], bottom first: each `{key, alpha, grow, drift}` - faded in when it comes in
## ([method comes_in]), over the world or over the picture before it (held whole under it until it is in), and out after its
## passage's last word unless the next comes up over it there; grown and drifted along its move ([constant FramePictures.MOVES])
## by how far through its passage the words say it is. Only a picture there is a texture for is shown. Pure: a function of the
## words' times.
func pictures_at(now: float) -> Array:
	var out: Array = []
	var shown: Array = []
	for s: Variant in spans:
		var sp: Dictionary = s
		if picture(String(sp["key"])) != null and int(sp["to"]) > int(sp["from"]):
			shown.append(sp)
	for i in shown.size():
		var sp: Dictionary = shown[i]
		var from := int(sp["from"])
		var to := int(sp["to"])
		var nxt: Dictionary = shown[i + 1] if i + 1 < shown.size() else {}
		var under := not nxt.is_empty() and bool(nxt.get("blend", false)) and int(nxt["from"]) == to
		var t0 := comes_in(sp)
		var t1 := comes_in(nxt) if under else _t1(to - 1) + 0.1
		if t0 == INF or now < t0 or (t1 < INF and now > t1 + FramePictures.FADE):
			continue
		var a := clampf((now - t0) / FramePictures.FADE, 0.0, 1.0)
		if not under and t1 < INF:
			a = minf(a, 1.0 - clampf((now - t1) / FramePictures.FADE, 0.0, 1.0))
		var u := clampf((now - t0) / maxf(float(to - from) * float(setting("word")) + FramePictures.FADE * 2.0, 1.0), 0.0, 1.0)
		var mv: Dictionary = sp.get("move", {"grow": Vector2(1.04, 1.16), "way": Vector2.RIGHT, "drift": 0.5})
		var grow: Vector2 = mv["grow"]
		out.append({"key": String(sp["key"]), "alpha": a * a * (3.0 - 2.0 * a), "grow": lerpf(grow.x, grow.y, u),
			"drift": (mv["way"] as Vector2) * lerpf(-float(mv["drift"]), float(mv["drift"]), u)})
	return out


## The script read ([method Format.part_took]): the passages read over a picture.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	take(parsed.get("spans", []), seed)


# --- the pictures' files ([method load_pictures]) -------------------------------------------------------------------------------

## The pictures decoded at once in a test running in the tree, as in the app (a test that times what a worker holds back).
static var away_in_tests := false

var _textures := {}                   # a picture's key -> its texture
var _task := -1                       # ...the files' decoding, on a worker
var _decoded := {}                    # ...what it decoded, waiting to be made textures
var _of := ""                         # the files the pictures up (or on their way) are of ([method files_of])


## Every picture's file ([param paths]: key -> file), decoded on a worker in the app and put up as they land (a picture not landed
## yet is not shown); in a render and a test, here. The same files as are up, or on their way, are left as they are: a reading
## started again part way hands the same note over, and decoding thirty pictures is a second of a worker each time.
func load_pictures(paths: Dictionary) -> void:
	var of := files_of(paths)
	if of == _of:
		return
	_of = of
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_textures = {}
	_decoded = {}
	if paths.is_empty():
		return
	if format != null and format.is_inside_tree() and (away_in_tests or not ShowFeed.render_waits()):
		_task = WorkerThreadPool.add_task(_decode.bind(paths.duplicate()), false, "the pictures over the frame")
		return
	_decode(paths)
	_land()


## What a set of picture files is: each one's key, its path and when it was last written (a picture painted again is another).
static func files_of(paths: Dictionary) -> String:
	var out := PackedStringArray()
	for key: Variant in paths:
		out.append("%s=%s@%d" % [key, paths[key], FileAccess.get_modified_time(String(paths[key]))])
	return "\n".join(out)


func _decode(paths: Dictionary) -> void:
	var out := {}
	for key: Variant in paths:
		var img := Image.load_from_file(String(paths[key]))
		if img == null or img.is_empty():
			continue
		img.generate_mipmaps()
		out[String(key)] = img
	_decoded = out


func _land() -> void:
	for key: Variant in _decoded:
		_textures[key] = ImageTexture.create_from_image(_decoded[key])
	_decoded = {}


## A picture the script names, by its key: null for one not painted (or not landed yet).
func picture(key: String) -> Texture2D:
	return _textures.get(key)


## What the worker decoded, put up once it is done.
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_land()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
