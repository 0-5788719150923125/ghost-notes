extends FormatPart
class_name PicturesPart

## PicturesPart - the pictures over the whole frame a script's passages are read over (next/formats_as_data.md): a dispatch
## night's, a letter's flashbacks. Each faded in when it comes in ([method comes_in]), dissolving into the next or out after its
## passage's last word, moving its own way ([constant FramePictures.MOVES]), on a plate over the world dimmed with the black
## ([FramePictures.Plate]). Its passages are the script's (`{key, prompt, from, to, blend, acts, fwd, back}`, [method take]); each
## picture is the format's (its `picture(key)`, null for one not painted, which is not shown); the words' times and the black are
## the spine's ([SpineState]: [method SpineState.word_t0], [method SpineState.word_t1], [method SpineState.fade_at]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd, tests/legacy/bespoke/dispatch_seek_check.gd (the pictures over the desk),
## tests/legacy/bespoke/letter_check.gd (a letter's, dissolving into one another).

const FIELDS := {
	"stands": {"label": "Over the world", "type": "toggle", "default": false,
		"blurb": "It stands its plate over the world as it is mounted and shows its pictures each frame; else what uses it says where and when."},
	"word": {"label": "Word", "type": "seconds", "default": 0.52,
		"blurb": "How long a word is said, for how far a picture moves over its passage."},
}

## A passage read over a picture: its words from `from` to before `to`, whether it comes up over the one before it, how many acts
## are written before it, what is written before and after it in its silence (s), and its move.
class Passage:
	var key := ""
	var from := 0
	var to := 0
	var blend := false
	var acts := 0
	var fwd := 0.0
	var back := 0.0
	var grow := Vector2(1.04, 1.16)
	var way := Vector2.RIGHT
	var drift := 0.5


## The plate the pictures are drawn on, over the world.
var plate: FramePictures.Plate
## The passages read over a picture, each with its move ([method FramePictures.moves_of]).
var passages: Array[Passage] = []
## The words' times and the black as the spine has them ([SpineState]), taken once; null without a spine.
var spine_st: SpineState
var _stands := false
var _spans: Array = []
var _word := 0.52


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)


func mount(_st: SubViewport) -> void:
	_stands = bool(setting("stands"))
	if _stands:
		stand_plate(format)


func pose(t: float) -> void:
	if _stands:
		show(t)


## The plate stood on [param on], over what it holds so far.
func stand_plate(on: Node) -> void:
	plate = FramePictures.Plate.new()
	plate.material = ShaderMaterial.new()
	(plate.material as ShaderMaterial).shader = FramePictures.plate_shader()
	on.add_child(plate)


## The script's passages read over a picture ([param spans]), each moving as [param seed] has it.
func take(spans: Array, seed: int) -> void:
	_spans = spans
	reseed(seed)


## How each picture moves, drawn again from [param seed]: never when it is up.
func reseed(seed: int) -> void:
	_word = float(setting("word"))
	passages = []
	var moves := FramePictures.moves_of(_spans, seed)
	for i in _spans.size():
		var row: Dictionary = _spans[i]
		if String(row["kind"]) != "image":
			continue
		var p := Passage.new()
		p.key = String(row["key"])
		p.from = int(row["from"])
		p.to = int(row["to"])
		p.blend = bool(row.get("blend", false))
		p.acts = int(row.get("acts", 0))
		p.fwd = float(row.get("fwd", 0.0))
		p.back = float(row.get("back", 0.0))
		var move: Dictionary = moves[i]
		p.grow = move["grow"]
		p.way = move["way"]
		p.drift = float(move["drift"])
		passages.append(p)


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
func comes_in(p: Passage) -> float:
	var plan := format.held_plan()
	if _acts_changed(plan.acts):
		_index(plan.acts)
	var t := _t0(p.from) - FramePictures.FADE
	if p.from > 0:
		var prev1 := _t1(p.from - 1)
		t = prev1 + 0.1 + p.fwd
		if _t0(p.from) < INF:
			t = maxf(prev1 + 0.1, minf(t, _t0(p.from) - p.back))
	for i in range(mini(p.acts, _ix_after.size()) - 1, -1, -1):
		if _ix_after[i] != p.from:
			break
		t = maxf(t, plan.t0[i] + _ix_rest[i] / plan.sp[i] + 0.1)
	return t


var _ix_of: Variant = null               # the acts as [method comes_in] reads them ([method _index])
var _ix_after := PackedInt32Array()
var _ix_rest := PackedFloat32Array()


func _acts_changed(acts: Array) -> bool:
	return not is_same(acts, _ix_of) or acts.size() != _ix_after.size()


