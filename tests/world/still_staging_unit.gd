extends "res://tests/unit_ok_case.gd"

## still_staging_unit - where a page's cast stands and what its frame holds ([StillStaging]), from the front row
## (data/stagings/front_row.json) and on a shadow theatre's sheet (tests/fixtures/stagings/shadow_theatre.json):
##
## - everyone in the order listed, on the floor, none through another but by what its row lets overlap, the whole row in the frame
##   and the frame on the set - in a wide frame and a tall one;
## - a crowd stands in two ranks from the front row, the taller behind (the control: the theatre has one);
## - a page goes where it says on the set, else where the one before it was; its cast faces in;
## - a close is on the one named, nearer by its shot, an extreme only on eyes that were found;
## - the push goes in and never off what it is toward (the control: the theatre's never moves).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=still_staging_unit`)

const TALL := {"Ann": 180.0, "Bo": 120.0, "Cy": 170.0, "Di": 190.0, "Ed": 160.0}

var _r: StillStaging


func _init() -> void:
	for aspect: float in [16.0 / 9.0, 9.0 / 16.0]:
		_stage(StillStaging.of("front_row", aspect))
		_stage(_theatre(aspect))
	_ranks()
	_places()
	_closes()
	_pushes()
	print("still_staging_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _theatre(aspect: float) -> StillStaging:
	return StillStaging.new(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/stagings/shadow_theatre.json")) as Dictionary, aspect)


func _tall(entry: Dictionary) -> float:
	return float(TALL.get(String(entry.get("who", "")), 100.0)) * (30.0 / 175.0 if float(_r.row["person_cm"]) < 100.0 else 1.0)


func _made(entry: Dictionary, unsaid: float, person: float, _angle: String, level: bool) -> StickerMember:
	var m := StickerMember.new()
	m.thing = entry.has("thing")
	m.key = "who:" + String(entry.get("who", entry.get("thing", ""))).to_lower()
	m.depth = 1.0 if level else _r.depth_of(String(entry.get("depth", "")), unsaid)
	m.stand = _r.stands(_tall(entry), person, m.depth)
	m.h = m.stand
	m.w = m.h * 0.35
	m.turned = true
	m.facing = String(entry.get("facing", ""))
	m.eyes = entry.has("eyes")
	m.head = Vector2(0.5, 0.1) if m.eyes else Vector2(-1, -1)
	return m


func _page(r: StillStaging, cast: Array, more := {}, before: StickerStill = null) -> StickerStill:
	_r = r
	var p := {"cast": cast.map(func(c: Variant) -> Dictionary: return c if c is Dictionary else {"who": c})}
	p.merge(more)
	return r.lay(p, 1.5, before, _tall, _made)


func _stage(r: StillStaging) -> void:
	for n: int in [1, 2, 5]:
		var l := _page(r, TALL.keys().slice(0, n).map(func(k: String) -> Dictionary: return {"who": k, "depth": "near"}))
		var order := true
		var close := true
		for j in range(1, n):
			var a := l.members[j - 1].rect
			var b := l.members[j].rect
			order = order and a.position.x < b.position.x
			close = close and a.end.x - b.position.x <= float(r.row["overlap"]) * maxf(a.size.x, b.size.x) + 1e-5
		var floor_at := l.members[0].rect.end.y
		var held := l.members.all(func(m: StickerMember) -> bool:
			return is_equal_approx(m.rect.end.y, floor_at) and m.rect.position.x >= l.frame.position.x - 1e-4 and m.rect.end.x \
				<= l.frame.end.x + 1e-4)
		_ok(order and close and held, "%d in a row, in order, in the frame (%s)" % [n, l.frame])
		_ok(Rect2(0, 0, 1.5, 1).grow(1e-4).encloses(l.frame) and absf(l.frame.size.x / l.frame.size.y - r.aspect) < 1e-3,
			"the frame is on the set")
	_ok(_page(r, []).frame.size.y > 0.0, "a page with nobody shows the place")


func _ranks() -> void:
	var l := _page(StillStaging.of("front_row"), TALL.keys())
	var behind := PackedStringArray()
	for m in l.members:
		if m.behind:
			behind.append(m.key)
	_ok(behind == PackedStringArray(["who:ann", "who:di"]), "the taller half stands behind (%s)" % behind)
	_ok(_page(_theatre(1.0), TALL.keys()).members.all(func(m: StickerMember) -> bool: return not m.behind), "control: the theatre has one rank")


func _places() -> void:
	var r := StillStaging.of("front_row")
	var left := _page(r, ["Ann"], {"where": "left"})
	_ok(is_equal_approx(left.center, 0.375) and is_equal_approx(_page(r, ["Ann"], {}, left).center, left.center)
		and is_equal_approx(_page(r, ["Ann"]).center, 0.75), "where it says, else where the last was")
	_ok(not left.members[0].flip and _page(r, ["Ann"], {"where": "right"}).members[0].flip, "one alone faces the middle")
	var two := _page(r, ["Ann", "Bo"])
	_ok(not two.members[0].flip and two.members[1].flip, "two face each other")
	_ok(_page(_theatre(1.0), ["Ann"], {"where": "wings"}).center < 0.2, "the theatre's places are its own")


func _closes() -> void:
	var r := StillStaging.of("front_row")
	var cast := [{"who": "Ann", "eyes": true}, {"who": "Bo"}]
	var sizes: Array[float] = []
	for shot: String in ["medium", "close", "extreme"]:
		var l := _page(r, cast, {"close": "ann", "shot": shot})
		sizes.append(l.frame.size.y)
		_ok(l.frame.has_point(l.members[0].rect.position + l.members[0].rect.size * Vector2(0.5, 0.1)), "%s holds her head"
			% shot)
	_ok(sizes[0] > sizes[1] and sizes[1] > sizes[2], "nearer by its shot (%s)" % [sizes])
	var bo := _page(r, cast, {"close": "Bo", "shot": "extreme"})
	_ok(bo.frame.size.y > 0.7 * _page(r, cast, {"close": "Bo", "shot": "close"}).frame.size.y,
		"no extreme close where no eyes were found")
	_ok(_page(r, cast, {"close": "nobody"}).frame.size.y > sizes[0], "control: close on nobody there is the whole page")


func _pushes() -> void:
	var f := Rect2(0.2, 0.2, 0.8, 0.45)
	var r := StillStaging.of("front_row")
	var s := Vector2(0.3, 0.3)
	var last := f
	for t: float in [1.0, 5.0, 60.0]:
		var now := r.pushed(f, s, false, t)
		_ok(last.grow(1e-5).encloses(now) and now.has_point(s) and now.size.x < last.size.x, "in, toward what it holds")
		last = now
	_ok(last.size.x > f.size.x * 0.95 and r.pushed(f, s, true, 60.0) == f
		and _theatre(1.0).pushed(f, s, false, 60.0).is_equal_approx(f), "held still, it stays")
