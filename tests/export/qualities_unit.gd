extends "res://tests/unit_ok_case.gd"

## qualities_unit - a portrait show is offered high-resolution exports, and each is made right: the presets 2160 x 3840 and
## 1440 x 2560 among the portrait ones, 9:16, even, tagged `4k-portrait` and `1440p-portrait`, inside what TikTok takes (360 to
## 4096 pixels a side, 23 to 60 fps); the quality menu offering them to a portrait show, smallest first, none grayed; each
## rendered at an even size in a window shaped like the frame, encoded at its own size with a keyframe every two seconds, and
## found again by its size and rate for a stretch ([Stitch]). Every landscape preset has its portrait twin, turned.
##
##   a unit of tests/export/export_units_check.gd (`-- --only=qualities_unit`)
##
## The control: the same "offered" question asked of a landscape show's menu and a standard one's finds neither tall size, and
## a 4K portrait export is no landscape preset, so a stretch of it is found only in portrait.

const TALL := [Vector2i(1440, 2560), Vector2i(2160, 3840)]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var port := Exporter.qualities_for("portrait")
	var tags := {}
	for list: Array in [Exporter.QUALITIES, Exporter.PORTRAIT_QUALITIES, Exporter.STANDARD_QUALITIES]:
		for q: Dictionary in list:
			tags[String(q.tag)] = int(tags.get(String(q.tag), 0)) + 1
	_fades()
	_making()
	_ok(tags.values().max() == 1, "every preset's tag is its own (%s)" % str(tags.keys()))

	# the high-resolution portrait presets, as they are written
	var four := _with(port, 2160, 3840)
	var qhd := _with(port, 1440, 2560)
	_ok(String(four.get("tag", "")) == "4k-portrait" and int(four.get("fps", 0)) == 60 and float(four.get("ss", 0)) == 1.0,
		"a portrait show has 2160 x 3840 at 60 fps, native, tagged 4k-portrait (%s)" % str(four))
	_ok(String(qhd.get("tag", "")) == "1440p-portrait" and int(qhd.get("fps", 0)) == 60 and float(qhd.get("ss", 0)) == 1.5,
		"...and 1440 x 2560 at 60 fps, supersampled 1.5x, tagged 1440p-portrait (%s)" % str(qhd))
	var wide := 0
	for q: Dictionary in port:
		var r := Exporter.render_size(q)
		_ok(int(q.w) * 16 == int(q.h) * 9 and int(q.w) % 2 == 0 and int(q.h) % 2 == 0 and r.x % 2 == 0 and r.y % 2 == 0,
			"%s is 9:16 and even, written %dx%d and rendered %dx%d" % [q.tag, q.w, q.h, r.x, r.y])
		_ok(int(q.w) >= 360 and int(q.h) <= 4096 and int(q.fps) >= 23 and int(q.fps) <= 60,
			"%s is inside what TikTok takes (360 to 4096 pixels a side, 23 to 60 fps)" % q.tag)
		_ok(String(q.tag).ends_with("-portrait") and RegEx.create_from_string("^[a-z0-9-]+$").search(String(q.tag)) != null,
			"%s names an export file as it is (ghost_notes_%s.mp4)" % [q.tag, q.tag])
		_ok(int(q.w) > wide, "%s comes after the smaller ones" % q.tag)
		wide = int(q.w)
	var usual: Dictionary = port[Exporter.DEFAULT_QUALITY]
	_ok(int(usual.w) == 1080 and int(usual.h) == 1920 and int(usual.fps) == 60,
		"the usual portrait preset is still 1080 x 1920 at 60 fps, the rate an audit counts (%s)" % usual.tag)
	for land: Dictionary in Exporter.QUALITIES:
		var twin := _with(port, int(land.h), int(land.w))
		_ok(int(twin.get("fps", 0)) == int(land.fps) and String(twin.get("tag", "")) == String(land.tag) + "-portrait",
			"%s has its portrait twin, turned (%s)" % [land.tag, twin.get("tag", "none")])

	# offered: the menu a portrait show opens, and the control's
	var items := Exporter.quality_items("portrait")
	_ok(items.size() == port.size() and _texts(items, true) == _texts(items, false),
		"a portrait show's menu offers all %d of its presets, none grayed" % port.size())
	for i in items.size():
		_ok(int(items[i].id) == i and String(items[i].text) == String(port[i].label),
			"item %d is %s, picked by its place in the list" % [i, port[i].tag])
	_ok(_offered(items, TALL[0]) and _offered(items, TALL[1]), "...so 1440 x 2560 and 2160 x 3840 are offered")
	for frame: String in ["landscape", "standard"]:
		var other := Exporter.quality_items(frame)
		_ok(not _offered(other, TALL[0]) and not _offered(other, TALL[1]),
			"the control: a %s show's menu offers no tall size (%s)" % [frame, ", ".join(_texts(other, true))])
	var std := Exporter.quality_items("standard")
	_ok(std.size() == Exporter.QUALITIES.size() and bool(std[2].disabled) and String(std[2].tip).contains("4:3"),
		"a standard show's menu grays landscape's 4K and says why (%s)" % String(std[2].tip))

	# rendered and encoded
	_ok(Exporter.render_size(four) == Vector2i(2160, 3840) and Exporter.render_size(qhd) == Vector2i(2160, 3840),
		"both render at 2160 x 3840: the 4K natively, the 1440 at 1.5x")
	var o := Exporter.override_text(2160, 3840)
	_ok(o.contains("viewport_width=2160") and o.contains("viewport_height=3840") and o.contains("window_width_override=270")
		and o.contains("window_height_override=480") and o.contains("aspect=\"keep\""),
		"a 4K portrait render records 2160 x 3840 in a window shaped like the frame")
	var enc4 := " ".join(Exporter.transcode_args(four, "in.avi", "out.mp4", "p.txt", true))
	var enc_q := " ".join(Exporter.transcode_args(qhd, "in.avi", "out.mp4", "p.txt"))
	var enc_hd := " ".join(Exporter.transcode_args(_with(port, 1080, 1920), "in.avi", "out.mp4", "p.txt"))
	_ok(not enc4.contains("scale=") and enc4.contains("-c:v libx264") and enc4.contains("-pix_fmt yuv420p")
		and enc4.contains("-g 120 -keyint_min 120") and enc4.contains("-follow 1") and enc4.ends_with("out.mp4"),
		"the 4K portrait is encoded at the size it rendered, a keyframe every 2 s, following the render")
	_ok(enc_q.contains("scale=1440:2560:flags=lanczos") and enc_q.contains("-g 120"),
		"the 1440 is resolved down from its 2160 x 3840 render")
	_ok(enc_hd.contains("scale=1080:1920:flags=lanczos") and not enc_hd.contains("scale=1440"),
		"the control: 1080 x 1920 resolves to its own size, as before")

	# a stretch of one, found again by its size and rate
	_ok(Exporter.quality_of("portrait", 2160, 3840, 60.0) == four and Exporter.quality_of("portrait", 1440, 2560, 60.0) == qhd,
		"a 4K or 1440 portrait export is found again for a stretch")
	var as_landscape := Exporter.quality_of("landscape", 2160, 3840, 60.0)
	var at_30 := Exporter.quality_of("portrait", 2160, 3840, 30.0)
	_ok(as_landscape.is_empty() and at_30.is_empty(), "the control: not among landscape's presets, nor at another rate")

	# a wide version of a portrait export: the same preset turned, and what goes up of it
	for q: Dictionary in port:
		var w := Exporter.wide_quality(q)
		_ok(int(w.w) == int(q.h) and int(w.h) == int(q.w) and int(w.fps) == int(q.fps) and String(w.tag).ends_with("-wide")
			and not String(w.tag).contains("portrait"), "%s's wide version is %dx%d, tagged %s" % [q.tag, w.w, w.h, w.tag])
	var both := {"title": "t", "targets": ["youtube", "tiktok"], "tiktok": {"privacy": "x"}, "record": "/e/youtube.json"}
	var up := Exporter.wide_meta(both)
	_ok(Exporter.targets_of(up) == ["youtube"] and not up.has("tiktok") and String(up.get("record", "")) == "/e/youtube_wide.json"
		and String(up.get("title", "")) == "t", "a wide version goes up to YouTube alone, its result kept apart (%s)" % str(up))
	_ok(Exporter.wide_meta({"targets": ["tiktok"]}).is_empty() and Exporter.wide_meta({"refused": "no"}).is_empty(),
		"the control: one that goes only to TikTok, or is refused, sends nothing wide")
	var cut := " ".join(Exporter.transcode_args(usual, "in.avi", "out.mp4", "p.txt", false, Vector2(171.0, 4.0)))
	_ok(cut.contains("-af afade=t=out:st=171.000:d=4.000:curve=hsin") and not cut.contains("-vf fade"),
		"a portrait export cut short of a longer show fades its sound out at the cut, the render closing its picture")
	_ok(not enc_hd.contains("fade="), "the control: a whole export fades nothing")
	print("qualities_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## The preset of [param list] at [param w] x [param h], {} for none.
func _with(list: Array, w: int, h: int) -> Dictionary:
	for q: Dictionary in list:
		if int(q.w) == w and int(q.h) == h:
			return q
	return {}


## Whether [param items] offer size [param s]: an item not grayed whose words name it as the menu writes it ("2160 x 3840").
func _offered(items: Array[Dictionary], s: Vector2i) -> bool:
	for t in _texts(items, true):
		if t.begins_with("%d x %d " % [s.x, s.y]):
			return true
	return false


## The words of [param items], only those not grayed when [param offered].
func _texts(items: Array[Dictionary], offered: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for it in items:
		if not offered or not bool(it["disabled"]):
			out.append(String(it["text"]))
	return out


## A take cut at a short's length goes quiet as its picture goes dark: over the show's own outro, and at its very end.
func _fades() -> void:
	var cut := Exporter.cut_fade(175.0, 6.0)
	_ok(cut == Vector2(169.0, 6.0), "cut at 175 s with an outro of 6, its sound fades from 169 (%s)" % cut)
	_ok(Exporter.cut_fade(175.0, 0.0).y >= 0.5, "...and never stops dead, with no outro")
	_ok(Exporter.cut_fade(0.0, 6.0).x < 0.0, "CONTROL: a take that is not cut is not faded")


## An export is being made from its first step to its last file, and between a portrait one and its wide version.
func _making() -> void:
	var one := Exporter.new()
	_ok(not one.making() and not one.at_work(), "CONTROL: none is being made")
	one.set("_state", "rendering")
	_ok(one.making() and one.at_work(), "one that renders is")
	one.set("_state", "done")
	one.set("_wide_next", {"length": 260.0})
	_ok(one.making() and one.at_work(), "...and one whose wide version is still to come")
	one.set("_wide_next", {})
	one.set("_state", "uploading")
	_ok(not one.making() and one.at_work(), "one going up is made, and the window stays")
	one.free()
