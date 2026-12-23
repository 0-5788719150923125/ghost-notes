extends SceneTree

## stage_filter_check - that the Look filters do what their names claim, in pixels.
##
##   tests/run_quiet.sh stage_filter_check
##
## Not `--headless`: every claim measures a rendered frame, and the dummy renderer reads back nothing. The
## wrapper gives it a real GPU on a virtual display, so no window appears.
##
## Each claim fails in a way that looks like a design decision rather than a bug:
##
##   The uniform contract: `set_shader_parameter` on a name the shader does not declare is a silent no-op,
##   so a registry entry and uniform that disagree ship as a checkbox that moves, saves and does nothing.
##   The test reads the shader source and holds the registry to it.
##
##   Off is off: the default show runs the code it always ran, with no material on the stage view and a
##   readback bit-identical to the unfiltered picture (a shader that multiplies by zero would pass a
##   tolerance test and fail this).
##
##   Each filter's own claim, not "the picture changed" (which passes on a filter wired to the wrong
##   uniform, a monochrome that only darkens, a vignette that darkens the sides instead of the corners, or
##   grain that fogs the blacks). Each is measured against the property that names it, and the two with a
##   specific wrong implementation against that: a vignette circular in the image plane (the sides fall
##   off far harder than the top on 16:9) rather than the ellipse that falls off equally; grain weighted
##   to the midtones rather than flat (flat noise lands in a black that exposed nothing).
##
##   The look goes up and down with the show's fades ([method Filters.light]): over a picture faded to black nothing of it
##   is left (the control: told no light, the white vignette stands over the black), and half way up it is half as bright.
##
##   They combine: two filters on together differ from either alone and keep each other's property.
##
##   The fisheye moves the picture by [method Filters.lens], the curve a click on the stage goes through: the ramp's
##   hue and brightness name the point of the picture each pixel shows, held to the curve (the control: the plain
##   frame misses it). A thing laid with `fisheye_straight.gdshader` (the opening's title) is found where it was laid
##   (the control: laid plainly, the lens moves it).
##
## The test image is built here, since a measurement needs a picture whose answer is known: a color ramp
## to desaturate, a black, a mid-gray and a white patch for the grain weighting, and one small very bright
## spot on a dark field for the bloom threshold.

const Filters_ := preload("res://src/show/filters.gd")

const W := 320
const H := 180
## Where the patches are, in pixels: {name: Rect2i}. The grain weighting is read off the first
## three and the bloom off the last two.
const BLACK := Rect2i(12, 120, 40, 40)
const MID := Rect2i(64, 120, 40, 40)
const WHITE := Rect2i(116, 120, 40, 40)
const SPOT := Rect2i(232, 128, 8, 8)      # the bright spot bloom must spread
const NEAR_SPOT := Rect2i(218, 114, 36, 36)   # ...and the dark ring around it
const FAR := Rect2i(170, 20, 24, 24)      # dark field a long way from the spot

## The film frames a filter that changes with time is judged on: pinned (`u_frame`), never the shader's
## clock, on which a check is of whichever frame the moment happens to be.
const FRAMES := [0, 7, 14, 21]

var fails := 0
var checks := 0
var _tex: ImageTexture
var _plain: Image


func _init() -> void:
	_run()


