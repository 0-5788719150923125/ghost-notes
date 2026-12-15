extends RefCounted
class_name CutoutShow

## CutoutShow - a story told in stills of cut-out drawings, shown: each a still ACTION SHOT - a painted SET, seen from one of
## its ANGLES, with the cast's POSES and the story's THINGS laid on it ([CutoutWords]) where [StillStaging] stands them - as a
## comic or a manga cuts from panel to panel. A page CUTS to the next: nobody slides, bounces or breathes, and a pose is simply
## the next drawing; only a page that asks for it (`glide`) has the camera move to it across the same backdrop. A page is pushed
## in slowly while it is up, and its effects mark its moment. A pure function of show time and when each page came up ([method
## pose_at]): a render, a scrub and a live reading see the same page.
##
## A PAGE WITH NOBODY CLOSE IS A SCENE, AND ITS TALK IS COVERED ([Coverage]): the camera goes close on whoever of its cast says a
## line, and back to the whole page, as the words heard say ([member speech]); in a portrait frame, too narrow to show a group, on
## every turn by one of its cast (singles). Each character's mouth opens and shuts with the words of the voice that is theirs
## ([method drawing_of]): a player's own, and the first of `people`'s for everyone else, whose mouth moves only while the camera
## is close on them.
##
## BODIES HOLD, FACES ACT: a body shows the drawing its page gives it until an acting beat names another ([Acting]: for one
## standing in a page as itself, [method CutoutWords.moving]), each a painting of its bank. What the voices make of it
## ([CartoonMotion]) is its face's: its mouth on the voice by shape, a little ahead of the sound, its blinks, where a listener's
## eyes go and the look up before a slow answer; a beat's expression and look land on its word. Everyone on the page turns to
## whoever spoke last, who turns to the rest, but at an angle that stands its cast apart. A page seen from a `travel` angle walks
## everyone in it, in one rank, through a walk's drawings while its backdrop, repeated mirrored, passes behind them: the ground
## under their feet at their pace, what stands behind it slower ([method wrap_at]). The talk's closes go from the waist to the
## head and shoulders to the eyes alone ([method Coverage.sizes]), an extreme close turned off level toward where they look, a
## page that says `tilt` turned too. A book that says `ink` is shown held to black, white and flat color
## (shaders/sticker_ink.gdshader). Someone in `shadow` is drawn overtaken by something dark ([member CelPuppet.shadowed]); one
## with no bank, darkened.
##
## A book is data: `{people, sets, angles, cast, poses, things, pages, acting, ink}`, its pictures files of a folder (`set_N.png`,
## `angle_N.png`, `model_N.png`, `pose_N.png`, `thing_N.png`, a character's bank named by `poses_N.json`). Drawn in a viewport of
## its own ([member viewport]) the size of the show's frame. Built on a worker ([method build]): its pictures read there, its
## nodes made off the tree, every page laid out once. Test: tests/world/sticker_book_check.gd.

## How a page is shown: the `shown` of a staging's row ([constant StillStaging.SCHEMA]).
const SHOWN := {
	"long_side": {"type": "count", "default": 1920, "blurb": "The frame's longer side (pixels)."},
	"glide": {"type": "number", "min": 0.01, "max": 20.0, "default": 0.6,
		"blurb": "How long a page that glides takes to its framing (seconds)."},
	"face_tall": {"type": "number", "min": 0.01, "max": 3.0, "default": 0.9,
		"blurb": "How much of the frame's height a face fills, bottom-aligned..."},
	"face_lean": {"type": "fraction", "default": 0.14,
		"blurb": "...and how far off the middle it leans toward where they stand."},
	"dutch": {"type": "number", "min": 0.0, "max": 45.0, "default": 6.0,
		"blurb": "How far off level an extreme close is turned (degrees)."},
	"blink": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.12, "blurb": "How long a blink is shut (seconds)..."},
	"blink_every": {"type": "pair", "min": 0.1, "max": 600.0, "default": [2.8, 5.2],
		"blurb": "...every so often, each their own, between these (seconds)."},
	"walk": {"type": "record", "default": {}, "blurb": "A page seen from a `travel` angle.", "fields": {
		"hold": {"type": "number", "min": 0.01, "max": 10.0, "default": 0.32,
			"blurb": "How long each drawing of a walk is held, two drawings a step (seconds)."},
		"stride": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.36,
			"blurb": "How far a step carries a walker, a share of their standing height."},
		"far": {"type": "fraction", "default": 0.35,
			"blurb": "How fast what stands behind the ground passes, against the ground under their feet."},
		"apart": {"type": "number", "min": 0.0, "max": 10.0, "default": 0.37,
			"blurb": "How far apart in a walk two of its people step (seconds)."}}},
	"behind": {"type": "text", "default": "#0d0b0a", "blurb": "The color behind everything."},
	"dark": {"type": "text", "default": "#383845", "blurb": "What a set is shaded by where its page says `dark`."},
	"shadowed": {"type": "text", "default": "#17171a", "blurb": "What one in shadow with no bank is shaded by."},
	"ink": {"type": "text", "default": "#120f0d", "blurb": "The color of what is drawn over a page."},
	"tints": {"type": "map", "of": {"type": "text"}, "default": {}, "blurb": "What each effect that tints a page shades it by."},
	"lines": {"type": "record", "default": {}, "blurb": "The lines rushing in.", "fields": {
		"count": {"type": "count", "default": 84, "blurb": "How many."},
		"from": {"type": "fraction", "default": 0.28, "blurb": "From how far in, a share of the frame's diagonal."},
		"rate": {"type": "number", "min": 0.1, "max": 120.0, "default": 12.0,
			"blurb": "How often they are drawn again (times a second)."}}},
	"burst": {"type": "number", "min": 0.0, "max": 5.0, "default": 0.34,
		"blurb": "The burst's size, a share of the frame's height."},
	"shake": {"type": "fraction", "default": 0.022, "blurb": "How far the shake goes, a share of the frame's height."},
	"puffs": {"type": "count", "default": 11, "blurb": "How many puffs an explosion has."}}
const INK_SHADER := "res://shaders/sticker_ink.gdshader"
const WRAP_SHADER := "res://shaders/sticker_wrap.gdshader"

## Where its casts stand and how its pages are framed.
var staging: StillStaging
var book := {}
var dir := ""
var aspect := 16.0 / 9.0
var viewport: SubViewport
## Who says what when, from the words heard ([PlayedTop] hands it): what a scene's camera covers and every mouth follows. Null
## leaves every page as laid out and every mouth shut.
var speech: Speech = null
## How far the show's clock runs ahead of the words' own (s): a reading started again partway in.
var heard_offset := 0.0
## The episode's seed, which each set's air is planned from ([SetAir]) as the book is built.
var seed := 0

