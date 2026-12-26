extends "res://tests/unit_ok_case.gd"

## [Footprints]: what walks is kept out of what stands.
## - A place inside a turned box, or too near it, is moved clear of it by the nearest way; one in the open is left as it is.
## - A box is turned the way a thing is by its yaw (control: the same place against the box turned the other way is outside it).
## - How high what is under a place reaches is said, and nothing in the open.


func _init() -> void:
	var f := Footprints.new(3.0)
	f.add(Vector2(10, 5), Vector2(4, 1), 0.6, 0.0, 7.0)
	f.add(Vector2(-20, 0), Vector2(2, 2), 0.0, 0.0, 3.0)
	var along := Vector2(cos(0.6), -sin(0.6))
	var end := Vector2(10, 5) + along * 3.5
	_ok(f.near(end).y < 0.0, "a place toward the end of a turned box is inside it")
	var other := Footprints.new(3.0)
	other.add(Vector2(10, 5), Vector2(4, 1), -0.6, 0.0, 7.0)
	_ok(not other.near(end).y < 0.0, "CONTROL: turned the other way it is not")
	var clear := true
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 400:
		var p := Vector2(10, 5) + Vector2(r.randf_range(-5, 5), r.randf_range(-5, 5))
		var q := f.out_of(p, 0.5)
		if f.near(q).y < 0.499 or (f.near(p).y > 0.51 and q != p):
			clear = false
	_ok(clear, "everywhere is moved clear, and what is clear is left be")
	_ok(f.out_of(Vector2(50, 50), 0.5) == Vector2(50, 50), "the open is left be")
	_ok(f.top_at(Vector2(-20, 1), 0.1) == 3.0 and f.top_at(Vector2(0, 30), 0.1) == -INF, "how high it is under a place")
	quit(1 if _fails > 0 else 0)
