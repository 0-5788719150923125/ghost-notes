extends "res://tests/unit_ok_case.gd"

## foil_print_unit - foil lies on a printed frame's lines, never along their edges ([FoilPrint]). The shader keys the frame's
## accent by its distance from the face's texel, sampled linear, so the accent goes over in linear light. For several frames'
## colors, with the shader's own thresholds read off its source:
##
## - the line is foil: the accent the material has is the line's color as the face samples it, and its stock the stock's;
## - no fringe: from the line's color out to the stock, through every blend its edge holds, the distance from the accent only
##   grows;
## - the control: the accent in sRGB misses the line and peaks on its edge;
## - the picture's part of a face is given in shares of it, and its foil comes in between the picture's own luminances.
##
##     a unit of tests/render/render_units_check.gd (`-- --only=foil_print_unit`)

## Frames: [accent, stock] - a warm one, a gilt one, and a dark and a pale accent.
const FRAMES: Array[Array] = [["#a8602a", "#e6d9b4"], ["#c9a227", "#efe6d2"], ["#5a1a1a", "#f4efe2"], ["#e0c070", "#2a2420"]]


func _init() -> void:
	var m := RegEx.create_from_string("smoothstep\\(([0-9.]+), ([0-9.]+), distance\\(c\\.rgb, accent\\)\\)").search(FoilPrint.SHADER.code)
	_ok(m != null, "the shader keys the accent by distance")
	var inner := float(m.get_string(1)) if m != null else 0.0
	var mat := FoilPrint.material(null)
	for f in FRAMES:
		FoilPrint.accented(mat, Color.html(f[0] as String))
		FoilPrint.stocked(mat, Color.html(f[1] as String))
		var why := _keys_the_line(mat.get_shader_parameter("accent"), Color.html(f[0] as String), Color.html(f[1] as String),
			inner)
		_ok(why.is_empty(), "%s on %s %s" % [f[0], f[1], why])
		_ok(_sampled(Color.html(f[1] as String)).distance_to(mat.get_shader_parameter("stock")) < 0.01, "its stock is left alone")
	var a := Color.html(FRAMES[0][0] as String)
	var raw := _keys_the_line(Vector3(a.r, a.g, a.b), a, Color.html(FRAMES[0][1] as String), inner)
	_ok(not raw.is_empty(), "control: an accent in sRGB fails (%s)" % raw)
	FoilPrint.windowed(mat, Rect2(10, 20, 30, 40), Vector2(100, 200))
	_ok((mat.get_shader_parameter("window") as Vector4).is_equal_approx(Vector4(0.1, 0.1, 0.4, 0.3)),
		"its picture is a share of the face")
	FoilPrint.keyed(mat, Vector2(0.3, 0.6))
	_ok(is_equal_approx(float(mat.get_shader_parameter("lo")), 0.3)
		and is_equal_approx(float(mat.get_shader_parameter("hi")), 0.6), "keyed by its own light")
	print("foil_print_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## "" when [param accent] as the shader has it keys a line of [param line] printed on [param stock]: the line's own color within
## the key's [param inner] edge, and every blend of its edge farther out than the last.
static func _keys_the_line(accent: Vector3, line: Color, stock: Color, inner: float) -> String:
	var core := _sampled(line).distance_to(accent)
	if core >= inner:
		return "the line's own color is %.3f from the accent, past %.2f" % [core, inner]
	var last := core
	for i in range(1, 21):
		# an edge texel: the canvas blends in sRGB, the face is sampled linear
		var d := _sampled(line.lerp(stock, float(i) / 20.0)).distance_to(accent)
		if d < last - 0.0001:
			return "a blend %d%% toward the stock is nearer the accent (%.3f) than the line is (%.3f)" % [i * 5, d, core]
		last = d
	return ""


static func _sampled(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)