var _backdrops := {}             # "K" (a set, 0 up, from its first angle) or "K:angle" -> {tex, size: Vector2, aspect}
var _airs := {}                  # set (0 up) -> the air its people's hair and cloth move in ([SetAir])
var _stickers := {}              # "model:K", "pose:K", "thing:K" -> {tex, used: Rect2, size: Vector2}
var _banks := {}                 # character (0 up) -> its PoseBank, where the night's `poses:K` says which ([PoseMaker])
var _layouts: Array[StickerStill] = []   # per page: [method _lay_out]
var _base: Node2D
var _new: _Layer
var _face: Sprite2D              # a close page's face, in the frame's pixels
var _front: _Front
var _tint: CanvasModulate
var _flash: ColorRect
var _gm := ""                    # the voice of the one running the game ([method Speech.key_of]): everyone not at the table
var _players := {}               # the voices of the others at the table, each their own character's
var _cover := {}                 # page (0 up) -> its coverage ([method _shot_of]), made again as its times or the lines change
var _on := ""                    # the member the frame is close on now, whose mouth a voice not their own moves
var _on_size := ""               # how close: medium, close or extreme, "" for a shot of the whole
var _words: Array = []           # the words and phones heard, as [method heard] was last handed them
var _phones: Array = []
var _moving := {}                # each character drawn from a bank: its keys' name -> true ([CartoonMotion])
var _keys: CartoonKeys = null    # the motion its people move in as the words go, made on a worker
var _keys_box := {}
var _keys_task := -1
var _keys_n := -1                # how many words the keys were made from
var _wrap: ShaderMaterial = null # a travelling page's backdrop
## How a page is shown ([constant SHOWN]).
var shown := {}
var _walk_hold := 1.0
var _walk_stride := 0.0
var _walk_apart := 0.0
var _blink := 0.0
var _blink_every := Vector2.ONE
var _dark := Color.WHITE
var _shadowed := Color.WHITE
var _ink := Color.BLACK
var _roll := 0.0                 # how far the frame is turned now (radians)


func _init(game: Dictionary, folder: String, stage: StillStaging) -> void:
	book = game
	dir = folder
	staging = stage
	aspect = stage.aspect
	shown = stage.row["shown"]
	_walk_hold = float(shown["walk"]["hold"])
	_walk_stride = float(shown["walk"]["stride"])
	_walk_apart = float(shown["walk"]["apart"])
	_blink = float(shown["blink"])
	_blink_every = Vector2(float(shown["blink_every"][0]), float(shown["blink_every"][1]))
	_dark = Color(String(shown["dark"]))
	_shadowed = Color(String(shown["shadowed"]))
	_ink = Color(String(shown["ink"]))
	# ...as gathered (a PackedStringArray) or read back from its file (an Array)
	var people: Variant = game.get("people", [])
	if people is Array or people is PackedStringArray:
		for k: int in (people as Array).size() if people is Array else (people as PackedStringArray).size():
			if k == 0:
				_gm = Speech.key_of(String(people[k]))
			else:
				_players[Speech.key_of(String(people[k]))] = true


## Whether [param game] tells its story in sticker pages.
static func composed(game: Dictionary) -> bool:
	return not (game.get("sets", []) as Array).is_empty()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _keys_task >= 0:
		Workers.release(_keys_task)


## The words heard so far, `[{text, t0, t1, speaker}]`, and their phones, on the words' own clock ([member heard_offset]
## behind the show's): what its people's motion is made from, again on a worker whenever more are heard.
func heard(words: Array, phones: Array) -> void:
	_words = words
	_phones = phones


# --- building

## Its pictures read and every page laid out, its viewport and nodes made - on the worker that builds the table, off the tree.
func build() -> void:
	for i in (book.get("sets", []) as Array).size():
		_backdrops[str(i)] = _backdrop("set_%d.png" % (i + 1))
		var air := Registry.key_in(CutoutWords.AIRS, ((book["sets"] as Array)[i] as Dictionary).get("air"), CutoutWords.AIR)
		_airs[i] = SetAir.of(CutoutWords.AIRS[air], seed, i)
	var angles: Array = book.get("angles", [])
	for i in angles.size():
		var a: Dictionary = angles[i]
		var k := _set_index(String(a.get("set", "")))
		var b := _backdrop("angle_%d.png" % (i + 1))
		if b["tex"] != null:
			_backdrops["%d:%s" % [k, String(a.get("angle", ""))]] = b
	for kind: Variant in ["model", "pose", "thing"]:
		var list: Array = book.get({"model": "cast", "pose": "poses", "thing": "things"}[kind], [])
		for i in list.size():
			var img := _image("%s_%d.png" % [kind, i + 1])
			if img == null:
				continue
			var used := Rect2(img.get_used_rect())
			if used.size.y < 2.0:
				continue
			_stickers["%s:%d" % [kind, i + 1]] = {"tex": ImageTexture.create_from_image(img), "used": used,
				"size": Vector2(img.get_size())}
	# ...each character's poses from its bank, where the night says which: its paintings' textures made here, never on the app's
	# thread as a pose first shows
	for i in (book.get("cast", []) as Array).size():
		var rec_path := dir.path_join("poses_%d.json" % (i + 1))
		var rec: Variant = JSON.parse_string(FileAccess.get_file_as_string(rec_path)) \
			if not dir.is_empty() and FileAccess.file_exists(rec_path) else null
		if not (rec is Dictionary):
			continue
		var bank := PoseBank.read_now(String((rec as Dictionary).get("bank", "")))
		if not bank.ok():
			continue
		for key: Variant in bank.images:
			bank.texture(String(key))
		_banks[i] = bank
		_moving[Speech.key_of(String(((book["cast"] as Array)[i] as Dictionary).get("name", "")))] = true
	var before := {}
	for p: Dictionary in book.get("pages", []):
		var k := _set_index(String(p.get("set", "")))
		# ...an angle never painted stands on the set's first
		var key := "%d:%s" % [k, String(p.get("angle", ""))]
		if not _backdrops.has(key):
			key = str(k)
		var wide := float((_backdrops.get(key, {"aspect": 1.5}) as Dictionary)["aspect"])
		var l := staging.lay(p, wide, before.get(key), _tall_of, _member, _walk_apart)
		l.set = k
		l.backdrop = key
		_layouts.append(l)
		before[key] = l
	_make_nodes()


