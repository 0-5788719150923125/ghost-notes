extends RefCounted
class_name StickerBook

## StickerBook - the night's book as a sticker book (next/tabletop.md): each page a still ACTION SHOT - a painted SET, seen from
## one of its ANGLES, with the cast's POSES and the story's THINGS laid on it ([StickerPoses]) - as a comic or a manga cuts from
## panel to panel. A page CUTS to the next: nobody slides, bounces or breathes, and a pose is simply the next drawing; only a page
## that asks for it (`glide`) has the camera move to it across the same backdrop. A page is pushed in slowly while it is up, and
## its effects mark its moment. A pure function of show time and when each page came up ([method pose_at]): a render, a scrub and
## a live reading see the same page.
##
## THE SET IS A STAGE SEEN FROM THE FRONT ROW: its height is one unit, its eye level [constant HORIZON] down it, and a figure
## stands with its feet on the floor at a depth - at the middle depth its feet [constant FEET] down and a person of [constant
## PERSON_CM] [constant PERSON] tall, nearer lower and bigger, farther higher and smaller, so a row too wide for the frame steps
## back. The cast stands left to right as the page lists it, round where on the set the page is (`where`, else where the last page
## on the set was). A wide page frames everyone in it; a close one frames who or what it is close on - and a character in a close
## pose (a face) is its head and shoulders over the frame's bottom, the set behind them.
##
## A PAGE WITH NOBODY CLOSE IS A SCENE, AND ITS TALK IS COVERED ([Coverage]): the camera goes close on whoever of its cast says a
## line, and back to the whole page, as the words heard say ([member speech]); in a portrait frame, too narrow to show a group, on
## every turn by one of its cast (singles). Each character's mouth opens and shuts with the
## words of the voice that is theirs ([method drawing_of]): a player's own, and the game master's for everyone else, whose mouth
## moves only while the camera is close on them. The open mouth is a drawing of its own, the model with its mouth open
## ([constant StickerPoses.SPEAK]), so a character standing at ease talks; in any other pose its mouth is as it was drawn.
##
## BODIES HOLD, FACES ACT: a body shows the drawing its page gives it until an acting beat names another ([Acting]: for one
## standing in a page as itself, [method StickerPoses.moving]), each a painting of its bank. What the voices make of it
## ([CartoonMotion]) is its face's: its mouth on the voice by shape, a little ahead of the sound, its blinks, where a listener's
## eyes go and the look up before a slow answer; a beat's expression and look land on its word. Everyone on the page turns to
## whoever spoke last, who turns to the rest, but at an angle that stands its cast apart. A page seen from a `travel` angle walks
## everyone in it, in one rank, through a walk's drawings while its backdrop, repeated mirrored, passes behind them as a side view
## does: the ground under their feet at their pace, what stands behind it slower ([method wrap_at]). WHERE THE CAMERA IS: a page's
## angle sets the stage it stands on (its eye level, floor and how tall a person is: from far off, below, above, overhead) and the
## view its people are drawn from ([method StickerPoses.view_on]); a close is as close as the page's `shot` says, and the talk's
## closes go from the waist to the head and shoulders to the eyes alone ([method Coverage.sizes]), an extreme close turned off
## level toward where they look, a page that says `tilt` turned too. A game whose look says `ink` is shown held to black, white
## and flat color (shaders/sticker_ink.gdshader). Someone a page says is in `shadow` is drawn overtaken by something dark: a black
## aura boiling round them, a shadow over their face, their eyes narrowed to white ([member CelPuppet.shadowed], from show time
## alone); one with no bank, darkened.
##
## Drawn in a viewport of its own ([member viewport]) the size of the show's frame, whose picture [WorkGame] lays over the table
## as a painted page is laid. Built on the worker that builds the table ([method build]): its pictures read there, its nodes made
## off the tree, every page laid out once.

## The set as a stage: eye level and the middle depth's floor (shares of its height from the top); how tall a person of PERSON_CM
## stands there; how much bigger near and smaller far; the room between two of a row (set heights, at the middle depth).
const HORIZON := 0.42
const FEET := 0.93
const PERSON := 0.56
const PERSON_CM := 175.0
const NEAR := 1.35
const FAR := 0.62
const GAP := 0.05
## A row is at most this much of the widest frame the set allows: wider, its people overlap, each at most [constant OVERLAP] of
## the narrower of two neighbors, and only then does it step back.
const ROW_MOST := 0.86
const OVERLAP := 0.3
## A cast of [constant RANKS_FROM] people or more whose depths the page leaves unsaid stands in two ranks, a group rather than a
## line, as a group photo stands: the taller half a step behind, at this depth, each between two in front, so nobody short is
## hidden behind someone taller.
const BACK_RANK := 0.86
const RANKS_FROM := 3
## Where on the set each `where` is, as a share of its width.
const WHERE_AT := {"left": 0.25, "middle": 0.5, "right": 0.75}
## A wide page's frame: the tightest it frames (set heights), and the room it leaves above the heads, at the sides and below the
## feet (shares of what it frames).
const FRAME_LEAST := 0.46
const HEAD_ROOM := 0.14
const SIDE_ROOM := 0.12
const FOOT_ROOM := 0.05
## A close page: on a whole body, the frame's height as a share of their standing height (head to waist); on a thing, how much
## more than the thing; behind a face, how much of their standing height the set is framed on. A face fills this much of the
## frame's height, bottom-aligned, and leans this far off the middle toward where they stand.
const CLOSE_BODY := 0.55
const CLOSE_THING := 1.7
const CLOSE_BEHIND := 0.8
const FACE_TALL := 0.9
const FACE_LEAN := 0.14
## The slow push while a page is up: how far in it ends (a share of its frame) and how quickly it gets there (seconds to most of
## it).
const PUSH := 0.04
const PUSH_TAKES := 7.0
## A page that glides to its framing (its `glide` effect) on the backdrop the page before stood on: how long the move takes
## (seconds).
const GLIDE := 0.6
## A drawing wider than this share of its height is framed whole when the camera is close on it (a creature on four legs, its head
## to one side), never by the top of it.
const CLOSE_WIDE := 0.9
## The effects: how dark the set goes, each tint, the lines rushing in (how many, from how far in, as shares of the frame's
## diagonal, re-drawn how often a second), the burst's size (a share of the frame's height), the shake (a share of the frame's
## height), the explosion's puffs.
const DARK := Color(0.22, 0.22, 0.27)
const TINTS := {"red": Color(1.0, 0.5, 0.45), "blue": Color(0.55, 0.68, 1.0), "gold": Color(1.0, 0.86, 0.5)}
const LINES := 84
const LINES_FROM := 0.28
const LINES_RATE := 12.0
const BURST := 0.34
const SHAKE := 0.022
const PUFFS := 11
const INK := Color(0.07, 0.06, 0.05)
## The frame's longer side in pixels.
const LONG_SIDE := 1920
## A character drawn from its bank blinks: shut this long (s), every so many seconds (its own, between these).
const BLINK := 0.12
## How dark someone in shadow with no bank is drawn.
const SHADOWED := Color(0.09, 0.09, 0.1)
## A page seen from a `travel` angle: how long each drawing of a walk is held (s) - two drawings a step, an easy stroll - how far
## a step carries a walker (a share of their standing height), how fast what stands behind the ground passes against the ground
## under their feet (a share), and how far apart in a walk two of its people step (s).
const WALK_HOLD := 0.32
const WALK_STRIDE := 0.36
const WALK_FAR := 0.35
const WALK_APART := 0.37
## An extreme close: how far off the eyes its frame sits toward where they look (a share of its width), and how far off level
## it is turned (degrees).
const EYES_OFF := 0.3
const DUTCH := 6.0
const INK_SHADER := "res://shaders/sticker_ink.gdshader"
const WRAP_SHADER := "res://shaders/sticker_wrap.gdshader"
const BLINK_EVERY := Vector2(2.8, 5.2)