## Which word each act is written after and how long it rests.
func _index(acts: Array) -> void:
	_ix_of = acts
	_ix_after.resize(acts.size())
	_ix_rest.resize(acts.size())
	for i in acts.size():
		_ix_after[i] = int((acts[i] as Dictionary)["after"])
		_ix_rest[i] = float((acts[i] as Dictionary)["rest"])


## The pictures up at [param now] over the world, the plate dimmed with the black ([method pictures_at]).
func show(now: float) -> void:
	if plate == null:
		return
	var black := spine_st.fade_at(now) if spine_st != null else 0.0
	plate.modulate = Color(1.0 - black, 1.0 - black, 1.0 - black)
	var up := pictures_at(now)
	var was := plate.layers
	var drawn := up.size() == was.size()
	for i in up.size():
		drawn = drawn and up[i].same(was[i])
	if not drawn:
		plate.layers = up
		plate.queue_redraw()


## What the frame shows of the pictures at [param now], bottom first - each faded in when it comes in ([method comes_in]), over
## the world or over the picture before it (held whole under it until it is in), and out after its passage's last word unless the
## next comes up over it there; grown and drifted along its move ([constant FramePictures.MOVES]) by how far through its passage
## the words say it is. Only a picture there is a texture for is shown. Pure: a function of the words' times.
func pictures_at(now: float) -> Array[FramePictures.Up]:
	var out: Array[FramePictures.Up] = []
	var shown: Array[Passage] = []
	for p in passages:
		if p.to > p.from and picture(p.key) != null:
			shown.append(p)
	for i in shown.size():
		var p := shown[i]
		var nxt: Passage = shown[i + 1] if i + 1 < shown.size() else null
		var under := nxt != null and nxt.blend and nxt.from == p.to
		var t0 := comes_in(p)
		var t1 := comes_in(nxt) if under else _t1(p.to - 1) + 0.1
		if t0 == INF or now < t0 or (t1 < INF and now > t1 + FramePictures.FADE):
			continue
		var a := clampf((now - t0) / FramePictures.FADE, 0.0, 1.0)
		if not under and t1 < INF:
			a = minf(a, 1.0 - clampf((now - t1) / FramePictures.FADE, 0.0, 1.0))
		var u := clampf((now - t0) / maxf(float(p.to - p.from) * _word + FramePictures.FADE * 2.0, 1.0), 0.0, 1.0)
		var one := FramePictures.Up.new()
		one.key = p.key
		one.tex = picture(p.key)
		one.alpha = a * a * (3.0 - 2.0 * a)
		one.grow = lerpf(p.grow.x, p.grow.y, u)
		one.drift = p.way * lerpf(-p.drift, p.drift, u)
		out.append(one)
	return out


## What the document gives beside the words ([ScriptPart]): each picture's file (`pictures`).
func given(told: Dictionary, again: bool) -> void:
	if not again:
		load_pictures(told["pictures"] if told.get("pictures") is Dictionary else {})


## The script read ([method Format.part_took]): the passages read over a picture.
func took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	take(parsed.get("spans", []), seed)


# --- the pictures' files ([method load_pictures]) -------------------------------------------------------------------------------

var _paths := {}                      # a picture's key -> its file
var _pictures := PicturesRead.new(func(key: String) -> String: return String(_paths.get(key, "")))
var _of := ""                         # the files the pictures up (or on their way) are of ([method files_of])


## Every picture's file ([param paths]: key -> file), read on a worker in the app and put up as they land ([PicturesRead]: one not
## landed yet is not shown); in a render and a test, here as they are shown. The same files as are up, or on their way, are left
## as they are: a reading started again part way hands the same note over.
func load_pictures(paths: Dictionary) -> void:
	var of := files_of(paths)
	if of == _of:
		return
	_of = of
	_pictures.release()
	_pictures.forget()
	_paths = paths.duplicate()
	if not _waits():
		_pictures.warm(_paths.keys())


## Whether a picture is there as soon as it is asked for: in a render, a test, and out of any tree.
func _waits() -> bool:
	return format == null or not format.is_inside_tree() or ShowFeed.render_waits()


## What a set of picture files is: each one's key, its path and when it was last written (a picture painted again is another).
static func files_of(paths: Dictionary) -> String:
	var out := PackedStringArray()
	for key: Variant in paths:
		out.append("%s=%s@%d" % [key, paths[key], FileAccess.get_modified_time(String(paths[key]))])
	return "\n".join(out)


## A picture the script names, by its key: null for one not painted (or not landed yet).
func picture(key: String) -> Texture2D:
	return _pictures.texture_for(key, _waits())


## What has been read put up, whether or not it is asked for yet.
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_pictures.land()


func release() -> void:
	_pictures.release()