func _image(file: String) -> Image:
	var path := dir.path_join(file)
	if dir.is_empty() or not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	img.generate_mipmaps()
	return img


func _read(file: String) -> ImageTexture:
	var img := _image(file)
	return ImageTexture.create_from_image(img) if img != null else null


## A backdrop's picture and size, read from [param file] (`{tex: null}` and a 3:2 size where it is not painted yet).
func _backdrop(file: String) -> Dictionary:
	var tex := _read(file)
	var size := Vector2(tex.get_width(), tex.get_height()) if tex != null else Vector2(1536, 1024)
	return {"tex": tex, "size": size, "aspect": size.x / maxf(size.y, 1.0)}


func _make_nodes() -> void:
	viewport = SubViewport.new()
	viewport.name = "CutoutShow"
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size = pixels()
	_tint = CanvasModulate.new()
	viewport.add_child(_tint)
	var back := ColorRect.new()
	back.color = Color(String(shown["behind"]))
	back.size = Vector2(viewport.size)
	viewport.add_child(back)
	_base = Node2D.new()
	viewport.add_child(_base)
	_new = _Layer.new(self)
	_base.add_child(_new)
	_face = Sprite2D.new()
	_face.centered = false
	_face.visible = false
	_base.add_child(_face)
	_front = _Front.new(self)
	_base.add_child(_front)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(viewport.size)
	viewport.add_child(_flash)
	# ...held to ink over everything drawn under it, where the game's look says so
	if book.get("ink") is bool and bool(book["ink"]):
		var over := CanvasLayer.new()
		over.layer = 10
		var ink := ColorRect.new()
		ink.size = Vector2(viewport.size)
		ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load(INK_SHADER)
		ink.material = m
		over.add_child(ink)
		viewport.add_child(over)
	_wrap = ShaderMaterial.new()
	_wrap.shader = load(WRAP_SHADER)


## The frame's size in pixels, its longer side `long_side`.
func pixels() -> Vector2i:
	var long := int(shown["long_side"])
	return Vector2i(long, roundi(long / aspect)) if aspect >= 1.0 else Vector2i(roundi(long * aspect), long)


## Its viewport drawn only while a page shows: [param on].
func show(on: bool) -> void:
	if viewport != null:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


# How tall the one of a page's cast listed as [param c] stands (centimeters).
func _tall_of(c: Dictionary) -> float:
	return _height_in(book.get("cast", []), String(c.get("who", "")))


# How tall the one named [param name] in [param list] is (centimeters), a person's usual height where it does not say.
func _height_in(list: Array, name: String) -> float:
	var i := _index(list, name)
	var usual := float(staging.row["person_cm"])
	return float((list[i] as Dictionary).get("height", usual)) if i >= 0 else usual


# One of a page's cast made ready to lay ([method StillStaging.lay]'s `made`): its drawing's size at the middle depth (set units),
# its standing height and depth, [param unsaid_depth] where the page says none; null where it has no drawing. One on a [param
# level] stands at the middle depth whatever the page says.
func _member(c: Dictionary, unsaid_depth: float, person: float, angle: String, level: bool) -> StickerMember:
	var thing := c.has("thing")
	var name := String(c.get("thing" if thing else "who", ""))
	var list_key := "things" if thing else "cast"
	var i := _index(book.get(list_key, []), name)
	if i < 0:
		return null
	var pose := String(c.get("pose", "stand"))
	var depth0 := 1.0 if level else staging.depth_of(String(c.get("depth", "")), unsaid_depth)
	var stand := staging.stands(_height_in(book[list_key], name), person, depth0)
	var walks := bool((CutoutWords.ANGLES[angle] as Dictionary).get("travel", false))
	var own0 := not thing and _players.has(Speech.key_of(name))
	# ...a character with a bank: its painting of the pose in the view the page sees it from (else the nearest it has), drawn by
	# its puppet with its face's stickers
	if not thing and _banks.has(i):
		var bank: PoseBank = _banks[i]
		var view := CutoutWords.view_on(angle, c.get("view"))
		var cel := bank.shown(FigureBody.key_of(String(CutoutWords.WALK[0]) if walks else pose, view))
		if not cel.is_empty():
			var c0: Dictionary = bank.cels[cel]
			var img: Image = bank.images[String(c0["image"])]
			var g: Vector2 = c0["ground"]
			var k := stand / maxf(bank.tall, 1.0) / float(c0.get("scale", 1.0))
			var head: Dictionary = c0.get("head", {})
			var w := maxf(float(img.get_width()), 1.0)
			var at: Variant = head.get("at")
			# ...where its face was found on the painting, where it was: the stand-in's head may be elsewhere on it
			var found: Dictionary = c0.get("face", {})
			var fits := bool(found.get("fits", false)) and found.get("at") is Vector2
			if fits:
				at = [(found["at"] as Vector2).x, (found["at"] as Vector2).y]
			var drawn := StickerMember.new()
			drawn.key = "who:" + name.to_lower()
			drawn.cel = cel
			drawn.bank = i
			drawn.h = g.y * k
			drawn.w = float(img.get_width()) * k
			drawn.gx = g.x / w
			drawn.stand = stand
			drawn.depth = depth0
			drawn.turned = true
			drawn.facing = String(c.get("facing", ""))
			drawn.voice = Speech.key_of(name) if own0 else _gm
			drawn.own = own0
			drawn.view = view
			drawn.walks = walks
			drawn.shadow = c.get("shadow") is bool and bool(c["shadow"])
			drawn.moves = not walks and view == FigureBody.FIRST_VIEW and CutoutWords.moving(pose)
			drawn.mkey = Speech.key_of(name)
			drawn.head = Vector2(float(at[0]) / w, float(at[1]) / maxf(g.y, 1.0)) if at is Array and (at as Array).size() >= 2 \
				else Vector2(-1, -1)
			drawn.eyes = fits
			return drawn
	var sticker := "thing:%d" % (i + 1) if thing else _pose_sticker(name, pose, i)
	if not _stickers.has(sticker):
		return null
	var used: Rect2 = (_stickers[sticker] as Dictionary)["used"]
	var h := stand * (1.0 if thing else CutoutWords.tall(pose))
	var face := not thing and CutoutWords.close(pose)
	var out := StickerMember.new()
	out.key = ("thing:" if thing else "who:") + name.to_lower()
	out.sticker = sticker
	out.h = h
	out.w = h * used.size.x / maxf(used.size.y, 1.0)
	out.stand = stand
	out.depth = depth0
	out.turned = not thing and CutoutWords.turned(pose)
	out.face = face
	out.thing = thing
	out.facing = String(c.get("facing", ""))
	out.speak = _speak_sticker(name, pose, sticker)
	out.voice = "" if thing else (Speech.key_of(name) if own0 else _gm)
	out.own = own0
	out.shadow = not thing and c.get("shadow") is bool and bool(c["shadow"])
	return out