var book := {}
var dir := ""
var aspect := 16.0 / 9.0
var viewport: SubViewport
## Who says what when, from the words heard ([WorkGame] hands it): what a scene's camera covers and every mouth follows. Null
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
var _layouts: Array[StickerPage] = []   # per page: [method _lay_out]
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
var _roll := 0.0                 # how far the frame is turned now (radians)


## The stage a set is painted to from angle [param angle] ([member StickerPoses.ANGLES]): `{horizon, feet, person}`, eye level,
## the middle depth's floor and how tall a person stands there, as shares of the set's height from its top.
static func stage_of(angle: String) -> Dictionary:
	var row: Dictionary = StickerPoses.ANGLES.get(angle, {})
	return {"horizon": float(row.get("horizon", HORIZON)), "feet": float(row.get("feet", FEET)),
		"person": float(row.get("person", PERSON))}


## A diagram of the stage of angle [param angle] ([method stage_of]) for the painter, [param px] wide at 3:2: eye level a gray
## line across it, the floor below shaded with lines where it recedes (on a side view, its far edge and the line walked along),
## and the middle depth's floor a darker line. Lines and flat fills only, so it is drawn at once.
static func stage_guide(angle: String, px := 768) -> Image:
	var w := px
	var h := px * 2 / 3
	var st := stage_of(angle)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(1, 1, 1))
	var hy := clampi(roundi(float(st["horizon"]) * h), 0, h - 1)
	var fy := clampi(roundi(float(st["feet"]) * h), 0, h - 1)
	img.fill_rect(Rect2i(0, hy, w, h - hy), Color(0.86, 0.86, 0.86))
	if not bool((StickerPoses.ANGLES.get(angle, {}) as Dictionary).get("travel", false)):
		# ...the floor receding toward eye level: a line at each of these distances, the middle depth's at 1
		for z: float in [6.0, 3.5, 2.2, 1.5, 0.75, 0.55, 0.42]:
			var y := roundi(hy + (fy - hy) / z)
			if y > hy and y < h:
				img.fill_rect(Rect2i(0, y, w, 1), Color(0.62, 0.62, 0.62))
	img.fill_rect(Rect2i(0, maxi(hy - 1, 0), w, 3), Color(0.45, 0.45, 0.45))
	img.fill_rect(Rect2i(0, maxi(fy - 2, 0), w, 5), Color(0.2, 0.2, 0.2))
	return img


func _init(game: Dictionary, folder: String, frame_aspect: float) -> void:
	book = game
	dir = folder
	aspect = maxf(frame_aspect, 0.1)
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


# --- building -------------------------------------------------------------------------------------------------------------------

## Its pictures read and every page laid out, its viewport and nodes made - on the worker that builds the table, off the tree.
func build() -> void:
	for i in (book.get("sets", []) as Array).size():
		_backdrops[str(i)] = _backdrop("set_%d.png" % (i + 1))
		var air := StickerPoses.air_of(((book["sets"] as Array)[i] as Dictionary).get("air"))
		_airs[i] = SetAir.of(StickerPoses.AIRS[air], seed, i)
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
	for p: Variant in book.get("pages", []):
		var l := _lay_out(p if p is Dictionary else {}, before)
		_layouts.append(l)
		before[l.backdrop] = l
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
	viewport.name = "StickerBook"
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size = pixels()
	_tint = CanvasModulate.new()
	viewport.add_child(_tint)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.045, 0.04)
	back.size = Vector2(viewport.size)
	viewport.add_child(back)
	_base = Node2D.new()
	viewport.add_child(_base)
	_new = _Layer.new()
	_base.add_child(_new)
	_face = Sprite2D.new()
	_face.centered = false
	_face.visible = false
	_base.add_child(_face)
	_front = _Front.new()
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


## The frame's size in pixels, its longer side [constant LONG_SIDE].
func pixels() -> Vector2i:
	return Vector2i(LONG_SIDE, roundi(LONG_SIDE / aspect)) if aspect >= 1.0 else Vector2i(roundi(LONG_SIDE * aspect), LONG_SIDE)