func _run() -> void:
	_tex = _make_test_image()
	_check_uniform_contract()
	await _check_off_is_off()
	_plain = await _render({})
	await _check_each_filter_acts()
	await _check_monochrome()
	await _check_vignette()
	await _check_light()
	await _check_grain()
	await _check_dust()
	await _check_bloom()
	await _check_pointillism()
	await _check_noir()
	await _check_combining()
	await _check_slip()
	await _check_rain()
	await _check_fisheye()
	await _check_straight()
	if fails == 0:
		print("stage_filter_check: ALL OK (%d checks, %d filters)"
			% [checks, Filters_.REGISTRY.size()])
	else:
		print("stage_filter_check: %d FAILURE(S) of %d checks" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("stage_filter_check: FAIL  " + msg)


# --- the contract between the registry and the shader -------------------------


## Every registry key has a uniform, read off the shader's own source. The control is included: a search
## that cannot fail to find something proves nothing about the searches that did.
func _check_uniform_contract() -> void:
	var src := FileAccess.get_file_as_string(Filters_.SHADER)
	_ok(not src.is_empty(), "the stage filter shader could not be read at all")
	for key: Variant in Filters_.REGISTRY:
		var name := String(Filters_.REGISTRY[key]["uniform"])
		_ok(src.contains("uniform float %s" % name),
			"filter '%s' drives `%s`, which the shader does not declare - "
			% [key, name] + "setting it is a silent no-op")
		var row: Dictionary = Filters_.REGISTRY[key]
		_ok(row.has("label") and row.has("blurb") and row.has("default"),
			"filter '%s' is missing a label, a blurb or a default" % key)
		var d := float(Filters_.REGISTRY[key]["default"])
		_ok(d > 0.0 and d <= 1.0,
			"filter '%s' has a default of %f - switching it on would do nothing" % [key, d])
	_ok(not src.contains("uniform float u_not_a_filter"),
		"the control is wrong - the shader must not declare a filter nobody registered")
	# The size uniform is not a filter and so not in the registry, but everything sized in pixels depends on it.
	_ok(src.contains("uniform vec2 u_size"),
		"the shader has no u_size - the dots and the grain cannot be sized in pixels")


# --- off is off ---------------------------------------------------------------


func _check_off_is_off() -> void:
	var rect := TextureRect.new()
	Filters_.apply(rect, {}, Vector2(W, H))
	_ok(rect.material == null,
		"an empty filter set left a material on the stage view")
	# ...and a filter at zero is the same as no filter, because `sanitize` drops it.
	Filters_.apply(rect, {"monochrome": 0.0}, Vector2(W, H))
	_ok(rect.material == null, "a filter dialed to zero still hung a material on the view")
	Filters_.apply(rect, {"monochrome": 1.0}, Vector2(W, H))
	_ok(rect.material != null, "the control is wrong - a live filter hung no material")
	# And it comes back off: writing only the live uniforms would leave a switched-off filter burning at
	# its last value.
	Filters_.apply(rect, {}, Vector2(W, H))
	_ok(rect.material == null, "switching the last filter off did not remove the material")
	rect.free()

	var bare := await _render({})
	var src := _tex.get_image()
	src.convert(bare.get_format())
	_ok(_max_diff(bare, src) == 0.0,
		"an unfiltered render is not bit-identical to its source (max channel diff %f)"
		% _max_diff(bare, src))


# --- every filter acts, and acts alone ----------------------------------------


## How many pixels moved, not by how much on average. A mean cannot see a sparse effect (grain is
## deliberately heavy-tailed, and rebuilding it that way took the mean from 0.03 to 0.005 while the picture
## visibly gained grain), and it flatters a filter that tints everything faintly and does nothing worth
## seeing. The share of pixels actually moved answers "is this doing something" for both shapes.
func _check_each_filter_acts() -> void:
	for key: Variant in Filters_.REGISTRY:
		if key == "slip" or key == "dust":
			continue          # sparse and per-frame - see _check_slip / _check_dust
		if (Filters_.REGISTRY[key] as Dictionary).has("of"):
			continue          # a setting of another filter - see _check_rain
	# On pinned film frames (see FRAMES): a filter that changes frame to frame is judged on the one
	# where it does the most, and one that does not is the same picture four times
		var f := 0.0
		var soft_f := 0.0
		for frame: Variant in FRAMES:
			f = maxf(f, _changed_fraction(await _render({String(key): 1.0}, frame), _plain))
			soft_f = maxf(soft_f,
				_changed_fraction(await _render({String(key): float(Filters_.REGISTRY[key]["default"])}, frame), _plain))
		print("stage_filter_check: '%s' moves %.1f%% of the frame at 1.0" % [key, f * 100.0])
		_ok(f > 0.02, "filter '%s' at full strength moved %.2f%% of the pixels - "
			% [key, f * 100.0] + "it is doing nothing")
		# ...and its DEFAULT does something too, which is what a freshly ticked box applies.
		_ok(soft_f > 0.005,
			"filter '%s' at its default of %.2f moved %.2f%% of the pixels - ticking it "
			% [key, float(Filters_.REGISTRY[key]["default"]), soft_f * 100.0]
			+ "reads as broken")


# --- each filter's own claim --------------------------------------------------


## Color is gone, measured as chroma (max channel minus min), not as "the picture changed".
func _check_monochrome() -> void:
	var got := await _render({"monochrome": 1.0})
	var before := _mean_chroma(_plain)
	var after := _mean_chroma(got)
	_ok(before > 0.15, "the control is wrong - the test image is not colorful (%.3f)" % before)
	_ok(after < 0.02, "monochrome left %.3f of chroma behind (was %.3f)" % [after, before])
	# ...and it must not just be darkening everything: brightness is roughly preserved.
	_ok(absf(_mean_luma(got) - _mean_luma(_plain)) < 0.06,
		"monochrome moved the picture's brightness by %.3f - it is grading, not desaturating"
		% absf(_mean_luma(got) - _mean_luma(_plain)))


## The vignette comes in from every edge: an oval fitted to the frame, so the top and the side move alike
## at a low setting, the corners most, the center not at all (a circular lens on 16:9 puts the mid-left
## 0.87 of the way to a corner and the mid-top 0.49). It is dark, not a gray veil. Roundness is not gated. Under 0 it goes to
## white by exactly as much at every pixel.
func _check_vignette() -> void:
	var low := await _render({"vignette": 0.3})
	var left := _fall(low, Rect2i(0, H / 2 - 12, 12, 24))
	var top := _fall(low, Rect2i(W / 2 - 12, 0, 24, 12))
	var nook := _fall(low, Rect2i(0, 0, 12, 12))
	_ok(top > 0.3, "at 0.3 the TOP edge fell by only %.3f - it is not coming in from every side" % top)
	_ok(left > 0.3, "at 0.3 the LEFT edge fell by only %.3f" % left)
	_ok(top > left * 0.75 and left > top * 0.75,
		"at 0.3 the mid-left fell by %.3f and the mid-top by %.3f - one pair of sides is "
		% [left, top] + "doing the work (the circular lens separated them by 2x and more)")
	_ok(nook >= maxf(left, top) - 0.01, "the corners (%.3f) are lighter than the edges" % nook)
	_ok(_fall(low, Rect2i(W / 2 - 16, H / 2 - 16, 32, 32)) < 0.02, "at 0.3 the center darkened")

	var lens := await _render({"vignette": 0.5})
	var dark := 0.5 * (_fall(lens, Rect2i(0, 0, 12, 12)) + _fall(lens, Rect2i(W - 12, H - 12, 12, 12)))
	_ok(dark > 0.7, "at half strength the corners fell by only %.3f - a veil, not a vignette" % dark)

	var shut := await _render({"vignette": 1.0})
	var corner := 0.5 * (_fall(shut, Rect2i(0, 0, 24, 24))
		+ _fall(shut, Rect2i(W - 24, H - 24, 24, 24)))
	var middle := _fall(shut, Rect2i(W / 2 - 16, H / 2 - 16, 32, 32))
	_ok(corner > 0.3, "at full strength the vignette barely darkened the corners (%.3f)" % corner)
	_ok(middle < 0.02, "the vignette darkened the CENTER by %.3f" % middle)
	var edges := {
		"left": Rect2i(0, H / 2 - 12, 24, 24),
		"right": Rect2i(W - 24, H / 2 - 12, 24, 24),
		"top": Rect2i(W / 2 - 12, 0, 24, 24),
		"bottom": Rect2i(W / 2 - 12, H - 24, 24, 24),
	}
	for name: Variant in edges:
		var f := _fall(shut, edges[name] as Rect2i)
		_ok(f > 0.45,
			"at full strength the %s EDGE fell by only %.3f - the vignette is still only "
			% [name, f] + "covering the corners")

	# black leaves p(1 - f) of a pixel p and white leaves p(1 - f) + f, so the two differ by the fall f in every channel
	for a: float in [0.3, 1.0]:
		var black := await _render({"vignette": a})
		var white := await _render({"vignette": -a})
		var worst := 0.0
		var most := 0.0
		for y in range(0, H, 4):
			for x in range(0, W, 4):
				var p := _plain.get_pixel(x, y)
				var b := black.get_pixel(x, y)
				var w := white.get_pixel(x, y)
				for ch in 3:
					var fell: float = w[ch] - b[ch]
					most = maxf(most, fell)
					worst = maxf(worst, absf(b[ch] - p[ch] * (1.0 - fell)))
		_ok(most > 0.6, "a vignette of %.1f and its white twin are only %.3f apart at most" % [a, most])
		_ok(worst < 0.012, "the white vignette at %.1f is another shape than the black: %.3f out" % [a, worst])


## Over a picture faded out every filter is out with it, at the full dial and either way of a signed one.
func _check_light() -> void:
	var lit := _tex
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	_tex = ImageTexture.create_from_image(img)
	for key: Variant in Filters_.REGISTRY:
		for a: float in [1.0, -1.0]:
			if Filters_.held(String(key), a) == 0.0:
				continue
			var most := 0.0
			for frame: int in FRAMES:
				most = maxf(most, _max_diff(await _render({String(key): a}, frame, 0.0), img))
			_ok(most < 0.005, "'%s' at %.0f shows %.3f over a picture faded to black" % [key, a, most])
	var whole := await _render({"vignette": -1.0})
	var half := await _render({"vignette": -1.0}, -1, 0.5)
	_ok(whole.get_pixel(1, 1).r > 0.98, "the control is wrong - a white vignette told no light is not white over black")
	_ok(absf(half.get_pixel(1, 1).r - 0.5) < 0.02, "half way up the white vignette is at %.3f" % half.get_pixel(1, 1).r)
	_tex = lit


## The gate slip is its own filter (not the top of the Grain dial). Held: the slip fires on some film
## frames at full strength and at its default, and on a frame where it fires, grain alone leaves that band
## where it was. Frames are asked for by number (`u_frame`), so the answer is the same every run.
func _check_slip() -> void:
	var fired := -1
	for f in 60:
		if _changed_fraction(await _render({"slip": 1.0}, f), _plain) > 0.02:
			fired = f
			break
	_ok(fired >= 0, "gate slip at 1.0 never moved the picture in 60 film frames")
	var soft := false
	for f in 120:
		if _changed_fraction(await _render({"slip": float(Filters_.REGISTRY["slip"]["default"])}, f), _plain) > 0.005:
			soft = true
			break
	_ok(soft, "gate slip at its default never moved the picture in 120 film frames")
	if fired < 0:
		return
	var quiet := 0
	for f in 60:
		if _changed_fraction(await _render({"slip": 1.0}, f), _plain) <= 0.02:
			quiet += 1
	_ok(quiet > 30, "gate slip at 1.0 fired on %d of 60 frames - it is a tear, not a wobble" % (60 - quiet))
	# The band: rows of the hue ramp (the top half) the slip moved. A slip shifts nearly every pixel of the
	# ramp in its band, where grain changes luminance and leaves hue alone. The first frame to fire may
	# have slipped the bottom half, so find one that crossed the ramp.
	var rows: Array = []
	for f in range(fired, fired + 120):
		var slipped := await _render({"slip": 1.0}, f)
		rows.clear()
		for y in range(0, H / 2, 2):
			var moved := 0
			for x in range(0, W, 2):
				var p := slipped.get_pixel(x, y)
				var q := _plain.get_pixel(x, y)
				if absf(p.h - q.h) > 0.005 and absf(p.h - q.h) < 0.995:
					moved += 1
			if moved > W / 4:
				rows.append(y)
		if rows.size() >= 3:
			fired = f
			break
	_ok(rows.size() >= 3, "no slip crossed the hue ramp in 120 film frames")
	var grain := await _render({"static": 1.0}, fired)
	var in_band := 0
	var n := 0
	for y: Variant in rows:
		for x in range(0, W, 2):
			var p := grain.get_pixel(x, y)
			var q := _plain.get_pixel(x, y)
			if absf(p.h - q.h) > 0.005 and absf(p.h - q.h) < 0.995:
				in_band += 1
			n += 1
	_ok(n > 0 and float(in_band) / float(n) < 0.1,
		"grain alone shifted the slip band's hue on %.0f%% of it - grain is still tearing"
		% (100.0 * float(in_band) / maxf(float(n), 1.0)))


## Grain lives in the midtones: flat noise fogs a black that exposed nothing.
func _check_grain() -> void:
	# the pinned frame with the most grain in the mid patch (mottle leaves it nearly clean on some)
	var got: Image = null
	var mid := -1.0
	for frame: Variant in FRAMES:
		var one := await _render({"static": 1.0}, frame)
		if _added_variance(one, MID) > mid:
			mid = _added_variance(one, MID)
			got = one
	var black := _added_variance(got, BLACK)
	var white := _added_variance(got, WHITE)
	_ok(mid > 0.0005, "grain added no noise to the midtones (%.6f)" % mid)
	_ok(mid > black * 6.0,
		"grain put %.6f of noise in the blacks against %.6f in the midtones - it is flat, "
		% [black, mid] + "not weighted")
	_ok(mid > white * 6.0,
		"grain put %.6f of noise in the blown highlights against %.6f in the midtones"
		% [white, mid])


## Bloom spreads from the bright part and leaves the dark alone: a bloom with no threshold is a fogged
## lens and lifts the far field just as much.
func _check_bloom() -> void:
	var got := await _render({"bloom": 1.0})
	var near := _mean_luma_of(got, NEAR_SPOT) - _mean_luma_of(_plain, NEAR_SPOT)
	var far := _mean_luma_of(got, FAR) - _mean_luma_of(_plain, FAR)
	_ok(near > 0.01, "the bright spot did not bleed into the dark around it (%.4f)" % near)
	_ok(far < near * 0.35,
		"bloom lifted the far dark field by %.4f against %.4f beside the spot - "
		% [far, near] + "it is fogging the frame rather than blooming the highlights")


## Dots have edges, and re-laying a picture as dots is not washing it out: local contrast goes up (the rim
## of every dab) and the overall color stays where it was (a dab takes its color from where it sits).
func _check_pointillism() -> void:
	var got := await _render({"pointillism": 0.6})
	var steps_before := _step_fraction(_plain)
	var steps_after := _step_fraction(got)
	_ok(steps_after > steps_before * 2.0,
		"pointillism raised the fraction of hard pixel steps from %.4f to only %.4f - "
		% [steps_before, steps_after] + "there are no dot rims in it")
	_ok(absf(_mean_luma(got) - _mean_luma(_plain)) < 0.14,
		"pointillism moved the picture's brightness by %.3f - the ground is swallowing it"
		% absf(_mean_luma(got) - _mean_luma(_plain)))


## Contrast up, and still in color. Noir grades whatever it is handed; a version that desaturated on its
## own would make Monochrome redundant and Technicolor impossible.
func _check_noir() -> void:
	var got := await _render({"noir": 1.0})
	# Measured on the ramp, where the tones are: over the whole frame the dark field and the patches are
	# already at the ends of the scale and dilute what is under test.
	var ramp := Rect2i(0, 0, W, H / 2)
	_ok(_luma_spread_of(got, ramp) > _luma_spread_of(_plain, ramp) * 1.25,
		"noir raised the tonal spread from %.4f to only %.4f"
		% [_luma_spread_of(_plain, ramp), _luma_spread_of(got, ramp)])
	_ok(_mean_chroma(got) > 0.04,
		"noir took the color out by itself (%.3f chroma left) - that is Monochrome's job"
		% _mean_chroma(got))


## Two at once, which is why these are dials and not a picker.
func _check_combining() -> void:
	var mono := await _render({"monochrome": 1.0})
	# The grain's film frame is pinned here too: left to the shader's clock, some frames are quiet (43 of
	# the first 1500 film frames put the pair under this line, and 6 of 300 pictures taken on the clock).
	var grain := await _render({"static": 1.0}, FRAMES[0])
	var both := await _render({"monochrome": 1.0, "static": 1.0}, FRAMES[0])
	var apart := _mean_diff(both, mono)
	for frame: Variant in FRAMES.slice(1):
		apart = maxf(apart, _mean_diff(await _render({"monochrome": 1.0, "static": 1.0}, frame), mono))
	_ok(apart > 0.002,
		"monochrome + grain is indistinguishable from monochrome alone (%.4f apart at most)" % apart)
	_ok(_mean_diff(both, grain) > 0.01,
		"monochrome + grain is indistinguishable from grain alone")
	# ...and each keeps its own property in the pair.
	_ok(_mean_chroma(both) < 0.02,
		"grain put the color back into a monochrome picture (%.3f)" % _mean_chroma(both))
	# Mottle leaves whole regions nearly clean for a while, so one frame can catch the mid patch in a quiet
	# spell: the best of a few pinned frames, never the clock.
	var mid_var := 0.0
	for frame: Variant in FRAMES:
		mid_var = maxf(mid_var, _added_variance(await _render({"monochrome": 1.0, "static": 1.0}, frame), MID))
	_ok(mid_var > 0.0005, "monochrome flattened the grain out of the midtones")
	# The whole stack, the setting most likely to be used and to hit a clamp: it must still be a picture
	# rather than black or white.
	var all := {}
	for k: Variant in Filters_.REGISTRY:
		all[String(k)] = float(Filters_.REGISTRY[k]["default"])
	var everything := await _render(all)
	var l := _mean_luma(everything)
	_ok(l > 0.03 and l < 0.9,
		"every filter on at its default renders at mean luma %.3f - that is not a picture" % l)


## Rain on the lens moves the picture where drops sit, and each of its settings changes the rain; alone, a setting is off (the
## control: kept without its rain, the stage would carry a material that draws nothing).
func _check_rain() -> void:
	var rain := float(Filters_.REGISTRY["rain"]["default"])
	var base := await _render({"rain": rain}, 7)
	for key: Variant in Filters_.REGISTRY:
		var owner := String((Filters_.REGISTRY[key] as Dictionary).get("of", ""))
		if owner != "rain":
			continue
		_ok(Filters_.sanitize({String(key): 0.9}).is_empty(), "'%s' alone is kept without its rain" % key)
		var moved := _changed_fraction(await _render({"rain": rain, String(key): 0.9}, 7), base)
		_ok(moved > 0.005, "'%s' at 0.9 moved %.2f%% of the rain's picture" % [key, moved * 100.0])
	var later := _changed_fraction(await _render({"rain": rain}, 7 + 48), base)
	_ok(later > 0.005, "the rain on the lens is the same two seconds later (%.2f%% moved)" % (later * 100.0))


## The curve the shader draws is the curve [method Filters.lens] says, at the default and at the top of the dial; the
## corners stay put and the middle swells.
func _check_fisheye() -> void:
	var aspect := float(W) / float(H)
	var at_points := [Vector2(0.15, 0.12), Vector2(0.3, 0.3), Vector2(0.62, 0.2), Vector2(0.85, 0.36), Vector2(0.45, 0.08)]
	for a: Variant in [float(Filters_.REGISTRY["fisheye"]["default"]), 1.0]:
		var got := await _render({"fisheye": a})
		var worst := 0.0
		var control := INF
		for at: Vector2 in at_points:
			var px := Vector2i(at * Vector2(W, H))
			var want := Filters_.lens((Vector2(px) + Vector2(0.5, 0.5)) / Vector2(W, H), a, aspect) * Vector2(W, H)
			worst = maxf(worst, _ramp_point(got, px).distance_to(want))
			control = minf(control, _ramp_point(_plain, px).distance_to(want))
		_ok(worst < 1.5, "the fisheye at %.2f strays %.2f px from Filters.lens - a click on the stage would pick "
			% [a, worst] + "beside what it shows")
		_ok(control > 3.0, "the control is wrong - the plain frame lands within %.2f px of the fisheye's curve at %.2f"
			% [control, a])
		# the top corners read the pixels they always did (the frame stays full, nothing comes in from outside it)
		for c: Variant in [Vector2i(0, 0), Vector2i(W - 1, 0)]:
			var d := _max_channel(got.get_pixelv(c), _plain.get_pixelv(c))
			_ok(d < 0.03, "the fisheye at %.2f moved the corner %s by %.3f - the frame is no longer full" % [a, c, d])
		# ...and the middle swells: a point a fifth of the way in reads the picture well toward the middle
		var mid := _ramp_point(got, Vector2i(W / 5, H / 4)).x - (float(W / 5) + 0.5)
		_ok(mid > 8.0, "the fisheye at %.2f moved the picture at a fifth of the width in by only %.1f px" % [a, mid])


## A mark laid with `fisheye_straight.gdshader` is found where it was laid once the frame goes through the fisheye.
func _check_straight() -> void:
	var a := float(Filters_.REGISTRY["fisheye"]["default"])
	var laid := Vector2(64.0, 40.0)        # off the middle, where the lens moves things far
	var straight := _centroid(await _render_mark(laid, a, true))
	var plain := _centroid(await _render_mark(laid, a, false))
	_ok(straight.distance_to(laid) < 1.0, "a mark laid straight at %s is shown at %s through the fisheye - the title would bend"
		% [laid, straight])
	_ok(plain.distance_to(laid) > 4.0, "the control is wrong - a mark laid plainly at %s is shown at %s, unmoved by the lens"
		% [laid, plain])


## The point of the picture pixel [param px] shows, in pixels, read off the hue ramp: hue is x / W and brightness
## 0.25 + 0.55 y / (H / 2) at pixel (x, y), whose middle is half a pixel on.
func _ramp_point(img: Image, px: Vector2i) -> Vector2:
	var c := img.get_pixelv(px)
	return Vector2(c.h * W + 0.5, (c.v - 0.25) / 0.55 * float(H / 2) + 0.5)


func _max_channel(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


## A 10 px white square at [param laid] on black, [param straight] through `fisheye_straight.gdshader` or plain, the
## frame put through a fisheye of [param a] as the stage view is.
func _render_mark(laid: Vector2, a: float, straight: bool) -> Image:
	var inner := SubViewport.new()
	inner.size = Vector2i(W, H)
	inner.disable_3d = true
	inner.transparent_bg = false
	inner.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ground := ColorRect.new()
	ground.color = Color.BLACK
	ground.size = Vector2(W, H)
	inner.add_child(ground)
	var mark := Node2D.new()
	mark.draw.connect(func() -> void: mark.draw_rect(Rect2(laid - Vector2(5, 5), Vector2(10, 10)), Color.WHITE))
	if straight:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/fisheye_straight.gdshader")
		mat.set_shader_parameter("u_size", Vector2(W, H))
		mat.set_shader_parameter("u_fisheye", a)
		mark.material = mat
	inner.add_child(mark)
	root.add_child(inner)
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var tr := TextureRect.new()
	tr.texture = inner.get_texture()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = Vector2(W, H)
	Filters_.apply(tr, {"fisheye": a}, Vector2(W, H))
	vp.add_child(tr)
	root.add_child(vp)
	for i in 4:
		await process_frame
	var got := vp.get_texture().get_image()
	vp.queue_free()
	inner.queue_free()
	return got


## The middle of what is lit in [param img], weighted by brightness, in pixels (pixel middles half a pixel on).
func _centroid(img: Image) -> Vector2:
	var sum := Vector2.ZERO
	var w := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var l := _luma(img.get_pixel(x, y))
			if l > 0.05:
				sum += (Vector2(x, y) + Vector2(0.5, 0.5)) * l
				w += l
	return sum / w if w > 0.0 else Vector2(-1000, -1000)


# --- rendering and measuring --------------------------------------------------


## The stage view's arrangement in miniature: the picture in a TextureRect, the filter material on the
## rect, read back out of a SubViewport.
func _render(amounts: Dictionary, frame := -1, light := 1.0) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var tr := TextureRect.new()
	tr.texture = _tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = Vector2(W, H)
	Filters_.apply(tr, amounts, Vector2(W, H), light)
	if frame >= 0 and tr.material != null:
		(tr.material as ShaderMaterial).set_shader_parameter("u_frame", frame)
	vp.add_child(tr)
	root.add_child(vp)
	for i in 4:
		await process_frame
	var got := vp.get_texture().get_image()
	vp.queue_free()
	return got


## A picture whose answer is known before it is measured: a saturated hue ramp over the top half, three
## exposure patches along the bottom, and one small very bright spot on a dark field for the bloom
## threshold to find.
func _make_test_image() -> ImageTexture:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var c: Color
			if y < H / 2:
				# A full hue sweep at a brightness ramp - color to take out, tones to curve.
				c = Color.from_hsv(float(x) / float(W), 0.85,
					0.25 + 0.55 * (float(y) / float(H / 2)))
			else:
				c = Color(0.06, 0.06, 0.07)      # the dark field the patches sit on
			img.set_pixel(x, y, c)
	_fill_rect(img, BLACK, Color(0.0, 0.0, 0.0))
	_fill_rect(img, MID, Color(0.5, 0.5, 0.5))
	_fill_rect(img, WHITE, Color(1.0, 1.0, 1.0))
	_fill_rect(img, SPOT, Color(1.0, 0.97, 0.9))
	return ImageTexture.create_from_image(img)


func _fill_rect(img: Image, r: Rect2i, c: Color) -> void:
	for y in range(r.position.y, r.position.y + r.size.y):
		for x in range(r.position.x, r.position.x + r.size.x):
			img.set_pixel(x, y, c)


func _mean_diff(a: Image, b: Image) -> float:
	var sum := 0.0
	for y in range(0, H, 2):
		for x in range(0, W, 2):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			sum += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
	return sum / (float(W * H) / 4.0 * 3.0)


## The share of sampled pixels whose color moved at all: a channel step of more than 1/255 twice over, so
## filtering noise and dithering do not count as an effect.
func _changed_fraction(a: Image, b: Image, eps := 0.008) -> float:
	var hits := 0
	var n := 0
	for y in range(0, H, 2):
		for x in range(0, W, 2):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if absf(p.r - q.r) > eps or absf(p.g - q.g) > eps or absf(p.b - q.b) > eps:
				hits += 1
			n += 1
	return float(hits) / maxf(float(n), 1.0)


func _max_diff(a: Image, b: Image) -> float:
	var worst := 0.0
	for y in H:
		for x in W:
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			worst = maxf(worst, maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))))
	return worst


