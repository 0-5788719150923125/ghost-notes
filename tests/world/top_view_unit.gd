extends "res://tests/unit_ok_case.gd"

## top_view_unit - a top seen by an eye over it ([TopView]), the places on it by name ([NamedPlaces]) and the flat things lying on
## it ([FlatLay]), at a potter's bench: an eye drawn by rows of its own, a wheel kept to one side, tiles laid out.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=top_view_unit`)
##
## A thing as tall as the headroom touches the frame's line and a taller one passes it; every sampled point is in the picture; the
## band past the far edge lies across the middle of the picture asked for; a lay stepped clear is clear by the smaller step.
## Controls: a wider lens leaves more room, a point behind the eye is none of the sample, a lay that touches nothing stays.

const EYE := {"pitch": {"roll": [48.0, 52.0]}, "dist": {"roll": [0.9, 1.0]}, "yaw": {"roll": [-12.0, 12.0]},
	"target": [0.1, 0.0, {"roll": [-0.02, 0.02]}], "fov": 36.0, "kiln": [-0.4, 0.2, {"roll": [0.0, 0.1]}]}
const BENCH := {"label": "A potter's bench", "blurb": "Where pots stand and dust hangs.", "seen": [-0.5, -0.4, 1.0, 0.8],
	"seen_by": [10, 8], "fallback": "shelf",
	"zones": {"shelf": {"aim": [0.0, -0.3], "about": "the back of the bench"},
		"at the wheel": {"aim": [0.2, 0.05], "beside": true, "about": "outside the wheel"}},
	"air": {"dust": {"box": [-0.5, 0.0, -0.4, 1.0, 0.3, 0.8], "sight": 0.4, "about": "over the bench"}},
	"moments": {"slap": "clay thrown down"},
	"seats": {"seat": {"draws": "table_seat", "salt": "potter"}, "over": {"draws": "table_seat", "salt": "kiln shelf"}}}