## Its viewport drawn only while a page shows: [param on].
func show(on: bool) -> void:
	if viewport != null:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


# --- laying a page out ----------------------------------------------------------------------------------------------------------

## Page [param p] laid out on its set, [param before] the last page laid on each set (set index -> its layout): `{set, frame
## (Rect2, set units), members: [{key, sticker, rect, flip, face, view, moves, walks}] left to right, center, subject (set units),
## close, shot, face, fx, travel, closes: {member: {shot: [frame, subject]}}}`, on the stage its angle stands it on.
## A pure function of the page, the stickers' sizes and the page before it on its set.
func _lay_out(p: Dictionary, before: Dictionary) -> StickerPage:
	var k := _set_index(String(p.get("set", "")))
	var key := "%d:%s" % [k, String(p.get("angle", ""))]
	if not _backdrops.has(key):
		key = str(k)
	var wide := float((_backdrops.get(key, {"aspect": 1.5}) as Dictionary)["aspect"])
	var fx: Array = p.get("fx", []) if p.get("fx") is Array else []
	var angle := StickerPoses.angle_of(p.get("angle"))
	var row: Dictionary = StickerPoses.ANGLES[angle]
	var horizon := float(row.get("horizon", HORIZON))
	var floor_at := float(row.get("feet", FEET))
	var person := float(row.get("person", PERSON))
	var travel := bool(row.get("travel", false))
	var out := StickerPage.new()
	out.set = k
	out.backdrop = key
	out.fx = fx
	out.close = String(p.get("close", ""))
	out.shot = String(p.get("shot", ""))
	out.horizon = horizon
	out.feet = floor_at
	out.travel = travel
	out.wide = wide
	out.whole = bool(row.get("whole", false))
	out.apart = bool(row.get("apart", false))
	out.parallax = float(row.get("parallax", 1.0))
	# ...the widest a frame can be on this set at its full height, and so the widest row
	var most_w := minf(wide, aspect)
	var raw: Array = p.get("cast", []) if p.get("cast") is Array else []
	var members: Array[StickerMember] = []
	var people := 0
	for c: Variant in raw:
		if not (c as Dictionary).has("thing"):
			people += 1
	# ...a travelling page's people walk in one rank, at one depth
	var placed := _ranked(raw) if people >= RANKS_FROM and not travel and not out.apart \
		else raw.map(func(c: Variant) -> Array: return [c, false])
	for q: Variant in placed:
		var d: Dictionary = (q as Array)[0]
		var depth := BACK_RANK if bool((q as Array)[1]) else 1.0
		var m := _member(d, depth, person, angle, travel or out.apart)
		if m != null:
			m.behind = depth == BACK_RANK
			members.append(m)
	# ...the front row at the middle depth: where it is too wide for any frame its people stand closer, overlapping, and only then
	# does it step back as a whole; the back rank stands between them
	var front: Array = members.filter(func(m: StickerMember) -> bool: return not m.behind)
	var row_w := 0.0
	var tight := 0.0
	for j in front.size():
		row_w += (front[j] as StickerMember).w
		if j > 0:
			tight += OVERLAP * minf((front[j] as StickerMember).w, (front[j - 1] as StickerMember).w)
	var gaps := float(maxi(front.size() - 1, 0))
	var room := ROW_MOST * most_w
	var gap := GAP
	if row_w + GAP * gaps > room and gaps > 0.0:
		gap = maxf(GAP - (row_w + GAP * gaps - room) / gaps, -tight / gaps)
	row_w += gap * gaps
	var back := minf(1.0, room / maxf(row_w, 0.001))
	# ...a cast standing apart is never stepped back: each stands a single's frame from the next
	var apart_at := StandApart.middles(members.size(), wide, minf(person * CLOSE_BODY, minf(1.0, wide / aspect)) * aspect)
	if out.apart:
		back = 1.0
	row_w *= back
	var where := String(p.get("where", ""))
	var center := wide * 0.5
	if WHERE_AT.has(where):
		center = wide * float(WHERE_AT[where])
	elif before.has(key):
		center = (before[key] as StickerPage).center
	center = clampf(center, minf(row_w * 0.5, wide * 0.5), maxf(wide - row_w * 0.5, wide * 0.5))
	out.center = center
	var x := center - row_w * 0.5
	var rects: Array = []
	rects.resize(members.size())
	for j in members.size():
		var m := members[j]
		var h := m.h * back
		var w := m.w * back
		var feet := horizon + (floor_at - horizon) * back * m.depth
		if out.apart:
			rects[j] = Rect2(apart_at[j] - w * 0.5, feet - h, w, h)
		elif not m.behind:
			rects[j] = Rect2(x, feet - h, w, h)
			x += w + gap * back
	for j in members.size():
		var m := members[j]
		if not m.behind:
			continue
		var h := m.h * back
		var w := m.w * back
		var feet := horizon + (floor_at - horizon) * back * m.depth
		var left: Variant = rects[j - 1] if j > 0 else null
		var right: Variant = rects[j + 1] if j + 1 < members.size() and rects[j + 1] != null else null
		var mid := center
		if left != null and right != null:
			mid = ((left as Rect2).get_center().x + (right as Rect2).get_center().x) * 0.5
		elif left != null:
			mid = (left as Rect2).end.x
		elif right != null:
			mid = (right as Rect2).position.x
		rects[j] = Rect2(mid - w * 0.5, feet - h, w, h)
	var mid_i := (float(members.size()) - 1.0) * 0.5
	for j in members.size():
		var m := members[j]
		var rect: Rect2 = rects[j]
		var facing := m.facing
		# ...a travelling page's people all go one way: the way its first one faces, else to the right
		if travel:
			facing = members[0].facing if not members.is_empty() else ""
			facing = "left" if facing == "left" else "right"
		# ...a cast standing apart faces in: the left ones right, the right ones left
		if out.apart and members.size() > 1:
			facing = "right" if float(j) <= mid_i else "left"
		if facing.is_empty():
			if members.size() == 1:
				facing = "right" if rect.get_center().x <= wide * 0.5 else "left"
			else:
				facing = "right" if float(j) <= mid_i else "left"
		out.members.append(m.laid(rect, back, facing, WALK_APART * float(j)))
	out.frame = _frame_of(out, wide)
	# ...and close on each of its people, for the talk covered over it: `[frame, subject]` by member
	var closes := {}
	for d in out.members:
		if not d.thing and not d.face:
			var sized := {}
			for size: Variant in StickerPoses.SHOTS:
				sized[String(size)] = _frame_on(d, wide, String(size))
			closes[d.key] = sized
	out.closes = closes
	# ...a cast standing apart has no shot of the whole: it is laid on its first one's single
	for d in out.members:
		if out.apart and closes.has(d.key):
			out.frame = (closes[d.key]["medium"] as Array)[0]
			out.subject = (closes[d.key]["medium"] as Array)[1]
			break
	return out