func _mean_chroma(img: Image) -> float:
	var sum := 0.0
	var n := 0
	# The color ramp only - the gray patches have no chroma to lose and would dilute it.
	for y in range(0, H / 2, 2):
		for x in range(0, W, 2):
			var c := img.get_pixel(x, y)
			sum += maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
			n += 1
	return sum / maxf(float(n), 1.0)


func _mean_luma(img: Image) -> float:
	var sum := 0.0
	var n := 0
	for y in range(0, H, 2):
		for x in range(0, W, 2):
			sum += _luma(img.get_pixel(x, y))
			n += 1
	return sum / maxf(float(n), 1.0)


func _mean_luma_of(img: Image, r: Rect2i) -> float:
	var sum := 0.0
	var n := 0
	for y in range(r.position.y, r.position.y + r.size.y):
		for x in range(r.position.x, r.position.x + r.size.x):
			sum += _luma(img.get_pixel(x, y))
			n += 1
	return sum / maxf(float(n), 1.0)


## How much darker a region got, as a fraction of what it was.
func _fall(img: Image, r: Rect2i) -> float:
	var was := _mean_luma_of(_plain, r)
	if was <= 0.001:
		return 0.0
	return clampf(1.0 - _mean_luma_of(img, r) / was, 0.0, 1.0)