## The sticker [param name] talks in, standing in [param pose] as [param sticker]: their model with its mouth open ([constant
## CutoutWords.SPEAK]) where they stand at ease and it is drawn, else "" (the mouth stays as it was drawn).
func _speak_sticker(name: String, pose: String, sticker: String) -> String:
	if pose != "stand" or not sticker.begins_with("model:"):
		return ""
	var poses: Array = book.get("poses", [])
	for q in poses.size():
		var d: Dictionary = poses[q]
		if String(d.get("who", "")).to_lower() == name.to_lower() and String(d.get("pose", "")) == CutoutWords.SPEAK \
			and _stickers.has("pose:%d" % (q + 1)):
			return "pose:%d" % (q + 1)
	return ""


## The sticker of [param name]'s [param pose] (character [param i], 0 up): its own drawing, else its model where the pose is not
## drawn.
func _pose_sticker(name: String, pose: String, i: int) -> String:
	if pose != "stand":
		var poses: Array = book.get("poses", [])
		for q in poses.size():
			var d: Dictionary = poses[q]
			if String(d.get("who", "")).to_lower() == name.to_lower() and String(d.get("pose", "")) == pose \
				and _stickers.has("pose:%d" % (q + 1)):
				return "pose:%d" % (q + 1)
	return "model:%d" % (i + 1)


func _set_index(name: String) -> int:
	return maxi(_index(book.get("sets", []), name), 0)


static func _index(list: Variant, name: String) -> int:
	if not (list is Array):
		return -1
	for i in (list as Array).size():
		if (list[i] is Dictionary) and String((list[i] as Dictionary).get("name", "")).to_lower() == name.to_lower():
			return i
	return -1


## Page [param i]'s layout (0 up), null for none.
func layout(i: int) -> StickerStill:
	return _layouts[i] if i >= 0 and i < _layouts.size() else null


# --- the page at a moment

## The book at show time [param t]: page [param i] (0 up) up since [param at] and going at [param going] (INF where it is not
## known yet), come straight after page [param p] (-1 where the book came up from the table) which was up since [param p_at].
## Every node is set from these and the words heard ([member speech]) alone.
func pose_at(t: float, i: int, at: float, p: int, p_at: float, going := INF) -> void:
	var l := layout(i)
	if l == null or viewport == null:
		return
	var px := Vector2(viewport.size)
	var since := t - at
	var fx: Array = l.fx
	var prev := layout(p)
	_refresh_keys()
	var shot := _shot_of(i, l, at, going, t)
	var frame := _pushed(l, since)
	_on = _close_key(l)
	var size := l.shot if not _on.is_empty() else ""
	if not String(shot[0]).is_empty():
		# ...close on whoever of the scene is talking, cut to and pushed in slowly from the cut, as close as its turn says - or
		# travelled to from the shot before, as its frame was when the travel began
		size = String(shot[2])
		frame = _close_frame(l, String(shot[0]), size, t - float(shot[1]))
		if bool(shot[3]) and t - float(shot[1]) < Coverage.PAN_TAKES:
			frame = _lerp_rect(_close_frame(l, String(shot[4]), String(shot[5]), float(shot[1]) - float(shot[6])), frame,
				Hands.smooth((t - float(shot[1])) / Coverage.PAN_TAKES))
		_on = String(shot[0])
	# ...a cut, unless the page glides to its framing across the backdrop the page before stood on
	elif fx.has("glide") and prev != null and String(prev.backdrop) == l.backdrop and since < float(shown["glide"]):
		frame = _lerp_rect(_pushed(prev, at - p_at), frame, Hands.smooth(since / float(shown["glide"])))
	_on_size = size if not _on.is_empty() else ""
	# ...turned off level: a page that says so, or an extreme close, toward where its one looks
	_roll = 0.0
	if fx.has("tilt"):
		_roll = deg_to_rad(CutoutWords.TILT) * (1.0 if i % 2 == 0 else -1.0)
	elif size == "extreme":
		var on := l.member(_on)
		_roll = deg_to_rad(float(shown["dutch"])) * (-1.0 if on != null and bool(flip_of(l, on, t)) else 1.0)
	_new.lay(l, frame, px, since, t)
	_pose_face(l, frame, px)
	_pose_fx(l, frame, px, since, t)


## Page layout [param l]'s close on its member keyed [param key] (two joined by [constant Coverage.BOTH] for a two-shot), as close
## as [param size], [param since] seconds after it was cut to: pushed in toward its subject, unless the page is held still.
func _close_frame(l: StickerStill, key: String, size: String, since: float) -> Rect2:
	if not l.closes.has(key):
		l.closes[key] = {"medium": staging.frame_both(l, key.split(Coverage.BOTH, false))}
	var sized: Dictionary = l.closes[key]
	var close: Array = sized.get(size, sized["medium"])
	return staging.pushed(close[0], close[1], l.fx.has("still"), since)


# Page layout [param l]'s frame [param since] seconds after it came up: pushed in toward its subject, unless it is held still.
func _pushed(l: StickerStill, since: float) -> Rect2:
	return staging.pushed(l.frame, l.subject, l.fx.has("still"), since)


