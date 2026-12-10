extends RefCounted
class_name PoseBank

## PoseBank - a character's key poses as the stage reads them (next/animation_study.md): a painting of it whole in each pose, held
## until the next as a TV cartoon holds a drawing ([PoseMaker] has them painted, rig.py `poses` cuts them). Its folder is `poses/`
## in its puppet's ([method folder_of]): `bank.json`, a picture per pose (`cels/`), its head as painted apart (`head.png`) and
## what changes on it as stickers - its mouth open and wide, its eyes shut.
##
## `bank.json`: `tall` the height of it standing in a cel's pixels; `cels` {pose: {image, sway, scale, ground, head, face: {at,
## scale, turn, fits, stickers}}} - where its feet are, and where its head's `anchor` lands on that painting, how big and turned
## (radians) the head is there, whether it was found there at all (a hand over its mouth: no stickers then), and each sticker laid
## on that painting's own features ({name: [ox, oy, xx, xy, yx, yy]}, its corner and axes on the cel; a sticker it lacks is not
## laid there); `face` {anchor, stickers: {name: {image, at}}} - each sticker's corner on the head as painted apart.
##
## THE MOUTHS ARE PAINTED ON EACH VIEW'S OWN HEAD ([constant MOUTHS], [PoseMaker]): a sheet with a row for each view the bank's
## cels are seen from, its head as cut repeated across the row, each copy painted with one mouth or with its eyes shut. Their
## stickers are named `<view>/mouth_<shape>` and `<view>/eyes_shut`, laid on every cel of that view; a cel's `mouths` names the
## sticker of each shape it has, its `eyes` the one that shuts its eyes ([method _read]). A view a close is painted in has its
## face's expressions ([constant FACES], `<view>/face_<key>`) and where its eyes look ([constant LOOKS], `<view>/look_<key>`)
## painted on its head too, as large as the close's: a cel's `faces` and `looks` name them.
##
## WHAT BLOWS: a cel's `sway` names its wind mask beside it (rig.py `sway_mask`: gray, 0 on the body, the head and what it
## carries, 1 well off it), read with the paintings; a cel with none is drawn as it always was ([CelPuppet]).
##
## A CLOSE ([method FigureBody.frame_of] `waist`) is painted larger than its body ([member cels] `scale` past 1), so laid where
## the body stands it puts its head where the body's head is: its ground is read from its head, its view's standing cel's feet
## below it as far as they are below that cel's head ([method _grounded]) - the feet its guide projects lie off its close
## camera's middle, foreshortened, and would put the head low.
##
## Read once and held ([method held], [method read_now]) as [Doll] is: the pictures read and mipmapped on a worker, the app's
## thread making only their textures ([method texture]).
##
## Test: tests/stage/cel_puppet_check.gd.

