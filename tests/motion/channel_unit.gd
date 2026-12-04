extends "res://tests/unit_case.gd"

## channel_unit - a property's value over show time ([code]src/motion/channel.gd[/code]), by its type's `between`
## ([code]data/types.json[/code]). No renderer.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=channel_unit`)
##
## - A channel holds its first value before its first key and its last after its last, gives each key's value at its time,
##   reads keys in any order, jumps where two keys share a time, and gives its keys back as written.
## - smooth lerps by the ease into the next key (`smooth` where none is written, a shaped ease by its shape); a Vector2 and a
##   Vector3 go one part at a time.
## - arc goes the short way round: 350 to 10 degrees through 0, an angle from -170 to 170 through 180, kept within the type's
##   turn (control: the same keys as plain numbers go the long way, through 180).
## - step holds the earlier key's value, whole numbers whole; mix gives a color between, even in Oklab's lightness, written
##   #rrggbb (control: the plain sRGB average of red and blue is darker than the mix).
## - An unknown ease or type, a value its type cannot go between and a key with no time are reported and named in its
##   `error`, the channel still answering (control: a clean channel's error is empty).

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("channel_unit")
	_holds()
	_smooth()
	_arc()
	_step_and_mix()
	_errors()
	quit(1 if _fails > 0 else 0)


func _holds() -> void:
	var keys := [{"t": 3.0, "v": 6.0, "ease": "linear"}, {"t": 1.0, "v": 2.0}]
	var c := Channel.from_keys(keys, "number")
	_ok(c.at(0.0) == 2.0 and c.at(1.0) == 2.0 and c.at(3.0) == 6.0 and c.at(9.0) == 6.0,
		"holds the first value before its first key and the last after its last")
	_ok(c.at(2.0) == 4.0, "reads keys in any order (halfway, linear, is 4)")
	var back := c.keys()
	_ok(back == keys, "gives its keys back as written")
	(back[0] as Dictionary)["v"] = 99.0
	_ok(c.at(5.0) == 6.0 and c.keys() == keys, "what keys() gives is a copy")
	var jump := Channel.from_keys([{"t": 0.0, "v": 0.0, "ease": "linear"}, {"t": 1.0, "v": 1.0, "ease": "linear"},
		{"t": 1.0, "v": 5.0}, {"t": 2.0, "v": 7.0, "ease": "linear"}], "number")
	_ok(is_equal_approx(jump.at(0.5), 0.5) and jump.at(1.0) == 5.0 and is_equal_approx(jump.at(1.5), 6.0),
		"two keys at one time are a jump: the later written from that time on")
	_ok(Channel.from_keys([], "number").at(1.0) == null, "no keys: nothing")
	var one := Channel.from_keys([{"t": 2.0, "v": 3}], "number")
	_ok(one.at(0.0) == 3.0 and one.at(4.0) == 3.0 and one.at(0.0) is float, "one key holds its value, a number's as a float")


func _smooth() -> void:
	var c := Channel.from_keys([{"t": 1.0, "v": 2.0}, {"t": 3.0, "v": 6.0}], "number")
	_ok(c.at(1.5) == lerpf(2.0, 6.0, Ease.smooth(0.25)) and c.at(1.5) != 3.0,
		"smooth lerps by the ease into the key, smooth where none is written")
	var shaped := Channel.from_keys([{"t": 0.0, "v": 0.0}, {"t": 1.0, "v": 8.0, "ease": ["steps", 2]}], "fraction")
	_ok(shaped.at(0.25) == 0.0 and shaped.at(0.75) == 4.0, "a shaped ease eases by its shape (two steps)")
	var cubic := Channel.from_keys([{"t": 0.0, "v": 0.0}, {"t": 2.0, "v": 1.0, "ease": "in_cubic"}], "number")
	_ok(cubic.at(1.0) == 0.125, "an ease by name (in_cubic halfway is 1/8)")
	var v3 := Channel.from_keys([{"t": 0.0, "v": Vector3.ZERO}, {"t": 2.0, "v": Vector3(2.0, 4.0, -6.0), "ease": "linear"}],
		"vec3")
	_ok(v3.at(1.0) == Vector3(1.0, 2.0, -3.0) and v3.at(-1.0) == Vector3.ZERO, "a Vector3 goes one part at a time")
	var v2 := Channel.from_keys([{"t": 0.0, "v": Vector2(1.0, 1.0)}, {"t": 1.0, "v": Vector2(3.0, -1.0), "ease": "linear"}],
		"vec2")
	_ok(v2.at(0.5) == Vector2(2.0, 0.0), "a Vector2 goes one part at a time")