## Whom page [param i] (laid out as [param l], up from [param at] to [param going]) is close on at show time [param t] as its talk
## is covered ([Coverage]): `[member key, since, size, travels, the key, size and since of the shot before]`, "" for the page as
## laid out - always so for a page close on someone already, and with no words heard. Its shots are made again only when the
## page's times or the lines heard change.
func _shot_of(i: int, l: StickerStill, at: float, going: float, t: float) -> Array:
	if speech == null or not l.close.is_empty() or l.closes.is_empty():
		return ["", at, "", false]
	var lines := speech.lines()
	var off := heard_offset
	var c: Dictionary = _cover.get(i, {})
	if c.is_empty() or float(c["at"]) != at or float(c["going"]) != going or int(c["n"]) != lines.size() \
			or float(c["off"]) != off:
		var shown := PackedStringArray()
		var key_of := {}
		for d: StickerMember in l.members:
			if d.own and l.closes.has(d.key):
				shown.append(d.voice)
				key_of[d.voice] = d.key
		# ...on the words' own clock
		var shots := Coverage.shots(shown, lines, at - off, going - off, aspect < 1.0, l.apart)
		var sizes := Coverage.sizes(shots, lines, l.apart)
		# ...a cast standing apart is seen as close as its page asks, where it asks
		if l.apart and CutoutWords.SHOTS.has(l.shot):
			sizes = sizes.map(func(_s: Variant) -> String: return l.shot)
		c = {"at": at, "going": going, "n": lines.size(), "off": off, "key_of": key_of, "shots": shots, "sizes": sizes}
		_cover[i] = c
	var shots: Array = c["shots"]
	var j := Coverage.at(shots, t - off)
	var key_of := func(k: int) -> String:
		var keys := PackedStringArray()
		for who: String in String((shots[k] as Dictionary)["on"]).split(Coverage.BOTH, false):
			keys.append(String((c["key_of"] as Dictionary).get(who, "")))
		return Coverage.BOTH.join(keys) if not keys.has("") else ""
	var s: Dictionary = shots[j]
	var pan := bool(s.get("pan", false)) and j > 0 and not String(key_of.call(j - 1)).is_empty()
	return [key_of.call(j), float(s["at"]) + off, String((c["sizes"] as Array)[j]), pan, key_of.call(j - 1) if pan else "",
		String((c["sizes"] as Array)[j - 1]) if pan else "", float((shots[j - 1] as Dictionary)["at"]) + off if pan else 0.0]


## The painting member [param d] of page layout [param l] shows at show time [param t]: a walk's drawing where it walks (each one
## a step apart), the pose an acting beat holds it in while one does ([Acting]), else its own.
func cel_at(d: StickerMember, t: float) -> String:
	var bank := bank_of(d.bank)
	if bank == null:
		return d.cel
	var view := d.view
	if d.walks:
		var n := CutoutWords.WALK.size()
		var step := posmod(int(floorf((t + d.phase) / _walk_hold)), n)
		return bank.shown(FigureBody.key_of(String(CutoutWords.WALK[step]), view))
	if d.moves and _keys != null:
		var pose := _keys.pose_of(d.mkey, t - heard_offset)
		if FigureBody.POSES.has(pose):
			return bank.shown(pose)
	return d.cel


## The expression member [param d]'s face is in at show time [param t] ([constant PoseBank.FACES]), and where its eyes look ("" at
## whoever it faces): its keys' ([CartoonMotion], an acting track over it) in any pose but a walk, else as its drawing was
## painted.
func face_at(d: StickerMember, t: float) -> String:
	return _keys.choice_of(d.mkey, "face", t - heard_offset) if _keys != null and not d.walks else "rest"


func look_at(d: StickerMember, t: float) -> String:
	return _keys.choice_of(d.mkey, "look", t - heard_offset) if _keys != null and not d.walks else ""


## The painting member [param d] shows with the frame close on it, alone and from its waist up or nearer - or always on a page
## whose cast stands [param apart], whoever the frame is on, so nobody changes drawings as the camera travels: its close for the
## pose it holds ([method PoseBank.close_of]) where its bank has one, else [param body] (its body's painting).
func close_cel(d: StickerMember, body: String, apart := false) -> String:
	var bank := bank_of(d.bank)
	if bank == null or (not apart and (_on != d.key or not (_on_size in ["medium", "close", "extreme"]))):
		return body
	var c := bank.close_of(body)
	return c if not c.is_empty() else body


## Whether member [param d] of page layout [param l] faces left at show time [param t]: toward whoever of the page spoke last,
## or, where it was them, toward the rest - as the page laid them out on a page that travels or stands its cast apart, before
## anyone speaks, or for a drawing that never turns.
func flip_of(l: StickerStill, d: StickerMember, t: float) -> bool:
	if l.travel or l.apart or not d.turned or speech == null:
		return d.flip
	var who := _last_said(t - heard_offset)
	var by: StickerMember = null
	for m: StickerMember in l.members:
		if m.own and m.voice == who and not m.thing:
			by = m
	if by == null:
		return d.flip
	var x := d.rect.get_center().x
	if by != d:
		return by.rect.get_center().x < x
	var rest := 0.0
	var n := 0
	for m: StickerMember in l.members:
		if m != d and not m.thing:
			rest += m.rect.get_center().x
			n += 1
	return d.flip if n == 0 else rest / float(n) < x


# Who said the last line begun by time [param t] (the words' clock), "" for nobody yet: the lines are in the order they began.
func _last_said(t: float) -> String:
	var lines := speech.lines()
	var lo := 0
	var hi := lines.size()
	while lo < hi:
		var mid := (lo + hi) / 2
		if float((lines[mid] as Dictionary)["t0"]) <= t:
			lo = mid + 1
		else:
			hi = mid
	return String((lines[lo - 1] as Dictionary)["who"]) if lo > 0 else ""


# The motion its people move in, made again on a worker once more words are heard than it was made from; the last made kept
# until then.
func _refresh_keys() -> void:
	if _keys_task >= 0:
		if not WorkerThreadPool.is_task_completed(_keys_task):
			return
		WorkerThreadPool.wait_for_task_completion(_keys_task)
		_keys_task = -1
		if _keys_box.get("keys") is CartoonKeys:
			_keys = _keys_box["keys"]
	if _moving.is_empty() or _words.is_empty() or _words.size() == _keys_n:
		return
	_keys_n = _words.size()
	var box := {}
	_keys_box = box
	var cast := PackedStringArray(_moving.keys())
	var bodies := {}
	for n: String in cast:
		bodies[n] = {"doll": true}
	var words := _words.duplicate()
	var phones := _phones.duplicate()
	# ...and how the night's acting has them act, where it is written ([Acting]): a beat whose words are not heard yet waits
	var acting: Array = book.get("acting", []) if book.get("acting") is Array else []
	# ...any pose of the vocabulary: at a waist-up page only its close is painted, and a drawing missing shows the nearest held
	var kits := {}
	if not acting.is_empty():
		for n: String in cast:
			kits[n] = PoseMaker.vocabulary()
	_keys_task = WorkerThreadPool.add_task(func() -> void:
		var made := CartoonMotion.made(cast, words, phones, "", 0, bodies)
		# ...its blinks, lips and looks, never its gestures: a body holds its page's drawing until a beat names another
		for ch: String in made.keys():
			if ch.ends_with(".pose"):
				made.erase(ch)
		if not acting.is_empty():
			made = Acting.over(made, Acting.resolved(acting, words, kits)["beats"])
		box["keys"] = CartoonKeys.from(made), false, "sticker motion")