## A page's cast [param raw] in the order it stands, each `[entry, behind]`: of those whose depth the page leaves unsaid, the
## taller half behind, each after the one in front it stands beside, in the places the unsaid stood in the list; the rest as
## listed.
func _ranked(raw: Array) -> Array:
	var unsaid: Array = []
	for j in raw.size():
		var d: Dictionary = raw[j]
		if not d.has("thing") and String(d.get("depth", "")).is_empty():
			unsaid.append(j)
	var out: Array = raw.map(func(c: Variant) -> Array: return [c, false])
	if unsaid.size() < RANKS_FROM:
		return out
	var tall := func(j: int) -> float:
		var i := _index(book.get("cast", []), String((raw[j] as Dictionary).get("who", "")))
		return float(((book["cast"] as Array)[i] as Dictionary).get("height", PERSON_CM)) if i >= 0 else PERSON_CM
	var by_height := unsaid.duplicate()
	by_height.sort_custom(func(a: int, b: int) -> bool:
		return tall.call(a) > tall.call(b) or (is_equal_approx(tall.call(a), tall.call(b)) and a < b))
	var back := {}
	for q in unsaid.size() / 2:
		back[by_height[q]] = true
	var fronts: Array = unsaid.filter(func(j: int) -> bool: return not back.has(j))
	var backs: Array = unsaid.filter(func(j: int) -> bool: return back.has(j))
	var seq: Array = []
	for f in fronts.size():
		seq.append(fronts[f])
		if f < backs.size():
			seq.append(backs[f])
	for q in unsaid.size():
		out[unsaid[q]] = [raw[seq[q]], back.has(seq[q])]
	return out


## One of a page's cast made ready to lay: `{key, sticker, w, h (its drawing, set units, at the middle depth), stand (its standing
## height), depth, turned, face, thing, facing}`, {} where it has no drawing; [param unsaid_depth] its depth where the page says
## none.
func _member(c: Dictionary, unsaid_depth := 1.0, person := PERSON, angle := "wide", travel := false) -> StickerMember:
	var thing := c.has("thing")
	var name := String(c.get("thing" if thing else "who", ""))
	var list_key := "things" if thing else "cast"
	var i := _index(book.get(list_key, []), name)
	if i < 0:
		return null
	var entry: Dictionary = (book[list_key] as Array)[i]
	var pose := String(c.get("pose", "stand"))
	var depth0 := NEAR if String(c.get("depth", "")) == "near" else (FAR if String(c.get("depth", "")) == "far" else unsaid_depth)
	if travel:
		depth0 = 1.0
	var own0 := not thing and _players.has(Speech.key_of(name))
	# ...a character with a bank: its painting of the pose in the view the page sees it from (else the nearest it has), drawn by
	# its puppet with its face's stickers
	if not thing and _banks.has(i):
		var bank: PoseBank = _banks[i]
		var view := StickerPoses.view_on(angle, c.get("view"))
		var cel := bank.shown(FigureBody.key_of(String(StickerPoses.WALK[0]) if travel else pose, view))
		if not cel.is_empty():
			var c0: Dictionary = bank.cels[cel]
			var img: Image = bank.images[String(c0["image"])]
			var g: Vector2 = c0["ground"]
			var tall := person * float(entry.get("height", PERSON_CM)) / PERSON_CM * depth0
			var k := tall / maxf(bank.tall, 1.0) / float(c0.get("scale", 1.0))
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
			drawn.stand = tall
			drawn.depth = depth0
			drawn.turned = true
			drawn.facing = String(c.get("facing", ""))
			drawn.voice = Speech.key_of(name) if own0 else _gm
			drawn.own = own0
			drawn.view = view
			drawn.walks = travel
			drawn.shadow = c.get("shadow") is bool and bool(c["shadow"])
			drawn.moves = not travel and view == FigureBody.FIRST_VIEW and StickerPoses.moving(pose)
			drawn.mkey = Speech.key_of(name)
			drawn.head = Vector2(float(at[0]) / w, float(at[1]) / maxf(g.y, 1.0)) if at is Array and (at as Array).size() >= 2 \
				else Vector2(-1, -1)
			drawn.eyes = fits
			return drawn
	var sticker := "thing:%d" % (i + 1) if thing else _pose_sticker(name, pose, i)
	if not _stickers.has(sticker):
		return null
	var used: Rect2 = (_stickers[sticker] as Dictionary)["used"]
	var depth := depth0
	var stand := person * float(entry.get("height", PERSON_CM)) / PERSON_CM * depth
	var h := stand * (1.0 if thing else StickerPoses.tall(pose))
	var face := not thing and StickerPoses.close(pose)
	var own := own0
	var out := StickerMember.new()
	out.key = ("thing:" if thing else "who:") + name.to_lower()
	out.sticker = sticker
	out.h = h
	out.w = h * used.size.x / maxf(used.size.y, 1.0)
	out.stand = stand
	out.depth = depth
	out.turned = not thing and StickerPoses.turned(pose)
	out.face = face
	out.thing = thing
	out.facing = String(c.get("facing", ""))
	out.speak = _speak_sticker(name, pose, sticker)
	out.voice = "" if thing else (Speech.key_of(name) if own else _gm)
	out.own = own
	out.shadow = not thing and c.get("shadow") is bool and bool(c["shadow"])
	return out


## The sticker [param name] talks in, standing in [param pose] as [param sticker]: their model with its mouth open ([constant
## StickerPoses.SPEAK]) where they stand at ease and it is drawn, else "" (the mouth stays as it was drawn).
func _speak_sticker(name: String, pose: String, sticker: String) -> String:
	if pose != "stand" or not sticker.begins_with("model:"):
		return ""
	var poses: Array = book.get("poses", [])
	for q in poses.size():
		var d: Dictionary = poses[q]
		if String(d.get("who", "")).to_lower() == name.to_lower() and String(d.get("pose", "")) == StickerPoses.SPEAK \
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


## The frame a laid-out page [param l] is seen in (set units), on a set [param wide] wide: everyone in it, or who or what it is
## close on.
func _frame_of(l: StickerPage, wide: float) -> Rect2:
	var members := l.members
	var tallest := minf(1.0, wide / aspect)
	var close := l.close.to_lower()
	var subject := Vector2(l.center, l.horizon)
	var frame := Rect2()
	var on: StickerMember = null
	for m: StickerMember in l.members:
		if m.key.get_slice(":", 1) == close and not close.is_empty():
			on = m
	if on != null:
		if on.face:
			l.face = on.key
		var got := _frame_on(on, wide, l.shot if StickerPoses.SHOTS.has(l.shot)
			else "medium")
		frame = got[0]
		subject = got[1]
		l.subject = subject
		return frame
	var box := Rect2()
	var any := false
	for m: StickerMember in l.members:
		var r: Rect2 = m.rect
		# ...what is seen of them: never below the set's bottom
		var seen := Rect2(r.position, Vector2(r.size.x, minf(r.end.y, 1.0) - r.position.y))
		box = seen if not any else box.merge(seen)
		any = true
	if not any:
		var hh := tallest
		frame = Rect2(l.center - hh * aspect * 0.5, 1.0 - hh, hh * aspect, hh)
	elif l.whole:
		# ...a page seen from far off holds the place whole, those in it as small as it painted them
		var hh := tallest
		frame = Rect2(box.get_center().x - hh * aspect * 0.5, 0.5 - hh * 0.5, hh * aspect, hh)
		var first: Rect2 = members[0].rect
		subject = Vector2(box.get_center().x, first.position.y)
	else:
		var grown := Rect2(box.position.x - box.size.x * SIDE_ROOM, box.position.y - box.size.y * HEAD_ROOM,
			box.size.x * (1.0 + 2.0 * SIDE_ROOM), box.size.y * (1.0 + HEAD_ROOM + FOOT_ROOM))
		var hh := clampf(maxf(grown.size.y, grown.size.x / aspect), minf(FRAME_LEAST, tallest), tallest)
		var c := grown.get_center()
		frame = Rect2(c.x - hh * aspect * 0.5, c.y - hh * 0.5, hh * aspect, hh)
		var first: Rect2 = members[0].rect
		subject = Vector2(first.get_center().x, first.position.y + first.size.y * 0.15)
	l.subject = subject
	return _inside(frame, wide)


## The frame close on member [param on] of a laid-out page (set units) on a set [param wide] wide, as close as shot [param size]
## ([member StickerPoses.SHOTS]), and what in it the camera is pushed toward: `[frame, subject]`. A face's frame is the set
## behind it, the face laid over it ([method _pose_face]); a close on someone's head is held on where their bank's painting has
## it, an extreme close on their eyes, off them toward where they look - only where the painting's face was found, else a close.
func _frame_on(on: StickerMember, wide: float, size := "medium") -> Array:
	var tallest := minf(1.0, wide / aspect)
	var r: Rect2 = on.rect
	var stand := on.stand
	var frame := Rect2()
	var subject := r.get_center()
	if on.face:
		# ...the set behind a face, framed where they stand
		var hh := minf(stand * CLOSE_BEHIND, tallest)
		frame = Rect2(r.get_center().x - hh * aspect * 0.5, r.end.y - stand - hh * 0.1, hh * aspect, hh)
		subject = Vector2(r.get_center().x, r.end.y - stand * 0.85)
	elif on.thing or r.size.x > r.size.y * CLOSE_WIDE:
		# ...a thing, or a creature wider than it is tall, framed whole: its head may be at either end
		var hh := clampf(r.size.y * CLOSE_THING, 0.08, tallest)
		hh = maxf(hh, r.size.x * CLOSE_THING / aspect)
		frame = Rect2(r.get_center().x - hh * aspect * 0.5, r.get_center().y - hh * 0.5, hh * aspect, hh)
	elif size == "medium" or not StickerPoses.SHOTS.has(size):
		var hh := minf(stand * CLOSE_BODY, tallest)
		frame = Rect2(r.get_center().x - hh * aspect * 0.5, r.position.y - hh * 0.08, hh * aspect, hh)
		subject = Vector2(r.get_center().x, r.position.y + stand * 0.12)
	else:
		# ...an extreme close only on eyes found on the painting: anywhere else it would be a blur of whatever is there
		if size == "extreme" and not on.eyes:
			size = "close"
		var hh := minf(stand * float((StickerPoses.SHOTS[size] as Dictionary)["tall"]), tallest)
		var head := _head_of(on)
		var look := -1.0 if on.flip else 1.0
		if size == "extreme":
			frame = Rect2(head.x + look * hh * aspect * EYES_OFF - hh * aspect * 0.5, head.y - hh * 0.5, hh * aspect, hh)
		else:
			frame = Rect2(head.x - hh * aspect * 0.5, r.position.y - hh * 0.06, hh * aspect, hh)
		subject = head
	return [_inside(frame, wide), subject]