func _init() -> void:
	_eye()
	_places()
	_lay()
	print("top_view_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


func _seen(seed: int) -> Dictionary:
	return TopView.stood(Draws.drawn(EYE, Draws.rng("bench", seed, "eye")))


func _eye() -> void:
	_ok(Draws.why_not(EYE, PackedStringArray()).is_empty(), "the eye's rows can be drawn")
	var wrong := 0
	for s in 40:
		var e := _seen(s)
		var cam: Transform3D = e["camera"]
		var mid: Variant = Cameras.project(cam, 36.0, e["target"])
		wrong += 0 if mid != null and (mid as Vector2).distance_to(Vector2(0.5, 0.5)) < 1e-4 else 1
		for p: Vector2 in [Vector2(0.0, -0.3), Vector2(-0.35, 0.0), Vector2(0.3, 0.2)]:
			var h := TopView.headroom_at(cam, 36.0, p)
			var at: Variant = Cameras.project(cam, 36.0, Vector3(p.x, h + TopView.UNDER, p.y))
			wrong += 0 if at != null and absf((at as Vector2).y - TopView.CLEAR) < 1e-3 else 1
			wrong += 0 if absi(TopView.headroom_cm(cam, 36.0, p, 2.0) - roundi(h * 100.0)) <= 1 else 1
			wrong += 0 if TopView.headroom_at(cam, 50.0, p) > h else 1
	_ok(wrong == 0, "40 eyes: each looks where it was drawn to, and what fills the headroom just touches the frame's line; a wider lens has more (%d wrong)" % wrong)
	var e := _seen(3)
	_ok(e["kiln"] is Vector3, "what else was drawn comes with it")
	var cam: Transform3D = e["camera"]
	var top := {"shape": "rect", "size": [110.0, 85.0]}
	var places := NamedPlaces.new(BENCH)
	var seen := TopView.seen_points(cam, 36.0, top, places.seen, places.seen_by)
	_ok(not seen.is_empty() and seen.size() <= 80, "the bench is sampled where it is in the picture (%d of 80)" % seen.size())
	_ok(TopView.seen_points(Transform3D(Basis.looking_at(Vector3.UP), Vector3(0, 1, 0)), 36.0, top, places.seen,
		places.seen_by).is_empty(),
		"control: an eye turned to the ceiling sees none of it")
	var past := TopView.past(cam, 36.0, -0.4, 0.9, 24.0)
	var band: Array = past["band"]
	var from := TopView.down_picture(past, float(band[0]))
	var to := TopView.down_picture(past, float(band[1]))
	_ok(from < 0.5 and to > 0.5 or float(band[0]) < 0.0,
		"the band past the far edge lies across the picture's middle (%.2f to %.2f)" % [from, to])
	_ok(absf(TopView.down_picture(past, float(past["tilt"])) - 0.5) < 1e-6, "and its middle is where the picture is tilted to")


func _places() -> void:
	_ok(Schema.problems(BENCH, NamedPlaces.SCHEMA, "bench").is_empty(), "the bench's rows are what the schema says")
	var p := NamedPlaces.new(BENCH)
	_ok(p.aim("at the wheel", Vector3(-0.3, 0, 0.1)).is_equal_approx(Vector2(-0.5, 0.15)),
		"a place beside the wheel is outside it, whichever side it is kept")
	_ok(p.aim("at the wheel", Vector3(0.3, 0, 0.1)).is_equal_approx(Vector2(0.5, 0.15)), "...the other side too")
	_ok(p.aim("nowhere", Vector3.ZERO) == Vector2(0.0, -0.3), "a place nobody named is the fallback")
	_ok((p.air["dust"] as Dictionary)["box"] == AABB(Vector3(-0.5, 0.0, -0.4), Vector3(1.0, 0.3, 0.8)) and p.moments.has("slap"),
		"its air and its moments are the rows'")
	var sat := p.seated(3)
	var above := p.seated(3, {"middle": 0.0})
	_ok(sat == p.seated(3) and sat["camera"] != p.seated(4)["camera"] and sat["camera"]
		!= NamedPlaces.of("table").seated(3)["camera"],
		"a number sits at the bench one way, another number and another set's salt otherwise")
	_ok(float(above["pitch"]) > float(sat["pitch"]) + 15.0 and above["lamp"] == sat["lamp"],
		"seen from over it, the eye is higher and the rest of the seat as it was")
	_ok(p.headroom(3).keys() == ["shelf", "at the wheel"] and int(p.headroom(3)["at the wheel"]) > int(p.headroom(3)["shelf"]),
		"a thing may stand taller near than far (%s)" % str(p.headroom(3)))


func _lay() -> void:
	var tile := Vector2(0.1, 0.1)
	_ok(FlatLay.foot(Vector3.ZERO, PI * 0.25, tile).size.is_equal_approx(Vector2(sqrt(0.02), sqrt(0.02))),
		"a tile turned an eighth takes its diagonal")
	var slots := [{"pos": Vector3(0.0, 0, 0.0), "yaw": 0.0}, {"pos": Vector3(0.12, 0, 0.0), "yaw": 0.0}]
	var wheel := Rect2(0.15, -0.1, 0.3, 0.3)
	var off := FlatLay.clear_of(slots, tile, wheel)
	var clear := slots.all(func(s: Dictionary) -> bool:
		return not FlatLay.foot((s["pos"] as Vector3) + Vector3(off.x, 0, off.y), 0.0, tile).intersects(wheel.grow(-1e-5)))
	_ok(off.is_equal_approx(Vector2(-0.02, 0.0)) and clear, "the tiles step the little way aside that clears the wheel (%s)"
		% off)
	_ok(FlatLay.clear_of(slots, tile, Rect2(0.4, 0.4, 0.1, 0.1)) == Vector2.ZERO, "control: what touches nothing stays")