## The member page layout [param l] is close on as it was laid out, "" for none.
static func _close_key(l: StickerStill) -> String:
	var close := l.close.to_lower()
	if close.is_empty():
		return ""
	for d: StickerMember in l.members:
		if d.key.get_slice(":", 1) == close:
			return d.key
	return ""


## The sticker member [param d] of a laid-out page is drawn in at show time [param t]: its talking drawing while the voice that
## is theirs has its mouth open ([member speech]) - a player's own, whenever they talk; the game master's, only while the frame
## is close on them - else its own.
func drawing_of(d: StickerMember, t: float) -> String:
	var talks := d.speak
	if talks.is_empty() or not _moves_mouth(d):
		return d.sticker
	return talks if speech.open(d.voice, t - heard_offset) else d.sticker


## How open member [param d]'s mouth is at show time [param t] (0 shut), drawn from its bank: its voice's mouth while that voice
## is theirs to move ([method drawing_of]'s rule), else shut.
func mouth_of(d: StickerMember, t: float) -> float:
	return speech.mouth(d.voice, t - heard_offset) if _moves_mouth(d) else 0.0


## The mouth member [param d]'s drawn face says the sound at show time [param t] with ([method Speech.shape]): `rest` while the
## voice is not theirs to move ([method drawing_of]'s rule).
func shape_of(d: StickerMember, t: float) -> String:
	return speech.shape(d.voice, t - heard_offset) if _moves_mouth(d) else "rest"


## Whether the voice member [param d] speaks in moves its mouth now: a player's own always, the game master's only while the frame
## is close on them (alone or in a two-shot).
func _moves_mouth(d: StickerMember) -> bool:
	return speech != null and (d.own or Array(_on.split(Coverage.BOTH)).has(d.key))


## Whether member [param d]'s eyes are shut at show time [param t]: a blink of `blink` seconds, every few seconds at its
## own pace and moment (from its key), the same however the moment is reached.
func blink_of(d: StickerMember, t: float) -> float:
	var h := absi(hash(d.key))
	var every := _blink_every.x + float(h % 1000) / 1000.0 * (_blink_every.y - _blink_every.x)
	var at := float((h / 1000) % 1000) / 1000.0 * every
	return 1.0 if fposmod(t + at, every) < _blink else 0.0


## The face over the frame, where a page is close on a character in a close pose.
func _pose_face(l: StickerStill, frame: Rect2, px: Vector2) -> void:
	_face.visible = false
	var now := l.face
	if not now.is_empty():
		_lay_face(_face, l, now, frame, px)


func _lay_face(s: Sprite2D, l: StickerStill, key: String, frame: Rect2, px: Vector2) -> void:
	var m: StickerMember = null
	for d: StickerMember in l.members:
		if d.key == key:
			m = d
	if m == null or not _stickers.has(m.sticker):
		return
	var st: Dictionary = _stickers[m.sticker]
	var used: Rect2 = st["used"]
	var k := float(shown["face_tall"]) * px.y / maxf(used.size.y, 1.0)
	var r: Rect2 = m.rect
	var most := float(shown["face_lean"])
	var lean := clampf((r.get_center().x - frame.get_center().x) / maxf(frame.size.x, 0.001), -most, most)
	var cx := px.x * (0.5 + lean)
	s.texture = st["tex"]
	s.flip_h = m.flip
	s.scale = Vector2(k, k)
	var ux := (Vector2(st["size"]).x - used.end.x) if s.flip_h else used.position.x
	s.position = Vector2(cx - used.size.x * k * 0.5 - ux * k, px.y - used.end.y * k)
	s.visible = true


## The effects of layout [param l], [param since] seconds into it: the shake, the tint, the flash, and what is drawn over the
## frame.
func _pose_fx(l: StickerStill, frame: Rect2, px: Vector2, since: float, t: float) -> void:
	var fx: Array = l.fx
	var shake := Vector2.ZERO
	var lasts := float(Registry.field(CutoutWords.EFFECTS, "shake", "lasts", 0.5))
	if (fx.has("shake") or fx.has("boom")) and since < lasts * (1.8 if fx.has("boom") else 1.0):
		var decay := 1.0 - since / (lasts * (1.8 if fx.has("boom") else 1.0))
		shake = Vector2(sin(since * 61.0) + sin(since * 37.0) * 0.5, cos(since * 53.0) + sin(since * 29.0) * 0.5) \
			* float(shown["shake"]) * px.y \
			* decay * decay
	# ...turned about the frame's middle, grown just enough to keep its corners on the page
	var z := 1.0
	if _roll != 0.0:
		z = cos(absf(_roll)) + sin(absf(_roll)) * maxf(px.x / px.y, px.y / px.x)
	var half := px * 0.5
	var turn := Transform2D(_roll, Vector2(z, z), 0.0, Vector2.ZERO)
	_base.transform = Transform2D(turn.x, turn.y, half + shake - turn.basis_xform(half))
	var tint := Color.WHITE
	for k: String in shown["tints"]:
		if fx.has(k):
			tint = tint * Color(String(shown["tints"][k]))
	_tint.color = tint
	var flash := 0.0
	for k: Variant in ["flash", "boom"]:
		var d := float(Registry.field(CutoutWords.EFFECTS, k, "lasts", 0.3))
		if fx.has(k) and since < d:
			flash = maxf(flash, 1.0 - since / d)
	_flash.color = Color(1, 1, 1, flash * flash)
	var s: Vector2 = l.subject
	var at := (s - frame.position) / frame.size * px
	_front.set_moment(fx, at, px, since, t)


# --- helpers

## A sticker's texture and where its drawing is in it.
func sticker(key: String) -> Dictionary:
	return _stickers.get(key, {})


## Character [param i]'s (0 up) bank of poses, null where it has none.
func bank_of(i: int) -> PoseBank:
	return _banks.get(i)


## The material a travelling page laid out as [param l] shows its backdrop through at show time [param t]: joined end to end and
## moved along the way its people walk, at a walk's pace.
func wrap_at(l: StickerStill, t: float) -> ShaderMaterial:
	var members := l.members
	var dir := -1.0 if not members.is_empty() and members[0].flip else 1.0
	# ...the ground under them at their own pace: a stride a step, two drawings a step
	var stand := float(staging.row["person"])
	for d: StickerMember in l.members:
		if d.walks:
			stand = d.stand
			break
	var pace := _walk_stride * stand / (2.0 * _walk_hold) / maxf(l.wide, 0.1) * dir
	_wrap.set_shader_parameter("step", fposmod(t * pace, 2.0))
	_wrap.set_shader_parameter("far", fposmod(t * pace * float(shown["walk"]["far"]), 2.0))
	_wrap.set_shader_parameter("ground", l.horizon)
	_wrap.set_shader_parameter("feet", l.feet)
	return _wrap