## The variance a filter added to a flat patch (flat in the source, so anything there is the filter's).
func _added_variance(img: Image, r: Rect2i) -> float:
	return maxf(_variance(img, r) - _variance(_plain, r), 0.0)


func _variance(img: Image, r: Rect2i) -> float:
	var vals: Array = []
	for y in range(r.position.y, r.position.y + r.size.y):
		for x in range(r.position.x, r.position.x + r.size.x):
			vals.append(_luma(img.get_pixel(x, y)))
	var mean := 0.0
	for v: Variant in vals:
		mean += float(v)
	mean /= maxf(float(vals.size()), 1.0)
	var acc := 0.0
	for v: Variant in vals:
		acc += pow(float(v) - mean, 2.0)
	return acc / maxf(float(vals.size()), 1.0)


## The share of horizontally adjacent pixel pairs that differ by more than a tenth: a dot's rim is such a
## pair and a smooth gradient has none.
func _step_fraction(img: Image) -> float:
	var hits := 0
	var n := 0
	for y in range(0, H, 2):
		for x in range(0, W - 1):
			if absf(_luma(img.get_pixel(x, y)) - _luma(img.get_pixel(x + 1, y))) > 0.1:
				hits += 1
			n += 1
	return float(hits) / maxf(float(n), 1.0)


