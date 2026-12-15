extends RefCounted
class_name Doll

## Doll - a paper doll as the stage reads it (next/animation_study.md): a character cut into pieces, each drawn apart and
## pegged at its joints to the body every doll shares ([DollBody]), as cut-out animation is made. Its folder is `doll/` in its
## puppet's on the `puppets` shelf ([method folder_of]): `doll.json` and its pieces' pictures.
##
## `doll.json`: `pieces` {name: {joint, drawings: {key: {image, pivot, axis}}, shown, sockets, at, layer, mirror}}. A piece named
## for its joint is that joint's own: `pivot` is where the joint is, `axis` a point along the way it runs (else the socket of
## the next joint along it), `sockets` where each joint that hangs from it is - in its own pixels. It is turned at rest so it runs
## the way the body says (body.json `rest`), so a pose is the same for every doll. A JOINT IS TWO ROUND CAPS: each piece ends
## in a round cap at its joint, drawn whole, so a turn never opens a gap whichever is drawn over (body.json `layer`). Any other
## piece rides a joint (`joint`), its pivot set at `at` on that joint's own piece: a mouth, eyes, a cloak, a held book. `mirror`
## names a piece whose drawings it takes flipped (a right hand from a left one). Each drawing is its own picture, pivot and
## axis (a hand relaxed, open, in a fist, pointing; a mouth shut or open), or nothing where its `image` is "" (a sticker riding
## the head shows no mouth while its own is shut); `shown` is the one at rest. A joint with no piece
## of its own where one hangs from it is where its child is (a neck not drawn apart). `cloak`: whether what its chest wears
## drapes over its arms, as its cutter measured.
##
## Read once and held ([method held], [method read_now]) as [PuppetRig] is: the pictures read, flipped and mipmapped on a
## worker, the app's thread making only their textures ([method texture]).
##
## Test: tests/stage/doll_puppet_check.gd.

const DIR := "doll"
const FILE := "doll.json"

var folder := ""
var stamp := -1
var data := {}
var error := ""
## Each piece as it is drawn: name -> {joint, layer, shown, drawings: {key: {image, rest}}}: `image` a key of [member images],
## `rest` what carries its picture's pixels to where they are at rest (the hips' joint at the origin).
var pieces := {}
## Where each joint is at rest, and each tip (`NAME_tip`, the far end of a piece no joint follows), for [method DollBody.angles].
var shape := {}
## Whether its clothes drape over its arms (a cloak: doll.json `cloak`), so its upper arms stay under them wherever its hands
## go ([method DollBody.layer_by]).
var cloak := false
## Its highest point and its lowest at rest (y).
var top := 0.0
var ground := 0.0
## Each picture read: key -> Image.
var images := {}
var _textures := {}

static var _held := {}               # folder -> Doll
static var _tasks := {}              # folder -> worker task id
static var _lock := Mutex.new()


## The folder of the doll named [param name]: `doll/` in its puppet's folder ([method PuppetRig.folder_of]).
static func folder_of(name: String) -> String:
	return PuppetRig.folder_of(name).path_join(DIR)


## The drawing the doll of [param name] is made from: its puppet's front as painted.
static func drawn_from(name: String) -> String:
	return PuppetRig.folder_of(name).path_join("front").path_join("painted.png")


## Whether a doll named [param name] has been cut.
static func exists(name: String) -> bool:
	return FileAccess.file_exists(folder_of(name).path_join(FILE))


## The doll [param name] as held, or null while it is not read yet (its reading begun on a worker, once); read again where its
## file changed.
static func held(name: String) -> Doll:
	var f := folder_of(name)
	_lock.lock()
	var d: Doll = _held.get(f)
	var busy := _tasks.has(f) and not WorkerThreadPool.is_task_completed(int(_tasks[f]))
	_lock.unlock()
	if d != null and d.stamp == _stamp_of(f):
		return d
	if not busy:
		var task := WorkerThreadPool.add_task(func() -> void: Doll.read_now(f), false, "doll")
		_lock.lock()
		_tasks[f] = task
		_lock.unlock()
	return null


## Whether doll [param name] is being read.
static func reading(name: String) -> bool:
	var f := folder_of(name)
	_lock.lock()
	var task := int(_tasks.get(f, -1))
	_lock.unlock()
	return task >= 0 and not WorkerThreadPool.is_task_completed(task)