## Backdrop [param key]'s picture (null where it is not painted yet) and its size in pixels.
func backdrop_texture(key: String) -> ImageTexture:
	return (_backdrops.get(key, {}) as Dictionary).get("tex")


func backdrop_size(key: String) -> Vector2:
	return (_backdrops.get(key, {}) as Dictionary).get("size", Vector2(1536, 1024))


static func _lerp_rect(a: Rect2, b: Rect2, u: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, u), a.size.lerp(b.size, u))


## One page's scene in the frame: its set and its cast, seen through its frame.
class _Layer extends Node2D:
	var _book: CutoutShow
	var _set: Sprite2D
	var _back: _Behind
	var _members := {}             # key -> Sprite2D, made as first wanted
	var _puppets := {}             # key -> CelPuppet, a character drawn from its bank, made as first wanted

	func _init(of_book: CutoutShow) -> void:
		_book = of_book
		_set = Sprite2D.new()
		_set.centered = false
		add_child(_set)
		_back = _Behind.new(_book)
		add_child(_back)

	## [param l] laid through [param frame] in [param px] pixels, [param since] seconds in: its backdrop, and each of its cast
	## standing still where the page puts them, in the pose it gives them.
	func lay(l: StickerStill, frame: Rect2, px: Vector2, since: float, t: float) -> void:
		var k := px.x / maxf(frame.size.x, 0.0001)
		transform = Transform2D(0.0, Vector2(k, k), 0.0, -frame.position * k)
		var bk := l.backdrop
		_set.texture = _book.backdrop_texture(bk)
		var size := _book.backdrop_size(bk)
		_set.scale = Vector2.ONE / maxf(size.y, 1.0)
		# ...the place passing slower than its cast as the camera moves, where its angle says, anyone nearer or farther with it
		var mid := frame.get_center().x
		var depth_x := func(speed: float) -> float: return Parallax.shift(mid, l.wide * 0.5, speed) if l.parallax < 1.0 else 0.0
		_set.position.x = depth_x.call(l.parallax)
		_set.modulate = _book._dark if l.fx.has("dark") else Color.WHITE
		# ...a travelling page's backdrop passes behind its people the way they walk
		_set.material = _book.wrap_at(l, t) if l.travel else null
		var face := l.face
		var seen := {}
		for d: StickerMember in l.members:
			var key := d.key
			var s := _sprite(key)
			# ...behind a face, the one it is of is not on the set, and nobody else is either
			if not face.is_empty():
				continue
			seen[key] = true
			# ...the nearer over the farther, and where they stand alike the shorter in front, as people are stood for a picture
			var taller := 0
			for o: StickerMember in l.members:
				if o.stand > d.stand:
					taller += 1
			var z := 1 + roundi(d.rect.end.y * 100.0) * 8 + taller
			var dx: float = depth_x.call(d.depth)
			if not d.cel.is_empty():
				s.visible = false
				_pose_puppet(l, d, z, t, dx)
				continue
			s.z_index = z
			s.modulate = _book._shadowed if d.shadow else Color.WHITE
			_place(s, _book.sticker(_book.drawing_of(d, t)), Rect2(d.rect.position + Vector2(dx, 0.0), d.rect.size),
				_book.flip_of(l, d, t))
		for key: Variant in _members:
			if not seen.has(key):
				(_members[key] as Sprite2D).visible = false
		for key: Variant in _puppets:
			var shown := false
			for m: StickerMember in l.members:
				if m.key == String(key) and not m.cel.is_empty() \
					and seen.has(key):
					shown = true
			((_puppets[key] as CelPuppet).node as Node2D).visible = shown
		_back.set_moment(l, since, t)

	## Member [param d], a character drawn from its bank, posed by its puppet: its feet where its drawing stands in its rect
	## (moved [param dx] across by its depth), as tall as it stands, turned as it faces, its mouth on its voice and its eyes
	## blinking.
	func _pose_puppet(l: StickerStill, d: StickerMember, z: int, t: float, dx: float) -> void:
		var key := d.key
		if not _puppets.has(key):
			var made := CelPuppet.new(_book.bank_of(d.bank))
			add_child(made.build())
			_puppets[key] = made
		var pup: CelPuppet = _puppets[key]
		var r := Rect2(d.rect.position + Vector2(dx, 0.0), d.rect.size)
		var flip := _book.flip_of(l, d, t)
		var gx := d.gx
		var p := CartoonKeys.Pose.new()
		p.pose = _book.close_cel(d, _book.cel_at(d, t), l.apart)
		p.face = _book.face_at(d, t)
		p.look = _book.look_at(d, t)
		p.facing = "left" if flip else "right"
		p.mouth = _book.mouth_of(d, t)
		p.shape = _book.shape_of(d, t)
		p.eyes = _book.blink_of(d, t)
		pup.shadowed = d.shadow
		pup.shade_t = t
		(_book._airs[l.set] as SetAir).blow(pup, t)
		pup.pose(p, Vector2(r.position.x + r.size.x * ((1.0 - gx) if flip else gx), r.end.y), d.stand)
		pup.node.z_index = z

	func _sprite(key: String) -> Sprite2D:
		if not _members.has(key):
			var s := Sprite2D.new()
			s.centered = false
			add_child(s)
			_members[key] = s
		return _members[key]

	## Sprite [param s] showing sticker [param st] (its texture and where its drawing is) with its drawing standing in [param
	## rect], turned to face left where [param flip].
	func _place(s: Sprite2D, st: Dictionary, rect: Rect2, flip: bool) -> void:
		if st.is_empty():
			s.visible = false
			return
		var used: Rect2 = st["used"]
		var k := rect.size.y / maxf(used.size.y, 1.0)
		s.texture = st["tex"]
		s.flip_h = flip
		s.scale = Vector2(k, k)
		var ux := (Vector2(st["size"]).x - used.end.x) if flip else used.position.x
		s.position = Vector2(rect.get_center().x - used.size.x * k * 0.5 - ux * k, rect.end.y - used.end.y * k)
		s.visible = true


