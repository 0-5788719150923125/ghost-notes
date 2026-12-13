extends "res://tests/check_case.gd"

## faces_check - a face drawn by a real renderer ([Faces]), judged on pinned show times, never the clock. It holds:
##
## - show time is handed: a hook lighting what lies left of `t` lights a quarter of the face at t 0.25 and three quarters at
##   0.75, and the same time gives the same picture twice;
## - a state is read by name: set to 1 it lights the face red, set back to 0 dark (control: a state the face does not read
##   changes nothing);
## - the layers are composed: a plain face shows its words' layer inside its span and nothing outside it, and a hook reading
##   `layer(0, uv)` shows the same letters;
## - a body the renderer will not compile is told back at its line (control: the same body put right compiles);
## - the flip clock (data/faces/flip_clock.json): a card flapping from 8 to 1 falls faster all the way - half its fall, less than
##   half of its top shows the new digit (the control, an even turn, would show all of it) - and has slapped down whole on the new
##   digit where it lands in its flap;
## - a second face, not a clock (tests/fixtures/faces/counter.json and its .hook, three wheels rolling with a count): its right
##   wheel stands between digits on a fraction, its middle wheel stays while the right turns 5 to 6 and rolls as it passes 9.
## - shapes drawn from rows ([FaceShapes]): four bars light the four quarters their formula says and the gaps between stay
##   clear; filled with another count it is drawn again (control: filled with what it holds, and by a name it does not take, it
##   is the same picture).
##
##   tests/run_quiet.sh faces_check
##
## A real renderer (xvfb), no window on screen. The body that will not compile is compiled on purpose:
## shader errors: 1