const DIR := "poses"
const FILE := "bank.json"
## The mouths a drawn face speaks in, each the shape of a few sounds ([Visemes] `drawn`): `rest` is the mouth as its pose was
## painted. What the painter is told of each is rules/cartoon/poses.md's `mouth_<key>`.
const MOUTHS := {
	"rest": {"label": "Rest", "blurb": "the mouth as the pose was painted, between words"},
	"closed": {"label": "Closed", "blurb": "the lips pressed together: P, B, M"},
	"teeth": {"label": "Teeth", "blurb": "the teeth together, the lips parted and drawn back: S, T, K, EE and most consonants"},
	"open": {"label": "Open", "blurb": "the mouth half open: EH, UH, the middle vowels"},
	"wide": {"label": "Wide", "blurb": "the jaw dropped, the mouth wide open: AH"},
	"round": {"label": "Round", "blurb": "the lips rounded and pushed out: OH, OO, W, SH, R"},
	"fv": {"label": "F V", "blurb": "the lower lip tucked under the upper teeth: F, V"},
}
## What a mouth sheet's eyes column is, beside its mouths: the eyes shut, the mouth at rest.
const EYES_SHUT := "eyes_shut"
## The expressions a close's face is painted in, beside the face as its pose was painted (`rest`): what moves is its eyes and
## brows, and its mouth where the expression shapes it at rest. What the painter is told of each is rules/cartoon/poses.md's
## `face_<key>`.
const FACES := {
	"rest": {"label": "At rest", "blurb": "the face as the pose was painted: calm, attentive"},
	"pleased": {"label": "Pleased", "blurb": "a small closed smile, the eyes softened: content, agreeing, a little proud"},
	"grin": {"label": "Grinning",
		"blurb": "a wide grin, the cheeks up and the eyes narrowed by it: delighted, laughing, mischief"},
	"annoyed": {"label": "Annoyed", "blurb": "the brows down and drawn together, the mouth a flat line: irritated, impatient"},
	"worried": {"label": "Worried",
		"blurb": "the brows up in the middle, the mouth tight and turned down a little: anxious, unsure"},
	"surprised": {"label": "Surprised",
		"blurb": "the brows high, the eyes wide open, the mouth a little open: startled, caught out"},
	"smug": {"label": "Smug", "blurb": "one corner of the mouth up, the lids half down: pleased with itself, knowing better"},
	"unimpressed": {"label": "Unimpressed", "blurb": "the lids lowered flat, the brows level, the mouth flat: deadpan, unmoved"},
	"sad": {"label": "Sad", "blurb": "the brows up in the middle, the lids heavy, the mouth's corners down: let down, sorry"},
}
## Where a close's eyes look, beside where its pose painted them (toward whoever it faces): what the painter is told of each is
## rules/cartoon/poses.md's `look_<key>`.
const LOOKS := {
	"aside": {"label": "Aside",
		"blurb": "the eyes turned away from who it faces, toward the viewer's side: avoiding, glancing off"},
	"down": {"label": "Down", "blurb": "the eyes lowered: at something in its hands or on the ground, shy, ashamed, reading"},
	"up": {"label": "Up", "blurb": "the eyes raised: thinking, remembering, or rolled at what was said"},
}
## The poses shown, in turn, where one asked for has no painting.
const INSTEAD := ["stand", "easy"]
## The most larger than its body a close is painted.
const SCALE_MOST := 8.0
## The body poses that gesture as they talk, whose close is the one that gestures where the bank has it ([method close_of]).
const TALKING := ["explain", "explain_both", "point", "shrug", "fist"]
## How many rows of a painting its outline is read along ([method outline]).
const OUTLINE_ROWS := 40

var folder := ""
var stamp := -1
var error := ""
## Its height standing, in a cel's pixels.
var tall := 1.0
## Each pose painted: name -> {image (a key of [member images]), sway (its wind mask's key, "" for none), scale (how much
## smaller than [member tall] says it is drawn: seen from farther back to fit its cell; past 1 for a close, seen from nearer),
## ground: Vector2, face: {at: Vector2, scale, turn, fits, laid: {sticker: Transform2D from its pixels to the cel's}, or no
## `laid` where the bank says only where the head is; mouths: {shape: sticker} its view's painted mouths laid on it, eyes: the
## sticker that shuts its eyes, faces: {expression: sticker}, looks: {look: sticker}}}.
var cels := {}
## Each sticker: name -> {image, at: Vector2 (its corner on the head)}; and the head's middle, which a cel's face `at` is.
var stickers := {}
var anchor := Vector2.ZERO
## How far down its face ends standing, a share of its height from its top.
var chin := 0.3
## Each picture read: key -> Image.
var images := {}
var _textures := {}
var _outlines := {}

static var _held := {}               # folder -> PoseBank
static var _tasks := {}              # folder -> worker task id
static var _lock := Mutex.new()


## The folder of [param name]'s key poses: `poses/` in its puppet's folder ([method PuppetRig.folder_of]).
static func folder_of(name: String) -> String:
	return PuppetRig.folder_of(name).path_join(DIR)


## Whether [param name]'s key poses have been cut.
static func exists(name: String) -> bool:
	return FileAccess.file_exists(folder_of(name).path_join(FILE))


## [param name]'s key poses as held, or null while they are not read yet (read on a worker, once); read again where the bank
## changed.
static func held(name: String) -> PoseBank:
	var f := folder_of(name)
	_lock.lock()
	var b: PoseBank = _held.get(f)
	var busy := _tasks.has(f) and not WorkerThreadPool.is_task_completed(int(_tasks[f]))
	_lock.unlock()
	if b != null and b.stamp == _stamp_of(f):
		return b
	if not busy:
		var task := WorkerThreadPool.add_task(func() -> void: PoseBank.read_now(f), false, "poses")
		_lock.lock()
		_tasks[f] = task
		_lock.unlock()
	return null


## Whether [param name]'s key poses are being read.
static func reading(name: String) -> bool:
	var f := folder_of(name)
	_lock.lock()
	var task := int(_tasks.get(f, -1))
	_lock.unlock()
	return task >= 0 and not WorkerThreadPool.is_task_completed(task)