## What is drawn on the set behind the cast: a page's burst.
class _Behind extends Node2D:
	var _book: CutoutShow
	var _on := false
	var _at := Vector2.ZERO
	var _r := 0.0
	var _spin := 0.0

	func _init(of_book: CutoutShow) -> void:
		_book = of_book

	func set_moment(l: StickerStill, since: float, t: float) -> void:
		_on = l.fx.has("burst") and l.face.is_empty()
		if _on:
			var f: Rect2 = l.frame
			_at = l.subject
			_r = f.size.y * float(_book.shown["burst"]) * (1.0 + 0.04 * sin(t * 9.0)) * minf(1.0, 0.6 + since * 4.0)
			_spin = t * 0.15
		z_index = 0
		queue_redraw()

	func _draw() -> void:
		if _on:
			CutoutShow.burst(self, _at, _r, _spin, Color(1, 1, 1, 0.95), _book._ink, 0.0)


## What is drawn over the frame: the lines rushing in, an explosion's smoke - in the frame's pixels.
class _Front extends Node2D:
	var _book: CutoutShow
	var _fx: Array = []
	var _at := Vector2.ZERO
	var _px := Vector2.ONE
	var _since := 0.0
	var _t := 0.0

	func _init(of_book: CutoutShow) -> void:
		_book = of_book

	func set_moment(fx: Array, at: Vector2, px: Vector2, since: float, t: float) -> void:
		_fx = fx
		_at = at
		_px = px
		_since = since
		_t = t
		queue_redraw()

	func _draw() -> void:
		if _fx.has("lines"):
			var diag := _px.length()
			var lines: Dictionary = _book.shown["lines"]
			var n := int(lines["count"])
			var frame_n := int(floor(_t * float(lines["rate"])))
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([frame_n, "lines"])
			for i in n:
				var a := TAU * (float(i) + rng.randf()) / float(n)
				var d := Vector2(cos(a), sin(a))
				var inner := diag * (float(lines["from"]) + rng.randf() * 0.16)
				var half := 0.006 + rng.randf() * 0.012
				var side := Vector2(-d.y, d.x)
				var tip := _at + d * inner
				var far := _at + d * diag
				draw_colored_polygon(PackedVector2Array([tip, far + side * diag * half, far - side * diag * half]),
					Color(_book._ink, 0.85))
		if _fx.has("boom"):
			var lasts := float(Registry.field(CutoutWords.EFFECTS, "boom", "lasts", 0.9))
			var u := clampf(_since / lasts, 0.0, 1.0)
			if u < 1.0:
				var rng := RandomNumberGenerator.new()
				rng.seed = hash("boom")
				for i in int(_book.shown["puffs"]):
					var a := TAU * float(i) / float(int(_book.shown["puffs"])) + rng.randf() * 0.5
					var reach := _px.y * (0.08 + 0.3 * sqrt(u)) * (0.6 + rng.randf() * 0.6)
					var p := _at + Vector2(cos(a), sin(a) * 0.7) * reach
					var r := _px.y * (0.05 + 0.06 * u) * (0.7 + rng.randf() * 0.6)
					var fade := 1.0 - u * u
					draw_circle(p, r, Color(0.92, 0.9, 0.86, 0.9 * fade))
					draw_arc(p, r, 0.0, TAU, 28, Color(_book._ink, 0.8 * fade), maxf(2.0, r * 0.06), true)
				if u < 0.5:
					CutoutShow.burst(self, _at, _px.y * 0.22 * (0.5 + u), 0.0, Color(1.0, 0.96, 0.8, 1.0 - u * 2.0), _book._ink)


## A jagged burst on [param canvas] at [param at], [param r] across, turned [param spin], filled [param fill] and inked [param
## ink] no thinner than [param least].
static func burst(canvas: CanvasItem, at: Vector2, r: float, spin: float, fill: Color, ink: Color, least := 1.0) -> void:
	var pts := PackedVector2Array()
	var n := 14
	for i in n * 2:
		var a := spin + TAU * float(i) / float(n * 2)
		var jag := 1.0 if i % 2 == 0 else 0.56 + 0.1 * float((i * 7) % 3) / 2.0
		pts.append(at + Vector2(cos(a), sin(a)) * r * jag)
	canvas.draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	canvas.draw_polyline(loop, Color(ink, fill.a), maxf(least, r * 0.03), true)


# --- its pages seen -----------------------------------------------------------------------------------------------

## Stills of a book's pages as it lays them, each a moment after it comes up: the book is built again only once a page of it has
## changed, on a worker.
class Stills extends RefCounted:
	## How long after a page comes up its still is taken (seconds): pushed in a little, as it is first seen.
	const AT := 0.8
	var _folder := ""
	var _aspect := 1.0
	var _book: CutoutShow = null
	var _sign := ""

	func _init(folder: String, tall: bool) -> void:
		_folder = folder
		_aspect = 9.0 / 16.0 if tall else 16.0 / 9.0

	## Let go of what it stands.
	func release() -> void:
		if _book != null and _book.viewport != null:
			_book.viewport.queue_free()
		_book = null
		_sign = ""

	## Let go of while a still is taken: let go of once it is ([method DraftTools.release]).
	func halt() -> void:
		pass

	## Page [param n] (1 up) of [param game]; null where it cannot be drawn.
	func still(game: Dictionary, n: int) -> Image:
		var sign := JSON.stringify(game.get("pages", [])) + JSON.stringify(game.get("angles", []))
		if _book == null or sign != _sign:
			release()
			var made := CutoutShow.new(game, _folder, StillStaging.of("front_row", _aspect))
			var built: Variant = await Workers.away(func() -> bool:
				made.build()
				return true, "a book's pages", false)
			if not bool(built) or made.viewport == null:
				return null
			_book = made
			_sign = sign
		var book := _book
		if not book.viewport.is_inside_tree():
			PropStudio.tree().root.add_child(book.viewport)
		book.show(true)
		book.pose_at(AT, n - 1, 0.0, -1, 0.0)
		var img: Image = await StandInGuide.shot(book.viewport)
		book.show(false)
		if img == null or img.is_empty():
			return null
		var long := maxi(img.get_width(), img.get_height())
		if long > Asking.LOOK_EDGE:
			var k := float(Asking.LOOK_EDGE) / float(long)
			img.resize(roundi(img.get_width() * k), roundi(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
		return img


## What takes the stills of a book whose pictures are in [param folder], in a frame [param tall] or wide.
static func stills_of(folder: String, tall: Variant) -> Stills:
	return Stills.new(folder, bool(tall))


## Pages [param numbers] (1 up) of [param game] as [param stills] takes them: `{images, counts}`, or `{error, n}` with the one
## that could not be.
static func seen(stills: Stills, game: Dictionary, numbers: Array) -> Dictionary:
	var images: Array = []
	for n: int in numbers:
		var img := await stills.still(game, n)
		if img == null:
			return {"error": "unlaid", "n": n}
		images.append(img)
	return {"images": images, "counts": images.size()}