const W := 128
const H := 64
const WORDS := {"kind": "words", "text": "MMMM", "at": [0.0, 0.0], "span": [0.5, 1.0], "font": "sign", "size": 14,
	"color": "#ffffff"}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	print("  (renderer: %s)" % RenderingServer.get_video_adapter_name())
	var sweep := {"size": [W, H], "drawn": "return vec4(vec3(step(uv.x, t)), 1.0);"}
	var a := await _shot(sweep, 0.25, {})
	var b := await _shot(sweep, 0.75, {})
	var again := await _shot(sweep, 0.75, {})
	_ok(absf(_lit(a, 0, W) - 0.25) < 0.03 and absf(_lit(b, 0, W) - 0.75) < 0.03,
		"show time is handed: lit %.2f of the face at t 0.25, %.2f at 0.75" % [_lit(a, 0, W), _lit(b, 0, W)])
	_ok(b.get_data() == again.get_data(), "the same show time gives the same picture twice")

	var lamp := {"size": [W, H], "states": ["lamp"], "drawn": "return vec4(lamp, 0.0, 0.0, 1.0);"}
	var on := await _shot(lamp, 0.0, {"lamp": 1.0})
	var off := await _shot(lamp, 0.0, {"lamp": 0.0})
	var other := await _shot(lamp, 0.0, {"lamp": 0.0, "hour": 1.0})
	var mid_on := on.get_pixel(W / 2, H / 2)
	_ok(mid_on.r > 0.9 and mid_on.g < 0.1 and off.get_pixel(W / 2, H / 2).r < 0.1,
		"a state read by name: on, red (%s); off, dark" % str(mid_on))
	_ok(other.get_data() == off.get_data(), "control: a state the face does not read changes nothing")

	var bars := {"size": [W, H], "layers": [{"kind": "shapes", "takes": {"lit": 4}, "shapes": [
		{"shape": "box", "many": "lit", "at": ["i * w / 4", 0], "span": ["w / 8", "h"]}]}]}
	var b4 := Faces.shown(root, bars)
	await _frames(3)
	var four := b4.texture().get_image()
	b4.fill({"lit": 4, "tall": 9})
	await _frames(3)
	var same := b4.texture().get_image()
	b4.fill({"lit": 2})
	await _frames(3)
	var two := b4.texture().get_image()
	_ok(_lit(four, 0, W / 8) > 0.99 and _lit(four, W / 8 + 1, W / 4) == 0.0 and _lit(four, W * 3 / 4, W * 7 / 8) > 0.99,
		"shapes: four bars where their formula says, nothing between them")
	_ok(_lit(two, W / 4, W * 3 / 8) > 0.99 and _lit(two, W / 2, W) == 0.0, "filled with a count of two, two are drawn")
	_ok(same.get_data() == four.get_data(), "control: filled with what it holds, the same picture")

	var plain := {"size": [W, H], "layers": [WORDS]}
	var p := await _shot(plain, 0.0, {})
	var hooked := {"size": [W, H], "layers": [WORDS], "drawn": "vec4 c = layer(0, uv);\nreturn vec4(c.rgb * c.a, 1.0);"}
	var q := await _shot(hooked, 0.0, {})
	_ok(_lit(p, 0, W / 2) > 0.05 and _lit(p, W / 2 + 2, W) == 0.0,
		"a plain face shows its words inside their span (%.2f lit) and nothing outside it (%.2f)"
			% [_lit(p, 0, W / 2), _lit(p, W / 2 + 2, W)])
	_ok(absf(_lit(q, 0, W / 2) - _lit(p, 0, W / 2)) < 0.02, "a hook reading layer(0, uv) shows the same letters (%.2f lit)"
		% _lit(q, 0, W / 2))

	var broken := {"size": [W, H], "drawn": "float k = uv.x;\nreturn vec3(k);"}
	var right := {"size": [W, H], "drawn": "float k = uv.x;\nreturn vec4(vec3(k), 1.0);"}
	var told := Faces.compile_errors(broken)
	_ok(told.contains("line 2"), "a body that will not compile is told back at its line (%s)" % told)
	_ok(Faces.compile_errors(right).is_empty(), "control: the same body put right compiles (%s)" % Faces.compile_errors(right))
	await _clock()
	await _counter()
	print("faces_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Face [param face] at show time [param t] with states [param states]: its picture.
func _shot(face: Dictionary, t: float, states: Dictionary) -> Image:
	var holder := Node.new()
	get_root().add_child(holder)
	var shown := Faces.shown(holder, face)
	for k: String in states:
		shown.state(k, float(states[k]))
	shown.at(t)
	for i in 4:
		await RenderingServer.frame_post_draw
	shown.at(t)
	for i in 2:
		await RenderingServer.frame_post_draw
	var img := shown.texture().get_image()
	holder.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img


## The share of [param img]'s pixels between columns [param x0] and [param x1] that are lit.
func _lit(img: Image, x0: int, x1: int) -> float:
	var lit := 0
	var n := 0
	for y in img.get_height():
		for x in range(x0, x1):
			lit += 1 if img.get_pixel(x, y).get_luminance() > 0.5 else 0
			n += 1
	return float(lit) / float(maxi(n, 1))


## The flip clock's first card (448 by 200 drawn at twice that) flapping from 8 to 1.
func _clock() -> void:
	var face := Data.read("faces", "flip_clock")
	var lands := float(Data.read("counts", "flip_clock")["lands"])
	_ok(Faces.compile_errors(face).is_empty(), "the flip clock's face compiles (%s)" % Faces.compile_errors(face))
	var blank := {"d1": -1.0, "d2": -1.0, "d3": -1.0}
	var still_new := await _shot(face, 0.0, blank.merged({"d0": 11.0, "f0": 1.0}))
	var half := await _shot(face, 0.0, blank.merged({"d0": 81.0, "f0": lands * 0.5}))
	var landed := await _shot(face, 0.0, blank.merged({"d0": 81.0, "f0": lands}))
	var still_old := await _shot(face, 0.0, blank.merged({"d0": 88.0, "f0": 1.0}))
	var top := Rect2i(36, 44, 184, 152)
	var whole := Rect2i(36, 44, 184, 312)
	var shown := _rows_alike(half, still_new, top)
	_ok(shown < 0.5, "half its fall a card shows the new digit in %.2f of its top (an even turn: all of it)" % shown)
	_ok(_rows_alike(landed, still_new, whole) > 0.98 and _rows_alike(still_old, still_new, whole) < 0.9,
		"where it lands in its flap it has slapped down whole on the new digit (%.2f of its rows; the old digit's, %.2f)"
			% [_rows_alike(landed, still_new, whole), _rows_alike(still_old, still_new, whole)])


## The counter, a face that is not a clock: its wheels at a few counts.
func _counter() -> void:
	var face := Data.parsed("res://tests/fixtures/faces/counter.json", Faces.SCHEMA)
	_ok(Faces.compile_errors(face).is_empty(), "the counter's face compiles (%s)" % Faces.compile_errors(face))
	var right := Rect2i(260, 4, 120, 120)
	var middle := Rect2i(132, 4, 120, 120)
	var at := {}
	for n: float in [5.0, 6.0, 7.0, 7.5, 8.0, 9.0, 9.95]:
		at[n] = await _shot(face, 0.0, {"n": n})
	_ok(_rows_alike(at[7.5], at[7.0], right) < 0.9 and _rows_alike(at[7.5], at[8.0], right) < 0.9,
		"its right wheel at 7.5 stands between 7 and 8 (alike %.2f and %.2f)"
			% [_rows_alike(at[7.5], at[7.0], right), _rows_alike(at[7.5], at[8.0], right)])
	_ok(_rows_alike(at[5.0], at[6.0], middle) > 0.99 and _rows_alike(at[9.95], at[9.0], middle) < 0.9,
		"its middle wheel stays while the right turns 5 to 6 (%.2f alike) and rolls as it passes 9 (%.2f)"
			% [_rows_alike(at[5.0], at[6.0], middle), _rows_alike(at[9.95], at[9.0], middle)])


## The share of the rows of [param r] in which [param a] and [param b] agree to a level of 255 everywhere.
func _rows_alike(a: Image, b: Image, r: Rect2i) -> float:
	var same := 0
	for y in range(r.position.y, r.end.y):
		var alike := true
		for x in range(r.position.x, r.end.x):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) > 1.0 / 255.0 or absf(ca.g - cb.g) > 1.0 / 255.0 or absf(ca.b - cb.b) > 1.0 / 255.0:
				alike = false
				break
		same += 1 if alike else 0
	return float(same) / float(maxi(r.size.y, 1))


func _frames(n: int) -> void:
	for _i in n:
		await process_frame