## The doll [param name] (or the folder [param name] where it is a path to one) read here and held, waited for (a worker's, a
## render's).
static func read_now(name: String) -> Doll:
	var f := name if name.ends_with("/" + DIR) else folder_of(name)
	_lock.lock()
	var d0: Doll = _held.get(f)
	_lock.unlock()
	if d0 != null and d0.stamp == _stamp_of(f):
		return d0
	var d := Doll.new()
	d.folder = f
	d.stamp = _stamp_of(f)
	d._read()
	_lock.lock()
	_held[f] = d
	_lock.unlock()
	return d


## Whether it was read whole.
func ok() -> bool:
	return error.is_empty() and not pieces.is_empty()


## How tall it stands at rest (px of its pictures).
func height() -> float:
	return maxf(1.0, ground - top)


## The texture of picture [param key], made the first time (on the app's thread).
func texture(key: String) -> Texture2D:
	if not _textures.has(key) and images.has(key):
		_textures[key] = ImageTexture.create_from_image(images[key])
	return _textures.get(key)


## What the keys are made from of its body: `{doll, chin, shape}` - how far down its face ends, a share of its height from its
## top (its head's joint, where it meets the neck), and where its joints are at rest ([member shape]).
func body() -> Dictionary:
	var at: Dictionary = shape.get("at", {})
	var chin := (float((at["head"] as Vector2).y) - top) / height() if at.has("head") else 0.3
	return {"doll": true, "chin": snappedf(clampf(chin, 0.05, 1.0), 0.01), "shape": shape}


func _read() -> void:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(FILE)))
	if not (got is Dictionary) or not ((got as Dictionary).get("pieces") is Dictionary):
		error = "no doll at %s" % folder
		return
	data = got
	cloak = bool(data.get("cloak", false))
	var raw: Dictionary = data["pieces"]
	# each piece's drawings, a mirrored one's from its source flipped
	var drawn := {}
	for n: Variant in raw:
		var pd: Dictionary = raw[n]
		var src: Dictionary = raw.get(String(pd.get("mirror", "")), pd) if pd.has("mirror") else pd
		var flip := pd.has("mirror")
		var ds := {}
		for k: Variant in (src.get("drawings", {}) as Dictionary):
			var dd: Dictionary = (src["drawings"] as Dictionary)[k]
			var file := String(dd.get("image", ""))
			if file.is_empty():
				ds[String(k)] = {"image": "", "size": Vector2.ZERO, "pivot": Vector2.ZERO, "axis": Vector2.ZERO,
					"has_axis": false}
				continue
			var key := file + ("|flip" if flip else "")
			if not images.has(key):
				var path := folder.path_join(file)
				var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
				if img == null:
					error = "the doll's picture %s is missing" % file
					return
				img.convert(Image.FORMAT_RGBA8)
				if flip:
					img.flip_x()
				img.generate_mipmaps()
				images[key] = img
			var w := float((images[key] as Image).get_width())
			ds[String(k)] = {"image": key, "size": Vector2((images[key] as Image).get_size()),
				"pivot": _flipped(_v2(dd.get("pivot")), w, flip), "axis": _flipped(_v2(dd.get("axis", dd.get("pivot"))), w, flip),
				"has_axis": dd.has("axis")}
		if ds.is_empty():
			error = "the doll's piece %s has no drawing" % n
			return
		var shown := String(pd.get("shown", src.get("shown", ds.keys()[0])))
		var sw := float(((ds[shown] as Dictionary)["size"] as Vector2).x) if ds.has(shown) else 0.0
		var sockets := {}
		for k: Variant in (src.get("sockets", {}) as Dictionary):
			var where := _flipped(_v2((src["sockets"] as Dictionary)[k]), sw, flip)
			sockets[FigureBody.mirrored(String(k)) if flip else String(k)] = where
		var j := String(pd.get("joint", n))
		drawn[String(n)] = {"joint": j, "drawings": ds, "sockets": sockets, "shown": shown, "at": pd.get("at"),
			"layer": int(pd.get("layer", DollBody.joint(j, "layer", 0)))}
	_place(drawn)