## Standard deviation of luma over a region - "contrast" as a number.
func _luma_spread_of(img: Image, r: Rect2i) -> float:
	var vals: Array = []
	for y in range(r.position.y, r.position.y + r.size.y, 2):
		for x in range(r.position.x, r.position.x + r.size.x, 2):
			vals.append(_luma(img.get_pixel(x, y)))
	var mean := 0.0
	for v: Variant in vals:
		mean += float(v)
	mean /= maxf(float(vals.size()), 1.0)
	var acc := 0.0
	for v: Variant in vals:
		acc += pow(float(v) - mean, 2.0)
	return sqrt(acc / maxf(float(vals.size()), 1.0))


func _luma(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


## Dust is dirt on the print: sparse marks that change every film frame. Some of the picture moves on
## every frame, never most of it, a different place each frame, and none at all when the dial is off.
## Frames are asked for by number (`u_frame`).
func _check_dust() -> void:
	var moved: Array = []
	var images: Array = []
	for f in 6:
		var got := await _render({"dust": 1.0}, f)
		images.append(got)
		moved.append(_changed_fraction(got, _plain))
	var lo := 1.0
	var hi := 0.0
	for m: Variant in moved:
		lo = minf(lo, float(m))
		hi = maxf(hi, float(m))
	_ok(lo > 0.0005, "dust at 1.0 left a frame untouched (%.4f moved)" % lo)
	_ok(hi < 0.15, "dust at 1.0 covered %.1f%% of a frame - it is a fog, not dirt" % (hi * 100.0))
	_ok(_mean_diff(images[0], images[1]) > 0.0002, "dust did not change from one film frame to the next")
	# Presence is by chance per frame, so the default is judged over a half second of frames.
	var soft_hit := 0
	for f in 12:
		var soft := await _render({"dust": float(Filters_.REGISTRY["dust"]["default"])}, f)
		if _changed_fraction(soft, _plain) > 0.0:
			soft_hit += 1
	_ok(soft_hit >= 6, "dust at its default touched only %d of 12 frames" % soft_hit)
	# A low dial is rare, not a constant trickle (a fixed per-frame count made 0.05 a speck on every frame).
	var rare_hit := 0
	for f in 48:
		var faint := await _render({"dust": 0.05}, f)
		if _changed_fraction(faint, _plain) > 0.0:
			rare_hit += 1
	_ok(rare_hit <= 4, "dust at 0.05 marked %d of 48 frames - a low dial should be a rare event" % rare_hit)