## [param name]'s key poses (or the folder [param name] where it is a path to one) read here and held, waited for (a worker's,
## a render's).
static func read_now(name: String) -> PoseBank:
	var f := name if name.ends_with("/" + DIR) else folder_of(name)
	_lock.lock()
	var b0: PoseBank = _held.get(f)
	_lock.unlock()
	if b0 != null and b0.stamp == _stamp_of(f):
		return b0
	var b := PoseBank.new()
	b.folder = f
	b.stamp = _stamp_of(f)
	b._read()
	_lock.lock()
	_held[f] = b
	_lock.unlock()
	return b


## Whether it was read whole.
func ok() -> bool:
	return error.is_empty() and not cels.is_empty()


## The pose painted that is shown for [param pose]: itself, else standing in its view (a kit paints its other views standing),
## else that pose in the first view, else the first of [constant INSTEAD] it has, else any.
func shown(pose: String) -> String:
	if cels.has(pose):
		return pose
	var standing := FigureBody.key_of(INSTEAD[0], FigureBody.view_of(pose))
	if FigureBody.view_of(pose) != FigureBody.FIRST_VIEW and cels.has(standing):
		return standing
	if cels.has(FigureBody.pose_of(pose)):
		return FigureBody.pose_of(pose)
	for p: String in INSTEAD:
		if cels.has(p):
			return p
	return String(cels.keys()[0]) if not cels.is_empty() else ""


## The texture of picture [param key], made the first time (on the app's thread).
func texture(key: String) -> Texture2D:
	if not _textures.has(key) and images.has(key):
		_textures[key] = ImageTexture.create_from_image(images[key])
	return _textures.get(key)


## The outline of picture [param image] (a key of [member images]), in its own pixels: a point down each side of what is painted
## on each of [constant OUTLINE_ROWS] rows, and across its top - read once from a small copy of it, and held.
func outline(image: String) -> PackedVector2Array:
	if _outlines.has(image):
		return _outlines[image]
	var out := PackedVector2Array()
	var img: Image = images.get(image)
	if img != null and img.get_height() > 0:
		var small := img.duplicate() as Image
		if small.is_compressed():
			small.decompress()
		var sh := OUTLINE_ROWS
		var sw := maxi(2, int(float(img.get_width()) * float(sh) / float(img.get_height())))
		small.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
		var back := Vector2(float(img.get_width()) / float(sw), float(img.get_height()) / float(sh))
		for y in sh:
			var l := -1
			var r := -1
			for x in sw:
				if small.get_pixel(x, y).a > 0.5:
					l = x if l < 0 else l
					r = x
			if l >= 0:
				out.append(Vector2(l + 0.5, y + 0.5) * back)
				if r != l:
					out.append(Vector2(r + 0.5, y + 0.5) * back)
		for x in range(0, sw, maxi(1, sw / 10)):
			for y in sh:
				if small.get_pixel(x, y).a > 0.5:
					out.append(Vector2(x + 0.5, y + 0.5) * back)
					break
	_outlines[image] = out
	return out


func _read() -> void:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(FILE)))
	if not (got is Dictionary) or not ((got as Dictionary).get("cels") is Dictionary):
		error = "no key poses at %s" % folder
		return
	var data: Dictionary = got
	tall = maxf(1.0, float(data.get("tall", 1.0)))
	for n: Variant in (data["cels"] as Dictionary):
		var c: Dictionary = (data["cels"] as Dictionary)[n]
		var key := _image(String(c.get("image", "")))
		if key.is_empty():
			return
		var f: Dictionary = c.get("face", {})
		var face := {"at": _v2(f.get("at")), "scale": float(f.get("scale", 1.0)), "turn": float(f.get("turn", 0.0)),
			"fits": bool(f.get("fits", false))}
		if f.get("stickers") is Dictionary:
			var laid := {}
			for s: Variant in (f["stickers"] as Dictionary):
				var a: Variant = (f["stickers"] as Dictionary)[s]
				if a is Array and (a as Array).size() == 6:
					laid[String(s)] = Transform2D(Vector2(float(a[2]), float(a[3])), Vector2(float(a[4]), float(a[5])),
						Vector2(float(a[0]), float(a[1])))
			face["laid"] = laid
			face["mouths"] = mouths_of(laid)
			face["faces"] = named_of(laid, "face_", FACES)
			face["looks"] = named_of(laid, "look_", LOOKS)
			face["eyes"] = EYES_SHUT
			for name: String in laid:
				if name.get_slice("/", 1) == EYES_SHUT:
					face["eyes"] = name
		cels[String(n)] = {"image": key, "ground": _v2(c.get("ground")), "face": face, "head": c.get("head", {}),
			"scale": clampf(float(c.get("scale", 1.0)), 0.1, SCALE_MOST), "sway": _mask(String(c.get("sway", "")))}
	_grounded()
	var face: Dictionary = data.get("face", {})
	anchor = _v2(face.get("anchor"))
	for n: Variant in (face.get("stickers", {}) as Dictionary):
		var s: Dictionary = (face["stickers"] as Dictionary)[n]
		var key := _image(String(s.get("image", "")))
		if key.is_empty():
			return
		stickers[String(n)] = {"image": key, "at": _v2(s.get("at"))}
	var stand: Dictionary = cels.get(shown("stand"), {})
	var head: Dictionary = stand.get("head", {})
	if head.get("at") is Array:
		var top := (stand["ground"] as Vector2).y - tall
		var chin_y := float((head["at"] as Array)[1]) + float(head.get("size", 0.0)) * 0.45
		chin = snappedf(clampf((chin_y - top) / tall, 0.05, 1.0), 0.01)