# Where every joint is at rest and how each drawing is turned and set there, from [param drawn] (each piece's drawings, pivots,
# axes and sockets).
func _place(drawn: Dictionary) -> void:
	var at := {}
	var turn := {}                   # joint -> its own piece's shown drawing's turn at rest (radians)
	for j: String in DollBody.ORDER:
		if not drawn.has(j) or (drawn[j] as Dictionary).get("at") != null:
			continue
		var own: Dictionary = drawn[j]
		var shown: Dictionary = (own["drawings"] as Dictionary)[own["shown"]]
		# where it is: the hips at the origin; any other joint at the socket its nearest drawn parent keeps for it
		if j != "hips":
			var up := String(DollBody.joint(j, "parent", ""))
			while not up.is_empty() and not (drawn.has(up) and at.has(up)):
				up = String(DollBody.joint(up, "parent", ""))
			if up.is_empty() or not ((drawn[up]["sockets"] as Dictionary).has(j)):
				continue
			var ud: Dictionary = (drawn[up]["drawings"] as Dictionary)[drawn[up]["shown"]]
			var socket: Vector2 = (drawn[up]["sockets"] as Dictionary)[j]
			at[j] = (at[up] as Vector2) + (socket - (ud["pivot"] as Vector2)).rotated(float(turn[up]))
		else:
			at[j] = Vector2.ZERO
		var nxt := String(DollBody.joint(j, "next", ""))
		var aim: Vector2 = shown["axis"]
		if not bool(shown["has_axis"]) and (own["sockets"] as Dictionary).has(nxt):
			aim = (own["sockets"] as Dictionary)[nxt]
		turn[j] = deg_to_rad(float(DollBody.joint(j, "rest", 90.0))) - (aim - (shown["pivot"] as Vector2)).angle()
		if not (own["sockets"] as Dictionary).has(nxt) and aim != (shown["pivot"] as Vector2):
			at[j + "_tip"] = (at[j] as Vector2) + (aim - (shown["pivot"] as Vector2)).rotated(turn[j])
	# a joint not drawn apart, with one drawn hanging from it, is where that one is
	for j: String in DollBody.ORDER:
		if at.has(j):
			continue
		for k: String in DollBody.ORDER:
			if at.has(k) and String(DollBody.joint(k, "parent", "")) == j:
				at[j] = at[k]
				break
	shape = {"at": at}
	top = INF
	ground = -INF
	for n: Variant in drawn:
		var pd: Dictionary = drawn[n]
		var j := String(pd["joint"])
		if not at.has(j) or not turn.has(j) and pd.get("at") == null:
			continue
		var ds := {}
		for k: Variant in (pd["drawings"] as Dictionary):
			var dd: Dictionary = (pd["drawings"] as Dictionary)[k]
			var rest: Transform2D
			if pd.get("at") == null:
				# its own joint's piece, turned so it runs the body's way: each drawing by its own axis, or the shown one's
				var aim: Vector2 = dd["axis"] if bool(dd["has_axis"]) else Vector2.ZERO
				var t: float = turn[j]
				if bool(dd["has_axis"]):
					t = deg_to_rad(float(DollBody.joint(j, "rest", 90.0))) - (aim - (dd["pivot"] as Vector2)).angle()
				rest = Transform2D(0.0, at[j]) * Transform2D(t, Vector2.ZERO) * Transform2D(0.0, -(dd["pivot"] as Vector2))
			else:
				# riding the joint: its pivot at `at` on the joint's own piece as that one is set at rest
				if not drawn.has(j) or not turn.has(j):
					continue
				var jd: Dictionary = (drawn[j]["drawings"] as Dictionary)[drawn[j]["shown"]]
				rest = Transform2D(0.0, at[j]) * Transform2D(turn[j], Vector2.ZERO) \
					* Transform2D(0.0, _v2(pd["at"]) - (jd["pivot"] as Vector2)) * Transform2D(0.0, -(dd["pivot"] as Vector2))
			ds[k] = {"image": dd["image"], "rest": rest}
			if String(k) == String(pd["shown"]) and not String(dd["image"]).is_empty():
				var sz: Vector2 = dd["size"]
				for c: Vector2 in [Vector2.ZERO, Vector2(sz.x, 0.0), sz, Vector2(0.0, sz.y)]:
					var q := rest * c
					top = minf(top, q.y)
					ground = maxf(ground, q.y)
		if not ds.is_empty():
			pieces[n] = {"joint": j, "layer": pd["layer"], "shown": pd["shown"], "drawings": ds}
	if pieces.is_empty():
		error = "the doll at %s has no piece pegged to the body" % folder


static func _stamp_of(f: String) -> int:
	var file := f.path_join(FILE)
	return int(FileAccess.get_modified_time(file)) if FileAccess.file_exists(file) else -1


static func _v2(a: Variant) -> Vector2:
	return Vector2(float((a as Array)[0]), float((a as Array)[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO


static func _flipped(p: Vector2, w: float, flip: bool) -> Vector2:
	return Vector2(w - p.x, p.y) if flip else p