## Where member [param on]'s eyes are on the set (set units): where its bank's painting has its head, else a fifteenth of its
## height down its drawing's middle.
static func _head_of(on: StickerMember) -> Vector2:
	var r: Rect2 = on.rect
	var at: Vector2 = on.head
	if at.x < 0.0:
		return Vector2(r.get_center().x, r.position.y + on.stand * 0.07)
	var x := (1.0 - at.x) if on.flip else at.x
	return Vector2(r.position.x + r.size.x * x, r.position.y + r.size.y * at.y)


## [param f] moved (and made no bigger than the set allows) so it lies wholly on a set [param wide] wide.
func _inside(f: Rect2, wide: float) -> Rect2:
	var h := minf(f.size.y, minf(1.0, wide / aspect))
	var c := f.get_center()
	var out := Rect2(c.x - h * aspect * 0.5, c.y - h * 0.5, h * aspect, h)
	out.position.x = clampf(out.position.x, 0.0, maxf(wide - out.size.x, 0.0))
	out.position.y = clampf(out.position.y, 0.0, maxf(1.0 - out.size.y, 0.0))
	return out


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
func layout(i: int) -> StickerPage:
	return _layouts[i] if i >= 0 and i < _layouts.size() else null


# --- the page at a moment -------------------------------------------------------------------------------------------------------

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
	var frame := pushed(l, since)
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
	elif fx.has("glide") and prev != null and String(prev.backdrop) == l.backdrop and since < GLIDE:
		frame = _lerp_rect(pushed(prev, at - p_at), frame, Hands.smooth(since / GLIDE))
	_on_size = size if not _on.is_empty() else ""
	# ...turned off level: a page that says so, or an extreme close, toward where its one looks
	_roll = 0.0
	if fx.has("tilt"):
		_roll = deg_to_rad(StickerPoses.TILT) * (1.0 if i % 2 == 0 else -1.0)
	elif size == "extreme":
		var on := _member_of(l, _on)
		_roll = deg_to_rad(DUTCH) * (-1.0 if on != null and bool(flip_of(l, on, t)) else 1.0)
	_new.lay(self, l, frame, px, since, t)
	_pose_face(l, frame, px)
	_pose_fx(l, frame, px, since, t)


## Page layout [param l]'s close on its member keyed [param key] (two joined by [constant Coverage.BOTH] for a two-shot), as close
## as [param size], [param since] seconds after it was cut to: pushed in toward its subject, unless the page is held still.
func _close_frame(l: StickerPage, key: String, size: String, since: float) -> Rect2:
	if not l.closes.has(key):
		l.closes[key] = {"medium": _frame_both(l, key)}
	var sized: Dictionary = l.closes[key]
	var close: Array = sized.get(size, sized["medium"])
	return _push(close[0], close[1], l.fx.has("still"), since)


## Page layout [param l]'s frame [param since] seconds after it came up: pushed in toward its subject, unless it is held still.
func pushed(l: StickerPage, since: float) -> Rect2:
	return _push(l.frame, l.subject, l.fx.has("still"), since)


## Frame [param f] [param since] seconds after it was cut to, pushed in toward [param s] - unless [param still].
static func _push(f: Rect2, s: Vector2, still: bool, since: float) -> Rect2:
	if still:
		return f
	var u := PUSH * (1.0 - exp(-maxf(since, 0.0) / PUSH_TAKES * 2.0))
	var toward := Vector2(clampf(s.x, f.position.x, f.end.x), clampf(s.y, f.position.y, f.end.y))
	return Rect2(f.position + (toward - f.position) * u, f.size * (1.0 - u))


## Whom page [param i] (laid out as [param l], up from [param at] to [param going]) is close on at show time [param t] as its talk
## is covered ([Coverage]): `[member key, since, size, travels, the key, size and since of the shot before]`, "" for the page as
## laid out - always so for a page close on someone already, and with no words heard. Its shots are made again only when the
## page's times or the lines heard change.
func _shot_of(i: int, l: StickerPage, at: float, going: float, t: float) -> Array:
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
		if l.apart and StickerPoses.SHOTS.has(l.shot):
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


## A two-shot on page layout [param l]'s members keyed [param key] (their keys joined by [constant Coverage.BOTH]): the two of
## them from the waist up, side by side, as `[frame, subject]`.
func _frame_both(l: StickerPage, key: String) -> Array:
	var wide := l.wide
	var box := Rect2()
	var any := false
	for k: String in key.split(Coverage.BOTH, false):
		var m := _member_of(l, k)
		if m == null:
			continue
		var r: Rect2 = m.rect
		var top := Rect2(r.position, Vector2(r.size.x, minf(m.stand * CLOSE_BODY, r.size.y)))
		box = top if not any else box.merge(top)
		any = true
	if not any:
		return [l.frame, l.subject]
	var grown := Rect2(box.position.x - box.size.x * SIDE_ROOM, box.position.y - box.size.y * HEAD_ROOM,
		box.size.x * (1.0 + 2.0 * SIDE_ROOM), box.size.y * (1.0 + HEAD_ROOM))
	var hh := minf(maxf(grown.size.y, grown.size.x / aspect), minf(1.0, wide / aspect))
	var c := grown.get_center()
	return [_inside(Rect2(c.x - hh * aspect * 0.5, c.y - hh * 0.5, hh * aspect, hh), wide), c]


## The member of page layout [param l] keyed [param key], null for none.
static func _member_of(l: StickerPage, key: String) -> StickerMember:
	for d: StickerMember in l.members:
		if d.key == key:
			return d
	return null


## The painting member [param d] of page layout [param l] shows at show time [param t]: a walk's drawing where it walks (each one
## a step apart), the pose an acting beat holds it in while one does ([Acting]), else its own.
func cel_at(d: StickerMember, t: float) -> String:
	var bank := bank_of(d.bank)
	if bank == null:
		return d.cel
	var view := d.view
	if d.walks:
		var n := StickerPoses.WALK.size()
		var step := posmod(int(floorf((t + d.phase) / WALK_HOLD)), n)
		return bank.shown(FigureBody.key_of(String(StickerPoses.WALK[step]), view))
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
func flip_of(l: StickerPage, d: StickerMember, t: float) -> bool:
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
static func _close_key(l: StickerPage) -> String:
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