# Each close's ground put from its head: its view's standing cel's feet below it, as far below in the bank's units as they are
# below that cel's head. A close whose view has no standing cel with a head, or that has none itself, keeps its own.
func _grounded() -> void:
	for n: String in cels:
		var c: Dictionary = cels[n]
		if float(c["scale"]) <= 1.0 or not ((c["head"] as Dictionary).get("at") is Array):
			continue
		var body: Dictionary = cels.get(FigureBody.key_of("stand", FigureBody.view_of(n)), cels.get("stand", {}))
		if body.is_empty() or not ((body["head"] as Dictionary).get("at") is Array):
			continue
		var down := ((body["ground"] as Vector2) - _v2((body["head"] as Dictionary)["at"])) / float(body["scale"])
		c["ground"] = _v2((c["head"] as Dictionary)["at"]) + down * float(c["scale"])


## The painted mouths among the stickers laid on a cel ([param laid]'s keys, `<view>/mouth_<shape>`): {shape: sticker}.
static func mouths_of(laid: Dictionary) -> Dictionary:
	var out := {}
	for name: String in laid:
		var own := name.get_slice("/", 1)
		if name.contains("/") and own.begins_with("mouth_") and MOUTHS.has(own.trim_prefix("mouth_")):
			out[own.trim_prefix("mouth_")] = name
	return out


## The stickers among those laid on a cel ([param laid]'s keys, `<view>/<prefix><key>`) whose key is a row of [param rows]:
## {key: sticker}.
static func named_of(laid: Dictionary, prefix: String, rows: Dictionary) -> Dictionary:
	var out := {}
	for name: String in laid:
		var own := name.get_slice("/", 1)
		if name.contains("/") and own.begins_with(prefix) and rows.has(own.trim_prefix(prefix)):
			out[own.trim_prefix(prefix)] = name
	return out


## The close painted for body pose [param pose] (a key, its view after an `@`) where the bank has one: the pose's own close
## (`bust_<pose>`, a row of data/figures/poses.json) where it has that, else for a pose that gestures as it talks its close
## explaining, else its close at rest, in the pose's own view; "" where it has none.
func close_of(pose: String) -> String:
	var view := FigureBody.view_of(pose)
	var talks := FigureBody.pose_of(pose) in TALKING
	var own := "bust_" + FigureBody.pose_of(pose)
	for q: String in ([own] if FigureBody.POSES.has(own) else []) + (["bust_talk", "bust"] if talks else ["bust"]):
		var key := FigureBody.key_of(q, view)
		if cels.has(key):
			return key
	return ""


# Picture [param file] of its folder read and mipmapped: its key, or "" (and [member error]) where it is missing.
func _image(file: String) -> String:
	if images.has(file):
		return file
	var path := folder.path_join(file)
	var img := Image.load_from_file(path) if not file.is_empty() and FileAccess.file_exists(path) else null
	if img == null:
		error = "the key poses' picture %s is missing" % file
		return ""
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	images[file] = img
	return file


# Wind mask [param file] of its folder read and mipmapped, gray: its key, or "" where it names none or it is missing (the cel is
# drawn as it always was).
func _mask(file: String) -> String:
	if file.is_empty() or images.has(file):
		return file
	var path := folder.path_join(file)
	var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if img == null or img.is_empty():
		return ""
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	images[file] = img
	return file


static func _stamp_of(f: String) -> int:
	var file := f.path_join(FILE)
	return int(FileAccess.get_modified_time(file)) if FileAccess.file_exists(file) else -1


static func _v2(a: Variant) -> Vector2:
	return Vector2(float((a as Array)[0]), float((a as Array)[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO
