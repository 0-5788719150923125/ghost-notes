extends "res://tests/check_case.gd"

## sheet_check - a sheet bent by a real renderer ([Sheet]), seen from straight above on black, lit from above. It holds:
##
## - the leaf bend turns a sheet over its spine: flat (turn 0) it covers the spine's right, turned (turn 1) the same stretch on
##   its left, and half over (turn 0.5) it stands up off the desk, covering little of either (control: the flat bend, which
##   never reads `turn`, stays on the right at turn 1);
## - its two sides show their own pictures: face up, its face's (half ink, half paper: its halves far apart); turned face down,
##   its back's plain paper (its halves alike), lit;
## - every bend's shader compiles, and the renderer draws each where [method Sheet.at] says it lies: seen from above, every
##   covered pixel within 2 of a point Sheet.at places and every placed point within 2 of a covered pixel, for the leaf, the pad's
##   turn, a book's leaf and the flex at three turns each (control: Sheet.at asked at another turn disagrees);
## - a legal pad's page turned by `pad_turn` (data/bends/), told where the page and the binding are (its states), over a dark
##   pad: flat (turn 0) it covers the page's lower half; turned (turn 1) it has gone round the head, the lower half the pad's,
##   its loop showing over the head; early in the turn its right corner, ahead, has lifted more of the right half than the left
##   (control: the flat bend at turn 1 still covers the lower half);
## - a second bend, not a page turn (tests/fixtures/bends/flex.json, a card flexed between two fingers): bowed, its edges turn
##   from the light overhead and are dimmer than its middle; flat, they are as bright (control: the flat bend at turn 1, too);
## - a sheet whose curl is nearly 0 is whole: the pad's page just short of over the head is as smooth from column to column as
##   paper (control: the same shader working an arc as a difference of sines over its curl tears it).
##
##   tests/run_quiet.sh sheet_check
##
## A real renderer (xvfb), no window on screen.

const W := 200
const H := 100
## The sheet (meters): its spine on the middle of the view, the view this wide across.
const SIZE := Vector2(0.2, 0.2)
const VIEW := 0.5


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	print("  (renderer: %s)" % RenderingServer.get_video_adapter_name())
	var leaf := Data.read("bends", "leaf")
	var flat := await _shot(leaf, 0.0, _ink())
	var over := await _shot(leaf, 1.0, _ink())
	var up := await _shot(leaf, 0.5, _ink())
	var still := await _shot({}, 1.0, null)
	_ok(_cover(flat, true) > 0.6 and _cover(flat, false) < 0.02,
		"flat, the leaf covers the spine's right (%.2f) and not its left (%.2f)" % [_cover(flat, true), _cover(flat, false)])
	_ok(_cover(over, false) > 0.6 and _cover(over, true) < 0.02,
		"turned, it covers the left (%.2f) and not the right (%.2f)" % [_cover(over, false), _cover(over, true)])
	_ok(_cover(up, true) + _cover(up, false) < 0.5 * (_cover(flat, true) + _cover(over, false)),
		"half over, it stands up off the desk (%.2f of either side)" % [_cover(up, true) + _cover(up, false)])
	_ok(_cover(still, true) > 0.6, "control: the flat bend, which never reads turn, stays on the right at turn 1 (%.2f)"
		% _cover(still, true))
	_ok(_split(flat, true) > 0.5 and _split(over, false) < 0.05 and _bright(over, false) > 0.3,
		"face up its face's picture shows (halves %.2f apart); face down its back's plain paper, lit (%.2f apart, %.2f bright)"
			% [_split(flat, true), _split(over, false), _bright(over, false)])

	await _pad()
	await _flex()

	await _whole()

	await _agrees()
	print("sheet_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A sheet bent by [param bend] at [param turn], its leaf's spine on the middle of the view, seen from above.
func _shot(bend: Dictionary, turn: float, front: Texture2D) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = VIEW
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.environment = env
	vp.add_child(c)
	c.look_at_from_position(Vector3(0.0, 1.0, 0.0), Vector3.ZERO, Vector3.FORWARD)
	var sun := DirectionalLight3D.new()
	vp.add_child(sun)
	sun.look_at_from_position(Vector3(0.0, 1.0, 0.0), Vector3.ZERO, Vector3.FORWARD)
	var sheet := Sheet.made(SIZE, bend, front)
	vp.add_child(sheet)
	# the flat bend lies round its middle: moved so its left edge is on the spine, as the leaf's is
	if bend.is_empty():
		sheet.position.x = SIZE.x * 0.5
	Sheet.turned(sheet, turn)
	for i in 5:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img


## The share of the sheet-sized stretch right ([param right]) or left of the spine that something covers in [param img].
func _cover(img: Image, right: bool) -> float:
	var n := 0
	var hit := 0
	for y in img.get_height():
		for x in _columns(right):
			hit += 1 if img.get_pixel(x, y).get_luminance() > 0.003 else 0
			n += 1
	return float(hit) / float(maxi(n, 1)) * float(H) / (SIZE.y / VIEW * float(W))


## How bright what covers the stretch right or left of the spine is, on average where something covers it.
func _bright(img: Image, right: bool) -> float:
	var sum := 0.0
	var n := 0
	for y in img.get_height():
		for x in _columns(right):
			var l := img.get_pixel(x, y).get_luminance()
			if l > 0.003:
				sum += l
				n += 1
	return sum / float(maxi(n, 1))


## A face half ink (its half by the spine) and half paper.
func _ink() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, Color(0.05, 0.05, 0.06) if x < 32 else Color.WHITE)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## How far apart the near and far halves of the stretch right or left of the spine are, a share of the brighter.
func _split(img: Image, right: bool) -> float:
	var cols := _columns(right)
	var near := 0.0
	var far := 0.0
	for y in range(H / 4, H * 3 / 4):
		for k in cols.size():
			var l := img.get_pixel(int(cols[k]), y).get_luminance()
			var by_spine := k < cols.size() / 2 if right else k >= cols.size() / 2
			if by_spine:
				near += l
			else:
				far += l
	return absf(near - far) / maxf(maxf(near, far), 1e-6)


## The columns of the sheet-sized stretch right or left of the spine.
func _columns(right: bool) -> Array:
	var half := W / 2
	var reach := int(SIZE.x / VIEW * float(W))
	return range(half + 2, half + reach - 2) if right else range(half - reach + 2, half - 2)


## The pad's page (meters, as Pad stands it with no make).
const PAGE := Vector2(0.2159, 0.2794)


## A pad's page turned by `pad_turn` over a pad that draws nothing, seen from above.
func _pad() -> void:
	var turn := Data.read("bends", "pad_turn")
	_ok(_compiles(turn).is_empty(), "the pad's turn compiles (%s)" % _compiles(turn))
	var flat := await _pad_shot(turn, 0.0)
	var over := await _pad_shot(turn, 1.0)
	var early := await _pad_shot(turn, 0.16)
	var still := await _pad_shot({}, 1.0)
	# (the view: the page's width across its middle three fifths, its length from rows 0.24 to 0.76, its head at the top)
	var low := _lit(flat, 0.22, 0.78, 0.52, 0.74)
	var gone := _lit(over, 0.22, 0.78, 0.52, 0.74)
	var head := _lit(over, 0.22, 0.78, 0.15, 0.26)
	_ok(low > 0.9 and gone < 0.05, "flat the page covers its lower half (%.2f); turned it has gone round the head (%.2f)"
		% [low, gone])
	_ok(head > 0.3, "turned, its loop shows over the head (%.2f)" % head)
	var left := _lit(early, 0.22, 0.5, 0.6, 0.75)
	var right := _lit(early, 0.5, 0.78, 0.6, 0.75)
	_ok(right < left - 0.05,
		"early in the turn its right corner has lifted more of the right half (%.2f lit) than the left (%.2f)" % [right, left])
	_ok(_lit(still, 0.22, 0.78, 0.52, 0.74) > 0.9, "control: the flat bend at turn 1 still covers the lower half")


## Bend [param bend] at [param turn] on a pad's page, white, over a pad that draws black, seen from straight above (the page's
## whole length in view), by [param by] in place of the bend's own shader where it is given.
func _pad_shot(bend: Dictionary, turn: float, by: Shader = null) -> Image:
	var vp := _view(Vector2i(160, 240), 0.36)
	var port := vp.get_parent() as SubViewport
	# (where the page, the binding and the pad's foot are: the turn's own defaults, as Pad stands it with no make)
	var PAD := Terms.taken(Data.read("bends", "pad_turn")["takes"], {})
	var pad := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.24, float(PAD["thick"]), float(PAD["foot"]) - float(PAD["rear"]))
	pad.mesh = box
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	pad.material_override = black
	pad.position = Vector3(0.0, -float(PAD["thick"]) * 0.5, (float(PAD["foot"]) + float(PAD["rear"])) * 0.5)
	vp.add_child(pad)
	var sheet := Sheet.made(PAGE, bend, _white())
	vp.add_child(sheet)
	if bend.is_empty():
		sheet.position = Vector3(0.0, float(PAD["root"]), float(PAD["edge"]) + PAGE.y * 0.5)
	if by != null:
		(sheet.material_override as ShaderMaterial).shader = by
	Sheet.turned(sheet, turn)
	for i in 5:
		await RenderingServer.frame_post_draw
	var img := port.get_texture().get_image()
	port.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img


## The moments the pad's page comes over its head, its free end's curl nearly 0.
const NEARLY := [0.434, 0.438, 0.442, 0.446]


## How rough the pad's page is from column to column as it comes over its head, and with its arcs worked the way floats lose.
func _whole() -> void:
	var bend := Data.read("bends", "pad_turn")
	var src := Sheet.source(bend)
	var from := src.find("float q = 0.5 * c * go;")
	var to := src.find("return vec4(w.xy", from)
	var torn := Shader.new()
	torn.code = src.substr(0, from) + """vec2 d = abs(c) < 1e-5 ? vec2(cos(w.z), sin(w.z)) * go
		: vec2(sin(w.z + c * go) - sin(w.z), cos(w.z) - cos(w.z + c * go)) / c;
	return vec4(w.xy + d, w.z + c * go, w.w + go);
""" + src.substr(src.find("\n", to) + 1)
	var kept := 0.0
	var broken := 0.0
	for turn: float in NEARLY:
		kept = maxf(kept, _rough(await _pad_shot(bend, turn)))
		broken = maxf(broken, _rough(await _pad_shot(bend, turn, torn)))
	_ok(from > 0 and kept < 0.02 and broken > kept * 4.0,
		"a page nearly straight is whole (%.4f rough; control, its arcs a difference of sines, %.4f)" % [kept, broken])


## How much a lit pixel of [param img] differs from the mean of those either side of it in its row, on average (0 to 1).
func _rough(img: Image) -> float:
	var sum := 0.0
	var n := 0
	for y in img.get_height():
		for x in range(1, img.get_width() - 1):
			var a := img.get_pixel(x - 1, y).get_luminance()
			var b := img.get_pixel(x, y).get_luminance()
			var c := img.get_pixel(x + 1, y).get_luminance()
			if minf(a, minf(b, c)) > 0.003:
				sum += absf(b - (a + c) * 0.5)
				n += 1
	return sum / float(maxi(n, 1))


## The flex bowed and flat, and the flat bend at turn 1: how much dimmer its edges are than its middle.
func _flex() -> void:
	var flex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/bends/flex.json"))
	_ok(Sheet.why_not(flex).is_empty() and _compiles(flex).is_empty(), "the flex is a bend (%s%s)" % [Sheet.why_not(flex),
		_compiles(flex)])
	var bowed := _edges(await _card(flex, 1.0))
	var flat := _edges(await _card(flex, 0.0))
	var still := _edges(await _card({}, 1.0))
	_ok(bowed < 0.85 and flat > 0.97 and still > 0.97,
		"bowed its edges turn from the light (%.2f of its middle), flat as bright (%.2f; control, the flat bend, %.2f)"
			% [bowed, flat, still])


func _card(bend: Dictionary, turn: float) -> Image:
	var vp := _view(Vector2i(200, 200), 0.2)
	var port := vp.get_parent() as SubViewport
	var sheet := Sheet.made(Vector2(0.09, 0.06), bend, _white(0.4))
	vp.add_child(sheet)
	Sheet.turned(sheet, turn)
	for i in 5:
		await RenderingServer.frame_post_draw
	var img := port.get_texture().get_image()
	port.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img


## How bright the card's edges are against its middle, along its middle row: lit pixels only.
func _edges(img: Image) -> float:
	var y := img.get_height() / 2
	var xs := PackedInt32Array()
	for x in img.get_width():
		if img.get_pixel(x, y).get_luminance() > 0.003:
			xs.append(x)
	if xs.size() < 10:
		return 0.0
	var mid := img.get_pixel(xs[xs.size() / 2], y).get_luminance()
	var edge := (img.get_pixel(xs[2], y).get_luminance() + img.get_pixel(xs[xs.size() - 3], y).get_luminance()) * 0.5
	return edge / maxf(mid, 1e-6)


## A viewport [param size] seeing [param across] meters from straight above, on black, lit from above: the node to fill.
func _view(size: Vector2i, across: float) -> Node3D:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = across
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.environment = env
	vp.add_child(c)
	c.look_at_from_position(Vector3(0.0, 1.0, 0.0), Vector3.ZERO, Vector3.FORWARD)
	var sun := DirectionalLight3D.new()
	vp.add_child(sun)
	sun.look_at_from_position(Vector3(0.0, 1.0, 0.0), Vector3.ZERO, Vector3.FORWARD)
	var root := Node3D.new()
	vp.add_child(root)
	return root


## The share of [param img] lit between columns [param x0]..[param x1] and rows [param y0]..[param y1] (shares of it).
func _lit(img: Image, x0: float, x1: float, y0: float, y1: float) -> float:
	var n := 0
	var hit := 0
	for y in range(int(y0 * img.get_height()), int(y1 * img.get_height())):
		for x in range(int(x0 * img.get_width()), int(x1 * img.get_width())):
			hit += 1 if img.get_pixel(x, y).get_luminance() > 0.05 else 0
			n += 1
	return float(hit) / float(maxi(n, 1))


## A plain face, white or as grey as [param v] (under the light's clipping).
func _white(v := 1.0) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	img.fill(Color(v, v, v))
	return ImageTexture.create_from_image(img)


## What the renderer says is wrong with bend [param bend]'s shader ("" for nothing).
func _compiles(bend: Dictionary) -> String:
	return Ornaments.errors_in(Sheet.source(bend), "")


## The leaf, the pad's turn and the flex, each at three turns, drawn where [method Sheet.at] says (and, as control, not where
## it says at another turn).
func _agrees() -> void:
	var flex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/bends/flex.json"))
	# (a book's leaf rolled off its spine and bowed, as one turning is: straight, it stands edge on to the view)
	var bound: Dictionary = Data.read("bends", "bound_leaf").duplicate(true)
	for told: Array in [["leaves", 0.4], ["near", 0.05], ["bow", 4.0], ["spine", 0.01], ["past", 0.002]]:
		bound["takes"][told[0]]["default"] = told[1]
	var cases := [[Data.read("bends", "leaf"), SIZE, 0.5], [Data.read("bends", "pad_turn"), PAGE, 0.5],
		[bound, SIZE, 0.5], [flex, Vector2(0.09, 0.06), 0.2]]
	var worst := 0.0
	var said := PackedStringArray()
	var control := 1.0
	for c: Array in cases:
		for turn: float in [0.16, 0.5, 0.9]:
			var img := await _top(c[0], c[1], turn, c[2])
			var off := _disagree(img, c[0], c[1], turn, c[2])
			worst = maxf(worst, off)
			said.append("%s %.2f: %.3f" % [String((c[0] as Dictionary)["label"]), turn, off])
			if c == cases[1] and is_equal_approx(turn, 0.5):
				control = _disagree(img, c[0], c[1], 0.9, c[2])
	_ok(worst < 0.03, "each bend is drawn where Sheet.at says (%s)" % ", ".join(said))
	_ok(control > 0.1, "control: the pad's turn at 0.5 is not where Sheet.at says it is at 0.9 (%.2f off)" % control)


const TOP := 200


## Bend [param bend] on a white sheet [param size] at [param turn], from straight above, [param across] meters in view.
func _top(bend: Dictionary, size: Vector2, turn: float, across: float) -> Image:
	var vp := _view(Vector2i(TOP, TOP), across)
	var port := vp.get_parent() as SubViewport
	var sheet := Sheet.made(size, bend, _white())
	vp.add_child(sheet)
	Sheet.turned(sheet, turn)
	for i in 5:
		await RenderingServer.frame_post_draw
	var img := port.get_texture().get_image()
	port.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img


## How much of what [param img] covers and what [method Sheet.at] places disagree: the larger of the share of covered pixels
## with no placed point within 2 pixels and the share of placed pixels with nothing covered within 2.
func _disagree(img: Image, bend: Dictionary, size: Vector2, turn: float, across: float) -> float:
	var px := across / float(TOP)
	var placed := {}
	for j in 121:
		for i in 121:
			var p := Sheet.at(bend, Vector2(float(i) / 120.0, float(j) / 120.0), turn, size)
			var c := Vector2i(floori(p.x / px + TOP * 0.5), floori(p.z / px + TOP * 0.5))
			if c.x >= 0 and c.y >= 0 and c.x < TOP and c.y < TOP:
				placed[c] = true
	var covered := {}
	for y in TOP:
		for x in TOP:
			if img.get_pixel(x, y).get_luminance() > 0.003:
				covered[Vector2i(x, y)] = true
	return maxf(_unmet(covered, placed), _unmet(placed, covered))


## The share of [param cells] with none of [param near] within 2 pixels.
func _unmet(cells: Dictionary, near: Dictionary) -> float:
	var miss := 0
	for c: Vector2i in cells:
		var found := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				found = found or near.has(c + Vector2i(dx, dy))
		miss += 0 if found else 1
	return float(miss) / float(maxi(cells.size(), 1))