## Whether member [param d]'s eyes are shut at show time [param t]: a blink of [constant BLINK] seconds, every few seconds at its
## own pace and moment (from its key), the same however the moment is reached.
static func blink_of(d: StickerMember, t: float) -> float:
	var h := absi(hash(d.key))
	var every := BLINK_EVERY.x + float(h % 1000) / 1000.0 * (BLINK_EVERY.y - BLINK_EVERY.x)
	var at := float((h / 1000) % 1000) / 1000.0 * every
	return 1.0 if fposmod(t + at, every) < BLINK else 0.0


## The face over the frame, where a page is close on a character in a close pose.
func _pose_face(l: StickerPage, frame: Rect2, px: Vector2) -> void:
	_face.visible = false
	var now := l.face
	if not now.is_empty():
		_lay_face(_face, l, now, frame, px)


func _lay_face(s: Sprite2D, l: StickerPage, key: String, frame: Rect2, px: Vector2) -> void:
	var m: StickerMember = null
	for d: StickerMember in l.members:
		if d.key == key:
			m = d
	if m == null or not _stickers.has(m.sticker):
		return
	var st: Dictionary = _stickers[m.sticker]
	var used: Rect2 = st["used"]
	var k := FACE_TALL * px.y / maxf(used.size.y, 1.0)
	var r: Rect2 = m.rect
	var lean := clampf((r.get_center().x - frame.get_center().x) / maxf(frame.size.x, 0.001), -FACE_LEAN, FACE_LEAN)
	var cx := px.x * (0.5 + lean)
	s.texture = st["tex"]
	s.flip_h = m.flip
	s.scale = Vector2(k, k)
	var ux := (Vector2(st["size"]).x - used.end.x) if s.flip_h else used.position.x
	s.position = Vector2(cx - used.size.x * k * 0.5 - ux * k, px.y - used.end.y * k)
	s.visible = true


## The effects of layout [param l], [param since] seconds into it: the shake, the tint, the flash, and what is drawn over the
## frame.
func _pose_fx(l: StickerPage, frame: Rect2, px: Vector2, since: float, t: float) -> void:
	var fx: Array = l.fx
	var shake := Vector2.ZERO
	var lasts := float(Registry.field(StickerPoses.EFFECTS, "shake", "lasts", 0.5))
	if (fx.has("shake") or fx.has("boom")) and since < lasts * (1.8 if fx.has("boom") else 1.0):
		var decay := 1.0 - since / (lasts * (1.8 if fx.has("boom") else 1.0))
		shake = Vector2(sin(since * 61.0) + sin(since * 37.0) * 0.5, cos(since * 53.0) + sin(since * 29.0) * 0.5) * SHAKE * px.y \
			* decay * decay
	# ...turned about the frame's middle, grown just enough to keep its corners on the page
	var z := 1.0
	if _roll != 0.0:
		z = cos(absf(_roll)) + sin(absf(_roll)) * maxf(px.x / px.y, px.y / px.x)
	var half := px * 0.5
	var turn := Transform2D(_roll, Vector2(z, z), 0.0, Vector2.ZERO)
	_base.transform = Transform2D(turn.x, turn.y, half + shake - turn.basis_xform(half))
	var tint := Color.WHITE
	for k: Variant in TINTS:
		if fx.has(k):
			tint = tint * (TINTS[k] as Color)
	_tint.color = tint
	var flash := 0.0
	for k: Variant in ["flash", "boom"]:
		var d := float(Registry.field(StickerPoses.EFFECTS, k, "lasts", 0.3))
		if fx.has(k) and since < d:
			flash = maxf(flash, 1.0 - since / d)
	_flash.color = Color(1, 1, 1, flash * flash)
	var s: Vector2 = l.subject
	var at := (s - frame.position) / frame.size * px
	_front.set_moment(fx, at, px, since, t)


# --- helpers --------------------------------------------------------------------------------------------------------------------

## A sticker's texture and where its drawing is in it.
func sticker(key: String) -> Dictionary:
	return _stickers.get(key, {})


## Character [param i]'s (0 up) bank of poses, null where it has none.
func bank_of(i: int) -> PoseBank:
	return _banks.get(i)