func _arc() -> void:
	var keys := [{"t": 0.0, "v": 350.0}, {"t": 1.0, "v": 10.0, "ease": "linear"}]
	var deg := Channel.from_keys(keys, "degrees")
	_ok(is_equal_approx(deg.at(0.25), 355.0) and is_zero_approx(deg.at(0.5)) and is_equal_approx(deg.at(0.75), 5.0),
		"arc goes 350 to 10 through 0 (%s, %s, %s)" % [deg.at(0.25), deg.at(0.5), deg.at(0.75)])
	var plain := Channel.from_keys(keys, "number")
	_ok(is_equal_approx(plain.at(0.5), 180.0), "control: the same keys as plain numbers go the long way, through 180")
	var angle := Channel.from_keys([{"t": 0.0, "v": -170.0}, {"t": 1.0, "v": 170.0, "ease": "linear"}], "angle")
	_ok(is_equal_approx(angle.at(0.25), -175.0) and is_equal_approx(angle.at(0.5), -180.0)
		and is_equal_approx(angle.at(0.75), 175.0), "an angle from -170 to 170 goes through 180, kept within -180..180")
	var turns := Channel.from_keys([{"t": 0.0, "v": Vector2(350.0, 90.0)},
		{"t": 1.0, "v": Vector2(10.0, 270.0), "ease": "linear"}], "degrees")
	_ok(turns.error.is_empty() and is_zero_approx((turns.at(0.5) as Vector2).x),
		"an arc of a Vector2 goes each part the short way")


func _step_and_mix() -> void:
	var choice := Channel.from_keys([{"t": 0.0, "v": "a"}, {"t": 1.0, "v": "b"}, {"t": 2.0, "v": "c"}], "choice")
	_ok(choice.at(0.99) == "a" and choice.at(1.0) == "b" and choice.at(1.5) == "b" and choice.at(2.5) == "c",
		"step holds the earlier key's value")
	var toggle := Channel.from_keys([{"t": 0.0, "v": false}, {"t": 1.0, "v": true}], "toggle")
	_ok(toggle.at(0.5) == false and toggle.at(1.0) == true, "a toggle steps")
	var count := Channel.from_keys([{"t": 0.0, "v": 1.0}, {"t": 1.0, "v": 5.0}], "count")
	_ok(count.at(0.5) is int and count.at(0.5) == 1 and count.at(1.0) == 5, "a whole number steps, whole")
	var grey := Channel.from_keys([{"t": 0.0, "v": "#000000"}, {"t": 1.0, "v": "#ffffff", "ease": "linear"}], "color")
	var mid := String(grey.at(0.5))
	var c := Color.html(mid)
	_ok(grey.at(0.0) == "#000000" and grey.at(1.0) == "#ffffff", "mix gives each key's color at its time, written #rrggbb")
	_ok(mid.begins_with("#") and mid.length() == 7 and c.r > 0.0 and c.r < 1.0 and c.r == c.g and c.g == c.b
		and absf(Channel.oklab(c).x - 0.5) < 0.01, "mix gives a grey between, halfway in Oklab's lightness (%s)" % mid)
	var rb := Channel.from_keys([{"t": 0.0, "v": Color.RED}, {"t": 1.0, "v": "#0000ff", "ease": "linear"}], "color")
	var lit := Channel.oklab(Color.html(String(rb.at(0.5)))).x
	var ends := (Channel.oklab(Color.RED).x + Channel.oklab(Color.BLUE).x) * 0.5
	_ok(absf(lit - ends) < 0.01, "red to blue is halfway in lightness halfway (%s)" % rb.at(0.5))
	_ok(Channel.oklab(Color.RED.lerp(Color.BLUE, 0.5)).x < lit - 0.05,
		"control: the plain sRGB average of red and blue is darker than the mix")


func _errors() -> void:
	var clean := Channel.from_keys([{"t": 0.0, "v": 0.0}, {"t": 1.0, "v": 1.0, "ease": "spring"}], "number")
	_ok(clean.error.is_empty(), "control: a clean channel's error is empty")
	var no_ease := Channel.from_keys([{"t": 0.0, "v": 0.0}, {"t": 1.0, "v": 1.0, "ease": "wobbly"}], "number")
	_ok(no_ease.error.contains("wobbly") and Ease.told(&"wobbly") and is_equal_approx(no_ease.at(0.25), 0.25),
		"an unknown ease is reported, named, and goes at one pace")
	var no_type := Channel.from_keys([{"t": 0.0, "v": 0.0}, {"t": 1.0, "v": 1.0}], "no_such_type")
	_ok(no_type.error.contains("no_such_type") and no_type.at(0.5) == 0.0, "an unknown type is reported, named, and holds")
	var words := Channel.from_keys([{"t": 0.0, "v": "up"}, {"t": 1.0, "v": "down"}], "number")
	_ok(not words.error.is_empty() and words.at(0.5) == "up", "words in a smooth channel are reported and held")
	var mixed := Channel.from_keys([{"t": 0.0, "v": 0.0}, {"t": 1.0, "v": Vector2.ONE}], "number")
	_ok(not mixed.error.is_empty() and mixed.at(0.5) == 0.0, "values of two sorts are reported and held")
	var timeless := Channel.from_keys([{"v": 1.0}, {"t": 1.0, "v": 2.0}], "number")
	_ok(not timeless.error.is_empty() and timeless.size() == 1 and timeless.at(0.0) == 2.0,
		"a key with no time is reported and left out")