## The material a travelling page laid out as [param l] shows its backdrop through at show time [param t]: joined end to end and
## moved along the way its people walk, at a walk's pace.
func wrap_at(l: StickerPage, t: float) -> ShaderMaterial:
	var members := l.members
	var dir := -1.0 if not members.is_empty() and members[0].flip else 1.0
	# ...the ground under them at their own pace: a stride a step, two drawings a step
	var stand := PERSON
	for d: StickerMember in l.members:
		if d.walks:
			stand = d.stand
			break
	var pace := WALK_STRIDE * stand / (2.0 * WALK_HOLD) / maxf(l.wide, 0.1) * dir
	_wrap.set_shader_parameter("step", fposmod(t * pace, 2.0))
	_wrap.set_shader_parameter("far", fposmod(t * pace * WALK_FAR, 2.0))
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
	var _set: Sprite2D
	var _back: _Behind
	var _members := {}             # key -> Sprite2D, made as first wanted
	var _puppets := {}             # key -> CelPuppet, a character drawn from its bank, made as first wanted

	func _init() -> void:
		_set = Sprite2D.new()
		_set.centered = false
		add_child(_set)
		_back = _Behind.new()
		add_child(_back)

	## [param l] laid through [param frame] in [param px] pixels, [param since] seconds in: its backdrop, and each of its cast
	## standing still where the page puts them, in the pose it gives them.
	func lay(b: StickerBook, l: StickerPage, frame: Rect2, px: Vector2, since: float, t: float) -> void:
		var k := px.x / maxf(frame.size.x, 0.0001)
		transform = Transform2D(0.0, Vector2(k, k), 0.0, -frame.position * k)
		var bk := l.backdrop
		_set.texture = b.backdrop_texture(bk)
		var size := b.backdrop_size(bk)
		_set.scale = Vector2.ONE / maxf(size.y, 1.0)
		# ...the place passing slower than its cast as the camera moves, where its angle says, anyone nearer or farther with it
		var mid := frame.get_center().x
		var depth_x := func(speed: float) -> float: return Parallax.shift(mid, l.wide * 0.5, speed) if l.parallax < 1.0 else 0.0
		_set.position.x = depth_x.call(l.parallax)
		_set.modulate = StickerBook.DARK if l.fx.has("dark") else Color.WHITE
		# ...a travelling page's backdrop passes behind its people the way they walk
		_set.material = b.wrap_at(l, t) if l.travel else null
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
			var z := 1 + int(d.rect.end.y * 100.0) * 8 + taller
			var dx: float = depth_x.call(d.depth)
			if not d.cel.is_empty():
				s.visible = false
				_pose_puppet(b, l, d, z, t, dx)
				continue
			s.z_index = z
			s.modulate = StickerBook.SHADOWED if d.shadow else Color.WHITE
			_place(s, b.sticker(b.drawing_of(d, t)), Rect2(d.rect.position + Vector2(dx, 0.0), d.rect.size), b.flip_of(l, d, t))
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
	func _pose_puppet(b: StickerBook, l: StickerPage, d: StickerMember, z: int, t: float, dx: float) -> void:
		var key := d.key
		if not _puppets.has(key):
			var made := CelPuppet.new(b.bank_of(d.bank))
			add_child(made.build())
			_puppets[key] = made
		var pup: CelPuppet = _puppets[key]
		var r := Rect2(d.rect.position + Vector2(dx, 0.0), d.rect.size)
		var flip := b.flip_of(l, d, t)
		var gx := d.gx
		var p := CartoonKeys.Pose.new()
		p.pose = b.close_cel(d, b.cel_at(d, t), l.apart)
		p.face = b.face_at(d, t)
		p.look = b.look_at(d, t)
		p.facing = "left" if flip else "right"
		p.mouth = b.mouth_of(d, t)
		p.shape = b.shape_of(d, t)
		p.eyes = StickerBook.blink_of(d, t)
		pup.shadowed = d.shadow
		pup.shade_t = t
		(b._airs[l.set] as SetAir).blow(pup, t)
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
	var _on := false
	var _at := Vector2.ZERO
	var _r := 0.0
	var _spin := 0.0

	func set_moment(l: StickerPage, since: float, t: float) -> void:
		_on = l.fx.has("burst") and l.face.is_empty()
		if _on:
			var f: Rect2 = l.frame
			_at = l.subject
			_r = f.size.y * StickerBook.BURST * (1.0 + 0.04 * sin(t * 9.0)) * minf(1.0, 0.6 + since * 4.0)
			_spin = t * 0.15
		z_index = 0
		queue_redraw()

	func _draw() -> void:
		if _on:
			StickerBook.burst(self, _at, _r, _spin, Color(1, 1, 1, 0.95), 0.0)


## What is drawn over the frame: the lines rushing in, an explosion's smoke - in the frame's pixels.
class _Front extends Node2D:
	var _fx: Array = []
	var _at := Vector2.ZERO
	var _px := Vector2.ONE
	var _since := 0.0
	var _t := 0.0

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
			var frame_n := int(floor(_t * StickerBook.LINES_RATE))
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([frame_n, "lines"])
			for i in StickerBook.LINES:
				var a := TAU * (float(i) + rng.randf()) / float(StickerBook.LINES)
				var d := Vector2(cos(a), sin(a))
				var inner := diag * (StickerBook.LINES_FROM + rng.randf() * 0.16)
				var half := 0.006 + rng.randf() * 0.012
				var side := Vector2(-d.y, d.x)
				var tip := _at + d * inner
				var far := _at + d * diag
				draw_colored_polygon(PackedVector2Array([tip, far + side * diag * half, far - side * diag * half]),
					Color(StickerBook.INK, 0.85))
		if _fx.has("boom"):
			var lasts := float(Registry.field(StickerPoses.EFFECTS, "boom", "lasts", 0.9))
			var u := clampf(_since / lasts, 0.0, 1.0)
			if u < 1.0:
				var rng := RandomNumberGenerator.new()
				rng.seed = hash("boom")
				for i in StickerBook.PUFFS:
					var a := TAU * float(i) / float(StickerBook.PUFFS) + rng.randf() * 0.5
					var reach := _px.y * (0.08 + 0.3 * sqrt(u)) * (0.6 + rng.randf() * 0.6)
					var p := _at + Vector2(cos(a), sin(a) * 0.7) * reach
					var r := _px.y * (0.05 + 0.06 * u) * (0.7 + rng.randf() * 0.6)
					var fade := 1.0 - u * u
					draw_circle(p, r, Color(0.92, 0.9, 0.86, 0.9 * fade))
					draw_arc(p, r, 0.0, TAU, 28, Color(StickerBook.INK, 0.8 * fade), maxf(2.0, r * 0.06), true)
				if u < 0.5:
					StickerBook.burst(self, _at, _px.y * 0.22 * (0.5 + u), 0.0, Color(1.0, 0.96, 0.8, 1.0 - u * 2.0))


## A jagged burst on [param canvas] at [param at], [param r] across, turned [param spin], filled [param fill] and inked no thinner
## than [param least].
static func burst(canvas: CanvasItem, at: Vector2, r: float, spin: float, fill: Color, least := 1.0) -> void:
	var pts := PackedVector2Array()
	var n := 14
	for i in n * 2:
		var a := spin + TAU * float(i) / float(n * 2)
		var jag := 1.0 if i % 2 == 0 else 0.56 + 0.1 * float((i * 7) % 3) / 2.0
		pts.append(at + Vector2(cos(a), sin(a)) * r * jag)
	canvas.draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	canvas.draw_polyline(loop, Color(INK, fill.a), maxf(least, r * 0.03), true)
